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
#define WASH_SIZE 512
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
         double pigment = cloudNoise(u + bendX * 0.16, v + bendY * 0.16, 5, 47);
         double rim = exp(-pow((pigment - 0.56) / 0.012, 2));
         double grain = tileNoise(u * 256, v * 256, 256, 71) - 0.5;
         double level = (pigment - 0.5) * 2.6 + grain * 0.22;
         double lift = smoothRange(0, 0.8, -level + 0.25) * 0.36 * strength;
         double pool = (smoothRange(0, 0.9, level) * 0.2 + rim * 0.13) * strength;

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
         double level = slope * 0.085 + mottle * 0.035;

         putPixel(out + (y * GRAIN_SIZE + x) * 4, level > 0 ? shade : white, fmin(0.08, fabs(level)) * strength);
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
         putPixel(out + (y * BLOOM_WIDTH + x) * 4, rgb, (1 - clear) * 0.2 * strength);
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
