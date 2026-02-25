# vibe

Vibe coding workspace manager — one command to scaffold a project, launch Claude Code full-screen with a dev server running in the background, and persist sessions across terminal closures.

## Install

```bash
brew tap attackonmorty/tap
brew install vibe
```

Or manually:

```bash
curl -o /usr/local/bin/vibe https://raw.githubusercontent.com/attackonmorty/vibe/main/vibe
chmod +x /usr/local/bin/vibe
```

### Requirements

- [tmux](https://github.com/tmux/tmux)
- [Claude Code](https://docs.anthropic.com/en/docs/claude-code)
- [pnpm](https://pnpm.io/) (for scaffolding)

## Usage

```bash
vibe new                              # Scaffold a new project from template
vibe clone <url>                      # Clone a repo and start a session
vibe <project>                        # Start or reattach to a project
vibe start <project>                  # Same as above
vibe stop <project>                   # Kill a project's tmux session
vibe stop --all                       # Kill all vibe sessions
vibe list                             # Show active vibe sessions
vibe template add <name> -- <cmd>     # Save a custom template
vibe template list                    # Show saved templates
vibe template rename <old> <new>      # Rename a template
vibe template remove <name>           # Remove a template
```

## How It Works

### Lifecycle

```
vibe new     → scaffold a new project, then open Claude + dev server
vibe clone   → clone a repo, install deps, then open Claude + dev server
vibe foo     → folder exists, no session → auto-install deps if needed → create tmux session → attach
vibe foo     → session alive with both windows → just reattach
vibe foo     → session alive but a window was killed → recreate session
vibe stop foo → kill tmux session
Ctrl+B D (detach) → session stays alive in background
```

### Tmux Layout

```
Session: vibe-foo
├── Window 0: claude [--continue]
└── Window 1: dev server
```

Each runs full-screen in its own window. Press `Ctrl+B N` to switch between them.

### Package Manager Detection

The dev command is auto-detected. First the package manager is detected from lock files, then `package.json` scripts are checked for `dev`, `start`, `serve` (in that order). If no script is found, a plain shell is opened.

| Lock file                | Package manager |
| ------------------------ | --------------- |
| `bun.lockb` / `bun.lock` | `bun`           |
| `pnpm-lock.yaml`         | `pnpm`          |
| `yarn.lock`              | `yarn`          |
| (fallback)               | `npm`           |

### Templates

`vibe new` shows a selector with built-in and custom templates:

```
Select a template:

  ❯ Next.js + shadcn
    mira
    Cancel
```

Add custom templates:

```bash
vibe template add mira -- pnpm dlx shadcn@latest create --preset "https://..." --template next
```

Manage templates:

```bash
vibe template list            # Show saved templates
vibe template rename mira pink  # Rename a template
vibe template remove mira       # Remove a template
```

Custom templates are stored in `~/.vibe/templates.conf`.

## License

MIT
