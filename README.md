# agy-rex-resume

![Auto-Resume for Antigravity CLI (agy) in Rex](assets/hero.png)

Zero-daemon [Program Resume Protocol (OSC 7577)](https://www.superlogical.com/rex/docs/build/program-resume) plugin for **Google Antigravity CLI (`agy`)** in [**Rex**](https://www.superlogical.com/rex/docs/what-is-rex) — giving `agy` the same automatic server-restart recovery that `pi` and Claude Code have out of the box.

> Forked from [night-snack/agy-rex-resume](https://github.com/night-snack/agy-rex-resume) with full support for macOS Homebrew Cask (`antigravity-cli`) wrapper installs. See [CHANGELOG.md](CHANGELOG.md) for details.

## Why

When a Rex server restarts (`systemctl --user restart rex` or machine reboot):
- `pi` natively emits signed `OSC 7577` reports (`pi --session <uuid>`) and matches Rex's built-in `pi` trust rule.
- `agy` does not emit `OSC 7577` natively and has no built-in Rex trust rule, so `agy` panes fall back to an empty shell.

`agy-rex-resume` bridges both sides without background daemons, state files, or patching `agy`.

## Architecture

1. **Self-contained `agy` plugin** (`plugin.json` + `hooks.json` + `rex-resume.py`, ~210 lines of stdlib Python):
   - Runs on `SessionStart` and turn-0 `PreInvocation` (`invocationNum == 0` -> completely stateless, no disk cache).
   - Walks parent PIDs (`/proc` on Linux, `ps -ww` on macOS) to locate the owning `agy` or `antigravity` process, reads its `OSC7577_TOKEN`, and writes a SHA-256 signed `OSC 7577` sequence (`<program> --resume <conversationId>` + `cwd`) atomically to the PTY (`/proc/<pid>/fd/*` on Linux, `ps -o tty=` / `/dev/tty` on macOS).
   - For macOS Homebrew Cask installs where `agy` is a bash wrapper that `exec`s the `antigravity` binary inside `Caskroom`, `rex-resume.py` reports the running `antigravity` executable's absolute path in `argv[0]` so Rex verifies process ownership without `program_differs`.
   - **Subagent guard**: cross-checks open `presence/<uuid>.lock` descriptors (Linux) and read-only queries `conversation_summaries.db` (`parent_conversation_id`, `nesting_depth`) so subagents never overwrite the parent TUI's conversation ID.
2. **Rex trust + detection rules** (`rex/init.lua`):
   - `resume.trust.agy` and `resume.trust.agy_new`: trust `OSC 7577` `agy --resume <uuid>` reports, keep interactive flags (`--dangerously-skip-permissions`, `--model`, `--effort`, `--mode`, `--agent`, `--sandbox`, `--add-dir`, etc.), drop one-shot/picker flags, preserve `AGY_CLI_DISABLE_AUTO_UPDATE`, and set `detect = true` for both active sessions and fresh welcome-screen panes.
   - `resume.trust.agy_homebrew` and `resume.trust.agy_homebrew_new` (auto-registered on macOS Homebrew Cask installs): dynamically inspect `$HOMEBREW_PREFIX/bin/agy`, `/opt/homebrew/bin/agy`, or `/usr/local/bin/agy` at Rex load time to resolve the `exec ".../antigravity"` binary path and register matching rules without hardcoding versions or requiring `antigravity` on `PATH`.

## Installation

### 1. Install the `agy` plugin

```bash
agy plugin install https://github.com/syxb2/agy-rex-resume
```

Or from a local clone:

```bash
agy plugin install /path/to/agy-rex-resume
```

Verify with:

```bash
agy plugin list
```

### 2. Add the Rex resume rules

Copy [`rex/init.lua`](rex/init.lua) to `~/.config/rex/init.lua` (or append its `rex.set(...)` blocks if you already have an `init.lua`), then validate and hot-reload Rex:

```bash
mkdir -p ~/.config/rex
cp rex/init.lua ~/.config/rex/init.lua
rex config check
rex config reload
```

`rex config check` should report zero warnings with:
- **10 resume rules** on Linux or standalone `agy` installs (`8 built-in + agy + agy_new`).
- **12 resume rules** on macOS Homebrew Cask installs (`8 built-in + agy + agy_new + agy_homebrew + agy_homebrew_new`).

#### macOS Homebrew upgrades

Because `rex/init.lua` resolves the `Caskroom` binary path dynamically when Rex loads its config, you do not need to edit `~/.config/rex/init.lua` after `brew upgrade antigravity-cli` — just run `rex config reload` (or restart Rex) so Rex picks up the new version's path.

## Verification

From inside an active `agy` pane in Rex:

```bash
rex block call -b "$REX_BLOCK" program_resume_records
```

Once a conversation has started (`SessionStart` / `PreInvocation`), `chosen: true` and `trusted: true` appear:
- **Linux / standalone `agy`**: `rule: "agy"` and `command: ["agy", "--resume", "<uuid>", ...]`.
- **macOS Homebrew Cask**: `rule: "agy_homebrew"`, `command: ["/opt/homebrew/Caskroom/antigravity-cli/<version>/antigravity", "--resume", "<uuid>"]`, and `env: ["AGY_CLI_DISABLE_AUTO_UPDATE=true"]`.

## Rollback

```bash
agy plugin uninstall rex-resume
rm -f ~/.config/rex/init.lua
rex config reload
```
