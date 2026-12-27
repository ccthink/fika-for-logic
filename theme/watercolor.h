// The paint engine of the Fika look. Plain C with no Apple frameworks, so that the pictures can
// be tested on any computer. All pictures are premultiplied RGBA, 8 bits per channel, and the
// tiles repeat with no seam.
#include <math.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>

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
         putPixel(out + (y * BLOOM_WIDTH + x) * 4, rgb, (1 - clear) * 0.24 * strength);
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

// The size of a tail mask in pixels.
#define TAIL_WIDTH 480
#define TAIL_HEIGHT 160
#define TAIL_KINDS 6

/**
 * Makes the mask of the dry end of a brush stroke, the "flying white" of calligraphy. Opaque
 * pixels take paint away. It grows from nothing at the left to bare paper between the last hairs.
 *
 * @param kind uint32_t - selects a pattern
 * @return uint8_t * - TAIL_WIDTH by TAIL_HEIGHT RGBA pixels, which the caller must free
 */
static uint8_t *createTail(uint32_t kind) {
   static const double none[3] = { 0, 0, 0 };
   uint8_t *out = malloc(TAIL_WIDTH * TAIL_HEIGHT * 4);
   uint32_t seed = 301 + kind * 17;

   for (int y = 0; out && y < TAIL_HEIGHT; y++) {
      double side = fabs(2.0 * (y + 0.5) / TAIL_HEIGHT - 1);

      for (int x = 0; x < TAIL_WIDTH; x++) {
         double t = (x + 0.5) / TAIL_WIDTH;
         double hair = tileNoise(t * 2.4, y / 1.9, 512, seed) - 0.5, tuft = tileNoise(t * 1.7, y / 5.5, 512, seed + 5) - 0.5;
         double level = hair * 3.1 + tuft * 2.9;
         double wear = pow(t, 1.35) * 3 + pow(side, 5) * 0.8 * t;
         double last = smoothRange(0.86, 1, t) * (1.1 + 1.6 * (tileNoise(t, y / 3.1, 512, seed + 9)));

         putPixel(out + (y * TAIL_WIDTH + x) * 4, none, (1 - smoothRange(-0.5, 0.45, level + 1.95 - wear - last)) * smoothRange(0, 0.12, t));
      }
   }
   return out;
}

// The loudness along a stroke: count levels from 0 to 1, step points apart, from x0.
typedef struct { const float *levels; double x0, step; int count; } Swell;

#define SWELL_THIN 0.45
// The dry end stays below this, or the bristles would leave loose spots of paint.
#define SWELL_TAIL 0.72
#define SWELL_FULL 1.10

// The share of its usual thickness that a stroke has at x.
static double swellAt(const Swell *swell, double x) {
   double at = swell->count > 0 ? fmin(swell->count - 1, fmax(0, (x - swell->x0) / swell->step)) : 0;
   int i = (int)at, next = i + 1 < swell->count ? i + 1 : i;
   double level = swell->count > 0 ? swell->levels[i] + (swell->levels[next] - swell->levels[i]) * (at - i) : 1;

   return SWELL_THIN + (SWELL_FULL - SWELL_THIN) * level;
}

/**
 * Turns the heights of a wave, or of the velocity bars of notes, into smooth levels from 0 to 1.
 *
 * @param raw const float * - the heights, less than 0 where the height is not known yet
 * @param count int - the number of heights
 * @param isNotes int - 1 for velocity bars, which ring on for a while after each note
 * @param peak double - the height that counts as loud
 * @param out float * - the levels
 */
static void swellLevels(const float *raw, int count, int isNotes, double peak, float *out) {
   float *work = malloc(sizeof(float) * (size_t)(count > 0 ? count : 1));
   int radius = isNotes ? 2 : 5, last = -1;
   double held = 0;

   if (!work) {
      return;
   }
   for (int i = 0; i < count; i++) {
      double level = fmin(1, fmax(0, (raw[i] - 1) / fmax(2, peak - 1)));

      out[i] = raw[i] < 0 ? -1 : (float)pow(level, isNotes ? 0.8 : 0.55);
   }
   // An unknown part takes the level of its nearest known neighbor. With none, the stroke is even.
   for (int i = 0; i < count; i++) {
      if (out[i] < 0) {
         continue;
      }
      for (int k = last + 1; k < i; k++) {
         out[k] = last < 0 || i - k < k - last ? out[i] : out[last];
      }
      last = i;
   }
   for (int k = last + 1; k < count; k++) {
      out[k] = last < 0 ? 0.8f : out[last];
   }
   if (isNotes) {
      for (int i = 0; i < count; i++) {
         held = fmax(out[i], held * 0.955);
         out[i] = (float)held;
      }
      held = 0;
      for (int i = count - 1; i >= 0; i--) {
         held = fmax(out[i], held * 0.7);
         out[i] = (float)held;
      }
   } else {
      for (int i = 0; i < count; i++) {
         work[i] = 0;
         for (int k = i < 3 ? 0 : i - 3; k <= i + 3 && k < count; k++) {
            work[i] = (float)fmax(work[i], out[k]);
         }
      }
      memcpy(out, work, sizeof(float) * (size_t)count);
   }
   for (int pass = 0; pass < 2; pass++) {
      for (int i = 0; i < count; i++) {
         double sum = 0;

         for (int k = i - radius; k <= i + radius; k++) {
            sum += out[k < 0 ? 0 : k >= count ? count - 1 : k];
         }
         work[i] = (float)(sum / (radius * 2 + 1));
      }
      memcpy(out, work, sizeof(float) * (size_t)count);
   }
   free(work);
}

/**
 * Makes the outline of one stroke of a calligraphy brush inside a rectangle: a slanted start
 * where the brush presses down, a nearly even body, and an end that lifts and narrows.
 *
 * @param x0 double - the left edge
 * @param y0 double - one horizontal edge
 * @param x1 double - the right edge
 * @param y1 double - the other horizontal edge, larger than y0
 * @param seeX0 double - the left limit of the visible area, which gets the detail
 * @param seeX1 double - the right limit of the visible area
 * @param scale double - 1 for a region, less for a small stroke
 * @param slant int - 1 if the start leans right at y0, -1 if it leans right at y1
 * @param hasStart int - 0 if the start of the region is out of view
 * @param hasEnd int - 0 if the end of the region is out of view
 * @param swell const Swell * - the loudness along the stroke, or NULL for an even stroke
 * @param points double * - room for TORN_POINTS_MAX pairs
 * @return int - the number of pairs
 */
static int strokeOutline(double x0, double y0, double x1, double y1, double seeX0, double seeX1, double scale, int slant, int hasStart, int hasEnd, const Swell *swell, double *points) {
   double w = x1 - x0, high = (y1 - y0) / 2, middle = (y0 + y1) / 2, press = fmin(18 * scale, w * 0.35), lift = fmin(150 * scale, w * 0.3);
   double from = fmin(x1, fmax(x0 + (hasStart ? press : 0), seeX0 - 20)), to = fmax(from, fmin(x1, seeX1 + 20)), step = fmax(3 * scale, (to - from) / 1500);
   uint32_t seed = (uint32_t)(int)floor(y0) * 7u + 5u;
   int count = 0, steps = (int)ceil((to - from) / step), arc = 18;

   for (int side = -1; side <= 1; side += 2) {
      for (int i = 0; i <= steps; i++) {
         double x = side < 0 ? fmin(to, from + i * step) : fmax(from, to - i * step), near = x - x0, tail = fmax(0, (x - (x1 - lift)) / lift);
         double slow = tileNoise(x / 170, 0.5, 4096, seed + (side > 0 ? 3 : 0)) - 0.5, rough = tileNoise(x / 9, 0.5, 4096, seed + (side > 0 ? 13 : 9)) - 0.5;
         double half = high * (0.83 + 0.12 * slow);

         if (swell) {
            double thick = swellAt(swell, x), dry = hasEnd ? smoothRange(0, 0.55, (x - (x1 - lift * 1.5)) / (lift * 1.5)) : 0;

            half *= thick - fmax(0, thick - SWELL_TAIL) * dry;
         }
         half *= hasStart ? 1 + 0.15 * exp(-pow((near - press * 1.3) / (press * 1.1), 2)) : 1;
         half *= hasEnd ? 1 - 0.36 * pow(tail, 1.7) : 1;
         points[count * 2] = x;
         points[count * 2 + 1] = fmin(y1, fmax(y0, middle + side * (fmin(high * 0.97, half) + rough * 1.5 * scale)));
         count++;
      }
      // Around the start, from the second edge back to the first.
      for (int i = 1; side > 0 && hasStart && from < x0 + press + 1 && i < arc; i++) {
         double v = 1 - 2.0 * i / arc, edge = fmax(0, fabs(v) - 0.72) / 0.28, half = high * 0.9 * (swell ? fmin(1, swellAt(swell, x0 + press)) : 1);

         points[count * 2] = fmax(x0, x0 + press * (0.42 - 0.4 * v * slant + 0.3 * edge * edge + 0.05 * (tileNoise(i * 0.9, 0.5, 512, seed) - 0.5)));
         points[count * 2 + 1] = middle + v * half;
         count++;
      }
   }
   return count;
}

/**
 * Paints a pan knob as an enso, the open circle that a brush draws in one breath, with a dot of
 * red paint at the value.
 *
 * @param width int - the width in pixels
 * @param height int - the height in pixels
 * @param hasRing int - whether to paint the circle
 * @param hasDot int - whether to paint the dot
 * @param angle double - the direction of the dot in radians, 0 to the right and growing downward
 * @return uint8_t * - the pixels, which the caller must free
 */
static uint8_t *createEnso(int width, int height, int hasRing, int hasDot, double angle) {
   static const double brown[3] = { 0.36, 0.29, 0.26 };
   static const double red[3] = { 0.70, 0.24, 0.18 };
   uint8_t *out = malloc((size_t)width * (size_t)height * 4);
   double size = fmin(width, height), soft = 1.1 / size;

   for (int y = 0; out && y < height; y++) {
      for (int x = 0; x < width; x++) {
         double u = (x + 0.5 - width / 2.0) / size, v = (y + 0.5 - height / 2.0) / size, far = hypot(u, v);
         // 0 at the bottom and 1 after a full clockwise turn. The stroke leaves the bottom open.
         double turn = fmod(atan2(-u, v) / (2 * M_PI) + 1, 1), t = (turn - 0.08) / 0.84;
         double half = 0.066 - 0.036 * t, ring = t < 0 || t > 1 ? 0 : 1 - smoothRange(half - soft, half + soft, fabs(far - 0.37));
         double dry = tileNoise(far * 90, t * 2.2, 512, 41) - 0.5;
         double dot = hypot(u - 0.37 * cos(angle), v - 0.37 * sin(angle));

         ring *= hasRing ? smoothRange(-0.5, 0.45, dry * 3 + 1.5 - 2 * pow(fmax(0, t), 1.6)) * (0.92 - 0.25 * t) : 0;
         dot = hasDot ? 1 - smoothRange(0.092 - soft, 0.092 + soft, dot) : 0;
         putPixel(out + (y * width + x) * 4, dot > 0.4 ? red : brown, fmax(ring, dot * 0.95));
      }
   }
   return out;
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

// Noise for a tile with fewer cells across than down, which gives long horizontal hairs.
static inline double hairNoise(double u, double v, int across, int down, uint32_t seed) {
   double x = u * across, sx, near, next;
   int ix = (int)floor(x);

   sx = smoothRange(0, 1, x - ix);
   near = tileNoise(((ix % across) + across) % across + 0.0, v * down, down, seed);
   next = tileNoise((ix + 1) % across + 0.0, v * down, down, seed);
   return near * (1 - sx) + next * sx;
}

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
         double pool = cloudNoise(u, v, 5, 47) - 0.5, grit = tileNoise(u * 512, v * 512, 512, 71) - 0.5;
         // Long thin noise along the stroke, the lines that the hairs of the brush leave.
         double hair = hairNoise(u, v, 4, 512, 91) - 0.5, tuft = hairNoise(u, v, 3, 170, 97) - 0.5;
         double level = 0.92 + pool * 0.95 + hair * 0.34 + tuft * 0.26 + grit * 0.13;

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
