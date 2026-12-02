-- CPU · GPU · temperature · network as quiet stacked numbers; click = system drawer.
local p = require("../lib/p2")
local t = p.t

interval = 2

function render(ctx)
    local z, d = p.zoom(ctx), ctx.data
    local hist = p.sample(ctx, { CPU = d.cpu or 0, GPU = d.gpu or 0, TMP = (d.thermal and d.thermal.cpu) or 0,
        ["↓"] = (d.network and d.network.down) or 0, ["↑"] = (d.network and d.network.up) or 0 }, 2, 20)
    local TOP = { CPU = 100, GPU = 100, TMP = 110 }
    -- Value plus a tiny sparkline of the last ~40s under it.
    local function stat(k, v)
        return ui.column{ key = k, gap = 1 * z, p.label(z, k, 7, t.muted, "medium"), p.label(z, v, 9, t.fg, "medium"),
            p.area(k .. "-s", 22 * z, 7 * z, hist[k] or {}, TOP[k], if k == "↑" then "foreground" else "accent") }
    end
    return ui.column{ key = "stats", pad = 3 * z, gap = 3 * z, radius = 8 * z, hover = t.soft, pressScale = 0.95,
        onClick = p.drawer("stats"), help = "CPU · GPU · temperature · network down/up (click: system)",
        stat("CPU", tostring(math.floor(d.cpu or 0))),
        stat("GPU", tostring(math.floor(d.gpu or 0))),
        stat("TMP", math.floor(d.thermal and d.thermal.cpu or 0) .. "°"),
        stat("↓", p.rate(d.network and d.network.down)),
        stat("↑", p.rate(d.network and d.network.up)),
    }
end
