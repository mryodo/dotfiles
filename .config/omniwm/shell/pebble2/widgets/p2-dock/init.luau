-- Bottom of the rail, denon style: small quiet icons, then the control-corner grip (battery ring).
-- Media pebble only while something plays or is paused.
local p = require("../lib/p2")
local t = p.t

local function icon(z, key, symbol, help, onClick, onRightClick, on)
    return ui.stack{ key = key, w = 22 * z, h = 22 * z, radius = 11 * z, hover = t.soft, pressScale = 0.88,
        fill = if on then t.accent else 0, help = help, onClick = onClick, onRightClick = onRightClick,
        ui.symbol{ name = symbol, size = 11 * z, weight = "semibold", color = if on then t.ink else t.muted } }
end

function render(ctx)
    local z = p.zoom(ctx)
    local m = ctx.data.media
    local awake = ctx.data.awake and ctx.data.awake.on
    local pct, charging = ctx.data.battery or 0, ctx.data.charging
    return ui.column(p.kids({ key = "dock", gap = 4 * z },
        if m and m.title ~= "" then p.ctl(z, { key = "play", symbol = if m.playing then "pause.fill" else "play.fill", on = m.playing,
            onClick = p.drawer("media"), onRightClick = "media toggle",
            onScroll = function(c, e) p.wheel(c, "wheel", e, "media previous", "media next") end,
            help = m.title .. (if m.artist ~= "" then " — " .. m.artist else "") .. " (click: player, right-click: play/pause, scroll: skip)" })
            else nil,
        icon(z, "launcher", "sparkle", "App launcher (right-click: command palette)",
            "open-command-palette applications", "open-command-palette"),
        icon(z, "studio", "paintpalette", "Studio: palette, glass, rail width", p.drawer("studio")),
        icon(z, "awake", "cup.and.saucer.fill", "Keep awake (right-click: 1 hour)",
            if awake then "session awake off" else "session awake on", "session awake 60", awake),
        ui.box{ w = 1, h = 2 * z },
        p.ring(z, { key = "corner", size = 26, value = pct / 100, symbol = if charging then "bolt.fill" else "gearshape.fill",
            color = if pct <= 20 and not charging then t.error else t.accent,
            help = string.format("Control corner · %d%%%s (right-click: OmniWM menu, scroll: volume)", pct, if charging then " charging" else ""),
            onClick = p.drawer("corner"), onRightClick = "shell menu",
            onScroll = function(c, e) p.wheel(c, "vol", e, "volume up 5", "volume down 5") end })))
end
