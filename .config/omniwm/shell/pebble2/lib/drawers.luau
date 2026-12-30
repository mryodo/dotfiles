-- Drawer contents, rendered by p2-frame inside the frame surface. Each builder returns
-- p.list() rows with their summed height (the frame needs it to draw the drawer's outline).
local p = require("./p2")
local t, W = p.t, p.W

local D = {}

local function ago(now: number, at: number?): string
    local m = math.floor((now - (at or now)) / 60 + 0.5)
    return if m < 1 then "now" elseif m < 60 then m .. "m" elseif m < 1440 then math.floor(m / 60 + 0.5) .. "h"
        else math.floor(m / 1440 + 0.5) .. "d"
end

local function clock(sec: number): string
    sec = math.max(0, math.floor(sec))
    return string.format("%d:%02d", sec // 60, sec % 60)
end

local function hit(key, h, onClick, help, ...)
    return ui.row(p.kids({ key = key, w = W, h = h, gap = 8, radius = 9, hover = t.soft, onClick = onClick, help = help }, ...))
end

-- ---- notifications --------------------------------------------------------------------------
local function notes(ctx)
    local cut = omniwm.store.get("clearedAt") or 0
    local hidden = omniwm.store.get("hiddenIds") or ""
    local out = {}
    for _, item in (ctx.data.notifications and ctx.data.notifications.items) or {} do
        if (item.date or 0) > cut and not string.find(hidden, item.id, 1, true) then out[#out + 1] = item end
    end
    return out
end
D.notes = notes

-- Clear and dismiss only hide notifications in pebble2. OmniWM's native `notifications dismiss`/`dismiss-all`
-- click the menu-bar clock, and ending that click's pass-through leaves the display-sized island
-- swallowing every click until OmniWM restarts (0.9.x bug). Notification Center keeps them.
-- Each widget has its own store, so the hide goes to both through triggers (like "cleared").
local function hide(id)
    omniwm.run("shell trigger p2-bell hidden " .. id)
    omniwm.run("shell trigger p2-frame hidden " .. id)
end
D.onHidden = function(id) omniwm.store.set("hiddenIds", (omniwm.store.get("hiddenIds") or "") .. id .. " ") end
D.onCleared = function(ctx, value)
    omniwm.store.set("hiddenIds", "")
    omniwm.store.set("clearedAt", tonumber(value) or ctx.data.seconds)
end

local function clearAll(c)
    omniwm.run("shell trigger p2-bell cleared " .. c.data.seconds)
    omniwm.run("shell trigger p2-frame cleared " .. c.data.seconds)
end
D.clearAll = clearAll

-- Cards: app + age on top, title in full weight, body in near-foreground (not muted) so it reads;
-- each card is as tall as its text (measured), with a × to dismiss it.
local NW = 380
function D.bell(ctx)
    local L = p.list()
    L.w = NW
    local n = ctx.data.notifications or {}
    local names = {}
    for _, app in n.apps or {} do names[app.bundle] = app.name end
    local items = notes(ctx)
    local measure = ctx.format.measure
    local function ruleW(key) return p.add(L, ui.box{ key = key, w = NW, h = 10 }, 10) end
    p.add(L, ui.row(p.kids({ key = "title", w = NW, h = 34 },
        ui.text{ text = "Notifications", size = 19, weight = "light", color = t.fg, grow = 1 },
        if #items > 0 then p.chip("dismiss-all", if n.dismissAll and n.dismissAll.active then "Dismissing…" else "Clear all",
            false, clearAll) else nil)), 34)
    ruleW("s0")
    local iw = NW - 24 - 26 - 10
    for i, item in items do
        if i > 12 then
            p.note(L, "more", (#items - 12) .. " more in Notification Center")
            break
        end
        local title = item.title .. (if item.subtitle ~= "" then " · " .. item.subtitle else "")
        local _, th = measure(title, { size = 13, weight = "semibold", maxWidth = iw, lines = 2 })
        local bh = 0
        if item.body ~= "" then
            local _w
            _w, bh = measure(item.body, { size = 12, maxWidth = iw, lines = 4 })
        end
        if title == "" then th = 0 end
        local ch = 24 + 15 + 4 + th + (if bh > 0 then 3 + bh else 0)
        p.add(L, ui.row{ key = item.id, w = NW, h = ch, pad = 12, gap = 10, radius = 12, fill = t.soft, hover = t.hair,
            center = false, pressScale = 0.98, onClick = "notifications open " .. item.bundle,
            onRightClick = function() hide(item.id) end, help = "Click: open · right-click: hide",
            ui.icon{ app = item.bundle, placeholder = "app", w = 26, h = 26 },
            ui.column(p.kids({ w = iw, gap = 0, center = false },
                ui.row{ w = iw, h = 15,
                    ui.text{ text = names[item.bundle] or string.match(item.bundle, "[^.]+$") or item.bundle, size = 10,
                        weight = "semibold", color = t.muted, grow = 1, lines = 1, maxWidth = iw - 80 },
                    ui.text{ text = ago(ctx.data.seconds, item.date), size = 10, color = t.muted },
                    ui.stack{ key = "x", w = 18, h = 15, radius = 7, hover = t.hair, help = "Hide",
                        onClick = function() hide(item.id) end,
                        ui.symbol{ name = "xmark", size = 8, weight = "bold", color = t.muted } } },
                ui.box{ w = 1, h = 4 },
                if th > 0 then ui.text{ text = title, size = 13, weight = "semibold", color = t.fg, lines = 2, maxWidth = iw } else nil,
                if bh > 0 then ui.box{ w = 1, h = 3 } else nil,
                if bh > 0 then ui.text{ text = item.body, size = 12, color = "foreground/0.8", lines = 4, maxWidth = iw } else nil)) }, ch)
        ruleW("g" .. i)
    end
    if #items == 0 then
        p.add(L, ui.column{ key = "empty", w = NW, h = 90, gap = 8,
            ui.symbol{ name = "bell.slash", size = 22, color = t.muted },
            ui.text{ text = if n.state == "loading" then "Loading…" elseif n.state == "accessDenied"
                then "OmniWM needs Full Disk Access" else "All caught up", size = 13, color = t.muted } }, 90)
    end
    return L
end

-- ---- this week (reminders-tui's view, collected by p2-sys/week.py) --------------------------
local PRIO = { high = "!!!", medium = "!!", low = "!" }

-- The open "This Week" reminders, minus ones ticked off here that the next scan hasn't dropped yet.
function D.weekData(ctx)
    local w = p.jsonvar(ctx, "week")
    local done = ctx.state.doneIds or {}
    local items, overdue = {}, 0
    for _, r in (w and w.items) or {} do
        if not done[r.id] then
            items[#items + 1] = r
            if r.o then overdue += 1 end
        end
    end
    return w, items, overdue
end

-- Short dues like reminders-tui ("2d ago", "15:00", "tmrw", "Fri", "Nov 28"), coloured like its
-- ui.FormatDueDate: overdue, today, the next two days, this week plain, later muted.
local function due(ctx, r, col): (string, string)
    if type(r.d) ~= "number" then return "", t.muted end -- json null decodes to a userdata, not nil
    local f, now = ctx.format.date, ctx.data.seconds
    local function day(sec) return tonumber(f(sec, "D")) or 0, tonumber(f(sec, "y")) or 0 end
    local dd, dy = day(r.d)
    local td, ty = day(now)
    local diff = if dy == ty then dd - td else (if r.d > now then 400 else -400)
    local text = if diff < 0 then (if diff <= -400 then f(r.d, "MMM d") or "" else (-diff) .. "d ago")
        elseif diff == 0 then (if r.a then "today" else f(r.d, "HH:mm") or "")
        elseif diff == 1 then "tmrw" elseif diff < 7 then f(r.d, "EEE") or "" else f(r.d, "MMM d") or ""
    local color = if diff < 0 or (diff == 0 and not r.a and r.d < now) then col.overdue
        elseif diff == 0 then col.today elseif diff < 3 then col.soon elseif diff < 7 then col.plain else col.later
    return text, color or t.muted
end

local WW = 360
local MONO = "Maple Mono NF" -- reminders-tui's font (Ghostty uses its CN build; Latin glyphs are the same)

-- ZenMinder.app's contribution grid (p2-sys/zen.py): weeks as columns, days as rows, shaded in 4 steps
-- of the accent by reminders completed + created that day, relative to the busiest day. A box per cell
-- so each carries its day's counts on hover.
local function zenGrid(ctx, L, z)
    if type(z) ~= "table" or type(z.done) ~= "table" or type(z.made) ~= "table" or #z.done < 7 then return end
    local n, max, total = {}, 1, 0
    for i, c in z.done do
        n[i] = if c < 0 then -1 else c + math.max(z.made[i] or 0, 0)
        max = math.max(max, n[i])
        total += math.max(n[i], 0)
    end
    local step = WW / math.ceil(#n / 7)
    local cs, h = step - 2.5, 7 * step
    local fills = { t.soft, "accent/0.3", "accent/0.55", "accent/0.8", t.accent }
    local s = { key = "zen", w = WW, h = h, align = "topLeading" }
    for i, c in n do
        if c >= 0 then -- -1 = a day still ahead
            local day = ctx.format.date(z.start + (i - 1) * 86400 + 43200, "EEE, MMM d") or "" -- noon: DST-safe
            s[#s + 1] = ui.box{ key = tostring(i), align = "topLeading", w = cs, h = cs, radius = 2.5,
                dx = ((i - 1) // 7) * step, dy = ((i - 1) % 7) * step,
                fill = fills[if c == 0 then 1 else 1 + math.ceil(4 * c / max)], hover = t.fg,
                help = string.format("%s · %d completed · %d created", day, z.done[i], z.made[i] or 0) }
        end
    end
    p.add(L, ui.row{ key = "zen-h", w = WW, h = 18,
        ui.text{ font = MONO, text = "Activity", size = 10, color = t.muted, grow = 1 },
        ui.text{ font = MONO, text = total .. " · past half-year", size = 10, color = t.muted } }, 18)
    p.add(L, ui.stack(s), h)
    p.space(L, "zen-s", 8)
end

function D.week(ctx)
    local L = p.list()
    L.w = WW
    local w, items, overdue = D.weekData(ctx)
    local col = (w and w.colors) or {}
    p.add(L, ui.row(p.kids({ key = "title", w = WW, h = 34, gap = 8 },
        ui.text{ font = MONO, text = "This Week", size = 19, weight = "light", color = t.fg, grow = 1 },
        ui.text{ font = MONO, text = #items .. " open" .. (if overdue > 0 then " · " .. overdue .. " overdue" else ""), size = 10,
            color = if overdue > 0 then col.overdue or t.error else t.muted },
        ui.stack{ key = "refresh", w = 22, h = 22, radius = 11, hover = t.soft, help = "Refresh now", pressScale = 0.9,
            onClick = function(c) p.request(c, "week", "refresh") end,
            ui.symbol{ name = "arrow.clockwise", size = 10, weight = "semibold", color = t.muted } })), 34)
    if not w then
        p.note(L, "none", "Waiting for the p2-sys helper…")
        return L
    end
    if w.error then p.note(L, "err", w.error, t.error) end
    local zen = if ctx.data.vars.zen then json.decode(ctx.data.vars.zen) else {}
    zenGrid(ctx, L, zen)
    local group, shown = nil, 0
    for _, r in items do
        if shown >= 18 then
            p.note(L, "more", (#items - shown) .. " more in reminders-tui")
            break
        end
        local g = if r.o then "Overdue" else r.l
        if g ~= group then
            group = g
            p.add(L, ui.text{ font = MONO, key = "g-" .. g, text = g, size = 11, weight = "bold",
                color = if r.o then col.overdue or t.error else r.c or t.accent, w = WW, h = 22, lines = 1, maxWidth = WW, dy = 3 }, 22)
        end
        shown += 1
        local text, color = due(ctx, r, col)
        local prio = PRIO[r.p]
        p.add(L, ui.row(p.kids({ key = r.id, w = WW, h = 24, gap = 8, radius = 6, hover = t.soft },
            ui.stack{ key = "tick", w = 15, h = 15, radius = 7.5, border = t.muted, borderWidth = 1.5,
                hover = t.hair, help = "Mark done", pressScale = 0.85,
                onClick = function(c)
                    c.state.doneIds = c.state.doneIds or {}
                    c.state.doneIds[r.id] = true
                    p.request(c, "done", r.id)
                end },
            if prio then ui.text{ font = MONO, text = prio, size = 12, weight = "bold", color = col[r.p] or t.accent } else nil,
            ui.text{ font = MONO, text = r.t, size = 12, weight = if r.o then "bold" else "regular",
                color = if r.o then col.overdue or t.error else col.plain or t.fg, grow = 1, lines = 1, maxWidth = WW - 110 },
            if text ~= "" then ui.text{ font = MONO, text = text, size = 10, weight = if color == col.today then "bold" else "medium", color = color }
                else nil)), 24)
    end
    if #items == 0 then
        p.add(L, ui.column{ key = "empty", w = WW, h = 70, gap = 6,
            ui.symbol{ name = "checkmark.circle", size = 20, color = t.accent },
            ui.text{ font = MONO, text = "Nothing left this week", size = 12, color = t.muted } }, 70)
    end
    p.space(L, "s-end", 6)
    p.chips(L, "btns", { p.chip("tui", "Open tui", false, function(c)
        p.request(c, "tui", "open")
        omniwm.run("shell trigger p2-frame close")
    end, "Focus reminders-tui in Ghostty, or start it") })
    return L
end

-- ---- calendar (denon's month grid with ISO weeks, year progress, weather, agenda) -----------
local function civil(y: number, m: number, d: number): number -- days since 1970-01-01
    y -= if m <= 2 then 1 else 0
    local era = (if y >= 0 then y else y - 399) // 400
    local yoe = y - era * 400
    local doy = (153 * (m + (if m > 2 then -3 else 9)) + 2) // 5 + d - 1
    return era * 146097 + yoe * 365 + yoe // 4 - yoe // 100 + doy - 719468
end

-- Jump the grid back to this month and select today (the agenda then lists all of today, done ones too).
function D.calendarToday(c)
    omniwm.run("calendar month today")
    omniwm.run("calendar day " .. os.date("%Y-%m-%d", c.data.seconds))
end

function D.clock(ctx)
    local L, f, now = p.list(), ctx.format.date, ctx.data.seconds
    local cal = ctx.data.calendar
    p.add(L, ui.text{ key = "dow", text = f(now, "EEEE") or "", size = 11, color = t.pink, weight = "semibold", w = W, h = 16 }, 16)
    p.add(L, ui.row{ key = "date", w = W, h = 32, gap = 6, center = false,
        ui.text{ text = f(now, "MMMM d") or "", size = 22, weight = "light", color = t.fg },
        ui.text{ text = f(now, "y") or "", size = 13, color = t.muted, dy = 6 }, ui.box{ grow = 1, h = 1 } }, 32)
    p.space(L, "s0", 6)
    local m = cal and cal.month
    if not cal or cal.access ~= "full" or not m then
        p.chips(L, "auth", { p.chip("authorize", "Allow calendar access", true, "calendar authorize") })
    else
        local function nav(key, sym, cmd)
            return ui.stack{ key = key, w = 22, h = 22, radius = 11, hover = t.soft, onClick = cmd, pressScale = 0.9,
                ui.symbol{ name = sym, size = 10, weight = "semibold", color = t.muted } }
        end
        local todayIso = os.date("%Y-%m-%d", now)
        local selected = cal.selectedDay or todayIso
        p.add(L, ui.row{ key = "month", w = W, h = 26, gap = 2,
            ui.text{ text = m.title, size = 12, weight = "semibold", color = t.fg, grow = 1, onClick = D.calendarToday,
                help = "Back to today" },
            if m.today == 0 or selected ~= todayIso then
                ui.stack{ key = "today", w = 48, h = 22, radius = 11, hover = t.soft, onClick = D.calendarToday,
                    pressScale = 0.9, help = "Back to today",
                    ui.text{ text = "Today", size = 10, weight = "semibold", color = t.pink } } else nil,
            nav("prev", "chevron.left", "calendar month previous"), nav("next", "chevron.right", "calendar month next") }, 26)
        local cw, ww = (W - 26) // 7, 26
        local head = { key = "wd", w = W, h = 20, ui.text{ text = "W", size = 9, color = t.muted, w = ww } }
        for _, wd in m.weekdays do
            head[#head + 1] = ui.stack{ w = cw, h = 20,
                ui.text{ text = string.upper(wd), size = 9, weight = "semibold", color = t.muted } }
        end
        p.add(L, ui.row(head), 20)
        local marked = {}
        for _, d in m.marked do marked[d] = true end
        local day = 1 - m.offset
        local r = 0
        while day <= m.days do
            r += 1
            -- ISO week of the row (taken from its Thursday), whatever weekday the locale starts on.
            local base = civil(m.year, m.month, 1) + day - 1
            local mon = base + 7 - ((base + 3) % 7) -- next Monday after the row starts…
            if mon - base >= 7 then mon -= 7 end     -- …or the start itself
            local thu = mon + 3
            local ty = tonumber(f(thu * 86400 + 43200, "y")) or m.year
            local row = { key = "w" .. r, w = W, h = 30,
                ui.text{ text = tostring((thu - civil(ty, 1, 1)) // 7 + 1), size = 9, color = t.muted, w = ww } }
            for c = 1, 7 do
                local d = day + c - 1
                local today = d == m.today
                local iso = string.format("%04d-%02d-%02d", m.year, m.month, d)
                local sel = iso == selected and not today
                local weekend = (base + c - 1 + 3) % 7 >= 5 -- Sat/Sun (1970-01-01 was a Thursday)
                row[#row + 1] = if d < 1 or d > m.days then ui.box{ w = cw, h = 28 } else
                    ui.stack{ key = "d" .. d, w = cw, h = 28, onClick = "calendar day " .. iso,
                        ui.box{ w = 26, h = 26, radius = 13, fill = if today then t.accent else 0, hover = if today then nil else t.soft,
                            border = if sel then t.accent else nil, borderWidth = if sel then 1.5 else nil },
                        ui.text{ text = tostring(d), size = 12, weight = if today then "bold" else "regular",
                            color = if today then t.ink elseif weekend then t.muted else t.fg },
                        if marked[d] and not today then ui.box{ w = 4, h = 4, radius = 2, fill = t.accent, dy = 10 } else nil }
            end
            p.add(L, ui.row(row), 30)
            day += 7
        end
    end
    -- Year progress, denon's thin bar.
    local doy, yr = tonumber(f(now, "D") or "1") or 1, tonumber(f(now, "y") or "2026") or 2026
    local len = if yr % 4 == 0 and (yr % 100 ~= 0 or yr % 400 == 0) then 366 else 365
    p.add(L, ui.row{ key = "year", w = W, h = 26, gap = 10,
        ui.text{ text = "Year", size = 10, color = t.muted },
        ui.progress{ grow = 1, h = 3, value = doy / len, color = t.fg },
        ui.text{ text = math.floor(doy / len * 100) .. "%", size = 10, color = t.muted } }, 26)
    local w = ctx.data.weather
    if w and w.access == "ok" then
        p.rule(L, "r-w")
        p.add(L, ui.row(p.kids({ key = "weather", w = W, h = 34, gap = 10, onClick = "weather open", help = w.place },
            ui.symbol{ name = w.symbol, size = 18, color = t.fg },
            ui.text{ text = string.format("%d°", math.floor(w.temp + 0.5)), size = 20, weight = "light", color = t.fg },
            ui.text{ text = w.condition, size = 11, color = t.muted, grow = 1, lines = 1, maxWidth = 150 },
            if w.high and w.low then ui.text{ text = string.format("%d° / %d°", math.floor(w.high + 0.5), math.floor(w.low + 0.5)),
                size = 11, color = t.muted } else nil)), 34)
    end
    if cal and cal.access == "full" then
        p.rule(L, "r-a")
        -- With a day selected the provider lists that whole day (past events included): dim the finished ones.
        local sel = cal.selectedDay
        local y, mo, d = string.match(sel or "", "^(%d+)-(%d+)-(%d+)$")
        if y then
            p.heading(L, "dayhead", if sel == os.date("%Y-%m-%d", now) then "TODAY"
                else string.upper(f(civil(tonumber(y), tonumber(mo), tonumber(d)) * 86400 + 43200, "EEEE, MMM d") or sel))
        end
        local dayname, n = nil, 0
        for i, ev in cal.events do
            if n >= 10 then break end -- ponytail: fixed cap, no scrolling agenda
            if not y and ev.day ~= dayname then
                dayname = ev.day
                p.heading(L, "day" .. i, string.upper(ev.day))
            end
            n += 1
            local done = ev["end"] <= now
            local date = os.date("%Y-%m-%d", ev.start)
            p.add(L, hit(ev.id, 28, function(c)
                p.request(c, "fantastical", date)
                omniwm.run("shell trigger p2-frame close")
            end, ev.calendar,
                ui.box{ w = 3, h = 16, radius = 1.5, fill = ev.color, opacity = if done then 0.4 else nil },
                ui.text{ text = ev.title, size = 12, color = if done then t.muted else t.fg, grow = 1, lines = 1, maxWidth = W - 90 },
                ui.text{ text = if ev.allDay then "all day" else ev.time, size = 10, color = t.muted }), 28)
        end
        if n == 0 then p.note(L, "free", if y then "No events" else "Nothing coming up") end
    end
    return L
end

-- ---- now playing ----------------------------------------------------------------------------
-- A portrait "booklet": the artwork fills the top of the card and melts into a tint taken from it
-- (shaders/p2-booklet.metal), with title, seek, transport and volume laid over the lower part.
local BW, BP = 288, 16 -- card width, inner padding
local CW = BW -- art is square, full card width
local INK, DIM, TRACK, HOV = "#ffffff", "#ffffffb3", "#ffffff40", "#ffffff22" -- always light: the card is always dark

function D.media(ctx)
    local L = p.list()
    L.w = BW
    local m = ctx.data.media
    if not m or m.title == "" then
        p.title(L, "title", "Nothing playing")
        return L
    end
    local elapsed = (m.elapsed or 0) + (if m.playing then (ctx.data.seconds - (m.sampledAt or ctx.data.seconds)) * (m.rate or 1) else 0)
    local IW = BW - 2 * BP
    local over = { key = "over", align = "topLeading", dx = BP, dy = CW - 76, w = IW, gap = 0, center = false }
    local oh = 0
    local function put(el, h) over[#over + 1] = el; oh += h end

    put(ui.column{ key = "meta", w = IW, h = 74, gap = 2, center = false,
        ui.text{ text = m.title, size = 17, weight = "semibold", color = INK, lines = 2, maxWidth = IW },
        ui.text{ text = m.artist, size = 12, color = INK, lines = 1, maxWidth = IW },
        ui.text{ text = m.album .. (if m.album ~= "" then " · " else "") .. m.app, size = 10, color = DIM, lines = 1, maxWidth = IW } }, 74)
    if m.duration and m.duration > 0 then
        local drag = ctx.state.seekDrag
        local shown = if drag then drag * m.duration else elapsed
        put(ui.column{ key = "seek", w = IW, h = 42, gap = 0, center = false,
            p.squiggle("seek", IW, shown / m.duration, { phase = if m.playing then -ctx.data.seconds * 0.5 else 0,
                color = INK, track = TRACK, help = "Drag to seek",
                onSet = function(c, f, final)
                    c.state.seekDrag = if final then nil else f
                    if final then omniwm.run("media seek " .. math.floor(f * m.duration)) end
                end }),
            ui.row{ w = IW, ui.text{ text = clock(shown), size = 10, color = DIM, grow = 1 },
                ui.text{ text = "-" .. clock(m.duration - shown), size = 10, color = DIM } } }, 42)
    end
    local function btn(key, symbol, cmd, on, size)
        return ui.stack{ key = key, w = 38, h = 38, radius = 19, fill = if on then INK else 0, hover = if on then nil else HOV,
            onClick = cmd, pressScale = 0.9, ui.symbol{ name = symbol, size = size or 15, weight = "semibold", color = if on then "#000000cc" else INK } }
    end
    put(ui.row{ key = "buttons", w = IW, h = 46, gap = 6,
        ui.box{ grow = 1, h = 1 },
        btn("shuffle", "shuffle", "media shuffle", m.shuffle == true, 12),
        btn("prev", "backward.fill", "media previous"),
        btn("toggle", if m.playing then "pause.fill" else "play.fill", "media toggle", true, 17),
        btn("next", "forward.fill", "media next"),
        btn("repeat", if m.repeatMode == "one" then "repeat.1" else "repeat", "media repeat", m.repeatMode ~= nil and m.repeatMode ~= "off", 12),
        ui.box{ grow = 1, h = 1 } }, 46)
    local vol = ctx.state.volDrag or (ctx.data.volume or 0)
    put(ui.row{ key = "volume", w = IW, h = 30, gap = 10,
        ui.symbol{ name = if ctx.data.muted then "speaker.slash.fill" else "speaker.fill", size = 11, color = DIM, w = 14,
            onClick = "volume mute", help = "Mute" },
        p.squiggle("vol", IW - 54, vol / 100, { color = if ctx.data.muted then DIM else INK, track = TRACK, help = "Drag: volume",
            onSet = function(c, f, final)
                local n = math.floor(f * 100 + 0.5)
                if n ~= c.state.volSent or final then omniwm.run("volume set " .. n); c.state.volSent = n end
                c.state.volDrag = if final then nil else n
            end }),
        ui.text{ text = if ctx.data.muted then "muted" else tostring(vol), size = 11, color = DIM, w = 30 } }, 30)
    over.h = oh

    local H = CW - 76 + oh + 12
    local bg = if m.artwork
        then ui.stack{ key = "art-" .. m.artwork, w = BW, h = H, radius = 16, align = "topLeading",
            effect = { source = "p2-booklet.metal", fps = 0, values = { CW / H, 0.6, 0.32 } },
            ui.image{ image = m.artwork, w = BW, h = CW, align = "topLeading" } }
        else ui.stack{ w = BW, h = H, radius = 16, fill = "#1c1c1e",
            ui.symbol{ name = "music.note", size = 64, color = "#ffffff26", dy = -(H - CW) / 2 } }
    p.add(L, ui.stack{ key = "booklet", w = BW, h = H, align = "topLeading", bg,
        ui.box{ key = "art-hit", align = "topLeading", w = BW, h = CW - 80, onClick = "media open", help = "Open " .. m.app },
        ui.column(over) }, H)
    return L
end

-- Apple apps that count as real audio sources (the rest of com.apple.* stays folded away).
local KEEP_APPLE = { ["com.apple.Music"] = true, ["com.apple.Safari"] = true, ["com.apple.FaceTime"] = true,
    ["com.apple.TV"] = true, ["com.apple.podcasts"] = true, ["com.apple.QuickTimePlayerX"] = true }

-- ---- sound ----------------------------------------------------------------------------------
function D.sound(ctx)
    local L = p.list()
    local vol, mic = ctx.data.volume or 0, ctx.data.microphone or {}
    p.title(L, "title", "Sound")
    p.slider(L, "volume", "Output", vol / 100, if ctx.data.muted then "muted" else vol .. "%", function(_, e)
        omniwm.run("volume set " .. math.floor((e.value or 0) * 100 + 0.5)) end)
    if mic.volume then
        p.slider(L, "mic", "Input", mic.volume / 100, if mic.muted then "muted" else mic.volume .. "%", function(_, e)
            omniwm.run("microphone set " .. math.floor((e.value or 0) * 100 + 0.5)) end)
    end
    if ctx.data.outputs and #ctx.data.outputs > 1 then
        p.heading(L, "outs", "OUTPUT DEVICE")
        for _, o in ctx.data.outputs do
            p.add(L, hit(o.id, 30, "volume output " .. o.id, nil,
                ui.symbol{ name = if o.default then "checkmark" else "speaker.wave.1", size = 11, w = 16,
                    color = if o.default then t.accent else t.muted },
                ui.text{ text = o.name, size = 12, color = t.fg, grow = 1, lines = 1, maxWidth = W - 40 }), 30)
        end
    end
    local aa = ctx.data.audioApps
    if aa and aa.access == "denied" then
        p.chips(L, "app-perm", { p.chip("app-perm", "Allow per-app volume", true, "volume permission") })
    elseif aa and #aa.apps > 0 then
        -- Folded: playing non-system apps, plus any you've changed (so you can undo it). Unfold for the rest.
        local all, shown = ctx.state.allApps, 0
        p.heading(L, "apps", "APPS")
        for _, a in aa.apps do
            local system = string.sub(a.id, 1, 10) == "com.apple." and not KEEP_APPLE[a.id]
            local changed = a.muted or a.volume < 100
            if all or changed or (a.playing and not system) then
                shown += 1
                p.slider(L, "app-" .. a.id, a.name, a.volume / 100, if a.muted then "muted" else math.floor(a.volume + 0.5) .. "%",
                    function(_, e) omniwm.run("volume app " .. a.id .. " set " .. math.floor((e.value or 0) * 100 + 0.5)) end,
                    ui.box{ key = "mute-" .. a.id, w = 18, h = 16, radius = 4, hover = t.soft, onClick = "volume app " .. a.id .. " mute",
                        help = if a.muted then "Unmute " .. a.name else "Mute " .. a.name,
                        ui.symbol{ name = if a.muted then "speaker.slash.fill" else "speaker.wave.2.fill", size = 11,
                            color = if a.muted then t.accent else t.muted } })
            end
        end
        local hidden = #aa.apps - shown
        if all or hidden > 0 then
            p.chips(L, "app-fold", { p.chip("app-fold", if all then "Show fewer" else "Show all (" .. hidden .. " more)", false,
                function(c) c.state.allApps = not c.state.allApps end) })
        end
    end
    p.chips(L, "btns", { p.chip("mute", if ctx.data.muted then "Unmute" else "Mute", ctx.data.muted == true, "volume mute"),
        p.chip("micmute", if mic.muted then "Unmute mic" else "Mute mic", mic.muted == true, "microphone mute") })
    return L
end

-- ---- network --------------------------------------------------------------------------------
local KIND = { headphones = "headphones", keyboard = "keyboard", mouse = "computermouse", gamepad = "gamecontroller",
    computer = "laptopcomputer", phone = "iphone", other = "dot.radiowaves.left.and.right" }
D.KIND = KIND

local function signal(rssi: number?): number
    return math.clamp(2 * ((rssi or -100) + 100), 0, 100) -- RSSI → rough quality %
end
D.signal = signal

local function wifiRequest(ctx, verb: string, arg: string)
    ctx.state.pending = { nonce = p.request(ctx, verb, arg),
        text = (if verb == "join" then "Joining " .. arg else "Turning Wi-Fi " .. arg) .. "…" }
end
D.wifiRequest = wifiRequest

function D.net(ctx)
    local L = p.list()
    local wifi, bt, vars = ctx.data.wifi, ctx.data.bluetooth, ctx.data.vars
    p.title(L, "title", "Network")
    p.heading(L, "h-wifi", "WI-FI")
    if not wifi then p.kv(L, "wifi-none", "Wi-Fi", "unavailable")
    elseif not wifi.power then p.kv(L, "wifi-off", "Wi-Fi", "off")
    elseif not wifi.connected then p.kv(L, "wifi-dis", "Wi-Fi", "not connected")
    else
        p.kv(L, "ssid", "Network", wifi.ssid or "hidden (needs Location)")
        p.meter(L, "signal", "Signal", signal(wifi.rssi) / 100, (wifi.rssi or 0) .. " dBm")
        p.kv(L, "band", "Band · channel", (wifi.band or "?") .. " · " .. tostring(wifi.channel or "?"))
    end
    local pend = ctx.state.pending
    if pend then
        local nonce, result = string.match(vars.p2Result or "", "^([^|]*)|(.*)$")
        p.note(L, "wifi-status", if nonce ~= pend.nonce then pend.text elseif result == "ok" then "Done" else result,
            if nonce == pend.nonce and result ~= "ok" then t.error else nil)
    end
    if wifi and wifi.power then
        -- Native list first (0.9.7+): joins saved/open networks directly, hands secured ones to Wi-Fi Settings.
        -- It stays empty without Location access, so fall back to the p2-sys scan (saved/open only).
        local wn = ctx.data.wifiNetworks
        local native = {}
        for _, n in (wn and wn.known) or {} do native[#native + 1] = n end
        for _, n in (wn and wn.other) or {} do native[#native + 1] = n end
        if wn and wn.joining then p.note(L, "wifi-joining", "Joining…") end
        if wn and wn.failure then p.note(L, "wifi-fail", wn.failure.message, t.error) end
        if #native > 0 then
            for i, n in native do
                if i > 10 then break end
                p.add(L, ui.row{ key = "net-" .. n.id, w = W, h = 28, gap = 8, radius = 8, hover = t.soft,
                    onClick = "wifi join " .. n.id,
                    help = if n.opensSettings then "Join " .. n.ssid .. " in Wi-Fi Settings" else "Join " .. n.ssid,
                    ui.symbol{ name = if n.secured then "lock.fill" else "wifi", size = 11, w = 16, color = t.fg },
                    ui.text{ text = n.ssid, size = 12, color = t.fg, grow = 1, lines = 1, maxWidth = W - 120 },
                    ui.text{ text = signal(n.rssi) .. "%" .. (if n.known then " · saved" else ""), size = 10, color = t.muted } }, 28)
            end
        else
        local list = p.jsonvar(ctx, "wifiNets")
        if not list then p.note(L, "nets-none", "Scanning… (needs the p2-sys helper)") else
            for i, n in list do
                if i > 8 then break end
                local current = wifi.connected and wifi.ssid == n.n
                local joinable = (n.known or n.open) and not current
                p.add(L, ui.row{ key = "net-" .. n.n, w = W, h = 28, gap = 8, radius = 8, hover = if joinable then t.soft else nil,
                    onClick = if joinable then function(c) wifiRequest(c, "join", n.n) end else "wifi settings",
                    help = if current then "Connected" elseif joinable then "Join " .. n.n
                        else "Not saved: opens Wi-Fi settings (allow Location for one-click join)",
                    ui.symbol{ name = if current then "checkmark" elseif n.open then "wifi" else "lock.fill", size = 11, w = 16,
                        color = if current then t.accent elseif joinable then t.fg else t.muted },
                    ui.text{ text = n.n, size = 12, color = if joinable or current then t.fg else t.muted, grow = 1, lines = 1, maxWidth = W - 120 },
                    ui.text{ text = n.band .. (if n.known then " · saved" else ""), size = 10, color = t.muted } }, 28)
            end
        end
        end
    end
    local wb = { p.chip("wifi-power", if wifi and wifi.power then "Turn Wi-Fi off" else "Turn Wi-Fi on", false,
            function(c) wifiRequest(c, "power", if c.data.wifi and c.data.wifi.power then "off" else "on") end),
        p.chip("wifi-settings", "Wi-Fi settings", false, "wifi settings") }
    if wifi and wifi.location ~= "authorized" then wb[#wb + 1] = p.chip("wifi-auth", "Allow Location", true, "wifi authorize") end
    p.chips(L, "wifi-btns", wb)
    p.heading(L, "h-bt", "BLUETOOTH")
    if not bt or bt.access ~= "granted" then
        p.chips(L, "bt-auth", { p.chip("bt-auth", "Allow Bluetooth access", true,
            if bt and bt.access == "notDetermined" then "bluetooth authorize" else "bluetooth settings") })
    elseif not bt.power then p.kv(L, "bt-off", "Bluetooth", "off")
    else
        for _, d in bt.devices do
            local batt = {}
            if d.left then batt[#batt + 1] = "L " .. d.left .. "%" end
            if d.right then batt[#batt + 1] = "R " .. d.right .. "%" end
            if d.case then batt[#batt + 1] = "case " .. d.case .. "%" end
            if #batt == 0 and d.battery then batt[1] = d.battery .. "%" end
            p.add(L, ui.row{ key = d.id, w = W, h = 28, gap = 8, radius = 8, hover = t.soft,
                onClick = (if d.connected then "bluetooth disconnect " else "bluetooth connect ") .. d.id,
                help = (if d.connected then "Disconnect " else "Connect ") .. d.name,
                ui.symbol{ name = KIND[d.kind] or "dot.radiowaves.left.and.right", size = 12, w = 18,
                    color = if d.connected then t.accent else t.muted },
                ui.text{ text = d.name, size = 12, color = if d.connected then t.fg else t.muted, grow = 1, lines = 1, maxWidth = W - 140 },
                ui.text{ text = if d.connected then table.concat(batt, " · ") else "not connected", size = 10, color = t.muted } }, 28)
        end
    end
    p.chips(L, "bt-btns", { p.chip("bt-settings", "Bluetooth settings", false, "bluetooth settings") })
    return L
end

-- ---- system ---------------------------------------------------------------------------------
-- History is sampled by the frame every 2s (see p2-frame render), so the charts fill in over ~3 min.
-- Busiest processes under a chart: name · value rows from the p2-sys helper's `top` var (top.py).
local PH = 40
local function procs(key, w, list)
    local c = { key = key, w = w, h = PH, gap = 1, center = false }
    for i, r in list or {} do
        c[i] = ui.row{ key = key .. i, w = w, h = 12,
            ui.text{ text = r[1], size = 9, color = t.muted, lines = 1, maxWidth = w - 44, grow = 1 },
            ui.text{ text = r[2], size = 9, color = t.fg } }
    end
    return ui.column(c)
end

local function card(key, w, h, label, value, sub, chart, list)
    return ui.column(p.kids({ key = key, w = w, h = h, pad = 10, gap = 2, radius = 12, fill = t.soft, center = false },
        ui.row{ w = w - 20, ui.text{ text = label, size = 10, weight = "semibold", color = t.muted, grow = 1 },
            if sub then ui.text{ text = sub, size = 10, color = t.muted } else ui.box{ w = 1, h = 1 } },
        ui.text{ text = value, size = 22, weight = "light", color = t.fg },
        chart, if list then procs(key .. "-p", w - 20, list) else nil))
end

-- Ring gauge with a number in the middle (disk, battery).
local function gauge(key, frac, text, color)
    local s, r = 44, 19
    return ui.stack{ key = key, w = s, h = s,
        ui.path{ w = s, h = s, d = string.format("M%g %gA%g %g 0 1 1 %g %gA%g %g 0 1 1 %g %g", s / 2, s / 2 - r, r, r, s / 2, s / 2 + r, r, r, s / 2, s / 2 - r),
            border = t.hair, borderWidth = 4 },
        if frac > 0 then ui.path{ w = s, h = s, d = p.arc(s, r, frac), border = color or t.accent, borderWidth = 4 } else nil,
        ui.text{ text = text, size = 10, weight = "semibold", color = t.fg } }
end

function D.stats(ctx)
    local L, d, fmt = p.list(), ctx.data, ctx.format
    local th, sys, nh, pw = d.thermal or {}, d.system, d.networkHistory, d.power
    local hist = ctx.state.hist or {}
    local function last(k, dflt) local h = hist[k]; return if h and #h > 0 then h[#h] else dflt end
    local tp = if d.vars.top then json.decode(d.vars.top) else {}
    local CW, CH = (W - 8) / 2, 104 + PH + 2
    local cw = CW - 20
    p.title(L, "title", "System", ui.text{ text = (sys and sys.host.chip or "") .. (if sys then string.format(" · up %dd %dh",
        sys.uptime // 86400, sys.uptime % 86400 // 3600) else ""), size = 10, color = t.muted })
    p.add(L, ui.row{ key = "r1", w = W, h = CH, gap = 8, center = false,
        card("cpu", CW, CH, "CPU", string.format("%d%%", math.floor(d.cpu or 0)), if th.cpu then string.format("%d°", th.cpu) else nil,
            p.area("cpu-a", cw, 34, hist.cpu or {}, 100, "accent"), tp.cpu or {}),
        card("gpu", CW, CH, "GPU", string.format("%d%%", math.floor(d.gpu or 0)), if th.gpu then string.format("%d°", th.gpu) else nil,
            p.area("gpu-a", cw, 34, hist.gpu or {}, 100, "foreground"), tp.gpu or {}) }, CH)
    p.space(L, "s1", 8)
    local m = sys and sys.memory
    p.add(L, ui.row{ key = "r2", w = W, h = CH, gap = 8, center = false,
        card("mem", CW, CH, "MEMORY", string.format("%d%%", math.floor(last("mem", 0) + 0.5)),
            if m then fmt.bytes(m.used) .. (if m.pressure and m.pressure ~= "normal" then " · " .. m.pressure else "") else nil,
            p.area("mem-a", cw, 34, hist.mem or {}, 100, if m and m.pressure == "critical" then "error" else "accent"), tp.mem or {}),
        card("tmp", CW, CH, "TEMPERATURE", string.format("%d°", math.floor(th.cpu or 0)), "CPU",
            p.area("tmp-a", cw, 34, hist.tmp or {}, 110, if (th.cpu or 0) >= 90 then "error" else "foreground")) }, CH)
    p.space(L, "s2", 8)
    -- Network: down (accent) and up (foreground) on one shared scale.
    local down, up = hist.down or {}, hist.up or {}
    local top = 1
    for _, v in down do top = math.max(top, v) end
    for _, v in up do top = math.max(top, v) end
    local NH = 112 + PH + 4
    p.add(L, ui.column{ key = "net", w = W, h = NH, pad = 10, gap = 4, radius = 12, fill = t.soft, center = false,
        ui.row{ w = W - 20, gap = 10,
            ui.text{ text = "NETWORK", size = 10, weight = "semibold", color = t.muted, grow = 1 },
            ui.box{ w = 7, h = 7, radius = 3.5, fill = t.accent },
            ui.text{ text = "↓ " .. p.rate(d.network and d.network.down) .. "/s", size = 11, color = t.fg },
            ui.box{ w = 7, h = 7, radius = 3.5, fill = t.fg },
            ui.text{ text = "↑ " .. p.rate(d.network and d.network.up) .. "/s", size = 11, color = t.fg } },
        ui.stack{ w = W - 20, h = 54, align = "topLeading",
            p.area("down-a", W - 20, 54, down, top, "accent"), p.area("up-a", W - 20, 54, up, top, "foreground", false) },
        ui.row{ w = W - 20,
            ui.text{ text = "peak " .. p.rate(top) .. "/s", size = 9, color = t.muted, grow = 1 },
            ui.text{ text = if nh then "since boot " .. fmt.bytes(nh.received, "file") .. " ↓ · " .. fmt.bytes(nh.sent, "file") .. " ↑" else "",
                size = 9, color = t.muted } },
        procs("net-p", W - 20, tp.net) }, NH)
    p.space(L, "s3", 8)
    -- Disk + battery gauges.
    local disk = sys and sys.disk
    local bat = d.battery or 0
    p.add(L, ui.row(p.kids({ key = "gauges", w = W, h = 64, gap = 8, center = false },
        if disk then ui.row{ key = "disk", w = CW, h = 64, pad = 10, gap = 10, radius = 12, fill = t.soft,
            gauge("dg", disk.used / disk.total, string.format("%d%%", math.floor(disk.used / disk.total * 100))),
            ui.column{ gap = 2, center = false, ui.text{ text = "DISK", size = 10, weight = "semibold", color = t.muted },
                ui.text{ text = fmt.bytes(disk.total - disk.used, "file") .. " free", size = 11, color = t.fg } } } else nil,
        ui.row{ key = "bat", w = CW, h = 64, pad = 10, gap = 10, radius = 12, fill = t.soft, onClick = "battery settings",
            gauge("bg", bat / 100, bat .. "%", if bat <= 20 and not d.charging then t.error else t.accent),
            ui.column{ gap = 2, center = false, ui.text{ text = "BATTERY", size = 10, weight = "semibold", color = t.muted },
                ui.text{ text = if pw and pw.watts then string.format("%.1f W", math.abs(pw.watts)) else (if d.charging then "charging" else "—"),
                    size = 11, color = t.fg },
                ui.text{ text = if pw and pw.cycles then pw.cycles .. " cycles" .. (if pw.health then " · " .. pw.health .. "%" else "") else "",
                    size = 9, color = t.muted } } })), 64)
    p.space(L, "s4", 8)
    p.chips(L, "am", { p.chip("am", "Activity Monitor", false, "notifications open com.apple.ActivityMonitor"),
        ui.text{ text = if sys then sys.host.os else "", size = 9, color = t.muted } })
    return L
end

-- ---- studio (the look: palette, opacity, rail width, blur) ---------------------------------
local function settle(ctx, verb: string, arg: string)
    if ctx.state.timer then ctx.state.timer:cancel() end
    ctx.state.timer = omniwm.after(0.4, function() p.request(ctx, verb, arg) end)
end

function D.studio(ctx)
    local L = p.list()
    local style = (ctx.data.bar and ctx.data.bar.style) or {}
    local theme = omniwm.store.get("theme") or "koda-dark"
    local alpha = ctx.state.alpha or style.opacity or 1
    local width = ctx.state.width or style.height or 36
    local blur = ctx.data.vars.p2Blur == "1"
    p.title(L, "title", "Studio")
    p.heading(L, "h-theme", "PALETTE")
    local rows = {}
    for i, name in p.THEMES do
        local c = p.chip(name, (string.gsub(name, "^koda%-", "")), theme == name, function(c)
            omniwm.store.set("theme", name)
            p.request(c, "theme", name)
        end)
        local r = math.ceil(i / 3)
        rows[r] = rows[r] or {}
        table.insert(rows[r], c)
    end
    for r, row in rows do p.chips(L, "themes" .. r, row) end
    p.heading(L, "h-glass", "GLASS")
    p.slider(L, "alpha", "Opacity", (alpha - 0.2) / 0.8, math.floor(alpha * 100 + 0.5) .. "%", function(c, e)
        c.state.alpha = math.floor((0.2 + (e.value or 0) * 0.8) * 50 + 0.5) / 50
        settle(c, "alpha", string.format("%.2f", c.state.alpha))
    end)
    p.slider(L, "width", "Rail width", (width - 20) / 36, width .. "pt", function(c, e)
        c.state.width = math.floor(20 + (e.value or 0) * 36 + 0.5)
        settle(c, "width", tostring(c.state.width))
    end)
    p.chips(L, "blur", { p.chip("blur-off", "Palette colour", not blur, function(c) p.request(c, "blur", "off") end),
        p.chip("blur-on", "System blur", blur, function(c) p.request(c, "blur", "on") end) })
    if ctx.data.vars.p2Blur == nil then p.note(L, "nohelper", "Needs the p2-sys helper (approve it in OmniWM settings)", t.error) end
    return L
end

return D
