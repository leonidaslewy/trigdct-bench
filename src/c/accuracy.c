#include <float.h>
#include <math.h>
#include <stdio.h>
#include <stdlib.h>

#include "accuracy.h"
#include "dct.h"
#include "io.h"

/* ulp(y) = 2^(floor(log2 |y|) - 52) for |y| >= 2^-1022 and 2^-1074 below; frexp and ldexp are exact. */
static double ulp_of(double y)
{
    double a = fabs(y);
    if (a < DBL_MIN) {
        return 0x1p-1074;
    }
    int e;
    frexp(a, &e); /* a = m 2^e with m in [0.5, 1), so floor(log2 a) = e - 1 */
    return ldexp(1.0, e - 53);
}

int acc_trig(const struct trig_impl *impl, int is_sin, int big_n, struct acc_trig *out)
{
    struct trig_ref ref;
    if (read_trig_ref(big_n, &ref) != 0) {
        return -1;
    }
    trig_fn f = is_sin ? impl->sin : impl->cos;
    const double *hi = is_sin ? ref.sin_hi : ref.cos_hi;
    const double *lo = is_sin ? ref.sin_lo : ref.cos_lo;

    struct acc_trig r = {.n_points = ref.count};
    double sum_sq = 0.0;
    size_t n_finite = 0;
    for (size_t i = 0; i < ref.count; i++) {
        double y = f(ref.theta[i]);
        if (!isfinite(y)) {
            r.n_nonfinite++;
            continue;
        }
        double e = fabs((y - hi[i]) - lo[i]);
        r.max_abs_err = fmax(r.max_abs_err, e);
        if (hi[i] != 0.0) { /* at an exact zero any error is an unbounded number of ulps */
            r.max_ulp_err = fmax(r.max_ulp_err, e / ulp_of(hi[i]));
        }
        sum_sq += e * e;
        n_finite++;
        if (e > impl->tol_abs) {
            r.n_over_tol++;
        }
    }
    r.rms_abs_err = n_finite > 0 ? sqrt(sum_sq / n_finite) : NAN;
    free_trig_ref(&ref);
    *out = r;
    return 0;
}

int acc_dct(const struct trig_impl *impl, int big_n, const char *signal, struct acc_dct *out)
{
    double *buf = malloc(sizeof(double) * 5 * big_n);
    if (buf == NULL) {
        return -1;
    }
    double *x = buf, *big_x = buf + big_n, *rec = buf + 2 * big_n, *hi = buf + 3 * big_n, *lo = buf + 4 * big_n;
    if (read_signal(big_n, signal, x) != 0 || read_dct_ref(big_n, signal, hi, lo) != 0) {
        free(buf);
        return -1;
    }
    dct2(x, big_x, big_n, impl->cos);
    dct3(big_x, rec, big_n, impl->cos);

    struct acc_dct r = {0};
    double diff_sq = 0.0, ref_sq = 0.0, coef_sq = 0.0, x_sq = 0.0, rec_sq = 0.0;
    for (int k = 0; k < big_n; k++) {
        if (!isfinite(big_x[k])) {
            r.n_nonfinite++;
        }
        double d = (big_x[k] - hi[k]) - lo[k];
        r.max_abs_err = fmax(r.max_abs_err, fabs(d));
        diff_sq += d * d;
        ref_sq += hi[k] * hi[k];
        coef_sq += big_x[k] * big_x[k];
        x_sq += x[k] * x[k];
        rec_sq += (rec[k] - x[k]) * (rec[k] - x[k]);
    }
    r.rel_l2_err = sqrt(diff_sq / ref_sq);
    r.recon_rel_l2_err = sqrt(rec_sq / x_sq);
    r.parseval_rel_err = fabs(coef_sq - x_sq) / x_sq;
    free(buf);
    *out = r;
    return 0;
}

int acc_image(const struct trig_impl *impl, int big_n, const char *image, const char *resolution,
              const char *out_path, struct acc_image *out)
{
    char path[256];
    snprintf(path, sizeof path, "data/inputs/images/%s-%s.pgm", image, resolution);
    int width, height;
    double *img = read_pgm(path, &width, &height);
    if (img == NULL) {
        return -1;
    }
    size_t count = (size_t)width * height;
    double *rec = malloc(sizeof(double) * count);
    unsigned char *pixels = malloc(count);
    if (rec == NULL || pixels == NULL || image_roundtrip(img, rec, width, height, big_n, impl->cos) != 0) {
        fprintf(stderr, "out of memory in acc-image\n");
        free(img);
        free(rec);
        free(pixels);
        return -1;
    }

    struct acc_image r = {0};
    double sum_sq = 0.0;
    for (size_t i = 0; i < count; i++) {
        double v = rec[i];
        double q;
        if (!isfinite(v)) {
            r.n_nonfinite++;
            q = 0.0;
        } else {
            q = v < 0.0 ? 0.0 : (v > 255.0 ? 255.0 : floor(v + 0.5));
        }
        double e = v - img[i];
        sum_sq += e * e;
        r.max_abs_err = fmax(r.max_abs_err, fabs(e));
        if (q != img[i]) {
            r.n_changed_pixels++;
        }
        pixels[i] = (unsigned char)q;
    }
    double mse = sum_sq / count;
    r.psnr_db = mse == 0.0 ? INFINITY : 10.0 * log10(255.0 * 255.0 / mse);

    int status = 0;
    if (out_path != NULL) {
        status = write_pgm(out_path, width, height, pixels);
    }
    free(img);
    free(rec);
    free(pixels);
    *out = r;
    return status;
}
