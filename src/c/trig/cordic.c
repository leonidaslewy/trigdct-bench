/*
 * CORDIC: rotation mode in floating point. The vector (K, 0) is rotated by +-atan(2^-i), i = 0..55, until the
 * residual angle is below atan(2^-55); the result is (cos r, sin r).
 * Parameters: 56 iterations (one bit per iteration, the last below one ulp), gain K and atan(2^-i) in tables.h.
 * Argument reduction: Cody-Waite by pi/2 (cody_waite.h); CORDIC converges for |r| <= 1.74, so [-pi/4, pi/4]
 *   is inside its domain.
 * Kernel domain: [-pi/4, pi/4].
 * tol_abs = 1.5e-14: each iteration rounds one addition in x and in y (the multiplications by 2^-i are exact),
 *   at most ulp(1)/2 each, amplified by at most 1.65 (growth of the vector): 56 * 1.1e-16 * 1.65 = 1.0e-14;
 *   the 56 angle subtractions add at most 56 * ulp(1)/2 = 3.1e-15; the final residual is below 2^-55.
 */
#include "../trig.h"
#include "cody_waite.h"

static void kernel(double r, double *s, double *c)
{
    double x = CORDIC_GAIN;
    double y = 0.0;
    double z = r;
    for (int i = 0; i < CORDIC_ITER; i++) {
        double xs = x * CORDIC_POW2[i];
        double ys = y * CORDIC_POW2[i];
        if (z >= 0.0) {
            x -= ys;
            y += xs;
            z -= CORDIC_ATAN[i];
        } else {
            x += ys;
            y -= xs;
            z += CORDIC_ATAN[i];
        }
    }
    *s = y;
    *c = x;
}

static double cordic_sin(double x)
{
    int q;
    double s, c;
    kernel(reduce_pio2(x, &q), &s, &c);
    switch (q) {
    case 0: return s;
    case 1: return c;
    case 2: return -s;
    default: return -c;
    }
}

static double cordic_cos(double x)
{
    int q;
    double s, c;
    kernel(reduce_pio2(x, &q), &s, &c);
    switch (q) {
    case 0: return c;
    case 1: return -s;
    case 2: return -c;
    default: return s;
    }
}

const struct trig_impl trig_impl_cordic = {"cordic", cordic_sin, cordic_cos, 1.5e-14};
