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

/* YCbCr of JPEG (JFIF, ITU-R BT.601 weights) without the +128 offset of the chroma planes, which only moves
 * the DC coefficient. The inverse is the exact algebraic inverse, evaluated in double, so the conversion alone
 * changes the values only by rounding (color_only_* measures it). */
#define KR 0.299
#define KB 0.114
#define KG 0.587 /* 1 - KR - KB */

static void rgb_to_ycbcr(double r, double g, double b, double *y, double *cb, double *cr)
{
    *y = KR * r + KG * g + KB * b;
    *cb = (b - *y) / (2.0 * (1.0 - KB));
    *cr = (r - *y) / (2.0 * (1.0 - KR));
}

static void ycbcr_to_rgb(double y, double cb, double cr, double *r, double *g, double *b)
{
    *r = y + 2.0 * (1.0 - KR) * cr;
    *b = y + 2.0 * (1.0 - KB) * cb;
    *g = (y - KR * *r - KB * *b) / KG;
}

static double round_level(double v)
{
    return v < 0.0 ? 0.0 : (v > 255.0 ? 255.0 : floor(v + 0.5));
}

int acc_color(const struct trig_impl *impl, int big_n, const char *image, const char *diff_path,
              struct acc_color *out)
{
    char path[256];
    snprintf(path, sizeof path, "data/inputs/photos/%s.ppm", image);
    int width, height;
    double *rgb = read_ppm(path, &width, &height);
    if (rgb == NULL) {
        return -1;
    }
    size_t count = (size_t)width * height;
    double *planes = malloc(sizeof(double) * 6 * count); /* Y, Cb, Cr and their reconstructions */
    unsigned char *diff = malloc(3 * count);
    if (planes == NULL || diff == NULL) {
        fprintf(stderr, "out of memory in acc-color\n");
        free(rgb);
        free(planes);
        free(diff);
        return -1;
    }
    double *y = planes, *cb = planes + count, *cr = planes + 2 * count;
    double *y_rec = planes + 3 * count, *cb_rec = planes + 4 * count, *cr_rec = planes + 5 * count;

    struct acc_color res = {0};
    res.n_pixels = count;
    for (size_t i = 0; i < count; i++) {
        const double *p = rgb + 3 * i;
        rgb_to_ycbcr(p[0], p[1], p[2], &y[i], &cb[i], &cr[i]);
        double back[3];
        ycbcr_to_rgb(y[i], cb[i], cr[i], &back[0], &back[1], &back[2]);
        int changed = 0;
        for (int c = 0; c < 3; c++) {
            res.color_only_max_abs_err = fmax(res.color_only_max_abs_err, fabs(back[c] - p[c]));
            changed |= round_level(back[c]) != p[c];
        }
        res.color_only_changed_pixels += (size_t)changed;
    }

    if (image_roundtrip(y, y_rec, width, height, big_n, impl->cos) != 0 ||
        image_roundtrip(cb, cb_rec, width, height, big_n, impl->cos) != 0 ||
        image_roundtrip(cr, cr_rec, width, height, big_n, impl->cos) != 0) {
        fprintf(stderr, "out of memory in acc-color\n");
        free(rgb);
        free(planes);
        free(diff);
        return -1;
    }

    double sum_sq = 0.0, sum_sq_y = 0.0;
    for (size_t i = 0; i < count; i++) {
        const double *p = rgb + 3 * i;
        double rec[3];
        ycbcr_to_rgb(y_rec[i], cb_rec[i], cr_rec[i], &rec[0], &rec[1], &rec[2]);
        double ey = y_rec[i] - y[i];
        sum_sq_y += ey * ey;
        int changed = 0;
        for (int c = 0; c < 3; c++) {
            double v = rec[c];
            double q;
            if (!isfinite(v)) {
                res.n_nonfinite++;
                q = 0.0;
            } else {
                q = round_level(v);
            }
            double e = v - p[c];
            sum_sq += e * e;
            res.max_abs_err = fmax(res.max_abs_err, fabs(e));
            changed |= q != p[c];
            double d = q - p[c] + 128.0;
            if (d < 0.0 || d > 255.0) {
                res.n_diff_clamped++;
                d = d < 0.0 ? 0.0 : 255.0;
            }
            diff[3 * i + c] = (unsigned char)d;
        }
        res.n_changed_pixels += (size_t)changed;
    }
    double mse = sum_sq / (3.0 * count);
    double mse_y = sum_sq_y / count;
    res.psnr_db = mse == 0.0 ? INFINITY : 10.0 * log10(255.0 * 255.0 / mse);
    res.psnr_y_db = mse_y == 0.0 ? INFINITY : 10.0 * log10(255.0 * 255.0 / mse_y);

    int status = 0;
    if (diff_path != NULL) {
        status = write_ppm(diff_path, width, height, diff);
    }
    free(rgb);
    free(planes);
    free(diff);
    *out = res;
    return status;
}
