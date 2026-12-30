-- The frame around the windows (right edge + the rounded hole's corners), and denon's trick:
-- drawers grow out of the rail as part of the same surface, with concave fillets where they
-- meet it. Rail items open them with `shell trigger p2-frame open <drawer> <y>`.
-- Click-through except the This Week coin (top-left, in the notch band) and open drawers.
local p = require("../lib/p2")
local drawers = require("../lib/drawers")
local corner = require("../lib/corner")
local t = p.t

local FRAME, HOLE_R = 6, 22
local PAD, FIL, RAD = 16, 16, 20 -- drawer padding, fillet into the rail, outer corner radius
interval = 1 -- media progress and squiggle drift

-- Where a drawer sits when the rail item didn't say: top, middle or bottom of the rail.
local HOME = { week = "top", bell = "top", clock = "middle", media = "bottom", stats = "bottom", net = "bottom",
    sound = "bottom", studio = "bottom" }

local function open(ctx, name: string?, y: number?)
    ctx.state.open = if name then { name = name, y = y or -1 } else nil
end

-- Outline of a drawer of size w×h whose top-left is at (0, FIL); fillets reach FIL above/below.
local function drawerD(w: number, h: number, closed: boolean): string
    local b = FIL + h
    return string.format("M0 0A%g %g 0 0 0 %g %gH%gA%g %g 0 0 1 %g %gV%gA%g %g 0 0 1 %g %gH%gA%g %g 0 0 0 0 %g%s",
        FIL, FIL, FIL, FIL, w - RAD, RAD, RAD, w, FIL + RAD, b - RAD, RAD, RAD, w - RAD, b, FIL, FIL, FIL, b + FIL,
        if closed then "Z" else "")
end

-- The fan: quarter circle from the rail's bottom corner, filleted into the rail at its top.
local function fanD(R: number, closed: boolean): string
    return string.format("M0 0A%g %g 0 0 0 %g %gA%g %g 0 0 1 %g %g%s", FIL, FIL, FIL, FIL + 0.3, R, R, R, R + FIL,
        if closed then "H0Z" else "")
end

-- reminders-tui's "This Week" as a numbered coin: red ring when something is overdue.
local function weekRing(ctx, z)
    local w, items, overdue = drawers.weekData(ctx)
    local n = #items
    local col = (w and w.colors) or {}
    return p.ring(z, { key = "week", square = true, value = if n > 0 then 1 else 0,
        symbol = if n == 0 and w then "checkmark" else nil, symbolSize = 10,
        text = if not w then "–" elseif n > 99 then "99+" else tostring(n),
        ink = if overdue > 0 then col.overdue or t.error elseif n > 0 then col.soon or t.fg else t.muted,
        color = if overdue > 0 then col.overdue or t.error else col.soon or t.accent,
        help = if not w then "This Week (waiting for p2-sys)"
            else string.format("This Week: %d open%s (click: list)", n, if overdue > 0 then ", " .. overdue .. " overdue" else ""),
        onClick = function(c) open(c, if c.state.open and c.state.open.name == "week" then nil else "week", -1) end })
end

function render(ctx)
    -- System history for the stats drawer, sampled every 2s whether or not it's open (~3 min kept).
    local dd = ctx.data
    local mem = dd.system and dd.system.memory
    p.sample(ctx, { cpu = dd.cpu or 0, gpu = dd.gpu or 0, mem = if mem then mem.used / mem.total * 100 else dd.memory or 0,
        tmp = (dd.thermal and dd.thermal.cpu) or 0, down = (dd.network and dd.network.down) or 0,
        up = (dd.network and dd.network.up) or 0 }, 2, 90)
    local island = ctx.data.island
    if not island then return ui.box{ w = 0, h = 0 } end
    local W, H = island.size.w, island.size.h
    local style = ctx.data.bar and ctx.data.bar.style
    local x, r = (style and style.height) or 36, HOLE_R
    local z = math.min(1, x / 36)
    local w = W - x - FRAME
    local holeD = string.format("M%g 0A%g %g 0 0 0 %g %gV%gA%g %g 0 0 0 %g %gH%gA%g %g 0 0 0 %g %gV%gA%g %g 0 0 0 %g 0Z",
        x + r, r, r, x, r, H - r, r, r, x + r, H, x + w - r, r, r, x + w, H - r, r, r, r, x + w - r)
    -- The bar starts below the menu-bar band; the frame also covers the rail's corner above it.
    local d = string.format("M%g 0H%gV%gH%gZ M0 0H%gV%gH0Z ", x, W, H, x, x, island.menuBar) .. holeD
    local a = math.clamp((style and style.opacity) or 1, 0, 1)
    local blur = ctx.data.vars.p2Blur == "1"
    -- Same tint as WorkspaceBarSurfaceFill's material mode: white·a in dark, black·a/2 in light.
    local fill = if not blur then string.format("background/%.2f", a)
        elseif ctx.data.appearance == "light" then string.format("#000000%02x", math.floor(a * 0.5 * 255 + 0.5))
        else string.format("#ffffff%02x", math.floor(a * 255 + 0.5))
    local lip = "#00000059"

    local function surface(key, w2, h2, path)
        local s = { key = key, align = "topLeading", w = w2, h = h2 }
        if blur then
            s[1] = ui.stack{ decorative = true, align = "topLeading", w = w2, h = h2, material = "ultraThin",
                ui.path{ mask = true, w = w2, h = h2, d = path } }
        end
        s[#s + 1] = ui.path{ decorative = true, align = "topLeading", w = w2, h = h2, fill = fill, d = path }
        return s
    end

    -- 0.9 hit-tests every non-decorative element by its rectangle, holes included: a full-display
    -- frame stack would swallow every click. It has no input, so keep it decorative.
    local frame = surface("frame", W, H, d)
    frame.decorative = true
    local root = { key = "root", w = W, h = H, ui.stack(frame),
        ui.path{ key = "lip", decorative = true, align = "topLeading", w = W, h = H, d = holeD, border = lip, borderWidth = 1 } }

    local o = ctx.state.open
    if o and o.name == "corner" then
        local R = corner.R
        local s = surface("corner-surface", R + 1, R + FIL, fanD(R, true))
        s[#s + 1] = ui.path{ decorative = true, align = "topLeading", w = R + 1, h = R + FIL, d = fanD(R, false), border = lip, borderWidth = 1 }
        s[#s + 1] = ui.stack{ align = "topLeading", dy = FIL, w = R, h = R, corner.render(ctx, function(c, name) open(c, name, -1) end) }
        s.key, s.dx, s.dy = "drawer-corner", x - 1, H - R - FIL
        s.onOutsidePress = function(c, e) if not e.claimed then c.state.closed = { name = "corner", at = c.data.seconds }; open(c, nil) end end
        s.appear = { opacity = 0, scale = 0.6, anchor = { x = 0, y = 1 }, animate = { response = 0.38, bounce = 0.18 } }
        s.exit = { opacity = 0, scale = 0.6, anchor = { x = 0, y = 1 }, animate = { response = 0.3, bounce = 0 } }
        root[#root + 1] = ui.stack(s)
    elseif o and drawers[o.name] then
        local ok, L = pcall(drawers[o.name], ctx)
        if not ok then -- show the error in the drawer instead of silently drawing nothing
            local msg = tostring(L)
            L = p.list()
            p.title(L, "title", "Drawer error")
            p.add(L, ui.text{ key = "err", text = msg, size = 11, color = t.error, w = p.W, h = 60, lines = 4, maxWidth = p.W }, 60)
        end
        local top = math.max(island.menuBar, HOLE_R) + FIL + 4
        local maxH = H - top - FIL - 12
        local ch = math.min(L.h, maxH - 2 * PAD)
        local dh = ch + 2 * PAD
        local y0
        if o.y and o.y >= 0 then
            y0 = island.menuBar + o.y - 28 -- line the drawer's title up with the rail item
        else
            local home = HOME[o.name] or "middle"
            y0 = if home == "top" then top elseif home == "bottom" then H - dh - 70 else (H - dh) / 2
        end
        y0 = math.clamp(y0, top, math.max(top, H - dh - FIL - 8))
        local cw = L.w or p.W -- content width; drawers may ask for more than the default
        local DW = cw + 2 * PAD
        local content = { key = "content", align = "topLeading", dx = PAD + 1, dy = FIL + PAD, w = cw, h = ch, gap = 0, center = false,
            scroll = L.h > ch or nil }
        table.move(L.rows, 1, #L.rows, 1, content)
        local s = surface("drawer-surface", DW + 1, dh + 2 * FIL, drawerD(DW + 1, dh, true))
        s[#s + 1] = ui.path{ decorative = true, align = "topLeading", w = DW + 1, h = dh + 2 * FIL, d = drawerD(DW + 1, dh, false),
            border = lip, borderWidth = 1 }
        s[#s + 1] = ui.column(content)
        s.key, s.dx, s.dy, s.animate = "drawer-" .. o.name, x - 1, y0 - FIL, { response = 0.35, bounce = 0.12 }
        s.onOutsidePress = function(c, e) if not e.claimed then c.state.closed = { name = o.name, at = c.data.seconds }; open(c, nil) end end
        s.appear = { opacity = 0, dx = -28, animate = { response = 0.34, bounce = 0.14 } }
        s.exit = { opacity = 0, dx = -20, animate = { response = 0.25, bounce = 0 } }
        root[#root + 1] = ui.stack(s)
    end
    -- macOS keeps the bar out of the notch band at the top; the This Week coin lives there instead.
    root[#root + 1] = ui.stack{ key = "ring", align = "topLeading", w = x, h = island.menuBar, weekRing(ctx, z) }
    return ui.stack(root)
end

-- OmniWM doesn't pick up new Notification Center items by itself; p2-sys/provider.sh refreshes
-- on every database change, this slow poll is the fallback for when that helper isn't running.
local function poll(ctx)
    omniwm.run("notifications refresh")
    ctx.state.poll = omniwm.after(60, function() poll(ctx) end)
end

function trigger(ctx, event)
    if event.source == "host" then
        if event.name == "reloaded" and not ctx.state.poll then poll(ctx) end
        return
    end
    if event.name == "open" then
        local name, y = string.match(event.value or "", "^(%S+)%s*(%-?%d*)")
        local cur, closed = ctx.state.open, ctx.state.closed
        -- A click on the item that opened the drawer first counts as an outside press: treat it as a toggle.
        if (cur and cur.name == name) or (closed and closed.name == name and ctx.data.seconds - closed.at <= 1) then
            ctx.state.closed = nil
            open(ctx, nil)
        else
            open(ctx, name, tonumber(y))
            if name == "clock" then drawers.calendarToday(ctx) end
        end
    elseif event.name == "close" then
        open(ctx, nil)
    elseif event.name == "cleared" then -- "Clear all" from the rail coin
        drawers.onCleared(ctx, event.value)
    elseif event.name == "hidden" and event.value then
        drawers.onHidden(event.value)
    elseif event.name == "reloaded" and not ctx.state.poll then
        poll(ctx)
    end
end
