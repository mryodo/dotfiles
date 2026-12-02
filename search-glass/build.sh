#!/bin/sh
# Builds ~/Applications/Search Glass.app: a copy of Search whose pages let the window glass through
# (clear.m) and whose pinned folders look like Twilight's (folders.m).
# Rerun after every Search update (optionally: ./build.sh path/to/Search.app). No iCloud sync, passkeys or Handoff (ad-hoc signed).
set -e
cd "$(dirname "$0")"
SRC="${1:-/Applications/Search.app}"  # or a downloaded Search.app
APP="$HOME/Applications/Search Glass.app"
EXE=$(defaults read "$SRC/Contents/Info" CFBundleExecutable)

clang -dynamiclib -fobjc-arc -arch arm64 -framework Cocoa -framework WebKit -framework QuartzCore \
  -Wno-undeclared-selector -o clear.dylib clear.m folders.m

rm -rf "$APP"
mkdir -p "$HOME/Applications"
ditto "$SRC" "$APP"
rm -f "$APP/Contents/embedded.provisionprofile"
mkdir -p "$APP/Contents/Frameworks"
mv clear.dylib "$APP/Contents/Frameworks/"

# The bundle's executable becomes a script that sets the injection and execs the real binary.
# (DYLD_* must be set inside it: macOS strips them when passing through system binaries.)
mv "$APP/Contents/MacOS/$EXE" "$APP/Contents/MacOS/$EXE-real"
cat > "$APP/Contents/MacOS/$EXE" <<SH
#!/bin/sh
D=\$(dirname "\$0")
export DYLD_INSERT_LIBRARIES="\$D/../Frameworks/clear.dylib"
exec "\$D/$EXE-real" "\$@"
SH
chmod +x "$APP/Contents/MacOS/$EXE"
plutil -replace CFBundleName -string "Search Glass" "$APP/Contents/Info.plist"
plutil -replace CFBundleDisplayName -string "Search Glass" "$APP/Contents/Info.plist"

codesign --force --sign - "$APP/Contents/Frameworks/clear.dylib"
codesign --force --sign - "$APP/Contents/MacOS/$EXE-real"
codesign --force --sign - "$APP"
echo "built $APP ($(defaults read "$APP/Contents/Info" CFBundleShortVersionString))"
