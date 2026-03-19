#!/usr/bin/env node
// Claude Code hook: Response completed

const { readInput, playSound, notify, speak, getSoundPath } = require("./hook-helper");

async function main() {
  const { project } = await readInput();

  const sound = getSoundPath("Glass.aiff", "complete.oga", "Windows Notify.wav");
  const message = `Done in ${project}`;

  playSound(sound);
  notify("Claude Code", message, "dialog-information", "normal");
  speak(message);
}

main().catch(() => process.exit(0));
