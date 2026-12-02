---
name: review-checklists
description: Stack-specific checklists for reviewing and hardening code - JavaScript and Node/Express, React, NestJS, plain PHP, security, error handling, performance and testing. Use when reviewing a diff or a module (Gauge, Deadbolt, Tripwire, Bellows, Plumb), or when building in a stack you touch rarely. Complements code-standards; never replaces the repository's own rules.
---

# Review checklists

`code-standards` says how the crew writes code. These lists say **what to look for** when reading code in a given stack, so a review of a React screen and a review of a PHP script both go past "looks fine".

## How to use them

1. **Precedence stays the same:** the repository's own rules and skills first (`helpdesk-db`, `dragon-bg`, its CLAUDE.md and lint config), then `code-standards`, then these lists.
2. **Open only what the diff touches.** A change in `.jsx` files opens `react.md` and `javascript-node.md`; a stored procedure call opens `security.md` and the database skill. Don't load every list for every review.
3. **A list item is a question, not a finding.** It becomes a finding only with a concrete case in this code: the input, the path, what breaks. No case, no finding (`code-standards`, "Reviewing").
4. **Run the project's own checks** (its `lint`, `typecheck`, `test`, `build` scripts) before reading line by line, and report their real output. Don't install linters or plugins the project lacks; recommend them separately if they would have caught a real finding.
5. **Severity is the reviewer's own scale** (Gauge 🔴🟠🟢, Deadbolt 🔴🟠🟡🟢). The lists mark the usual weight with **[alto]** where a hit is almost always serious.

## The lists

| File | Open it when the change touches |
|---|---|
| `references/javascript-node.md` | Any `.js`, `.cjs`, `.mjs`, `.ts`; Express routes, controllers, models, scripts |
| `references/react.md` | `.jsx`, `.tsx`, components, hooks, JSS or CSS-in-JS |
| `references/nestjs.md` | NestJS modules, controllers, providers, DTOs, guards |
| `references/php.md` | Plain PHP (no framework), legacy endpoints, PDO or `mysqli`/`sqlsrv` calls |
| `references/security.md` | Auth, permissions, input, queries, uploads, secrets, config, dependencies |
| `references/errors.md` | Error paths, transactions, async work, external calls, logs |
| `references/performance.md` | A slow screen or endpoint, big lists, heavy imports, polling |
| `references/testing.md` | Tests added or missing, regression tests for a fixed bug |

## Before calling a change done

The verification summary every builder and reviewer can reuse:

```
Build:      PASS / FAIL / no ejecutado
Types:      PASS / FAIL (n) / no aplica
Lint:       PASS / FAIL (n)
Tests:      n/m pasan · prueba nueva que falló antes del fix: sí/no
Seguridad:  sin hallazgos / n hallazgos (ver lista)
Diff:       n archivos · fuera de alcance: ninguno / cuáles
Destino:    VERIFICADO en <lab|develop|QA> / NO HECHO (motivo) / no aplica
```

**Local green is not target acceptance.** Passing on the lab says nothing about develop, QA or production. Report the target line separately, with the environment and the evidence; if nobody checked it there yet, say "NO HECHO" and who can do it.
