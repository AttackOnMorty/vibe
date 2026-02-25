# vibe

Vibe coding from anywhere, on any device, with one command.

Launch Claude Code + dev server in a tmux session, switch between them with a keystroke, and pick up right where you left off — from your phone, tablet, or laptop.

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

## Quick Start

```bash
vibe new                # Scaffold a project from a template
vibe myapp              # Launch Claude + dev server
# Ctrl+B N to switch windows, Ctrl+B D to detach
vibe myapp              # Reattach later — everything's still running
vibe kill myapp         # Done? Kill the session
```

## Commands

```bash
vibe new                              # Scaffold a new project from template
vibe clone <url>                      # Clone a repo and start a session
vibe <project>                        # Start or reattach to a project
vibe kill <project>                   # Kill a session
vibe kill --all                       # Kill all vibe sessions
vibe list                             # Show active sessions
```

## Tmux Layout

Each project gets a tmux session with two windows:

```
Session: vibe-myapp
├── Window 0: Claude Code
└── Window 1: Dev server
```

| Shortcut   | Action                             |
| ---------- | ---------------------------------- |
| `Ctrl+B N` | Switch between Claude & dev server |
| `Ctrl+B D` | Detach (session keeps running)     |
| `Ctrl+B 0` | Jump to Claude window              |
| `Ctrl+B 1` | Jump to dev server window          |

## Templates

`vibe new` shows a selector with built-in and custom templates:

```
✨ Pick your vibe:

  ❯ Next.js + shadcn
    Cancel
```

Add custom templates with `{}` as a placeholder for the project name:

```bash
vibe template add "dotnet-web" -- dotnet new web -o {}
```

When you pick a template with `{}`, vibe prompts for a project name and substitutes it in.

Manage templates:

```bash
vibe template list                    # Show saved templates
vibe template rename <old> <new>      # Rename a template
vibe template remove <name>           # Remove a template
```

## License

MIT
