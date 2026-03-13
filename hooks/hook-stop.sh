#!/usr/bin/env bash
# Claude Code hook: Response completed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/hook-helper.sh"

# Read input and extract project
hook_read_input

# Configuration - platform-aware sound
if [ "$HOOK_OS" = "Darwin" ]; then
    SOUND="/System/Library/Sounds/Glass.aiff"
else
    SOUND="/usr/share/sounds/freedesktop/stereo/complete.oga"
fi

# Build messages
MESSAGE="Done in $HOOK_PROJECT"

# Play sound and speak
hook_play_sound "$SOUND"
hook_notify "Claude Code" "$MESSAGE" "dialog-information" "normal"
hook_speak "$MESSAGE"

exit 0
