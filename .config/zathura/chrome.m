// Loaded into zathura via DYLD_INSERT_LIBRARIES (see zathura() in zsh aliases).
// Hides the macOS titlebar and adds Ghostty-style background blur.
// Build: see install.sh
#include <gtk/gtk.h>
#include <gdk/gdkquartz.h>
#include <gdk/quartz/gdkquartz-cocoa-access.h>
#import <AppKit/AppKit.h>

#define BLUR_RADIUS 32 // = ghostty background-blur-radius

extern int CGSMainConnectionID(void);
extern int CGSSetWindowBackgroundBlurRadius(int cid, NSInteger wid, int radius);

static gboolean tick(gpointer _) {
  GList *ws = gtk_window_list_toplevels();
  gboolean done = FALSE;
  for (GList *l = ws; l; l = l->next) {
    GtkWidget *w = l->data;
    if (gtk_window_get_window_type(GTK_WINDOW(w)) != GTK_WINDOW_TOPLEVEL || !gtk_widget_get_realized(w)) continue;
    // = ghostty macos-titlebar-style=hidden: keep a titled window (system corner radius,
    // clipped blur, shadow) but make the titlebar invisible and let content fill it
    NSWindow *nw = gdk_quartz_window_get_nswindow(gtk_widget_get_window(w));
    nw.styleMask |= NSWindowStyleMaskFullSizeContentView;
    nw.titlebarAppearsTransparent = YES;
    nw.titleVisibility = NSWindowTitleHidden;
    for (NSWindowButton b = NSWindowCloseButton; b <= NSWindowZoomButton; b++) [nw standardWindowButton:b].hidden = YES;
    CGSSetWindowBackgroundBlurRadius(CGSMainConnectionID(), nw.windowNumber, BLUR_RADIUS);
    done = TRUE;
  }
  g_list_free(ws);
  // ponytail: zathura is one window per process, so stop after the first one
  return done ? G_SOURCE_REMOVE : G_SOURCE_CONTINUE;
}

__attribute__((constructor)) static void init(void) { g_timeout_add(100, tick, NULL); }
