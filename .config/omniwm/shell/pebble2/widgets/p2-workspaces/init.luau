-- Denon's workspace groove: occupied workspaces are dots, the active one a raised accent pill.
-- Scroll to switch, drop windows onto one, right-click for OmniWM's workspace menu.
-- The active pill shows its apps underneath; hover any workspace for a card with its windows.
local p = require("../lib/p2")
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
-- which runs separately). "hot" = pointer on a workspace or the card; close once it stays cold.
omniwm.store.set("open", false) -- the store outlives reloads; the card doesn't
local function setOpen(want: boolean)
    if (omniwm.store.get("open") == true) ~= want then
        omniwm.store.set("open", want)
        omniwm.run("shell toggle p2-workspaces") -- ui.popout() is a no-op outside clicks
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
    local col = p.groove(z, { key = "workspaces", pad = 4 * z, gap = 3 * z,
        onScroll = function(c, e) p.wheel(c, "wheel", e, "switch-workspace prev", "switch-workspace next") end })
    for _, ws in (ctx.data.bar and ctx.data.bar.workspaces) or {} do
        if #ws.windows > 0 or ws.focused then
            local common = { key = ws.id, onClick = "switch-workspace " .. ws.id, target = "workspace " .. ws.id, menu = true,
                drop = true, popout = true, hoverDelay = 0.3, hoverGrace = 0.15, animate = "spring",
                onHover = function(c, e) hover(c, e, ws.id) end, help = ws.name }
            if ws.focused then
                common.w, common.h, common.radius, common.fill = 18 * z, 30 * z, 9 * z, t.accent
                common.shadow, common.shadowRadius = "#00000073", 4
                common[1] = glyph(ws.name, 10 * z, t.ink)
            else
                common.w, common.h, common.radius, common.hover = 18 * z, 12 * z, 6 * z, t.soft
                common[1] = ui.box{ w = 5 * z, h = 5 * z, radius = 2.5 * z, fill = t.fg, opacity = 0.75 }
            end
            col[#col + 1] = ui.stack(common)
            if ws.focused then
                for _, item in ws.windows do
                    col[#col + 1] = ui.stack{ key = item.id, w = 18 * z, h = 18 * z, radius = 5 * z,
                        hover = t.soft, hoverScale = 1.1, target = "window " .. item.id, menu = true, preview = true,
                        help = item.name .. (if item.count > 1 then " ×" .. item.count else ""),
                        ui.icon{ window = item.id, w = 15 * z, h = 15 * z, placeholder = "app.dashed",
                            opacity = if item.focused then 1 else 0.6 } }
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
    local rows = { w = CW, pad = 8, gap = 2, center = false, radius = 16, fill = t.panel, material = "clear",
        border = t.border, borderWidth = 1, shadow = "#00000066", shadowRadius = 12 }
    if ws then
        local n = 0
        for _, item in ws.windows do n += item.count end
        rows[#rows + 1] = ui.row{ key = "head", w = CW - 16, pad = 4, gap = 8,
            ui.stack{ w = 20, h = 20, radius = 10, fill = if ws.focused then t.accent else t.well,
                glyph(ws.name, 10, if ws.focused then t.ink else t.fg) },
            ui.text{ text = "Workspace " .. ws.name, size = 12, weight = "semibold", color = t.fg, grow = 1 },
            ui.text{ text = if n == 1 then "1 window" else n .. " windows", size = 10, color = t.muted } }
        if #ws.windows == 0 then
            rows[#rows + 1] = ui.text{ key = "empty", text = "No windows", size = 11, color = t.muted, pad = 6 }
        end
        for _, item in ws.windows do
            rows[#rows + 1] = ui.row(p.kids({ key = item.id, w = CW - 16, pad = 5, gap = 8, radius = 9,
                fill = if item.focused then t.soft else nil, hover = t.soft, pressScale = 0.97,
                onClick = "window focus " .. item.id, target = "window " .. item.id, menu = true },
                ui.icon{ window = item.id, w = 18, h = 18, placeholder = "app.dashed" },
                ui.text{ text = item.name, size = 12, color = if item.focused then t.fg else t.muted,
                    weight = if item.focused then "semibold" else "regular", grow = 1, lines = 1, maxWidth = CW - 90 },
                if item.floating then ui.symbol{ name = "macwindow.on.rectangle", size = 10, color = t.muted } else nil,
                if item.count > 1 then p.chip("n", "×" .. item.count, false) else nil))
        end
    end
    -- Pointer inside the card keeps it open; outside clicks close it (keep our flag in sync).
    return ui.stack{ onHover = function(c, e) hover(c, e) end,
        onOutsidePress = function() omniwm.store.set("open", false) end, ui.column(rows) }
end
