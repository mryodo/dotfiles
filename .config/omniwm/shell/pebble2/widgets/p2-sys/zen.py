#!/usr/bin/env python3
"""ZenMinder.app's widget grid for the This Week drawer: one JSON line {"start", "done", "made"},
reminders completed / created per day for the last 26 weeks, week after week (7 days each),
-1 = a day still ahead; start = unix time of the first day. The drawer shades by done + made.
Read from ZenMinder's app-group cache, so only as fresh as its last refresh (the app or its widget).
"""
import json, os, plistlib, time

WEEKS = 26
REF = 978307200  # plist dates are Apple reference dates (2001)
p = os.path.expanduser("~/Library/Group Containers/group.HK9468Z7TL.com.idealistspace.apps.zenminder/Library/"
                       "Preferences/group.HK9468Z7TL.com.idealistspace.apps.zenminder.plist")
d = plistlib.load(open(p, "rb"))
now = time.time()
out = {}
for key, name in (("contributionSummary", "done"), ("creationSummary", "made")):
    days = [day for wk in json.loads(d[key])["weeks"][-WEEKS:] for day in wk]
    out[name] = [-1 if day["date"] + REF > now else len(day["reminders"]) for day in days]
    out["start"] = int(days[0]["date"] + REF)
print(json.dumps(out, separators=(",", ":")))
