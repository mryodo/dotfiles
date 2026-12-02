#!/usr/bin/env python3
"""reminders-tui's "This Week" view as one JSON line for the p2-frame reminders coin.

Same rules as reminders-tui (internal/model/model.go, buildThisWeekItems): open reminders that are
overdue (due before today), due this week (Monday 00:00 to next Monday), or tagged #thisweek in the
title or notes. Overdue first by priority, then grouped by list.

Colours are reminders-tui's too. It uses ANSI slots, so the hex values come from the Ghostty theme
it runs in (~/.config/ghostty/config `theme`, falling back to koda-dark): list headers by the TUI's
name hash (ui.ListTagColor), overdue / today / soon / priority from its ui/styles.go.
"""
import datetime as dt, json, os, re, subprocess, sys, time

KODA = {0: "#101010", 1: "#d9ba73", 2: "#ffffff", 3: "#5abfb5", 4: "#b3b3b3", 5: "#d9ba73", 6: "#a5adce",
        7: "#86cd82", 8: "#666666", 9: "#ff7676", 10: "#b5bfe2", 11: "#f4b8e4", 12: "#666666", 13: "#f2a4db",
        14: "#fafafa", 15: "#a3d6a3"}

def palette():
    pal, fg = dict(KODA), "#ffffff"
    gdir = os.path.expanduser("~/.config/ghostty")
    try:
        conf = open(os.path.join(gdir, "config")).read()
        m = re.search(r"^\s*theme\s*=\s*(.+)$", conf, re.M)
        name = m.group(1).strip() if m else ""
        if "dark:" in name:  # "light:x,dark:y"
            name = name.split("dark:")[1].split(",")[0].strip()
        text = open(os.path.join(gdir, "themes", name)).read()
        for i, c in re.findall(r"^\s*palette\s*=\s*(\d+)\s*=\s*(#[0-9a-fA-F]{6})", text, re.M):
            pal[int(i)] = c
        m = re.search(r"^\s*foreground\s*=\s*(#[0-9a-fA-F]{6})", text, re.M)
        fg = m.group(1) if m else fg
    except Exception:
        pass
    return pal, fg

PAL, FG = palette()
LIST_SLOTS = [5, 4, 6, 2, 3, 9]  # ui.ListColors

def list_color(name):  # ui.ListTagColor: Go's h = h*31 + rune on a 64-bit int
    h = 0
    for ch in name:
        h = (h * 31 + ord(ch)) & 0xFFFFFFFFFFFFFFFF
    if h >= 1 << 63:
        h -= 1 << 64
    return PAL[LIST_SLOTS[abs(h) % len(LIST_SLOTS)]]

COLORS = {"overdue": PAL[13], "today": PAL[1], "soon": PAL[3], "plain": FG, "later": PAL[7],
          "high": PAL[1], "medium": PAL[3], "low": PAL[6], "done": PAL[2], "accent": PAL[12]}

TAG = "#thisweek"
PRIO = {"high": 0, "medium": 1, "low": 2}

try:
    raw = subprocess.run(["/opt/homebrew/bin/remindctl", "show", "all", "--json"],
                         capture_output=True, text=True, timeout=20).stdout
    items = json.loads(raw)
except Exception as e:
    print(json.dumps({"at": int(time.time()), "error": "remindctl failed: " + str(e)[:80]}))
    sys.exit()
if not items:  # `show all` includes completed ones, so [] means EventKit isn't ready (wake/sync): keep the last list
    sys.exit()

now =dt.datetime.now().astimezone()
today = now.replace(hour=0, minute=0, second=0, microsecond=0)
week0 = today - dt.timedelta(days=today.weekday())
week1 = week0 + dt.timedelta(days=7)

out = []
for r in items:
    if r.get("isCompleted"):
        continue
    due = None
    if r.get("dueDate"):
        try:
            due = dt.datetime.fromisoformat(r["dueDate"].replace("Z", "+00:00")).astimezone()
        except ValueError:
            pass
    overdue = due is not None and due.replace(hour=0, minute=0, second=0, microsecond=0) < today
    tagged = TAG in (r.get("title") or "").lower() or TAG in (r.get("notes") or "").lower()
    if not (overdue or (due is not None and week0 <= due < week1) or tagged):
        continue
    out.append({
        "id": r["id"], "t": " ".join(w for w in (r.get("title") or "").split() if w.lower() != TAG),
        "l": r.get("listName") or "", "c": list_color(r.get("listName") or ""), "d": int(due.timestamp()) if due else None,
        "a": bool(r.get("dueDateIsAllDay")), "p": r.get("priority") or "none", "o": overdue,
    })

out.sort(key=lambda x: (not x["o"], PRIO.get(x["p"], 3) if x["o"] else 0, x["l"].lower(),
                        x["d"] if x["d"] is not None else 1 << 40, PRIO.get(x["p"], 3)))
print(json.dumps({"at": int(time.time()), "items": out, "colors": COLORS}, ensure_ascii=False, separators=(",", ":")))
