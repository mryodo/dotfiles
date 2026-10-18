# .zshenv - Zsh environment configuration
# This file is sourced by all instances of zsh.
# It sets the ZDOTDIR variable to point to your custom configuration directory.

export ZDOTDIR="$HOME/.config/zsh-conf"

# Claude Code's shell snapshot copies zoxide's `cd` but not chpwd_functions,
# so zoxide's doctor fires falsely there. Real terminals keep the check.
[[ -n $CLAUDECODE ]] && export _ZO_DOCTOR=0
