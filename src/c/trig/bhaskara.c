/*
 * Bhaskara: the rational approximation of Bhaskara I (7th century),
 *   sin(r) ~ 16 r (pi - r) / (5 pi^2 - 4 r (pi - r)) for r in [0, pi].
 * Parameters: none.
 * Argument reduction: x = m pi + r with m = floor(x / pi) and r in [0, pi), computed with pi in three parts
 *   (Cody-Waite, tables.h); the sign is (-1)^m. cos(x) = sin(x + pi/2), with m = floor(x / pi + 1/2).
 * Kernel domain: [0, pi].
 * tol_abs = 1.7e-3: the approximation itself errs by at most 1.63e-3 on [0, pi]; rounding is negligible.
 */
#include <math.h>

#include "../trig.h"
#include "tables.h"

static double kernel(double r)
{
    double p = r * (PI_D - r);
    return 16.0 * p / (FIVE_PI_SQ - 4.0 * p);
}

/* x - m pi, with the product exact for the leading parts. */
static double reduce_pi(double x, double m)
{
    double r = x - m * PI_1;
    r = r - m * PI_2;
    return r - m * PI_2T;
}

static double sign_of(double m)
{
    return ((long long)m & 1) ? -1.0 : 1.0;
}

static double bhaskara_sin(double x)
{
    double m = floor(x * INV_PI);
    return sign_of(m) * kernel(reduce_pi(x, m));
}

static double bhaskara_cos(double x)
{
    double m = floor(x * INV_PI + 0.5);
    return sign_of(m) * kernel(reduce_pi(x, m) + PIO2_D);
}

const struct trig_impl trig_impl_bhaskara = {"bhaskara", bhaskara_sin, bhaskara_cos, 1.7e-3};
