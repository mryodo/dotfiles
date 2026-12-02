
// Theme toggle. run.jl bakes dark in: dark queries become ON, light ones OFF. Light mode re-points them here.
// ponytail: light is applied after load, so a light page briefly flashes dark.
const ON = "(min-color-index: 0)", OFF = "not all and (min-color-index: 0)"
const light = localStorage.getItem("pluto-theme") === "light"
const isDark = new WeakMap() // rule -> was a dark rule (remembered so re-scans stay idempotent)
const apply = rules => {
    for (const r of rules) {
        if (r.media && r.media.mediaText.includes("min-color-index")) {
            if (!isDark.has(r)) isDark.set(r, !r.media.mediaText.startsWith("not"))
            r.media.mediaText = isDark.get(r) !== light ? ON : OFF
        }
        try { if (r.styleSheet) apply(r.styleSheet.cssRules); if (r.cssRules) apply(r.cssRules) } catch {}
    }
}
const applyAll = () => { for (const s of document.styleSheets) try { apply(s.cssRules) } catch {} }
if (light) {
    document.documentElement.style.colorScheme = "light"
    new MutationObserver(ms => ms.forEach(m => m.addedNodes.forEach(n => {
        if (n.tagName === "LINK" || n.tagName === "STYLE") { n.addEventListener("load", applyAll); applyAll() }
    }))).observe(document, { childList: true, subtree: true })
    applyAll(); window.addEventListener("load", applyAll)
}
const b = document.createElement("button")
b.textContent = light ? "☾" : "☀"
b.title = `Switch to ${light ? "dark" : "light"} theme`
b.style.cssText = "position:fixed;right:14px;top:14px;z-index:200;width:32px;height:32px;border-radius:50%;" +
    "border:1px solid var(--k-border);background:var(--k-cell);color:var(--k-fg);cursor:pointer;font-size:16px"
b.onclick = () => { localStorage.setItem("pluto-theme", light ? "dark" : "light"); location.reload() }
document.body.append(b)
