#!/bin/sh
# Flip Ghostty between the light and dark theme, then reload every window.
conf="$HOME/.config/ghostty/theme.ghostty"  # included by config and the panels
light=rwth-paper.conf dark=rwth-darker.conf
if grep -q "^theme = $dark" "$conf"; then new=$light; else new=$dark; fi
sed -i '' "s/^theme = .*/theme = $new/" "$conf"
# New nvim instances start in the same background (see nvim plugin/93_ui.lua)
[ "$new" = "$light" ] && bg=light || bg=dark
mkdir -p ~/.local/state/nvim && echo "$bg" > ~/.local/state/nvim/background
~/.config/theme/follow "$bg"  # wallpaper + matcha
# mdd (mddog) only auto-switches on macOS appearance, so pin it to the ghostty theme
[ -f ~/.config/mddog/${new%.conf}.css ] && echo "theme = \"${new%.conf}.css\"" > ~/.config/mddog/config.toml
osascript -e 'tell application "Ghostty" to if (count terminals) > 0 then perform action "reload_config" on terminal 1' >/dev/null
# The panels (bwcopy, lsd, quick-add) are separate Ghostty instances: kill them,
# launchd (KeepAlive) restarts them with the new theme
pkill -f 'config-file=.*(bwcopy|lsd|quick-add)\.ghostty'
exit 0
