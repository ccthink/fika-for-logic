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
      srgbSpace = CGColorSpaceCreateWithName(kCGColorSpaceSRGB);
      ctx = CGBitmapContextCreate(NULL, 1600, 900, 8, 0, srgbSpace, (CGBitmapInfo)kCGImageAlphaPremultipliedLast);
      CGContextScaleCTM(ctx, 2, 2);
      CGContextSetRGBFillColor(ctx, TRACK_PAPER[0], TRACK_PAPER[1], TRACK_PAPER[2], 1);
      CGContextFillRect(ctx, CGRectMake(0, 0, 800, 450));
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
      paintDab(ctx, CGRectMake(660, 40, 22, 21), (CGFloat[]){ 0.85, 0.2, 0.17 }, 3, BUTTON_IMAGE_HEIGHT, 0, NULL);
      paintDab(ctx, CGRectMake(700, 40, 22, 21), (CGFloat[]){ 0.9, 0.72, 0.2 }, 3, BUTTON_IMAGE_HEIGHT, 0, NULL);
      paintDab(ctx, CGRectMake(660, 98, 60, 6), (CGFloat[]){ 0.78, 0.47, 0.34 }, 1.4, REGION_ROUND, 0, NULL);
      image = createPaintImage(createDrop(40, 40, SLIDER_PIGMENT), 40, 40);
      CGContextDrawImage(ctx, CGRectMake(710, 91, 20, 20), image);
      image = CGBitmapContextCreateImage(ctx);
      rep = [[NSBitmapImageRep alloc] initWithCGImage:image];
      [[rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@(argc > 1 ? argv[1] : "/tmp/fika-check.png") atomically:YES];
   }
   return 0;
}
