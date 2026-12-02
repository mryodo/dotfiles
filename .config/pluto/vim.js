// Vim mode for Pluto cells. Needs the cm-vim bundle that run.jl swaps in for imports/CodemirrorPlutoSetup.js.
const { EditorView, StateEffect, Prec, vim } = await import(new URL("imports/CodemirrorPlutoSetup.js", document.baseURI))

// attach lazily on focus: cheaper than watching every DOM mutation, and it's the moment vim is first needed
document.addEventListener("focusin", (e) => {
    const view = EditorView.findFromDOM(e.target.closest?.("pluto-input .cm-editor"))
    if (!view || view.__vim) return
    view.__vim = true
    view.dispatch({ effects: StateEffect.appendConfig.of(Prec.highest(vim())) })
})
