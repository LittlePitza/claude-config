# claude-config

Punto de reunión de mis agentes y skills de Claude Code. Este repo es **la única fuente de verdad**: todas mis computadoras leen de aquí, y cualquier cambio, hecho por mí o por un agente, cae directo en este repo para subirlo y compartirlo.

```
claude-config/
├── agents/          12 subagentes (un .md por agente)
├── skills/          conocimiento compartido que los agentes leen
│   ├── dragon-bg/   mapa, reglas y trampas del repo dragon-bg
│   ├── dragon-qa/   checklist y formato de revisión
│   └── dragon-ux/   sistemas de diseño, accesibilidad y pruebas locales
└── scripts/
    ├── install.ps1  instalador para Windows
    └── install.sh   instalador para macOS / Linux
```

---

## Cómo funciona

Claude Code busca los agentes en `~/.claude/agents/` y las skills en `~/.claude/skills/`. El instalador **no copia** archivos: crea enlaces (*junctions* en Windows, *symlinks* en macOS/Linux) que apuntan a este repo.

```
~/.claude/agents            ──►  ~/repos/claude-config/agents
~/.claude/skills/dragon-bg  ──►  ~/repos/claude-config/skills/dragon-bg
~/.claude/skills/dragon-qa  ──►  ~/repos/claude-config/skills/dragon-qa
~/.claude/skills/dragon-ux  ──►  ~/repos/claude-config/skills/dragon-ux
```

Así, cuando editas un agente o cuando un agente registra algo nuevo en su skill (por ejemplo, `dragon-qa` anota un antipatrón en su *Patterns log*), el cambio aparece en `git status` de este repo. Lo revisas, haces commit y push, y las demás computadoras lo reciben con `git pull`.

Las demás skills que tengas en `~/.claude/skills/` no se tocan: solo se enlazan las carpetas que existen en este repo.

---

## Instalar en una computadora nueva

**Requisitos:** Git, acceso a la cuenta de GitHub `LittlePitza` y Claude Code. El usuario va en la URL (`LittlePitza@`) para que Git use esa cuenta aunque tengas otra activa. La primera vez puede pedirte iniciar sesión en el navegador.

**Windows (PowerShell):**

```powershell
git clone https://LittlePitza@github.com/LittlePitza/claude-config.git "$HOME\repos\claude-config"
powershell -ExecutionPolicy Bypass -File "$HOME\repos\claude-config\scripts\install.ps1"
```

**macOS / Linux:**

```bash
git clone https://LittlePitza@github.com/LittlePitza/claude-config.git ~/repos/claude-config
bash ~/repos/claude-config/scripts/install.sh
```

Si ya había una carpeta `~/.claude/agents` o una skill con el mismo nombre, el instalador la **mueve** a `~/.claude/backups/claude-config-<fecha>/` antes de enlazar; no borra nada. Se puede correr las veces que quieras.

**Verifica:** abre una sesión nueva de Claude Code y pide *"¿qué agentes tienes disponibles?"*, o corre `/agents` en la terminal de `claude`.

> El equipo Dragon espera el repo `dragon-bg` en `~/repos/dragon-bg`. Si en esa computadora está en otro lado, clónalo ahí o ajusta la ruta en `agents/dragon.md` y `skills/dragon-bg/SKILL.md`.

---

## Flujo diario

| Quiero… | Hago… |
|---|---|
| Traer los cambios de otra computadora | `git -C ~/repos/claude-config pull` |
| Ver qué cambió aquí (yo o un agente) | `git -C ~/repos/claude-config status` y `diff` |
| Compartir un cambio | commit + `git push` desde `~/repos/claude-config` |
| Agregar un agente o skill nueva | crear el archivo o la carpeta aquí y volver a correr el instalador (las skills nuevas necesitan su enlace) |

Mensajes de commit con Conventional Commits y el nombre del agente o skill como scope:
`feat(gauge): ...`, `fix(dragon-bg): ...`, `docs(readme): ...`.

Antes de hacer push, revisa el diff: los agentes pueden escribir en sus skills, y aquí no debe entrar ningún secreto (tokens, contraseñas, `.env`).

---

## Los equipos

La **sesión principal** de Claude Code es el **Foreman**: recibe tu pedido, reparte el trabajo, verifica lo que regresa cada agente y te entrega un solo resumen. Los agentes no se hablan entre ellos; cuando algo le toca a otro, se lo dicen al Foreman y él hace el pase.

### La Cuadrilla (cualquier proyecto)

Equipo general con temática del Undercity de Zaun: gente de taller, de tubería y de humo.

| Agente | Rol | Modelo | Edita |
|---|---|---|---|
| **vane** | Arquitecta: opciones, trade-offs y planes por fases. No implementa. | Opus | No |
| **rivet** | Desarrollador: features, endpoints, pantallas, refactors. | Sonnet | Sí |
| **ferret** | Cazador de bugs: reproduce, aísla, causa raíz, arreglo mínimo con prueba. | Opus | Sí |
| **cistern** | Bases de datos: modelado, SQL, índices, migraciones, transacciones. | Opus | Sí |
| **gauge** | Calidad: veredicto ✅ / ⚠️ / ❌ y hallazgos 🔴 🟠 🟢. | Opus | No |
| **neon** | Frontend y UX/UI: pantallas, accesibilidad, revisión en el navegador. | Sonnet | Sí |
| **deadbolt** | Seguridad defensiva: riesgo, ubicación y corrección. Nunca cómo explotar. | Opus | No |
| **spark** | Junior: tareas mecánicas y acotadas; escala lo demás. | Haiku | Sí |

Si la tarea es del repo `dragon-bg`, la Cuadrilla no la toca y pide pasársela al equipo Dragon.

### Equipo Dragon (solo `LittlePitza/dragon-bg`)

Plataforma de El Dragón Board Games Grill (Next.js 16, Prisma 7/MariaDB, Hostinger). Leen las skills `dragon-bg`, `dragon-qa` y `dragon-ux`.

| Agente | Nombre | Rol | Modelo |
|---|---|---|---|
| **dragon** | Dragon | Líder técnico: backend, datos, schema, auth, deploy. | Opus |
| **dragon-ux** | Scale | Frontend, UX/UI, accesibilidad, Lighthouse. | Opus |
| **dragon-qa** | Claw | Revisión y reducción de código. Propone; aplica solo si se lo piden. | Opus |
| **dragon-jr** | Hatchling | Copy, traducciones, typos, un test, correr checks; escala lo demás. | Sonnet |

---

## Cómo usarlos

**Pídelo normal.** El Foreman elige al agente según su descripción:
> Revisa el PR #18 de dragon-bg → lo toma `dragon-qa`.

**Nombra al agente** cuando quieras a alguien en particular:
> Que **ferret** investigue por qué truena el módulo de usuarios.

**Encadena** trabajo, como en un chat de equipo:
> Que **vane** proponga cómo blindar los permisos, **rivet** lo implementa y **gauge** lo revisa.

**En paralelo:**
> Que **deadbolt** revise la API y **neon** la App al mismo tiempo.

Bueno saber:
- Cada agente empieza desde cero en cada llamada: sabe lo que dice su archivo, sus skills y lo que el Foreman le explica en la tarea.
- Los reportes llegan al Foreman, que te los resume. Si quieres el reporte completo: *"pásame tal cual lo que dijo gauge"*.
- Ninguno hace push, merge ni deploy, ni toca producción o bases reales, sin que tú lo pidas.

---

## Reglas comunes de todos los agentes

- Hablan en español de México, de tú, como colegas, con criterio propio.
- Código, identificadores, comentarios y commits en inglés (o en el idioma del proyecto); textos de interfaz en español.
- Verifican en vez de suponer; nunca inventan resultados. Lo que no corrieron lo reportan como "no ejecutado".
- Sin rastros de IA en los repos de trabajo: nada de `Co-Authored-By`, menciones de IA ni archivos de agentes.
- Nunca muestran ni piden secretos.
- Seguridad: nombran el riesgo, dónde está y cómo se corrige; nunca cómo explotarlo.

---

## Crear un agente nuevo

Un archivo en `agents/<nombre>.md`:

```markdown
---
name: nombre-en-minusculas
description: Qué hace y cuándo usarlo. El Foreman decide a quién delegar leyendo esto.
tools: Read, Grep, Glob, Bash   # opcional; si se omite, tiene todas las herramientas
model: sonnet                   # haiku | sonnet | opus | inherit
color: blue
---
Personalidad, especialidad, cómo trabaja, con quién escala y formato de entrega.
```

Para que sea de solo lectura, limita `tools`. Para compartirlo, haz commit y push; en las demás computadoras basta `git pull`.

---

## Desinstalar

Quita solo los enlaces; el repo y tus respaldos quedan intactos. No uses `Remove-Item -Recurse` sobre un enlace: en algunas versiones de PowerShell borra el contenido del repo.

```powershell
(Get-Item "$HOME\.claude\agents").Delete()
Get-ChildItem "$HOME\repos\claude-config\skills" -Directory | ForEach-Object { (Get-Item "$HOME\.claude\skills\$($_.Name)").Delete() }
```

En macOS / Linux: `rm ~/.claude/agents ~/.claude/skills/dragon-*` (sin `/` al final, para borrar el enlace y no su contenido).

---

## Origen

Los agentes nacieron como conversión de mis bots de Hermes (equipo Olimpo y equipo Dragon). Las skills de Dragon se copiaron de ahí y desde entonces evolucionan por separado: lo que se aprenda aquí no se sincroniza con Hermes.
