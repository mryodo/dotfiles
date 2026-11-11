-- The frame around the windows: right edge + the rounded hole's corners, painted like the bar:
-- palette "background" at the bar's opacity, or (blur on, see pebble-sys) the bar's system blur + tint.
-- Click-through except the battery ring: macOS keeps the bar out of the notch band at the top, so the
-- ring lives there instead of leaving that corner of the rail empty. The rail itself is the OmniWM bar.
local p = require("../lib/pebble")
local FRAME, HOLE_R = 6, 22

function render(ctx)
    local island = ctx.data.island
    if not island then return ui.box{ w = 0, h = 0 } end
    local W, H = island.size.w, island.size.h
    local style = ctx.data.bar and ctx.data.bar.style
    local x, r = (style and style.height) or 36, HOLE_R
    local w = W - x - FRAME
    local holeD = string.format("M%g 0A%g %g 0 0 0 %g %gV%gA%g %g 0 0 0 %g %gH%gA%g %g 0 0 0 %g %gV%gA%g %g 0 0 0 %g 0Z",
        x + r, r, r, x, r, H - r, r, r, x + r, H, x + w - r, r, r, x + w, H - r, r, r, r, x + w - r)
    -- The bar starts below the menu-bar band; the frame also covers the rail's corner above it.
    local d = string.format("M%g 0H%gV%gH%gZ M0 0H%gV%gH0Z ", x, W, H, x, x, island.menuBar) .. holeD
    local a = math.clamp((style and style.opacity) or 1, 0, 1)
    local blur = ctx.data.vars.pebbleBlur == "1"
    -- Same tint as WorkspaceBarSurfaceFill's material mode: white·a in dark, black·a/2 in light.
    local fill = if not blur then string.format("background/%.2f", a)
        elseif ctx.data.appearance == "light" then string.format("#000000%02x", math.floor(a * 0.5 * 255 + 0.5))
        else string.format("#ffffff%02x", math.floor(a * 255 + 0.5))
    local root = { key = "root", w = W, h = H }
    if blur then
        root[1] = ui.stack{ key = "blur", decorative = true, align = "topLeading", w = W, h = H, material = "ultraThin",
            ui.path{ mask = true, w = W, h = H, evenOdd = true, d = d } }
    end
    root[#root + 1] = ui.path{ key = "frame", decorative = true, align = "topLeading", w = W, h = H, evenOdd = true, fill = fill, d = d }
    return ui.stack(p.kids(root,
        ui.stack{ key = "battery", align = "topLeading", w = x, h = island.menuBar, p.battery(ctx, math.min(1, x / 36)) },
        ui.path{ key = "lip", decorative = true, align = "topLeading", w = W, h = H, d = holeD, border = "#00000059", borderWidth = 1 }))
end

-- OmniWM doesn't pick up new Notification Center items by itself (new Slack messages stayed missing
-- until a manual refresh). pebble-sys/provider.sh refreshes on every database change; this slow poll
-- is the fallback for when that helper isn't running.
local function poll(ctx)
    omniwm.run("notifications refresh")
    ctx.state.poll = omniwm.after(60, function() poll(ctx) end)
end

function trigger(ctx, event)
    if event.name == "reloaded" and not ctx.state.poll then poll(ctx) end
end
