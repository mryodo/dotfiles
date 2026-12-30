return {
    profile = "pebble2",
    profiles = {
        banff = {
            workspaceBar = {
                position = "overlappingMenuBar",
            },
        },
        celestial = {
            scheme = "content",
            theme = "tokyo-night",
            workspaceBar = {
                fullWidth = true,
                height = 40,
                notificationBadges = "dot",
            },
        },
        default = {
            monitorBarOverrides = {
                {
                    deduplicateAppIcons = false,
                    id = "50DE9824-C72E-469D-A2DB-6F52CA4E6A47",
                    monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                    monitorName = "Built-in Retina Display",
                    showFloatingWindows = true,
                },
            },
        },
        lake = {
            monitorBarOverrides = {
                {
                    id = "45D1ACC4-DB5E-4ADF-B506-0B4421CBB8C2",
                    monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                    monitorName = "Built-in Retina Display",
                    position = "belowMenuBar",
                },
            },
        },
        nocturne = {
            monitorBarOverrides = {
                {
                    backgroundOpacity = 1.0,
                    height = 32.0,
                    id = "B840E342-A82F-4B0E-862A-A185A3113F0C",
                    monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                    monitorName = "Built-in Retina Display",
                    showLabels = false,
                    transparentBackground = true,
                },
            },
            scheme = "tonalSpot",
            theme = "wallpaper",
        },
        pebble = {
            center = {
                "pebble-clock",
            },
            leading = {
                "pebble-bell",
                "pebble-workspaces",
            },
            theme = "koda-dark",
            trailing = {
                "pebble-stats",
                "pebble-media",
                "pebble-net",
                "pebble-controls",
                "system-stats",
            },
            workspaceBar = {
                backgroundOpacity = 1,
                barFill = "background",
                fullWidth = true,
                fullWidthNotchMode = "rightOfNotch",
                height = 31,
                hideEmptyWorkspaces = false,
                hideInNativeFullscreen = true,
                position = "left",
                reserveLayoutSpace = true,
                showAccentHighlights = false,
                showFloatingWindows = true,
                showItemBackgrounds = false,
                showLabels = true,
                systemStatsButton = true,
                transparentBackground = false,
                windowLevel = "floating",
            },
        },
        pebble2 = {
            workspaceBar = {
                barFill = "background",
                backgroundOpacity = 1.00,
                fullWidth = true,
                fullWidthNotchMode = "rightOfNotch",
                height = 32,
                hideEmptyWorkspaces = false,
                hideInNativeFullscreen = true,
                position = "left",
                reserveLayoutSpace = true,
                showAccentHighlights = false,
                showFloatingWindows = true,
                showItemBackgrounds = false,
                showLabels = true,
                transparentBackground = false,
                windowLevel = "floating",
            },
        },
        wayline = {
            monitorBarOverrides = {
                {
                    height = 32.0,
                    id = "C57123E9-F1BC-45C8-843F-F46DD38A7CEB",
                    monitorDisplayUUID = "37D8832A-2D66-02CA-B9F7-8F30A301B230",
                    monitorName = "Built-in Retina Display",
                },
            },
            scheme = "monochrome",
            theme = "wallpaper",
            workspaceBar = {
                position = "overlappingMenuBar",
            },
        },
    },
    weather = {
        city = "Aachen, Germany",
        refresh = 15.0,
        units = "celsius",
    },
}
