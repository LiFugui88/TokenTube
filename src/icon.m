#import "controls.h"
static double bell(double x) { return exp(-x * x); }
static double edge(double x, double y, double a, double b, double r) {
    double u = fabs(x) - a + r, v = fabs(y) - b + r;
    return hypot(fmax(0, u), fmax(0, v)) + fmin(0, fmax(u, v)) - r;
}
static double line(double x, double y, double a, double b, double u, double v) {
    double t = fmin(1, fmax(0, ((x - a) * u + (y - b) * v) / (u * u + v * v)));
    return hypot(x - a - u * t, y - b - v * t);
}
int main() {
    @autoreleasepool {
        int W = 2048;
        NSBitmapImageRep *im = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                       pixelsWide:W
                                                                       pixelsHigh:W
                                                                    bitsPerSample:8
                                                                  samplesPerPixel:4
                                                                         hasAlpha:YES
                                                                         isPlanar:NO
                                                                   colorSpaceName:NSDeviceRGBColorSpace
                                                                      bytesPerRow:W * 4
                                                                     bitsPerPixel:32];
        unsigned char *d = im.bitmapData;
        for (int j = 0; j < W; j++)
            for (int i = 0; i < W; i++) {
                double x = i * .5 - 512, Y = j * .5 - 510, y = Y + 79;
                double e = edge(x, Y, 412, 412, 188), l = -x / 1180 - Y / 800;
                double a = e <= 0 ? 1 : .29 * exp(-fmax(0, edge(x, Y - 15, 410, 410, 187)) / 12);
                double m = .97 + .087 * l - .23 * exp(-fabs(e) / 11) + (.13 + .13 * l) * bell((e + 15) / 10) +
                           .24 * bell((e + 5) / 1.7) - .15 * bell((e + 2) / 1.8);
                double R = 255 * m, G = 237 * m, B = 203 * m;
                double f = edge(x, y, 375, 289, 153);
                double v = x / 346, u = y / 260, r = v * v + u * u;
                double g = edge(x * (1 + .062 * u * u), y * (1 + .086 * v * v), 337, 252, 111);
                if (f < 0) {
                    double k = 1 + .3 * l + .26 * cos((x - y * .6) / 75);
                    double z = f > -3    ? 123 * k
                               : f > -8  ? 220 * k
                               : f > -11 ? 82 * k
                               : f > -15 ? 18
                                         : 40 - 14 * l + 11 * bell((g - 21) / 9) - 23 * bell((g - 4) / 6) +
                                               19 * bell((g - 9) / 2);
                    R = z * 1.08;
                    G = z;
                    B = z * .91;
                }
                if (g < 0) {
                    double stripe = cos(j * M_PI / 6),
                           shade = (1 - .54 * r) * (1 - .78 * exp(g / 17)) * (1 + .082 * stripe);
                    double gloss = bell((v + .5) / .49) * bell((u + .72 - .17 * v * v) / .14) * 54 +
                                   bell((g + 14) / 6) * (9 + 10 * l) +
                                   bell((v - .921 + .085 * u * u) / .029) * bell((u + .3) / .43) * 41;
                    R = 7 * shade + gloss * .81;
                    G = 68 * shade + gloss;
                    B = 72 * shade + gloss * 1.1;
                    double t = fmin(fmin(line(x, y, -162, -105, 118, 104), line(x, y, -162, 103, 118, -104)),
                                    line(x, y, 29, 98, 139, 0)) -
                               33;
                    double glow = exp(-fabs(t) / 28);
                    if (t < 0) {
                        R = 255;
                        G = 205 - 28 * u + stripe * 7;
                        B = 82 - 43 * u + stripe * 6;
                    } else {
                        R += 105 * glow;
                        G += 66 * glow;
                        B += 8 * glow;
                        if (t < 5) {
                            if (x < 0)
                                G += 110, B += 116;
                            else
                                R += 119;
                        }
                    }
                }
                if (e > 0)
                    R = G = B = 0;
                unsigned char *p = d + 4 * (j * W + i);
                p[0] = fmin(255, fmax(0, R));
                p[1] = fmin(255, fmax(0, G));
                p[2] = fmin(255, fmax(0, B));
                p[3] = a * 255;
            }
        [NSGraphicsContext saveGraphicsState];
        NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithBitmapImageRep:im];
        CGContextRef c = NSGraphicsContext.currentContext.CGContext;
        CGContextTranslateCTM(c, 0, 2048);
        CGContextScaleCTM(c, 2, -2);
        for (int k = 0; k < 2; k++) {
            CGContextSaveGState(c);
            CGContextTranslateCTM(c, 626 + k * 135, 807);
            CGContextScaleCTM(c, .89, .89);
            CGContextTranslateCTM(c, -110, 0);
            CGContextAddEllipseInRect(c, CGRectMake(42, -68, 136, 136));
            CGContextClip(c);
            tvKnob(c, 0, !k);
            CGContextRestoreGState(c);
        }
        for (int k = 0; k < 13; k++) {
            double x = 291 + k * 20;
            tvBar(c, x, 770, 12, 81, 6, 0x776753, 0xfffbe3);
            tvBar(c, x + 1, 771, 10, 76, 5, 0x151818, 0x51493f);
        }
        tvDisc(c, 225, 810, 29, 0x675340, 0xfffbeb);
        tvDisc(c, 225, 810, 24, 0x171b1c, 0x524436);
        CGContextSetShadowWithColor(c, CGSizeZero, 16, tvInk(0xff521c).CGColor);
        tvDisc(c, 225, 810, 18, 0xffac58, 0xe6290b);
        tvDisc(c, 220, 804, 6, 0xfff5c1, 0xff8836);
        [NSGraphicsContext restoreGraphicsState];
        [[im representationUsingType:NSBitmapImageFileTypePNG properties:@{}] writeToFile:@"build/master.png"
                                                                               atomically:YES];
    }
}
