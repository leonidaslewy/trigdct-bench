#ifndef ACCURACY_H
#define ACCURACY_H

#include <stddef.h>

#include "trig.h"

/* Error metrics of the skill numerical-accuracy. All functions return 0, or -1 if an input could not be read. */

struct acc_trig {
    size_t n_points;
    double max_abs_err;
    double rms_abs_err;
    double max_ulp_err;
    size_t n_nonfinite;
    size_t n_over_tol;
};

/* sin (is_sin != 0) or cos of impl over the distinct DCT angles of size N, against data/reference. */
int acc_trig(const struct trig_impl *impl, int is_sin, int big_n, struct acc_trig *out);

struct acc_dct {
    double rel_l2_err;
    double max_abs_err;
    double recon_rel_l2_err;
    double parseval_rel_err;
    size_t n_nonfinite;
};

int acc_dct(const struct trig_impl *impl, int big_n, const char *signal, struct acc_dct *out);

struct acc_image {
    double psnr_db;
    double max_abs_err;
    size_t n_changed_pixels;
    size_t n_nonfinite;
};

/* Round trip of data/inputs/images/<image>-<resolution>.pgm in N x N blocks. If out_path is not NULL, writes
 * the reconstruction rounded and clamped to [0, 255] as a PGM. */
int acc_image(const struct trig_impl *impl, int big_n, const char *image, const char *resolution,
              const char *out_path, struct acc_image *out);

#endif
