// The cordel look: figures like the woodcuts on the covers of Brazilian cordel booklets, printed
// in black. Loud parts stand taller, or fly higher. It needs meadow.h.
#ifndef CORDEL_H
#define CORDEL_H

#define WOOD_INK 0x241C1A

// One figure for each kind of plant, so that the color of a track picks it in the same way.
enum { WOOD_FIRE, WOOD_SUN, WOOD_KITE, WOOD_STAR, WOOD_CACTUS, WOOD_BIRD, WOOD_FISH, WOOD_FLOWER, WOOD_MOON };

// Cuts a groove in what is drawn so far, so that the paper shows.
static void woodCut(CGContextRef ctx, double x, double y, double length, double angle, double width) {
   CGContextSetBlendMode(ctx, kCGBlendModeClear);
   plantStroke(ctx, WOOD_INK, width);
   CGContextBeginPath(ctx);
   CGContextMoveToPoint(ctx, x, y);
   CGContextAddLineToPoint(ctx, x + length * cos(angle), y + length * sin(angle));
   CGContextStrokePath(ctx);
   CGContextSetBlendMode(ctx, kCGBlendModeNormal);
}

static void woodHole(CGContextRef ctx, double x, double y, double r) {
   CGContextSetBlendMode(ctx, kCGBlendModeClear);
   plantDot(ctx, x, y, r);
   CGContextSetBlendMode(ctx, kCGBlendModeNormal);
}

static void woodLine(CGContextRef ctx, const double *points, int count, double width) {
   plantStroke(ctx, WOOD_INK, width);
   CGContextBeginPath(ctx);
   CGContextMoveToPoint(ctx, points[0], points[1]);
   for (int i = 1; i < count; i++) {
      CGContextAddLineToPoint(ctx, points[i * 2], points[i * 2 + 1]);
   }
   CGContextStrokePath(ctx);
}

static void woodShape(CGContextRef ctx, const double *points, int count) {
   CGContextBeginPath(ctx);
   CGContextMoveToPoint(ctx, points[0], points[1]);
   for (int i = 1; i < count; i++) {
      CGContextAddLineToPoint(ctx, points[i * 2], points[i * 2 + 1]);
   }
   CGContextClosePath(ctx);
   CGContextFillPath(ctx);
}

// A star with straight points around x, y.
static void woodStar(CGContextRef ctx, double x, double y, double r, double inner, int tips, double turn) {
   double points[64];

   for (int i = 0; i < tips * 2; i++) {
      double far = i % 2 ? r * inner : r, angle = turn + i * M_PI / tips;

      points[i * 2] = x + far * cos(angle);
      points[i * 2 + 1] = y + far * sin(angle);
   }
   woodShape(ctx, points, tips * 2);
}

/**
 * Draws one woodcut figure, like growPlant. The picture must hold nothing else, because the
 * grooves clear what is under them.
 *
 * @param ctx CGContextRef - the drawing context
 * @param kind int - the kind of plant that the figure stands for
 * @param tall double - the height of its top in points
 * @param variant uint32_t - gives small differences between figures
 */
static void carveFigure(CGContextRef ctx, int kind, double tall, uint32_t variant) {
   double r = fmin(tall * 0.48, 4.4 + tall * 0.145), y = tall - r, tilt = ((int)(variant % 4) - 1.5) * 0.09;

   CGContextSetLineCap(ctx, kCGLineCapRound);
   CGContextSetLineJoin(ctx, kCGLineJoinRound);
   plantFill(ctx, WOOD_INK, 1);
   switch (kind) {
      case WOOD_FIRE: {
         double w = 3.4 + tall * 0.105, sway = (variant % 2 ? 1 : -1) * w * 0.35;

         CGContextBeginPath(ctx);
         CGContextMoveToPoint(ctx, -w * 0.7, 3);
         CGContextAddCurveToPoint(ctx, -w * 1.7, tall * 0.42, -w * 0.1, tall * 0.55, sway, tall);
         CGContextAddCurveToPoint(ctx, sway + w * 0.35, tall * 0.70, w * 1.8, tall * 0.42, w * 0.7, 3);
         CGContextFillPath(ctx);
         if (tall > 14) {
            woodCut(ctx, -w * 0.32, tall * 0.18, tall * 0.26, 1.7, 1.2);
            woodCut(ctx, w * 0.1, tall * 0.16, tall * 0.40, 1.5, 1.4);
            woodCut(ctx, w * 0.50, tall * 0.18, tall * 0.22, 1.4, 1.2);
         }
         woodLine(ctx, (double[]){ -w * 1.1, 0.8, w * 1.1, 3.6 }, 2, 2);
         woodLine(ctx, (double[]){ -w * 1.1, 3.6, w * 1.1, 0.8 }, 2, 2);
         break;
      }
      case WOOD_SUN:
         woodStar(ctx, 0, y, r * 1.12, 0.60, 12, tilt);
         plantDot(ctx, 0, y, r * 0.66);
         woodHole(ctx, -r * 0.24, y + r * 0.14, r * 0.09);
         woodHole(ctx, r * 0.24, y + r * 0.14, r * 0.09);
         woodCut(ctx, -r * 0.27, y - r * 0.16, r * 0.31, -0.5, fmax(0.8, r * 0.09));
         woodCut(ctx, r * 0.27, y - r * 0.16, r * 0.31, M_PI + 0.5, fmax(0.8, r * 0.09));
         break;
      case WOOD_KITE: {
         double w = r * 0.78;

         if (tall > 24) {
            // The string runs down to whoever flies it.
            plantStroke(ctx, WOOD_INK, 0.7);
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, 0, y - r);
            CGContextAddCurveToPoint(ctx, -r * 0.7, (y - r) * 0.66, r * 0.7, (y - r) * 0.33, 0, 1);
            CGContextStrokePath(ctx);
         }
         woodShape(ctx, (double[]){ 0, y + r, w, y + r * 0.2, 0, y - r, -w, y + r * 0.2 }, 4);
         woodCut(ctx, 0, y + r * 0.72, r * 1.4, -M_PI / 2, 1.1);
         woodCut(ctx, -w * 0.72, y + r * 0.2, w * 1.44, 0, 1.1);
         woodCut(ctx, -w * 0.30, y - r * 0.12, w * 0.24, -1.1, 1);
         woodCut(ctx, w * 0.30, y - r * 0.12, w * 0.24, M_PI + 1.1, 1);
         break;
      }
      case WOOD_STAR:
         woodStar(ctx, 0, y, r, 0.42, 5, M_PI / 2 + tilt);
         for (int i = 0; i < 5; i++) {
            double angle = M_PI / 2 + tilt + i * 2 * M_PI / 5;

            woodCut(ctx, r * 0.22 * cos(angle), y + r * 0.22 * sin(angle), r * 0.42, angle, fmax(0.8, r * 0.09));
         }
         break;
      case WOOD_CACTUS: {
         double w = 3 + tall * 0.085;

         woodLine(ctx, (double[]){ 0, w / 2, 0, tall - w / 2 }, 2, w);
         if (tall > 16) {
            woodLine(ctx, (double[]){ 0, tall * 0.36, -w * 1.65, tall * 0.36, -w * 1.65, tall * 0.62 }, 3, w * 0.78);
            woodLine(ctx, (double[]){ 0, tall * 0.50, w * 1.65, tall * 0.50, w * 1.65, tall * 0.76 }, 3, w * 0.78);
         }
         for (double z = 4; z < tall - 3; z += 4) {
            woodCut(ctx, -w * 0.22, z, 1.7, 0.9, 0.9);
            woodCut(ctx, w * 0.10, z + 1.6, 1.7, 0.9, 0.9);
         }
         break;
      }
      case WOOD_BIRD: {
         double s = r / 15;

         #define BIRD(u, v) (u) * s, y + (v) * s
         CGContextBeginPath(ctx);
         CGContextMoveToPoint(ctx, BIRD(-20, -2));
         CGContextAddCurveToPoint(ctx, BIRD(-9, 8), BIRD(4, 8), BIRD(11, 5));
         CGContextAddLineToPoint(ctx, BIRD(20, 7));
         CGContextAddLineToPoint(ctx, BIRD(13, 0));
         CGContextAddCurveToPoint(ctx, BIRD(8, -9), BIRD(-6, -9), BIRD(-20, -2));
         CGContextFillPath(ctx);
         woodShape(ctx, (double[]){ BIRD(-5, 3), BIRD(-13, 15), BIRD(6, 5) }, 3);
         woodShape(ctx, (double[]){ BIRD(-1, 3), BIRD(-3, 14), BIRD(9, 5) }, 3);
         for (int i = 0; i < 4; i++) {
            woodCut(ctx, BIRD(-13 + i * 5, 1), 4 * s, -0.9, fmax(0.8, 1.4 * s));
         }
         woodHole(ctx, BIRD(10, 2.6), 1.3 * s);
         #undef BIRD
         break;
      }
      case WOOD_FISH: {
         double s = r / 11;

         #define FISH(u, v) (u) * s, y + (v) * s
         CGContextBeginPath(ctx);
         CGContextMoveToPoint(ctx, FISH(15, 0));
         CGContextAddCurveToPoint(ctx, FISH(8, 9), FISH(-3, 8), FISH(-9, 1));
         CGContextAddLineToPoint(ctx, FISH(-16, 7));
         CGContextAddLineToPoint(ctx, FISH(-13.5, 0));
         CGContextAddLineToPoint(ctx, FISH(-16, -7));
         CGContextAddLineToPoint(ctx, FISH(-9, -1));
         CGContextAddCurveToPoint(ctx, FISH(-3, -8), FISH(8, -9), FISH(15, 0));
         CGContextFillPath(ctx);
         woodShape(ctx, (double[]){ FISH(-3, 5), FISH(0, 11), FISH(7, 5) }, 3);
         for (int i = 0; i < 4; i++) {
            woodCut(ctx, FISH(-5 + i * 3.4, 3.4), 2.6 * s, -0.9, fmax(0.7, 1.1 * s));
            woodCut(ctx, FISH(-5 + i * 3.4, -3.4), 2.6 * s, 0.9, fmax(0.7, 1.1 * s));
         }
         woodHole(ctx, FISH(10.4, 1.4), 1.3 * s);
         #undef FISH
         break;
      }
      case WOOD_FLOWER: {
         double head = 3 + tall * 0.10, top = tall - head * 1.25;

         woodLine(ctx, (double[]){ 0, 0, 0, top }, 2, 1.5);
         if (tall > 20) {
            plantLeaf(ctx, 0, tall * 0.22, 5 + tall * 0.10, 2.4, 0.7);
            plantLeaf(ctx, 0, tall * 0.30, 5 + tall * 0.10, 2.4, 2.44);
            woodCut(ctx, 1.8, tall * 0.22 + 1.5, 3 + tall * 0.05, 0.7, 0.8);
            woodCut(ctx, -1.8, tall * 0.30 + 1.5, 3 + tall * 0.05, 2.44, 0.8);
         }
         for (int i = 0; i < 8; i++) {
            plantLeaf(ctx, 0, top, head * 1.35, head * 0.36, i * M_PI / 4 + tilt);
         }
         woodHole(ctx, 0, top, head * 0.42);
         plantDot(ctx, 0, top, head * 0.22);
         break;
      }
      default:
         // Muted regions are the moon.
         plantDot(ctx, 0, y, r * 0.92);
         woodHole(ctx, r * 0.40, y + r * 0.22, r * 0.74);
   }
}

// The painted part of a volume slider: a black line with a round thumb.
static void drawWoodSlider(CGContextRef ctx, double x0, double x1, double y) {
   if (x1 > x0) {
      woodLine(ctx, (double[]){ x0 + 1.4, y, x1, y }, 2, 3);
   }
   plantFill(ctx, WOOD_INK, 1);
   plantDot(ctx, x1, y, 5.5);
}

/**
 * Makes the wash over the window: the cheap warm paper of a booklet.
 * Row 0 is the top of the window. The size is that of createBloom.
 *
 * @param strength double - the strength of the paint, 0 to 1
 * @return uint8_t * - RGBA pixels to free, or NULL
 */
static uint8_t *createPulp(double strength) {
   static const double straw[3] = { 0.90, 0.68, 0.26 };
   uint8_t *out = malloc(BLOOM_WIDTH * BLOOM_HEIGHT * 4);

   for (int y = 0; out && y < BLOOM_HEIGHT; y++) {
      for (int x = 0; x < BLOOM_WIDTH; x++) {
         double cloud = cloudNoise((double)x / BLOOM_WIDTH, (double)y / BLOOM_HEIGHT, 6, 47);

         putPixel(out + (y * BLOOM_WIDTH + x) * 4, straw, (0.13 + 0.13 * cloud) * strength);
      }
   }
   return out;
}

#endif
