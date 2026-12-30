# `pluto [notebook.jl]`: Pluto with koda.css (marimo-style cells, nvim koda colours), vim keys in cells,
# and auto_reload_from_file so saving the notebook in nvim re-runs it.
using Pluto, Base64

const DIR = @__DIR__
dataurl(mime, s) = "data:$mime;charset=utf-8;base64," * base64encode(s)
# Default dark: Pluto, koda.css and CodeMirror switch on prefers-color-scheme, so bake those queries to dark,
# as markers theme.js can flip when the toggle picks light.
dark(s) = replace(s, "window.matchMedia(\"(prefers-color-scheme: dark)\").matches" => "(localStorage.getItem(\"pluto-theme\") !== \"light\")",
    "(prefers-color-scheme: dark)" => "(min-color-index: 0)", "(prefers-color-scheme: light)" => "not all and (min-color-index: 0)",
    "content=\"light dark\"" => "content=\"dark\"", "color-scheme: light dark" => "color-scheme: dark")

js = """
const l = document.createElement("style") // inline, not a data: <link>, so theme.js can read its rules
l.textContent = await (await fetch("$(dataurl("text/css", dark(read(joinpath(DIR, "theme.css"), String))))")).text()
document.head.append(l)
const no = () => false
export default () => ({ custom_editor_header_component: no, custom_welcome: no, custom_recent: no, custom_filepicker: no })
"""
js *= read(joinpath(DIR, "theme.js"), String)

# Serve a copy of Pluto's unbundled frontend, patched dark, whose CodeMirror import is our vim-enabled build.
# ponytail: overrides Pluto internals (frontend_directory), recheck on Pluto major updates.
let imports = Pluto.project_relative_path("frontend", "imports", "CodemirrorPlutoSetup.js")
    ver = match(r"codemirror-pluto-setup@([0-9.]+)", read(imports, String))[1]
    bundle = expanduser("~/.cache/pluto/cm-vim-$ver.js")
    vim = isfile(bundle)
    vim || @warn "No vim bundle for codemirror-pluto-setup $ver; run ~/.config/pluto/build-vim.sh"
    fe = expanduser("~/.cache/pluto/frontend-$(pkgversion(Pluto))-$(vim ? ver : "novim")-theme")
    if !isdir(fe)
        cp(Pluto.project_relative_path("frontend"), fe)
        chmod(fe, 0o755; recursive = true)  # package files are read-only
        for (root, _, files) in walkdir(fe), f in files
            endswith(f, r"\.(css|html|js)") && (p = joinpath(root, f); write(p, dark(read(p, String))))
        end
        if vim
            cp(bundle, joinpath(fe, "imports", "cm-vim.js"); force = true)
            write(joinpath(fe, "imports", "CodemirrorPlutoSetup.js"), "export * from \"./cm-vim.js\"\n")
        end
    end
    @eval Pluto frontend_directory(; allow_bundled::Bool = true) = $fe
    vim && (global js *= read(joinpath(DIR, "vim.js"), String))
end

Pluto.run(;
    injected_javascript_data_url = dataurl("text/javascript", js),
    auto_reload_from_file = true,
    (isempty(ARGS) ? () : (; notebook = ARGS[1]))...,
)
