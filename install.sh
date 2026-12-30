#!/bin/bash
# Fresh-machine setup. Safe to re-run.
# Prereq: SSH key for github.com (and codeberg) in ~/.ssh.
set -e
D="$HOME/dotfiles"

command -v brew >/dev/null || /bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"
eval "$(/opt/homebrew/bin/brew shellenv)"
brew bundle --file="$D/Brewfile"

cd "$D" && stow .
cp -n "$D"/fonts/*.ttf ~/Library/Fonts/ 2>/dev/null || true

clone() { [ -d "$2" ] || git clone "git@github.com:mryodo/$1.git" "$2" ${3:+-b $3}; }
clone nvim            ~/.config/nvim
clone amtui           ~/amtui
clone reminders-tui   ~/reminders-tui feat/vim-insert-mode
clone apple-music-tui ~/apple-music-tui
clone slk             ~/slk koda
clone rwth.nvim       ~/rwth.nvim

mkdir -p ~/.local/bin
# lsd (vkpdeveloper, Finder-like TUI) + leaf reader (DeepanshuMishraa/leaf) it opens docs in.
# Not brew lsd/leaf-markdown-viewer: same names, different tools; ~/.local/bin wins on PATH.
[ -x ~/.local/bin/lsd ] || curl -fsSL https://lsd.today/install.sh | sh
(cd ~/amtui         && go build -o ~/.local/bin/amtui .)
(cd ~/reminders-tui && go build -o ~/.local/bin/reminders-tui .)
(cd ~/slk           && go build -o ~/.local/bin/slk-koda ./cmd/slk)
(cd ~/apple-music-tui && cargo install --path . --root ~/.local)

# zathura: plugins must live in its lib dir; chrome.dylib = no titlebar + blur (loaded by zathura() in aliases.zsh)
for p in pdf-mupdf ps djvu cb; do ln -sf "$(brew --prefix zathura-$p)/lib$p.dylib" "$(brew --prefix zathura)/lib/zathura/lib$p.dylib"; done
(cd ~/.config/zathura && clang -dynamiclib -fobjc-arc -framework AppKit $(pkg-config --cflags --libs gtk+-3.0) chrome.m -o chrome.dylib)

nvim --headless +qa  # vim.pack installs plugins from nvim-pack-lock.json

cat <<'EOF'
Manual steps left:
  - security add-generic-password -s vdirsyncer -a a.s.savostyanov@gmail.com -w   (iCloud app password)
  - secrets not in repo: ~/.config/{vibez/config.json,webex-tui/client.yml,apple-music-tui/media-user-token}
  - ~/.local/bin/am (Apple Music CLI, installed by hand)
  - atuin login / gh auth login
  - Zen: start once, install Sine, quit, then ~/dotfiles/zen/install.sh
EOF
