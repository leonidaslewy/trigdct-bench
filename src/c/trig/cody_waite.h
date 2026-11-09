#ifndef CODY_WAITE_H
#define CODY_WAITE_H

#include <math.h>

#include "tables.h"

/*
 * Cody-Waite reduction by pi/2, for the implementations whose kernel works on [-pi/4, pi/4].
 * Returns r = x - n * pi/2 with n = nearest integer to x * 2/pi, and stores n mod 4 in *quadrant.
 * n * PIO2_1 and n * PIO2_2 are exact for |n| < 2^20 (33-bit constants), and x - n * PIO2_1 is exact by
 * Sterbenz's lemma, so the error is about one rounding of r. nearbyint() is exact.
 */
static inline double reduce_pio2(double x, int *quadrant)
{
    double n = nearbyint(x * INV_PIO2);
    double r = x - n * PIO2_1;
    r = r - n * PIO2_2;
    r = r - n * PIO2_2T;
    *quadrant = (int)((long long)n & 3);
    return r;
}

#endif
