#!/usr/bin/env python3
"""Publishes the built-in display's brightness as shell var `brightness` (0-100) whenever it changes.
OmniWM's own ctx.data.brightness goes stale when the brightness keys are used, so the corner reads this."""
import ctypes, subprocess, sys, time

ds = ctypes.CDLL("/System/Library/PrivateFrameworks/DisplayServices.framework/DisplayServices")
cg = ctypes.CDLL("/System/Library/Frameworks/CoreGraphics.framework/CoreGraphics")
cg.CGMainDisplayID.restype = ctypes.c_uint32
ds.DisplayServicesGetBrightness.argtypes = [ctypes.c_uint32, ctypes.POINTER(ctypes.c_float)]
ctl, last, v = sys.argv[1], None, ctypes.c_float()
while True:
    if ds.DisplayServicesGetBrightness(cg.CGMainDisplayID(), ctypes.byref(v)) == 0:
        n = round(v.value * 100)
        if n != last:
            subprocess.run([ctl, "shell", "set", "brightness", str(n)], capture_output=True)
            last = n
    time.sleep(0.25)
