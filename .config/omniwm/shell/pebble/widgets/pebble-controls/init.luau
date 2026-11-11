-- Volume · mic · theme · keep-awake · OmniWM menu · app launcher.
-- One widget has one popout, so it shows "sound" (volume) or "look" (palette button), whichever opened it.
local p = require("../lib/pebble")
local t = p.t

-- Ask the pebble-sys provider to change the rail's look (`shell theme`, shell.toml edits aren't widget actions).
local function request(ctx, verb: string, arg: string)
    ctx.state.n = (ctx.state.n or 0) + 1
    omniwm.store.set("cmd", string.format("pebble-cmd:%d.%d:%s:%s", ctx.data.seconds, ctx.state.n, verb, arg))
end

-- Sliders: send one request after the drag settles, not one per pixel.
local function settle(ctx, verb: string, arg: string)
    if ctx.state.timer then ctx.state.timer:cancel() end
    ctx.state.timer = omniwm.after(0.4, function() request(ctx, verb, arg) end)
end

local function open(view: string)
    return function()
        omniwm.store.set("view", view)
        omniwm.run("shell toggle pebble-controls")
    end
end

function render(ctx)
    local z = p.zoom(ctx)
    local vol, muted = ctx.data.volume or 0, ctx.data.muted == true
    local mic = ctx.data.microphone or {}
    local micOff = mic.muted == true or mic.volume == 0
    local awake = ctx.data.awake and ctx.data.awake.on
    local theme = omniwm.store.get("theme") or "koda"
    return p.groove(z, { key = "controls", gap = 4 * z,
        p.ctl(z, { key = "vol", symbol = if muted then "speaker.slash.fill" else "speaker.wave.2.fill", on = muted,
            onClick = "volume mute", onRightClick = open("sound"),
            help = "Volume " .. vol .. "% (click: mute, scroll: change, right-click or number: sound)",
            onScroll = function(c, e) p.wheel(c, "wheel", e, "volume up 5", "volume down 5") end }),
        ui.box{ key = "vol-num", onClick = open("sound"), help = "Sound",
            p.label(z, if muted then "—" else tostring(vol), 9, t.muted, "medium") },
        p.ctl(z, { key = "mic", symbol = if micOff then "mic.slash.fill" else "mic.fill", on = micOff,
            onClick = "microphone mute", help = "Microphone " .. (mic.volume or 0) .. "%" }),
        p.ctl(z, { key = "theme", symbol = if theme == "koda" then "circle.lefthalf.filled" else "paintpalette",
            onClick = open("look"),
            onRightClick = function(c)
                local next = p.THEMES[(table.find(p.THEMES, theme) or 1) % #p.THEMES + 1]
                omniwm.store.set("theme", next)
                request(c, "theme", next)
            end,
            help = "Palette: " .. theme .. (if theme == "koda" then " (follows macOS)" else "")
                .. " (click: appearance, right-click: next palette)" }),
        p.ctl(z, { key = "awake", symbol = "cup.and.saucer.fill", on = awake,
            onClick = if awake then "session awake off" else "session awake on", onRightClick = "session awake 60",
            help = "Keep awake (right-click: 1 hour)" .. (if ctx.data.awake and ctx.data.awake["until"]
                then ", until " .. (ctx.format.date(ctx.data.awake["until"], "HHmm") or "") else "") }),
        p.ctl(z, { key = "settings", symbol = "gearshape.fill", onClick = "shell menu",
            onRightClick = "open-command-palette commands", help = "OmniWM menu & settings (right-click: commands)" }),
        p.ctl(z, { key = "launcher", symbol = "square.grid.2x2", onClick = "open-command-palette applications",
            onRightClick = "open-command-palette", help = "App launcher (right-click: command palette)" }),
    })
end

local function look(ctx)
    local style = (ctx.data.bar and ctx.data.bar.style) or {}
    local theme = omniwm.store.get("theme") or "koda"
    local alpha = ctx.state.alpha or style.opacity or 1
    local width = ctx.state.width or style.height or 36
    local blur = ctx.data.vars.pebbleBlur == "1"
    local themes = { key = "themes", gap = 4 }
    for _, name in p.THEMES do
        themes[#themes + 1] = p.chip(name, string.gsub(name, "^koda%-", ""), theme == name, function(c)
            omniwm.store.set("theme", name)
            request(c, "theme", name)
        end)
    end
    local rows = {
        p.heading("h-theme", "Palette"), ui.row(themes),
        p.slider("alpha", "Opacity", (alpha - 0.2) / 0.8, math.floor(alpha * 100 + 0.5) .. "%", function(c, e)
            c.state.alpha = math.floor((0.2 + (e.value or 0) * 0.8) * 50 + 0.5) / 50
            settle(c, "alpha", string.format("%.2f", c.state.alpha))
        end),
        p.slider("width", "Rail width", (width - 20) / 36, width .. "pt", function(c, e)
            c.state.width = math.floor(20 + (e.value or 0) * 36 + 0.5)
            settle(c, "width", tostring(c.state.width))
        end),
        ui.row{ key = "blur-row", gap = 6, pad = 4,
            p.chip("blur-off", "Palette colour", not blur, function(c) request(c, "blur", "off") end),
            p.chip("blur-on", "System blur", blur, function(c) request(c, "blur", "on") end) },
    }
    if ctx.data.vars.pebbleBlur == nil then
        rows[#rows + 1] = ui.text{ key = "nohelper", text = "Needs the pebble-sys helper (approve it in OmniWM settings)",
            size = 10, color = "error", pad = 4, maxWidth = p.W - 20, lines = 2 }
    end
    return p.panel(rows)
end

function popout(ctx)
    if omniwm.store.get("view") == "look" then return look(ctx) end
    local vol, mic = ctx.data.volume or 0, ctx.data.microphone or {}
    local rows = {
        p.slider("volume", "Output", vol / 100, if ctx.data.muted then "muted" else vol .. "%", function(_, e)
            omniwm.run("volume set " .. math.floor((e.value or 0) * 100 + 0.5)) end),
    }
    if mic.volume then
        rows[#rows + 1] = p.slider("mic", "Input", mic.volume / 100, if mic.muted then "muted" else mic.volume .. "%", function(_, e)
            omniwm.run("microphone set " .. math.floor((e.value or 0) * 100 + 0.5)) end)
    end
    if ctx.data.outputs and #ctx.data.outputs > 1 then
        rows[#rows + 1] = p.heading("outs", "Output device")
        for _, o in ctx.data.outputs do
            rows[#rows + 1] = ui.row{ key = o.id, w = p.W - 12, pad = 6, gap = 8, radius = 9, hover = t.well,
                onClick = "volume output " .. o.id,
                ui.symbol{ name = if o.default then "checkmark" else "speaker.wave.1", size = 11, w = 14,
                    color = if o.default then t.accent else t.muted },
                ui.text{ text = o.name, size = 12, color = t.fg, grow = 1, lines = 1, maxWidth = p.W - 60 } }
        end
    end
    return p.panel(rows)
end
