#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "io.h"

enum { LINE_MAX_LEN = 512, MAX_FIELDS = 8 };

/* Splits a CSV line in place; returns the number of fields. */
static int split_fields(char *line, char **fields)
{
    line[strcspn(line, "\r\n")] = '\0';
    int count = 0;
    char *p = line;
    while (count < MAX_FIELDS) {
        fields[count++] = p;
        char *comma = strchr(p, ',');
        if (comma == NULL) {
            break;
        }
        *comma = '\0';
        p = comma + 1;
    }
    return count;
}

static int parse_double(const char *s, double *out)
{
    char *end;
    *out = strtod(s, &end);
    return (end == s || *end != '\0') ? -1 : 0;
}

static int parse_index(const char *s, int limit, int *out)
{
    char *end;
    long v = strtol(s, &end, 10);
    if (end == s || *end != '\0' || v < 0 || v >= limit) {
        return -1;
    }
    *out = (int)v;
    return 0;
}

static FILE *open_csv(const char *path, char *line)
{
    FILE *f = fopen(path, "r");
    if (f == NULL) {
        fprintf(stderr, "cannot open %s\n", path);
        return NULL;
    }
    if (fgets(line, LINE_MAX_LEN, f) == NULL) {
        fprintf(stderr, "empty file %s\n", path);
        fclose(f);
        return NULL;
    }
    return f;
}

int read_signal(int big_n, const char *name, double *x)
{
    char path[256], line[LINE_MAX_LEN];
    char *fields[MAX_FIELDS];
    snprintf(path, sizeof path, "data/inputs/signals_n%d.csv", big_n);
    FILE *f = open_csv(path, line);
    if (f == NULL) {
        return -1;
    }
    int found = 0;
    while (fgets(line, sizeof line, f) != NULL) {
        if (split_fields(line, fields) < 3 || strcmp(fields[0], name) != 0) {
            continue;
        }
        int idx;
        if (parse_index(fields[1], big_n, &idx) != 0 || parse_double(fields[2], &x[idx]) != 0) {
            fprintf(stderr, "malformed line in %s\n", path);
            fclose(f);
            return -1;
        }
        found++;
    }
    fclose(f);
    if (found != big_n) {
        fprintf(stderr, "signal %s in %s has %d samples, expected %d\n", name, path, found, big_n);
        return -1;
    }
    return 0;
}

void free_trig_ref(struct trig_ref *ref)
{
    free(ref->theta);
    free(ref->sin_hi);
    free(ref->sin_lo);
    free(ref->cos_hi);
    free(ref->cos_lo);
    memset(ref, 0, sizeof *ref);
}

int read_trig_ref(int big_n, struct trig_ref *ref)
{
    char path[256], line[LINE_MAX_LEN];
    char *fields[MAX_FIELDS];
    snprintf(path, sizeof path, "data/reference/trig_n%d.csv", big_n);
    memset(ref, 0, sizeof *ref);
    FILE *f = open_csv(path, line);
    if (f == NULL) {
        return -1;
    }
    /* At most N^2 distinct angles. */
    size_t cap = (size_t)big_n * big_n;
    double **cols[5] = {&ref->theta, &ref->sin_hi, &ref->sin_lo, &ref->cos_hi, &ref->cos_lo};
    for (int c = 0; c < 5; c++) {
        *cols[c] = malloc(sizeof(double) * cap);
        if (*cols[c] == NULL) {
            fprintf(stderr, "out of memory reading %s\n", path);
            fclose(f);
            free_trig_ref(ref);
            return -1;
        }
    }
    while (fgets(line, sizeof line, f) != NULL) {
        if (ref->count >= cap || split_fields(line, fields) != 6) {
            fprintf(stderr, "malformed %s\n", path);
            fclose(f);
            free_trig_ref(ref);
            return -1;
        }
        for (int c = 0; c < 5; c++) {
            if (parse_double(fields[c + 1], &(*cols[c])[ref->count]) != 0) {
                fprintf(stderr, "malformed number in %s\n", path);
                fclose(f);
                free_trig_ref(ref);
                return -1;
            }
        }
        ref->count++;
    }
    fclose(f);
    return 0;
}

int read_dct_ref(int big_n, const char *name, double *hi, double *lo)
{
    char path[256], line[LINE_MAX_LEN];
    char *fields[MAX_FIELDS];
    snprintf(path, sizeof path, "data/reference/dct_n%d.csv", big_n);
    FILE *f = open_csv(path, line);
    if (f == NULL) {
        return -1;
    }
    int found = 0;
    while (fgets(line, sizeof line, f) != NULL) {
        if (split_fields(line, fields) != 4 || strcmp(fields[0], name) != 0) {
            continue;
        }
        int k;
        if (parse_index(fields[1], big_n, &k) != 0 || parse_double(fields[2], &hi[k]) != 0 ||
            parse_double(fields[3], &lo[k]) != 0) {
            fprintf(stderr, "malformed line in %s\n", path);
            fclose(f);
            return -1;
        }
        found++;
    }
    fclose(f);
    if (found != big_n) {
        fprintf(stderr, "signal %s in %s has %d coefficients, expected %d\n", name, path, found, big_n);
        return -1;
    }
    return 0;
}

/* Reads the next header integer of a PGM, skipping whitespace and comments. */
static int pgm_int(FILE *f, int *out)
{
    int c = fgetc(f);
    while (c == '#' || c == ' ' || c == '\t' || c == '\n' || c == '\r') {
        if (c == '#') {
            while (c != '\n' && c != EOF) {
                c = fgetc(f);
            }
        }
        c = fgetc(f);
    }
    if (c < '0' || c > '9') {
        return -1;
    }
    int v = 0;
    while (c >= '0' && c <= '9') {
        v = v * 10 + (c - '0');
        c = fgetc(f);
    }
    *out = v; /* c is the single whitespace after the number */
    return 0;
}

/* Reads an 8-bit binary PNM with the given magic digit ('5' = PGM, '6' = PPM) and channels per pixel. */
static double *read_pnm(const char *path, char magic, int channels, int *width, int *height)
{
    FILE *f = fopen(path, "rb");
    if (f == NULL) {
        fprintf(stderr, "cannot open %s\n", path);
        return NULL;
    }
    int maxval;
    if (fgetc(f) != 'P' || fgetc(f) != magic || pgm_int(f, width) != 0 || pgm_int(f, height) != 0 ||
        pgm_int(f, &maxval) != 0 || maxval != 255 || *width <= 0 || *height <= 0) {
        fprintf(stderr, "%s is not an 8-bit binary %s\n", path, magic == '5' ? "PGM" : "PPM");
        fclose(f);
        return NULL;
    }
    size_t count = (size_t)*width * *height * channels;
    unsigned char *raw = malloc(count);
    double *img = malloc(sizeof(double) * count);
    if (raw == NULL || img == NULL || fread(raw, 1, count, f) != count) {
        fprintf(stderr, "cannot read the pixels of %s\n", path);
        free(raw);
        free(img);
        fclose(f);
        return NULL;
    }
    for (size_t i = 0; i < count; i++) {
        img[i] = raw[i];
    }
    free(raw);
    fclose(f);
    return img;
}

static int write_pnm(const char *path, char magic, int channels, int width, int height,
                     const unsigned char *pixels)
{
    FILE *f = fopen(path, "wb");
    if (f == NULL) {
        fprintf(stderr, "cannot create %s\n", path);
        return -1;
    }
    size_t count = (size_t)width * height * channels;
    int ok = fprintf(f, "P%c\n%d %d\n255\n", magic, width, height) > 0 && fwrite(pixels, 1, count, f) == count;
    if (fclose(f) != 0 || !ok) {
        fprintf(stderr, "cannot write %s\n", path);
        return -1;
    }
    return 0;
}

double *read_pgm(const char *path, int *width, int *height)
{
    return read_pnm(path, '5', 1, width, height);
}

int write_pgm(const char *path, int width, int height, const unsigned char *pixels)
{
    return write_pnm(path, '5', 1, width, height, pixels);
}

double *read_ppm(const char *path, int *width, int *height)
{
    return read_pnm(path, '6', 3, width, height);
}

int write_ppm(const char *path, int width, int height, const unsigned char *pixels)
{
    return write_pnm(path, '6', 3, width, height, pixels);
}
