#!/bin/bash
# OmniShell provider for the Pebble 2 rail. Bar widgets can't talk to a provider, so:
#   out: shell vars (ctx.data.vars) via omniwmctl
#        dnd       "1"/"0"  Focus on/off (Assertions.json; needs OmniWM's Full Disk Access)
#        wifiNets  JSON [{n=name, sec=security, band, known, open}] from a scan every 30s
#        p2Result   "<nonce>|ok" or "<nonce>|<error>" for the last request
#        brightness 0-100, from brightness.py (OmniWM's own value misses the brightness keys)
#        week      JSON from week.py: reminders-tui's "This Week" view, every 60s and after changes
#        zen       JSON from zen.py: ZenMinder.app's completed + created grid for the same drawer
#        p2Blur "1"/"0"  whether the bar uses the system blur (no barFill), read by the frame island
#        top       JSON from top.py: busiest processes by CPU, GPU, memory and network, every ~5s
#   in:  the p2-frame drawers write "p2-cmd:<nonce>:<verb>:<arg>" into their omniwm.store
#        verbs: fantastical (open on a date) · join, power (Wi-Fi) · theme, alpha, width, blur (the rail's look, written to shell.luau)
#        (a file under ~/.local/state/omniwm/shell), which this script polls every second.
# Joining only works for networks saved in the keychain (or open ones): networksetup takes no prompt.
# One provider only: an OmniWM restart can leave the previous one running (and its helpers with it).
# -9 because instances from before the TERM fix below ignore SIGTERM.
for pid in $(pgrep -f 'p2-sys/(provider\.sh|brightness\.py|top\.py)'); do
    [ "$pid" = $$ ] || [ "$(ps -o ppid= -p "$pid" | tr -d ' ')" = $$ ] || kill -9 "$pid" 2>/dev/null
done
# Dev (~/.config/omniwm-dev) has its own socket, CLI and state dir; derive them from where this script lives.
here=$(cd "$(dirname "$0")" && pwd)
conf=${here%/shell/*}
name=${conf##*/}
ctl=/opt/homebrew/bin/omniwmctl
[ "$name" = omniwm-dev ] && ctl="$HOME/Applications/OmniWM Dev.app/Contents/MacOS/omniwmctl"
dndf="$HOME/Library/DoNotDisturb/DB/Assertions.json"
store="$HOME/.local/state/$name/shell"
ncdb="$HOME/Library/Group Containers/group.com.apple.usernoted/db2/db"
lastnc=
iface=$(networksetup -listallhardwareports | awk '/Wi-Fi/{getline; print $2}')

# OmniWM starts with the global bar settings (fullWidth = false) and applies the pebble2 profile's
# profiles.pebble2.workspaceBar override only when it changes, so the rail comes up 24pt tall.
# This script starts with OmniWM: flip the override once to make it apply.
cfg="$conf/shell/shell.luau"
bar() { sed -i '' -e '/^        pebble2 = {/,/^        },/{' -e "$1" -e '}' "$cfg"; } # sed command on the rail's bar block
flip() { bar "s/fullWidth = $1,/fullWidth = $2,/"; }
blurred() { sed -n '/^        pebble2 = {/,/^        },/p' "$cfg" | grep -q 'barFill = ' && echo 0 || echo 1; }
( sleep 3; flip true false; sleep 2; flip false true ) &
"$ctl" shell set p2Blur "$(blurred)" >/dev/null

# Answer (and ignore) provider actions; exit with OmniWM.
( while IFS= read -r line; do id=$(sed -E 's/^\["action","([^"]*)".*/\1/' <<<"$line"); echo "[\"result\",\"$id\",true,null]"; done; kill $$ ) <&0 &

# OmniWM rejects var values over 4096 bytes (silently here: output goes to /dev/null), so long JSON
# goes out as key1..keyN plus key = "#N"; p2.luau's jsonvar() joins them. 1000 chars <= 4000 bytes in UTF-8.
put() {
    local LC_ALL=en_US.UTF-8 v=$2 n=0
    while [ -n "$v" ]; do n=$((n + 1)); "$ctl" shell set "$1$n" "${v:0:1000}" >/dev/null; v=${v:1000}; done
    "$ctl" shell set "$1" "#$n" >/dev/null
}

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
        theme) [[ $3 =~ ^[a-z0-9-]+$ ]] && err=$("$ctl" shell theme "$3" 2>&1 | grep -v -E '^(executed|ignored)') || err="bad theme" ;; # not a widget action
        alpha) [[ $3 =~ ^[01](\.[0-9]+)?$ ]] && bar "s/backgroundOpacity = [^,]*,/backgroundOpacity = $3,/" || err="bad opacity" ;;
        width) [[ $3 =~ ^[0-9]+$ ]] && bar "s/height = [^,]*,/height = $3,/" || err="bad width" ;;
        blur) # system blur = no barFill (the bar can't blur behind a palette colour)
            bar '/barFill = /d'
            [ "$3" = off ] && bar 's/^\( *\)backgroundOpacity = /\1barFill = "background",\
\1backgroundOpacity = /'
            "$ctl" shell set p2Blur "$(blurred)" >/dev/null ;;
        done) if [[ $3 =~ ^[A-Za-z0-9-]+$ ]]; then err=$(/opt/homebrew/bin/remindctl complete "$3" 2>&1 >/dev/null); else err="bad id"; fi; nextw=0 ;;
        week) nextw=0 ;;
        tui) # focus Ghostty's reminders-tui terminal, else open one
            osascript -e 'tell application "Ghostty"
    set ts to (terminals whose name contains "reminders")
    if ts is {} then
        set c to new surface configuration
        set command of c to "'"$HOME"'/.local/bin/reminders-tui"
        new window with configuration c
    else
        focus item 1 of ts
    end if
    activate
end tell' >/dev/null ;;
        fantastical) [[ $3 =~ ^[0-9]{4}-[0-9]{2}-[0-9]{2}$ ]] && open "x-fantastical3://show?date=$3" || err="bad date" ;;
        *) err="unknown command $2" ;;
    esac
    "$ctl" shell set p2Result "$1|${err:-ok}" >/dev/null
    next=0 # rescan soon so the popout shows the new state
}

seen=$(mktemp -d) # last request seen per store file
lastdnd= next=0 nextw=0 tick=0
trap 'kill $(jobs -p) 2>/dev/null' EXIT # take the brightness and top watchers down with us
trap exit TERM # a bare TERM trap would run and then carry on looping: that's how orphans survived
/usr/bin/python3 "$here/brightness.py" "$ctl" &
/usr/bin/python3 "$here/top.py" "$ctl" &
while :; do
    if [ -r "$dndf" ]; then grep -q '"storeAssertionRecords"' "$dndf" && s=1 || s=0; else s=; fi
    if [ "$s" != "$lastdnd" ]; then
        if [ -n "$s" ]; then "$ctl" shell set dnd "$s" >/dev/null; else "$ctl" shell unset dnd >/dev/null; fi
        lastdnd=$s
    fi
    # New notification → macOS writes its database (~5s after the banner) → refresh the bell now.
    m=$(stat -f %m "$ncdb" "$ncdb-wal" 2>/dev/null | tr '\n' ' ')
    [ "$m" != "$lastnc" ] && { [ -n "$lastnc" ] && "$ctl" shell trigger p2-bell refresh >/dev/null; lastnc=$m; }
    for f in "$store"/*.store; do
        cmd=$(LC_ALL=C grep -ao 'p2-cmd:[0-9.]*:[a-z]*:[^[:cntrl:]]*' "$f" 2>/dev/null | tail -1)
        [ -z "$cmd" ] && continue
        last=$(cat "$seen/${f##*/}" 2>/dev/null)
        [ "$cmd" = "$last" ] && continue
        echo "$cmd" > "$seen/${f##*/}"
        # The first request seen at startup is old: remember it, don't replay it.
        if [ "$tick" -gt 0 ]; then IFS=: read -r _ nonce verb arg <<<"$cmd"; run "$nonce" "$verb" "$arg"; fi
    done
    if [ "$tick" -ge "$next" ]; then put wifiNets "$(scan)"; next=$((tick + 30)); fi
    if [ "$tick" -ge "$nextw" ]; then
        nextw=$((tick + 60))
        w=$(/usr/bin/python3 "$here/week.py" 2>/dev/null) && [ -n "$w" ] && put week "$w"
        z=$(/usr/bin/python3 "$here/zen.py" 2>/dev/null) && [ -n "$z" ] && "$ctl" shell set zen "$z" >/dev/null
    fi
    sleep 1; tick=$((tick + 1))
done
