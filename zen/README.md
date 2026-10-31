# Zen config

My [Zen Browser](https://zen-browser.app) setup (macOS): sidebar/urlbar/folder CSS, a restyled pdf.js viewer, the [safari-zen](https://github.com/prewue/safari-zen) Sine mod (v1.7.0, vendored), and prefs.

| File | What |
|---|---|
| `chrome/userChrome.css` | Azure accent, compact sidebar tabs, folder tree guides + Lucide folder icons, small essentials, lower urlbar, tighter command palette, hidden space header |
| `chrome/userContent.css` | pdf.js viewer: flat, translucent, rounded |
| `chrome/sine-mods/` | safari-zen mod files + Sine registry |
| `user.js` | Zen, font, privacy, Sine and safari-zen prefs (re-applied on every start) |

## Install

1. Install Zen (`brew install --cask zen`) and start it once so the profile exists. Sign in to Firefox Sync for bookmarks, passwords and extensions.
2. Install the [Sine](https://github.com/CosmoCreeper/Sine) mod loader with its installer (it patches the app; re-run it after a Zen update if mods stop loading).
3. Quit Zen (⌘Q), then:

   ```sh
   # comes with ~/dotfiles
   ~/dotfiles/zen/install.sh            # or: install.sh "<profile dir>"
   ```

   `userChrome.css`, `userContent.css` and `user.js` are symlinked into the profile (existing files are kept as `*.bak`), so edit them here and commit. The mod is copied, since Sine writes to that folder.
4. Start Zen.

Profile dirs live in `~/Library/Application Support/zen/Profiles/`; `about:profiles` shows the active one.

## Extensions

Not scripted; they come back with Firefox Sync, or install from addons.mozilla.org:
uBlock Origin, Bitwarden, Kagi Search, Zotero Connector, Zen Internet, Lichess Neo, LichessHelper.

## Updating

- Pref changed in Settings or about:config: copy it into `user.js`, otherwise it is reset on restart.
- safari-zen update via Sine: copy `<profile>/chrome/sine-mods/{mods.json,safari-zen}` back here.
