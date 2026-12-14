# Changelog

All notable changes to this project will be documented in this file.

The format is based on [Keep a Changelog](https://keepachangelog.com/en/1.1.0/),
and this project adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Fixed

- **macOS `ps` column truncation (`rex-resume.py`)**: Pass `-ww` to `ps -ww -o ppid=,comm= -p <pid>` so long Homebrew Caskroom executable paths are not truncated at 80 columns when stdout is piped.
- **Homebrew Cask process name detection (`rex-resume.py`)**: Match both `agy` and `antigravity` in `find_agy_process()`, since macOS Homebrew Cask installs `agy` as a bash wrapper that `exec`s `.../antigravity`.
- **Rex `program_differs` and `no_rule` rejections on macOS (`rex-resume.py`, `rex/init.lua`)**: Emit the actual running `antigravity` executable's absolute path in `OSC 7577` `argv[0]` instead of the Homebrew bash wrapper `agy`, and dynamically resolve the Homebrew wrapper target in `rex/init.lua` to register `resume.trust.agy_homebrew` and `resume.trust.agy_homebrew_new` using that exact absolute path (avoiding bare `antigravity`, which is not on `PATH`).

### Changed

- **Environment preservation (`rex/init.lua`)**: Keep `AGY_CLI_DISABLE_AUTO_UPDATE` across restarts (`env = { ["AGY_CLI_DISABLE_AUTO_UPDATE"] = "keep" }`) so Homebrew's auto-update suppression is preserved when Rex launches the `antigravity` binary directly.

## [1.0.0] - 2026-12-14

### Added

- Initial release of the `agy-rex-resume` plugin (`plugin.json`, `hooks.json`, `rex-resume.py`, `rex/init.lua`).
- Stateless `OSC 7577` Program Resume reporting on `SessionStart` and turn-0 `PreInvocation` with subagent guard (`presence/<uuid>.lock` and `conversation_summaries.db`).
- Rex resume trust and process detection rules (`resume.trust.agy` and `resume.trust.agy_new`).
- Project documentation (`README.md`) with logo and hero assets.
