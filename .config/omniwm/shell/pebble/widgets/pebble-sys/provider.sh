#!/bin/bash
# OmniShell provider for the pebble bar. Bar widgets can't talk to a provider, so:
#   out: shell vars (ctx.data.vars) via omniwmctl
#        dnd       "1"/"0"  Focus on/off (Assertions.json; needs OmniWM's Full Disk Access)
#        wifiNets  JSON [{n=name, sec=security, band, known, open}] from a scan every 30s
#        wifiCmd   "<nonce>|ok" or "<nonce>|<error>" for the last request
#        pebbleBlur "1"/"0"  whether the bar uses the system blur (no barFill), read by the frame island
#   in:  pebble-net / pebble-controls write "pebble-cmd:<nonce>:<verb>:<arg>" into their omniwm.store
#        verbs: join, power (Wi-Fi) · theme, alpha, width, blur (the rail's look, written to shell.toml)
#        (a file under ~/.local/state/omniwm/shell), which this script polls every second.
# Joining only works for networks saved in the keychain (or open ones): networksetup takes no prompt.
ctl=/opt/homebrew/bin/omniwmctl
dndf="$HOME/Library/DoNotDisturb/DB/Assertions.json"
store="$HOME/.local/state/omniwm/shell"
ncdb="$HOME/Library/Group Containers/group.com.apple.usernoted/db2/db"
lastnc=
iface=$(networksetup -listallhardwareports | awk '/Wi-Fi/{getline; print $2}')

# OmniWM starts with the global bar settings (fullWidth = false) and applies the pebble profile's
# [profiles.pebble.workspaceBar] override only when it changes, so the rail comes up 24pt tall.
# This script starts with OmniWM: flip the override once to make it apply.
cfg="$HOME/.config/omniwm/shell/shell.toml"
bar() { sed -i '' -e '/^\[profiles.pebble.workspaceBar\]/,/^$/{' -e "$1" -e '}' "$cfg"; } # sed command on the rail's bar block
flip() { bar "s/^fullWidth = $1/fullWidth = $2/"; }
blurred() { sed -n '/^\[profiles.pebble.workspaceBar\]/,/^$/p' "$cfg" | grep -q '^barFill' && echo 0 || echo 1; }
( sleep 3; flip true false; sleep 2; flip false true ) &
$ctl shell set pebbleBlur "$(blurred)" >/dev/null

# Answer (and ignore) provider actions; exit with OmniWM.
( while IFS= read -r line; do id=$(sed -E 's/^\["action","([^"]*)".*/\1/' <<<"$line"); echo "[\"result\",\"$id\",true,null]"; done; kill $$ ) <&0 &

scan() {
    known=$(networksetup -listpreferredwirelessnetworks "$iface" | tail -n +2 | sed 's/^[[:space:]]*//')
    system_profiler SPAirPortDataType -json | KNOWN="$known" /usr/bin/python3 -c '
import json, os, sys
known = set(os.environ["KNOWN"].splitlines())
seen, out = set(), []
for i in json.load(sys.stdin)["SPAirPortDataType"][0].get("spairport_airport_interfaces", []):
    for n in i.get("spairport_airport_local_wireless_networks", []) + i.get("spairport_airport_other_local_wireless_networks", []):
        name = n.get("_name", "")
        if not name or name in seen: continue
        seen.add(name)
        sec = n.get("spairport_security_mode", "").replace("spairport_security_mode_", "")
        band = n.get("spairport_network_channel", "").split("(")[-1].split(",")[0]
        out.append({"n": name, "sec": sec.replace("_", " ") or "?", "band": band, "known": name in known, "open": sec == "none"})
out.sort(key=lambda x: (not x["known"], x["n"].lower()))
print(json.dumps(out, ensure_ascii=False, separators=(",", ":")))'
}

run() { # nonce cmd arg
    local err=
    case $2 in
        join) err=$(networksetup -setairportnetwork "$iface" "$3" 2>&1) ;;
        power) err=$(networksetup -setairportpower "$iface" "$3" 2>&1) ;;
        theme) [[ $3 =~ ^[a-z0-9-]+$ ]] && err=$($ctl shell theme "$3" 2>&1 | grep -v -E '^(executed|ignored)') || err="bad theme" ;; # not a widget action
        alpha) [[ $3 =~ ^[01](\.[0-9]+)?$ ]] && bar "s/^backgroundOpacity = .*/backgroundOpacity = $3/" || err="bad opacity" ;;
        width) [[ $3 =~ ^[0-9]+$ ]] && bar "s/^height = .*/height = $3/" || err="bad width" ;;
        blur) # system blur = no barFill (the bar can't blur behind a palette colour)
            bar '/^barFill = /d'
            [ "$3" = off ] && bar 's/^backgroundOpacity = /barFill = "background"\
backgroundOpacity = /'
            $ctl shell set pebbleBlur "$(blurred)" >/dev/null ;;
        *) err="unknown command $2" ;;
    esac
    $ctl shell set wifiCmd "$1|${err:-ok}" >/dev/null
    next=0 # rescan soon so the popout shows the new state
}

seen=$(mktemp -d) # last request seen per store file
lastdnd= next=0 tick=0
while :; do
    if [ -r "$dndf" ]; then grep -q '"storeAssertionRecords"' "$dndf" && s=1 || s=0; else s=; fi
    if [ "$s" != "$lastdnd" ]; then
        if [ -n "$s" ]; then $ctl shell set dnd "$s" >/dev/null; else $ctl shell unset dnd >/dev/null; fi
        lastdnd=$s
    fi
    # New notification → macOS writes its database (~5s after the banner) → refresh the bell now.
    m=$(stat -f %m "$ncdb" "$ncdb-wal" 2>/dev/null | tr '\n' ' ')
    [ "$m" != "$lastnc" ] && { [ -n "$lastnc" ] && $ctl shell trigger pebble-bell refresh >/dev/null; lastnc=$m; }
    for f in "$store"/*.store; do
        cmd=$(LC_ALL=C grep -ao 'pebble-cmd:[0-9.]*:[a-z]*:[^[:cntrl:]]*' "$f" 2>/dev/null | tail -1)
        [ -z "$cmd" ] && continue
        last=$(cat "$seen/${f##*/}" 2>/dev/null)
        [ "$cmd" = "$last" ] && continue
        echo "$cmd" > "$seen/${f##*/}"
        # The first request seen at startup is old: remember it, don't replay it.
        if [ "$tick" -gt 0 ]; then IFS=: read -r _ nonce verb arg <<<"$cmd"; run "$nonce" "$verb" "$arg"; fi
    done
    if [ "$tick" -ge "$next" ]; then $ctl shell set wifiNets "$(scan)" >/dev/null; next=$((tick + 30)); fi
    sleep 1; tick=$((tick + 1))
done
