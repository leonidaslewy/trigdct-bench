/*
 * libm: sin and cos from <math.h>, with nothing around them.
 * Method, reduction and kernel domain: those of the system libm (glibc on Linux, Apple libm on macOS).
 * tol_abs = 2.3e-16: glibc documents at most 1 ulp of error for sin and cos; for |y| <= 1 one ulp is at most
 *   2^-52 = 2.2e-16.
 */
#include <math.h>

#include "../trig.h"

static double libm_sin(double x)
{
    return sin(x);
}

static double libm_cos(double x)
{
    return cos(x);
}

const struct trig_impl trig_impl_libm = {"libm", libm_sin, libm_cos, 2.3e-16};
