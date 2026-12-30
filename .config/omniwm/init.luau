--!strict
-- OmniWM 0.9 script layer. Settings values live in settings.luau.
local wm = omniwm
local HYPER = "Control+Option+Shift+Command+"

-- Shell profiles can't be switched from Luau, so this wraps the script (also on Ctrl+Opt+B via skhd).
wm.command("Toggle Pebble Rail", function()
    wm.launch({ "/Users/mryodo/.config/omniwm/pebble-toggle.sh" })
end)

-- Floating windows: resize/place with Hyper. Tiled windows are left alone.
-- f(frame, area) returns the new frame fields; frames use bottom-left origin (AppKit).
local function floating(chord: string, f: (any, any) -> { [string]: number })
    wm.keymap.set(HYPER .. chord, function(ctx: ConfigContext)
        local windows, monitors = ctx.workspaceWindows, ctx.monitors
        if not windows or not monitors then return end
        for _, w in windows do
            if w.id == ctx.windowId and w.floating and w.frame then
                for _, m in monitors do
                    if m.id == w.monitor and m.workingFrame then
                        wm.dispatch("window", "set-floating-frame", w.id, f(w.frame, m.workingFrame))
                    end
                end
            end
        end
    end, { reads = { "workspaceWindows", "monitors", "frames" } })
end

-- scale width by kx and height by ky, keeping the centre
local function scale(kx: number, ky: number?)
    return function(fr, _area)
        local w, h = fr.width * kx, fr.height * (ky or kx)
        return { x = fr.x - (w - fr.width) / 2, y = fr.y - (h - fr.height) / 2, width = w, height = h }
    end
end

-- left, top, width, height as fractions of the tiling area, measured from its top-left
local function region(l: number, t: number, w: number, h: number)
    return function(_fr, a)
        return { x = a.x + l * a.width, y = a.y + (1 - t - h) * a.height, width = w * a.width, height = h * a.height }
    end
end

floating("Equal", scale(1.1))                    -- grow 10% around the centre
floating("Minus", scale(1 / 1.1))                -- shrink
floating("Right Arrow", scale(1.1, 1))           -- wider
floating("Left Arrow", scale(1 / 1.1, 1))        -- narrower
floating("Up Arrow", scale(1, 1.1))              -- taller
floating("Down Arrow", scale(1, 1 / 1.1))        -- shorter
floating("C", function(fr, a)                    -- centre, keep size
    return { x = a.x + (a.width - fr.width) / 2, y = a.y + (a.height - fr.height) / 2 }
end)
floating("H", region(0, 0, 0.5, 1))              -- left half
floating("L", region(0.5, 0, 0.5, 1))            -- right half
floating("K", region(0, 0, 1, 1))                -- fill
floating("J", region(0.15, 0.1, 0.7, 0.8))       -- centred 70%
