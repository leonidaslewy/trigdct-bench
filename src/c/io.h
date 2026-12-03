#ifndef IO_H
#define IO_H

#include <stddef.h>

/* All functions read from paths relative to the repository root, print the reason to stderr on failure and
 * return 0 on success or -1 on failure. Numbers are parsed with strtod, which is exact. */

/* Reads signal `name` of size N from data/inputs/signals_n<N>.csv into x[0..N-1]. */
int read_signal(int big_n, const char *name, double *x);

/* Reference values of data/reference/trig_n<N>.csv, one entry per distinct angle, in increasing order. */
struct trig_ref {
    size_t count;
    double *theta;
    double *sin_hi;
    double *sin_lo;
    double *cos_hi;
    double *cos_lo;
};

int read_trig_ref(int big_n, struct trig_ref *ref);
void free_trig_ref(struct trig_ref *ref);

/* Reads the reference DCT of signal `name` from data/reference/dct_n<N>.csv into hi[0..N-1] and lo[0..N-1]. */
int read_dct_ref(int big_n, const char *name, double *hi, double *lo);

/* Reads an 8-bit binary PGM (P5); returns a malloc'ed row-major array of width * height doubles, or NULL. */
double *read_pgm(const char *path, int *width, int *height);

/* Writes an 8-bit binary PGM (P5). */
int write_pgm(const char *path, int width, int height, const unsigned char *pixels);

/* Reads an 8-bit binary PPM (P6); returns a malloc'ed row-major array of width * height * 3 doubles, with the
 * R, G and B values of each pixel next to each other, or NULL. */
double *read_ppm(const char *path, int *width, int *height);

/* Writes an 8-bit binary PPM (P6) from width * height * 3 interleaved R, G, B bytes. */
int write_ppm(const char *path, int width, int height, const unsigned char *pixels);

#endif
