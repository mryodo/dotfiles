#!/bin/sh
# Flip Ghostty between the light and dark theme, then reload every window.
conf="$HOME/.config/ghostty/config"
light=koda-dark.conf dark=koda-dark.conf
if grep -q "^theme = $dark" "$conf"; then new=$light; else new=$dark; fi
sed -i '' "s/^theme = .*/theme = $new/" "$conf"
osascript -e 'tell application "Ghostty" to if (count terminals) > 0 then perform action "reload_config" on terminal 1' >/dev/null
