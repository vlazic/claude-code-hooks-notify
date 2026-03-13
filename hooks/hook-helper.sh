#!/usr/bin/env bash
# Claude Code Hook Helper Library
# Source this file in hook scripts for common functionality

#=============================================================================
# FEATURE FLAGS - Modify these to enable/disable features globally
#=============================================================================
HOOK_SHOW_NOTIFICATION=${HOOK_SHOW_NOTIFICATION:-false}
HOOK_ENABLE_TTS=${HOOK_ENABLE_TTS:-true}
HOOK_ENABLE_SOUND=${HOOK_ENABLE_SOUND:-false}
HOOK_TTS_ENGINE="${HOOK_TTS_ENGINE:-openai}"  # openai or espeak

#=============================================================================
# OPENAI TTS CONFIGURATION
#=============================================================================
HOOK_OPENAI_API_KEY="${OPENAI_API_KEY:-}"
HOOK_OPENAI_MODEL="${HOOK_OPENAI_MODEL:-tts-1}"
HOOK_OPENAI_VOICE="${HOOK_OPENAI_VOICE:-alloy}"

#=============================================================================
# ESPEAK CONFIGURATION (fallback)
#=============================================================================
HOOK_ESPEAK_VOICE="${HOOK_ESPEAK_VOICE:-en-us}"
HOOK_ESPEAK_SPEED="${HOOK_ESPEAK_SPEED:-200}"

#=============================================================================
# PLATFORM DETECTION
#=============================================================================
HOOK_OS="$(uname -s)"

#=============================================================================
# GLOBAL VARIABLES (set by hook_read_input)
#=============================================================================
HOOK_INPUT=""
HOOK_CWD=""
HOOK_PROJECT=""

#=============================================================================
# FUNCTIONS
#=============================================================================

# Read JSON input from stdin and extract common fields
# Sets: HOOK_INPUT, HOOK_CWD, HOOK_PROJECT
hook_read_input() {
    HOOK_INPUT=$(cat)
    HOOK_CWD=$(echo "$HOOK_INPUT" | jq -r '.cwd // empty')

    if [ -n "$HOOK_CWD" ]; then
        HOOK_PROJECT=$(basename "$HOOK_CWD")
    else
        HOOK_PROJECT="unknown"
    fi
}

# Extract a field from the JSON input
# Usage: value=$(hook_get_field ".notification_type")
hook_get_field() {
    local field="$1"
    echo "$HOOK_INPUT" | jq -r "${field} // empty"
}

# Play a sound file (non-blocking, fails silently)
# Usage: hook_play_sound "/path/to/sound.oga"
hook_play_sound() {
    local sound_file="$1"

    [ "$HOOK_ENABLE_SOUND" != true ] && return 0

    if [ "$HOOK_OS" = "Darwin" ]; then
        if [ -f "$sound_file" ]; then
            afplay "$sound_file" &>/dev/null &
        fi
    else
        if command -v paplay &>/dev/null && [ -f "$sound_file" ]; then
            paplay "$sound_file" &>/dev/null &
        fi
    fi
}

# Show desktop notification (fails silently)
# Usage: hook_notify "Title" "Message" "icon-name" "urgency"
hook_notify() {
    local title="$1"
    local message="$2"
    local icon="${3:-dialog-information}"
    local urgency="${4:-normal}"

    [ "$HOOK_SHOW_NOTIFICATION" != true ] && return 0

    if [ "$HOOK_OS" = "Darwin" ]; then
        osascript -e "display notification \"$message\" with title \"$title\"" &>/dev/null
    elif command -v notify-send &>/dev/null; then
        notify-send \
            --urgency="$urgency" \
            --icon="$icon" \
            --app-name="Claude Code" \
            "$title" \
            "$message" &>/dev/null
    fi
}

# OpenAI TTS (non-blocking, fails silently)
hook_speak_openai() {
    local message="$1"
    local tmp_file

    [ -z "$HOOK_OPENAI_API_KEY" ] && return 0

    tmp_file=$(mktemp --suffix=.mp3 2>/dev/null || mktemp -t speech.mp3)

    # Call OpenAI TTS API
    curl -s "https://api.openai.com/v1/audio/speech" \
        -H "Authorization: Bearer $HOOK_OPENAI_API_KEY" \
        -H "Content-Type: application/json" \
        -d "{\"model\":\"$HOOK_OPENAI_MODEL\",\"input\":\"$message\",\"voice\":\"$HOOK_OPENAI_VOICE\"}" \
        -o "$tmp_file" 2>/dev/null

    # Play with mpv (paplay doesn't support MP3) and cleanup
    if [ -f "$tmp_file" ] && [ -s "$tmp_file" ]; then
        mpv --no-video --really-quiet "$tmp_file" &>/dev/null
        rm -f "$tmp_file"
    else
        rm -f "$tmp_file"
    fi
}

# espeak / say TTS (fallback, non-blocking, fails silently)
hook_speak_espeak() {
    local message="$1"

    if [ "$HOOK_OS" = "Darwin" ]; then
        say "$message" &>/dev/null
    elif command -v espeak &>/dev/null; then
        espeak -v "$HOOK_ESPEAK_VOICE" -s "$HOOK_ESPEAK_SPEED" "$message" &>/dev/null
    fi
}

# Text-to-speech dispatcher (non-blocking)
# Usage: hook_speak "Done in myproject"
hook_speak() {
    local message="$1"

    [ "$HOOK_ENABLE_TTS" != true ] && return 0

    case "$HOOK_TTS_ENGINE" in
        openai)
            hook_speak_openai "$message" &
            ;;
        espeak|*)
            hook_speak_espeak "$message" &
            ;;
    esac
}
