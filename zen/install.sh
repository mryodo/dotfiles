#!/bin/bash
# Link this config into a Zen profile. Safe to re-run. Quit Zen first.
# Usage: ./install.sh [profile-dir]   (default: the "Default (twilight)" profile)
set -e
R="$(cd "$(dirname "$0")" && pwd)"
P="${1:-$(ls -d "$HOME/Library/Application Support/zen/Profiles/"*"Default (twilight)" | head -1)}"
[ -d "$P" ] || { echo "No Zen profile found; start Zen once or pass the profile dir." >&2; exit 1; }
pgrep -xq zen && { echo "Quit Zen first (⌘Q)." >&2; exit 1; }

mkdir -p "$P/chrome/sine-mods"
for f in user.js chrome/userChrome.css chrome/userContent.css; do
  [ -e "$P/$f" ] && [ ! -L "$P/$f" ] && mv "$P/$f" "$P/$f.bak"
  ln -sfn "$R/$f" "$P/$f"
done

# Sine rewrites its mods folder, so copy instead of linking.
cp -R "$R/chrome/sine-mods/safari-zen" "$R/chrome/sine-mods/mods.json" "$P/chrome/sine-mods/"
url=$(python3 -c 'import pathlib,sys;print(pathlib.Path(sys.argv[1]).as_uri())' "$P/chrome/sine-mods/safari-zen/chrome.css")
echo "@import \"$url\";" > "$P/chrome/sine-mods/chrome.css"

echo "Linked into: $P"
