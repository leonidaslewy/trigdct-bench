/*
 * Correctness tests that gate every campaign (skill c-implementation). One line per test with PASS or FAIL;
 * exit code 1 if any test fails.
 */
#include <dirent.h>
#include <stdarg.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "accuracy.h"
#include "dct.h"
#include "io.h"
#include "trig.h"

static const int SIZES[] = {8, 64, 256};
static const char *const SIGNALS[] = {"impulse", "sine", "noise"};
static const char *const IMAGES[] = {"gradient", "checker", "disk"};
static const char *const RESOLUTIONS[] = {"480p", "720p"};

#define COUNT(a) (sizeof(a) / sizeof((a)[0]))

static int failures;

static void report(int pass, const char *fmt, ...)
{
    va_list ap;
    printf("%s ", pass ? "PASS" : "FAIL");
    va_start(ap, fmt);
    vprintf(fmt, ap);
    va_end(ap);
    printf("\n");
    fflush(stdout);
    if (!pass) {
        failures++;
    }
}

static int cmp_double(const void *a, const void *b)
{
    double x = *(const double *)a, y = *(const double *)b;
    return (x > y) - (x < y);
}

/* The distinct angles produced by dct_angle() are bit-for-bit those of the reference. */
static void check_angles(int big_n)
{
    size_t count = (size_t)big_n * big_n;
    double *a = malloc(sizeof(double) * count);
    struct trig_ref ref;
    if (a == NULL || read_trig_ref(big_n, &ref) != 0) {
        report(0, "angles n=%d: cannot read the reference", big_n);
        free(a);
        return;
    }
    size_t i = 0;
    for (int k = 0; k < big_n; k++) {
        for (int n = 0; n < big_n; n++) {
            a[i++] = dct_angle(n, k, big_n);
        }
    }
    qsort(a, count, sizeof a[0], cmp_double);
    size_t distinct = 0;
    for (i = 0; i < count; i++) {
        if (i == 0 || a[i] != a[i - 1]) {
            a[distinct++] = a[i];
        }
    }
    int same = distinct == ref.count;
    for (i = 0; same && i < distinct; i++) {
        same = memcmp(&a[i], &ref.theta[i], sizeof(double)) == 0;
    }
    report(same, "angles n=%d: %zu distinct angles, reference has %zu", big_n, distinct, ref.count);
    free_trig_ref(&ref);
    free(a);
}

static void check_trig(const struct trig_impl *impl, int is_sin, int big_n)
{
    struct acc_trig r;
    if (acc_trig(impl, is_sin, big_n, &r) != 0) {
        report(0, "trig %s %s n=%d: cannot read the reference", impl->name, is_sin ? "sin" : "cos", big_n);
        return;
    }
    report(r.max_abs_err <= impl->tol_abs && r.n_nonfinite == 0,
           "trig %s %s n=%d: max_abs_err=%.3g tol_abs=%.3g max_ulp_err=%.3g n_nonfinite=%zu", impl->name,
           is_sin ? "sin" : "cos", big_n, r.max_abs_err, impl->tol_abs, r.max_ulp_err, r.n_nonfinite);
}

static void check_dct(int big_n, const char *signal)
{
    struct acc_dct r;
    if (acc_dct(&trig_impl_libm, big_n, signal, &r) != 0) {
        report(0, "dct libm %s n=%d: cannot read inputs", signal, big_n);
        return;
    }
    report(r.rel_l2_err <= 1e-11 && r.parseval_rel_err <= 1e-11 && r.recon_rel_l2_err <= 1e-11 &&
               r.n_nonfinite == 0,
           "dct libm %s n=%d: rel_l2_err=%.3g parseval_rel_err=%.3g recon_rel_l2_err=%.3g", signal, big_n,
           r.rel_l2_err, r.parseval_rel_err, r.recon_rel_l2_err);
}

static void check_image(int big_n, const char *image, const char *resolution)
{
    struct acc_image r;
    if (acc_image(&trig_impl_libm, big_n, image, resolution, NULL, &r) != 0) {
        report(0, "image libm %s-%s n=%d: cannot read the image", image, resolution, big_n);
        return;
    }
    report(r.psnr_db >= 200.0 && r.n_changed_pixels == 0 && r.n_nonfinite == 0,
           "image libm %s-%s n=%d: psnr_db=%.1f n_changed_pixels=%zu", image, resolution, big_n, r.psnr_db,
           r.n_changed_pixels);
}

static void check_color(int big_n, const char *image)
{
    struct acc_color r;
    if (acc_color(&trig_impl_libm, big_n, image, NULL, &r) != 0) {
        report(0, "color libm %s n=%d: cannot read the photo", image, big_n);
        return;
    }
    report(r.psnr_db >= 200.0 && r.psnr_y_db >= 200.0 && r.n_changed_pixels == 0 && r.n_nonfinite == 0 &&
               r.color_only_max_abs_err <= 1e-9 && r.color_only_changed_pixels == 0,
           "color libm %s n=%d: psnr_db=%.1f psnr_y_db=%.1f n_changed_pixels=%zu color_only_max_abs_err=%.3g", image,
           big_n, r.psnr_db, r.psnr_y_db, r.n_changed_pixels, r.color_only_max_abs_err);
}

static int cmp_name(const void *a, const void *b)
{
    return strcmp(*(char *const *)a, *(char *const *)b);
}

/* Photos data/inputs/photos/<name>.ppm, sorted by name. Every photo with N = 8, the first one also with the other
 * sizes: the full set at every N would take minutes, and the runner calls check before every campaign. */
static void check_photos(void)
{
    enum { MAX_PHOTOS = 256 };
    char *names[MAX_PHOTOS];
    size_t count = 0;
    DIR *dir = opendir("data/inputs/photos");
    if (dir != NULL) {
        struct dirent *e;
        while ((e = readdir(dir)) != NULL && count < MAX_PHOTOS) {
            size_t len = strlen(e->d_name);
            if (len > 4 && strcmp(e->d_name + len - 4, ".ppm") == 0) {
                names[count] = malloc(len - 3);
                if (names[count] == NULL) {
                    break;
                }
                memcpy(names[count], e->d_name, len - 4);
                names[count][len - 4] = '\0';
                count++;
            }
        }
        closedir(dir);
    }
    if (count == 0) {
        report(0, "color: no photo in data/inputs/photos (run make inputs)");
        return;
    }
    qsort(names, count, sizeof names[0], cmp_name);
    for (size_t s = 0; s < COUNT(SIZES); s++) {
        for (size_t i = 0; i < (SIZES[s] == 8 ? count : 1); i++) {
            check_color(SIZES[s], names[i]);
        }
    }
    for (size_t i = 0; i < count; i++) {
        free(names[i]);
    }
}

int main(void)
{
    for (size_t s = 0; s < COUNT(SIZES); s++) {
        check_angles(SIZES[s]);
    }
    for (size_t i = 0; i < trig_registry_len; i++) {
        for (int is_sin = 1; is_sin >= 0; is_sin--) {
            for (size_t s = 0; s < COUNT(SIZES); s++) {
                check_trig(trig_registry[i], is_sin, SIZES[s]);
            }
        }
    }
    for (size_t s = 0; s < COUNT(SIZES); s++) {
        for (size_t g = 0; g < COUNT(SIGNALS); g++) {
            check_dct(SIZES[s], SIGNALS[g]);
        }
    }
    for (size_t s = 0; s < COUNT(SIZES); s++) {
        for (size_t g = 0; g < COUNT(IMAGES); g++) {
            for (size_t r = 0; r < COUNT(RESOLUTIONS); r++) {
                check_image(SIZES[s], IMAGES[g], RESOLUTIONS[r]);
            }
        }
    }
    check_photos();
    printf("%d failure(s)\n", failures);
    return failures == 0 ? 0 : 1;
}
