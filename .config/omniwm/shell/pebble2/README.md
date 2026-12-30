# Pebble 2

Pebble, restyled after [denonmaryland/omarchy-dotfiles](https://github.com/denonmaryland/omarchy-dotfiles)
(Pebble Shell). Everything Pebble did still works; what changed:

- **Drawers grow out of the rail.** The frame island (`p2-frame`) draws every panel as part of the
  rail/frame surface, filleted into it, instead of floating popouts. Click the item again, or anywhere
  outside, to close. `omniwmctl shell trigger p2-frame open <bell|clock|media|stats|net|sound|studio|corner>`.
- **Control corner** (rail's bottom ring = battery): a quarter circle with brightness, volume and mic as
  draggable arcs, toggles for Wi-Fi, Bluetooth, Do Not Disturb, keep-awake, Studio and Screenshot, and the battery.
- **Notification coin** in the notch band (top-left): click for the list, right-click to hide all (pebble2-only: native dismiss trips the 0.9 click bug).
- **Calendar drawer**: month grid with week numbers, year progress, weather, agenda.
- **Rail**: denon's workspace dots with a raised active pill, plain stacked clock with weather.
- **Studio**: palette, opacity, rail width and blur (was the palette popout).

The helper `p2-sys/provider.sh` must be approved in OmniWM settings (Wi-Fi scan/join, DND state,
look changes, notification refresh).
