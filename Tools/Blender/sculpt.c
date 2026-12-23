// Turns a list of soft shapes into one smooth surface (naive surface nets).
// Build: cc -O3 -march=native -ffast-math -shared -fPIC sculpt.c -o sculpt.so -lm
#include <math.h>
#include <stdlib.h>
#include <string.h>

typedef struct {
    int type;   // 0 tapered capsule along z, 1 ellipsoid, 2 rounded box, 3 ring around z, 4 capped cone along z
    int op;     // 0 add, 1 cut away, 2 keep only inside
    int mat;
    float k;    // how softly it melts into what came before
    float m[12];// world to local: rotation then divided by scale
    float s;    // smallest scale, corrects distances
    float p[6];
    float reach;// radius of influence around c
    float c[3];
} Shape;

static inline float len2(float x, float y) { return sqrtf(x * x + y * y); }
static inline float len3(float x, float y, float z) { return sqrtf(x * x + y * y + z * z); }
static inline float clampf(float v, float a, float b) { return v < a ? a : (v > b ? b : v); }

static float distance_to(const Shape *q, float wx, float wy, float wz) {
    const float *m = q->m, *p = q->p;
    float x = m[0] * wx + m[1] * wy + m[2] * wz + m[3];
    float y = m[4] * wx + m[5] * wy + m[6] * wz + m[7];
    float z = m[8] * wx + m[9] * wy + m[10] * wz + m[11];
    float d;
    switch (q->type) {
    case 0: { // round cone, p = height, r1, r2
        float h = p[0], r1 = p[1], r2 = p[2];
        float b = (r1 - r2) / (h > 1e-5f ? h : 1e-5f);
        if (b > 0.999f) b = 0.999f;
        if (b < -0.999f) b = -0.999f;
        float a = sqrtf(1 - b * b);
        float qx = len2(x, y), qy = z;
        float k = -b * qx + a * qy;
        if (k < 0) d = len2(qx, qy) - r1;
        else if (k > a * h) d = len2(qx, qy - h) - r2;
        else d = qx * a + qy * b - r1;
        break;
    }
    case 1: { // ellipsoid
        float k0 = len3(x / p[0], y / p[1], z / p[2]);
        float k1 = len3(x / (p[0] * p[0]), y / (p[1] * p[1]), z / (p[2] * p[2]));
        d = k1 > 1e-6f ? k0 * (k0 - 1) / k1 : -fminf(p[0], fminf(p[1], p[2]));
        break;
    }
    case 2: { // rounded box, p = half sizes, rounding
        float ax = fabsf(x) - p[0] + p[3], ay = fabsf(y) - p[1] + p[3], az = fabsf(z) - p[2] + p[3];
        float ox = fmaxf(ax, 0), oy = fmaxf(ay, 0), oz = fmaxf(az, 0);
        d = len3(ox, oy, oz) + fminf(fmaxf(ax, fmaxf(ay, az)), 0) - p[3];
        break;
    }
    case 3: { // ring, p = big radius, small radius
        d = len2(len2(x, y) - p[0], z) - p[1];
        break;
    }
    default: { // capped cone from z = 0 to h with radii r1, r2, rounding r
        float h = p[0] * 0.5f, r1 = p[1] - p[3], r2 = p[2] - p[3], r = p[3];
        h -= r;
        float qx = len2(x, y), qy = z - p[0] * 0.5f;
        float k1x = r2, k1y = h, k2x = r2 - r1, k2y = 2 * h;
        float cax = qx - fminf(qx, qy < 0 ? r1 : r2), cay = fabsf(qy) - h;
        float t = clampf(((k1x - qx) * k2x + (k1y - qy) * k2y) / (k2x * k2x + k2y * k2y), 0, 1);
        float cbx = qx - k1x + k2x * t, cby = qy - k1y + k2y * t;
        float s = (cbx < 0 && cay < 0) ? -1 : 1;
        d = s * sqrtf(fminf(cax * cax + cay * cay, cbx * cbx + cby * cby)) - r;
        break;
    }
    }
    return d * q->s;
}

static inline float soft_min(float a, float b, float k) {
    if (k <= 1e-4f) return a < b ? a : b;
    float h = k - fabsf(a - b);
    if (h <= 0) return a < b ? a : b;
    h /= k;
    return (a < b ? a : b) - h * h * h * k * (1.0f / 6.0f);
}

static inline float join(float d, float e, const Shape *q) {
    if (q->op == 0) return soft_min(d, e, q->k);
    if (q->op == 1) return -soft_min(-d, e, q->k);
    return -soft_min(-d, -e, q->k);
}

static float whole(const Shape *shapes, int n, float x, float y, float z) {
    float d = 1e6f;
    for (int i = 0; i < n; i++) d = join(d, distance_to(&shapes[i], x, y, z), &shapes[i]);
    return d;
}

// Returns the number of vertices, or a negative number when the buffers are too small.
int sculpt(const Shape *shapes, int n, const float *low, const float *high, float cell,
           float *verts, float *normals, int *vmat, int max_verts, int *quads, int max_quads, int *quad_count) {
    int nx = (int)ceilf((high[0] - low[0]) / cell) + 1, ny = (int)ceilf((high[1] - low[1]) / cell) + 1,
        nz = (int)ceilf((high[2] - low[2]) / cell) + 1;
    size_t total = (size_t)nx * ny * nz;
    float *grid = malloc(total * sizeof(float));
    int *index = malloc(total * sizeof(int));
    for (size_t i = 0; i < total; i++) { grid[i] = 1e6f; index[i] = -1; }
    #define AT(x, y, z) ((size_t)(x) + (size_t)nx * ((size_t)(y) + (size_t)ny * (size_t)(z)))
    for (int s = 0; s < n; s++) {
        const Shape *q = &shapes[s];
        float reach = q->reach + q->k + cell * 3;
        int x0 = 0, x1 = nx - 1, y0 = 0, y1 = ny - 1, z0 = 0, z1 = nz - 1;
        if (q->op != 2) {
            x0 = (int)fmaxf(0, floorf((q->c[0] - reach - low[0]) / cell)); x1 = (int)fminf(nx - 1, ceilf((q->c[0] + reach - low[0]) / cell));
            y0 = (int)fmaxf(0, floorf((q->c[1] - reach - low[1]) / cell)); y1 = (int)fminf(ny - 1, ceilf((q->c[1] + reach - low[1]) / cell));
            z0 = (int)fmaxf(0, floorf((q->c[2] - reach - low[2]) / cell)); z1 = (int)fminf(nz - 1, ceilf((q->c[2] + reach - low[2]) / cell));
        }
        for (int z = z0; z <= z1; z++)
            for (int y = y0; y <= y1; y++) {
                float *row = &grid[AT(0, y, z)];
                float wy = low[1] + y * cell, wz = low[2] + z * cell;
                for (int x = x0; x <= x1; x++)
                    row[x] = join(row[x], distance_to(q, low[0] + x * cell, wy, wz), q);
            }
    }
    int count = 0;
    static const int corner[8][3] = {{0,0,0},{1,0,0},{0,1,0},{1,1,0},{0,0,1},{1,0,1},{0,1,1},{1,1,1}};
    static const int edge[12][2] = {{0,1},{2,3},{4,5},{6,7},{0,2},{1,3},{4,6},{5,7},{0,4},{1,5},{2,6},{3,7}};
    for (int z = 0; z < nz - 1; z++)
        for (int y = 0; y < ny - 1; y++)
            for (int x = 0; x < nx - 1; x++) {
                float v[8]; int inside = 0;
                for (int i = 0; i < 8; i++) {
                    v[i] = grid[AT(x + corner[i][0], y + corner[i][1], z + corner[i][2])];
                    if (v[i] < 0) inside++;
                }
                if (inside == 0 || inside == 8) continue;
                float px = 0, py = 0, pz = 0; int crossings = 0;
                for (int e = 0; e < 12; e++) {
                    float a = v[edge[e][0]], b = v[edge[e][1]];
                    if ((a < 0) == (b < 0)) continue;
                    float t = a / (a - b);
                    const int *ca = corner[edge[e][0]], *cb = corner[edge[e][1]];
                    px += ca[0] + t * (cb[0] - ca[0]); py += ca[1] + t * (cb[1] - ca[1]); pz += ca[2] + t * (cb[2] - ca[2]);
                    crossings++;
                }
                if (count >= max_verts) { free(grid); free(index); return -1; }
                verts[count * 3] = low[0] + (x + px / crossings) * cell;
                verts[count * 3 + 1] = low[1] + (y + py / crossings) * cell;
                verts[count * 3 + 2] = low[2] + (z + pz / crossings) * cell;
                index[AT(x, y, z)] = count++;
            }
    int q = 0;
    for (int z = 1; z < nz - 1; z++)
        for (int y = 1; y < ny - 1; y++)
            for (int x = 1; x < nx - 1; x++) {
                float a = grid[AT(x, y, z)];
                for (int axis = 0; axis < 3; axis++) {
                    float b = grid[AT(x + (axis == 0), y + (axis == 1), z + (axis == 2))];
                    if ((a < 0) == (b < 0)) continue;
                    int i0, i1, i2, i3;
                    if (axis == 0) { i0 = index[AT(x, y - 1, z - 1)]; i1 = index[AT(x, y, z - 1)]; i2 = index[AT(x, y, z)]; i3 = index[AT(x, y - 1, z)]; }
                    else if (axis == 1) { i0 = index[AT(x - 1, y, z - 1)]; i1 = index[AT(x - 1, y, z)]; i2 = index[AT(x, y, z)]; i3 = index[AT(x, y, z - 1)]; }
                    else { i0 = index[AT(x - 1, y - 1, z)]; i1 = index[AT(x, y - 1, z)]; i2 = index[AT(x, y, z)]; i3 = index[AT(x - 1, y, z)]; }
                    if (i0 < 0 || i1 < 0 || i2 < 0 || i3 < 0) continue;
                    if (q >= max_quads) { free(grid); free(index); return -2; }
                    if (a < 0) { quads[q * 4] = i0; quads[q * 4 + 1] = i1; quads[q * 4 + 2] = i2; quads[q * 4 + 3] = i3; }
                    else { quads[q * 4] = i3; quads[q * 4 + 1] = i2; quads[q * 4 + 2] = i1; quads[q * 4 + 3] = i0; }
                    q++;
                }
            }
    *quad_count = q;
    // Settle the points onto the true surface, and read off normals and materials there.
    float h = cell * 0.35f;
    for (int i = 0; i < count; i++) {
        float *v = &verts[i * 3], *g = &normals[i * 3];
        for (int pass = 0; pass < 2; pass++) {
            float d = whole(shapes, n, v[0], v[1], v[2]);
            float gx = whole(shapes, n, v[0] + h, v[1], v[2]) - whole(shapes, n, v[0] - h, v[1], v[2]);
            float gy = whole(shapes, n, v[0], v[1] + h, v[2]) - whole(shapes, n, v[0], v[1] - h, v[2]);
            float gz = whole(shapes, n, v[0], v[1], v[2] + h) - whole(shapes, n, v[0], v[1], v[2] - h);
            float l = len3(gx, gy, gz);
            if (l < 1e-9f) { g[0] = 0; g[1] = 0; g[2] = 1; break; }
            g[0] = gx / l; g[1] = gy / l; g[2] = gz / l;
            if (pass == 0) {
                float slope = l / (2 * h);
                float move = clampf(d / fmaxf(slope, 0.4f), -cell * 0.6f, cell * 0.6f);
                v[0] -= g[0] * move; v[1] -= g[1] * move; v[2] -= g[2] * move;
            }
        }
        float best = 1e9f; int mat = 0;
        for (int s = 0; s < n; s++) {
            if (shapes[s].op != 0) continue;
            float e = distance_to(&shapes[s], v[0], v[1], v[2]);
            if (e < best) { best = e; mat = shapes[s].mat; }
        }
        vmat[i] = mat;
    }
    free(grid); free(index);
    return count;
}
