#!/bin/sh
# Toggle the Pebble rail: the OmniShell profile "pebble" (shell/pebble). Turning it off restores
# the profile that was active before. Gaps and menu-bar auto-hide follow the profile on their own.
state="$HOME/.local/state/pebble-prev-profile"
cur=$(omniwmctl query shell-widgets | sed -n 's/.*"profile" : "\(.*\)".*/\1/p')
if [ "$cur" = pebble ]; then
  omniwmctl shell profile "$(cat "$state" 2>/dev/null || echo default)"
else
  mkdir -p "$(dirname "$state")"; echo "$cur" > "$state"
  omniwmctl shell profile pebble
fi
