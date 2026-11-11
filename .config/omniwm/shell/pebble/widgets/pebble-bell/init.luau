-- Notification count; popout lists them. Notification Center keeps some items native dismissal can't
-- remove, so "Dismiss all" also stores a cutoff and everything delivered before it is hidden.
local p = require("../lib/pebble")
local t = p.t

local function notes(ctx)
    local cut = omniwm.store.get("clearedAt") or 0
    local out = {}
    for _, item in (ctx.data.notifications and ctx.data.notifications.items) or {} do
        if (item.date or 0) > cut then out[#out + 1] = item end
    end
    return out
end

local function ago(now: number, at: number?): string
    local m = math.floor((now - (at or now)) / 60 + 0.5)
    return if m < 1 then "now" elseif m < 60 then m .. "m" elseif m < 1440 then math.floor(m / 60 + 0.5) .. "h"
        else math.floor(m / 1440 + 0.5) .. "d"
end

function render(ctx)
    local z = p.zoom(ctx)
    local n = ctx.data.notifications
    local count = #notes(ctx)
    local denied = n and n.state == "accessDenied"
    return ui.column{ gap = 0,
        ui.stack{ key = "bell", w = 24 * z, h = 24 * z, radius = 12 * z,
            fill = if count > 0 then t.accent else t.well, shadow = if count > 0 then "#00000073" else nil, shadowRadius = 4,
            onClick = if denied then "notifications settings" else ui.popout, pressScale = 0.9,
            help = if denied then "No Full Disk Access for OmniWM (click to open settings)" else count .. " notifications",
            p.label(z, if denied then "!" elseif count > 99 then "99+" else tostring(count), 10, if count > 0 then t.ink else t.muted) },
    }
end

function popout(ctx)
    local n = ctx.data.notifications or {}
    local names = {}
    for _, app in n.apps or {} do names[app.bundle] = app.name end
    local items, rows = notes(ctx), {}
    if #items > 0 then
        rows[1] = ui.row{ key = "bar", w = p.W - 12, pad = 2, ui.box{ grow = 1, h = 1 },
            p.chip("dismiss-all", if n.dismissAll and n.dismissAll.active then "Dismissing…" else "Dismiss all", false, function(c)
                omniwm.run("notifications dismiss-all")
                omniwm.store.set("clearedAt", c.data.seconds)
            end) }
    end
    local tw = p.W - 56
    for i, item in items do
        if i > 30 then break end
        rows[#rows + 1] = ui.row{ key = item.id, w = p.W - 12, pad = 8, gap = 8, radius = 9, hover = t.well, center = false,
            onClick = "notifications open " .. item.bundle,
            onRightClick = "notifications dismiss " .. item.bundle .. " " .. item.id, help = "Click: open · right-click: dismiss",
            ui.icon{ app = item.bundle, placeholder = "app", w = 20, h = 20 },
            ui.column(p.kids({ grow = 1, gap = 2, center = false },
                ui.row{ w = tw,
                    ui.text{ text = names[item.bundle] or string.match(item.bundle, "[^.]+$") or item.bundle, size = 10, color = t.muted, grow = 1 },
                    ui.text{ text = ago(ctx.data.seconds, item.date), size = 10, color = t.muted } },
                if item.title ~= "" then ui.text{ text = item.title .. (if item.subtitle ~= "" then " · " .. item.subtitle else ""),
                    size = 12, weight = "semibold", color = t.fg, lines = 1, maxWidth = tw } else nil,
                if item.body ~= "" then ui.text{ text = item.body, size = 12, color = t.muted, lines = 2, maxWidth = tw } else nil)),
        }
    end
    if #rows == 0 then
        rows[1] = ui.text{ key = "empty", text = if n.state == "loading" then "Loading…" else "No notifications", size = 12, color = t.muted, pad = 10 }
    end
    return p.panel(rows, if #rows > 7 then 560 else nil)
end

-- `omniwmctl shell trigger pebble-bell clear` = "Dismiss all" from the keyboard.
-- `refresh` is sent by pebble-sys/provider.sh when Notification Center's database changes.
function trigger(ctx, event)
    if event.name == "refresh" then omniwm.run("notifications refresh") end
    if event.name == "clear" then
        omniwm.run("notifications dismiss-all")
        omniwm.store.set("clearedAt", ctx.data.seconds)
    end
end
