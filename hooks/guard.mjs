#!/usr/bin/env node
// PreToolUse guard for every Claude Code session on this machine (main session and subagents).
// It enforces rules that used to live only in prompts:
//   deny - launching or automating a Chromium-based browser (it locks the user's Windows account),
//          killing processes by name, bypassing git hooks, AI attribution in commits.
//   ask  - destructive commands (recursive deletes, force pushes, hard resets, DROP/TRUNCATE,
//          DELETE without WHERE, docker volume wipes, publishes), edits to lint/format/type
//          configs and git hooks, and reading or editing .env files.
// Fails open: any unexpected input or error lets the tool call through untouched.

import { existsSync } from 'node:fs';
import { basename } from 'node:path';
import { pathToFileURL } from 'node:url';

const CHROMIUM = '(?:msedge|msedgewebview2|chrome|chromium|chromium-browser|google-chrome(?:-stable)?|brave|brave-browser|opera|vivaldi)';
const LAUNCH_PREFIX = String.raw`^\s*(?:&\s*|start(?:-process)?\s+(?:-filepath\s+)?(?:""\s+)?|cmd(?:\.exe)?\s+\/[ck]\s+(?:start\s+(?:""\s+)?)?)*`;
const LAUNCH = new RegExp(
  `${LAUNCH_PREFIX}(?:"(?:[^"]*[\\\\/])?${CHROMIUM}(?:\\.exe)?"|'(?:[^']*[\\\\/])?${CHROMIUM}(?:\\.exe)?'|(?:[^\\s"']*[\\\\/])?${CHROMIUM}(?:\\.exe)?)(?=\\s|$)`,
  'i',
);
const AUTOMATION = /\bpuppeteer\b|\blighthouse\b|chromium\.launch|channel\s*:\s*['"](?:msedge|chrome)/i;

// Segments that only search, read or describe text: browser names there are not launches.
const TEXT_ONLY = /^\s*(?:grep|rg|findstr|select-string|sls|cat|type|get-content|gc|head|tail|sed|awk|wc|ls|dir|echo|write-output|write-host|git|gh|find|code)\b/i;

const KILL_BY_NAME = [
  /\btaskkill\b[^;|&\n]*\/im\b/i,
  /\bstop-process\b[^;|&\n]*-(?:name|processname)\b/i,
  /\b(?:pkill|killall)\b/i,
  /\bget-process\b[^;\n]*\|\s*stop-process\b/i,
];

const DESTRUCTIVE = [
  [/\brm\s+(?:-\w+\s+)*-\w*r/i, 'borrado recursivo'],
  [/\bremove-item\b[^;|&\n]*-recurse\b/i, 'borrado recursivo'],
  [/\b(?:rmdir|rd)\s+\/s\b|\bdel\s+[^;|&\n]*\/s\b/i, 'borrado recursivo'],
  [/\bgit\s+push\b[^;|&\n]*(?:\s--force(?:-with-lease)?\b|\s-f\b|\s\+\S)/i, 'push forzado'],
  [/\bgit\s+reset\b[^;|&\n]*--hard\b/i, 'git reset --hard'],
  [/\bgit\s+clean\b[^;|&\n]*\s-\w*f/i, 'git clean'],
  [/\bgit\s+(?:checkout|restore)\s+(?:--\s+)?\.(?:\s|$)/i, 'descartar todos los cambios'],
  [/\bgit\s+branch\b[^;|&\n]*\s-D\b/, 'borrar rama sin merge'],
  [/\bgit\s+stash\s+(?:drop|clear)\b/i, 'borrar stash'],
  [/\bgit\s+worktree\s+remove\b[^;|&\n]*--force\b/i, 'borrar worktree con cambios'],
  [/\bdrop\s+(?:table|database|procedure|proc|view|function|schema|index|login|user|trigger)\b/i, 'DROP en base de datos'],
  [/\btruncate\s+table\b/i, 'TRUNCATE en base de datos'],
  [/\bdocker\s+(?:system|volume|image|container)\s+prune\b/i, 'docker prune'],
  [/\bdocker[\s-]compose\b[^;|&\n]*\bdown\b[^;|&\n]*(?:\s-v\b|--volumes\b)/i, 'borrar volúmenes de docker (datos del lab)'],
  [/\b(?:npm|pnpm|yarn)\s+publish\b/i, 'publicar un paquete'],
];
const TEMP_PATH = /\\temp\\|\/tmp\/|scratchpad|\\appdata\\local\\temp/i;

const CONFIG_FILES = new Set([
  '.eslintrc', '.eslintrc.js', '.eslintrc.cjs', '.eslintrc.json', '.eslintrc.yml', '.eslintrc.yaml',
  'eslint.config.js', 'eslint.config.mjs', 'eslint.config.cjs', 'eslint.config.ts',
  '.prettierrc', '.prettierrc.js', '.prettierrc.cjs', '.prettierrc.json', '.prettierrc.yml', '.prettierrc.yaml',
  'prettier.config.js', 'prettier.config.cjs', 'prettier.config.mjs',
  '.stylelintrc', '.stylelintrc.json', 'stylelint.config.js', 'stylelint.config.cjs', 'stylelint.config.mjs',
  'tsconfig.json', 'jsconfig.json', '.editorconfig', 'biome.json', 'biome.jsonc',
]);
const HOOK_DIR = /[\\/](?:\.githooks|\.husky)[\\/]/i;
const ENV_FILE = /^\.env(?:\..+)?$/i;
const ENV_EXAMPLE = /\.(?:example|sample|template|defaults)$/i;
const ENV_IN_COMMAND = /\b(?:cat|type|get-content|gc|more|less|head|tail|code|notepad)\b[^;|&\n]*(?:^|[\s"'\\/])\.env(?:\.(?!example|sample|template|defaults)\w+)?(?=$|[\s"'])/i;

const isEnvFile = (path) => ENV_FILE.test(basename(path)) && !ENV_EXAMPLE.test(basename(path));

function segments(command) {
  return command.split(/\r?\n|;|&&|\|\||\|/).map((s) => s.trim()).filter(Boolean);
}

// A heredoc body is text written to a file or fed to a program, not commands, unless a shell reads it.
function stripHeredocs(command) {
  return command.replace(/<<-?\s*(['"]?)(\w+)\1([^\n]*)\n([\s\S]*?)\n\s*\2[ \t]*(?=\r?\n|$)/g, (match, quote, tag, rest, body, offset, full) => {
    const opener = full.slice(full.lastIndexOf('\n', offset) + 1, offset) + rest;
    return /\b(?:bash|sh|zsh|pwsh|powershell|cmd)\b/i.test(opener) ? match : `<<${tag}\n${tag}`;
  });
}

function checkCommand(raw) {
  const deny = [];
  const ask = [];
  const command = stripHeredocs(raw);

  if (/\bgit\b/i.test(command) && /--no-verify\b|core\.hookspath/i.test(command)) {
    deny.push('Saltarse los hooks de git (--no-verify / core.hooksPath) no está permitido: arregla lo que el hook reporta.');
  }
  // Raw on purpose: a commit message often arrives through a heredoc (git commit -F - <<EOF).
  if (/\bgit\b[\s\S]*\bcommit\b/i.test(raw) && /co-authored-by\s*:|generated with\s*\[?claude/i.test(raw)) {
    deny.push('Nada de Co-Authored-By ni "Generated with" en los commits: quita la atribución y vuelve a intentar.');
  }
  if (KILL_BY_NAME.some((re) => re.test(command))) {
    deny.push('No se matan procesos por nombre: detén solo los PID que tú arrancaste (los puertos 3000/5000/5001 y demás son de Luis).');
  }

  for (const segment of segments(command)) {
    if (ENV_IN_COMMAND.test(segment)) ask.push('Leer un archivo .env: solo si de verdad hace falta y sin repetir valores.');
    const textOnly = TEXT_ONLY.test(segment);
    const isGit = /^\s*git\b/i.test(segment);

    if (!textOnly && (LAUNCH.test(segment) || AUTOMATION.test(segment) || (/\bplaywright\b/i.test(segment) && !/webkit/i.test(segment)))) {
      deny.push('Prohibido abrir o automatizar Chromium, Chrome, Edge o derivados (bloquea la cuenta de Windows de Luis). Usa md/6-laboratorio/capturas-webkit/webkit.cjs, el navegador integrado, o reporta "verificación visual pendiente".');
    }
    // Git segments are text-only for browsers and SQL (commit messages), but their own flags still count.
    if (textOnly && !isGit) continue;
    for (const [re, label] of DESTRUCTIVE) {
      if (isGit !== re.source.startsWith('\\bgit')) continue;
      if (!re.test(segment)) continue;
      if (label === 'borrado recursivo' && TEMP_PATH.test(segment)) continue;
      ask.push(`Comando destructivo (${label}): confirma objetivo y que se puede recuperar.`);
    }
    if (!isGit && /\bdelete\s+from\b/i.test(segment) && !/\bwhere\b/i.test(segment)) {
      ask.push('DELETE sin WHERE: confirma que de verdad es toda la tabla y en qué base.');
    }
  }
  return { deny, ask };
}

function checkFile(tool, input) {
  const path = String(input.file_path ?? input.notebook_path ?? '');
  if (!path) return { deny: [], ask: [] };
  const ask = [];
  if (isEnvFile(path)) ask.push('Archivo .env: contiene secretos; confirma que hace falta y nunca repitas sus valores.');
  if (tool !== 'Read') {
    const name = basename(path).toLowerCase();
    if (CONFIG_FILES.has(name) && existsSync(path)) {
      ask.push(`Editar ${name}: arregla el código, no la regla. Solo con una razón que Luis apruebe.`);
    }
    if (HOOK_DIR.test(path)) ask.push('Editar los hooks de git del repositorio: confirma el cambio.');
  }
  return { deny: [], ask };
}

export function evaluate(payload) {
  const tool = payload?.tool_name ?? '';
  const input = payload?.tool_input ?? {};
  let result = { deny: [], ask: [] };
  // An argv-style array is still a command: join it so a browser name is not hidden behind commas.
  const command = Array.isArray(input.command) ? input.command.join(' ') : String(input.command ?? '');
  if (tool === 'Bash' || tool === 'PowerShell') result = checkCommand(command);
  else if (['Read', 'Edit', 'Write', 'MultiEdit', 'NotebookEdit'].includes(tool)) result = checkFile(tool, input);

  const unique = (list) => [...new Set(list)];
  if (result.deny.length) return { decision: 'deny', reason: unique(result.deny).join(' ') };
  if (result.ask.length) return { decision: 'ask', reason: unique(result.ask).join(' ') };
  return null;
}

async function main() {
  let raw = '';
  for await (const chunk of process.stdin) raw += chunk;
  const verdict = evaluate(JSON.parse(raw));
  if (!verdict) return;
  process.stdout.write(JSON.stringify({
    hookSpecificOutput: {
      hookEventName: 'PreToolUse',
      permissionDecision: verdict.decision,
      permissionDecisionReason: `[guard] ${verdict.reason}`,
    },
  }));
}

if (import.meta.url === pathToFileURL(process.argv[1] ?? '').href) {
  main().catch(() => process.exit(0));
}
