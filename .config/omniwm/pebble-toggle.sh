#!/bin/sh
# Toggle the Pebble rail: the OmniShell profile "pebble" (shell/pebble). Turning it off restores
# the profile that was active before. Gaps and menu-bar auto-hide follow the profile on their own.
# Run from ~/.config/omniwm-dev it drives OmniWM Dev (own CLI/socket and state), otherwise the release app.
case "$(cd "$(dirname "$0")" && pwd)" in
  */omniwm-dev) omniwmctl() { "$HOME/Applications/OmniWM Dev.app/Contents/MacOS/omniwmctl" "$@"; }; state="$HOME/.local/state/omniwm-dev/pebble-prev-profile" ;;
  *) state="$HOME/.local/state/pebble-prev-profile" ;;
esac
cur=$(omniwmctl query shell-widgets | sed -n 's/.*"profile" : "\(.*\)".*/\1/p')
if [ "$cur" = pebble ]; then
  omniwmctl shell profile "$(cat "$state" 2>/dev/null || echo default)"
else
  mkdir -p "$(dirname "$state")"; echo "$cur" > "$state"
  omniwmctl shell profile pebble
fi
