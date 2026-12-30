-- Notification count as a rail coin (denon's numbered gauge); click = notifications drawer,
-- right-click = clear all. Sits right under the This Week coin.
local p = require("../lib/p2")
local d = require("../lib/drawers")
local t = p.t

function render(ctx)
    local z = p.zoom(ctx)
    local n = ctx.data.notifications
    local count = #d.notes(ctx)
    local denied = n and n.state == "accessDenied"
    -- A tiny bell over the count marks this coin apart from the This Week square above it.
    return p.ring(z, { key = "bell", value = if count > 0 then 1 else 0, symbol = if count == 0 and not denied then "bell" else nil,
        icon = if count > 0 or denied then "bell.fill" else nil,
        symbolSize = 10, text = if denied then "!" elseif count > 99 then "99+" else tostring(count),
        ink = if count > 0 then t.fg else t.muted,
        onClick = if denied then "notifications settings" else p.drawer("bell"),
        onRightClick = function(c) d.clearAll(c) end,
        help = if denied then "No Full Disk Access for OmniWM (click to open settings)"
            else count .. " notifications (click: list · right-click: hide all)" })
end

-- `omniwmctl shell trigger p2-bell clear` = "Clear all" from the keyboard.
-- `refresh` comes from p2-sys when Notification Center's database changes; `cleared` from the drawer.
function trigger(ctx, event)
    if event.name == "refresh" then omniwm.run("notifications refresh") end
    if event.name == "clear" then d.clearAll(ctx) end
    if event.name == "cleared" then d.onCleared(ctx, event.value) end
    if event.name == "hidden" and event.value then d.onHidden(event.value) end
end
