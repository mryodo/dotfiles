-- Wi-Fi + Bluetooth status; popout = details. OmniWM doesn't switch radios or pair devices
-- (no prompt-free API), so those rows hand off to System Settings.
local p = require("../lib/pebble")
local t = p.t

local KIND = { headphones = "headphones", keyboard = "keyboard", mouse = "computermouse", gamepad = "gamecontroller",
    computer = "laptopcomputer", phone = "iphone", other = "dot.radiowaves.left.and.right" }

-- Ask the pebble-sys provider to run a command; it polls this widget's store (see provider.sh).
local function request(ctx, verb: string, arg: string)
    ctx.state.n = (ctx.state.n or 0) + 1
    local nonce = string.format("%d.%d", ctx.data.seconds, ctx.state.n)
    ctx.state.pending = { nonce = nonce, text = (if verb == "join" then "Joining " .. arg else "Turning Wi-Fi " .. arg) .. "…" }
    omniwm.store.set("cmd", "pebble-cmd:" .. nonce .. ":" .. verb .. ":" .. arg)
end

local function networks(ctx, wifi, add)
    local vars = ctx.data.vars
    local list = if vars.wifiNets then json.decode(vars.wifiNets) else nil
    local pend = ctx.state.pending
    if pend then
        local nonce, result = string.match(vars.wifiCmd or "", "^([^|]*)|(.*)$")
        add(ui.text{ key = "wifi-status", pad = 4, size = 10, color = if nonce == pend.nonce and result ~= "ok" then "error" else t.muted,
            text = if nonce ~= pend.nonce then pend.text elseif result == "ok" then "Done" else result, maxWidth = p.W - 20, lines = 2 })
    end
    if not list then
        add(ui.text{ key = "nets-none", text = "Scanning… (needs the pebble-sys provider)", size = 11, color = t.muted, pad = 4 })
        return
    end
    for i, n in list do
        if i > 14 then break end
        local current = wifi and wifi.connected and wifi.ssid == n.n
        local joinable = (n.known or n.open) and not current
        add(ui.row{ key = "net-" .. n.n, w = p.W - 12, pad = 6, gap = 8, radius = 9, hover = if joinable then t.well else nil,
            onClick = if joinable then function(c) request(c, "join", n.n) end else nil,
            help = if current then "Connected" elseif joinable then "Join " .. n.n
                else "Not saved: join it once in Wi-Fi settings (needs the password)",
            ui.symbol{ name = if current then "checkmark" elseif n.open then "wifi" else "lock.fill", size = 11, w = 14,
                color = if current then t.accent elseif joinable then t.fg else t.muted },
            ui.text{ text = n.n, size = 12, color = if joinable or current then t.fg else t.muted, grow = 1, lines = 1, maxWidth = p.W - 130 },
            ui.text{ text = n.band .. (if n.known then " · saved" else ""), size = 10, color = t.muted } })
    end
end

local function connected(bt)
    local list = {}
    for _, d in (bt and bt.devices) or {} do if d.connected then list[#list + 1] = d end end
    return list
end

local function signal(rssi: number?): number
    return math.clamp(2 * ((rssi or -100) + 100), 0, 100) -- RSSI → rough quality %
end

function render(ctx)
    local z = p.zoom(ctx)
    local wifi, bt = ctx.data.wifi, ctx.data.bluetooth
    local devs = connected(bt)
    local wifiOn = wifi and wifi.connected
    return p.groove(z, { key = "net", gap = 4 * z,
        p.ctl(z, { key = "wifi", symbol = if wifi and not wifi.power then "wifi.slash" elseif wifiOn then "wifi" else "wifi.exclamationmark",
            onClick = ui.popout, onRightClick = "wifi settings",
            help = if wifiOn then (wifi.ssid or "Wi-Fi") .. string.format(" · %d%%", signal(wifi.rssi)) .. " (right-click: settings)"
                else "Wi-Fi not connected (right-click: settings)" }),
        p.ctl(z, { key = "bt", symbol = if #devs > 0 then KIND[devs[1].kind] or "headphones" else "dot.radiowaves.left.and.right",
            on = #devs > 0, onClick = ui.popout, onRightClick = "bluetooth settings",
            help = if #devs > 0 then devs[1].name .. (if devs[1].battery then " · " .. devs[1].battery .. "%" else "") else "Bluetooth" }),
    })
end

function popout(ctx)
    local wifi, bt = ctx.data.wifi, ctx.data.bluetooth
    local rows = { p.heading("h-wifi", "Wi-Fi") }
    local function add(x) rows[#rows + 1] = x end
    if not wifi then add(p.kv("wifi-none", "Wi-Fi", "unavailable"))
    elseif not wifi.power then add(p.kv("wifi-off", "Wi-Fi", "off"))
    elseif not wifi.connected then add(p.kv("wifi-dis", "Wi-Fi", "not connected"))
    else
        add(p.kv("ssid", "Network", wifi.ssid or "hidden (needs Location)"))
        add(p.meter("signal", "Signal", signal(wifi.rssi) / 100, (wifi.rssi or 0) .. " dBm"))
        add(p.kv("band", "Band · channel", (wifi.band or "?") .. " · " .. tostring(wifi.channel or "?")))
        if wifi.security then add(p.kv("sec", "Security", wifi.security)) end
    end
    if wifi and wifi.power then
        add(p.heading("h-nets", "Networks"))
        networks(ctx, wifi, add)
    end
    local wb = { key = "wifi-btns", gap = 6, pad = 4,
        p.chip("wifi-power", if wifi and wifi.power then "Turn Wi-Fi off" else "Turn Wi-Fi on", false,
            function(c) request(c, "power", if c.data.wifi and c.data.wifi.power then "off" else "on") end),
        p.chip("wifi-settings", "Wi-Fi settings", false, "wifi settings") }
    if wifi and wifi.location == "notDetermined" then wb[#wb + 1] = p.chip("wifi-auth", "Show network name", true, "wifi authorize") end
    add(ui.row(wb))

    add(p.heading("h-bt", "Bluetooth"))
    if not bt or bt.access ~= "granted" then
        add(p.chip("bt-auth", "Allow Bluetooth access", true, if bt and bt.access == "notDetermined" then "bluetooth authorize" else "bluetooth settings"))
    elseif not bt.power then add(p.kv("bt-off", "Bluetooth", "off"))
    else
        for _, d in bt.devices do
            local batt = {}
            if d.left then batt[#batt + 1] = "L " .. d.left .. "%" end
            if d.right then batt[#batt + 1] = "R " .. d.right .. "%" end
            if d.case then batt[#batt + 1] = "case " .. d.case .. "%" end
            if #batt == 0 and d.battery then batt[1] = d.battery .. "%" end
            add(ui.row{ key = d.id, w = p.W - 12, pad = 6, gap = 8, radius = 9,
                ui.symbol{ name = KIND[d.kind] or "dot.radiowaves.left.and.right", size = 12, w = 18,
                    color = if d.connected then t.accent else t.muted },
                ui.text{ text = d.name, size = 12, color = if d.connected then t.fg else t.muted, grow = 1, lines = 1, maxWidth = p.W - 150 },
                ui.text{ text = if d.connected then table.concat(batt, " · ") else "not connected", size = 10, color = t.muted } })
        end
    end
    add(ui.row{ key = "bt-btns", gap = 6, pad = 4, p.chip("bt-settings", "Bluetooth settings", false, "bluetooth settings") })
    return p.panel(rows)
end
