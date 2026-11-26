# Roblox Devkit — Agent Instructions

## Issue Tracker & Wayfinding

- Uses the **Local Markdown** tracker under `.scratch/<effort>/` (`map.md` + `issues/NN-<slug>.md`), following `C:\Users\Ivan\.gemini\config\skills\setup-matt-pocock-skills\issue-tracker-local.md`.
- Research findings live in `docs/research/<NN>-<slug>.md` and are linked from their corresponding ticket's `## Answer` section and the map's `## Decisions so far`.

## Domain Model

- Single-context layout: `GLOSSARY.md` at repo root and ADRs (when warranted) in `docs/adr/`.

## Standing Constraints

- **Platform**: Roblox only.
- **Budget**: Strictly \$0 — free/open-source local tools, free Roblox Studio built-in capabilities/AI generators, free Roblox Open Cloud APIs, and scrubbed free Creator Store assets only.
- **Operating Model**: Agent-first, human-sign-off (the user does not write Luau code; Antigravity executes code, maps, lighting, VFX, animation wiring, playtests, and perf audits autonomously while the user handles creative direction and visual sign-off).
- **Shell**: Windows PowerShell 5.1 — chain dependent commands cleanly and never assume POSIX shell syntax.
