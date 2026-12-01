#!/usr/bin/env node
// One-command install: npx claude-autoshutdown
// Adds this repo as a Claude Code plugin marketplace, then installs the plugin from it.
const { spawnSync } = require('node:child_process');

// Commands are fixed strings, so running them through the shell is safe (needed to find claude.cmd on Windows).
const run = (cmd, quiet) => spawnSync(cmd, { shell: true, stdio: quiet ? 'ignore' : 'inherit' }).status;

if (run('claude --version', true) !== 0) {
  console.error('Claude Code is not installed or not on PATH. Install it first: https://claude.com/claude-code');
  process.exit(1);
}

// Fails harmlessly when the marketplace was added before; the install below still runs.
run('claude plugin marketplace add nischal-masand/claude-autoshutdown');
if (run('claude plugin install autoshutdown@autoshutdown') !== 0) process.exit(1);

console.log('\nInstalled. Restart Claude Code, then type /sleep-when-done or /shutdown-when-done in any session.');
