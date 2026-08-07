#!/usr/bin/env bash
file="/Users/mryodo/Documents/notes/trap.md"
dat=$(date +"%a %d %b %H:%M")

printf "\n\n"
read -r -p "  $(tput setaf 0)~>$(tput sgr0) " line

echo "- ○ $line  >  $dat" >> "$file"
kitten @ close-window --self
