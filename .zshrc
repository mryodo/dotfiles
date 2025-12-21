if [[ -f "/opt/homebrew/bin/brew" ]] then
  eval "$(/opt/homebrew/bin/brew shellenv)"
fi

# zinit setup
ZINIT_HOME="${XDG_DATA_HOME:-${HOME}/.local/share}/zinit/zinit.git"
if [ ! -d "$ZINIT_HOME" ]; then
   mkdir -p "$(dirname $ZINIT_HOME)"
   git clone https://github.com/zdharma-continuum/zinit.git "$ZINIT_HOME"
fi
source "${ZINIT_HOME}/zinit.zsh"

# oh-my-posh
# if [ "$TERM_PROGRAM" != "Apple_Terminal" ]; then
#   eval "$(oh-my-posh init zsh --config $HOME/.config/ohmyposh/frappe.omp.json)"
# fi
eval "$(starship init zsh)"

# zsh plugins
zinit light Aloxaf/fzf-tab
zinit light zdharma-continuum/fast-syntax-highlighting
zinit light zsh-users/zsh-completions
zinit light zsh-users/zsh-autosuggestions

# zsh snippets
zinit snippet OMZP::bun
#zinit snippet OMZP::gh
zinit snippet OMZP::command-not-found

# load completions
autoload -Uz compinit && compinit

zinit cdreplay -q

# bindings
bindkey -e
bindkey '^p' history-search-backward
bindkey '^n' history-search-forward
bindkey '^[w' kill-region

# history
HISTSIZE=5000
HISTFILE=~/.zsh_history
SAVEHIST=$HISTSIZE
HISTDUP=erase
setopt appendhistory
setopt sharehistory
setopt hist_ignore_space
setopt hist_ignore_all_dups
setopt hist_save_no_dups
setopt hist_ignore_dups
setopt hist_find_no_dups

# completion styling
zstyle ':completion:*' matcher-list 'm:{a-z}={A-Za-z}'
zstyle ':completion:*' list-colors "${(s.:.)LS_COLORS}"
zstyle ':completion:*' menu no
zstyle ':fzf-tab:complete:cd:*' fzf-preview 'eza -1 --icons -a --group-directories-first --git --color=always $realpath'
zstyle ':fzf-tab:complete:__zoxide_z:*' fzf-preview 'eza -1 --icons -a --group-directories-first --git --color=always $realpath'

# env vars
export EZA_CONFIG_DIR="$HOME/.config/eza"
export EDITOR=nvim

# opts
setopt auto_cd

export FZF_DEFAULT_OPTS=" \
--color=bg+:#313244,bg:#1E1E2E,spinner:#F5E0DC,hl:#F38BA8 \
--color=fg:#CDD6F4,header:#F38BA8,info:#CBA6F7,pointer:#F5E0DC \
--color=marker:#B4BEFE,fg+:#CDD6F4,prompt:#CBA6F7,hl+:#F38BA8 \
--color=selected-bg:#45475A \
--color=border:#6C7086,label:#CDD6F4"


#fzf
# export FZF_DEFAULT_OPTS="
# 	--color=fg:#908caa,bg:-1,hl:#ebbcba
# 	--color=fg+:#e0def4,bg+:#26233a,hl+:#ebbcba 
#   --color=border:#403d52,header:#31748f,gutter:#191724
# 	--color=spinner:#f6c177,info:#9ccfd8
# 	--color=pointer:#c4a7e7,marker:#eb6f92,prompt:#908caa"

#export FZF_DEFAULT_OPTS="
#	--color=fg:#908caa,bg:-1,hl:#fc9867
#	--color=fg+:#c1c0c0,bg+:#2d2a2e,hl+:#fc9867
#	--color=border:#727072,header:#78dce8,gutter:#19181a
#	--color=spinner:#ffd866,info:#78dce8
#	--color=pointer:#ab9df2,marker:#ff6188,prompt:#939293"
# export FZF_DEFAULT_OPTS="
#    --color=fg:#e5e9f0,bg:#3b4252,hl:#81a1c1
#    --color=fg+:#e5e9f0,bg+:#3b4252,hl+:#81a1c1
#    --color=info:#eacb8a,prompt:#bf6069,pointer:#b48dac
#    --color=marker:#a3be8b,spinner:#b48dac,header:#a3be8b"

#export FZF_DEFAULT_OPTS="
 #  --color fg:-1,bg:-1,hl:#268bd2,fg+:#073642,bg+:#073642,hl+:#268bd2
  #  --color info:#b58900,prompt:#b58900,pointer:#fdf6e3,marker:#fdf6e3,spinner:#b58900
  #"


# aliases
alias v="nvim"
alias vim="nvim"
alias lkjh="nvim"
# alias c="clear && /Users/mryodo/.cargo/bin/pokeget random --hide-name | fastfetch --file-raw -"
alias c="clear && fastfetch"
alias l="eza -lh --icons=auto --color=always" # long list
alias ls="eza --icons=auto --color=always" # short list
alias ll="eza -lha --icons=auto --sort=name --group-directories-first --color=always" # long list all
alias ld="eza -lhD --icons=auto --color=always" # long list dirs
alias lt="eza --icons=auto --tree --color=always" # list folder as tree
alias ...="cd ../.."
alias .3="cd ../../.."
alias .4="cd ../../../.."
alias .5="cd ../../../../.."
alias gr="/"
alias gd="cd ~/dots"
alias gdev="cd ~/repos"
alias lg="lazygit"
alias x="exit"

# bun
export BUN_INSTALL="$HOME/.bun"
export PATH="$BUN_INSTALL/bin:$PATH"

# tmux
#if command -v tmux &> /dev/null && [ -n "$PS1" ] && [[ ! "$TERM" =~ screen ]] && [[ ! "$TERM" =~ tmux ]] && [ -z "$TMUX" ]; then
#  exec tmux
#fi

# shell integrations
eval "$(zoxide init zsh)"
eval "$(fzf --zsh)"
eval "$(zoxide init --cmd cd zsh)"

#nerdfetch
#/Users/mryodo/.cargo/bin/pokeget random --hide-name | fastfetch --file-raw -
fastfetch

export PATH=$PATH:/Users/mryodo/.spicetify
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=#859289"

eval "$(mise activate)"

# bun completions
[ -s "/Users/mryodo/.bun/_bun" ] && source "/Users/mryodo/.bun/_bun"
export PATH="$HOME/.bun/bin:$PATH"


. "$HOME/.cargo/env"
