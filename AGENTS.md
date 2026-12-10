# Dotfiles Repository Layout

This repository uses **chezmoi** (with `.chezmoiroot` set to `home`) to render and deploy user-level configuration from `home/` into `$HOME`.

> **Public repository:** Never commit credentials, tokens, GPG signing keys, private work profiles, or private workspace paths. Use `~/.zshrc.local`, `~/.gitconfig.local`, or chezmoi `modify_` merge scripts to keep machine-local state out of git.

## Directory Rule: `home/` vs. Repo Root

- **`home/`** — Everything managed by chezmoi and deployed into `~` (uses chezmoi naming conventions: `dot_`, `executable_`, `symlink_`, `modify_`, `.tmpl`).
  - Global agent instructions live at `home/dot_agents/AGENTS.md` and are symlinked to all four harnesses via chezmoi `symlink_` entries:
    - `home/dot_claude/symlink_CLAUDE.md` → `../.agents/AGENTS.md`
    - `home/dot_codex/symlink_AGENTS.md` → `../.agents/AGENTS.md`
    - `home/dot_gemini/config/symlink_AGENTS.md` → `../../.agents/AGENTS.md`
    - `home/dot_config/opencode/symlink_AGENTS.md` → `../../.agents/AGENTS.md`
  - Global skills live at `home/dot_agents/skills/<name>/SKILL.md` (mark executable helper scripts with `executable_`).
    - `codex` and `opencode` read `~/.agents/skills/` natively.
    - `agy` reads `~/.agents/skills/` via `home/dot_gemini/config/skills.json`.
    - `claude` reads per-skill symlinks in `home/dot_claude/skills/symlink_<name>` (auto-synced by `scripts/deploy.sh` so `~/.claude/skills/synced/` stays untouched).
  - Runtime-mutated harness settings live in `home/.chezmoitemplates/` and are merged into live files via `modify_*.tmpl` scripts so harness-written local state (`autoMode`, `[projects.*]`, `[tui*]`, `trustedWorkspaces`) is preserved and never dirties git:
    - `home/.chezmoitemplates/claude-settings.json` → `home/dot_claude/modify_settings.json.tmpl`
    - `home/.chezmoitemplates/codex-config.toml` → `home/dot_codex/modify_config.toml.tmpl`
    - `home/.chezmoitemplates/agy-settings.json` → `home/dot_gemini/antigravity-cli/modify_settings.json.tmpl`
- **Repo root (outside `home/`)** — Never deployed to `~`:
  - `AGENTS.md` — This file (rules specific to working in `dotfiles`).
  - `.chezmoiroot` — Points chezmoi to `home`.
  - `.agents/skills/` (with `.claude/skills -> ../.agents/skills`) — Skills scoped **only** to this repository (e.g., `daily-headsup`, `deploy-dotfiles`).
  - `scripts/` — Deployment and maintenance scripts (`scripts/deploy.sh`).
  - `templates/` — Reference templates not deployed directly over live files (e.g., `templates/dbt/profiles.yml`).
  - `Brewfile`, `.gitignore` — Machine bootstrap and repo gitignore.

## Propagating Changes

Run `./scripts/deploy.sh` (use `--dry-run` first to preview). It:
1. Refuses to deploy into `$HOME` from a temporary git worktree unless `--force` is passed.
2. Syncs `home/dot_claude/skills/symlink_<name>` entries to match `home/dot_agents/skills/`.
3. Runs `chezmoi apply` (or `chezmoi diff` + `--dry-run`) using this repo as `--source`.

Use the repo-local `deploy-dotfiles` skill when deploying or resolving differences with live files in `~`.
