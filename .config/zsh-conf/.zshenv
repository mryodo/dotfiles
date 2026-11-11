# Read by every zsh once ZDOTDIR is exported (i.e. all child shells).
# Claude Code's shell snapshot copies zoxide's `cd` but not chpwd_functions,
# so zoxide's doctor fires falsely there. Real terminals keep the check.
[[ -n $CLAUDECODE ]] && export _ZO_DOCTOR=0
. "$HOME/.mozbuild/env"
