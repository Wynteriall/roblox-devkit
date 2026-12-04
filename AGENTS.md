# Roblox Devkit — Agent Instructions

## Wayfinding & Guardrails

- **Live roots**: Devkit Plugin lives in `plugins/roblox-devkit/`, Starter Kit template in `starter-kit/`, and setup/scaffolder scripts in `scripts/`.
- **Onboarding & scaffolding**: Read [README.md](README.md) when bootstrapping a fresh Windows 11 PC (`scripts/setup-workstation.ps1`, `scripts/setup-human-wizard.ps1`), scaffolding a new MVP (`scripts/new-mvp.ps1`), or relinking an existing MVP (`scripts/link-plugin.ps1`).
- **Canonical architecture**: Read [docs/architecture/environment-spec.md](docs/architecture/environment-spec.md) for architectural decisions and deferred backlog; vocabulary lives in [GLOSSARY.md](GLOSSARY.md) and ADRs in `docs/adr/`. Consult [docs/phase1-verification-log.md](docs/phase1-verification-log.md) only for raw Phase 1 empirical measurements.
- **Verification**: Run `powershell -ExecutionPolicy Bypass -File scripts/check-repo.ps1` after any repo edit, and `powershell -ExecutionPolicy Bypass -File scripts/test-starter-kit.ps1` after editing `starter-kit/` or `scripts/new-mvp.ps1`.

## Standing Constraints

- **Platform**: Roblox only.
- **Budget**: Strictly \$0 — free/open-source local tools, free Roblox Studio built-in capabilities/AI generators, free Roblox Open Cloud APIs, and scrubbed free Creator Store assets only.
- **Lean Kit Rule**: Build or install only kits, tools, skills, subagents, hooks, packages, and `Devkit/` modules needed by the active **1-Week MVP**; graduate extra pillars from shipped games.
- **Operating Model**: Agent-first, human-sign-off (the user does not write Luau code; Antigravity executes code, maps, lighting, VFX, animation wiring, playtests, and perf audits autonomously while the user handles creative direction and visual sign-off).
- **Shell (Windows PowerShell 5.1)**:
  - Use native PowerShell 5.1 syntax (`;`, `$LASTEXITCODE`, `Join-Path`).
  - Write UTF-8 **without BOM** (`[System.Text.UTF8Encoding]::new($false)`); keep `.ps1` files pure 7-bit ASCII.
  - Pipe single-quoted here-strings (`@' ... '@ | node -` or `python -`) or run a script file instead of double-quoted `node -e` / `python -c`.
  - Wrap native CLIs that write info to stderr (`wally`, `asphalt`) with `$ErrorActionPreference = 'Continue'` and explicit `$LASTEXITCODE` checks.
