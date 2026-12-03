#!/usr/bin/env node
// One-command install: npx whendone
// Adds this repo as a Claude Code plugin marketplace, then installs the plugin from it.
const { spawnSync } = require('node:child_process');

// Commands are fixed strings, so running them through the shell is safe (needed to find claude.cmd on Windows).
const run = (cmd, quiet) => spawnSync(cmd, { shell: true, stdio: quiet ? 'ignore' : 'inherit' }).status;

if (run('claude --version', true) !== 0) {
  console.error('Claude Code is not installed or not on PATH. Install it first: https://claude.com/claude-code');
  process.exit(1);
}

// Fails harmlessly when the marketplace was added before; the update then fetches its latest version.
run('claude plugin marketplace add nischal-masand/whendone');
run('claude plugin marketplace update whendone');
// One plugin per system: their hooks call PowerShell on Windows and sh on a Mac
const plugin = process.platform === 'darwin' ? 'whendone-mac' : 'whendone';
if (run(`claude plugin install ${plugin}@whendone`) !== 0) process.exit(1);
// Running npx whendone again also upgrades an older install (a no-op when it is current)
run(`claude plugin update ${plugin}@whendone`);

console.log('\nInstalled. Restart Claude Code, then type /whendone-sleep or /whendone-shutdown in any session.');
console.log('Add push to save your work to git first: /whendone-sleep push');
