#import <AppKit/AppKit.h>
#include <stdio.h>

static NSImage *CreateWhiteMicImage(void) {
    NSImage *sym = [NSImage imageWithSystemSymbolName:@"mic.fill" accessibilityDescription:nil];
    if (!sym) {
        return nil;
    }
    NSImageSymbolConfiguration *cfg = [NSImageSymbolConfiguration configurationWithPointSize:410.0 weight:NSFontWeightMedium];
    NSImage *configured = [sym imageWithSymbolConfiguration:cfg];
    if (configured) {
        sym = configured;
    }

    NSSize srcSize = sym.size;
    if (srcSize.width <= 0 || srcSize.height <= 0) {
        srcSize = NSMakeSize(420, 420);
    }
    NSInteger w = (NSInteger)ceil(srcSize.width * 2.0);
    NSInteger h = (NSInteger)ceil(srcSize.height * 2.0);
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                    pixelsWide:w
                                                                    pixelsHigh:h
                                                                 bitsPerSample:8
                                                               samplesPerPixel:4
                                                                      hasAlpha:YES
                                                                      isPlanar:NO
                                                                colorSpaceName:NSCalibratedRGBColorSpace
                                                                   bytesPerRow:0
                                                                  bitsPerPixel:0];
    if (!rep) {
        return nil;
    }
    rep.size = NSMakeSize(w, h);

    NSGraphicsContext *gc = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:gc];
    [sym drawInRect:NSMakeRect(0, 0, w, h)
           fromRect:NSZeroRect
          operation:NSCompositingOperationSourceOver
           fraction:1.0];
    [[NSColor whiteColor] setFill];
    NSRectFillUsingOperation(NSMakeRect(0, 0, w, h), NSCompositingOperationSourceIn);
    [gc flushGraphics];
    [NSGraphicsContext restoreGraphicsState];

    NSImage *whiteImg = [[NSImage alloc] initWithSize:srcSize];
    [whiteImg addRepresentation:rep];
    return whiteImg;
}

static BOOL WriteIconPNG(NSString *path, NSInteger px, NSImage *micImg) {
    NSBitmapImageRep *rep = [[NSBitmapImageRep alloc] initWithBitmapDataPlanes:NULL
                                                                    pixelsWide:px
                                                                    pixelsHigh:px
                                                                 bitsPerSample:8
                                                               samplesPerPixel:4
                                                                      hasAlpha:YES
                                                                      isPlanar:NO
                                                                colorSpaceName:NSCalibratedRGBColorSpace
                                                                   bytesPerRow:0
                                                                  bitsPerPixel:0];
    if (!rep) {
        return NO;
    }
    rep.size = NSMakeSize(px, px);

    NSGraphicsContext *gc = [NSGraphicsContext graphicsContextWithBitmapImageRep:rep];
    [NSGraphicsContext saveGraphicsState];
    [NSGraphicsContext setCurrentContext:gc];

    CGContextRef ctx = gc.CGContext;
    CGContextClearRect(ctx, CGRectMake(0, 0, px, px));
    CGContextSetInterpolationQuality(ctx, kCGInterpolationHigh);
    CGFloat scale = (CGFloat)px / 1024.0;
    CGContextScaleCTM(ctx, scale, scale);

    NSRect sqRect = NSMakeRect(100, 100, 824, 824);
    NSBezierPath *squircle = [NSBezierPath bezierPathWithRoundedRect:sqRect xRadius:185 yRadius:185];

    // Drop shadow behind squircle
    [NSGraphicsContext saveGraphicsState];
    NSShadow *bgShadow = [[NSShadow alloc] init];
    bgShadow.shadowOffset = NSMakeSize(0, -14);
    bgShadow.shadowBlurRadius = 26;
    bgShadow.shadowColor = [[NSColor blackColor] colorWithAlphaComponent:0.24];
    [bgShadow set];
    [[NSColor colorWithCalibratedRed:0x06 / 255.0 green:0x9E / 255.0 blue:0x4E / 255.0 alpha:1.0] setFill];
    [squircle fill];
    [NSGraphicsContext restoreGraphicsState];

    // Green gradient fill (WeChat-voice style)
    [NSGraphicsContext saveGraphicsState];
    [squircle addClip];
    NSColor *topColor = [NSColor colorWithCalibratedRed:0x1C / 255.0 green:0xD4 / 255.0 blue:0x6E / 255.0 alpha:1.0];
    NSColor *botColor = [NSColor colorWithCalibratedRed:0x06 / 255.0 green:0x9E / 255.0 blue:0x4E / 255.0 alpha:1.0];
    NSGradient *grad = [[NSGradient alloc] initWithStartingColor:topColor endingColor:botColor];
    [grad drawInRect:sqRect angle:-90.0];

    // Subtle specular stroke inside top edge
    NSBezierPath *innerBorder = [NSBezierPath bezierPathWithRoundedRect:NSInsetRect(sqRect, 3, 3) xRadius:182 yRadius:182];
    innerBorder.lineWidth = 6.0;
    [[[NSColor whiteColor] colorWithAlphaComponent:0.18] setStroke];
    [innerBorder stroke];
    [NSGraphicsContext restoreGraphicsState];

    // Centered white microphone symbol with gentle drop shadow
    if (micImg) {
        CGFloat maxDim = 480.0;
        NSSize ms = micImg.size;
        CGFloat ratio = maxDim / MAX(ms.width, ms.height);
        CGFloat dw = ms.width * ratio;
        CGFloat dh = ms.height * ratio;
        NSRect micRect = NSMakeRect(
            sqRect.origin.x + (sqRect.size.width - dw) * 0.5,
            sqRect.origin.y + (sqRect.size.height - dh) * 0.5,
            dw,
            dh
        );
        [NSGraphicsContext saveGraphicsState];
        NSShadow *micShadow = [[NSShadow alloc] init];
        micShadow.shadowOffset = NSMakeSize(0, -10);
        micShadow.shadowBlurRadius = 18;
        micShadow.shadowColor = [[NSColor blackColor] colorWithAlphaComponent:0.20];
        [micShadow set];
        [micImg drawInRect:micRect
                  fromRect:NSZeroRect
                 operation:NSCompositingOperationSourceOver
                  fraction:1.0];
        [NSGraphicsContext restoreGraphicsState];
    }

    [gc flushGraphics];
    [NSGraphicsContext restoreGraphicsState];

    NSData *png = [rep representationUsingType:NSBitmapImageFileTypePNG properties:@{}];
    if (!png) {
        return NO;
    }
    return [png writeToFile:path atomically:YES];
}

int main(int argc, const char *argv[]) {
    @autoreleasepool {
        if (argc < 2) {
            fprintf(stderr, "Usage: make_icon <output.iconset>\n");
            return 1;
        }
        NSString *outDir = [NSString stringWithUTF8String:argv[1]];
        NSFileManager *fm = [NSFileManager defaultManager];
        if (![fm createDirectoryAtPath:outDir withIntermediateDirectories:YES attributes:nil error:nil]) {
            fprintf(stderr, "Failed to create dir: %s\n", outDir.UTF8String);
            return 1;
        }

        NSImage *micImg = CreateWhiteMicImage();
        if (!micImg) {
            fprintf(stderr, "Failed to create mic.fill SF Symbol\n");
            return 1;
        }

        struct IconSpec {
            const char *name;
            NSInteger px;
        } specs[] = {
            {"icon_16x16.png", 16},
            {"icon_16x16@2x.png", 32},
            {"icon_32x32.png", 32},
            {"icon_32x32@2x.png", 64},
            {"icon_128x128.png", 128},
            {"icon_128x128@2x.png", 256},
            {"icon_256x256.png", 256},
            {"icon_256x256@2x.png", 512},
            {"icon_512x512.png", 512},
            {"icon_512x512@2x.png", 1024},
        };

        for (size_t i = 0; i < sizeof(specs) / sizeof(specs[0]); i++) {
            NSString *path = [outDir stringByAppendingPathComponent:[NSString stringWithUTF8String:specs[i].name]];
            if (!WriteIconPNG(path, specs[i].px, micImg)) {
                fprintf(stderr, "Failed to write %s\n", path.UTF8String);
                return 1;
            }
        }
    }
    return 0;
}
