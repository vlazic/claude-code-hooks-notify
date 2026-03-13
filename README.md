# Claude Code Hooks Notify

Sound alerts, desktop notifications, and text-to-speech for Claude Code events — get notified when tasks complete, permissions are needed, or subagents finish.

## Features

- **Sound alerts** — system sounds via PulseAudio (Linux) or afplay (macOS)
- **Desktop notifications** — notify-send (Linux) or osascript (macOS)
- **Text-to-speech** — OpenAI TTS API (high quality) or espeak/say (free, local)
- **Three hook events:**
  - `Stop` — Claude finished a response
  - `Notification` — permission prompt or waiting for input
  - `SubagentStop` — a subagent/task completed

## Quick Install

```bash
git clone https://github.com/YOUR_USERNAME/claude-code-hooks-notify.git
cd claude-code-hooks-notify
./install.sh
```

The installer will:
1. Copy hook scripts to `~/.claude/`
2. Merge hook configuration into `~/.claude/settings.json` (with backup)
3. Check for required/optional dependencies

## Prerequisites

### Required

- [jq](https://jqlang.github.io/jq/) — JSON processing (used by installer and hooks)
- [Claude Code CLI](https://docs.anthropic.com/en/docs/claude-code)

### Linux

| Package | Purpose | Install |
|---------|---------|---------|
| `pulseaudio-utils` | Sound playback (paplay) | `sudo apt install pulseaudio-utils` |
| `libnotify-bin` | Desktop notifications | `sudo apt install libnotify-bin` |
| `espeak` | Free local TTS | `sudo apt install espeak` |
| `mpv` | OpenAI TTS playback | `sudo apt install mpv` |
| `curl` | OpenAI TTS API calls | `sudo apt install curl` |

### macOS

Native tools are used automatically: `afplay`, `osascript`, `say`.

For OpenAI TTS: install `mpv` via `brew install mpv`.

## Configuration

After installation, edit `~/.claude/hook-helper.sh` to customize behavior:

### Feature Flags

| Variable | Default | Description |
|----------|---------|-------------|
| `HOOK_ENABLE_SOUND` | `false` | Play system sounds on events |
| `HOOK_SHOW_NOTIFICATION` | `false` | Show desktop notifications |
| `HOOK_ENABLE_TTS` | `true` | Enable text-to-speech announcements |
| `HOOK_TTS_ENGINE` | `openai` | TTS engine: `openai` or `espeak` |

### OpenAI TTS Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `HOOK_OPENAI_MODEL` | `tts-1` | Model (`tts-1` or `tts-1-hd`) |
| `HOOK_OPENAI_VOICE` | `alloy` | Voice: alloy, echo, fable, onyx, nova, shimmer |

Set your API key in your shell profile (`~/.bashrc` or `~/.zshrc`):

```bash
export OPENAI_API_KEY="sk-..."
```

### Espeak Settings

| Variable | Default | Description |
|----------|---------|-------------|
| `HOOK_ESPEAK_VOICE` | `en-us` | Voice/language |
| `HOOK_ESPEAK_SPEED` | `200` | Words per minute |

All settings can also be overridden via environment variables without editing the file.

## How It Works

[Claude Code hooks](https://docs.anthropic.com/en/docs/claude-code/hooks) run shell commands in response to lifecycle events. This project installs three hook scripts that Claude Code calls automatically:

1. **hook-stop.sh** — plays a completion sound and says "Done in [project]"
2. **hook-notification.sh** — plays an alert sound and announces what's needed (permission, input)
3. **hook-subagent-stop.sh** — plays a message sound and says "Agent done in [project]"

Each hook reads JSON context from stdin (provided by Claude Code), extracts the project name and event details, then triggers the configured combination of sound, notification, and TTS.

All functions fail silently if dependencies are missing — you won't get errors, just no output for that feature.

### Hook Input Format

Claude Code passes JSON on stdin to each hook:

```json
{
  "cwd": "/path/to/project",
  "notification_type": "permission_prompt",
  "tool_name": "Bash",
  "subagent_type": "Explore"
}
```

## Uninstall

```bash
cd claude-code-hooks-notify
./uninstall.sh
```

This removes the hook scripts and cleans up `settings.json` (with backup).

## License

[MIT](LICENSE)
