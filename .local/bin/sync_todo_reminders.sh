set -euo pipefail

TODO_FILE="${1:-$HOME/Documents/notes/todo.md}"
REMINDERS_LIST="${REMINDERS_LIST:-todo.md}"   # override with env var if you like

if [[ ! -f "$TODO_FILE" ]]; then
  echo "Error: '$TODO_FILE' not found." >&2
  exit 1
fi

# ── Ensure the Reminders list exists ────────────────────────────────────────
osascript <<EOF
tell application "Reminders"
  if not (exists list "$REMINDERS_LIST") then
    make new list with properties {name:"$REMINDERS_LIST"}
  end if
end tell
EOF

# ── Parse todo.md and sync each checkbox item ────────────────────────────────
while IFS= read -r line; do
  # Match checkmate.nvim checkbox patterns:  - ○ task  or  - ✔ task
  # echo $line
  # if [[ "$line" =~ ^[[:space:]]*-[[:space:]](x|[[:space:]])[[:space:]](.+)$ ]]; then
  if  [[ "$line" == *"- [x]"* ]] || [[ "$line" == *"-[ ]"* ]]; then
    # state="${BASH_REMATCH[1]}"
    # task="${BASH_REMATCH[2]}"
    # echo $state 
    # echo $task
    line="${line#"${line%%[! ]*}"}"
    state="${line:0:4}"
    task="${line:5}"
    echo $line
    [[ -z "$task" ]] && continue

    if [[ "$state" == "○" ]]; then
      # Unchecked — add if missing, ensure not completed
      osascript <<EOF
tell application "Reminders"
  set theList to list "$REMINDERS_LIST"
  set taskName to "$task"
  -- Check if reminder already exists
  set existingReminders to (reminders in theList whose name is taskName)
  if (count of existingReminders) is 0 then
    make new reminder in theList with properties {name:taskName, completed:false}
  else
    set completed of item 1 of existingReminders to false
  end if
end tell
EOF
  fi
  fi
done < "$TODO_FILE"

echo "✓ Synced '$TODO_FILE' → Reminders list '$REMINDERS_LIST'"


