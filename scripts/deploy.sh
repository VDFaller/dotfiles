#!/usr/bin/env bash
set -euo pipefail

REPO_ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
HOME_SRC="$REPO_ROOT/home"
TARGET="$HOME"
DRY_RUN=false
FORCE=false

usage() {
  cat <<'EOF'
Usage: ./scripts/deploy.sh [OPTIONS]

Syncs per-skill symlinks for Claude Code inside home/dot_claude/skills/ and
deploys home/ into $HOME (or --target) using chezmoi.

Options:
  -n, --dry-run       Show chezmoi diff and planned changes without modifying disk
  -t, --target DIR    Target directory instead of $HOME (useful for testing)
  -f, --force         Allow deploying into $HOME from a git worktree
  -h, --help          Show this help message
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    -n|--dry-run)
      DRY_RUN=true
      shift
      ;;
    -t|--target)
      [[ $# -ge 2 ]] || { echo "Error: --target requires a directory argument" >&2; exit 1; }
      TARGET="$2"
      shift 2
      ;;
    -f|--force)
      FORCE=true
      shift
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "Error: unknown option: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

for cmd in chezmoi jq; do
  if ! command -v "$cmd" >/dev/null 2>&1; then
    echo "Error: $cmd is not installed. Run: brew bundle (or brew install $cmd)" >&2
    exit 1
  fi
done

if [[ ! -d "$HOME_SRC" ]]; then
  echo "Error: chezmoi source root not found: $HOME_SRC" >&2
  exit 1
fi

# Guard against accidentally deploying worktree changes into $HOME.
if [[ -f "$REPO_ROOT/.git" && "$TARGET" == "$HOME" && "$DRY_RUN" == false && "$FORCE" == false ]]; then
  cat >&2 <<EOF
Error: Refusing to deploy into \$HOME from a git worktree:
  $REPO_ROOT

Merge your branch and run ./scripts/deploy.sh from your main dotfiles checkout
(e.g. ~/repos/dotfiles), or pass --dry-run / --target <dir> / --force.
EOF
  exit 1
fi

sync_claude_skill_links() {
  local agents_skills_dir="$HOME_SRC/dot_agents/skills"
  local claude_skills_dir="$HOME_SRC/dot_claude/skills"

  if [[ ! -d "$agents_skills_dir" ]]; then
    return 0
  fi

  if [[ "$DRY_RUN" == false ]]; then
    mkdir -p "$claude_skills_dir"
  fi

  # Ensure symlink_<name> exists for every global skill in home/dot_agents/skills/
  local skill_dir skill_name link_file expected_target
  for skill_dir in "$agents_skills_dir"/*/; do
    [[ -d "$skill_dir" ]] || continue
    [[ -f "${skill_dir}SKILL.md" ]] || continue
    skill_name="$(basename "$skill_dir")"
    link_file="$claude_skills_dir/symlink_$skill_name"
    expected_target="../../.agents/skills/$skill_name"

    if [[ -f "$link_file" && "$(cat "$link_file")" == "$expected_target" ]]; then
      continue
    fi

    if [[ "$DRY_RUN" == true ]]; then
      echo "[dry-run] write: home/dot_claude/skills/symlink_$skill_name -> $expected_target"
    else
      printf '%s\n' "$expected_target" > "$link_file"
      echo "Updated: home/dot_claude/skills/symlink_$skill_name -> $expected_target"
    fi
  done

  # Prune stale symlink_<name> entries in home/dot_claude/skills/ for removed global skills
  if [[ -d "$claude_skills_dir" ]]; then
    local entry current_target skill_rel
    for entry in "$claude_skills_dir"/symlink_*; do
      [[ -f "$entry" ]] || continue
      current_target="$(cat "$entry")"
      [[ "$current_target" == ../../.agents/skills/* ]] || continue
      skill_rel="${current_target#../../.agents/skills/}"
      if [[ ! -f "$agents_skills_dir/$skill_rel/SKILL.md" ]]; then
        if [[ "$DRY_RUN" == true ]]; then
          echo "[dry-run] remove stale entry: home/dot_claude/skills/$(basename "$entry")"
        else
          rm "$entry"
          echo "Removed stale entry: home/dot_claude/skills/$(basename "$entry")"
        fi
      fi
    done
  fi
}

sync_claude_skill_links

chezmoi_common_args=(
  --source "$REPO_ROOT"
  --destination "$TARGET"
)

if [[ "$DRY_RUN" == true ]]; then
  echo "=== chezmoi diff ==="
  chezmoi diff "${chezmoi_common_args[@]}" || true
  echo "=== chezmoi apply --dry-run ==="
  chezmoi apply --dry-run --verbose "${chezmoi_common_args[@]}"
else
  mkdir -p "$TARGET"
  chezmoi apply --verbose "${chezmoi_common_args[@]}"
fi
