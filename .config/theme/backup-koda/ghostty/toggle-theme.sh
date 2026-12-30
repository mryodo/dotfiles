#!/bin/sh
# Flip Ghostty between the light and dark theme, then reload every window.
conf="$HOME/.config/ghostty/config"
light=koda-glade.conf dark=koda-dark.conf
if grep -q "^theme = $dark" "$conf"; then new=$light; else new=$dark; fi
sed -i '' "s/^theme = .*/theme = $new/" "$conf"
# New nvim instances start in the same background (see nvim plugin/93_ui.lua)
[ "$new" = "$light" ] && bg=light || bg=dark
mkdir -p ~/.local/state/nvim && echo "$bg" > ~/.local/state/nvim/background
# mdd (mddog) only auto-switches on macOS appearance, so pin it to the ghostty theme
mkdir -p ~/.config/mddog && echo "theme = \"${new%.conf}.css\"" > ~/.config/mddog/config.toml
osascript -e 'tell application "Ghostty" to if (count terminals) > 0 then perform action "reload_config" on terminal 1' >/dev/null
