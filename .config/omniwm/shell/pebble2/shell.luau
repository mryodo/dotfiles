-- Pebble 2: Pebble rebuilt after denonmaryland/omarchy-dotfiles (denon.shell, denon.corner, denon.agents).
-- The rail is the OmniWM workspace bar on the left; the island (p2-frame) draws the frame AND every
-- drawer, so drawers grow out of the rail as one surface instead of floating popouts.
return {
    theme = "rwth-paper",
    leading = { "p2-bell", "p2-workspaces" },
    center = { "p2-clock" },
    trailing = { "p2-stats", "p2-dock" },
    workspaceBar = {
        position = "left",
        height = 36, -- rail width
        fullWidth = true,
        reserveLayoutSpace = true,
        transparentBackground = false,
        barFill = "background",
        showItemBackgrounds = false,
        showAccentHighlights = false,
        showLabels = false,
        xOffset = 0,
        yOffset = 0,
    },
    widgets = {
        ["p2-frame"] = { layout = "rail" },
    },
    island = {
        root = "p2-frame",
        displays = "main",
        sizing = "display",
        fullscreen = "hide",
        -- Gaps around the frame's hole; the bar reserves the rail itself.
        room = {
            setting = "layout",
            variants = {
                rail = {
                    top = { base = 10, mode = "total" },
                    right = { base = 16, mode = "total" },
                    bottom = { base = 10, mode = "total" },
                },
            },
        },
        components = {
            { id = "sys", widget = "p2-sys" },
        },
    },
}
