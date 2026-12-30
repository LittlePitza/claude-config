import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtempSync, writeFileSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { join } from 'node:path';
import { evaluate } from './guard.mjs';

const bash = (command) => evaluate({ tool_name: 'Bash', tool_input: { command } });
const ps = (command) => evaluate({ tool_name: 'PowerShell', tool_input: { command } });
const decision = (result) => result?.decision ?? 'allow';

test('denies launching Chromium-based browsers', () => {
  for (const command of [
    'msedge https://localhost:3000',
    'start chrome http://localhost:5173',
    'cmd /c start "" msedge.exe',
    '& "C:\\Program Files (x86)\\Microsoft\\Edge\\Application\\msedge.exe" --headless',
    'npx playwright test',
    'npx playwright test --project=chromium',
    'node -e "require(\'playwright\').chromium.launch()"',
    'npx lighthouse http://localhost:3000',
    'cd app && npx playwright codegen',
  ]) assert.equal(decision(bash(command)), 'deny', command);
  assert.equal(decision(ps('Start-Process msedge -ArgumentList "http://localhost:3000"')), 'deny');
});

test('allows WebKit and text that only mentions browsers', () => {
  for (const command of [
    'node "~/Documents/GitHub/md/6-laboratorio/capturas-webkit/webkit.cjs" http://localhost:3109',
    'npx playwright install webkit',
    'grep -rn chrome src/',
    'rg "playwright" package.json',
    'git log --oneline -- e2e/chromium.spec.js',
    'git commit -m "docs: explain why chrome is not used"',
    'echo chromium',
  ]) assert.equal(decision(bash(command)), 'allow', command);
});

test('denies killing processes by name', () => {
  assert.equal(decision(bash('taskkill /F /IM node.exe')), 'deny');
  assert.equal(decision(ps('Stop-Process -Name node -Force')), 'deny');
  assert.equal(decision(ps('Get-Process node | Stop-Process')), 'deny');
  assert.equal(decision(bash('pkill -f vite')), 'deny');
  assert.equal(decision(ps('Stop-Process -Id 4242')), 'allow');
  assert.equal(decision(bash('taskkill /PID 4242 /F')), 'allow');
});

test('denies bypassing git hooks and AI attribution', () => {
  assert.equal(decision(bash('git commit --no-verify -m "fix: x"')), 'deny');
  assert.equal(decision(bash('git -c core.hooksPath=/dev/null commit -m "fix: x"')), 'deny');
  assert.equal(decision(bash('git commit -m "fix: x\n\nCo-Authored-By: Someone <a@b.c>"')), 'deny');
  assert.equal(decision(bash('git commit -m "fix(api): handle empty list"')), 'allow');
});

test('asks before destructive commands', () => {
  for (const command of [
    'rm -rf node_modules',
    'git push --force origin main',
    'git push -f',
    'git reset --hard HEAD~1',
    'git clean -fd',
    'git checkout -- .',
    'git branch -D feat/old',
    'sqlcmd -Q "DROP TABLE dbo.tickets"',
    'sqlcmd -Q "TRUNCATE TABLE dbo.logs"',
    'sqlcmd -Q "DELETE FROM dbo.users"',
    'docker compose down -v',
    'npm publish',
  ]) assert.equal(decision(bash(command)), 'ask', command);
  assert.equal(decision(ps('Remove-Item -Recurse -Force C:\\repos\\app\\dist')), 'ask');
});

test('lets routine commands through', () => {
  for (const command of [
    'rm -rf "C:/Users/x/AppData/Local/Temp/claude/abc/scratchpad/out"',
    'git push origin feat/x',
    'git push --set-upstream origin feat/x',
    'git reset --soft HEAD~1',
    'git status && git diff --stat',
    'sqlcmd -Q "DELETE FROM dbo.drafts WHERE id = 3"',
    'docker compose down',
    'pnpm install --frozen-lockfile && pnpm build',
  ]) assert.equal(decision(bash(command)), 'allow', command);
});

test('asks before reading or editing .env files, not examples', () => {
  assert.equal(decision(evaluate({ tool_name: 'Read', tool_input: { file_path: 'C:/repo/.env' } })), 'ask');
  assert.equal(decision(evaluate({ tool_name: 'Edit', tool_input: { file_path: '/repo/.env.local' } })), 'ask');
  assert.equal(decision(bash('cat .env')), 'ask');
  assert.equal(decision(evaluate({ tool_name: 'Read', tool_input: { file_path: 'C:/repo/.env.example' } })), 'allow');
  assert.equal(decision(bash('cat .env.example')), 'allow');
  assert.equal(decision(evaluate({ tool_name: 'Read', tool_input: { file_path: 'C:/repo/src/env.js' } })), 'allow');
});

test('asks before editing existing lint, format and type configs', () => {
  const dir = mkdtempSync(join(tmpdir(), 'guard-'));
  const eslint = join(dir, '.eslintrc.json');
  writeFileSync(eslint, '{}');
  assert.equal(decision(evaluate({ tool_name: 'Edit', tool_input: { file_path: eslint } })), 'ask');
  assert.equal(decision(evaluate({ tool_name: 'Write', tool_input: { file_path: join(dir, 'tsconfig.json') } })), 'allow');
  assert.equal(decision(evaluate({ tool_name: 'Read', tool_input: { file_path: eslint } })), 'allow');
  assert.equal(decision(evaluate({ tool_name: 'Edit', tool_input: { file_path: '/repo/.githooks/commit-msg' } })), 'ask');
});

test('ignores heredoc bodies written to files, not those fed to a shell', () => {
  const toFile = "cat > notes.cjs <<'EOF'\nconst rule = 'taskkill /IM x.exe and msedge are blocked';\nEOF\nnode notes.cjs";
  assert.equal(decision(bash(toFile)), 'allow');
  assert.equal(decision(bash("bash <<'EOF'\ntaskkill /IM node.exe\nEOF")), 'deny');
  assert.equal(decision(bash("cat > x.sql <<'EOF'\nDROP TABLE dbo.t;\nEOF\nsqlcmd -i x.sql")), 'allow');
  assert.equal(decision(bash("git commit -F - <<'EOF'\nfix: x\n\nCo-Authored-By: A <a@b.c>\nEOF")), 'deny');
});

test('fails open on unknown tools and empty input', () => {
  assert.equal(evaluate({}), null);
  assert.equal(evaluate({ tool_name: 'Grep', tool_input: { pattern: 'msedge' } }), null);
  assert.equal(evaluate({ tool_name: 'Bash', tool_input: {} }), null);
});

test('treats malformed payloads as data, never as a crash', () => {
  assert.equal(evaluate(null), null);
  assert.equal(evaluate({ tool_name: 'Bash', tool_input: null }), null);
  assert.equal(decision(evaluate({ tool_name: 'Bash', tool_input: { command: ['msedge', 'http://localhost'] } })), 'deny');
  assert.equal(decision(evaluate({ tool_name: 'Read', tool_input: { file_path: 42 } })), 'allow');
});

test('the command line entry point blocks a real launch and lets bad input through', async () => {
  const { spawnSync } = await import('node:child_process');
  const guard = new URL('./guard.mjs', import.meta.url).pathname;
  const run = (stdin) => spawnSync(process.execPath, [guard], { input: stdin, encoding: 'utf8' });

  const launch = run(JSON.stringify({ tool_name: 'Bash', tool_input: { command: 'start chrome http://localhost' } }));
  assert.equal(launch.status, 0);
  assert.equal(JSON.parse(launch.stdout).hookSpecificOutput.permissionDecision, 'deny');

  for (const stdin of ['', 'not json', '{"tool_name":']) {
    const result = run(stdin);
    assert.equal(result.status, 0, stdin);
    assert.equal(result.stdout, '', stdin);
  }
});
