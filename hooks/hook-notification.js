#!/usr/bin/env node
// Claude Code hook: Interaction needed

const { readInput, getField, playSound, notify, speak, getSoundPath } = require("./hook-helper");

async function main() {
  const { input, project } = await readInput();

  const sound = getSoundPath("Ping.aiff", "bell.oga", "Windows Critical Stop.wav");
  const icon = "dialog-warning";
  let urgency = "critical";

  const notificationType = getField(input, "notification_type");
  const toolName = getField(input, "tool_name");

  const title = `Claude Code - ${project}`;
  let message;
  let speakMsg;

  switch (notificationType) {
    case "permission_prompt":
      message = toolName ? `Permission needed for: ${toolName}` : "Permission required";
      speakMsg = `${project}, permission needed`;
      break;
    case "idle_prompt":
      message = "Waiting for your input";
      speakMsg = `Input needed in ${project}`;
      urgency = "normal";
      break;
    default:
      message = "Interaction needed";
      speakMsg = `${project}, interaction needed`;
      break;
  }

  playSound(sound);
  notify(title, message, icon, urgency);
  speak(speakMsg);
}

main().catch(() => process.exit(0));
