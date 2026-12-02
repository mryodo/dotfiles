#!/usr/bin/env python3
"""Publishes the top processes per resource as shell var `top`, every ~5s, for the stats drawer:
{"cpu": [[name, "12%"], ...], "gpu": [...], "mem": [...], "net": [...]} (3 each, busiest first).
CPU/memory from ps; GPU (Metal clients' accumulatedGPUTime in ioreg) and network (nettop byte totals)
as deltas between samples. Not nettop's own delta mode: that burns ~100% CPU while it runs."""
import json, re, subprocess, sys, time

ctl, N = sys.argv[1], 3


def run(*cmd):
    return subprocess.run(cmd, capture_output=True, text=True).stdout


def rate(b):
    for unit in ("B", "K", "M", "G"):
        if b < 1024 or unit == "G":
            return f"{b:.0f}{unit}/s" if unit == "B" else f"{b:.1f}{unit}/s"
        b /= 1024


def top(d, fmt):
    return [[k, fmt(v)] for k, v in sorted(d.items(), key=lambda kv: -kv[1])[:N] if v > 0]


def sample():
    names, cpu, mem, gpu, net = {}, {}, {}, {}, {}
    nt = subprocess.Popen(["nettop", "-P", "-L", "1", "-J", "bytes_in,bytes_out", "-x"], stdout=subprocess.PIPE, text=True)
    for line in run("ps", "-Aceo", "pid=,pcpu=,rss=,comm=").splitlines():
        pid, c, r, name = line.split(None, 3)
        names[pid] = name
        cpu[name] = cpu.get(name, 0) + float(c)
        mem[name] = mem.get(name, 0) + int(r) * 1024
    for client in run("ioreg", "-r", "-d", "1", "-w", "0", "-c", "AGXDeviceUserClient").split("+-o"):
        who = re.search(r'"IOUserClientCreator" = "pid (\d+), ([^"]*)"', client)
        if who:
            k = (who[1], names.get(who[1], who[2]))  # ioreg cuts names too
            gpu[k] = gpu.get(k, 0) + sum(map(int, re.findall(r'"accumulatedGPUTime"=(\d+)', client)))
    for line in nt.communicate()[0].splitlines()[1:]:  # nettop cuts names at 15 chars; ps has them whole
        k, i, o = line.rstrip(",").rsplit(",", 2)
        name, pid = k.rsplit(".", 1)
        net[(pid, names.get(pid, name))] = int(i) + int(o)
    return time.monotonic(), cpu, mem, gpu, net


def delta(now, prev, scale):  # per-process counters → per-name rate since the last sample
    out = {}
    for k, v in now.items():
        out[k[1]] = out.get(k[1], 0) + max(0, v - prev.get(k, v)) * scale
    return out


prev = sample()
while True:  # paced by nettop, which takes ~5s to print even one sample (cheap on CPU, though)
    cur = sample()
    t, cpu, mem, gpu, net = cur
    dt = t - prev[0]
    out = {"cpu": top(cpu, lambda v: f"{v:.0f}%"),
           "gpu": top(delta(gpu, prev[3], 1 / (dt * 1e7)), lambda v: f"{v:.0f}%" if v >= 1 else "<1%"),  # GPU ns → %
           "mem": top(mem, lambda v: f"{v / 2**30:.1f}G" if v >= 2**30 else f"{v / 2**20:.0f}M"),
           "net": top(delta(net, prev[4], 1 / dt), rate)}
    subprocess.run([ctl, "shell", "set", "top", json.dumps(out, ensure_ascii=False, separators=(",", ":"))], capture_output=True)
    prev = cur
