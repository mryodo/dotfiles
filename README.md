# dotfiles

GNU stow tree mirroring `$HOME`. Files in `~` are symlinks into this repo, so edit them in place and then:

    cd ~/dotfiles && git add -A && git commit -m ... && git push

- New machine: `git clone git@codeberg.org:mryodo/dotfiles.git ~/dotfiles && ~/dotfiles/install.sh`
- New brew package: `brew bundle dump --force --file=~/dotfiles/Brewfile`
- New config dir: `mv ~/.config/foo ~/dotfiles/.config/ && cd ~/dotfiles && stow .`

These live in their own repos, cloned by `install.sh`: `mryodo/nvim` (→ `~/.config/nvim`), amtui, reminders-tui, apple-music-tui, slk (branch `koda` → `slk-koda`), rwth.nvim.
Edited nvim plugins live on the `mryodo` branch of forks (pdftui, checkmate.nvim, pyrepl.nvim). Never edit `~/.local/share/nvim/site/pack` directly.

Zen browser config (profile CSS, safari-zen mod, user.js) is in `zen/`, not stowed; see `zen/README.md`.
