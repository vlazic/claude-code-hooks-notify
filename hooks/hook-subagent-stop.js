#!/usr/bin/env node
// Claude Code hook: Subagent/Task completed

const { readInput, getField, playSound, notify, speak, getSoundPath } = require("./hook-helper");

async function main() {
  const { input, project } = await readInput();

  const sound = getSoundPath("Pop.aiff", "message.oga", "Windows Balloon.wav");

  const subagentType = getField(input, "subagent_type");

  const title = `Claude Code - ${project}`;
  const message = subagentType ? `${subagentType} agent finished` : "Subagent task complete";
  const speakMsg = `Agent done in ${project}`;

  playSound(sound);
  notify(title, message, "dialog-information", "low");
  speak(speakMsg);
}

main().catch(() => process.exit(0));
