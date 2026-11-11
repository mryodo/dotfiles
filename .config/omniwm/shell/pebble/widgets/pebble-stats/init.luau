-- CPU · GPU · temperature · network; popout = details.
local p = require("../lib/pebble")
local t = p.t

interval = 2

function render(ctx)
    local z, d = p.zoom(ctx), ctx.data
    local function stat(k, v)
        return ui.column{ key = k, gap = 0, p.label(z, k, 7, t.muted), p.label(z, v, 9, t.fg, "medium") }
    end
    return p.groove(z, { key = "stats", pad = 5 * z, gap = 3 * z, onClick = ui.popout, hover = "accent/0.2",
        help = "CPU · GPU · temperature · network down/up (click: details)",
        stat("CPU", tostring(math.floor(d.cpu or 0))),
        stat("GPU", tostring(math.floor(d.gpu or 0))),
        stat("TMP", math.floor(d.thermal and d.thermal.cpu or 0) .. "°"),
        stat("↓", p.rate(d.network and d.network.down)),
        stat("↑", p.rate(d.network and d.network.up)),
    })
end

-- Sparkline of a series, scaled to its own max.
local function spark(series, w, h, color, key)
    local top = 1
    for _, v in series do top = math.max(top, v) end
    local d = {}
    for i, v in series do
        d[#d + 1] = string.format("%s%.1f %.1f", if i == 1 then "M" else "L", (i - 1) / math.max(1, #series - 1) * w, h - v / top * h)
    end
    return ui.path{ key = key, w = w, h = h, d = table.concat(d, " "), border = color, borderWidth = 1.5 }
end

function popout(ctx)
    local d, fmt = ctx.data, ctx.format
    local th, sys, h, pw = d.thermal or {}, d.system, d.networkHistory, d.power
    local rows = { p.heading("h-load", "Load"),
        p.meter("cpu", "CPU" .. (if th.cpu then string.format("  %d°", th.cpu) else ""), (d.cpu or 0) / 100, fmt.percent((d.cpu or 0) / 100)) }
    local function add(x) rows[#rows + 1] = x end
    if d.gpu then add(p.meter("gpu", "GPU" .. (if th.gpu then string.format("  %d°", th.gpu) else ""), d.gpu / 100, fmt.percent(d.gpu / 100))) end
    if sys then
        local m = sys.memory
        add(p.meter("mem", "Memory" .. (if m.pressure and m.pressure ~= "normal" then " (" .. m.pressure .. ")" else ""),
            m.used / m.total, fmt.bytes(m.used) .. " / " .. fmt.bytes(m.total)))
        add(p.meter("disk", "Disk", sys.disk.used / sys.disk.total, fmt.bytes(sys.disk.used, "file") .. " / " .. fmt.bytes(sys.disk.total, "file")))
    end
    add(p.heading("h-net", "Network"))
    if h and #h.down >= 2 then
        add(ui.stack{ key = "spark", w = p.W - 20, h = 36, pad = 4, radius = 8, fill = t.well,
            spark(h.down, p.W - 28, 28, t.accent, "down"), spark(h.up, p.W - 28, 28, t.muted, "up") })
    end
    add(p.kv("rate", "↓ / ↑", p.rate(d.network and d.network.down) .. "/s  ·  " .. p.rate(d.network and d.network.up) .. "/s"))
    if h then add(p.kv("total", "Since boot", fmt.bytes(h.received, "file") .. " ↓  ·  " .. fmt.bytes(h.sent, "file") .. " ↑")) end
    add(p.heading("h-sys", "System"))
    if pw then
        add(p.kv("batt", "Battery", (d.battery or 0) .. "%" .. (if pw.health then string.format("  ·  health %d%%", pw.health) else "")
            .. (if pw.cycles then "  ·  " .. pw.cycles .. " cycles" else "")))
        if pw.watts then add(p.kv("watts", "Power", string.format("%.1f W", pw.watts))) end
    end
    if sys then
        add(p.kv("up", "Uptime", string.format("%dd %dh %dm", sys.uptime // 86400, sys.uptime % 86400 // 3600, sys.uptime % 3600 // 60)))
        add(p.kv("host", sys.host.chip, sys.host.os))
    end
    add(p.chip("am", "Open Activity Monitor", false, "notifications open com.apple.ActivityMonitor"))
    return p.panel(rows)
end
