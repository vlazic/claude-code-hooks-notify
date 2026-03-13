#!/usr/bin/env bash
# Claude Code hook: Subagent/Task completed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/hook-helper.sh"

# Read input
hook_read_input

# Configuration - platform-aware sound
if [ "$HOOK_OS" = "Darwin" ]; then
    SOUND="/System/Library/Sounds/Pop.aiff"
else
    SOUND="/usr/share/sounds/freedesktop/stereo/message.oga"
fi

# Extract subagent type
SUBAGENT_TYPE=$(hook_get_field ".subagent_type")

# Build messages
TITLE="Claude Code - $HOOK_PROJECT"
if [ -n "$SUBAGENT_TYPE" ]; then
    MESSAGE="$SUBAGENT_TYPE agent finished"
else
    MESSAGE="Subagent task complete"
fi
SPEAK_MSG="Agent done in $HOOK_PROJECT"

# Play sound, notify, and speak
hook_play_sound "$SOUND"
hook_notify "$TITLE" "$MESSAGE" "dialog-information" "low"
hook_speak "$SPEAK_MSG"

exit 0
