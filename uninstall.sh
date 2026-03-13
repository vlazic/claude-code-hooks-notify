#!/usr/bin/env bash
set -euo pipefail

CLAUDE_DIR="$HOME/.claude"
SETTINGS_FILE="$CLAUDE_DIR/settings.json"
BACKUP_SUFFIX=".backup.$(date +%Y%m%d%H%M%S)"

echo "=== Claude Code Hooks Notify - Uninstaller ==="
echo ""

# Remove hook files
for hook_file in hook-helper.sh hook-notification.sh hook-stop.sh hook-subagent-stop.sh; do
    if [ -f "$CLAUDE_DIR/$hook_file" ]; then
        rm "$CLAUDE_DIR/$hook_file"
        echo "  Removed $hook_file"
    fi
done

# Remove hooks from settings.json
if [ -f "$SETTINGS_FILE" ] && command -v jq &>/dev/null; then
    cp "$SETTINGS_FILE" "$SETTINGS_FILE$BACKUP_SUFFIX"
    jq '
        del(.hooks.Stop) |
        del(.hooks.Notification) |
        del(.hooks.SubagentStop) |
        if .hooks == {} then del(.hooks) else . end
    ' "$SETTINGS_FILE$BACKUP_SUFFIX" > "$SETTINGS_FILE.tmp" \
        && mv "$SETTINGS_FILE.tmp" "$SETTINGS_FILE"
    echo "  Removed hooks from settings.json (backup: settings.json$BACKUP_SUFFIX)"
fi

echo ""
echo "Uninstall complete."
