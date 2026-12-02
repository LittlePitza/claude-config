# Foreman memory: the method, without the company

The Foreman (the main Claude session) keeps standing preferences in its project memory: how it behaves in eco mode, which browser it may never launch, who may accept a trust dialog. That memory also holds things that must **never** leave the company machine: databases, clients, tickets, tasks. This folder is the clean extract: only method, written so it is true on any machine.

The generic rules already live in the skills (`undercrew-eco`, `git-conventions`, `code-standards`). These files only add the user's standing preferences that the skills do not carry, and they point to the skills for the details.

## What is here

| File | Type | Carries |
|---|---|---|
| `feedback-eco-mode.md` | feedback | The trigger phrase, the hierarchy, the Team-tank-first rule, approvals and who commits |
| `reference-console-tools.md` | reference | How each console hand is launched, where it lives, the traps already hit |
| `feedback-report-blocked-hands.md` | feedback | Tell the user the moment a hand waits for an answer |
| `feedback-no-automated-chromium.md` | feedback | No Chromium, Chrome or Edge from automation; WebKit only |
| `feedback-trust-folders.md` | feedback | Who may accept a trust dialog, and how to avoid it |
| `feedback-model-strategy.md` | feedback | Model and effort per task |
| `feedback-shortcut-standard.md` | feedback | One keyboard-shortcut standard across screens |

## Import on a new machine

Claude Code stores project memory under `~/.claude/projects/<project>/memory/`, where `<project>` is the folder the Foreman session opens in, with every character that is not a letter or digit turned into `-`. Open the Foreman once in your working folder (for example `~/Documents/GitHub`) so the project exists, then run:

```powershell
$folder  = "$HOME\Documents\GitHub"                  # the folder the Foreman session opens in
$project = $folder -replace '[^A-Za-z0-9]', '-'      # how Claude Code names the project folder
$memory  = "$HOME\.claude\projects\$project\memory"
$source  = "$HOME\repos\claude-config\docs\foreman-memory"
New-Item -ItemType Directory -Force $memory | Out-Null
Get-ChildItem "$source\*.md" -Exclude README.md | ForEach-Object {
    $target = Join-Path $memory $_.Name
    if (Test-Path -LiteralPath $target) { Write-Host "kept (already there)  $($_.Name)"; return }
    Copy-Item -LiteralPath $_.FullName -Destination $target
    $description = ((Get-Content -LiteralPath $_.FullName | Where-Object { $_ -match '^description:' } | Select-Object -First 1) -replace '^description:\s*', '').Trim('"')
    if ($description.Length -gt 140) { $description = $description.Substring(0, 137) + '...' }
    Add-Content -LiteralPath (Join-Path $memory 'MEMORY.md') -Value "- [$($_.BaseName)]($($_.Name)) - $description"
    Write-Host "imported              $($_.Name)"
}
```

It never overwrites a memory that already exists and adds one index line per imported file. Open a new Foreman session afterwards: memory is read when a session starts.

## Export: what may travel and what may not

When you add a memory on the company machine and wonder whether it belongs here, apply one test: **would it still be true, and harmless, at another company?** If yes, copy it here in English, without names, dates of incidents tied to people, hosts, paths of the company machine or ticket numbers. If no, it stays where it is.

| Memory about | Travels? |
|---|---|
| How to work in eco mode, which browser to avoid, trust dialogs, model choice, shortcut standard | Yes, as the files above |
| Versions and launch commands of the console tools | Yes, as `reference-console-tools.md`, with the date they were true |
| A company application (modules, tables, permissions, tickets, releases) | **No** |
| Databases, hosts, ports, accounts, lab credentials, where a secret file lives | **No** |
| Clients, colleagues, the person's role, who approves what | **No** |
| Notes of a topic (plans, checklists, reports, risks) | **No** |
| The Undercrew itself (`cuadrilla-agents` and similar) | Not needed: the agents and skills of this repository are the source |

Memory files that mention a company system, even in passing, are not copied: write a new, shorter one that keeps only the method.
