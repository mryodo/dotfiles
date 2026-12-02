// Pinned folders, Twilight style: Lucide folder / folder-open outlines in the accent colour
// instead of SF folder / folder.fill, and tree guides (trunk under the chevron, rounded elbow per row).
// Search's sidebar is SwiftUI, so: blank the two SF glyphs, then draw in a click-through overlay on the
// window's theme frame (a view added under SwiftUI's host never gets a layer, so never shows).
// Positions: folder headers come from SwiftUI accessibility (chevron + icon images labelled with the
// folder name); rows from Search's per-row MiddleClick.Catch views.
#import <Cocoa/Cocoa.h>
#import <objc/runtime.h>
#import <execinfo.h>
#import <dlfcn.h>

typedef struct { CGFloat trunkX, cy, left; BOOL open, header; } Row;

@interface FolderOverlay : NSView
@property NSArray<NSValue *> *rows;  // Row, top to bottom, in ref's coordinates
@property (weak) NSView *ref;          // the view the rows sit in: the sidebar's scroll document, or the window content
@property NSString *sig;
@property NSPoint refAt;               // ref's origin in overlay coords, to redraw on scroll
@property int retries;
@property NSUInteger generation;  // debounce: only the latest scheduled settle runs
@end

static NSImage *gClosed, *gOpen;
static NSColor *gAccent, *gLine;
static char kOverlay;

static NSImage *svg(NSString *path) {
    NSString *s = [NSString stringWithFormat:@"<svg xmlns='http://www.w3.org/2000/svg' width='24' height='24' viewBox='0 0 24 24' fill='none' stroke='black' stroke-width='1.6' stroke-linecap='round' stroke-linejoin='round'><path d='%@'/></svg>", path];
    return [[NSImage alloc] initWithData:[s dataUsingEncoding:NSUTF8StringEncoding]];
}

@implementation FolderOverlay
- (BOOL)isFlipped { return YES; }
- (NSView *)hitTest:(NSPoint)p { return nil; }
- (void)viewDidChangeEffectiveAppearance { self.needsDisplay = YES; }

- (void)drawRect:(NSRect)dirty {
    NSView *ref = self.ref;
    NSUInteger n = ref ? self.rows.count : 0;
    if (!n) return;
    NSRectClip([self convertRect:ref.visibleRect fromView:ref]);
    // rows are kept in ref's coordinates (scrolling moves ref, not them); bring them here
    Row r[n];
    for (NSUInteger i = 0; i < n; i++) {
        [self.rows[i] getValue:&r[i] size:sizeof(Row)];
        NSPoint a = [self convertPoint:NSMakePoint(r[i].left, r[i].cy) fromView:ref];
        CGFloat dx = a.x - r[i].left;
        r[i].left = a.x; r[i].cy = a.y; r[i].trunkX += dx;
    }

    const CGFloat rad = 6;  // ponytail: knobs, as in userChrome.css (--tree-x / elbow 9px)
    NSBezierPath *p = [NSBezierPath bezierPath];
    p.lineWidth = 1.25;
    for (NSUInteger i = 0; i < n; i++) {
        if (!r[i].header || !r[i].open) continue;
        CGFloat x = r[i].trunkX, kid = -1, last = -1;
        for (NSUInteger j = i + 1; j < n && r[j].left > r[i].left + 2; j++) {
            if (kid < 0) kid = r[j].left;
            if (fabs(r[j].left - kid) > 2) continue;  // deeper rows belong to a nested folder
            last = r[j].cy;
            CGFloat end = r[j].header ? r[j].trunkX - 6 : r[j].left + 7;
            [p moveToPoint:NSMakePoint(x, r[j].cy - rad)];
            [p curveToPoint:NSMakePoint(x + rad, r[j].cy) controlPoint1:NSMakePoint(x, r[j].cy - rad * 0.45)
              controlPoint2:NSMakePoint(x + rad * 0.45, r[j].cy)];
            [p lineToPoint:NSMakePoint(MAX(end, x + rad), r[j].cy)];
        }
        if (last < 0) continue;
        [p moveToPoint:NSMakePoint(x, r[i].cy + 9)];
        [p lineToPoint:NSMakePoint(x, last - rad)];
    }
    [gLine setStroke];
    [p stroke];

    CGContextRef cg = NSGraphicsContext.currentContext.CGContext;
    for (NSUInteger i = 0; i < n; i++) {
        if (!r[i].header) continue;
        NSRect box = NSMakeRect(r[i].trunkX + 18 - 8, r[i].cy - 8, 16, 16);  // the SF icon sat 18 pt right of the chevron
        CGContextBeginTransparencyLayerWithRect(cg, box, NULL);
        [(r[i].open ? gOpen : gClosed) drawInRect:box];
        [gAccent set];
        NSRectFillUsingOperation(box, NSCompositingOperationSourceAtop);
        CGContextEndTransparencyLayer(cg);
    }
}
@end

// --- blank SF folder / folder.fill for SwiftUI (the sidebar's folder headers) ---
// NSImage (menus, share sheet) aborts on a nil glyph, so callers from AppKit get the real one.
static IMP origGlyph;
static BOOL fromAppKit(void) {
    void *f[10];
    int n = backtrace(f, 10);
    Dl_info info;
    for (int i = 2; i < n; i++)
        if (dladdr(f[i], &info) && info.dli_fname && strstr(info.dli_fname, "/AppKit.framework/")) return YES;
    return NO;
}
static id glyph(id self, SEL s, NSString *name, double sf, long idiom, long dir, long gs, long gw, double pt, id app, id loc) {
    if (([name isEqualToString:@"folder"] || [name isEqualToString:@"folder.fill"]) && !fromAppKit()) return nil;
    return ((id (*)(id, SEL, id, double, long, long, long, long, double, id, id))origGlyph)(self, s, name, sf, idiom, dir, gs, gw, pt, app, loc);
}

// --- geometry ---
static void collectCatches(NSView *v, NSMutableArray *out) {
    if (!strcmp(class_getName(v.class), "_TtCV6Search11MiddleClick5Catch")) [out addObject:v];
    for (NSView *s in v.subviews) collectCatches(s, out);
}

// AX images under the window: a folder header is a pair (chevron, icon) sharing a label.
static void collectAX(id e, NSMutableDictionary<NSString *, NSMutableArray *> *byLabel, int depth) {
    if (depth > 40 || ![e respondsToSelector:@selector(accessibilityChildren)]) return;  // some AX children are bare objects
    if ([e respondsToSelector:@selector(accessibilityRole)] && [e respondsToSelector:@selector(accessibilityFrame)] &&
        [e respondsToSelector:@selector(accessibilityLabel)] && [[e accessibilityRole] isEqualToString:NSAccessibilityImageRole]) {
        NSString *l = [e accessibilityLabel];
        if (l.length) {
            if (!byLabel[l]) byLabel[l] = [NSMutableArray array];
            [byLabel[l] addObject:[NSValue valueWithRect:[e accessibilityFrame]]];
        }
    }
    for (id c in [e accessibilityChildren]) collectAX(c, byLabel, depth + 1);
}

@interface FolderOverlay (Settle)
- (void)settle;
@end

// dispatch, not performSelector:afterDelay: (that waits for the default run-loop mode, which Search rarely returns to)
static void settleLater(FolderOverlay *ov, double secs) {
    NSUInteger g = ++ov.generation;
    __weak FolderOverlay *w = ov;
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(secs * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        if (w && w.generation == g) [w settle];
    });
}

static void rebuild(NSWindow *win, FolderOverlay *ov, NSView *ref, NSArray<NSView *> *catches) {
    NSMutableDictionary<NSString *, NSMutableArray *> *byLabel = [NSMutableDictionary dictionary];
    collectAX(win, byLabel, 0);
    NSMutableArray<NSValue *> *rows = [NSMutableArray array];
    NSRect col = NSZeroRect;  // the row column: union of the rows Search marks
    for (NSView *c in catches) {
        NSRect f = [ref convertRect:c.bounds fromView:c];
        if (f.size.height > 30) continue;  // pin tiles are 34 high
        col = NSIsEmptyRect(col) ? f : NSUnionRect(col, f);
        Row r = { 0, NSMidY(f), NSMinX(f), NO, NO };
        [rows addObject:[NSValue valueWithBytes:&r objCType:@encode(Row)]];
    }
    NSUInteger rowCount = rows.count;
    BOOL stale = NO;
    for (NSString *l in byLabel) {
        NSArray *imgs = byLabel[l];
        // [chevron, icon] (the icon's frame is empty once its glyph is blanked)
        for (NSUInteger i = 0; i + 1 < imgs.count; i += 2) {
            NSRect chev = [ref convertRect:[win convertRectFromScreen:[imgs[i] rectValue]] fromView:nil];
            if (chev.size.width > 9 || chev.size.height > 9 || chev.size.width < 1) continue;
            // only headers in the row column (not the off-window spare sidebar, not bookmarks)
            if (NSMidX(chev) < NSMinX(col) || NSMidX(chev) > NSMinX(col) + 60) continue;
            Row r = { NSMidX(chev), NSMidY(chev), NSMidX(chev) - 15, chev.size.width > chev.size.height, YES };
            // a header on top of a marked row means accessibility hasn't caught up with the layout yet
            for (NSUInteger k = 0; k < rowCount; k++) {
                Row o; [rows[k] getValue:&o size:sizeof(Row)];
                if (fabs(o.cy - r.cy) < 10) stale = YES;
            }
            [rows addObject:[NSValue valueWithBytes:&r objCType:@encode(Row)]];
        }
    }
    if (stale && ov.retries++ < 5) {
        settleLater(ov, 0.2);
        return;
    }
    ov.retries = 0;
    BOOL flipped = ref.isFlipped;
    [rows sortUsingComparator:^NSComparisonResult(NSValue *a, NSValue *b) {
        Row x, y; [a getValue:&x size:sizeof(Row)]; [b getValue:&y size:sizeof(Row)];
        CGFloat dx = flipped ? x.cy : -x.cy, dy = flipped ? y.cy : -y.cy;  // top to bottom
        return dx < dy ? NSOrderedAscending : dx > dy ? NSOrderedDescending : NSOrderedSame;
    }];
    ov.rows = rows;
    ov.ref = ref;
    [ov display];
}

// A row Search marks, in the visible sidebar (Search keeps a spare one off to the right of the window).
static NSView *firstRow(NSView *v, NSView *host) {
    if (!strcmp(class_getName(v.class), "_TtCV6Search11MiddleClick5Catch") && v.frame.size.height < 30 &&
        NSMinX([host convertRect:v.bounds fromView:v]) < host.bounds.size.width) return v;
    for (NSView *s in v.subviews) { NSView *r = firstRow(s, host); if (r) return r; }
    return nil;
}

// The sidebar's scroll view, when it has one (only once it holds more rows than fit).
static NSScrollView *scrollerFor(NSView *host) {
    for (NSView *v = firstRow(host, host); v && v != host; v = v.superview)
        if ([v isKindOfClass:NSScrollView.class] && ((NSScrollView *)v).documentView) return (NSScrollView *)v;
    return nil;
}

static void tick(void) {
    for (NSWindow *win in NSApp.windows) {
        NSView *host = win.contentView, *frame = host.superview;
        if (!win.visible || !frame) continue;
        FolderOverlay *ov = objc_getAssociatedObject(win, &kOverlay);
        if (!ov) {
            ov = [[FolderOverlay alloc] initWithFrame:frame.bounds];
            ov.autoresizingMask = NSViewWidthSizable | NSViewHeightSizable;
            objc_setAssociatedObject(win, &kOverlay, ov, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        }
        if (ov.superview != frame || frame.subviews.lastObject != ov) [frame addSubview:ov positioned:NSWindowAbove relativeTo:nil];

        NSScrollView *sv = scrollerFor(host);
        NSView *ref = sv ? sv.documentView : host;
        if (ov.ref != ref) { ov.rows = nil; ov.ref = ref; [ov display]; }  // sidebar started/stopped scrolling
        NSPoint at = [ov convertPoint:NSZeroPoint fromView:ref];
        if (!NSEqualPoints(at, ov.refAt)) { ov.refAt = at; [ov display]; }  // scrolled or resized

        NSMutableArray<NSView *> *catches = [NSMutableArray array];
        collectCatches(ref, catches);
        NSMutableString *sig = [NSMutableString stringWithString:NSStringFromSize(ref.bounds.size)];
        for (NSView *c in catches) [sig appendString:NSStringFromRect([ref convertRect:c.bounds fromView:c])];
        [sig appendFormat:@"%p", ref];
        if ([sig isEqualToString:ov.sig]) continue;
        if (ov.sig) { ov.rows = nil; [ov display]; }  // rows moved: show nothing rather than stale guides
        ov.sig = sig;
        ov.retries = 0;
        // ponytail: the AX walk costs ~40 ms, so it runs once rows settle (0.15 s after the last
        // one moved); guides lag a fold animation by that much.
        settleLater(ov, 0.15);
    }
}

@implementation FolderOverlay (Settle)
- (void)settle {
    NSView *host = self.window.contentView;
    if (!host) return;
    NSScrollView *sv = scrollerFor(host);
    NSMutableArray<NSView *> *catches = [NSMutableArray array];
    NSView *ref = sv ? sv.documentView : host;
    collectCatches(ref, catches);
    rebuild(self.window, self, ref, catches);
}
@end

__attribute__((constructor)) static void startFolders(void) {
    gClosed = svg(@"M20 20a2 2 0 0 0 2-2V8a2 2 0 0 0-2-2h-7.9a2 2 0 0 1-1.69-.9L9.6 3.9A2 2 0 0 0 7.93 3H4a2 2 0 0 0-2 2v13a2 2 0 0 0 2 2Z");
    gOpen = svg(@"m6 14 1.5-2.9A2 2 0 0 1 9.24 10H20a2 2 0 0 1 1.94 2.5l-1.54 6a2 2 0 0 1-1.95 1.5H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.69.9l.81 1.2a2 2 0 0 0 1.67.9H18a2 2 0 0 1 2 2v2");
    // koda emphasis (glade / dark), same as the Twilight accent
    gAccent = [NSColor colorWithName:nil dynamicProvider:^NSColor *(NSAppearance *a) {
        BOOL dark = [a bestMatchFromAppearancesWithNames:@[NSAppearanceNameAqua, NSAppearanceNameDarkAqua]] == NSAppearanceNameDarkAqua;
        return dark ? [NSColor colorWithSRGBRed:0x45/255. green:0x8e/255. blue:0xe6/255. alpha:1]
                    : [NSColor colorWithSRGBRed:0x32/255. green:0x5c/255. blue:0xc0/255. alpha:1];
    }];
    gLine = [NSColor colorWithSRGBRed:0.5 green:0.5 blue:0.5 alpha:0.45];

    Method m = class_getInstanceMethod(objc_getClass("CUICatalog"),
        sel_registerName("namedVectorGlyphWithName:scaleFactor:deviceIdiom:layoutDirection:glyphSize:glyphWeight:glyphPointSize:appearanceName:locale:"));
    if (m) origGlyph = method_setImplementation(m, (IMP)glyph);

    CFRunLoopObserverRef o = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopBeforeWaiting, true, 1999998,
        ^(CFRunLoopObserverRef ob, CFRunLoopActivity a) { tick(); });
    CFRunLoopAddObserver(CFRunLoopGetMain(), o, kCFRunLoopCommonModes);
}
