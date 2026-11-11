#!/bin/zsh
# Ask the terminal for its background (OSC 11), pick koda-glade / koda-dark, then run slk.
cfg=~/.config/slk/config.toml
# kitty: ask via remote control (reliable); otherwise fall back to OSC 11
reply=$(kitten @ get-colors 2>/dev/null | awk '$1=="background"{print $2}')
if [[ $reply == \#?????? ]]; then
  reply="rgb:${reply[2,3]}/${reply[4,5]}/${reply[6,7]}"
else
  old=$(stty -g </dev/tty)
  stty raw -echo min 0 time 5 </dev/tty
  printf '\e]11;?\e\\' >/dev/tty
  reply=$(dd bs=64 count=1 2>/dev/null </dev/tty)
  stty $old </dev/tty
fi

theme=koda-glade
if [[ $reply =~ 'rgb:([0-9a-fA-F]{2})[0-9a-fA-F]*/([0-9a-fA-F]{2})[0-9a-fA-F]*/([0-9a-fA-F]{2})' ]]; then
  r=$((16#$match[1])) g=$((16#$match[2])) b=$((16#$match[3]))
  (( (r*299 + g*587 + b*114) / 1000 < 128 )) && theme=koda-dark
  # paint slk bg = terminal bg; ghostty background-opacity-cells keeps it see-through
  bg=$(printf '#%02X%02X%02X' $r $g $b)
  sed -i '' -E "s/^(background|surface_dark) = \"#.*\"/\1 = \"$bg\"/" ~/.config/slk/themes/$theme.toml
fi
sed -i '' -E "s/^theme = \"(sw1comm(-dark)?|sanzo|koda-(dark|glade)|ayugloom|everforest-(light|dark)|minischeme2-(light|dark))\"/theme = \"$theme\"/" $cfg
# slk-koda = slk v0.30.0 + transparent-bg.patch ("none" theme colors stay see-through)
exec ~/.local/bin/slk-koda "$@"
