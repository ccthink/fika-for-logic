// Draws dabs and controls with the theme code into a picture, so that the look can be checked
// without Logic Pro. The first argument is the output file.
#import "../theme/light-theme.m"

int main(int argc, const char **argv) {
   @autoreleasepool {
      static const CGFloat fills[4][4] = { { 0.36, 0.62, 0.38, 1 }, { 0.32, 0.45, 0.66, 1 }, { 0.80, 0.52, 0.30, 1 }, { 0.62, 0.42, 0.66, 1 } };
      CGContextRef ctx;
      CGImageRef image;
      NSBitmapImageRep *rep;

      paintStrength = FIKA_PAINT;
      isContentDark = YES;
      srgbSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
      ctx = CGBitmapContextCreate(NULL, 1600, 1200, 8, 0, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
      CGContextScaleCTM(ctx, 2, 2);
      CGContextSetRGBFillColor(ctx, TRACK_PAPER[0], TRACK_PAPER[1], TRACK_PAPER[2], 1);
      CGContextFillRect(ctx, CGRectMake(0, 0, 800, 600));
      for (int i = 0; i < 12; i++) {
         CGRect box = CGRectMake(20 + (i % 3) * 260, 20 + (i / 3) * 80, i % 3 == 2 ? 60 : 250, 65);
         CGPathRef path = CGPathCreateWithRoundedRect(box, 4, 4, NULL);

         // One call, two calls, and an outline over a flat fill.
         CGContextAddPath(ctx, path);
         if (i % 3 == 0) {
            drawAsDab(ctx, kCGPathFillStroke, fills[i / 3]);
         } else if (i % 3 == 1) {
            drawAsDab(ctx, kCGPathFill, fills[i / 3]);
            CGContextAddPath(ctx, path);
            drawAsDab(ctx, kCGPathStroke, fills[i / 3]);
         } else {
            CGContextSetRGBFillColor(ctx, fills[i / 3][0], fills[i / 3][1], fills[i / 3][2], 1);
            CGContextFillPath(ctx);
            CGContextAddPath(ctx, path);
            drawAsDab(ctx, kCGPathStroke, fills[i / 3]);
         }
         CGPathRelease(path);
      }
      paintDab(ctx, CGRectMake(660, 40, 21, 21), (double[]){ 0.88, 0.52, 0.48 }, 1.5, 2.6, 21, 0, NULL);
      paintDab(ctx, CGRectMake(700, 40, 21, 21), (double[]){ 0.92, 0.75, 0.45 }, 1.5, 2.6, 21, 0, NULL);
      paintDab(ctx, CGRectMake(660, 98, 60, 6), SLIDER_PIGMENT, 1.1, 1.4, REGION_ROUND, 0, NULL);
      paintDab(ctx, CGRectMake(711, 92, 18, 18), SLIDER_PIGMENT, 2, 2, REGION_ROUND, 0, NULL);
      paintStroke(ctx, CGRectMake(660, 130, 34, 27), (double[]){ 0.6, 0.76, 0.5 }, 1.15, SWATCH_SCALE, YES, YES, NULL);
      paintStroke(ctx, CGRectMake(20, 345, 500, 63), (double[]){ 0.6, 0.76, 0.5 }, 1, 1, YES, YES, NULL);
      paintDab(ctx, CGRectMake(740, 40, 20, 20), SEAL_PIGMENT, 1.5, 1.6, 4, 0, NULL);
      image = createPaintImage(createEnso(50, 50, 1, 1, -M_PI / 2), 50, 50);
      CGContextDrawImage(ctx, CGRectMake(740, 90, 25, 25), image);
      paintLook = LOOK_MEADOW;
      for (int i = 0; i < 8; i++) {
         double rgb[3] = { fills[i % 4][0], fills[i % 4][1], fills[i % 4][2] }, pigment[3];

         paintLook = i < 4 ? LOOK_MEADOW : LOOK_CORDEL;

         toPigment(rgb, pigment);
         paintMeadow(ctx, CGRectMake(20 + i % 4 * 180, i < 4 ? 447 : 520, 170, 63), rgb, pigment, NULL);
      }
      image = CGBitmapContextCreateImage(ctx);
      rep = [[NSBitmapImageRep alloc] initWithCGImage:image];
      [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@(argc > 1 ? argv[1] : "/tmp/fika-check.png") atomically:YES];
   }
   return 0;
}
