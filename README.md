# Codex Hydra

> Switch between multiple Codex accounts while keeping one shared workspace for
> chats, sessions, memories, and thread state.

[![Shell](https://img.shields.io/badge/shell-bash-4EAA25?style=flat-square)](https://www.gnu.org/software/bash/)
[![Platform](https://img.shields.io/badge/platform-macOS%20%7C%20Linux-lightgrey?style=flat-square)](#requirements)
[![Codex](https://img.shields.io/badge/Codex-profile%20manager-111827?style=flat-square)](#what-it-does)

`codex-hydra.sh` is a small Bash profile manager for the Codex CLI. It lets you
run Codex with different account-specific homes while sharing the conversation
history and memory files that make Codex useful across sessions.

The result is simple:

- one profile per Codex account
- one shared store for chats and memories
- one command to launch, inspect, repair, migrate, or open profile shells

```text
~/.codex/
  profiles/
    codex-1m/          account-local Codex home
    codex-12m/         account-local Codex home
  shared/
    sessions/          shared sessions
    memories/          shared memories
    history.jsonl      shared history
    state_5.sqlite     shared thread state
```

## What It Does

Codex normally reads and writes data through `CODEX_HOME`. Codex Hydra uses that
environment variable to give each account its own profile directory:

```text
CODEX_HOME=~/.codex/profiles/<profile-name>
```

Inside every profile, Hydra links shared resources back to `~/.codex/shared`:

- `AGENTS.md`
- `agents/`
- `memories/`
- `sessions/`
- `shell_snapshots/`
- `history.jsonl`
- `session_index.jsonl`
- `state_5.sqlite`

This keeps authentication and account-local configuration separated by profile,
while chats, memory, and session state remain available everywhere.

## Highlights

- Interactive terminal menu with profile selection and status views.
- Direct CLI mode for scripting and fast launches.
- Shared Codex chats, memories, sessions, shell snapshots, and SQLite state.
- Automatic default profile setup on first run.
- Safe migration path for older local Codex state.
- Link repair and profile inspection tools.
- Optional `tmux` integration for profile-specific terminal sessions.
- Profile add, rename, and archive workflows.

## Requirements

Required:

- Bash
- Codex CLI available as `codex`
- A Unix-like system with standard shell tools

Recommended:

- `sqlite3`, required when migrating existing Codex SQLite state
- `tmux`, only needed for `--tmux` or the tmux menu option

## Quick Start

Clone or download this repository, then make the script executable:

```bash
chmod +x codex-hydra.sh
```

Run the interactive menu:

```bash
./codex-hydra.sh
```

On first run, Hydra creates:

- `~/.codex/profiles/codex-1m`
- `~/.codex/profiles/codex-12m`
- `~/.codex/shared`

You can then choose a profile and launch Codex from the menu.

## Optional Install

To run Hydra from anywhere, place a symlink somewhere on your `PATH`:

```bash
mkdir -p "$HOME/.local/bin"
ln -s "$PWD/codex-hydra.sh" "$HOME/.local/bin/codex-hydra"
```

Then launch it with:

```bash
codex-hydra
```

If `~/.local/bin` is not already on your `PATH`, use a different directory that
already is, such as `~/bin`.

## Usage

### Interactive Mode

```bash
./codex-hydra.sh
```

The menu lets you:

1. Open Codex with a selected profile
2. Open `tmux` with a selected profile
3. Inspect a profile
4. Repair shared links
5. Activate a profile shell
6. Migrate shared chats and memories
7. Add a new profile
8. Rename a profile
9. Archive a profile
10. Quit

### Command Line Mode

Launch Codex with a specific profile:

```bash
./codex-hydra.sh --codex codex-1m
```

Pass arguments through to Codex:

```bash
./codex-hydra.sh --codex codex-12m resume <session-id>
```

Launch the last-used profile:

```bash
./codex-hydra.sh --last
```

Resume a saved shared session:

```bash
./codex-hydra.sh --resume <session-id>
```

Open a shell with a profile active:

```bash
./codex-hydra.sh --shell codex-1m
```

Open a profile-specific `tmux` session:

```bash
./codex-hydra.sh --tmux codex-1m
```

Inspect a profile:

```bash
./codex-hydra.sh --inspect codex-1m
```

Repair shared links for a profile:

```bash
./codex-hydra.sh --repair codex-1m
```

Migrate existing local Codex state into the shared store:

```bash
./codex-hydra.sh --migrate-shared-state
```

Show help:

```bash
./codex-hydra.sh --help
```

## How Profiles Work

Each profile is a directory under:

```text
~/.codex/profiles/
```

Profile names must:

- be 1 to 64 characters long
- start with a letter or number
- use only letters, numbers, `.`, `_`, or `-`
- not start with `.`
- not contain `/`

Hydra records the last-used profile in:

```text
~/.codex/profiles/.last_used
```

When you launch Codex through Hydra, it exports:

```bash
CODEX_HOME="$HOME/.codex/profiles/<profile-name>"
CODEX_PROFILE_NAME="<profile-name>"
```

It also writes a lightweight active-session marker so that risky actions like
renaming, archiving, or migrating can detect currently active profiles.

## Shared State

Hydra uses this directory as the shared store:

```text
~/.codex/shared
```

Every profile links shared Codex state back to that directory. This means you can
switch accounts without losing access to the same sessions and memories.

The script can repair those links at any time:

```bash
./codex-hydra.sh --repair <profile>
```

## Migration

If you already used Codex before installing Hydra, you may have existing state in
`~/.codex` or in older profile directories. Hydra detects this and asks you to
run:

```bash
./codex-hydra.sh --migrate-shared-state
```

Migration does the following:

- creates a timestamped backup under `~/.codex/profiles/.backups`
- merges sessions, memories, agents, and shell snapshots into `~/.codex/shared`
- deduplicates JSONL history and session index files
- merges compatible SQLite state databases when `sqlite3` is available
- relinks all profiles to the shared store

Before migration, close active Codex, shell, and `tmux` sessions that are using
Hydra profiles. The script refuses to migrate while a profile appears active.

## Directory Reference

```text
~/.codex/
  profiles/
    .active/           active profile markers
    .archive/          archived profiles
    .backups/          migration and relink backups
    .last_used         last selected profile
    <profile>/         one account-local Codex home
  shared/
    .migration_complete
    AGENTS.md
    agents/
    memories/
    sessions/
    shell_snapshots/
    history.jsonl
    session_index.jsonl
    state_5.sqlite
```

Older Hydra layouts under `~/.codex-profiles` are migrated automatically when it
is safe to do so.

## Common Workflows

Create a new profile from the menu:

```bash
./codex-hydra.sh
```

Then choose:

```text
[7] Add a new profile
```

Launch two different account profiles in separate terminals:

```bash
./codex-hydra.sh --codex codex-1m
./codex-hydra.sh --codex codex-12m
```

Open a disposable profile shell:

```bash
./codex-hydra.sh --shell codex-1m
```

Inside that shell, `CODEX_HOME` points at the selected profile, so direct Codex
commands use that profile until you exit the shell.

## Troubleshooting

### `Profile '<name>' does not exist.`

Create it from the interactive menu:

```bash
./codex-hydra.sh
```

Then choose `Add a new profile`.

### `Existing Codex chat state was found`

Run the migration once:

```bash
./codex-hydra.sh --migrate-shared-state
```

### `tmux is not installed or not in PATH.`

Install `tmux`, or use `--shell` / `--codex` instead.

### Shared links look wrong

Repair the profile:

```bash
./codex-hydra.sh --repair <profile>
```

Then inspect it:

```bash
./codex-hydra.sh --inspect <profile>
```

### Migration refuses to run

Close Codex, profile shells, and profile `tmux` sessions, then retry:

```bash
./codex-hydra.sh --migrate-shared-state
```

## Safety Notes

Hydra avoids silently overwriting existing local state. When it needs to move or
replace files, it writes timestamped backups under:

```text
~/.codex/profiles/.backups
```

Profile archiving moves profiles under:

```text
~/.codex/profiles/.archive
```

Archive operations do not delete profile directories permanently.

## Publishing Note

This repository should contain the script and documentation only. Do not commit
your real `~/.codex` directory, profile folders, shared sessions, memories, or
backup files. Those may contain private account data and conversation history.
