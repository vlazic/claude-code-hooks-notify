#!/usr/bin/env bash
# Claude Code hook: Interaction needed

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
source "$SCRIPT_DIR/hook-helper.sh"

# Read input
hook_read_input

# Configuration - platform-aware sound
if [ "$HOOK_OS" = "Darwin" ]; then
    SOUND="/System/Library/Sounds/Ping.aiff"
else
    SOUND="/usr/share/sounds/freedesktop/stereo/bell.oga"
fi
ICON="dialog-warning"
URGENCY="critical"

# Extract notification details
NOTIFICATION_TYPE=$(hook_get_field ".notification_type")
TOOL_NAME=$(hook_get_field ".tool_name")

# Build message based on type
TITLE="Claude Code - $HOOK_PROJECT"
case "$NOTIFICATION_TYPE" in
    "permission_prompt")
        if [ -n "$TOOL_NAME" ]; then
            MESSAGE="Permission needed for: $TOOL_NAME"
        else
            MESSAGE="Permission required"
        fi
        SPEAK_MSG="$HOOK_PROJECT, permission needed"
        ;;
    "idle_prompt")
        MESSAGE="Waiting for your input"
        SPEAK_MSG="Input needed in $HOOK_PROJECT"
        URGENCY="normal"
        ;;
    *)
        MESSAGE="Interaction needed"
        SPEAK_MSG="$HOOK_PROJECT, interaction needed"
        ;;
esac

# Play sound, notify, and speak
hook_play_sound "$SOUND"
hook_notify "$TITLE" "$MESSAGE" "$ICON" "$URGENCY"
hook_speak "$SPEAK_MSG"

exit 0
