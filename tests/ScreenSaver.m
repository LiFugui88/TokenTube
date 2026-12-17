#import <ScreenSaver/ScreenSaver.h>

@interface ScreenSaverView (TokenTubeTesting)
- (void)paint:(double)time;
@end

// Exercise the actual bundle in an offscreen bitmap. No system settings change.
int main(int argc, char **argv) {
  @autoreleasepool {
    [NSApplication sharedApplication];
    NSString *path = argc > 1 ? [NSString stringWithUTF8String:argv[1]]
                              : @"build/TokenTubeClassic.saver";
    if (!path.isAbsolutePath)
      path = [NSFileManager.defaultManager.currentDirectoryPath
          stringByAppendingPathComponent:path];
    NSBundle *bundle = [NSBundle bundleWithPath:path];
    if (![bundle.principalClass isSubclassOfClass:ScreenSaverView.class])
      return 1;
    for (NSValue *sizeValue in @[
           [NSValue valueWithSize:NSMakeSize(2560, 1440)],
           [NSValue valueWithSize:NSMakeSize(1728, 1117)]
         ])
      @autoreleasepool {
        NSSize size = sizeValue.sizeValue;
        ScreenSaverView *view = [[bundle.principalClass alloc]
            initWithFrame:NSMakeRect(0, 0, size.width, size.height)
                isPreview:NO];
        NSBitmapImageRep *bitmap = [[NSBitmapImageRep alloc]
            initWithBitmapDataPlanes:NULL
                          pixelsWide:size.width
                          pixelsHigh:size.height
                       bitsPerSample:8
                     samplesPerPixel:4
                            hasAlpha:YES
                            isPlanar:NO
                      colorSpaceName:NSDeviceRGBColorSpace
                         bytesPerRow:0
                        bitsPerPixel:32];
        NSGraphicsContext.currentContext =
            [NSGraphicsContext graphicsContextWithBitmapImageRep:bitmap];
        NSMutableSet *states = [NSMutableSet new];
        [view startAnimation];
        [view animateOneFrame];
        [view drawRect:view.bounds];
        for (int i = 0; i < 6; i++) {
          [view paint:i == 0 ? 0 : (i - 1) * 2.6 + 1.67];
          // Sample only the logo region. Thresholding ignores the dim moving
          // scan band.
          NSMutableData *mask = [NSMutableData data];
          for (int y = size.height / 2; y < size.height / 2 + size.width * .11;
               y += 4) {
            unsigned char *row = bitmap.bitmapData + y * bitmap.bytesPerRow;
            for (int x = size.width * .45; x < size.width * .74; x += 4) {
              unsigned char lit =
                  MAX(row[x * 4], MAX(row[x * 4 + 1], row[x * 4 + 2])) > 130;
              [mask appendBytes:&lit length:1];
            }
          }
          if (!memchr(mask.bytes, 1, mask.length))
            return 2;
          [states addObject:mask];
        }
        [view stopAnimation];
        if (states.count != 6)
          return 3;
        NSLog(@"%@ passed: Token and five distinct logos",
              NSStringFromSize(size));
      }
  }
}
