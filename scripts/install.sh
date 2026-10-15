#!/usr/bin/env bash
# macOS / Linux: links this repo into ~/.claude so Claude Code reads agents and skills straight from here.
# Any edit (yours or an agent's) lands in the repo; commit and push to share it. Safe to run again.
set -euo pipefail

repo="$(cd "$(dirname "$0")/.." && pwd)"
claude="$HOME/.claude"
backup="$claude/backups/claude-config-$(date +%Y%m%d-%H%M%S)"

link_folder() {
  local target="$1" link="$2"
  if [ -L "$link" ] && [ "$(readlink "$link")" = "$target" ]; then
    echo "  ok        $link"; return
  fi
  if [ -e "$link" ] || [ -L "$link" ]; then
    mkdir -p "$backup"; mv "$link" "$backup/"
    echo "  backup    $link -> $backup"
  fi
  ln -s "$target" "$link"
  echo "  linked    $link -> $target"
}

mkdir -p "$claude/skills"

echo "Agents:"
link_folder "$repo/agents" "$claude/agents"

echo "Skills:"
for dir in "$repo"/skills/*/; do
  name="$(basename "$dir")"
  link_folder "$repo/skills/$name" "$claude/skills/$name"
done

echo "Git hooks:"
git -C "$repo" config core.hooksPath .githooks
echo "  ok        commit messages are checked on every commit"

echo
echo "Done. Open a new session so the agents and skills are reloaded."
