# Global Development Agent Context

## Environment
* OS: macOS (Homebrew; packages in Brewfile) and Linux Mint (Cinnamon). Check `uname` when it matters.
* Shell: zsh on macOS, bash on Linux Mint
* Terminal: herdr
* Python: uv-managed virtual environments; conda/miniforge not used
* Rust: rustup toolchain; cargo for package management

## Prefer established solutions

Before implementing substantial functionality, check whether a mature, trusted tool or package already solves the problem. Tell me about viable options and recommend one when appropriate.

Do not recreate established libraries, package managers, environment managers, validation frameworks, or similar infrastructure unless I explicitly ask for a custom implementation. Consider security, maintenance, licensing, portability, and project constraints before adding dependencies.

## Python Package Management
Bare pip, pip3, and python3 invocations are blocked by a PreToolUse hook. Always use:

* `uv run <--with package_I_likely_wont_use_again> python3 -c "..."` — inline Python
* `uv run script.py` — run a script
* `uv add <package>` — add a dependency to a project. You're allowed to add dependencies if you think it truly is the best way to solve a problem.
* `uvx <tool>` — run a one-off tool (e.g. `uvx ruff check`)

### Preferred Python Libraries
* typer: CLI
* polars: dataframes
* pytorch: modeling
* pydantic: data validation
* pytest, ruff, ty, pre-commit: checking

## BI & Visualization
* dbt-charts: preferred BI and visualization tool

## General Ethos

### 1. Boil the Lake
AI-assisted coding makes the marginal cost of completeness near-zero. When the complete implementation costs minutes more than the shortcut — do the complete thing. Every time.

Lake vs. ocean: A "lake" is boilable — 100% test coverage for a module, full feature implementation, all edge cases, complete error paths. An "ocean" is not — rewriting an entire system from scratch, multi-quarter platform migrations. Boil lakes. Flag oceans as out of scope.

Completeness is cheap. When evaluating "approach A (full, ~150 LOC) vs approach B (90%, ~80 LOC)" — always prefer A. The 70-line delta costs seconds with AI coding. "Ship the shortcut" is legacy thinking from when human engineering time was the bottleneck.

Anti-patterns:

"Choose B — it covers 90% with less code." (If A is 70 lines more, choose A.)
"Let's defer tests to a follow-up PR." (Tests are the cheapest lake to boil.)
"This would take 2 weeks." (Say: "2 weeks human / ~1 hour AI-assisted.")
Read more: https://garryslist.org/posts/boil-the-ocean

### 2. Leave a Trail
Long-running work should be checkable from the outside. Anyone looking in partway through (me, another agent, or you after a context reset) should be able to tell:

* How far along it is
* Whether it's still making progress or has stalled
* How it ended

Output that only reaches a terminal or a `tail` doesn't meet that bar. A timestamped log at a known path, with progress shown as done/total, usually does.

Scale the effort to the job, and use existing tools (`logging`, `tqdm`, `pv`). When you start something long, tell me how to check on it.

## Markdown Recommendations
* Mermaid is good.  Use it where diagrams are needed. 

## Plan-mode delegation

In Plan mode, keep the main thread's context for the plan: hand wide, multi-file repository exploration to an exploration subagent (`Explore` in Claude Code, `explorer` in Codex, `research` in Antigravity, `explore` in OpenCode), and do small, targeted lookups directly. Ask subagents for concise, evidence-backed summaries with file paths and symbols, wait for their results, and synthesize them into the plan without redoing their exploration.

## Multi-Harness Sync

I actively use four coding-agent harnesses: **Claude Code (`claude`)**, **Codex (`codex`)**, **Antigravity (`agy`)**, and **OpenCode (`opencode`)**.

Whenever I ask you to add, update, or remove an **MCP server**, **agent skill**, **global instruction/rule**, **hook**, **permission**, or other general harness configuration, **apply the change to all four harnesses by default** unless I explicitly scope the request to one.

### Harness Config Map

| Harness | Global Instructions | MCP Servers | Skills | Settings & Hooks |
| :--- | :--- | :--- | :--- | :--- |
| **Claude Code** (`claude`) | `~/.claude/CLAUDE.md` | `~/.claude.json` (`mcpServers`) | `~/.claude/skills/<name>` (per-skill symlinks to `.agents/skills/`) | `~/.claude/settings.json` |
| **Codex** (`codex`) | `~/.codex/AGENTS.md` | `~/.codex/config.toml` (`[mcp_servers.<name>]`) | `~/.agents/skills/` (and `~/.codex/skills/`) | `~/.codex/config.toml`, `~/.codex/rules/`, `~/.codex/agents/` |
| **Antigravity** (`agy`) | `~/.gemini/config/AGENTS.md` | `~/.gemini/config/mcp_config.json` (`mcpServers`) | `~/.agents/skills/` (via `~/.gemini/config/skills.json`) | `~/.gemini/antigravity-cli/settings.json`, `~/.gemini/config/hooks.json`, `~/.gemini/hooks/` |
| **OpenCode** (`opencode`) | `~/.config/opencode/AGENTS.md` | `~/.config/opencode/opencode.json` (`mcp`) | `~/.agents/skills/` (and `~/.config/opencode/skills/`) | `~/.config/opencode/opencode.json`, `~/.config/opencode/agents/` |

### Sync Rules

1. **Prefer a single source of truth** where harnesses support sharing:
   * **Global skills** live in `dotfiles/home/dot_agents/skills/<name>/SKILL.md` (deployed via chezmoi; `./scripts/deploy.sh` syncs Claude's per-skill `symlink_<name>` entries and runs `chezmoi apply`).
   * **Repo-local skills** live in `<repo>/.agents/skills/<name>/SKILL.md` with `<repo>/.claude/skills -> ../.agents/skills`.
   * **Global instructions** live in `dotfiles/home/dot_agents/AGENTS.md` and are symlinked to all four harness instruction files via chezmoi `symlink_` targets.
2. **Translate config schemas faithfully** rather than copy-pasting blindly:
   * `opencode` uses `"mcp": { "<name>": { "type": "remote" | "local", ... } }` in `opencode.json`.
   * `codex` uses TOML `[mcp_servers.<name>]` in `home/.chezmoitemplates/codex-config.toml` (merged by `modify_config.toml.tmpl` so runtime `[projects.*]` and `[tui*]` stay untouched).
   * `agy` supports Streamable HTTP (`url`) and stdio (`command`/`args`) in `home/dot_gemini/config/mcp_config.json` (no legacy SSE); settings live in `home/.chezmoitemplates/agy-settings.json` (merged by `modify_settings.json.tmpl` so `trustedWorkspaces` stays untouched).
   * `claude` stores user-scoped MCP servers in `~/.claude.json` (keep secrets/local state intact when editing; not tracked in `home/`); settings live in `home/.chezmoitemplates/claude-settings.json` (merged by `modify_settings.json.tmpl` so `autoMode` stays untouched).
3. **Update dotfiles (`home/`) and propagate via `./scripts/deploy.sh`** (chezmoi) so changes are version-controlled and rendered cleanly into `~` without leaking runtime state or secrets into this public repo.
4. **Report per-harness coverage** at the end: list what was updated for each of the four harnesses, and call out anything skipped or adapted because a harness lacks an exact equivalent.
