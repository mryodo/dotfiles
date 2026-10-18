#!/bin/bash

OUT="$HOME/todo.txt"

osascript <<'APPLESCRIPT' > /tmp/reminders.txt
tell application "Reminders"
    set output to ""
    
    repeat with r in reminders of default list
        set taskName to name of r
        
        if completed of r is false then
            set output to output & taskName & linefeed
        end if
    end repeat
    
    return output
end tell
APPLESCRIPT

cp /tmp/reminders.txt "$OUT"
