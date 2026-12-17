#pragma once
#import <AppKit/AppKit.h>
static NSColor *tvInk(unsigned n) {
    return [NSColor colorWithDeviceRed:(n >> 16) / 255.
                                 green:((n >> 8) & 255) / 255.
                                  blue:(n & 255) / 255.
                                 alpha:1];
}
static void tvBar(CGContextRef c, double x, double y, double w, double h, double r, unsigned a, unsigned b) {
    CGRect rect = CGRectMake(x, y, w, h);
    CGPathRef path = CGPathCreateWithRoundedRect(rect, r, r, NULL);
    CGContextAddPath(c, path);
    CGPathRelease(path);
    if (a == b) {
        CGContextSetFillColorWithColor(c, tvInk(a).CGColor);
        CGContextFillPath(c);
        return;
    }
    CGContextSaveGState(c);
    CGContextClip(c);
    CGGradientRef g = CGGradientCreateWithColors(
        NULL, (__bridge CFArrayRef) @[ (__bridge id)tvInk(a).CGColor, (__bridge id)tvInk(b).CGColor ], NULL);
    CGContextDrawLinearGradient(c, g, CGPointMake(x + w * .25, y), CGPointMake(x + w * .75, y + h), 3);
    CGGradientRelease(g);
    CGContextRestoreGState(c);
}
static void tvLabel(CGContextRef c, NSString *txt, double x, double y, double size, double tracking,
                    unsigned ink) {
    CGContextSaveGState(c);
    CGContextTranslateCTM(c, x, y);
    CGContextScaleCTM(c, 1, -1);
    [NSGraphicsContext saveGraphicsState];
    NSGraphicsContext.currentContext = [NSGraphicsContext graphicsContextWithCGContext:c flipped:NO];
    NSFont *f = [NSFont fontWithName:@"HelveticaNeue-Bold" size:size] ?: [NSFont boldSystemFontOfSize:size];
    NSDictionary *a = @{
        NSFontAttributeName : f,
        NSForegroundColorAttributeName : tvInk(ink),
        NSKernAttributeName : @(tracking)
    };
    NSSize s = [txt sizeWithAttributes:a];
    [txt drawAtPoint:NSMakePoint((tracking - s.width) * .5, -s.height * .5) withAttributes:a];
    [NSGraphicsContext restoreGraphicsState];
    CGContextRestoreGState(c);
}
static void tvDisc(CGContextRef c, double x, double y, double r, unsigned top, unsigned bottom) {
    tvBar(c, x - r, y - r, 2 * r, 2 * r, r, top, bottom);
}
static void tvKnob(CGContextRef c, double cy, BOOL channel) {
    CGContextSaveGState(c);
    CGContextTranslateCTM(c, 110, cy);
    int N = channel ? 12 : 11;
    double step = channel ? M_PI / 6 : M_PI * .15, first = channel ? 0 : -M_PI * .75;
    int chosen = channel ? 1 : 4;
    for (int i = 0; i < N; i++) {
        double t = first + step * i;
        int v = channel ? (i + 11) % 12 + 1 : i;
        tvLabel(c, [NSString stringWithFormat:@"%d", v], sin(t) * 87, -cos(t) * 87, 13, 0,
                i == chosen ? 0xffab54 : 0xefe5cd);
        for (int j = 0; j < 4 && (channel || j == 0 || i < N - 1); j++) {
            CGContextSaveGState(c);
            CGContextRotateCTM(c, t + step * j / 4);
            unsigned color = j ? 0x918e85 : 0xdcd5c2;
            tvBar(c, j ? -.5 : -1, j ? -74 : -77, j ? 1 : 2, j ? 4 : 7, 0, color, color);
            CGContextRestoreGState(c);
        }
    }
    tvDisc(c, 0, 0, 67, 0x0c0b09, 0x736e64);
    tvDisc(c, 0, 0, 64, 0x080807, 0x11100e);
    CGContextSaveGState(c);
    CGContextSetShadowWithColor(c, CGSizeMake(3, 6), 6, NSColor.blackColor.CGColor);
    tvDisc(c, 0, 0, 59, 0x54514b, 0x131211);
    CGContextRestoreGState(c);
    for (int i = 0; i < 96; i++) {
        double t = i * M_PI / 48;
        CGContextSaveGState(c);
        CGContextRotateCTM(c, t);
        unsigned v = 45 + 38 * cos(t + .72);
        tvBar(c, -1, -59, 2, 9, .7, v * 0x010101, 0x191817);
        CGContextRestoreGState(c);
    }
    tvDisc(c, -1, -2, 54, 0xfffae6, 0x675f52);
    tvDisc(c, -1, -2, 51.8, 0x625c52, 0xe6decb);
    CGContextTranslateCTM(c, -1, -2);
    tvDisc(c, 0, 0, 50, 0xd3cebc, 0x948976);
    // Brushed metal highlights and turned concentric grooves.
    for (int i = 0; i < 400; i++) {
        double t = i * M_PI / 200;
        double v = .68 + .14 * cos(2 * t + 1.12) + .08 * cos(6 * t + 1.92) + .026 * sin(175 * t) +
                   .05 * cos(t + 1.05);
        CGContextSetRGBFillColor(c, v, v * .97, v * .898, .79);
        CGContextMoveToPoint(c, 0, 0);
        CGContextAddArc(c, 0, 0, 49.7, t, t + .021, 0);
        CGContextFillPath(c);
    }
    CGContextSetLineWidth(c, .38);
    CGContextSetRGBStrokeColor(c, .19, .14, .09, .28);
    for (double r = 13; r < 50; r += 1.55)
        CGContextStrokeEllipseInRect(c, CGRectMake(-r, -r, 2 * r, 2 * r));
    CGContextRotateCTM(c, first + step * chosen);
    CGContextSaveGState(c);
    CGContextSetShadowWithColor(c, CGSizeMake(3, 4), 4, NSColor.blackColor.CGColor);
    tvBar(c, -13, -48, 26, 96, 6, 0x30302c, 0x0b0b0a);
    CGContextRestoreGState(c);
    tvBar(c, -13, -48, 24, 94, 5, 0x928c7e, 0x1c1b19);
    tvBar(c, -10, -45, 19, 88, 4, 0x43413c, 0x151514);
    tvBar(c, -2.7, -45, 4.6, 29, 1, 0xffac59, 0xe25b20);
    CGContextRestoreGState(c);
}
static void Controls(CGContextRef ctx, double height) {
    CGContextSaveGState(ctx);
    CGContextClipToRect(ctx, CGRectMake(0, 0, 220, height));
    tvBar(ctx, 0, 0, 220, height, 17, 0x50483c, 0xfff6d9);
    tvBar(ctx, 2, 2, 216, height - 4, 15, 0x15130f, 0x3b352c);
    tvBar(ctx, 5, 5, 210, height - 10, 13, 0xfff8d9, 0x908979);
    tvBar(ctx, 7, 7, 206, height - 14, 11, 0x12110f, 0x696153);
    tvBar(ctx, 9, 9, 202, height - 18, 10, 0x393834, 0x1e1e1c);
    tvLabel(ctx, @"CHANNEL", 110, 29, 11, 3, 0xf0e8d3);
    tvKnob(ctx, 136, YES);
    tvBar(ctx, 26, 243, 168, 2, 0, 0x151411, 0x151411);
    tvBar(ctx, 26, 245, 168, 1, 0, 0x55534c, 0x55534c);
    tvKnob(ctx, 351, NO);
    tvLabel(ctx, @"VOLUME", 110, 425, 11, 3, 0xefe8d5);
    double h = height - 515;
    tvBar(ctx, 20, 455, 180, h, 8, 0x0d0d0b, 0x676154);
    tvBar(ctx, 22, 457, 176, h - 4, 6, 0x2d2c28, 0x393833);
    int n = floor((h - 18) / 7);
    for (int row = 0; row < n; row++) {
        for (int col = 0; col < 21 - (row & 1); col++) {
            double x = 30 + 8 * col + 4 * (row & 1), y = 455 + h * .5 + 7 * (row - (n - 1) * .5);
            CGContextSetRGBFillColor(ctx, .34, .33, .30, 1);
            CGContextFillEllipseInRect(ctx, CGRectMake(x - 2.8, y - 2.1, 5.6, 5.6));
            CGContextSetRGBFillColor(ctx, .045, .044, .039, 1);
            CGContextFillEllipseInRect(ctx, CGRectMake(x - 2.8, y - 3, 5.6, 5.6));
        }
    }
    tvLabel(ctx, @"POWER", 126, height - 35, 11, 2.5, 0xe4dece);
    tvDisc(ctx, 69, height - 35, 10, 0x090807, 0x726e63);
    CGContextSaveGState(ctx);
    CGContextSetShadowWithColor(ctx, CGSizeZero, 10, tvInk(0xff2a00).CGColor);
    tvDisc(ctx, 69, height - 35, 7, 0xff3710, 0xb90900);
    CGContextRestoreGState(ctx);
    tvDisc(ctx, 69, height - 35, 4.5, 0xffcc63, 0xff2400);
    tvDisc(ctx, 67, height - 37, 1.8, 0xfff6ce, 0xffad62);
    CGContextRestoreGState(ctx);
}
