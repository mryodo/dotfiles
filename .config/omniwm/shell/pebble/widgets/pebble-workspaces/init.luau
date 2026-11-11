-- Workspaces of this display: raised pebble = active. Scroll to switch, drop windows onto one,
-- right-click for OmniWM's workspace menu. Hover a pebble: popout card with its apps.
local p = require("../lib/pebble")
local t = p.t

-- SF Symbol per workspace name; unnamed (numbered) workspaces show their name.
local ICONS = { web = "globe", nvim = "chevron.left.forwardslash.chevron.right", mail = "envelope.fill",
    media = "music.note", todo = "checklist" }
local CW = 220 -- hover card width

local function glyph(name: string, size: number, color)
    return if ICONS[name] then ui.symbol{ name = ICONS[name], size = size, weight = "semibold", color = color }
        else ui.text{ text = string.sub(name, 1, 2), size = size, weight = "semibold", color = color }
end

-- Hover card: only a toggle exists, so track open state in the store (shared with the card,
-- which runs separately). "hot" = pointer on a pebble or the card; close once it stays cold.
omniwm.store.set("open", false) -- the store outlives reloads; the card doesn't
local function setOpen(want: boolean)
    if (omniwm.store.get("open") == true) ~= want then
        omniwm.store.set("open", want)
        omniwm.run("shell toggle pebble-workspaces") -- ui.popout() is a no-op outside clicks
    end
end
local function hover(_, e, id: string?)
    if e.phase == "began" then
        omniwm.store.set("hot", true)
        if id then omniwm.store.set("ws", id) end
        setOpen(true)
    elseif e.phase == "ended" then
        omniwm.store.set("hot", false)
        omniwm.after(0.4, function() if not omniwm.store.get("hot") then setOpen(false) end end)
    end
end

function render(ctx)
    local z = p.zoom(ctx)
    local col = p.groove(z, { key = "workspaces",
        onScroll = function(c, e) p.wheel(c, "wheel", e, "switch-workspace prev", "switch-workspace next") end })
    for _, ws in (ctx.data.bar and ctx.data.bar.workspaces) or {} do
        if #ws.windows > 0 or ws.focused then
            local color = if ws.focused then t.ink elseif #ws.windows > 0 then t.fg else t.muted
            col[#col + 1] = ui.stack{ key = ws.id, w = 20 * z, h = (if ws.focused then 28 else 20) * z, radius = 10 * z,
                fill = if ws.focused then t.accent else 0, hover = if ws.focused then nil else t.well,
                shadow = if ws.focused then "#00000073" else nil, shadowRadius = 4, animate = "spring",
                onClick = "switch-workspace " .. ws.id, target = "workspace " .. ws.id, menu = true, drop = true,
                popout = true, hoverDelay = 0.3, hoverGrace = 0.15, onHover = function(c, e) hover(c, e, ws.id) end,
                glyph(ws.name, 11 * z, color) }
            -- Focused workspace: its apps as icons under the pebble (click focuses, right-click = window menu).
            if ws.focused then
                for _, item in ws.windows do
                    col[#col + 1] = ui.stack{ key = item.id, w = 20 * z, h = 20 * z, radius = 5 * z,
                        hover = t.well, hoverScale = 1.1, target = "window " .. item.id, menu = true, preview = true,
                        help = item.name .. (if item.count > 1 then " ×" .. item.count else ""),
                        ui.icon{ window = item.id, w = 16 * z, h = 16 * z, placeholder = "app.dashed",
                            opacity = if item.focused then 1 else 0.7 } }
                end
            end
        end
    end
    return col
end

function popout(ctx)
    local id, ws = omniwm.store.get("ws"), nil
    for _, w in (ctx.data.bar and ctx.data.bar.workspaces) or {} do
        if w.id == id then ws = w end
    end
    if not ws then return p.panel({}, nil, CW) end
    local n = 0
    for _, item in ws.windows do n += item.count end
    local rows = {
        ui.row{ key = "head", w = CW - 12, pad = 4, gap = 8,
            ui.stack{ w = 20, h = 20, radius = 10, fill = if ws.focused then t.accent else t.well,
                glyph(ws.name, 10, if ws.focused then t.ink else t.fg) },
            ui.text{ text = "Workspace " .. ws.name, size = 12, weight = "semibold", color = t.fg, grow = 1 },
            ui.text{ text = if n == 1 then "1 window" else n .. " windows", size = 10, color = t.muted } },
    }
    if #ws.windows == 0 then
        rows[#rows + 1] = ui.text{ key = "empty", text = "No windows", size = 11, color = t.muted, pad = 6 }
    end
    for _, item in ws.windows do
        rows[#rows + 1] = ui.row(p.kids({ key = item.id, w = CW - 12, pad = 5, gap = 8, radius = 9,
            fill = if item.focused then t.well else nil, hover = t.well, pressScale = 0.97,
            onClick = "window focus " .. item.id, target = "window " .. item.id, menu = true },
            ui.icon{ window = item.id, w = 18, h = 18, placeholder = "app.dashed" },
            ui.text{ text = item.name, size = 12, color = if item.focused then t.fg else t.muted,
                weight = if item.focused then "semibold" else "regular", grow = 1, lines = 1, maxWidth = CW - 90 },
            if item.floating then ui.symbol{ name = "macwindow.on.rectangle", size = 10, color = t.muted } else nil,
            if item.count > 1 then p.chip("n", "×" .. item.count, false) else nil))
    end
    -- Pointer inside the card keeps it open; outside clicks close it (keep our flag in sync).
    return ui.stack{ onHover = function(c, e) hover(c, e) end,
        onOutsidePress = function() omniwm.store.set("open", false) end, p.panel(rows, nil, CW) }
end
