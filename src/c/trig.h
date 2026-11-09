#ifndef TRIG_H
#define TRIG_H

#include <stddef.h>

typedef double (*trig_fn)(double);

/* One trigonometric implementation: name, sin, cos and the maximum absolute error it promises. */
struct trig_impl {
    const char *name;
    trig_fn sin;
    trig_fn cos;
    double tol_abs;
};

extern const struct trig_impl trig_impl_libm;
extern const struct trig_impl trig_impl_taylor;
extern const struct trig_impl trig_impl_cordic;
extern const struct trig_impl trig_impl_lut;
extern const struct trig_impl trig_impl_bhaskara;
extern const struct trig_impl trig_impl_minimax;

/* All implementations, in the order libm, taylor, cordic, lut, bhaskara, minimax. */
extern const struct trig_impl *const trig_registry[];
extern const size_t trig_registry_len;

/* Returns the implementation with this name, or NULL. */
const struct trig_impl *trig_find(const char *name);

#endif
