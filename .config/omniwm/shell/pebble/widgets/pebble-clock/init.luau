-- Date + time; popout = agenda. DND state comes from the pebble-sys provider (`shell set dnd`),
-- the toggle from the PebbleDND applet (bar widgets can't run programs; `notifications open`
-- launches any app by bundle id).
local p = require("../lib/pebble")
local t = p.t

function render(ctx)
    local z, s, f = p.zoom(ctx), ctx.data.seconds, ctx.format.date
    local dnd = ctx.data.vars.dnd
    return p.groove(z, { key = "clock", pad = 5 * z, gap = 1 * z,
        ui.column{ key = "date", gap = 1 * z, onClick = ui.popout, help = ctx.data.date .. " (click: agenda)",
            p.label(z, string.upper(f(s, "EEE") or ""), 8, t.accent),
            p.label(z, (f(s, "d") or "") .. "." .. (f(s, "M") or ""), 9, t.muted, "medium"),
            ui.box{ w = 1, h = 3 * z },
            p.label(z, f(s, "HH") or "", 11),
            p.label(z, f(s, "mm") or "", 11),
        },
        ui.box{ w = 1, h = 3 * z },
        p.ctl(z, { key = "dnd", symbol = "moon.fill", on = dnd == "1", onClick = "notifications open com.mryodo.pebble-dnd",
            onRightClick = "focus settings",
            help = (if dnd == nil then "Do Not Disturb (state unknown)" else "Do Not Disturb") .. " (right-click: Focus settings)" }),
    })
end

function popout(ctx)
    local cal = ctx.data.calendar
    local rows = {}
    if not cal or cal.access ~= "full" then
        rows[1] = p.chip("authorize", "Allow calendar access", true, "calendar authorize")
        return p.panel(rows)
    end
    local day
    for i, ev in cal.events do
        if i > 12 then break end
        if ev.day ~= day then
            day = ev.day
            rows[#rows + 1] = p.heading("day" .. i, ev.day)
        end
        rows[#rows + 1] = ui.row{ key = ev.id, w = p.W - 12, pad = 6, gap = 8, radius = 9, hover = t.well,
            onClick = "calendar open " .. ev.id,
            ui.box{ w = 3, h = 16, radius = 1.5, fill = ev.color },
            ui.text{ text = ev.title, size = 12, color = t.fg, grow = 1, lines = 1, maxWidth = p.W - 110 },
            ui.text{ text = if ev.allDay then "all day" else ev.time, size = 10, color = t.muted } }
    end
    if #rows == 0 then rows[1] = ui.text{ key = "empty", text = "Nothing coming up", size = 12, color = t.muted, pad = 10 } end
    return p.panel(rows)
end
