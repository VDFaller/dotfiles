---
name: deploy-dotfiles
description: >-
  Safely deploy and propagate dotfiles from home/ to $HOME using scripts/deploy.sh
  and chezmoi across all four coding-agent harnesses (claude, codex, agy, opencode).
  Use when asked to deploy, sync, propagate, or apply dotfiles, or when reviewing
  diffs between home/ and existing live files in ~.
---

# Deploy Dotfiles

Use this runbook to propagate changes from `home/` into `$HOME` via **chezmoi** without leaking private/machine-local state into this public repository or clobbering live secrets.

## Prerequisites

- Confirm `chezmoi` and `jq` are installed (`command -v chezmoi jq`); install missing packages via `brew bundle`.
- Check whether you are in a **git worktree** (`[[ -f .git ]]`) vs. the canonical checkout (`~/repos/dotfiles`).
  - Normally deploy from `~/repos/dotfiles` after merging. Use `--dry-run` or `--target "$(mktemp -d)"` when testing from a worktree, or pass `--force` only when explicitly asked.

## Steps

### 1. Preview changes with dry-run

```bash
./scripts/deploy.sh --dry-run
```

Inspect the `chezmoi diff` carefully:
- Verify no machine-local secrets (work emails, GPG keys, warehouse env vars) would be lost from `~/.zshrc` or `~/.gitconfig`. If local-only lines exist in `~`, move them into `~/.zshrc.local` or `~/.gitconfig.local` before applying.
- Verify `modify_` merge scripts preserve runtime state (`autoMode` in `~/.claude/settings.json`, `[projects.*]` and `[tui*]` in `~/.codex/config.toml`, `trustedWorkspaces` in `~/.gemini/antigravity-cli/settings.json`).
- Note that `~/.claude.json` and `~/.dbt/profiles.yml` are intentionally not managed by chezmoi.

### 2. Apply changes

From the canonical `dotfiles` checkout (or with `--force` if explicitly testing from a worktree):

```bash
./scripts/deploy.sh
```

### 3. Verify all four harnesses

Confirm key files and symlinks resolve cleanly and that re-running `--dry-run` produces zero diff:

```bash
./scripts/deploy.sh --dry-run
for p in \
  ~/.agents/AGENTS.md \
  ~/.claude/CLAUDE.md \
  ~/.codex/AGENTS.md \
  ~/.gemini/config/AGENTS.md \
  ~/.gemini/config/skills.json \
  ~/.config/opencode/AGENTS.md; do
  ls -la "$p"
done
```

Also verify global skills are present in `~/.agents/skills/` and `~/.claude/skills/` (and that unmanaged directories like `~/.claude/skills/synced/` remain intact).
