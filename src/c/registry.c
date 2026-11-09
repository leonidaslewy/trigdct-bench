#include <string.h>

#include "trig.h"

const struct trig_impl *const trig_registry[] = {
    &trig_impl_libm, &trig_impl_taylor, &trig_impl_cordic, &trig_impl_lut, &trig_impl_bhaskara, &trig_impl_minimax,
};

const size_t trig_registry_len = sizeof trig_registry / sizeof trig_registry[0];

const struct trig_impl *trig_find(const char *name)
{
    for (size_t i = 0; i < trig_registry_len; i++) {
        if (strcmp(trig_registry[i]->name, name) == 0) {
            return trig_registry[i];
        }
    }
    return NULL;
}
