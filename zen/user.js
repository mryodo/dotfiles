// Applied by Zen on every start (overrides prefs.js). Change prefs here, not in about:config.

// userChrome/userContent + translucency
user_pref("toolkit.legacyUserProfileCustomizations.stylesheets", true);
user_pref("browser.tabs.allow_transparent_browser", true);

// Zen
user_pref("zen.theme.content-element-separation", 0);
user_pref("zen.view.compact.enable-at-startup", false);
user_pref("zen.view.window.scheme", 1);
user_pref("zen.swipe.is-fast-swipe", false);
user_pref("zen.welcome-screen.seen", true);
user_pref("layout.css.prefers-color-scheme.content-override", 1);

// Fonts
user_pref("font.name.serif.x-western", "Maple Mono Normal NF");
user_pref("font.size.variable.x-western", 15);

// Privacy
user_pref("privacy.donottrackheader.enabled", true);
user_pref("privacy.clearOnShutdown_v2.formdata", true);
user_pref("browser.ctrlTab.sortByRecentlyUsed", true);

// Sine (mod loader): allow JS from GitHub-installed mods like safari-zen
user_pref("sine.allow-external-marketplace", true);
user_pref("sine.allow-unsafe-js", true);
user_pref("sine.enable-dev", false);
user_pref("sine.engine.auto-update", true);

// safari-zen mod options
user_pref("mod.safari.window-radius", true);
user_pref("mod.safari.flush-content", true);
user_pref("mod.safari.sidebar-float", true);
user_pref("mod.safari.sidebar-padding", true);
user_pref("mod.safari.sidebar-radius", true);
user_pref("zen.theme.acrylic-elements", true);
user_pref("mod.safari.acrylic-tune", false); // 24px blur+saturate was costly during video
user_pref("mod.safari.glass-controls", true);
user_pref("mod.safari.pinned-panel", false);
user_pref("mod.safari.site-accent", false);
user_pref("mod.safari.sidebar-animation", true);
user_pref("mod.safari.folder-motion", true);
user_pref("mod.safari.tab-hover", true);
user_pref("mod.safari.space-switch-blur", true);
