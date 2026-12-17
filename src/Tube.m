#import <ScreenSaver/ScreenSaver.h>
#import <QuartzCore/QuartzCore.h>
#import <Accelerate/Accelerate.h>
static double sat(double x) { return fmax(0, fmin(1, x)); }
static NSBitmapImageRep *bmp(int w, int h) {
    return [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                   pixelsWide:w
                                                   pixelsHigh:h
                                                bitsPerSample:8
                                              samplesPerPixel:4
                                                     hasAlpha:YES
                                                     isPlanar:NO
                                               colorSpaceName:NSDeviceRGBColorSpace
                                                  bytesPerRow:w * 4
                                                 bitsPerPixel:32];
}
#include "controls.h"
static double boxdist(double x, double y, double w, double h, double r) {
    double a = fabs(x) - w + r, b = fabs(y) - h + r;
    return hypot(fmax(a, 0), fmax(b, 0)) + fmin(fmax(a, b), 0) - r;
}
static double bell(double x) { return exp(-x * x); }
static void lettering(NSArray *parts, double center, double y, double width) {
    NSMutableAttributedString *s = [NSMutableAttributedString new];
    for (NSArray *part in parts) {
        NSFont *f =
            [NSFont fontWithName:part[1] size:[part[2] doubleValue]] ?: [NSFont boldSystemFontOfSize:100];
        [s appendAttributedString:[[NSAttributedString alloc]
                                      initWithString:part[0]
                                          attributes:@{
                                              NSFontAttributeName : f,
                                              NSForegroundColorAttributeName : part[3],
                                              NSKernAttributeName : part[4],
                                              NSBaselineOffsetAttributeName : part[5]
                                          }]];
    }
    [NSGraphicsContext saveGraphicsState];
    NSAffineTransform *m = [NSAffineTransform transform];
    [m translateXBy:center yBy:y];
    [m scaleBy:width / s.size.width];
    [m concat];
    [s drawAtPoint:NSMakePoint(-s.size.width * .5, -s.size.height * .5)];
    [NSGraphicsContext restoreGraphicsState];
}
static NSImage *plate(int W, int H) {
    double scale = W / 1600., height = H / scale, half = height / 2 - 74;
    int w = W, h = H;
    NSBitmapImageRep *src = bmp(w, h), *blur = bmp(w, h), *out = bmp(W, H), *halo = bmp(w, h);
    memset(src.bitmapData, 0, w * h * 4);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:src];
    NSColor *white = [NSColor colorWithDeviceRed:1 green:.963 blue:.81 alpha:1],
            *gold = [NSColor colorWithDeviceRed:1 green:.58 blue:.165 alpha:1],
            *mint = [NSColor colorWithDeviceRed:.46 green:1 blue:.76 alpha:1];
    double sz = fmin(1, half / 348), cx = 800 * scale;
    lettering(
        @[
            @[ @"天才", @"PingFangSC-Semibold", @100, white, @5, @2 ],
            @[ @" ＝ ", @"PingFangSC-Medium", @88, white, @0, @6 ],
            @[ @"1%", @"AvenirNext-Heavy", @113, white, @(-5), @0 ],
            @[ @" 灵感", @"PingFangSC-Semibold", @100, white, @5, @2 ]
        ],
        cx, H * .5 + scale * sz * 94, scale * sz * 783);
    lettering(
        @[
            @[ @"＋", @"PingFangSC-Semibold", @85, gold, @0, @4 ],
            @[ @"99%", @"AvenirNext-Heavy", @114, gold, @(-6), @0 ],
            @[ @" Token", @"AvenirNext-HeavyItalic", @108, NSColor.clearColor, @(-5), @0 ]
        ],
        cx, H * .5 - scale * sz * 75, scale * sz * 974);
    lettering(@[ @[ @"CH  01", @"Menlo-Bold", @48, mint, @1, @0 ] ], cx + scale * 441,
              H * .5 + scale * half * .776, scale * 113);
    [NSGraphicsContext restoreGraphicsState];
    unsigned char *p = src.bitmapData, *b = blur.bitmapData, *d = out.bitmapData, *q = halo.bitmapData;
    vImage_Buffer a = {p, h, w, w * 4}, z = {b, h, w, w * 4}, l = {q, h, w, w * 4};
    vImageTentConvolve_ARGB8888(&a, &z, NULL, 0, 0, (int)(scale * 16) | 1, (int)(scale * 16) | 1, NULL,
                                kvImageEdgeExtend);
    vImageTentConvolve_ARGB8888(&z, &l, NULL, 0, 0, (int)(scale * 83) | 1, (int)(scale * 83) | 1, NULL,
                                kvImageEdgeExtend);
    dispatch_apply(H, dispatch_get_global_queue(QOS_CLASS_USER_INITIATED, 0), ^(size_t j) {
      uint32_t seed = 31 + j * 762471;
      for (int k = 0; k < W; k++) {
          double X = (k + .5) / scale, Y = (j + .5) / scale - height * .5, xx = X - 677;
          double x = xx / 606, y = Y / half, r = x * x + y * y;
          double u = x * (1 + .077 * y * y + .055 * x * x), v = y * (1 + .094 * x * x + .048 * y * y);
          double edge = boxdist(x * 606 * (1 + .065 * y * y), Y * (1 + .074 * x * x), 606, half, 120);
          double frame = boxdist(xx, Y, 641, height * .5 - 33, 81),
                 rim = boxdist(X - 800, Y, 800, height * .5, 46);
          seed = 1664525 * seed + 1013904223;
          double noise = ((seed >> 24) / 255. - .5);
          double light = -(.51 * y + .49 * x), wall = 1 + .05 * light - .05 * X / 1600;
          double R = 233, G = 217, B = 184;
          wall -= .38 * exp(-fabs(rim) * .117);
          wall += .16 * bell((rim + 10) / 5) * light;
          wall -= .32 * exp(-fabs(frame) / 5);
          if (rim > 0) {
              wall = .10 + .20 * exp(-rim * .3);
          }
          double val = wall * 3 + noise * 11;
          if (frame < 0) {
              double m = .83 + .22 * light + .17 * cos((xx + Y * .8) / 92) + .22 * cos(xx / 58);
              double a = frame > -2    ? 48
                         : frame > -5  ? 244 * m
                         : frame > -8  ? 165 * m
                         : frame > -10 ? 75 * m
                         : frame > -13 ? 23
                         : frame > -15 ? 88 * m
                                       : 34 + light * 9;
              a += 13 * bell((edge - 28) / 10) - 19 * bell(edge / 9) - 8 * light * bell((edge - 14) / 9);
              if (edge > 0 && edge < 6)
                  a = 15 + 7 * light + 29 * bell((edge - 4) / 1.3);
              R = a * 1.04;
              G = a;
              B = a * .91;
              wall = 1;
              val = noise * 7;
          }
          if (edge < 0) {
              double vig = sat(1 - .43 * r), lines = cos(j * 2 * M_PI / 4 + .16 * y * y);
              double gl = bell((x + .56) / .46) * bell((y + .79 - .15 * x * x) / .22);
              double window =
                  bell((y + .83 - .18 * x * x) / .073) * sat((x + .86) * 15) * sat((-.22 - x) * 12);
              double side = bell((x - .948 + .066 * y * y) / .018) * bell((y + .24) / .4);
              double shade = 1 - exp(edge / 12) * .85;
              double field = (.36 + .64 * vig) * (1 + .093 * lines) * shade;
              double gloss = (gl * 27 + window * 23 + side * 31 + bell((edge + 12) / 6) * (9 + light * 8) +
                              bell((edge + 2) / 1.2) * 17);
              R = 9 * field + gloss * .82;
              G = 47 * field + gloss;
              B = 51 * field + gloss * 1.09;
              val = noise * 11;
              double tx = cx + 606 * u * scale, ty = h * .5 + half * (v - .052 * x * x) * scale;
              int ix = tx, iy = ty;
              if (ix > 3 && ix < w - 4 && iy >= 0 && iy < h - 1) {
                  double f = ty - iy, g = tx - ix;
                  for (int c = 0; c < 3; c++) {
                      int off = (iy * w + ix) * 4 + c, t = off + (c - 1) * 4;
                      double lum = (1 - f) * ((1 - g) * p[t] + g * p[t + 4]) +
                                   f * ((1 - g) * p[t + 4 * w] + g * p[t + 4 * w + 4]);
                      double pix = (lum * .86 + b[off] * .32 + q[off] * .28) * (.88 + .18 * lines) *
                                   ((k + c) % 3 == 0 ? 1.06 : .965);
                      if (!c)
                          R += pix;
                      else if (c == 1)
                          G += pix;
                      else
                          B += pix;
                  }
              }
          }
          unsigned char *dst = d + 4 * (j * W + k);
          dst[0] = 255 * sat((R * wall + val) / 255);
          dst[1] = 255 * sat((G * wall + val) / 255);
          dst[2] = 255 * sat((B * wall + val) / 255);
          dst[3] = 255;
      }
    });
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:out];
    CGContextRef ctx = NSGraphicsContext.currentContext.CGContext;
    CGContextTranslateCTM(ctx, 1345 * scale, H - 33 * scale);
    CGContextScaleCTM(ctx, scale, -scale);
    Controls(ctx, height - 66);
    [NSGraphicsContext restoreGraphicsState];
    NSImage *im = [[NSImage alloc] initWithSize:NSMakeSize(W, H)];
    [im addRepresentation:out];
    return im;
}
static NSImage *wordLayer(int index, NSBundle *bundle) {
    const int w = 1040, h = 460;
    NSBitmapImageRep *src = bmp(w, h), *near = bmp(w, h), *far = bmp(w, h), *dst = bmp(w, h);
    memset(src.bitmapData, 0, w * h * 4);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:src];
    if (!index) {
        NSColor *gold = [NSColor colorWithDeviceRed:1 green:.58 blue:.165 alpha:1],
                *clear = NSColor.clearColor;
        lettering(
            @[
                @[ @"＋", @"PingFangSC-Semibold", @85, clear, @0, @4 ],
                @[ @"99%", @"AvenirNext-Heavy", @114, clear, @(-6), @0 ],
                @[ @" Token", @"AvenirNext-HeavyItalic", @108, gold, @(-5), @0 ]
            ],
            -30, 230, 1948);
    } else {
        NSString *name = [NSString stringWithFormat:@"mark%d", index];
#if defined(RENDER_VIDEO) || defined(BAKE_IMAGES)
        NSString *path = [NSString stringWithFormat:@"assets/%@.png", name];
#else
        NSString *path = [bundle pathForResource:name ofType:@"png"];
#endif
        NSImage *im = [[NSImage alloc] initWithContentsOfFile:path];
#if defined(RENDER_VIDEO) || defined(BAKE_IMAGES)
        if (!im) {
            NSLog(@"Missing logo: %@", name);
            exit(1);
        }
#endif
        [im drawInRect:NSMakeRect(0, 0, w, h)];
    }
    [NSGraphicsContext restoreGraphicsState];
    unsigned char *p = src.bitmapData, *b = near.bitmapData, *q = far.bitmapData, *o = dst.bitmapData;
    vImage_Buffer a = {p, h, w, w * 4}, z = {b, h, w, w * 4}, l = {q, h, w, w * 4};
    vImageTentConvolve_ARGB8888(&a, &z, NULL, 0, 0, 33, 33, NULL, kvImageEdgeExtend);
    vImageTentConvolve_ARGB8888(&z, &l, NULL, 0, 0, 165, 165, NULL, kvImageEdgeExtend);
    for (int j = 0; j < h; j++)
        for (int k = 0; k < w; k++) {
            double x = (k * .5 + 15) / 606., y = (j * .5 - 40) / 391.;
            int ix = round(k + x * 1212 * (.077 * y * y + .055 * x * x));
            int iy = round(j + y * 782 * (.094 * x * x + .048 * y * y) - 40 * x * x);
            int n = (j * w + k) * 4;
            for (int c = 0; c < 3; c++) {
                double v = 0;
                if (ix > 2 && ix < w - 3 && iy >= 0 && iy < h) {
                    int i = (iy * w + ix) * 4 + c;
                    v = (p[i + (c - 1) * 4] * .86 + b[i] * .32 + q[i] * .28) *
                        (.88 + .17 * cos(j * M_PI / 2)) * ((k + c) % 3 == 0 ? 1.06 : .965);
                }
                o[n + c] = fmin(v, 255);
            }
            o[n + 3] = 255;
        }
    NSImage *im = [[NSImage alloc] initWithSize:NSMakeSize(w, h)];
    [im addRepresentation:dst];
    return im;
}
static void displayWord(NSArray<NSImage *> *marks, double time, double s, double mid) {
    // Five 2.6-second beats. Return to the original word between marks.
    double beat = fmod(time, 13.) / 2.6, pos = (beat - floor(beat)) * 2.6;
    int brand = 1 + (int)floor(beat);
    BOOL show = pos >= 1.12 && pos < 2.36;
    double dt = pos < 1.74 ? pos - 1.12 : pos - 2.36;
    NSRect area = NSMakeRect(692 * s, mid - 190 * s, 520 * s, 230 * s);
    NSImage *active = marks[show ? brand : 0];
    if (fabs(dt) > .146) {
        [active drawInRect:area fromRect:NSZeroRect operation:NSCompositingOperationPlusLighter fraction:1];
        return;
    }
    double strength = 1 - fabs(dt) / .15;
    uint32_t rnd = 117 + (uint32_t)llround(fmod(time, 13.) * 24) * 13711;
    [NSGraphicsContext saveGraphicsState];
    NSRectClip(area);
    for (double off = 0; off < 230;) {
        rnd = rnd * 1664525 + 1013904223;
        int rows = 3 + ((rnd >> 16) % 21);
        double drift = ((int)(rnd % 63) - 31) * strength;
        NSRect slice = NSMakeRect(area.origin.x, area.origin.y + off * s, 520 * s, rows * s);
        [NSGraphicsContext saveGraphicsState];
        NSRectClip(slice);
        NSImage *img = (rnd >> 24) < strength * 94 ? marks[show ? 0 : brand] : active;
        [img drawInRect:NSOffsetRect(area, s * drift, 0)
               fromRect:NSZeroRect
              operation:NSCompositingOperationPlusLighter
               fraction:1 - strength * .27];
        CGContextRef ctx = NSGraphicsContext.currentContext.CGContext;
        for (int pass = -1; pass <= 1; pass += 2) {
            CGContextSaveGState(ctx);
            CGContextSetBlendMode(ctx, kCGBlendModeScreen);
            CGContextClipToRect(ctx, NSOffsetRect(area, s * (drift + pass * strength * 19), 0));
            CGContextSetAlpha(ctx, .82 * strength);
            CGContextBeginTransparencyLayer(ctx, NULL);
            [img drawInRect:NSOffsetRect(area, s * (drift + pass * strength * 19), 0)
                   fromRect:NSZeroRect
                  operation:NSCompositingOperationCopy
                   fraction:1];
            CGContextSetBlendMode(ctx, kCGBlendModeMultiply);
            CGContextSetRGBFillColor(ctx, pass < 0 ? .86 : 0, pass > 0 ? .81 : 0, pass > 0 ? .98 : .17, 1);
            CGContextFillRect(ctx, slice);
            CGContextEndTransparencyLayer(ctx);
            CGContextRestoreGState(ctx);
        }
        [NSGraphicsContext restoreGraphicsState];
        off += rows;
    }
    for (int i = 0; i < 31; i++) {
        rnd = 1664525 * rnd + 1013904223;
        [[NSColor colorWithDeviceRed:i % 2 ? .2 : 1 green:.85 blue:i % 2 ? 1 : .5
                               alpha:strength * .62] setFill];
        NSRectFillUsingOperation(NSMakeRect((708 + rnd % 395) * s, mid - (16 + (rnd >> 16) % 133) * s,
                                            (4 + (rnd >> 8) % 77) * s, s * (1 + i % 3)),
                                 NSCompositingOperationSourceOver);
    }
    [NSGraphicsContext restoreGraphicsState];
}

// The two screens share read-only pages. Avoid decoding images or doing full-screen
// convolution on the serial drawing thread while macOS is covering the desktop.
static NSImage *cachedImage(NSBundle *bundle, NSString *name, int width, int height) {
    NSURL *url = [bundle URLForResource:name withExtension:@"rgba"];
    if (!url)
        return nil;
    NSData *bytes = [NSData dataWithContentsOfURL:url options:NSDataReadingMappedAlways error:nil];
    if (bytes.length != (NSUInteger)width * height * 4)
        return nil;
    CGDataProviderRef provider = CGDataProviderCreateWithCFData((__bridge CFDataRef)bytes);
    CGColorSpaceRef rgb = CGColorSpaceCreateDeviceRGB();
    CGImageRef image =
        CGImageCreate(width, height, 8, 32, 4 * width, rgb, (CGBitmapInfo)kCGImageAlphaPremultipliedLast,
                      provider, NULL, false, kCGRenderingIntentDefault);
    NSImage *result = image ? [[NSImage alloc] initWithCGImage:image size:NSMakeSize(width, height)] : nil;
    if (image)
        CGImageRelease(image);
    CGColorSpaceRelease(rgb);
    CGDataProviderRelease(provider);
    return result;
}

@interface TokenTubeClassicView : ScreenSaverView
@end
@implementation TokenTubeClassicView {
    NSImage *_plate;
    NSMutableArray *_words;
    NSBezierPath *_glass;
    NSSize _size;
}
- (instancetype)initWithFrame:(NSRect)frame isPreview:(BOOL)preview {
    if ((self = [super initWithFrame:frame isPreview:preview])) {
        self.animationTimeInterval = 1. / 24;
    }
    return self;
}
- (void)animateOneFrame {
    [self setNeedsDisplay:YES];
}
- (void)drawRect:(NSRect)rect {
    [self paint:-1];
}
- (double)frameTime {
    // The legacy host paints both screens serially. Pair consecutive draws from
    // different views, but never wait for a missing screen or accumulate drift.
    static __weak TokenTubeClassicView *first;
    static double stamp;
    double now = CACurrentMediaTime();
    if (self.isPreview)
        return now;
    @synchronized([TokenTubeClassicView class]) {
        TokenTubeClassicView *other = first;
        if (other && other != self && now >= stamp && now - stamp < .080) {
            first = nil;
            return stamp;
        }
        first = self;
        stamp = now;
        return now;
    }
}
- (void)paint:(double)t {
    NSRect R = self.bounds;
    double w = R.size.width, h = R.size.height;
    if (w <= 0 || h <= 0)
        return;
    double inset = 0;
    if (!self.isPreview) {
        NSScreen *screen = self.window.screen;
        if (screen && fabs(screen.frame.size.height - h) < 1 && screen.safeAreaInsets.top > 0)
            inset = screen.safeAreaInsets.top + 5;
        else if (fabs(w / h - 3456. / 2234) < .002)
            inset = round(h * 74. / 2234);
    }
    [NSGraphicsContext saveGraphicsState];
    if (inset > 0) {
        [[NSColor colorWithDeviceRed:.16 green:.14 blue:.12 alpha:1] setFill];
        NSRectFill(R);
        CGContextTranslateCTM(NSGraphicsContext.currentContext.CGContext, 0, inset);
        h -= inset * 2;
        R.size.height = h;
        NSRectClip(R);
    }
    if (!_plate || !NSEqualSizes(_size, R.size)) {
        _size = R.size;
        double scale = self.window ? self.window.backingScaleFactor : 1;
        int W = MIN(3456, MAX(960, w * scale));
        NSBundle *bundle = [NSBundle bundleForClass:self.class];
        double ratio = h / w;
        _plate = nil;
        if (fabs(ratio - 2086. / 3456) < .001)
            _plate = cachedImage(bundle, @"internal", 3456, 2086);
        else if (fabs(ratio - 1440. / 2560) < .001)
            _plate = cachedImage(bundle, @"external", 2560, 1440);
        if (!_plate)
            _plate = plate(W, MAX(1, round(W * ratio)));
        _glass = [NSBezierPath bezierPath];
        double half = h * 800 / w - 74;
        for (int i = 0; i < 256; i++) {
            double theta = i * M_PI / 128, lo = 0, hi = 1.5;
            for (int n = 0; n < 17; n++) {
                double mid = (lo + hi) / 2, x = mid * cos(theta), y = mid * sin(theta);
                if (boxdist(x * 606 * (1 + .065 * y * y), y * half * (1 + .074 * x * x), 606, half, 120) < -4)
                    lo = mid;
                else
                    hi = mid;
            }
            NSPoint p = NSMakePoint(w * (677 + 606 * lo * cos(theta)) / 1600,
                                    h * .5 + w * half * lo * sin(theta) / 1600);
            if (i)
                [_glass lineToPoint:p];
            else
                [_glass moveToPoint:p];
        }
        [_glass closePath];
    }
    [_plate drawInRect:R fromRect:NSZeroRect operation:NSCompositingOperationCopy fraction:1];
    [NSGraphicsContext saveGraphicsState];
    [_glass addClip];
    if (!_words) {
        _words = [NSMutableArray new];
        NSBundle *bundle = [NSBundle bundleForClass:self.class];
        for (int n = 0; n < 6; n++)
            @autoreleasepool {
                NSImage *word = cachedImage(bundle, [NSString stringWithFormat:@"glow%d", n], 1040, 460);
                [_words addObject:word ?: wordLayer(n, bundle)];
            }
    }
    // Sample after loading the base, never relative to this particular view.
    // CACurrentMediaTime shares one monotonic epoch across macOS processes.
    if (t < 0)
        t = floor([self frameTime] * 24.) / 24.;
    displayWord(_words, t, w / 1600 * fmin(1, (h * 800 / w - 74) / 348), h * .5);
    // The wallpaper video must loop exactly twice per 13-second cycle.
#ifdef RENDER_VIDEO
    const double period = 6.5, intensity = .125, bloom = .052;
#else
    const double period = 7.6, intensity = .069, bloom = .029;
#endif
    double s = w / 1600, phase = fmod(t + 1.2, period), a = h * .5 - 74 * s;
    double scan = h * .5 + a * (1.25 - 2.5 * phase / period);

    [[NSColor colorWithDeviceWhite:0 alpha:.032 + .01 * sin(29 * t) + .016 * cos(3 * t)] setFill];
    NSRectFillUsingOperation(R, NSCompositingOperationSourceOver);
    CGContextRef c = NSGraphicsContext.currentContext.CGContext;
    CGContextSetBlendMode(c, kCGBlendModeScreen);
    for (int i = -32; i <= 32; i++) {
        double y = scan + i * a * .009, bend = (h * .5 - y) * .105;
        CGContextSetRGBStrokeColor(c, .37, .96, .85, intensity * bell(i / 13.) + bloom * bell((i - 11) / 2.));
        CGContextSetLineWidth(c, a * .0095);
        CGContextMoveToPoint(c, s * 70, y + bend);
        CGContextAddQuadCurveToPoint(c, s * 677, y - bend, s * 1284, y + bend);
        CGContextStrokePath(c);
    }
    uint32_t randstate = (uint32_t)llround(fmod(t, 13.) * 24) * 73103;
    for (int i = 0; i < 160; i++) {
        randstate = randstate * 1664525 + 1013904223;
        double x = 70 + 1214. * (randstate & 65535) / 65535., y = h * (randstate >> 16) / 65535.;
        double len = (randstate % 13 + 1) * s;
        CGContextSetRGBFillColor(c, .65, 1, .88, .035);
        CGContextFillRect(c, CGRectMake(x * s, y, len, .82 * s));
    }
    [NSGraphicsContext restoreGraphicsState];
    [NSGraphicsContext restoreGraphicsState];
}
@end
#ifdef RENDER_VIDEO
// Stream one full cycle as raw RGBA frames to FFmpeg.
int main(int argc, char **argv) {
    @autoreleasepool {
        if (argc != 3)
            return 1;
        [NSApplication sharedApplication];
        int w = atoi(argv[1]), h = atoi(argv[2]);
        if (!((w == 2560 && h == 1440) || (w == 3456 && h == 2234)))
            return 1;
        TokenTubeClassicView *v = [[TokenTubeClassicView alloc] initWithFrame:NSMakeRect(0, 0, w, h)
                                                                    isPreview:NO];
        NSBitmapImageRep *a = bmp(w, h);
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:a];
        for (int i = 0; i < 13 * 24; i++)
            @autoreleasepool {
                [v paint:i / 24.];
                if (fwrite(a.bitmapData, 1, w * h * 4, stdout) != w * h * 4)
                    return 1;
            }
        return 0;
    }
}
#elif defined(BAKE_IMAGES)
static void saveImage(NSImage *im, NSString *name) {
    NSBitmapImageRep *bitmap = (NSBitmapImageRep *)im.representations.firstObject;
    NSCAssert(bitmap.bytesPerRow == bitmap.pixelsWide * 4, @"Bad row stride");
    NSData *pixels = [NSData dataWithBytesNoCopy:bitmap.bitmapData
                                          length:bitmap.bytesPerRow * bitmap.pixelsHigh
                                    freeWhenDone:NO];
    NSString *path =
        [NSString stringWithFormat:@"build/TokenTubeClassic.saver/Contents/Resources/%@.rgba", name];
    if (![pixels writeToFile:path atomically:YES])
        exit(1);
}
int main() {
    @autoreleasepool {
        [NSApplication sharedApplication];
        for (int n = 0; n < 6; n++)
            @autoreleasepool {
                saveImage(wordLayer(n, nil), [NSString stringWithFormat:@"glow%d", n]);
            }
        @autoreleasepool {
            saveImage(plate(3456, 2086), @"internal");
        }
        @autoreleasepool {
            saveImage(plate(2560, 1440), @"external");
        }
        TokenTubeClassicView *v = [[TokenTubeClassicView alloc] initWithFrame:NSMakeRect(0, 0, 960, 600)
                                                                    isPreview:YES];
        NSBitmapImageRep *im = bmp(960, 600);
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:im];
        [v paint:0];
        NSData *png = [im representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
        return [png writeToFile:@"build/TokenTubeClassic.saver/Contents/Resources/thumbnail.png"
                     atomically:YES]
                   ? 0
                   : 1;
    }
}
#endif
