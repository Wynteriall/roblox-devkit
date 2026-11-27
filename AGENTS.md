# Roblox Devkit — Agent Instructions

## Canonical Spec & Wayfinding

- **Build spec (sole source of truth)**: Read [docs/architecture/environment-spec.md](docs/architecture/environment-spec.md) before authoring plugins, Starter Kit files, or setup scripts. Consult [docs/phase1-verification-log.md](docs/phase1-verification-log.md) only when you need raw Phase 1 empirical measurements.
- **Domain model**: Single-context vocabulary in [GLOSSARY.md](GLOSSARY.md); architectural rationale in `docs/adr/`.
- **Planning tracker (archived Phase 0)**: `.scratch/fast-roblox-env/` (`map.md` + `issues/01–13`); research reports live in `docs/research/01–07`.
- **Repo guardrail**: Run `powershell -ExecutionPolicy Bypass -File scripts/check-repo.ps1` after editing repo files.

## Standing Constraints

- **Platform**: Roblox only.
- **Budget**: Strictly \$0 — free/open-source local tools, free Roblox Studio built-in capabilities/AI generators, free Roblox Open Cloud APIs, and scrubbed free Creator Store assets only.
- **Lean Kit Rule**: Only install or build kits, desktop tools, skills, subagents, hooks, packages, and `Devkit/` modules needed by the active **1-Week MVP**; graduate extra pillars from shipped games rather than pre-building speculative kits.
- **Operating Model**: Agent-first, human-sign-off (the user does not write Luau code; Antigravity executes code, maps, lighting, VFX, animation wiring, playtests, and perf audits autonomously while the user handles creative direction and visual sign-off).
- **Shell (Windows PowerShell 5.1)**:
  - Chain dependent commands cleanly and never assume POSIX shell syntax.
  - Write UTF-8 **without BOM** (`[System.IO.UTF8Encoding]::new($false)`); never use `Set-Content -Encoding UTF8` on `.luau`, `.json`, `.toml`, `.mjs`, or `.md` files.
  - For inline Node/Python snippets, pipe a single-quoted here-string (`@' ... '@ | node -` or `python -`) or run a script file instead of double-quoted `node -e` / `python -c`.
  - Around native CLIs that print info to stderr (such as `wally`), set `$ErrorActionPreference = 'Continue'` and check `$LASTEXITCODE` explicitly.
