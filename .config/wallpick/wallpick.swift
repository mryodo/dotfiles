// wallpick: full-screen borderless accordion wallpaper picker; the backdrop shows the selected image.
// Rows of 8 strips. Selecting one (hover, click, h/l across, j/k between rows, arrows) previews it as the wallpaper; Enter keeps it on every
// desktop, Esc puts the old one back. Nothing else closes it. List: ~/.config/wallpick/walls.
// Build: swiftc -O ~/.config/wallpick/wallpick.swift -o ~/.local/bin/wallpick
import AppKit
import CryptoKit
import WebKit

let home = FileManager.default.homeDirectoryForCurrentUser.path
let cache = URL(fileURLWithPath: home + "/.cache/wallpick")
let _ = try? FileManager.default.createDirectory(at: cache, withIntermediateDirectories: true)
let walls: [String] = ((try? String(contentsOfFile: home + "/.config/wallpick/walls", encoding: .utf8)) ?? "")
    .split(separator: "\n").map { $0.trimmingCharacters(in: .whitespaces) }
    .filter { !$0.isEmpty && !$0.hasPrefix("#") }
    .map { $0.hasPrefix("~") ? home + $0.dropFirst() : $0 }
    .filter { FileManager.default.fileExists(atPath: $0) }

func thumb(_ path: String) -> URL {
    let name = Insecure.MD5.hash(data: Data(path.utf8)).map { String(format: "%02x", $0) }.joined()
    let t = cache.appendingPathComponent(name + ".jpg")
    let mtime = { (p: String) in (try? FileManager.default.attributesOfItem(atPath: p)[.modificationDate] as? Date) ?? .distantPast }
    if mtime(t.path) < mtime(path) {
        let p = Process()
        p.executableURL = URL(fileURLWithPath: "/usr/bin/sips")
        p.arguments = ["-Z", "2560", "-s", "format", "jpeg", path, "--out", t.path]
        p.standardOutput = FileHandle.nullDevice; p.standardError = FileHandle.nullDevice
        try? p.run(); p.waitUntilExit()
    }
    return t
}

func esc(_ s: String) -> String {
    s.replacingOccurrences(of: "&", with: "&amp;").replacingOccurrences(of: "<", with: "&lt;")
        .replacingOccurrences(of: "\"", with: "&quot;")
}

let row = 8  // strips per row; rows stack down the screen, j/k jump between them
let page = """
<!doctype html><meta charset=utf-8><style>
html,body{margin:0;height:100%;background:#101010 center/cover;transition:background-image .3s;font:12px ui-monospace,monospace;color:#e0e0e0;overflow:hidden}
.w{position:absolute;inset:8% 24px;display:flex;flex-direction:column;gap:14px}
.a{display:flex;flex:1;min-height:0;gap:5px}
.s{flex:1;min-width:0;background:center/cover;border-radius:8px;cursor:pointer;position:relative;
   transition:flex .3s ease,filter .3s;filter:saturate(.7) brightness(.6);box-shadow:0 6px 24px #0008}
.s.sel{flex:14;filter:none;box-shadow:inset 0 0 0 2px #d9ba73,0 6px 24px #000a}
.s span{position:absolute;left:12px;bottom:10px;white-space:nowrap;opacity:0;transition:opacity .2s;
   background:#101010cc;padding:3px 8px;border-radius:5px}
.s.sel span{opacity:1}
</style><div class=w>\(stride(from: 0, to: walls.count, by: row).map { r in "<div class=a>" + (r..<min(r + row, walls.count)).map { i in
    "<div class=s style=\"background-image:url('\(thumb(walls[i]).absoluteString)')\"><span>\(i + 1)/\(walls.count)  \(esc((walls[i] as NSString).lastPathComponent))</span></div>"
}.joined() + "</div>" }.joined())</div><script>
const s=[...document.querySelectorAll('.s')], post=m=>webkit.messageHandlers.w.postMessage(m);
let cur=-1; const row=\(row);
function sel(i){ if(i<0||i>=s.length||i==cur)return; s[cur]?.classList.remove('sel'); s[i].classList.add('sel'); cur=i; document.body.style.backgroundImage=s[i].style.backgroundImage;
  post({a:'preview',i}) }
s.forEach((e,i)=>{ e.onmousemove=()=>sel(i); e.onclick=()=>sel(i) });
onkeydown=k=>{ const m={l:1,ArrowRight:1,h:-1,ArrowLeft:-1,j:row,ArrowDown:row,k:-row,ArrowUp:-row}[k.key];
  if(m)sel(cur+m); else if(k.key=='Enter')post({a:'keep',i:cur}); else if(k.key=='Escape')post({a:'cancel'}) };
sel(SEL);
</script>
"""

class Panel: NSWindow { override var canBecomeKey: Bool { true } }

class App: NSObject, NSApplicationDelegate, WKScriptMessageHandler, NSWindowDelegate {
    var win: Panel!
    let original = Dictionary(uniqueKeysWithValues: NSScreen.screens.map { ($0, NSWorkspace.shared.desktopImageURL(for: $0)) })
    var done = false

    func applicationDidFinishLaunching(_ n: Notification) {
        win = Panel(contentRect: NSScreen.main!.frame,
                    styleMask: .borderless, backing: .buffered, defer: false)
        win.isOpaque = false; win.backgroundColor = .clear; win.level = .floating; win.delegate = self
        let cfg = WKWebViewConfiguration()
        cfg.userContentController.add(self, name: "w")
        let web = WKWebView(frame: win.contentView!.bounds, configuration: cfg)
        web.autoresizingMask = [.width, .height]
        web.setValue(false, forKey: "drawsBackground")
        win.contentView = web
        let now = NSWorkspace.shared.desktopImageURL(for: NSScreen.main!)?.path
        let html = cache.appendingPathComponent("index.html")
        try? page.replacingOccurrences(of: "sel(SEL)", with: "sel(\(max(0, walls.firstIndex(of: now ?? "") ?? 0)))")
            .write(to: html, atomically: true, encoding: .utf8)
        web.loadFileURL(html, allowingReadAccessTo: cache)
        win.makeKeyAndOrderFront(nil)
        win.makeFirstResponder(web)
        NSApp.activate(ignoringOtherApps: true)
    }

    func set(_ path: String) {
        for scr in NSScreen.screens { try? NSWorkspace.shared.setDesktopImageURL(URL(fileURLWithPath: path), for: scr, options: [:]) }
    }

    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        guard let d = m.body as? [String: Any], let a = d["a"] as? String else { return }
        let i = d["i"] as? Int ?? -1
        switch a {
        case "preview" where walls.indices.contains(i): set(walls[i])
        case "keep" where walls.indices.contains(i):
            done = true
            set(walls[i])
            // every Space, not just the visible ones (NSWorkspace only touches the current Space per screen)
            let p = Process()
            p.executableURL = URL(fileURLWithPath: "/usr/bin/osascript")
            p.arguments = ["-e", "on run argv", "-e",
                           "tell application \"System Events\" to set picture of every desktop to POSIX file (item 1 of argv)",
                           "-e", "end run", walls[i]]
            try? p.run(); p.waitUntilExit()
            NSApp.terminate(nil)
        case "cancel": cancel()
        default: break
        }
    }

    func cancel() {
        guard !done else { return }
        done = true
        for (scr, url) in original { if let url { try? NSWorkspace.shared.setDesktopImageURL(url, for: scr, options: [:]) } }
        NSApp.terminate(nil)
    }

}

guard !walls.isEmpty else { print("wallpick: no images in ~/.config/wallpick/walls"); exit(1) }
let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = App()
app.delegate = delegate
app.run()
