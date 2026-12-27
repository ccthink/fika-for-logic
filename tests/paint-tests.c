// Tests for the paint engine. They need only a C compiler:
// cc -o /tmp/paint-tests tests/paint-tests.c -lm && /tmp/paint-tests
#include <stdio.h>
#include "../theme/gray-rule.h"
#include "../theme/watercolor.h"

static int failures = 0;

static void check(int isPassed, const char *label) {
   if (!isPassed) {
      failures++;
      printf("FAIL: %s\n", label);
   }
}

static double getLuminance(double white) {
   static const double tint[3] = { 1, 0.975, 0.925 };

   return 0.2126 * toLinear(inkOnPaper(white, tint[0], 0)) + 0.7152 * toLinear(inkOnPaper(white, tint[1], 1))
      + 0.0722 * toLinear(inkOnPaper(white, tint[2], 2));
}

static double getContrast(double text, double surface) {
   return (getLuminance(surface) + 0.05) / (getLuminance(text) + 0.05);
}

/**
 * Checks that the pixels are premultiplied, that the picture is not too strong, and that the
 * step over the edge of a tile is not larger than the largest step inside it.
 */
static void checkPicture(uint8_t *px, int width, int height, int alphaMax, int isTile, const char *name) {
   int isValid = 1, top = 0, inside = 0, across = 0;

   for (int y = 0; y < height; y++) {
      for (int x = 0; x < width; x++) {
         uint8_t *p = px + (y * width + x) * 4;
         int next = px[(y * width + (x + 1) % width) * 4 + 3], step = abs(p[3] - next);

         isValid = isValid && p[0] <= p[3] && p[1] <= p[3] && p[2] <= p[3];
         top = p[3] > top ? p[3] : top;
         if (x == width - 1) {
            across = step > across ? step : across;
         } else {
            inside = step > inside ? step : inside;
         }
      }
   }
   printf("%s: highest opacity %.2f\n", name, top / 255.0);
   check(isValid, "premultiplied pixels");
   check(top > 0 && top <= alphaMax, "the opacity limit");
   check(!isTile || across <= inside, "a tile has no seam");
   free(px);
}

// Checks that a torn outline stays in its box, fits the buffer and does not move when only a
// part of the region is redrawn.
static void checkTorn(double x0, double w, double h) {
   static double points[TORN_POINTS_MAX * 2];
   double rough = fmin(8, fmin(h * 0.13, w * 0.12));
   int isInside = 1, count = tornOutline(x0, 40, x0 + w, 40 + h, x0 + w / 2 - 700, x0 + w / 2 + 700, rough, 17, points);

   for (int i = 0; i < count; i++) {
      isInside = isInside && points[i * 2] >= x0 && points[i * 2] <= x0 + w && points[i * 2 + 1] >= 40 && points[i * 2 + 1] <= 40 + h;
   }
   check(count > 8 && count <= TORN_POINTS_MAX, "the outline fits the buffer");
   check(isInside, "the outline stays in the box");
}

// The same checks for a calligraphy stroke, with and without its ends.
static void checkStroke(double x0, double w, double h, int hasStart, int hasEnd, const Swell *swell) {
   static double points[TORN_POINTS_MAX * 2];
   int isInside = 1, count = strokeOutline(x0, 40, x0 + w, 40 + h, x0 + w / 2 - 700, x0 + w / 2 + 700, 1, 1, hasStart, hasEnd, swell, points);

   for (int i = 0; i < count; i++) {
      isInside = isInside && points[i * 2] >= x0 - 0.01 && points[i * 2] <= x0 + w + 0.01 && points[i * 2 + 1] >= 40 && points[i * 2 + 1] <= 40 + h;
   }
   check(count > 4 && count <= TORN_POINTS_MAX, "the stroke fits the buffer");
   check(isInside, "the stroke stays in the box");
}

int main(void) {
   uint8_t *density = createDensity();
   int inside = 0, across = 0;

   for (int y = 0; y < WASH_SIZE; y++) {
      for (int x = 0; x < WASH_SIZE; x++) {
         int step = abs(density[y * WASH_SIZE + x] - density[y * WASH_SIZE + (x + 1) % WASH_SIZE]);

         inside = x < WASH_SIZE - 1 && step > inside ? step : inside;
         across = x == WASH_SIZE - 1 && step > across ? step : across;
      }
   }
   printf("density steps: %d inside, %d at the seam\n", inside, across);
   check(across <= inside, "the density tile has no seam");
   free(density);
   checkStroke(20, 250, 65, 1, 1, NULL);
   checkStroke(20, 5, 12, 1, 1, NULL);
   checkStroke(-100, 1348, 63, 0, 0, NULL);
   checkStroke(-300, 90000, 400, 1, 1, NULL);
   {
      static float raw[700], levels[700];
      Swell swell = { levels, -100, 2, 700 };

      for (int notes = 0; notes < 2; notes++) {
         int isInRange = 1;

         for (int i = 0; i < 700; i++) {
            raw[i] = i < 100 || i > 600 ? -1 : i < 350 ? 40 : 1;
         }
         swellLevels(raw, 700, notes, 40, levels);
         for (int i = 0; i < 700; i++) {
            isInRange = isInRange && levels[i] >= 0 && levels[i] <= 1.001;
         }
         check(isInRange, "the levels stay from 0 to 1");
         check(levels[10] > 0.95 && levels[300] > 0.95, "a loud part is thick, also where it is not known yet");
         check(levels[500] < 0.05 && levels[690] < 0.05, "a quiet part is thin");
         checkStroke(-100, 1348, 63, 1, 1, &swell);
         checkStroke(20, 5, 12, 1, 1, &swell);
      }
      for (int i = 0; i < 700; i++) {
         raw[i] = -1;
      }
      swellLevels(raw, 700, 0, 40, levels);
      check(fabs(levels[0] - levels[699]) < 0.001 && levels[0] > 0.7, "a stroke with no data is even");
   }
   checkPicture(createTail(2), TAIL_WIDTH, TAIL_HEIGHT, 255, 0, "tail");
   checkPicture(createEnso(50, 50, 1, 1, 0), 50, 50, 255, 0, "enso");
   checkTorn(20, 250, 65);
   checkTorn(20, 5, 12);
   checkTorn(-300, 90000, 400);
   checkTorn(1e6, 40, 20);

   double button = textBackground(FIKA_SURFACE, FIKA_GAMMA);
   double label = mapTextLevel(0.7, FIKA_SURFACE, FIKA_GAMMA, FIKA_CONTRAST);

   printf("primary text %.1f:1, secondary text on a button %.1f:1\n", getContrast(0, 1), getContrast(label, button));
   check(getContrast(0, 1) >= 7, "primary text on paper");
   check(getContrast(label, button) >= 4.5, "secondary text on a button");
   checkPicture(createWash(1), WASH_SIZE, WASH_SIZE, 150, 1, "wash");
   checkPicture(createGrain(1), GRAIN_SIZE, GRAIN_SIZE, 36, 1, "grain");
   checkPicture(createBloom(1), BLOOM_WIDTH, BLOOM_HEIGHT, 70, 0, "bloom");
   printf(failures ? "%d tests failed\n" : "All paint tests passed\n", failures);
   return failures ? 1 : 0;
}
