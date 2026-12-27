// The paint engine of the Fika look. Plain C with no Apple frameworks, so that the pictures can
// be tested on any computer. All pictures are premultiplied RGBA, 8 bits per channel, and the
// tiles repeat with no seam.
#include <math.h>
#include <stdint.h>
#include <stdlib.h>

// The settings of the Fika look. The theme uses them until the launcher stores other values.
#define FIKA_SURFACE 1.0
#define FIKA_GAMMA 0.62
#define FIKA_CONTRAST 8.0
#define FIKA_PAINT 0.8
#define FIKA_TINT "1.0,0.975,0.925"
#define WASH_SIZE 1024
#define GRAIN_SIZE 512
#define BLOOM_WIDTH 480
#define BLOOM_HEIGHT 300
// The color of text, a warm brown black like walnut ink.
static const double INK[3] = { 0.17, 0.13, 0.12 };
// The color where a wash is thin and the paper shows through.
static const double PAPER[3] = { 1, 0.975, 0.93 };

static inline uint32_t hashCell(int x, int y, uint32_t seed) {
   uint32_t h = (uint32_t)x * 374761393u + (uint32_t)y * 668265263u + seed * 2246822519u;

   h = (h ^ (h >> 13)) * 1274126177u;
   return h ^ (h >> 16);
}

static inline double cellValue(int x, int y, int period, uint32_t seed) {
   return (hashCell(((x % period) + period) % period, ((y % period) + period) % period, seed) & 0xffff) / 65535.0;
}

/**
 * Returns smooth noise that repeats after the given number of cells.
 *
 * @param x double - the position in cells
 * @param y double - the position in cells
 * @param period int - the number of cells before the noise repeats
 * @param seed uint32_t - selects a pattern
 * @return double - a value from 0 to 1
 */
static inline double tileNoise(double x, double y, int period, uint32_t seed) {
   int ix = (int)floor(x), iy = (int)floor(y);
   double fx = x - ix, fy = y - iy;
   double sx = fx * fx * (3 - 2 * fx), sy = fy * fy * (3 - 2 * fy);
   double top = cellValue(ix, iy, period, seed) * (1 - sx) + cellValue(ix + 1, iy, period, seed) * sx;
   double low = cellValue(ix, iy + 1, period, seed) * (1 - sx) + cellValue(ix + 1, iy + 1, period, seed) * sx;

   return top * (1 - sy) + low * sy;
}

// Four layers of tileNoise, each with twice the detail and half the weight.
static inline double cloudNoise(double u, double v, int cells, uint32_t seed) {
   double sum = 0, weight = 0.5;

   for (int i = 0; i < 4; i++) {
      sum += weight * tileNoise(u * cells, v * cells, cells, seed + (uint32_t)i);
      cells *= 2;
      weight *= 0.5;
   }
   return sum / 0.9375;
}

static inline double smoothRange(double low, double high, double x) {
   double t = fmin(1, fmax(0, (x - low) / (high - low)));

   return t * t * (3 - 2 * t);
}

static inline void putPixel(uint8_t *px, const double *rgb, double alpha) {
   for (int c = 0; c < 3; c++) {
      px[c] = (uint8_t)lround(rgb[c] * alpha * 255);
   }
   px[3] = (uint8_t)lround(alpha * 255);
}

/**
 * Paints the wash tile that lies over a region. Thin areas show the paper, pools and the rims of
 * dried puddles are dark. It has no hue of its own, so each region keeps its track color.
 *
 * @param strength double - the amount of paint texture, from 0 to 1
 * @return uint8_t * - WASH_SIZE squared pixels, which the caller must free
 */
static uint8_t *createWash(double strength) {
   uint8_t *out = malloc(WASH_SIZE * WASH_SIZE * 4);

   for (int y = 0; out && y < WASH_SIZE; y++) {
      for (int x = 0; x < WASH_SIZE; x++) {
         double u = (double)x / WASH_SIZE, v = (double)y / WASH_SIZE;
         // The first noise bends the second, which gives the feathered edges of wet paint.
         double bendX = cloudNoise(u, v, 6, 11) - 0.5, bendY = cloudNoise(u, v, 6, 29) - 0.5;
         double pigment = cloudNoise(u + bendX * 0.12, v + bendY * 0.12, 5, 47);
         double rim = exp(-pow((pigment - 0.6) / 0.009, 2));
         double grain = tileNoise(u * 512, v * 512, 512, 71) - 0.5;
         double level = (pigment - 0.5) * 2 + grain * 0.1;
         // Wide ranges, because narrow ones give flat patches with hard borders, like camouflage.
         double lift = smoothRange(-0.1, 1, -level) * 0.62 * strength;
         double pool = (smoothRange(-0.1, 1, level) * 0.2 + rim * 0.05) * strength;

         putPixel(out + (y * WASH_SIZE + x) * 4, lift > pool ? PAPER : INK, fabs(lift - pool));
      }
   }
   return out;
}

/**
 * Paints the paper tile that lies over a window. The tooth of cold pressed paper is made from
 * the slope of the noise, as light from the top left would show it.
 *
 * @param strength double - the amount of grain, from 0 to 1
 * @return uint8_t * - GRAIN_SIZE squared pixels, which the caller must free
 */
static uint8_t *createGrain(double strength) {
   static const double shade[3] = { 0.36, 0.26, 0.16 };
   static const double white[3] = { 1, 1, 1 };
   uint8_t *out = malloc(GRAIN_SIZE * GRAIN_SIZE * 4);

   for (int y = 0; out && y < GRAIN_SIZE; y++) {
      for (int x = 0; x < GRAIN_SIZE; x++) {
         double u = (double)x / GRAIN_SIZE, v = (double)y / GRAIN_SIZE, step = 0.75 / GRAIN_SIZE;
         double slope = cloudNoise(u + step, v + step, 128, 5) - cloudNoise(u - step, v - step, 128, 5);
         double mottle = cloudNoise(u, v, 7, 17) - 0.5;
         double level = slope * 0.16 + mottle * 0.06;

         putPixel(out + (y * GRAIN_SIZE + x) * 4, level > 0 ? shade : white, fmin(0.13, fabs(level)) * strength);
      }
   }
   return out;
}

/**
 * Paints the large soft washes at the corners of a window. The picture is stretched to the
 * window, and the center stays clear.
 *
 * @param strength double - the amount of color, from 0 to 1
 * @return uint8_t * - BLOOM_WIDTH by BLOOM_HEIGHT pixels, which the caller must free
 */
static uint8_t *createBloom(double strength) {
   // Center x, center y, radius, red, green, blue. Row 0 is the top of the window.
   static const double spots[][6] = {
      { 0.02, 0.0, 0.42, 0.93, 0.62, 0.42 }, { 0.34, -0.06, 0.3, 0.88, 0.52, 0.55 },
      { 0.99, 0.02, 0.4, 0.45, 0.66, 0.72 }, { 0.97, 1.0, 0.46, 0.52, 0.66, 0.45 }, { 0.6, 1.08, 0.32, 0.86, 0.7, 0.36 },
   };
   uint8_t *out = malloc(BLOOM_WIDTH * BLOOM_HEIGHT * 4);

   for (int y = 0; out && y < BLOOM_HEIGHT; y++) {
      for (int x = 0; x < BLOOM_WIDTH; x++) {
         double u = (double)x / BLOOM_WIDTH, v = (double)y / BLOOM_HEIGHT, sum = 0, rgb[3] = { 0, 0, 0 };
         double wobble = (cloudNoise(u, v, 5, 83) - 0.5) * 0.5, clear = 1;

         for (size_t i = 0; i < sizeof(spots) / sizeof(spots[0]); i++) {
            const double *s = spots[i];
            double far = hypot(u - s[0], (v - s[1]) * 0.7) / s[2] + wobble;
            double body = (1 - smoothRange(0.35, 1, far)) * 0.75 + exp(-pow((far - 0.9) / 0.05, 2)) * 0.2;

            for (int c = 0; c < 3; c++) {
               rgb[c] += s[3 + c] * body;
            }
            sum += body;
            clear *= 1 - fmin(1, body);
         }
         for (int c = 0; c < 3; c++) {
            rgb[c] = sum > 0 ? rgb[c] / sum : 1;
         }
         // The toolbar above has plain paper, so the color starts below it.
         putPixel(out + (y * BLOOM_WIDTH + x) * 4, rgb, (1 - clear) * 0.24 * strength * smoothRange(0, 0.14, v));
      }
   }
   return out;
}

/**
 * Mixes a mapped gray level between ink and tinted paper.
 *
 * @param white double - the mapped gray level, 0 for text and 1 for the lightest surface
 * @param paper double - one component of the paper tint
 * @param channel int - 0, 1 or 2 for red, green or blue
 * @return double - the component
 */
static inline double inkOnPaper(double white, double paper, int channel) {
   return white * paper + (1 - white) * INK[channel];
}

// The most points that tornOutline writes. Each point is an x and a y.
#define TORN_POINTS_MAX 4096
#define TORN_STEP 2.5
#define STREAK_GAP 2.4

// The distance from 0 to 1 that paper teeth eat into an edge. It depends on the position in the
// document only, so an edge does not shimmer when Logic redraws a part of it.
static inline double tearDepth(double along, uint32_t seed) {
   return 0.68 * tileNoise(along / 38, 0.5, 4096, seed) + 0.24 * tileNoise(along / 11, 0.5, 4096, seed + 1) + 0.08 * tileNoise(along / 3.5, 0.5, 4096, seed + 2);
}

static inline double cornerInset(double far, double radius) {
   return far >= radius ? 0 : radius - sqrt(fmax(0, radius * radius - (radius - far) * (radius - far)));
}

/**
 * Makes the outline of a dab of paint inside a rectangle. No point leaves the rectangle, because
 * Logic does not repaint the area outside it.
 *
 * @param x0 double - the left edge
 * @param y0 double - one horizontal edge
 * @param x1 double - the right edge
 * @param y1 double - the other horizontal edge, larger than y0
 * @param seeX0 double - the left limit of the visible area, which gets the detail
 * @param seeX1 double - the right limit of the visible area
 * @param rough double - the largest depth of the uneven edge
 * @param round double - the largest corner radius
 * @param points double * - room for TORN_POINTS_MAX pairs
 * @return int - the number of pairs
 */
static int tornOutline(double x0, double y0, double x1, double y1, double seeX0, double seeX1, double rough, double round, double *points) {
   double w = x1 - x0, h = y1 - y0, radius = fmin(round, fmin(w, h) * 0.5);
   double left = x0 + radius, right = x1 - radius, from = fmin(right, fmax(left, seeX0 - 20)), to = fmax(from, fmin(right, seeX1 + 20));
   double step = fmax(TORN_STEP, (to - from) / 1500), middle = (y0 + y1) / 2;
   uint32_t seed = (uint32_t)(int)floor(y0) * 7u + 3u;
   int count = 0, steps = (int)ceil((to - from) / step), arc = 14, sides = (int)fmin(120, fmax(2, (h - 2 * radius) / 3));

   // Each point of a rounded box moves inward, by a depth that depends on where it is.
#define ADD_POINT(px, py, nx, ny, depth) do { double d = (depth); points[count * 2] = fmin(x1, fmax(x0, (px) - (nx) * d)); points[count * 2 + 1] = fmin(y1, fmax(y0, (py) - (ny) * d)); count++; } while (0)
#define ADD_CORNER(cx, cy, start) for (int i = 0; i <= arc; i++) { \
      double angle = (start) + M_PI / 2 * i / arc, nx = cos(angle), ny = sin(angle), px = (cx) + radius * nx, py = (cy) + radius * ny; \
      ADD_POINT(px, py, nx, ny, rough * tearDepth(px + (py - middle) * 1.7, seed + (py > middle ? 17 : 0))); \
   }
   for (int i = 0; i <= steps; i++) {
      double x = fmin(to, from + i * step);

      ADD_POINT(x, y0, 0, -1, rough * tearDepth(x + (y0 - middle) * 1.7, seed));
   }
   ADD_CORNER(right, y0 + radius, -M_PI / 2);
   for (int i = 1; i < sides; i++) {
      double y = y0 + radius + (h - 2 * radius) * i / sides;

      ADD_POINT(x1, y, 1, 0, rough * tearDepth(x1 + (y - middle) * 1.7, seed + (y > middle ? 17 : 0)));
   }
   ADD_CORNER(right, y1 - radius, 0);
   for (int i = steps; i >= 0; i--) {
      double x = fmin(to, from + i * step);

      ADD_POINT(x, y1, 0, 1, rough * tearDepth(x + (y1 - middle) * 1.7, seed + 17));
   }
   ADD_CORNER(left, y1 - radius, M_PI / 2);
   for (int i = sides - 1; i > 0; i--) {
      double y = y0 + radius + (h - 2 * radius) * i / sides;

      ADD_POINT(x0, y, -1, 0, rough * tearDepth(x0 + (y - middle) * 1.7, seed + (y > middle ? 17 : 0)));
   }
   ADD_CORNER(left, y0 + radius, M_PI);
#undef ADD_CORNER
#undef ADD_POINT
   return count;
}

// A dry streak that a lifting brush leaves at the right end of a dab.
typedef struct { double y, length, width, alpha; } Streak;

/**
 * Describes one dry streak.
 *
 * @param index int - the number of the streak, from the top
 * @param y0 double - the top of the dab
 * @param x1 double - the right end of the dab
 * @param reach double - the longest streak
 * @return Streak - the streak
 */
static inline Streak dryStreak(int index, double y0, double x1, double reach) {
   uint32_t seed = (uint32_t)(int)floor(y0) * 13u + (uint32_t)(int)floor(x1);
   double a = (hashCell(index, 1, seed) & 0xffff) / 65535.0, b = (hashCell(index, 2, seed) & 0xffff) / 65535.0, c = (hashCell(index, 3, seed) & 0xffff) / 65535.0;

   return (Streak){ y0 + (index + 0.2 + 0.6 * a) * STREAK_GAP, reach * (0.15 + 0.85 * b * b), 0.5 + 1.5 * c, 0.35 + 0.6 * a };
}

/**
 * Paints a round drop of wet paint, the handle of a slider.
 *
 * @param width int - the width in pixels
 * @param height int - the height in pixels
 * @param rgb const double * - the pigment
 * @return uint8_t * - the pixels, which the caller must free
 */
static uint8_t *createDrop(int width, int height, const double *rgb) {
   uint8_t *out = malloc((size_t)width * (size_t)height * 4);
   double size = fmin(width, height), soft = 1.4 / size;

   for (int y = 0; out && y < height; y++) {
      for (int x = 0; x < width; x++) {
         double u = (x + 0.5 - width / 2.0) / size, v = (y + 0.5 - height / 2.0) / size, angle = atan2(v, u);
         double edge = 0.4 + 0.018 * sin(3 * angle + 0.6) + 0.012 * sin(5 * angle + 2);
         double far = hypot(u, v), body = 1 - smoothRange(edge - soft, edge + soft, far);
         double rim = exp(-pow((far - edge + 0.05) / 0.05, 2)), light = exp(-(pow(u + 0.12, 2) + pow(v + 0.13, 2)) / 0.014);
         double shade = 1 - 0.32 * rim + 0.16 * light, mixed[3];

         for (int c = 0; c < 3; c++) {
            mixed[c] = fmin(1, rgb[c] * shade);
         }
         putPixel(out + (y * width + x) * 4, mixed, body * 0.96);
      }
   }
   return out;
}

/**
 * Turns a track color of Logic into a transparent pigment: the light that one coat of paint lets
 * through. Bright screen colors become the earthy tones of a paint box. Grays become ash.
 *
 * @param rgb const double * - the track color
 * @param out double * - gets the pigment
 */
static void toPigment(const double *rgb, double *out) {
   static const double earth[3] = { 0.80, 0.68, 0.46 };
   static const double ash[3] = { 0.77, 0.74, 0.69 };
   double high = fmax(rgb[0], fmax(rgb[1], rgb[2])), low = fmin(rgb[0], fmin(rgb[1], rgb[2])), spread = high - low;
   double pure = smoothRange(0.06, 0.4, high > 0 ? spread / high : 0), hue[3], top, depth;

   for (int c = 0; c < 3; c++) {
      hue[c] = spread > 0 ? (rgb[c] - low) / spread : 1;
   }
   // Yellow on a screen is acid. Ochre has less green.
   hue[1] *= 1 - 0.3 * hue[0] * hue[1];
   top = 0.93 - 0.13 * hue[1] * (1 - hue[0]) - 0.07 * hue[2];
   depth = 0.44 - 0.1 * hue[1] * (1 - hue[0]);
   for (int c = 0; c < 3; c++) {
      double paint = (top - (1 - hue[c]) * depth) * 0.74 + earth[c] * 0.26;

      out[c] = paint * pure + ash[c] * (1 - pure);
   }
}

// Several coats of a pigment, or a part of one.
static inline double coats(double pigment, double count) {
   return pow(fmax(0.02, pigment), count);
}

#define DENSITY_MAX 2.0

/**
 * Makes the thickness of the paint over a tile, from 0 to DENSITY_MAX coats as 0 to 255.
 *
 * @return uint8_t * - WASH_SIZE squared bytes, which the caller must free
 */
static uint8_t *createDensity(void) {
   uint8_t *out = malloc(WASH_SIZE * WASH_SIZE);

   for (int y = 0; out && y < WASH_SIZE; y++) {
      for (int x = 0; x < WASH_SIZE; x++) {
         double u = (double)x / WASH_SIZE, v = (double)y / WASH_SIZE;
         double bendX = cloudNoise(u, v, 6, 11) - 0.5, bendY = cloudNoise(u, v, 6, 29) - 0.5;
         double pool = cloudNoise(u + bendX * 0.1, v + bendY * 0.1, 7, 47) - 0.5;
         double bloom = exp(-pow((pool - 0.09) / 0.011, 2)), grit = tileNoise(u * 512, v * 512, 512, 71) - 0.5;
         double level = 0.95 + pool * 1.9 + bloom * 0.09 + grit * 0.16;

         out[y * WASH_SIZE + x] = (uint8_t)lround(fmin(DENSITY_MAX, fmax(0.42, level)) / DENSITY_MAX * 255);
      }
   }
   return out;
}

/**
 * Dyes the density tile with a pigment. The result is opaque and is meant for multiply blending.
 *
 * @param density const uint8_t * - the tile of createDensity
 * @param pigment const double * - the pigment
 * @param strength double - the number of coats
 * @return uint8_t * - WASH_SIZE squared RGBA pixels, which the caller must free
 */
static uint8_t *createDyedTile(const uint8_t *density, const double *pigment, double strength) {
   uint8_t *out = malloc(WASH_SIZE * WASH_SIZE * 4), table[256][3];

   for (int i = 0; i < 256; i++) {
      for (int c = 0; c < 3; c++) {
         table[i][c] = (uint8_t)lround(255 * coats(pigment[c], i / 255.0 * DENSITY_MAX * strength));
      }
   }
   for (size_t i = 0; out && i < WASH_SIZE * WASH_SIZE; i++) {
      out[i * 4] = table[density[i]][0];
      out[i * 4 + 1] = table[density[i]][1];
      out[i * 4 + 2] = table[density[i]][2];
      out[i * 4 + 3] = 255;
   }
   return out;
}
