/*
 * LUT: table of sin over one quadrant with linear interpolation between entries.
 * Parameters: 4096 intervals per quadrant (4097 entries, 32 KiB), table in tables.h.
 * Argument reduction: t = x * 2/pi in double; the quadrant is floor(t) mod 4 and the position inside it is the
 *   fraction of t. The rounding of t is at most ulp(512)/2 = 5.7e-14 for the angles of the DCT (t < 512),
 *   negligible next to the interpolation error.
 * Kernel domain: one quadrant, [0, pi/2].
 * tol_abs = 1.9e-8: linear interpolation with step h = (pi/2)/4096 errs by at most h^2/8 * max|sin''| = 1.84e-8;
 *   table rounding (1.1e-16) and reduction (9e-14) are below 1e-12.
 * On the DCT angles, theta = (pi/2) (2n + 1) k / N with N in {8, 64, 256} dividing 4096, so every angle falls on
 *   a table node up to the rounding of t: the interpolation error vanishes and only the reduction rounding
 *   remains (measured 9e-14). The time still includes the interpolation. The table size was kept on purpose
 *   (lab notebook, 2026-11-08).
 */
#include <math.h>

#include "../trig.h"
#include "tables.h"

/* sin(u * (pi/2) / LUT_SIZE) for u in [0, LUT_SIZE], by linear interpolation. */
static double interpolate(double u)
{
    int i = (int)u;
    if (i >= LUT_SIZE) {
        i = LUT_SIZE - 1;
    }
    double frac = u - i;
    return LUT_SIN[i] + frac * (LUT_SIN[i + 1] - LUT_SIN[i]);
}

/* sin(x + q0 * pi/2). */
static double lut_eval(double x, int q0)
{
    double t = x * INV_PIO2;
    double whole = floor(t);
    double u = (t - whole) * LUT_SIZE;
    int q = (int)(((long long)whole + q0) & 3);
    switch (q) {
    case 0: return interpolate(u);
    case 1: return interpolate(LUT_SIZE - u);
    case 2: return -interpolate(u);
    default: return -interpolate(LUT_SIZE - u);
    }
}

static double lut_sin(double x)
{
    return lut_eval(x, 0);
}

static double lut_cos(double x)
{
    return lut_eval(x, 1);
}

const struct trig_impl trig_impl_lut = {"lut", lut_sin, lut_cos, 1.9e-8};
