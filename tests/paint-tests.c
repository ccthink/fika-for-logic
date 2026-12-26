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

int main(void) {
   double button = textBackground(FIKA_SURFACE, FIKA_GAMMA);
   double label = mapTextLevel(0.7, FIKA_SURFACE, FIKA_GAMMA, FIKA_CONTRAST);

   printf("primary text %.1f:1, secondary text on a button %.1f:1\n", getContrast(0, 1), getContrast(label, button));
   check(getContrast(0, 1) >= 7, "primary text on paper");
   check(getContrast(label, button) >= 4.5, "secondary text on a button");
   checkPicture(createWash(1), WASH_SIZE, WASH_SIZE, 130, 1, "wash");
   checkPicture(createGrain(1), GRAIN_SIZE, GRAIN_SIZE, 26, 1, "grain");
   checkPicture(createBloom(1), BLOOM_WIDTH, BLOOM_HEIGHT, 60, 0, "bloom");
   printf(failures ? "%d tests failed\n" : "All paint tests passed\n", failures);
   return failures ? 1 : 0;
}
