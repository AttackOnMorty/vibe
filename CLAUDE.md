# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## What This Is

`vibe` is a single-file bash CLI tool (~370 lines) that manages tmux sessions for vibe coding workflows. It pairs Claude Code with a dev server in separate tmux windows.

## Architecture

Everything lives in one file: `vibe`. No build step, no dependencies beyond bash, tmux, and Claude Code.

### Key design patterns

- **Tmux sessions** are named `vibe-<project>` to avoid conflicts. Each session has 2 windows: window 0 (Claude Code) and window 1 (dev server).
- **Commands are sent via `tmux send-keys`** rather than running as the window process. This ensures Ctrl+C stops the process but keeps the window alive (drops to user's default shell).
- **`select_option`** is a custom arrow-key selector that returns the choice via a global `SELECTED_OPTION` variable (not return code) because `set -e` would kill the script on non-zero returns.
- **Package manager detection** uses lock files (`detect_pkg_runner`), and **dev command detection** checks `package.json` scripts for `dev`, `start`, `serve` in order (`detect_dev_cmd`).
- **Custom templates** are stored in `~/.vibe/templates.conf` as `name|command` lines. Commands are saved with `printf '%q'` escaping to handle special characters (like `&` in URLs).
- **On reattach**, both windows are checked — if Claude or the dev server exited to a shell, they're automatically restarted.
- **Always uses `claude --continue`** since Claude Code stores session data in `~/.claude/projects/`, not in the project directory.

### Subcommand routing

`main()` dispatches via a case statement. Bare project names (no subcommand) route to `cmd_start`.

## Testing

No automated tests. Verify manually:
- `./vibe --help` — check help output renders correctly
- `bash -n ./vibe` — syntax check
- Test tmux session lifecycle: start, detach (Ctrl+B D), reattach, stop

## Distribution

Distributed via Homebrew tap. The formula lives in a separate repo (`attackonmorty/homebrew-tap`). This repo is tagged with releases and the formula points to the release tarball.

## Style

- User-facing messages use emoji and a playful tone
- Internal comments are straightforward
- `set -euo pipefail` is on — arithmetic expressions that can return 0 (falsy) need `|| true` to avoid silent exits
