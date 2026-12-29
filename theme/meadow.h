// The meadow look: each region is a row of plants that grow with the loudness of the sound.
// It needs watercolor.h, and only the plain drawing calls of Core Graphics.
#ifndef MEADOW_H
#define MEADOW_H

#include <math.h>
#include <stdint.h>

enum { PLANT_POPPY, PLANT_MARIGOLD, PLANT_WHEAT, PLANT_DAISY, PLANT_FERN, PLANT_CORNFLOWER, PLANT_LAVENDER, PLANT_TULIP, PLANT_DANDELION, PLANT_KINDS };

// The height of a row that the gaps between plants are for, in points.
#define MEADOW_ROW 63.0
#define PLANT_SMALLEST 0.17
#define PLANT_TALLEST 0.90
#define PLANT_VARIANTS 4
// Half the widest plant, as a share of its height, plus a few points.
#define PLANT_REACH 26

typedef struct { double r, g, b; } PlantColor;

// A steady random number from 0 to 1 for a pair of numbers.
static inline double hashValue(int x, int y, uint32_t seed) {
   return (hashCell(x, y, seed) & 0xffff) / 65535.0;
}

static inline PlantColor plantColor(uint32_t hex) {
   return (PlantColor){ ((hex >> 16) & 255) / 255.0, ((hex >> 8) & 255) / 255.0, (hex & 255) / 255.0 };
}

static inline void plantFill(CGContextRef ctx, uint32_t hex, double alpha) {
   PlantColor c = plantColor(hex);

   CGContextSetRGBFillColor(ctx, c.r, c.g, c.b, alpha);
}

static inline void plantStroke(CGContextRef ctx, uint32_t hex, double width) {
   PlantColor c = plantColor(hex);

   CGContextSetRGBStrokeColor(ctx, c.r, c.g, c.b, 1);
   CGContextSetLineWidth(ctx, width);
}

static void plantDot(CGContextRef ctx, double x, double y, double r) {
   CGContextBeginPath(ctx);
   CGContextAddArc(ctx, x, y, r, 0, 2 * M_PI, 0);
   CGContextFillPath(ctx);
}

static void plantLeaf(CGContextRef ctx, double x, double y, double length, double width, double angle) {
   double c = cos(angle), s = sin(angle);
   #define LEAF_X(u, v) (x + (u) * c - (v) * s)
   #define LEAF_Y(u, v) (y + (u) * s + (v) * c)

   CGContextBeginPath(ctx);
   CGContextMoveToPoint(ctx, x, y);
   CGContextAddCurveToPoint(ctx, LEAF_X(length * 0.3, -width), LEAF_Y(length * 0.3, -width), LEAF_X(length * 0.7, -width), LEAF_Y(length * 0.7, -width), LEAF_X(length, 0), LEAF_Y(length, 0));
   CGContextAddCurveToPoint(ctx, LEAF_X(length * 0.7, width), LEAF_Y(length * 0.7, width), LEAF_X(length * 0.3, width), LEAF_Y(length * 0.3, width), x, y);
   CGContextFillPath(ctx);
   #undef LEAF_X
   #undef LEAF_Y
}

static void plantStem(CGContextRef ctx, double tx, double ty, uint32_t hex, double width) {
   plantStroke(ctx, hex, width);
   CGContextBeginPath(ctx);
   CGContextMoveToPoint(ctx, 0, 0);
   CGContextAddCurveToPoint(ctx, 0, ty * 0.45, tx * 0.7, ty * 0.7, tx, ty);
   CGContextStrokePath(ctx);
}

/**
 * Draws one plant. Its foot is at 0, 0 and it grows toward larger y.
 *
 * @param ctx CGContextRef - the drawing context
 * @param kind int - the kind of plant, such as PLANT_POPPY
 * @param tall double - the height in points
 * @param variant uint32_t - gives small differences between plants
 */
static void growPlant(CGContextRef ctx, int kind, double tall, uint32_t variant) {
   double lean = (hashValue((int)variant, kind, 5) - 0.5) * fmin(8, tall * 0.2), head, tx = lean, ty;

   CGContextSetLineCap(ctx, kCGLineCapRound);
   CGContextSetLineJoin(ctx, kCGLineJoinRound);
   switch (kind) {
      case PLANT_POPPY:
      case PLANT_MARIGOLD: {
         static const uint32_t red[4] = { 0xD9472F, 0xE45B3E, 0xCF3F2A, 0xE0523A }, orange[4] = { 0xEE8A2E, 0xF3A13F, 0xE67A22, 0xF0953A };
         const uint32_t *petals = kind == PLANT_POPPY ? red : orange;

         head = 2.2 + tall * 0.09;
         ty = tall - head;
         plantStem(ctx, tx, ty, 0x5F8A5E, 1.3);
         if (tall > 22) {
            plantFill(ctx, 0x6E9A68, 1);
            plantLeaf(ctx, tx * 0.2, tall * 0.28, 5 + tall * 0.09, 1.9, 0.6);
            plantLeaf(ctx, tx * 0.2, tall * 0.20, 4.5 + tall * 0.07, 1.8, 2.5);
         }
         for (int i = 0; i < 4; i++) {
            double angle = 0.4 + i * 1.57 + variant * 0.4;

            plantFill(ctx, petals[i], 0.95);
            plantDot(ctx, tx + head * 0.6 * cos(angle), ty + head * 0.5 * sin(angle), head * 0.7);
         }
         plantFill(ctx, kind == PLANT_POPPY ? 0x3A2430 : 0x9A4A16, 1);
         plantDot(ctx, tx, ty, head * 0.33);
         break;
      }
      case PLANT_WHEAT: {
         static const uint32_t grains[3] = { 0xE2AE3F, 0xCF9530, 0xEBC05C };
         double ear = tall * 0.40;
         int n = 0;

         ty = tall - 6;
         plantStem(ctx, tx, ty, 0xB0954A, 1.2);
         for (double z = 0; z < ear; z += 3.8, n++) {
            for (int side = -1; side <= 1; side += 2) {
               plantFill(ctx, grains[(n + side + (int)variant + 3) % 3], 1);
               plantLeaf(ctx, tx * (1 - z / tall), ty - z - 2, 7.2, 2, M_PI / 2 - side * 0.55);
            }
         }
         break;
      }
      case PLANT_DAISY:
         head = 2.8 + tall * 0.075;
         ty = tall - head * 1.3;
         plantStem(ctx, tx, ty, 0x6C9468, 1.3);
         for (int layer = 0; layer < 2; layer++) {
            plantFill(ctx, layer ? 0xFFFDF6 : 0xB9B6A2, 1);
            for (int i = 0; i < 9; i++) {
               plantLeaf(ctx, tx, ty - (layer ? 0 : 0.9), head * 1.38, head * 0.26, i * 2 * M_PI / 9 + variant * 0.3);
            }
         }
         plantFill(ctx, 0xEDB33B, 1);
         plantDot(ctx, tx, ty, head * 0.42);
         break;
      case PLANT_FERN:
         tx = lean * 1.5;
         ty = tall;
         plantStem(ctx, tx, ty, 0x4F8463, 1.2);
         for (double z = 0.12; z < 0.98; z += fmax(0.065, 3.8 / tall)) {
            double x = tx * pow(z, 1.6), length = (3 + tall * 0.15) * pow(1 - z, 0.7) + 1.2;

            plantFill(ctx, 0x78B088, 1);
            plantLeaf(ctx, x, tall * z, length, 1.4, M_PI / 2 + 1.05);
            plantFill(ctx, 0x5E9A72, 1);
            plantLeaf(ctx, x, tall * z, length, 1.4, M_PI / 2 - 1.05);
         }
         break;
      case PLANT_CORNFLOWER: {
         static const uint32_t petals[3] = { 0x3F6FC4, 0x5C8AD8, 0x3560B0 };

         head = 2.8 + tall * 0.072;
         ty = tall - head * 1.3;
         plantStem(ctx, tx, ty, 0x6F9287, 1.3);
         for (int i = 0; i < 8; i++) {
            double angle = i * M_PI / 4 + variant * 0.2;

            plantFill(ctx, petals[i % 3], 1);
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, tx, ty);
            CGContextAddLineToPoint(ctx, tx + head * 1.4 * cos(angle - 0.26), ty + head * 1.4 * sin(angle - 0.26));
            CGContextAddLineToPoint(ctx, tx + head * cos(angle), ty + head * sin(angle));
            CGContextAddLineToPoint(ctx, tx + head * 1.4 * cos(angle + 0.26), ty + head * 1.4 * sin(angle + 0.26));
            CGContextFillPath(ctx);
         }
         plantFill(ctx, 0x2C3F86, 1);
         plantDot(ctx, tx, ty, head * 0.34);
         break;
      }
      case PLANT_LAVENDER: {
         static const uint32_t buds[4] = { 0x7C6BB5, 0x9B87CC, 0x6A5AA6, 0xB09BDB };
         int n = 0;

         ty = tall - 2;
         plantStem(ctx, tx, ty, 0x7C9A78, 1.1);
         for (double z = 0; z < tall * 0.55; z += 3.1, n++) {
            plantFill(ctx, buds[(n * 3 + variant) % 4], 1);
            plantDot(ctx, tx * (1 - z / tall) + (n % 2 ? 1.7 : -1.7), ty - z, 2.1);
         }
         break;
      }
      case PLANT_TULIP: {
         static const uint32_t petals[3] = { 0xE58AA0, 0xDB7590, 0xF2A9B8 };

         head = 3 + tall * 0.075;
         tx = lean * 0.6;
         ty = tall - head * 1.5;
         plantStem(ctx, tx, ty, 0x6A9A62, 1.6);
         plantFill(ctx, 0x7FAE74, 1);
         plantLeaf(ctx, 0, 0, tall * 0.52, 2.4, 1.95);
         plantLeaf(ctx, 0, 0, tall * 0.46, 2.2, 1.2);
         for (int i = 0; i < 3; i++) {
            double side = i == 0 ? -0.45 : i == 1 ? 0.45 : 0;

            plantFill(ctx, petals[i], 1);
            plantLeaf(ctx, tx + side * head, ty - head * 0.8, head * 2.3, head * 0.64, M_PI / 2 - side * 0.5);
         }
         break;
      }
      default:
         head = 3.4 + tall * 0.09;
         ty = tall - head * 1.2;
         plantStem(ctx, tx, ty, 0x8FA57C, 1.1);
         plantFill(ctx, 0xFFFFFF, 0.5);
         plantDot(ctx, tx, ty, head * 1.1);
         for (int i = 0; i < 14; i++) {
            double angle = i * M_PI / 7;

            plantStroke(ctx, 0x9A9C97, 0.55);
            CGContextBeginPath(ctx);
            CGContextMoveToPoint(ctx, tx, ty);
            CGContextAddLineToPoint(ctx, tx + head * cos(angle), ty + head * sin(angle));
            CGContextStrokePath(ctx);
            plantFill(ctx, 0xFFFFFF, 1);
            plantDot(ctx, tx + head * 1.06 * cos(angle), ty + head * 1.06 * sin(angle), 1.05);
         }
         plantFill(ctx, 0xA08C62, 1);
         plantDot(ctx, tx, ty, 1.5);
   }
}

/**
 * Gives the plant for the color of a track. Muted regions are gray, so they go to seed.
 *
 * @param rgb const double * - the color from 0 to 1
 * @return int - the kind of plant
 */
static int plantFor(const double *rgb) {
   double high = fmax(rgb[0], fmax(rgb[1], rgb[2])), low = fmin(rgb[0], fmin(rgb[1], rgb[2])), spread = high - low, hue;

   if (high <= 0 || spread / high < 0.16) {
      return PLANT_DANDELION;
   }
   hue = high == rgb[0] ? 60 * fmod((rgb[1] - rgb[2]) / spread + 6, 6) : high == rgb[1] ? 60 * ((rgb[2] - rgb[0]) / spread + 2) : 60 * ((rgb[0] - rgb[1]) / spread + 4);
   return hue < 16 || hue >= 346 ? PLANT_POPPY : hue < 40 ? PLANT_MARIGOLD : hue < 68 ? PLANT_WHEAT : hue < 100 ? PLANT_DAISY : hue < 160 ? PLANT_FERN
      : hue < 192 ? PLANT_DAISY : hue < 246 ? PLANT_CORNFLOWER : hue < 290 ? PLANT_LAVENDER : PLANT_TULIP;
}

typedef void (*PlantPainter)(CGContextRef ctx, int kind, double x, double ground, double tall, uint32_t variant, int up);

/**
 * Plants a row. The places depend only on x and the row, so they stay put in each partial redraw
 * and while Logic scrolls.
 *
 * @param ctx CGContextRef - the drawing context
 * @param x0 double - the start of the region
 * @param x1 double - the end of the region
 * @param ground double - the y of the ground
 * @param high double - the height of the region
 * @param up int - 1 if larger y is higher on the screen, else -1
 * @param seen0 double - the start of the part to draw
 * @param seen1 double - the end of the part to draw
 * @param kind int - the kind of plant
 * @param row int - a number for the row
 * @param swell const Swell * - the loudness, or NULL for an even row
 * @param isWood int - 1 for woodcut figures on a black line, 0 for plants in grass
 * @param paint PlantPainter - draws one plant
 */
static void plantRow(CGContextRef ctx, double x0, double x1, double ground, double high, int up, double seen0, double seen1, int kind, int row, const Swell *swell, int isWood, PlantPainter paint) {
   static const double plants[PLANT_KINDS] = { 10.5, 10.5, 6.6, 10, 7.4, 10.5, 6.6, 11, 12.5 }, woods[PLANT_KINDS] = { 20, 27, 21, 24, 29, 33, 32, 15, 24 };
   const double *gaps = isWood ? woods : plants;
   double scale = fmin(2.2, fmax(0.6, high / MEADOW_ROW)), gap = gaps[kind] * scale, reach = PLANT_REACH * scale;
   double from = fmax(x0, seen0 - reach), to = fmin(x1, seen1 + reach);

   plantStroke(ctx, isWood ? 0x241C1A : 0x8DB07C, isWood ? 2.2 : 0.8);
   CGContextSetLineCap(ctx, kCGLineCapRound);
   CGContextBeginPath(ctx);
   // The ground of a woodcut is a black line with small nicks.
   for (int n = (int)ceil((fmax(x0, seen0 - 12) + 1) / 8); isWood && n * 8 < fmin(x1, seen1 + 12) - 1; n++) {
      double y = ground + (hashValue(n, row, 26) - 0.5) * 0.7;

      CGContextMoveToPoint(ctx, n * 8, y);
      CGContextAddLineToPoint(ctx, fmin(x1 - 1, n * 8 + 4.6 + hashValue(n, row, 27) * 1.2), y);
   }
   for (int n = (int)ceil((fmax(x0, seen0 - 8) + 1) / 3.6); !isWood && n * 3.6 < fmin(x1, seen1 + 8) - 1; n++) {
      double blade = (3 + hashValue(n, row, 21) * 4.5) * scale;

      CGContextMoveToPoint(ctx, n * 3.6, ground);
      CGContextAddLineToPoint(ctx, n * 3.6 + (hashValue(n, row, 22) - 0.5) * 4, ground + up * blade);
   }
   CGContextStrokePath(ctx);
   for (int n = (int)floor(from / gap) - 1; n * gap <= to + gap; n++) {
      double x = n * gap + (hashValue(n, row, 23) - 0.5) * gap * (isWood ? 0.16 : 0.45), edge = fmin(1, 0.45 + fmin(x - x0, x1 - x) / (30 * scale));
      double level = swell ? (swellAt(swell, x) - SWELL_THIN) / (SWELL_FULL - SWELL_THIN) : 0.55 + 0.15 * sin(x / 60);
      double share = PLANT_SMALLEST + (PLANT_TALLEST - PLANT_SMALLEST) * fmin(1, fmax(0, level));

      if (x < x0 + (isWood ? 9 : 6) || x > x1 - (isWood ? 9 : 6)) {
         continue;
      }
      paint(ctx, kind, x, ground, fmax(8, high * share * edge * (0.86 + 0.14 * hashValue(n, row, 24))), hashCell(n, row, 25) % PLANT_VARIANTS, up);
   }
}

// A ladybird for a track that is armed. The letter goes on top of it.
static void drawLadybird(CGContextRef ctx, double x, double y, double r, int up) {
   plantFill(ctx, 0x2E2326, 1);
   plantDot(ctx, x, y + up * r * 0.82, r * 0.46);
   plantFill(ctx, 0xD8402F, 1);
   plantDot(ctx, x, y, r);
   plantFill(ctx, 0x2E2326, 0.9);
   for (int side = -1; side <= 1; side += 2) {
      plantDot(ctx, x + side * r * 0.68, y + up * r * 0.30, r * 0.17);
      plantDot(ctx, x + side * r * 0.60, y - up * r * 0.46, r * 0.17);
   }
}

// The painted part of a volume slider: a stem with two leaves, and a bud on the thumb.
static void drawStemSlider(CGContextRef ctx, double x0, double x1, double y, int hasBud) {
   if (x1 > x0) {
      plantStroke(ctx, 0x6C9468, 2.8);
      CGContextSetLineCap(ctx, kCGLineCapRound);
      CGContextBeginPath(ctx);
      CGContextMoveToPoint(ctx, x0 + 1.4, y);
      CGContextAddLineToPoint(ctx, x1, y);
      CGContextStrokePath(ctx);
      plantFill(ctx, 0x7FAE74, 1);
      if (x1 - x0 > 24) {
         plantLeaf(ctx, x0 + 9, y, 8.5, 2.3, 0.7);
         plantLeaf(ctx, x0 + 15, y, 8, 2.2, -0.7);
      }
   }
   if (hasBud) {
      plantFill(ctx, 0xE45B3E, 1);
      plantDot(ctx, x1, y, 6);
      plantFill(ctx, 0xF6B7A6, 1);
      plantDot(ctx, x1 - 1.6, y - 1.6, 1.7);
   }
}

/**
 * Makes the washes over the window: cool morning sky at the top, warm light at the bottom.
 * Row 0 is the top of the window. The size is that of createBloom.
 *
 * @param strength double - the strength of the paint, 0 to 1
 * @return uint8_t * - RGBA pixels to free, or NULL
 */
static uint8_t *createSky(double strength) {
   static const double cool[3] = { 0.52, 0.76, 0.78 }, warm[3] = { 0.96, 0.60, 0.44 };
   uint8_t *out = malloc(BLOOM_WIDTH * BLOOM_HEIGHT * 4);

   for (int y = 0; out && y < BLOOM_HEIGHT; y++) {
      for (int x = 0; x < BLOOM_WIDTH; x++) {
         double u = (double)x / BLOOM_WIDTH, v = (double)y / BLOOM_HEIGHT + (cloudNoise(u, (double)y / BLOOM_HEIGHT, 5, 83) - 0.5) * 0.35;
         double top = 1 - smoothRange(0, 0.45, v), low = smoothRange(0.4, 1.05, v);

         putPixel(out + (y * BLOOM_WIDTH + x) * 4, top > 0 ? cool : warm, (top * 0.24 + low * 0.24) * strength);
      }
   }
   return out;
}

#endif
