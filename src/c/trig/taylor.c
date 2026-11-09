/*
 * Taylor: Maclaurin polynomials of sin and cos evaluated with Horner's rule.
 * Parameters: sin up to degree 17 and cos up to degree 16 (coefficients (-1)^m / n! in tables.h), the lowest
 *   degrees whose truncation error is below one ulp on the kernel domain.
 * Argument reduction: Cody-Waite by pi/2 (cody_waite.h).
 * Kernel domain: [-pi/4, pi/4].
 * tol_abs = 4.5e-16: truncation at |r| = pi/4 is |r|^19/19! = 8.2e-20 for sin and |r|^18/18! = 2.0e-18 for
 *   cos; Horner rounding plus the reduction error stay within 2 ulp(1) = 4.4e-16.
 */
#include "../trig.h"
#include "cody_waite.h"

static double kernel_sin(double r)
{
    double s = r * r;
    double p = TAYLOR_SIN[TAYLOR_TERMS - 1];
    for (int m = TAYLOR_TERMS - 2; m >= 0; m--) {
        p = p * s + TAYLOR_SIN[m];
    }
    return r + r * s * p;
}

static double kernel_cos(double r)
{
    double s = r * r;
    double p = TAYLOR_COS[TAYLOR_TERMS - 1];
    for (int m = TAYLOR_TERMS - 2; m >= 0; m--) {
        p = p * s + TAYLOR_COS[m];
    }
    return 1.0 + s * p;
}

static double taylor_sin(double x)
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

static double taylor_cos(double x)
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

const struct trig_impl trig_impl_taylor = {"taylor", taylor_sin, taylor_cos, 4.5e-16};
