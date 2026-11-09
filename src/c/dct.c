#include <math.h>
#include <stdlib.h>

#include "dct.h"

double dct_angle(int n, int k, int big_n)
{
    return M_PI * (2 * n + 1) * k / (2.0 * big_n);
}

static double alpha(int k, int big_n)
{
    return k == 0 ? sqrt(1.0 / big_n) : sqrt(2.0 / big_n);
}

void dct2(const double *x, double *big_x, int big_n, trig_fn cosf)
{
    for (int k = 0; k < big_n; k++) {
        double acc = 0.0;
        for (int n = 0; n < big_n; n++) {
            acc += x[n] * cosf(dct_angle(n, k, big_n));
        }
        big_x[k] = alpha(k, big_n) * acc;
    }
}

void dct3(const double *big_x, double *x, int big_n, trig_fn cosf)
{
    for (int n = 0; n < big_n; n++) {
        double acc = 0.0;
        for (int k = 0; k < big_n; k++) {
            acc += alpha(k, big_n) * big_x[k] * cosf(dct_angle(n, k, big_n));
        }
        x[n] = acc;
    }
}

typedef void (*transform_1d)(const double *, double *, int, trig_fn);

static void rows(const double *in, double *out, int big_n, trig_fn cosf, transform_1d f)
{
    for (int i = 0; i < big_n; i++) {
        f(&in[i * big_n], &out[i * big_n], big_n, cosf);
    }
}

static void columns(const double *in, double *out, int big_n, trig_fn cosf, transform_1d f, double *col)
{
    double *col_out = col + big_n;
    for (int j = 0; j < big_n; j++) {
        for (int i = 0; i < big_n; i++) {
            col[i] = in[i * big_n + j];
        }
        f(col, col_out, big_n, cosf);
        for (int i = 0; i < big_n; i++) {
            out[i * big_n + j] = col_out[i];
        }
    }
}

void dct2_2d(const double *in, double *out, int big_n, trig_fn cosf, double *work)
{
    double *tmp = work;
    double *col = work + big_n * big_n;
    rows(in, tmp, big_n, cosf, dct2);
    columns(tmp, out, big_n, cosf, dct2, col);
}

void dct3_2d(const double *in, double *out, int big_n, trig_fn cosf, double *work)
{
    double *tmp = work;
    double *col = work + big_n * big_n;
    columns(in, tmp, big_n, cosf, dct3, col);
    rows(tmp, out, big_n, cosf, dct3);
}

static int min_int(int a, int b)
{
    return a < b ? a : b;
}

int image_roundtrip(const double *img, double *rec, int width, int height, int big_n, trig_fn cosf)
{
    size_t block_size = (size_t)big_n * big_n;
    double *block = malloc(sizeof(double) * (3 * block_size + 2 * big_n));
    if (block == NULL) {
        return -1;
    }
    double *coef = block + block_size;
    double *work = coef + block_size;

    for (int by = 0; by < height; by += big_n) {
        for (int bx = 0; bx < width; bx += big_n) {
            for (int i = 0; i < big_n; i++) {
                int r = min_int(by + i, height - 1);
                for (int j = 0; j < big_n; j++) {
                    int c = min_int(bx + j, width - 1);
                    block[i * big_n + j] = img[(size_t)r * width + c];
                }
            }
            dct2_2d(block, coef, big_n, cosf, work);
            dct3_2d(coef, block, big_n, cosf, work);
            for (int i = 0; i < big_n && by + i < height; i++) {
                for (int j = 0; j < big_n && bx + j < width; j++) {
                    rec[(size_t)(by + i) * width + (bx + j)] = block[i * big_n + j];
                }
            }
        }
    }
    free(block);
    return 0;
}
