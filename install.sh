#!/usr/bin/env bash
set -euo pipefail

CLAUDE_DIR="$HOME/.claude"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HOOKS_SRC="$SCRIPT_DIR/hooks"
BACKUP_SUFFIX=".backup.$(date +%Y%m%d%H%M%S)"

echo "=== Claude Code Hooks Notify - Installer ==="
echo ""

#=============================================================================
# Check prerequisites
#=============================================================================
if ! command -v jq &>/dev/null; then
    echo "ERROR: jq is required but not installed."
    echo "  Linux:  sudo apt install jq"
    echo "  macOS:  brew install jq"
    exit 1
fi

OS="$(uname -s)"
if [ "$OS" = "Linux" ]; then
    for cmd in paplay notify-send; do
        if ! command -v "$cmd" &>/dev/null; then
            echo "WARNING: $cmd not found. Some features may not work."
            echo "  Install: sudo apt install pulseaudio-utils libnotify-bin"
        fi
    done
elif [ "$OS" = "Darwin" ]; then
    echo "macOS detected. Using native afplay, osascript, and say."
fi

if ! command -v curl &>/dev/null; then
    echo "WARNING: curl not found. OpenAI TTS will not work."
fi

if ! command -v mpv &>/dev/null; then
    echo "WARNING: mpv not found. OpenAI TTS playback will not work."
    echo "  Linux:  sudo apt install mpv"
    echo "  macOS:  brew install mpv"
fi

echo ""

#=============================================================================
# Copy hook files
#=============================================================================
mkdir -p "$CLAUDE_DIR"

for hook_file in hook-helper.sh hook-notification.sh hook-stop.sh hook-subagent-stop.sh; do
    if [ -f "$CLAUDE_DIR/$hook_file" ]; then
        echo "WARNING: $CLAUDE_DIR/$hook_file already exists."
        read -p "  Overwrite? [y/N] " -n 1 -r
        echo
        if [[ ! $REPLY =~ ^[Yy]$ ]]; then
            echo "  Skipping $hook_file"
            continue
        fi
        cp "$CLAUDE_DIR/$hook_file" "$CLAUDE_DIR/$hook_file$BACKUP_SUFFIX"
        echo "  Backed up to $hook_file$BACKUP_SUFFIX"
    fi
    cp "$HOOKS_SRC/$hook_file" "$CLAUDE_DIR/$hook_file"
    chmod +x "$CLAUDE_DIR/$hook_file"
    echo "  Installed $hook_file"
done

echo ""

#=============================================================================
# Merge hooks into settings.json
#=============================================================================
HOOKS_JSON=$(sed "s|__HOME__|$HOME|g" "$SCRIPT_DIR/settings-hooks.json")

if [ ! -f "$SETTINGS_FILE" ]; then
    echo '{}' | jq --argjson hooks "$HOOKS_JSON" '.hooks = $hooks' > "$SETTINGS_FILE"
    echo "Created $SETTINGS_FILE with hooks configuration."
else
    # Validate existing JSON
    if ! jq empty "$SETTINGS_FILE" 2>/dev/null; then
        echo "ERROR: $SETTINGS_FILE is not valid JSON. Please fix it manually."
        exit 1
    fi

    # Backup and merge
    cp "$SETTINGS_FILE" "$SETTINGS_FILE$BACKUP_SUFFIX"
    echo "Backed up settings to settings.json$BACKUP_SUFFIX"

    jq --argjson hooks "$HOOKS_JSON" '.hooks = ((.hooks // {}) * $hooks)' \
        "$SETTINGS_FILE$BACKUP_SUFFIX" > "$SETTINGS_FILE.tmp" \
        && mv "$SETTINGS_FILE.tmp" "$SETTINGS_FILE"
    echo "Merged hooks into $SETTINGS_FILE"
fi

#=============================================================================
# Done
#=============================================================================
echo ""
echo "=== Installation Complete ==="
echo ""
echo "Configuration (edit $CLAUDE_DIR/hook-helper.sh):"
echo "  HOOK_ENABLE_SOUND        = false  (set true for sound alerts)"
echo "  HOOK_SHOW_NOTIFICATION   = false  (set true for desktop notifications)"
echo "  HOOK_ENABLE_TTS          = true   (text-to-speech enabled)"
echo "  HOOK_TTS_ENGINE          = openai (or: espeak)"
echo ""
echo "For OpenAI TTS, set your API key in your shell profile:"
echo "  export OPENAI_API_KEY='sk-...'"
echo ""
echo "Or switch to free local TTS:"
echo "  Set HOOK_TTS_ENGINE=espeak in hook-helper.sh"
