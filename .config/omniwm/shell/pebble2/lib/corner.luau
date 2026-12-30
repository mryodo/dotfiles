-- Control corner (after denon.corner): a quarter circle fanning out of the rail's bottom corner.
-- Brightness, volume and mic are concentric arcs you drag along; the everyday toggles sit on an
-- inner arc; the battery sits in the corner. Drawn by p2-frame; the corner is at (0, R) locally.
local p = require("./p2")
local d = require("./drawers")
local t = p.t

local R = 420
local RINGS = { -- key, radius, command, symbol(s)
    { key = "b", r = R - 36, cmd = "brightness set", warm = true },
    { key = "v", r = R - 78, cmd = "volume set" },
    { key = "m", r = R - 120, cmd = "microphone set" },
}
local TOGGLE_R, TOGGLE = R - 176, 42

local function at(r: number, frac: number): (number, number)
    local a = math.clamp(frac, 0, 1) * math.pi / 2
    return r * math.sin(a), R - r * math.cos(a)
end

local function arcD(r: number, frac: number): string
    local x, y = at(r, frac)
    return string.format("M0 %gA%g %g 0 0 1 %.3f %.3f", R - r, r, r, x, y)
end

local function values(ctx)
    local mic = ctx.data.microphone or {}
    local b = ctx.data.brightness
    local vb = tonumber(ctx.data.vars.brightness) -- p2-sys watcher: OmniWM's value misses the brightness keys
    if vb then b = { value = vb, available = true } end
    local drag = ctx.state.fanDrag
    local v = {
        b = if b and b.available then b.value / 100 else nil,
        v = (ctx.data.volume or 0) / 100,
        m = if mic.volume then mic.volume / 100 else nil,
    }
    if drag and drag.value then v[drag.ring] = drag.value end
    return v, ctx.data.muted == true, mic.muted == true or mic.volume == 0
end

-- Pick the ring nearest the pointer (within 20pt) and the value from the angle.
local function polar(x: number, y: number)
    local dx, dy = x, R - y
    local dist = math.sqrt(dx * dx + dy * dy)
    local f = math.clamp(math.atan2(dx, dy) / (math.pi / 2), 0, 1)
    for _, ring in RINGS do
        if math.abs(dist - ring.r) < 20 then return ring, f end
    end
    return nil, f
end

local function apply(ctx, ring, f: number, final: boolean)
    if ctx.state.fanDrag then ctx.state.fanDrag.value = f end
    -- Live while dragging, whenever the whole-percent value changes.
    local n = math.floor(f * 100 + 0.5)
    if final or n ~= ctx.state.fanSent then
        ctx.state.fanSent = n
        omniwm.run(ring.cmd .. " " .. n)
    end
end

local function toggle(key, angle, symbol, on, help, onClick, onRightClick)
    local x, y = at(TOGGLE_R, angle / 90)
    return ui.stack{ key = key, align = "topLeading", dx = x - TOGGLE / 2, dy = y - TOGGLE / 2, w = TOGGLE, h = TOGGLE,
        radius = TOGGLE / 2, fill = if on then t.accent else t.soft, hover = if on then nil else t.hair,
        border = if on then nil else t.hair, borderWidth = if on then nil else 1, animate = "spring",
        help = help, onClick = onClick, onRightClick = onRightClick, pressScale = 0.9,
        ui.symbol{ name = symbol, size = 16, weight = "semibold", color = if on then t.ink else t.fg } }
end

local function render(ctx, open)
    local v, volMuted, micMuted = values(ctx)
    local items = { key = "fan", w = R, h = R }
    -- Arcs + knobs.
    for _, ring in RINGS do
        local val = v[ring.key]
        if val then
            local muted = (ring.key == "v" and volMuted) or (ring.key == "m" and micMuted)
            local color = if muted then t.muted elseif ring.warm then "accent/0.6" elseif ring.key == "m" then t.fg else t.accent
            items[#items + 1] = ui.path{ key = "track-" .. ring.key, decorative = true, align = "topLeading", w = R, h = R,
                d = arcD(ring.r, 1), border = t.hair, borderWidth = 2 }
            items[#items + 1] = ui.path{ key = "val-" .. ring.key, decorative = true, align = "topLeading", w = R, h = R,
                d = arcD(ring.r, math.max(0.006, val)), border = color, borderWidth = if ring.key == "m" then 3 else 5 }
            local kx, ky = at(ring.r, val)
            local ks = if ring.key == "m" then 12 else 16
            items[#items + 1] = ui.box{ key = "knob-" .. ring.key, decorative = true, align = "topLeading",
                dx = kx - ks / 2, dy = ky - ks / 2, w = ks, h = ks, radius = ks / 2, fill = t.fg }
        end
    end
    -- Drag surface (under the toggles and labels): press picks a ring, the gesture follows it.
    items[#items + 1] = ui.box{ key = "arcs", align = "topLeading", w = R, h = R,
        onPress = function(c, e)
            if e.phase == "down" then
                local ring, f = polar(e.x or 0, e.y or 0)
                c.state.fanDrag = if ring then { ring = ring.key, x = e.x, y = e.y } else nil
                if ring then apply(c, ring, f, false) end
            elseif e.phase == "up" then
                local drag = c.state.fanDrag
                if drag and drag.value then
                    for _, ring in RINGS do if ring.key == drag.ring then apply(c, ring, drag.value, true) end end
                end
                c.state.fanDrag = nil
            end
        end,
        gesture = { axis = "free", source = "pointer", threshold = 0 }, gestureEvents = "all", -- every move, not just start/end
        onGesture = function(c, e)
            local drag = c.state.fanDrag
            if not drag then return end
            for _, ring in RINGS do
                if ring.key == drag.ring then
                    local _, f = polar(drag.x + (e.dx or 0), drag.y + (e.dy or 0))
                    apply(c, ring, f, e.phase == "ended")
                end
            end
            if e.phase == "ended" or e.phase == "cancelled" then c.state.fanDrag = nil end
        end,
        onScroll = function(c, e) p.wheel(c, "fanWheel", e, "volume up 5", "volume down 5") end,
    }
    -- Level labels in the top-left of each arc (click → the full drawer).
    local LABELS = {
        b = { "sun.max.fill", "brightness", nil }, v = { if volMuted then "speaker.slash.fill" else "speaker.wave.2.fill", "volume", "sound" },
        m = { if micMuted then "mic.slash.fill" else "mic.fill", "mic", "sound" },
    }
    for _, ring in RINGS do
        local val = v[ring.key]
        if val then
            local l = LABELS[ring.key]
            items[#items + 1] = ui.row{ key = "label-" .. ring.key, align = "topLeading", dx = 14, dy = R - ring.r + 8, gap = 5,
                help = l[2], onClick = if l[3] then function(c) open(c, l[3]) end else nil,
                onRightClick = if ring.key == "v" then "volume mute" elseif ring.key == "m" then "microphone mute" else nil,
                ui.symbol{ name = l[1], size = 11, color = if ring.warm then t.accent else t.muted },
                ui.text{ text = tostring(math.floor(val * 100 + 0.5)), size = 19, weight = "light",
                    color = if ring.warm then t.accent else t.fg } }
        end
    end
    -- Toggles on the inner arc.
    local wifi, bt = ctx.data.wifi, ctx.data.bluetooth
    local connected = 0
    for _, dev in (bt and bt.devices) or {} do if dev.connected then connected += 1 end end
    local awake = ctx.data.awake and ctx.data.awake.on
    local dnd = ctx.data.vars.dnd == "1"
    items[#items + 1] = toggle("t-wifi", 14, if wifi and not wifi.power then "wifi.slash" else "wifi", wifi ~= nil and wifi.power,
        (if wifi and wifi.connected then wifi.ssid or "Wi-Fi" else "Wi-Fi") .. " (click: on/off · right-click: networks)",
        function(c) d.wifiRequest(c, "power", if c.data.wifi and c.data.wifi.power then "off" else "on") end, function(c) open(c, "net") end)
    items[#items + 1] = toggle("t-bt", 25.5, "dot.radiowaves.left.and.right", connected > 0,
        connected .. " Bluetooth device" .. (if connected == 1 then "" else "s") .. " (click: devices · right-click: settings)",
        function(c) open(c, "net") end, "bluetooth settings")
    items[#items + 1] = toggle("t-dnd", 37, "moon.fill", dnd, "Do Not Disturb (right-click: Focus settings)",
        "notifications open com.mryodo.pebble-dnd", "focus settings")
    local night = ctx.data.nightShift
    items[#items + 1] = toggle("t-night", 48.5, "moon.haze.fill", night ~= nil and night.enabled,
        if night and night.available then "Night Shift (right-click: Displays settings)" else "Night Shift unavailable",
        if night and night.available then (if night.enabled then "night-shift off" else "night-shift on") else nil,
        "brightness settings")
    items[#items + 1] = toggle("t-awake", 60, "cup.and.saucer.fill", awake == true,
        "Keep awake (right-click: 1 hour)" .. (if ctx.data.awake and ctx.data.awake["until"]
            then ", until " .. (ctx.format.date(ctx.data.awake["until"], "HH:mm") or "") else ""),
        if awake then "session awake off" else "session awake on", "session awake 60")
    items[#items + 1] = toggle("t-studio", 71.5, "paintpalette.fill", false, "Studio: palette, glass, rail width",
        function(c) open(c, "studio") end, nil)
    items[#items + 1] = toggle("t-shot", 83, "camera.viewfinder", false, "Screenshot & recording",
        "notifications open com.apple.screenshot.launcher", "screenshot settings")
    -- Battery in the corner.
    local pct, charging, pw = ctx.data.battery or 0, ctx.data.charging, ctx.data.power
    local left = pw and pw.remaining
    items[#items + 1] = ui.column{ key = "battery", align = "topLeading", dx = 22, dy = R - 146, gap = 2, center = false,
        onClick = "battery settings", help = "Battery settings",
        ui.text{ text = (if charging then "Charging" elseif pw and pw.source == "ac" then "On power" else "On battery")
            .. (if left then string.format(" · %d h %02d m", left // 60, left % 60) else ""), size = 11, color = t.muted },
        ui.row{ gap = 1, center = false,
            ui.text{ text = tostring(pct), size = 54, weight = "ultraLight", color = if pct <= 20 and not charging then t.error else t.fg },
            ui.text{ text = "%", size = 22, weight = "ultraLight", color = t.fg, dy = 8 } },
        ui.row{ gap = 14,
            ui.text{ text = if pw and pw.lowPower then "Low Power" else "Balanced", size = 11, weight = "semibold", color = t.teal },
            ui.row{ gap = 5, onClick = function(c) open(c, "stats") end, help = "System",
                ui.box{ w = 7, h = 7, radius = 3.5, fill = t.error },
                ui.text{ text = string.format("CPU %d%%", math.floor(ctx.data.cpu or 0)), size = 11, color = t.fg } } } }
    return ui.stack(items)
end

return { R = R, render = render }
