-- Denon's rail clock: plain stacked hour / minute, the weekday, then the weather. Click = calendar drawer.
local p = require("../lib/p2")
local t = p.t

function render(ctx)
    local z, s, f = p.zoom(ctx), ctx.data.seconds, ctx.format.date
    local w = ctx.data.weather
    return ui.column(p.kids({ key = "clock", gap = 1 * z, pad = 3 * z, radius = 8 * z, hover = t.soft, pressScale = 0.95,
            onClick = p.drawer("clock"), help = ctx.data.date .. " (click: calendar)" },
        p.label(z, string.format("%02d", tonumber(f(s, "H")) or 0), 13, t.fg, "regular"),
        p.label(z, string.format("%02d", tonumber(f(s, "m")) or 0), 13, t.fg, "regular"),
        p.label(z, string.upper(f(s, "EEE") or ""), 8, t.accent, "semibold"),
        if w and w.access == "ok" then ui.box{ w = 1, h = 5 * z } else nil,
        if w and w.access == "ok" then ui.symbol{ name = w.symbol, size = 11 * z, color = t.muted } else nil,
        if w and w.access == "ok" then p.label(z, string.format("%d°", math.floor(w.temp + 0.5)), 9, t.muted, "medium") else nil))
end
