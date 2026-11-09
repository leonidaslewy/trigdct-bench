#ifndef DCT_H
#define DCT_H

#include "trig.h"

/* theta(n, k) = pi (2n + 1) k / (2N), evaluated as M_PI * (2*n + 1) * k / (2.0 * N), like src/r/reference.R. */
double dct_angle(int n, int k, int big_n);

/* Orthonormal DCT-II of x into X, by direct summation, calling cosf for every term. */
void dct2(const double *x, double *big_x, int big_n, trig_fn cosf);

/* Orthonormal DCT-III (inverse of dct2) of X into x. */
void dct3(const double *big_x, double *x, int big_n, trig_fn cosf);

/* 2D versions on one N x N block in row-major order: dct2 on the rows and then on the columns (dct3_2d: the
 * columns and then the rows). work must hold N*N + 2*N doubles. */
void dct2_2d(const double *in, double *out, int big_n, trig_fn cosf, double *work);
void dct3_2d(const double *in, double *out, int big_n, trig_fn cosf, double *work);

/* Reconstructs a W x H image through dct3_2d(dct2_2d(.)) in N x N blocks, as JPEG does: partial blocks at the
 * right and bottom edges are completed by repeating the last column and row. Returns 0, or -1 on allocation
 * failure. */
int image_roundtrip(const double *img, double *rec, int width, int height, int big_n, trig_fn cosf);

#endif
