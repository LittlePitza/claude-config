#!/usr/bin/env node
// Repository checks, run locally and in CI:
//   node scripts/validate.mjs            agents and skills
//   node scripts/validate.mjs --commits  also every commit message in history
import { readdirSync, readFileSync, existsSync } from 'node:fs';
import { execSync } from 'node:child_process';
import { join, basename } from 'node:path';
import { fileURLToPath } from 'node:url';

const root = fileURLToPath(new URL('..', import.meta.url));
const MODELS = ['haiku', 'sonnet', 'opus', 'fable', 'inherit'];
const EFFORTS = ['low', 'medium', 'high', 'xhigh', 'max'];
const COLORS = ['red', 'blue', 'green', 'yellow', 'purple', 'orange', 'pink', 'cyan'];
const NAME = /^[a-z][a-z0-9-]*$/;
export const SUBJECT = /^(feat|fix|docs|style|refactor|perf|test|build|ci|chore|revert)(\([a-z0-9-]+\))?!?: \S.*$/;
export const ATTRIBUTION = /^(co-authored-by:|generated with)/im;

const errors = [];
const fail = (file, msg) => errors.push(`${file}: ${msg}`);

function frontmatter(file) {
  const text = readFileSync(file, 'utf8');
  const match = text.match(/^---\r?\n([\s\S]*?)\r?\n---\r?\n/);
  if (!match) return fail(file, 'missing frontmatter'), null;
  const fields = {};
  for (const line of match[1].split(/\r?\n/)) {
    const kv = line.match(/^([a-z]+):\s*(.*)$/);
    if (kv) fields[kv[1]] = kv[2].trim();
  }
  if (!text.slice(match[0].length).trim()) fail(file, 'empty body');
  return fields;
}

const names = new Set();
const agentsDir = join(root, 'agents');
for (const entry of readdirSync(agentsDir).filter((f) => f.endsWith('.md'))) {
  const file = `agents/${entry}`;
  const fm = frontmatter(join(agentsDir, entry));
  if (!fm) continue;
  if (!NAME.test(fm.name ?? '')) fail(file, `invalid name "${fm.name}"`);
  if (fm.name !== basename(entry, '.md')) fail(file, `name "${fm.name}" must match the file name`);
  if (names.has(fm.name)) fail(file, `duplicate name "${fm.name}"`);
  names.add(fm.name);
  if (!fm.description || fm.description.length < 40) fail(file, 'description missing or too short');
  if (!MODELS.includes(fm.model)) fail(file, `model must be one of ${MODELS.join(', ')}`);
  if (fm.effort && !EFFORTS.includes(fm.effort)) fail(file, `effort must be one of ${EFFORTS.join(', ')}`);
  if (fm.color && !COLORS.includes(fm.color)) fail(file, `color must be one of ${COLORS.join(', ')}`);
}

const skillsDir = join(root, 'skills');
for (const dir of readdirSync(skillsDir, { withFileTypes: true }).filter((d) => d.isDirectory())) {
  const file = `skills/${dir.name}/SKILL.md`;
  if (!existsSync(join(root, file))) { fail(file, 'missing'); continue; }
  const fm = frontmatter(join(root, file));
  if (!fm) continue;
  if (fm.name !== dir.name) fail(file, `name "${fm.name}" must match the folder name`);
  if (!fm.description) fail(file, 'description missing');
}

if (process.argv.includes('--commits')) {
  const log = execSync('git log --format=%h%x00%s%x00%B%x1e', { cwd: root, encoding: 'utf8' });
  for (const record of log.split('\x1e').filter((r) => r.trim())) {
    const [hash, subject, body] = record.trim().split('\x00');
    if (/^Merge /.test(subject)) continue;
    if (!SUBJECT.test(subject)) fail(`commit ${hash}`, `subject does not follow Conventional Commits: "${subject}"`);
    if (subject.length > 72) fail(`commit ${hash}`, `subject longer than 72 characters`);
    if (ATTRIBUTION.test(body)) fail(`commit ${hash}`, 'attribution trailer or "generated with" line');
  }
}

if (errors.length) {
  console.error(errors.map((e) => `✗ ${e}`).join('\n'));
  console.error(`\n${errors.length} problem(s) found.`);
  process.exit(1);
}
console.log(`✓ ${names.size} agents and ${readdirSync(skillsDir).length} skills valid${process.argv.includes('--commits') ? ', commit history clean' : ''}.`);
