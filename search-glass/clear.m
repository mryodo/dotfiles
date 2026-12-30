// Lets Search's window glass show through pages: web views draw no background,
// and the page card (Search.PaneStage) and its page-sized fill layers stay clear.
#import <Cocoa/Cocoa.h>
#import <WebKit/WebKit.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <objc/message.h>

static char kKeepClear;
static IMP origDraws, origUnderPage, origLayerBg;

// Search turns these back on when it switches tabs; refuse.
static void noDraws(id self, SEL _cmd, BOOL on) { ((void (*)(id, SEL, BOOL))origDraws)(self, _cmd, NO); }
static void clearUnderPage(id self, SEL _cmd, NSColor *c) { ((void (*)(id, SEL, NSColor *))origUnderPage)(self, _cmd, NSColor.clearColor); }

// Layers we cleared once stay clear whatever Search sets later (resize, relayout).
static void layerBg(CALayer *self, SEL _cmd, CGColorRef c) {
    if (c && objc_getAssociatedObject(self, &kKeepClear)) c = CGColorGetConstantColor(kCGColorClear);
    ((void (*)(id, SEL, CGColorRef))origLayerBg)(self, _cmd, c);
}

static IMP swap(Class cls, SEL sel, IMP imp) {
    Method m = class_getInstanceMethod(cls, sel);
    return m ? method_setImplementation(m, imp) : NULL;
}

static void clearWeb(WKWebView *w) {
    if (((BOOL (*)(id, SEL))objc_msgSend)(w, @selector(_drawsBackground)))
        ((void (*)(id, SEL, BOOL))objc_msgSend)(w, @selector(_setDrawsBackground:), NO);
    if (![w.underPageBackgroundColor isEqual:NSColor.clearColor]) w.underPageBackgroundColor = NSColor.clearColor;
}

static void clearFills(CALayer *l, CGSize page) {
    // ponytail: "page-sized" = covers 80% of the card both ways, so it holds mid-resize
    if (l.bounds.size.width >= page.width * 0.8 && l.bounds.size.height >= page.height * 0.8 &&
        !objc_getAssociatedObject(l, &kKeepClear)) {
        objc_setAssociatedObject(l, &kKeepClear, @YES, OBJC_ASSOCIATION_RETAIN_NONATOMIC);
        l.backgroundColor = CGColorGetConstantColor(kCGColorClear);
    }
    // Never descend into the web view: page content layers (YouTube drawer, GitLab sidebar)
    // carry solid backgrounds as plain CALayers and would get pinned clear.
    for (CALayer *s in l.sublayers)
        if (![NSStringFromClass(s.class) hasPrefix:@"WK"] && ![s.delegate isKindOfClass:WKWebView.class])
            clearFills(s, page);
}

// The window glass (sidebar included) is an NSVisualEffectView whose material keeps a milky
// "fill" and "tone" layer even at Search's clearest setting; thin them.
// Knob: defaults write com.officecommun.search patch.glassMilk -float 0.35 (0 = bare blur, 1 = stock)
static float milk = 0.35;
static void thinGlass(CALayer *l) {
    for (CALayer *s in l.sublayers) {
        if (([s.name isEqualToString:@"fill"] || [s.name isEqualToString:@"tone"]) && s.opacity != milk) s.opacity = milk;
        thinGlass(s);
    }
}

static void dumpLayers(CALayer *l, int depth, FILE *f) {
    if (l.backgroundColor && CGColorGetAlpha(l.backgroundColor) > 0)
        fprintf(f, "%*sLAYER %s bg=%s frame=%s\n", depth * 2, "", class_getName(l.class),
                [NSColor colorWithCGColor:l.backgroundColor].description.UTF8String, NSStringFromRect(l.frame).UTF8String);
    for (CALayer *s in l.sublayers) dumpLayers(s, depth + 1, f);
}

static void walk(NSView *v, int depth, FILE *f) {
    if ([v isKindOfClass:WKWebView.class]) clearWeb((WKWebView *)v);
    if (!strcmp(class_getName(v.class), "Search.PaneStage")) clearFills(v.layer, v.layer.bounds.size);
    if (!strcmp(class_getName(v.class), "Search.GlassPanes")) thinGlass(v.layer);
    if (f) {
        CGColorRef bg = v.layer.backgroundColor;
        fprintf(f, "%*s%s opaque=%d layerBg=%s frame=%s\n", depth * 2, "",
                class_getName(v.class), v.isOpaque,
                bg ? [[NSColor colorWithCGColor:bg].description UTF8String] : "-",
                NSStringFromRect(v.frame).UTF8String);
    }
    for (NSView *s in v.subviews) walk(s, depth + 1, f);
}

static void walkAll(FILE *f) {
    [CATransaction begin];
    [CATransaction setDisableActions:YES];
    for (NSWindow *win in NSApp.windows) {
        if (f) fprintf(f, "== %s %s\n", class_getName(win.class), win.title.UTF8String);
        walk(win.contentView.superview ?: win.contentView, 0, f);
        if (f) dumpLayers(win.contentView.superview.layer, 0, f);
    }
    [CATransaction commit];
}

__attribute__((constructor)) static void start(void) {
    NSNumber *m = [NSUserDefaults.standardUserDefaults objectForKey:@"patch.glassMilk"];
    if (m) milk = m.floatValue;
    origDraws = swap(WKWebView.class, @selector(_setDrawsBackground:), (IMP)noDraws);
    origUnderPage = swap(WKWebView.class, @selector(setUnderPageBackgroundColor:), (IMP)clearUnderPage);
    origLayerBg = swap(CALayer.class, @selector(setBackgroundColor:), (IMP)layerBg);

    // New tabs and cards: catch them before every frame is drawn (Core Animation commits at order 2000000),
    // in every run loop mode so live resize is covered too.
    CFRunLoopObserverRef o = CFRunLoopObserverCreateWithHandler(NULL, kCFRunLoopBeforeWaiting, true, 1999999,
        ^(CFRunLoopObserverRef ob, CFRunLoopActivity a) { walkAll(NULL); });
    CFRunLoopAddObserver(CFRunLoopGetMain(), o, kCFRunLoopCommonModes);

    // CLEAR_DUMP=path writes the view tree once, for when an update moves things
    if (getenv("CLEAR_DUMP"))
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, 8 * NSEC_PER_SEC), dispatch_get_main_queue(), ^{
            FILE *f = fopen(getenv("CLEAR_DUMP"), "w");
            walkAll(f);
            fclose(f);
        });
}
