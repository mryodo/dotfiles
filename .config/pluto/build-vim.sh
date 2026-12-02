#!/bin/sh
# Rebuild Pluto's CodeMirror bundle with @replit/codemirror-vim → ~/.cache/pluto/cm-vim-<ver>.js
# Re-run when Pluto bumps codemirror-pluto-setup (run.jl tells you).
set -e
imports=$(julia -e 'using Pluto; print(Pluto.project_relative_path("frontend", "imports", "CodemirrorPlutoSetup.js"))')
ver=$(grep -o 'codemirror-pluto-setup@[0-9.]*' "$imports" | cut -d@ -f2)
out=~/.cache/pluto/cm-vim-$ver.js
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT
git clone -q --depth 1 --branch "$ver" https://github.com/JuliaPluto/codemirror-pluto-setup "$tmp/cps"
cd "$tmp/cps"
echo 'export { vim, Vim, getCM } from "@replit/codemirror-vim"' >> src/basic-setup.ts
npm install --cache "$tmp/npm" --no-audit --no-fund --loglevel=error @replit/codemirror-vim
npx rollup src/basic-setup.ts -p typescript -p node-resolve -f es -o dist/vim.js --silent
mkdir -p ~/.cache/pluto && cp dist/vim.js "$out" && echo "built $out"
