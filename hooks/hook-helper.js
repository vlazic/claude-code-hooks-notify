// Claude Code Hook Helper Library
// Cross-platform support for macOS, Linux, and Windows

const { spawn, execFile } = require("child_process");
const path = require("path");
const os = require("os");
const fs = require("fs");
const crypto = require("crypto");
const https = require("https");

// =============================================================================
// FEATURE FLAGS
// =============================================================================
const config = {
  enableSound: process.env.HOOK_ENABLE_SOUND === "true",
  showNotification: process.env.HOOK_SHOW_NOTIFICATION === "true",
  enableTts: process.env.HOOK_ENABLE_TTS !== "false", // default true
  ttsEngine: process.env.HOOK_TTS_ENGINE || "openai",
  openaiApiKey: process.env.OPENAI_API_KEY || "",
  openaiModel: process.env.HOOK_OPENAI_MODEL || "tts-1",
  openaiVoice: process.env.HOOK_OPENAI_VOICE || "alloy",
  espeakVoice: process.env.HOOK_ESPEAK_VOICE || "en-us",
  espeakSpeed: process.env.HOOK_ESPEAK_SPEED || "200",
};

// =============================================================================
// PLATFORM
// =============================================================================
const platform = process.platform; // 'win32', 'darwin', 'linux'

// =============================================================================
// HELPERS
// =============================================================================

function sanitizeForPowerShell(str) {
  return String(str).replace(/'/g, "''");
}

function spawnDetached(cmd, args) {
  try {
    const child = spawn(cmd, args, {
      detached: true,
      stdio: "ignore",
      windowsHide: true,
    });
    child.unref();
  } catch {
    // fail silently
  }
}

// =============================================================================
// READ INPUT
// =============================================================================

function readInput() {
  return new Promise((resolve) => {
    let data = "";
    process.stdin.setEncoding("utf8");
    process.stdin.on("data", (chunk) => (data += chunk));
    process.stdin.on("end", () => {
      try {
        const input = JSON.parse(data);
        const cwd = input.cwd || "";
        const project = cwd ? path.basename(cwd) : "unknown";
        resolve({ input, cwd, project });
      } catch {
        resolve({ input: {}, cwd: "", project: "unknown" });
      }
    });
    // Handle no stdin
    process.stdin.on("error", () => {
      resolve({ input: {}, cwd: "", project: "unknown" });
    });
    process.stdin.resume();
  });
}

function getField(input, field) {
  const parts = field.replace(/^\./, "").split(".");
  let value = input;
  for (const part of parts) {
    if (value == null) return "";
    value = value[part];
  }
  return value || "";
}

// =============================================================================
// SOUND
// =============================================================================

function playSound(soundFile) {
  if (!config.enableSound) return;
  if (!soundFile) return;

  try {
    if (platform === "darwin") {
      if (fs.existsSync(soundFile)) {
        spawnDetached("afplay", [soundFile]);
      }
    } else if (platform === "win32") {
      if (fs.existsSync(soundFile)) {
        spawnDetached("powershell", [
          "-NoProfile",
          "-Command",
          `(New-Object Media.SoundPlayer '${sanitizeForPowerShell(soundFile)}').PlaySync()`,
        ]);
      }
    } else {
      if (fs.existsSync(soundFile)) {
        spawnDetached("paplay", [soundFile]);
      }
    }
  } catch {
    // fail silently
  }
}

// =============================================================================
// NOTIFICATIONS
// =============================================================================

function notify(title, message, icon, urgency) {
  if (!config.showNotification) return;

  icon = icon || "dialog-information";
  urgency = urgency || "normal";

  try {
    if (platform === "darwin") {
      spawnDetached("osascript", [
        "-e",
        `display notification "${message}" with title "${title}"`,
      ]);
    } else if (platform === "win32") {
      const psScript = `
[void][System.Reflection.Assembly]::LoadWithPartialName('System.Windows.Forms')
$n = New-Object System.Windows.Forms.NotifyIcon
$n.Icon = [System.Drawing.SystemIcons]::Information
$n.Visible = $true
$n.ShowBalloonTip(5000, '${sanitizeForPowerShell(title)}', '${sanitizeForPowerShell(message)}', 'Info')
Start-Sleep -Seconds 6
$n.Dispose()`;
      spawnDetached("powershell", ["-NoProfile", "-Command", psScript]);
    } else {
      spawnDetached("notify-send", [
        `--urgency=${urgency}`,
        `--icon=${icon}`,
        "--app-name=Claude Code",
        title,
        message,
      ]);
    }
  } catch {
    // fail silently
  }
}

// =============================================================================
// TEXT-TO-SPEECH
// =============================================================================

function speakOpenai(message) {
  if (!config.openaiApiKey) return;

  const tmpFile = path.join(
    os.tmpdir(),
    `claude-tts-${crypto.randomUUID()}.mp3`
  );

  const postData = JSON.stringify({
    model: config.openaiModel,
    input: message,
    voice: config.openaiVoice,
  });

  const req = https.request(
    {
      hostname: "api.openai.com",
      path: "/v1/audio/speech",
      method: "POST",
      headers: {
        Authorization: `Bearer ${config.openaiApiKey}`,
        "Content-Type": "application/json",
        "Content-Length": Buffer.byteLength(postData),
      },
    },
    (res) => {
      const fileStream = fs.createWriteStream(tmpFile);
      res.pipe(fileStream);
      fileStream.on("finish", () => {
        fileStream.close();
        // Play the mp3 and clean up
        try {
          const player = spawn("mpv", ["--no-video", "--really-quiet", tmpFile], {
            stdio: "ignore",
            windowsHide: true,
          });
          player.on("close", () => {
            try { fs.unlinkSync(tmpFile); } catch { /* ignore */ }
          });
          player.on("error", () => {
            try { fs.unlinkSync(tmpFile); } catch { /* ignore */ }
          });
        } catch {
          try { fs.unlinkSync(tmpFile); } catch { /* ignore */ }
        }
      });
    }
  );

  req.on("error", () => {
    // fail silently
  });

  req.write(postData);
  req.end();
}

function speakLocal(message) {
  try {
    if (platform === "darwin") {
      spawnDetached("say", [message]);
    } else if (platform === "win32") {
      spawnDetached("powershell", [
        "-NoProfile",
        "-Command",
        `Add-Type -AssemblyName System.Speech; (New-Object System.Speech.Synthesis.SpeechSynthesizer).Speak('${sanitizeForPowerShell(message)}')`,
      ]);
    } else {
      spawnDetached("espeak", [
        "-v",
        config.espeakVoice,
        "-s",
        config.espeakSpeed,
        message,
      ]);
    }
  } catch {
    // fail silently
  }
}

function speak(message) {
  if (!config.enableTts) return;

  if (config.ttsEngine === "openai") {
    speakOpenai(message);
  } else {
    speakLocal(message);
  }
}

// =============================================================================
// SOUND FILE PATHS
// =============================================================================

function getSoundPath(macFile, linuxFile, winFile) {
  if (platform === "darwin") {
    return `/System/Library/Sounds/${macFile}`;
  } else if (platform === "win32") {
    const windir = process.env.WINDIR || "C:\\Windows";
    return path.join(windir, "Media", winFile);
  } else {
    return `/usr/share/sounds/freedesktop/stereo/${linuxFile}`;
  }
}

module.exports = {
  config,
  platform,
  readInput,
  getField,
  playSound,
  notify,
  speak,
  getSoundPath,
};
