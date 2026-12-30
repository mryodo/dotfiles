-- Pebble 2: shared look for the rail widgets and the frame's drawers.
-- Colours are palette roles from themes/koda*.luau, so `omniwmctl shell theme koda-nord` restyles everything.
local t = {
    fg = "foreground", muted = "mutedForeground", accent = "accent", ink = "accentForeground",
    well = "elevatedSurface", panel = "background", border = "border", hair = "foreground/0.14",
    soft = "foreground/0.08", error = "error",
    blue = "blue", pink = "pink", teal = "teal", -- second colours: date / section labels
}

local THEMES = { "koda", "koda-dark", "koda-moss", "koda-nord", "koda-glade", "koda-light", "kanso", "vague", "oxocarbon", "token-flint", "ayugloom", "thorn", "cendre", "jb" }
local FRAME = "p2-frame"
local W = 320 -- drawer content width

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

-- Arc from 12 o'clock clockwise, as an SVG path in a size×size box.
local function arc(size: number, r: number, frac: number): string
    local a = math.clamp(frac, 0, 0.9999) * 2 * math.pi
    local c = size / 2
    return string.format("M%g %gA%g %g 0 %d 1 %.3f %.3f", c, c - r, r, r, if a > math.pi then 1 else 0,
        c + r * math.sin(a), c - r * math.cos(a))
end

-- Denon's rail gauge: a dark coin with a thin progress ring and a number in it.
-- p.square = a rounded square instead (fully outlined when value > 0), so two coins read apart.
local function ring(z, p)
    local s = (p.size or 24) * z
    local r = s / 2 - 1.75 * z
    if p.square then
        local rr = 7 * z
        return ui.stack(kids({ key = p.key, w = s, h = s, help = p.help, onClick = p.onClick, onRightClick = p.onRightClick,
            onScroll = p.onScroll, pressScale = 0.9 },
            ui.box{ w = s, h = s, radius = rr, fill = p.fill or t.well },
            ui.box{ w = s - 2 * z, h = s - 2 * z, radius = rr - z, border = if (p.value or 0) > 0 then p.color or t.accent else t.hair,
                borderWidth = 2 * z },
            if p.symbol then ui.symbol{ name = p.symbol, size = (p.symbolSize or 11) * z, weight = "semibold", color = p.ink or t.fg }
                else label(z, p.text or "", p.textSize or 9, p.ink or t.fg)))
    end
    return ui.stack(kids({ key = p.key, w = s, h = s, help = p.help, onClick = p.onClick, onRightClick = p.onRightClick,
        onScroll = p.onScroll, pressScale = 0.9 },
        ui.box{ w = s, h = s, radius = s / 2, fill = p.fill or t.well },
        ui.path{ w = s, h = s, d = string.format("M%g %gA%g %g 0 1 1 %g %gA%g %g 0 1 1 %g %g", s / 2, s / 2 - r, r, r,
            s / 2, s / 2 + r, r, r, s / 2, s / 2 - r), border = t.hair, borderWidth = 2 * z },
        if (p.value or 0) > 0 then ui.path{ w = s, h = s, d = arc(s, r, p.value), border = p.color or t.accent, borderWidth = 2.5 * z } else nil,
        if p.icon then ui.column{ gap = 0, ui.symbol{ name = p.icon, size = 6.5 * z, weight = "bold", color = p.iconColor or p.color or t.accent },
            label(z, p.text or "", p.textSize or 8, p.ink or t.fg) }
        elseif p.symbol then ui.symbol{ name = p.symbol, size = (p.symbolSize or 11) * z, weight = "semibold", color = p.ink or t.fg }
            else label(z, p.text or "", p.textSize or 9, p.ink or t.fg)))
end

-- 24pt round button with an SF Symbol; `on` = raised accent pebble.
local function ctl(z, p)
    return ui.stack{ key = p.key, w = 24 * z, h = 24 * z, radius = 12 * z,
        fill = if p.on then t.accent else 0, hover = if p.on then nil else t.well,
        shadow = if p.on then "#00000073" else nil, shadowRadius = if p.on then 4 else nil,
        help = p.help, onClick = p.onClick, onRightClick = p.onRightClick, onScroll = p.onScroll, pressScale = 0.9,
        ui.symbol{ name = p.symbol, size = (p.size or 12) * z, weight = "semibold", color = if p.on then t.ink else t.muted } }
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

-- Rail item → frame drawer. Passes where the item sits so the drawer grows out of the rail beside it.
local function drawer(name: string)
    return function(_, e)
        local r = e and e.rect
        omniwm.run(string.format("shell trigger %s open %s %d", FRAME, name, if r then math.floor(r.y + r.h / 2) else -1))
    end
end

-- Ask the p2-sys provider to do something widgets can't (it polls the stores for this line).
local function request(ctx, verb: string, arg: string)
    ctx.state.n = (ctx.state.n or 0) + 1
    local nonce = string.format("%d.%d", ctx.data.seconds, ctx.state.n)
    omniwm.store.set("cmd", string.format("p2-cmd:%s:%s:%s", nonce, verb, arg))
    return nonce
end

-- A JSON var from p2-sys, decoded. OmniWM caps a var at 4096 bytes, so the provider's put() sends
-- key = "#N" with the text in key1..keyN. nil while missing or mid-rewrite (mixed parts don't parse).
local function jsonvar(ctx, key: string)
    local v = ctx.data.vars[key]
    local n = v and tonumber(string.match(v, "^#(%d+)$"))
    if n then
        local parts = {}
        for i = 1, n do parts[i] = ctx.data.vars[key .. i] or "" end
        v = table.concat(parts)
    end
    if not v then return nil end
    local ok, r = pcall(json.decode, v)
    return if ok then r else nil
end

-- ---- drawer rows ----------------------------------------------------------------------------
-- Drawers are drawn as one path with the frame, so their height must be known: every row
-- carries an explicit h and `add` keeps the running total.
local function list() return { rows = {}, h = 0 } end
local function add(L, el, h: number)
    L.rows[#L.rows + 1] = el
    L.h += h
    return el
end

local function heading(L, key, text, right)
    return add(L, ui.row(kids({ key = key, w = W, h = 26, center = false },
        ui.text{ text = text, size = 10, weight = "semibold", color = t.teal, grow = 1 }, right)), 26)
end

-- Big light title, denon style ("Usage limits", "November 27").
local function title(L, key, text, right)
    return add(L, ui.row(kids({ key = key, w = W, h = 34 },
        ui.text{ text = text, size = 19, weight = "light", color = t.fg, grow = 1, lines = 1 }, right)), 34)
end

local function chip(key, text, on, onClick, help)
    return ui.box{ key = key, pad = 5, radius = 8, fill = if on then t.accent else t.soft, hover = if on then nil else t.hair,
        onClick = onClick, pressScale = 0.95, help = help,
        ui.text{ text = text, size = 10, weight = "semibold", color = if on then t.ink else t.fg } }
end

local function chips(L, key, items)
    local r = { key = key, w = W, h = 30, gap = 6 }
    for _, c in items do r[#r + 1] = c end
    r[#r + 1] = ui.box{ grow = 1, h = 1 }
    return add(L, ui.row(r), 30)
end

local function kv(L, key, k, v)
    return add(L, ui.row{ key = key, w = W, h = 24,
        ui.text{ text = k, size = 11, color = t.muted, grow = 1 }, ui.text{ text = v, size = 11, color = t.fg, lines = 1, maxWidth = W * 0.65 } }, 24)
end

local function slider(L, key, name, value, text, onChange, extra) -- extra: optional element after the value text
    return add(L, ui.column{ key = key, w = W, h = 44, gap = 4, center = false,
        ui.row{ w = W, gap = 6, ui.text{ text = name, size = 11, color = t.muted, grow = 1 }, ui.text{ text = text, size = 11, color = t.fg }, extra },
        ui.slider{ key = key .. "-slider", w = W, h = 18, color = t.accent, value = math.clamp(value, 0, 1), onChange = onChange } }, 44)
end

local function meter(L, key, name, frac, text)
    return add(L, ui.column{ key = key, w = W, h = 34, gap = 5, center = false,
        ui.row{ w = W, ui.text{ text = name, size = 11, color = t.fg, grow = 1 },
            ui.text{ text = text, size = 11, weight = "semibold", color = t.fg } },
        ui.progress{ w = W, h = 4, value = math.clamp(frac or 0, 0, 1), color = t.accent } }, 34)
end

local function rule(L, key)
    return add(L, ui.stack{ key = key, w = W, h = 13, ui.box{ w = W, h = 1, fill = t.hair } }, 13)
end

local function space(L, key, h)
    return add(L, ui.box{ key = key, w = W, h = h }, h)
end

local function note(L, key, text, color)
    return add(L, ui.text{ key = key, text = text, size = 11, color = color or t.muted, w = W, h = 22, lines = 1, maxWidth = W }, 22)
end

-- Squiggly progress bar (Android-style): a sine wave up to the value, a hairline after it, a pill knob.
-- o.phase shifts the wave (pass the clock while playing and it drifts); o.onSet(ctx, frac, final) makes it
-- draggable (press anywhere, drag along; final = released).
local function squiggle(key: string, w: number, frac: number, o)
    o = o or {}
    local h, amp, len = 24, 3, 26
    frac = math.clamp(frac, 0, 1)
    local x1, phase = w * frac, (o.phase or 0)
    local d, n = {}, math.max(2, math.floor(x1 / 2))
    for i = 0, n do
        local x = x1 * i / n
        d[#d + 1] = string.format("%s%.2f %.2f", if i == 0 then "M" else "L", x,
            h / 2 - amp * math.sin((x / len + phase) * 2 * math.pi))
    end
    local color = o.color or t.accent
    local s = { key = key, w = w, h = h, align = "leading",
        ui.path{ w = w, h = h, d = string.format("M%.2f %gH%g", math.min(w, x1 + 6), h / 2, w), border = o.track or t.hair, borderWidth = 2 },
        if x1 > 1 then ui.path{ w = w, h = h, d = table.concat(d, " "), border = color, borderWidth = 2.5 } else nil }
    s[#s + 1] = ui.box{ align = "leading", dx = math.clamp(x1 - 2, 0, w - 4), w = 4, h = 16, radius = 2, fill = color }
    if o.onSet then
        local sk = "sq-" .. key
        s[#s + 1] = ui.box{ key = key .. "-hit", w = w, h = h, help = o.help,
            onPress = function(c, e)
                if e.phase == "down" then
                    c.state[sk] = e.x or 0
                    o.onSet(c, math.clamp((e.x or 0) / w, 0, 1), false)
                elseif e.phase == "up" and c.state[sk] then
                    o.onSet(c, math.clamp(c.state[sk] / w, 0, 1), true)
                    c.state[sk] = nil
                end
            end,
            gesture = { axis = "x", source = "pointer", threshold = 0 }, gestureEvents = "all",
            onGesture = function(c, e)
                local x0 = c.state[sk]
                if not x0 then return end
                local f = math.clamp((x0 + (e.dx or 0)) / w, 0, 1)
                local final = e.phase == "ended" or e.phase == "cancelled"
                o.onSet(c, f, final)
                if final then c.state[sk] = nil end
            end }
    end
    return ui.stack(s)
end

-- Rolling history for charts: push one sample per `every` seconds into ctx.state.hist[key] (max n).
local function sample(ctx, values: { [string]: number }, every: number, n: number)
    local st = ctx.state
    st.hist = st.hist or {}
    local now = ctx.data.seconds
    if st.histAt and now - st.histAt < every then return st.hist end
    st.histAt = now
    for k, v in values do
        local h = st.hist[k] or {}
        h[#h + 1] = v
        if #h > n then table.remove(h, 1) end
        st.hist[k] = h
    end
    return st.hist
end

-- Area chart: smoothed line + soft fill under it, scaled to `top` (or the series' max).
-- color must be a palette role ("accent", "foreground"...) so the fill can take an alpha.
local function area(key: string, w: number, h: number, series, top: number?, color: string?, fill: boolean?)
    color = color or "accent"
    local n = #series
    local hi = top or 0
    if not top then for _, v in series do hi = math.max(hi, v) end end
    hi = math.max(hi, 1e-9)
    local items = { key = key, w = w, h = h, align = "topLeading" }
    if n < 2 then
        items[1] = ui.path{ w = w, h = h, d = string.format("M0 %gH%g", h - 1, w), border = t.hair, borderWidth = 1 }
        return ui.stack(items)
    end
    local pts = {}
    for i, v in series do
        pts[i] = { (i - 1) / (n - 1) * w, h - 1 - math.clamp(v / hi, 0, 1) * (h - 3) }
    end
    local line = { string.format("M%.1f %.1f", pts[1][1], pts[1][2]) }
    for i = 2, n do -- midpoint quadratic smoothing
        local p0, p1 = pts[i - 1], pts[i]
        line[#line + 1] = string.format("Q%.1f %.1f %.1f %.1f", p0[1], p0[2], (p0[1] + p1[1]) / 2, (p0[2] + p1[2]) / 2)
    end
    line[#line + 1] = string.format("L%.1f %.1f", pts[n][1], pts[n][2])
    local d = table.concat(line, " ")
    if fill ~= false then
        items[#items + 1] = ui.path{ w = w, h = h, d = d .. string.format(" L%.1f %g L0 %g Z", w, h, h), fill = color .. "/0.16" }
    end
    items[#items + 1] = ui.path{ w = w, h = h, d = d, border = color, borderWidth = 1.6 }
    return ui.stack(items)
end

return {
    t = t, W = W, THEMES = THEMES, FRAME = FRAME,
    zoom = zoom, kids = kids, label = label, groove = groove, arc = arc, ring = ring, ctl = ctl, wheel = wheel, rate = rate,
    drawer = drawer, request = request, jsonvar = jsonvar,
    list = list, add = add, heading = heading, title = title, chip = chip, chips = chips, kv = kv, slider = slider,
    meter = meter, rule = rule, space = space, note = note, squiggle = squiggle, sample = sample, area = area,
}
