-- Play/pause pebble (only while something plays or is paused); popout = now playing.
local p = require("../lib/pebble")
local t = p.t

interval = 1 -- progress bar

local function clock(sec: number): string
    sec = math.max(0, math.floor(sec))
    return string.format("%d:%02d", sec // 60, sec % 60)
end

function render(ctx)
    local m = ctx.data.media
    if not m or m.title == "" then return ui.box{ w = 0, h = 0 } end
    local z = p.zoom(ctx)
    return p.groove(z, { key = "media",
        p.ctl(z, { key = "play", symbol = if m.playing then "pause.fill" else "play.fill", on = m.playing,
            onClick = ui.popout, onRightClick = "media toggle",
            onScroll = function(c, e) p.wheel(c, "wheel", e, "media previous", "media next") end,
            help = m.title .. (if m.artist ~= "" then " — " .. m.artist else "") .. " (click: player, right-click: play/pause, scroll: skip)" }),
    })
end

function popout(ctx)
    local m = ctx.data.media
    if not m or m.title == "" then return p.panel({ ui.text{ key = "none", text = "Nothing playing", size = 12, color = t.muted, pad = 10 } }) end
    local elapsed = (m.elapsed or 0) + (if m.playing then (ctx.data.seconds - (m.sampledAt or ctx.data.seconds)) * (m.rate or 1) else 0)
    local function btn(key, symbol, cmd, on, size)
        return ui.stack{ key = key, w = 34, h = 34, radius = 17, fill = if on then t.accent else 0, hover = if on then nil else t.well,
            onClick = cmd, pressScale = 0.9, ui.symbol{ name = symbol, size = size or 14, weight = "semibold", color = if on then t.ink else t.fg } }
    end
    local tw = p.W - 100
    local rows = {
        ui.row(p.kids({ key = "head", w = p.W - 12, pad = 6, gap = 10, onClick = "media open", help = "Open " .. m.app },
            if m.artwork then ui.image{ image = m.artwork, w = 64, h = 64, radius = 8 }
                else ui.stack{ w = 64, h = 64, radius = 8, fill = t.well, ui.symbol{ name = "music.note", size = 22, color = t.muted } },
            ui.column{ grow = 1, gap = 2, center = false,
                ui.text{ text = m.title, size = 13, weight = "semibold", color = t.fg, lines = 2, maxWidth = tw },
                ui.text{ text = m.artist, size = 11, color = t.muted, lines = 1, maxWidth = tw },
                ui.text{ text = m.album .. (if m.album ~= "" then " · " else "") .. m.app, size = 10, color = t.muted, lines = 1, maxWidth = tw } })),
    }
    if m.duration and m.duration > 0 then
        rows[#rows + 1] = ui.column{ key = "seek", gap = 2, pad = 4,
            ui.slider{ key = "seek-slider", w = p.W - 20, h = 16, color = t.accent, value = math.clamp(elapsed / m.duration, 0, 1),
                onChange = function(_, e)
                    if e.phase == nil or e.phase == "ended" then omniwm.run("media seek " .. math.floor((e.value or 0) * m.duration)) end
                end },
            ui.row{ w = p.W - 20, ui.text{ text = clock(elapsed), size = 10, color = t.muted, grow = 1 },
                ui.text{ text = clock(m.duration), size = 10, color = t.muted } } }
    end
    rows[#rows + 1] = ui.row{ key = "buttons", w = p.W - 12, gap = 6, pad = 4,
        ui.box{ grow = 1, h = 1 },
        btn("shuffle", "shuffle", "media shuffle", m.shuffle == true, 12),
        btn("prev", "backward.fill", "media previous"),
        btn("toggle", if m.playing then "pause.fill" else "play.fill", "media toggle", true, 16),
        btn("next", "forward.fill", "media next"),
        btn("repeat", if m.repeatMode == "one" then "repeat.1" else "repeat", "media repeat", m.repeatMode ~= nil and m.repeatMode ~= "off", 12),
        ui.box{ grow = 1, h = 1 } }
    local vol = ctx.data.volume or 0
    rows[#rows + 1] = p.slider("volume", "Volume", vol / 100, if ctx.data.muted then "muted" else vol .. "%", function(_, e)
        omniwm.run("volume set " .. math.floor((e.value or 0) * 100 + 0.5)) end)
    return p.panel(rows)
end
