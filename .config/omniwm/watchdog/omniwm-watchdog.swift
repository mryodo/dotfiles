// OmniWM watchdog: OmniWM's mouse event tap (an active filter on clicks, drags and scroll) sometimes
// gets stuck and every click on screen dies until OmniWM is restarted. This notices and restarts it.
//
// Every 5s while you're using the computer, post three zero-delta scroll events (in OmniWM's tap
// mask, invisible to apps) and time them to a listen-only tap appended after OmniWM's. Healthy is
// 0.5-10 ms. Three bad rounds in a row (median > 150 ms or lost): save `sample` of OmniWM to the log
// dir (that's the evidence for a real fix / upstream bug), then restart OmniWM.
//
// Build: swiftc -O -o ~/.local/bin/omniwm-watchdog omniwm-watchdog.swift
// Needs Accessibility (to post events) for ~/.local/bin/omniwm-watchdog; re-grant after rebuilding.
// Log: ~/Library/Logs/omniwm-watchdog/
import AppKit
import CoreGraphics

let MAGIC: Int64 = 0x0A11CE
let BAD_MS = 150.0, BAD_ROUNDS = 3, IDLE_S = 30.0, COOLDOWN_S = 60.0
let logDir = NSString(string: "~/Library/Logs/omniwm-watchdog").expandingTildeInPath
try? FileManager.default.createDirectory(atPath: logDir, withIntermediateDirectories: true)

func log(_ s: String) {
    let line = "\(ISO8601DateFormatter().string(from: Date())) \(s)\n"
    let path = logDir + "/watchdog.log"
    if let h = FileHandle(forWritingAtPath: path) { h.seekToEndOfFile(); h.write(line.data(using: .utf8)!); h.closeFile() }
    else { FileManager.default.createFile(atPath: path, contents: line.data(using: .utf8)) }
}

func sh(_ cmd: String) { let p = Process(); p.launchPath = "/bin/sh"; p.arguments = ["-c", cmd]; try? p.run(); p.waitUntilExit() }

func omniwm() -> NSRunningApplication? { NSWorkspace.shared.runningApplications.first { $0.localizedName == "OmniWM" } }

var sent: [UInt64] = [], lats: [Double] = []
let cb: CGEventTapCallBack = { _, type, ev, tap in
    if type == .scrollWheel, ev.getIntegerValueField(.eventSourceUserData) == MAGIC, !sent.isEmpty {
        lats.append(Double(clock_gettime_nsec_np(CLOCK_UPTIME_RAW) - sent.removeFirst()) / 1e6)
    }
    return Unmanaged.passUnretained(ev)
}

// One probe round: median latency in ms through every session tap (1000 = lost).
func probe() -> Double? {
    // A fresh tap each round, so it's always appended after OmniWM's (which is recreated on restart).
    guard let tap = CGEvent.tapCreate(tap: .cgSessionEventTap, place: .tailAppendEventTap, options: .listenOnly,
                                      eventsOfInterest: 1 << CGEventType.scrollWheel.rawValue, callback: cb, userInfo: nil)
    else { return nil }
    let src = CFMachPortCreateRunLoopSource(nil, tap, 0)
    CFRunLoopAddSource(CFRunLoopGetCurrent(), src, .commonModes)
    defer { CGEvent.tapEnable(tap: tap, enable: false); CFRunLoopRemoveSource(CFRunLoopGetCurrent(), src, .commonModes); CFMachPortInvalidate(tap) }
    sent = []; lats = []
    for _ in 0..<3 {
        let e = CGEvent(scrollWheelEvent2Source: nil, units: .pixel, wheelCount: 1, wheel1: 0, wheel2: 0, wheel3: 0)!
        e.setIntegerValueField(.eventSourceUserData, value: MAGIC)
        sent.append(clock_gettime_nsec_np(CLOCK_UPTIME_RAW))
        e.post(tap: .cghidEventTap)
        CFRunLoopRunInMode(.defaultMode, 0.05, false)
    }
    let deadline = Date().addingTimeInterval(1)
    while lats.count < 3 && Date() < deadline { CFRunLoopRunInMode(.defaultMode, 0.05, false) }
    let all = (lats + Array(repeating: 1000.0, count: 3 - lats.count)).sorted()
    return all[1]
}

func restart(_ app: NSRunningApplication, _ ms: Double) {
    let stamp = ISO8601DateFormatter().string(from: Date()).replacingOccurrences(of: ":", with: "-")
    log("STUCK: median \(String(format: "%.0f", ms)) ms for \(BAD_ROUNDS) rounds; sampling pid \(app.processIdentifier), restarting")
    sh("/usr/bin/sample \(app.processIdentifier) 2 -file '\(logDir)/sample-\(stamp).txt' >/dev/null 2>&1")
    app.terminate()
    for _ in 0..<50 where !app.isTerminated { CFRunLoopRunInMode(.defaultMode, 0.1, false) }
    if !app.isTerminated { app.forceTerminate(); CFRunLoopRunInMode(.defaultMode, 1, false) }
    sh("/usr/bin/open -a OmniWM")
    log("restarted OmniWM")
}

if CommandLine.arguments.contains("--probe") { print(probe().map { String(format: "median %.2f ms", $0) } ?? "tap failed"); exit(0) }
if !AXIsProcessTrusted() { log("no Accessibility permission: probes can't be posted; grant it to \(CommandLine.arguments[0])") }
log("started")
var bad = 0, lastRestart = Date.distantPast
let anyInput = CGEventType(rawValue: ~0)!
while true {
    CFRunLoopRunInMode(.defaultMode, 5, false)
    // Only while you're at the machine (hardware input only, so our probes don't count).
    guard CGEventSource.secondsSinceLastEventType(.hidSystemState, eventType: anyInput) < IDLE_S,
          Date().timeIntervalSince(lastRestart) > COOLDOWN_S,
          let app = omniwm(), let ms = probe() else { bad = 0; continue }
    if ms > BAD_MS { bad += 1; log("slow round \(bad): median \(String(format: "%.0f", ms)) ms") } else { bad = 0 }
    if bad >= BAD_ROUNDS { restart(app, ms); bad = 0; lastRestart = Date() }
}
