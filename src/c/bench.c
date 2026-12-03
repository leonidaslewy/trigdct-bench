/*
 * Driver: one measurement per invocation (skill c-implementation).
 *   bench --mode <micro|dct|acc-trig|acc-dct|acc-image|acc-color> --impl <impl> [--func <sin|cos>] --n <N>
 *         [--signal <signal>] [--image <image> [--resolution <480p|720p>] --image-out <file>]
 *         [--inner <K>] [--warmup <W>]
 * Prints one CSV header line and one data line on stdout; errors go to stderr with a non-zero exit code.
 */
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>

#include "accuracy.h"
#include "dct.h"
#include "io.h"
#include "trig.h"

struct options {
    const char *mode;
    const char *impl;
    const char *func;
    const char *signal;
    const char *image;
    const char *resolution;
    const char *image_out;
    int n;
    long inner;
    long warmup;
};

static int usage(const char *msg)
{
    fprintf(stderr, "bench: %s\n", msg);
    fprintf(stderr, "usage: bench --mode <micro|dct|acc-trig|acc-dct|acc-image|acc-color> --impl <impl>\n"
                    "             [--func <sin|cos>] --n <N> [--signal <s>] [--image <i> [--resolution <r>]\n"
                    "             --image-out <f>]\n"
                    "             [--inner <K>] [--warmup <W>]\n");
    return 2;
}

static int parse_long(const char *s, long *out)
{
    char *end;
    *out = strtol(s, &end, 10);
    return (end == s || *end != '\0' || *out < 0) ? -1 : 0;
}

static int parse_options(int argc, char **argv, struct options *o)
{
    memset(o, 0, sizeof *o);
    o->inner = -1;
    o->warmup = -1;
    for (int i = 1; i < argc; i += 2) {
        if (i + 1 >= argc) {
            return usage("missing value");
        }
        const char *key = argv[i], *val = argv[i + 1];
        long v;
        if (strcmp(key, "--mode") == 0) {
            o->mode = val;
        } else if (strcmp(key, "--impl") == 0) {
            o->impl = val;
        } else if (strcmp(key, "--func") == 0) {
            o->func = val;
        } else if (strcmp(key, "--signal") == 0) {
            o->signal = val;
        } else if (strcmp(key, "--image") == 0) {
            o->image = val;
        } else if (strcmp(key, "--resolution") == 0) {
            o->resolution = val;
        } else if (strcmp(key, "--image-out") == 0) {
            o->image_out = val;
        } else if (strcmp(key, "--n") == 0 && parse_long(val, &v) == 0 && v > 0 && v <= 4096) {
            o->n = (int)v;
        } else if (strcmp(key, "--inner") == 0 && parse_long(val, &v) == 0 && v > 0) {
            o->inner = v;
        } else if (strcmp(key, "--warmup") == 0 && parse_long(val, &v) == 0) {
            o->warmup = v;
        } else {
            return usage("invalid option or value");
        }
    }
    return 0;
}

static uint64_t now_ns(void)
{
    struct timespec t;
    clock_gettime(CLOCK_MONOTONIC_RAW, &t);
    return (uint64_t)t.tv_sec * 1000000000u + (uint64_t)t.tv_nsec;
}

static int cmp_u64(const void *a, const void *b)
{
    uint64_t x = *(const uint64_t *)a, y = *(const uint64_t *)b;
    return (x > y) - (x < y);
}

/* Median of 1001 differences between consecutive timer reads. */
static uint64_t timer_overhead_ns(void)
{
    enum { SAMPLES = 1001 };
    uint64_t d[SAMPLES];
    for (int i = 0; i < SAMPLES; i++) {
        uint64_t a = now_ns();
        uint64_t b = now_ns();
        d[i] = b - a;
    }
    qsort(d, SAMPLES, sizeof d[0], cmp_u64);
    return d[SAMPLES / 2];
}

static uint64_t timer_res_ns(void)
{
    struct timespec t;
    clock_getres(CLOCK_MONOTONIC_RAW, &t);
    return (uint64_t)t.tv_sec * 1000000000u + (uint64_t)t.tv_nsec;
}

/* Timed workloads. Each returns a checksum of every result so the work cannot be removed. */
struct workload {
    trig_fn f;
    const double *angles; /* micro */
    const double *x;      /* dct */
    double *big_x;        /* dct */
    size_t count;         /* micro: N^2 */
    int n;
    long inner;
};

static double run_micro(const struct workload *w)
{
    double acc = 0.0;
    for (long r = 0; r < w->inner; r++) {
        for (size_t i = 0; i < w->count; i++) {
            acc += w->f(w->angles[i]);
        }
    }
    return acc;
}

static double run_dct(const struct workload *w)
{
    double acc = 0.0;
    for (long r = 0; r < w->inner; r++) {
        dct2(w->x, w->big_x, w->n, w->f);
        acc += w->big_x[r % w->n];
    }
    return acc;
}

static volatile double sink;

static int timed(const struct options *o, const struct trig_impl *impl)
{
    int is_micro = strcmp(o->mode, "micro") == 0;
    if (o->inner < 1 || o->warmup < 0) {
        return usage("--inner and --warmup are required in timed modes");
    }
    struct workload w = {.n = o->n, .inner = o->inner};
    double *buf = NULL;
    double (*run)(const struct workload *);
    uint64_t ops;

    if (is_micro) {
        if (o->func == NULL || (strcmp(o->func, "sin") != 0 && strcmp(o->func, "cos") != 0)) {
            return usage("micro needs --func sin|cos");
        }
        w.f = strcmp(o->func, "sin") == 0 ? impl->sin : impl->cos;
        w.count = (size_t)o->n * o->n;
        buf = malloc(sizeof(double) * w.count);
        if (buf == NULL) {
            return usage("out of memory");
        }
        size_t i = 0;
        for (int k = 0; k < o->n; k++) {
            for (int n = 0; n < o->n; n++) {
                buf[i++] = dct_angle(n, k, o->n);
            }
        }
        w.angles = buf;
        run = run_micro;
        ops = (uint64_t)o->inner * w.count;
    } else {
        if (o->signal == NULL) {
            return usage("dct needs --signal");
        }
        w.f = impl->cos;
        buf = malloc(sizeof(double) * 2 * o->n);
        if (buf == NULL) {
            return usage("out of memory");
        }
        if (read_signal(o->n, o->signal, buf) != 0) {
            free(buf);
            return 1;
        }
        w.x = buf;
        w.big_x = buf + o->n;
        run = run_dct;
        ops = (uint64_t)o->inner;
    }

    uint64_t res = timer_res_ns();
    uint64_t overhead = timer_overhead_ns();
    for (long i = 0; i < o->warmup; i++) {
        sink = run(&w);
    }
    uint64_t t0 = now_ns();
    double checksum = run(&w);
    uint64_t t1 = now_ns();
    free(buf);

    uint64_t elapsed = t1 - t0;
    printf("mode,impl,func,n,signal,inner,warmup,elapsed_ns,ops,ns_per_op,checksum,timer_res_ns,timer_overhead_ns\n");
    printf("%s,%s,%s,%d,%s,%ld,%ld,%llu,%llu,%.17g,%.17g,%llu,%llu\n", o->mode, impl->name,
           is_micro ? o->func : "", o->n, is_micro ? "" : o->signal, o->inner, o->warmup,
           (unsigned long long)elapsed, (unsigned long long)ops, (double)elapsed / (double)ops, checksum,
           (unsigned long long)res, (unsigned long long)overhead);
    return 0;
}

int main(int argc, char **argv)
{
    struct options o;
    int status = parse_options(argc, argv, &o);
    if (status != 0) {
        return status;
    }
    if (o.mode == NULL || o.impl == NULL || o.n == 0) {
        return usage("--mode, --impl and --n are required");
    }
    const struct trig_impl *impl = trig_find(o.impl);
    if (impl == NULL) {
        return usage("unknown --impl");
    }

    if (strcmp(o.mode, "micro") == 0 || strcmp(o.mode, "dct") == 0) {
        return timed(&o, impl);
    }
    if (strcmp(o.mode, "acc-trig") == 0) {
        if (o.func == NULL || (strcmp(o.func, "sin") != 0 && strcmp(o.func, "cos") != 0)) {
            return usage("acc-trig needs --func sin|cos");
        }
        struct acc_trig r;
        if (acc_trig(impl, strcmp(o.func, "sin") == 0, o.n, &r) != 0) {
            return 1;
        }
        printf("mode,impl,func,n,n_points,max_abs_err,rms_abs_err,max_ulp_err,n_nonfinite,n_over_tol\n");
        printf("acc-trig,%s,%s,%d,%zu,%.17g,%.17g,%.17g,%zu,%zu\n", impl->name, o.func, o.n, r.n_points,
               r.max_abs_err, r.rms_abs_err, r.max_ulp_err, r.n_nonfinite, r.n_over_tol);
        return 0;
    }
    if (strcmp(o.mode, "acc-dct") == 0) {
        if (o.signal == NULL) {
            return usage("acc-dct needs --signal");
        }
        struct acc_dct r;
        if (acc_dct(impl, o.n, o.signal, &r) != 0) {
            return 1;
        }
        printf("mode,impl,n,signal,rel_l2_err,max_abs_err,recon_rel_l2_err,parseval_rel_err,n_nonfinite\n");
        printf("acc-dct,%s,%d,%s,%.17g,%.17g,%.17g,%.17g,%zu\n", impl->name, o.n, o.signal, r.rel_l2_err,
               r.max_abs_err, r.recon_rel_l2_err, r.parseval_rel_err, r.n_nonfinite);
        return 0;
    }
    if (strcmp(o.mode, "acc-image") == 0) {
        if (o.image == NULL || o.resolution == NULL) {
            return usage("acc-image needs --image and --resolution");
        }
        struct acc_image r;
        if (acc_image(impl, o.n, o.image, o.resolution, o.image_out, &r) != 0) {
            return 1;
        }
        printf("mode,impl,n,image,resolution,psnr_db,max_abs_err,n_changed_pixels,n_nonfinite\n");
        printf("acc-image,%s,%d,%s,%s,%.17g,%.17g,%zu,%zu\n", impl->name, o.n, o.image, o.resolution, r.psnr_db,
               r.max_abs_err, r.n_changed_pixels, r.n_nonfinite);
        return 0;
    }
    if (strcmp(o.mode, "acc-color") == 0) {
        if (o.image == NULL) {
            return usage("acc-color needs --image");
        }
        struct acc_color r;
        if (acc_color(impl, o.n, o.image, o.image_out, &r) != 0) {
            return 1;
        }
        printf("mode,impl,n,image,n_pixels,psnr_db,psnr_y_db,max_abs_err,n_changed_pixels,n_nonfinite,"
               "color_only_max_abs_err,color_only_changed_pixels,n_diff_clamped\n");
        printf("acc-color,%s,%d,%s,%zu,%.17g,%.17g,%.17g,%zu,%zu,%.17g,%zu,%zu\n", impl->name, o.n, o.image,
               r.n_pixels, r.psnr_db, r.psnr_y_db, r.max_abs_err, r.n_changed_pixels, r.n_nonfinite,
               r.color_only_max_abs_err, r.color_only_changed_pixels, r.n_diff_clamped);
        return 0;
    }
    return usage("unknown --mode");
}
