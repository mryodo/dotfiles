-- Shared by the pebble-* bar widgets. Colours are palette roles from themes/koda*.toml,
-- so `omniwmctl shell theme koda-nord` (or Settings > Palette) restyles everything at once.
local t = {
    fg = "foreground", muted = "mutedForeground", accent = "accent", ink = "accentForeground",
    well = "elevatedSurface", panel = "background/0.94", border = "border",
}

-- Ordered for the theme button's cycle; "koda" follows macOS (koda-dark / koda-glade, like nvim).
local THEMES = { "koda", "koda-dark", "koda-moss", "koda-nord", "koda-glade", "koda-light" }

-- Rail zoom: below 36pt the 26pt grooves no longer fit, so everything shrinks with the bar.
local function zoom(ctx): number
    local style = ctx.data.bar and ctx.data.bar.style
    return math.min(1, ((style and style.height) or 36) / 36)
end

-- Append the non-nil children to props (a nil inside a table constructor would cut the child list).
local function kids(p, ...)
    for i = 1, select("#", ...) do
        local c = select(i, ...)
        if c ~= nil then p[#p + 1] = c end
    end
    return p
end

local function label(z, text, size, color, weight)
    return ui.text{ text = text, size = size * z, color = color or t.fg, weight = weight or "semibold" }
end

-- Recessed groove holding a column of rail items.
local function groove(z, p)
    p.w, p.radius, p.fill = 26 * z, 13 * z, t.well
    p.pad = p.pad or 3 * z
    p.gap = p.gap or 2 * z
    return ui.column(p)
end

-- 24pt round button with an SF Symbol; `on` = raised accent pebble.
local function ctl(z, p)
    return ui.stack{ key = p.key, w = 24 * z, h = 24 * z, radius = 12 * z,
        fill = if p.on then t.accent else 0, hover = if p.on then nil else t.well,
        shadow = if p.on then "#00000073" else nil, shadowRadius = if p.on then 4 else nil,
        help = p.help, onClick = p.onClick, onRightClick = p.onRightClick, onScroll = p.onScroll, pressScale = 0.9,
        ui.symbol{ name = p.symbol, size = 12 * z, weight = "semibold", color = if p.on then t.ink else t.muted } }
end

-- Wheel: one step per mouse notch, one per ~40pt of trackpad travel.
local function wheel(ctx, key: string, e, up: string, down: string)
    local acc = (ctx.state[key] or 0) + (if e.dy ~= 0 then e.dy else e.dx)
    if math.abs(acc) >= (if e.precise then 40 else 1) then
        omniwm.run(if acc > 0 then up else down)
        acc = 0
    end
    ctx.state[key] = acc
end

local function rate(b: number?): string
    b = b or 0
    return if b >= 1e6 then string.format(if b >= 1e7 then "%.0fM" else "%.1fM", b / 1e6)
        elseif b >= 1e3 then string.format("%dK", b // 1e3) else string.format("%dB", b)
end

-- Battery ring: arc from 12 o'clock clockwise around the percentage.
local function battery(ctx, z)
    local pct, charging, power = ctx.data.battery or 0, ctx.data.charging, ctx.data.power
    local a = math.min(pct, 99.99) / 100 * 2 * math.pi
    local help = pct .. "%" .. (if charging then ", charging" else "")
        .. (if power and power.remaining then string.format(", %d:%02d left", power.remaining // 60, power.remaining % 60) else "")
    return ui.stack{ key = "battery", w = 24 * z, h = 24 * z, help = help, onClick = "battery settings",
        ui.box{ w = 24 * z, h = 24 * z, radius = 12 * z, fill = t.well },
        ui.path{ w = 24 * z, h = 24 * z, viewBox = { 0, 0, 24, 24 }, borderWidth = 2.5 * z,
            border = if not charging and pct <= 20 then "error" else t.accent,
            d = string.format("M12 1.5A10.5 10.5 0 %d 1 %.3f %.3f", if a > math.pi then 1 else 0,
                12 + 10.5 * math.sin(a), 12 - 10.5 * math.cos(a)) },
        label(z, if charging then "⚡︎" else tostring(pct), 9) }
end

-- ---- popouts -------------------------------------------------------------------------------
local W = 320

-- Popout root: our own rounded panel on a clear window.
local function panel(rows, height, width)
    local p = { w = width or W, pad = 6, gap = 2, center = false, radius = 14, fill = t.panel, material = "clear",
        border = t.border, borderWidth = 1, shadow = "#00000066", shadowRadius = 12 }
    if height then p.h, p.scroll = height, true end
    table.move(rows, 1, #rows, 1, p)
    return ui.column(p)
end

local function heading(key, text)
    return ui.text{ key = key, text = text, size = 10, weight = "semibold", color = t.accent, pad = 4 }
end

local function chip(key, text, on, onClick)
    return ui.box{ key = key, pad = 4, radius = 7, fill = if on then t.accent else t.well, onClick = onClick, pressScale = 0.95,
        ui.text{ text = text, size = 10, weight = "semibold", color = if on then t.ink else t.muted } }
end

local function kv(key, k, v)
    return ui.row{ key = key, w = W - 20, pad = 4,
        ui.text{ text = k, size = 11, color = t.muted, grow = 1 }, ui.text{ text = v, size = 11, color = t.fg } }
end

local function slider(key, title, value, text, onChange)
    return ui.column{ key = key, gap = 2, center = false, pad = 4,
        ui.text{ text = title .. "  " .. text, size = 10, color = t.muted },
        ui.slider{ key = key .. "-slider", w = W - 20, h = 18, color = t.accent, value = math.clamp(value, 0, 1), onChange = onChange } }
end

local function meter(key, title, frac, text)
    return ui.column{ key = key, gap = 3, center = false, pad = 4,
        ui.row{ w = W - 20, ui.text{ text = title, size = 11, color = t.fg, grow = 1 },
            ui.text{ text = text, size = 11, weight = "semibold", color = t.fg } },
        ui.progress{ w = W - 20, h = 4, value = math.clamp(frac or 0, 0, 1), color = t.accent } }
end

return { battery = battery, t = t, W = W, THEMES = THEMES, zoom = zoom, kids = kids, label = label, groove = groove, ctl = ctl,
    wheel = wheel, rate = rate, panel = panel, heading = heading, chip = chip, kv = kv, slider = slider, meter = meter }
