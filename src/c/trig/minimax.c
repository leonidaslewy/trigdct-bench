/*
 * Minimax: polynomials with the minimax (Remez) coefficients of the fdlibm kernels __kernel_sin and
 * __kernel_cos, evaluated with Horner's rule.
 * Parameters: sin of degree 13 (S1..S6) and cos of degree 14 (C1..C6), fitted on [-pi/4, pi/4]; fdlibm states
 *   a polynomial error below 2^-58 for sin(x)/x and below 2^-58 for cos(x).
 * Argument reduction: Cody-Waite by pi/2 (cody_waite.h).
 * Kernel domain: [-pi/4, pi/4].
 * tol_abs = 4.5e-16: polynomial error below 2^-58 = 3.5e-18, plus Horner rounding and the reduction error,
 *   within 2 ulp(1) = 4.4e-16.
 *
 * Coefficients from fdlibm (k_sin.c and k_cos.c):
 * Copyright (C) 1993 by Sun Microsystems, Inc. All rights reserved.
 * Developed at SunSoft, a Sun Microsystems, Inc. business.
 * Permission to use, copy, modify, and distribute this software is freely granted, provided that this notice
 * is preserved.
 */
#include "../trig.h"
#include "cody_waite.h"

static const double S1 = -1.66666666666666324348e-01;
static const double S2 = 8.33333333332248946124e-03;
static const double S3 = -1.98412698298579493134e-04;
static const double S4 = 2.75573137070700676789e-06;
static const double S5 = -2.50507602534068634195e-08;
static const double S6 = 1.58969099521155010221e-10;

static const double C1 = 4.16666666666666019037e-02;
static const double C2 = -1.38888888888741095749e-03;
static const double C3 = 2.48015872894767294178e-05;
static const double C4 = -2.75573143513906633035e-07;
static const double C5 = 2.08757232129817482790e-09;
static const double C6 = -1.13596475577881948265e-11;

static double kernel_sin(double r)
{
    double z = r * r;
    double v = z * r;
    double p = S2 + z * (S3 + z * (S4 + z * (S5 + z * S6)));
    return r + v * (S1 + z * p);
}

static double kernel_cos(double r)
{
    double z = r * r;
    double p = z * (C1 + z * (C2 + z * (C3 + z * (C4 + z * (C5 + z * C6)))));
    return 1.0 - (0.5 * z - z * p);
}

static double minimax_sin(double x)
{
    int q;
    double r = reduce_pio2(x, &q);
    switch (q) {
    case 0: return kernel_sin(r);
    case 1: return kernel_cos(r);
    case 2: return -kernel_sin(r);
    default: return -kernel_cos(r);
    }
}

static double minimax_cos(double x)
{
    int q;
    double r = reduce_pio2(x, &q);
    switch (q) {
    case 0: return kernel_cos(r);
    case 1: return -kernel_sin(r);
    case 2: return -kernel_cos(r);
    default: return kernel_sin(r);
    }
}

const struct trig_impl trig_impl_minimax = {"minimax", minimax_sin, minimax_cos, 4.5e-16};
