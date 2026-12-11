# Roblox Game Starter Kit: notes for Claude

> **Helping someone set up their PC or make a game?** Stop here and follow `CLAUDE-SETUP.md`. Everything below is
> for maintaining the kit itself (the person who built it, working on new features), not for the person using it.

## Status at a glance (updated by `wrap up`; all projects: `PROJECTS.md` in akglv-lv/trading-lab)
- **Now:** working; last changes Dec 4 (root CLAUDE.md) and Dec 10 (watch-tiktok skill).
- **Next:** nothing open.
- **Waiting on owner:** nothing known.
- **Lives only on the PC:** the games made with the kit live in `Documents\RobloxGames` on each PC (each has its own private repo).

## What this kit is
A kit that lets a beginner (the maintainer's sibling, on Windows) make Roblox games with Claude doing the coding.
The kid brings ideas; Claude builds them and teaches as it goes. They also make a game with a friend, **Phil**,
which was started in Studio before the kit existed (that's why the "existing game" path exists).

Design principles that every change should keep:
- **The user never needs a terminal, git, or to read code.** Claude does the technical work; the user only clicks
  things Claude can't (Studio buttons, websites, sign-ins), one step at a time.
- **Ask as little as possible.** Collect answers in one round, pick sensible defaults, never ask "shall I continue?".
- **Plain, short, friendly language.** No jargon; explain a word the first time it appears.
- **Never lose their work.** Git + private GitHub backup on every game; Studio scripts are imported before Rojo connects.

## Layout
| Path | What it is |
|---|---|
| `README.md` | Two-line pointer: paste the setup message into Claude, or read START-HERE.md |
| `START-HERE.md` | The by-hand guide for the user (install apps, run the .bat files, `/start`) |
| `WHAT-TO-SAY.md` | Example prompts and the command list, for the user |
| `CLAUDE-SETUP.md` | Script Claude follows to set up a new PC end to end (uses the scripts below with flags) |
| `1-SETUP.bat` → `scripts/setup.ps1` | Installs Git, GitHub CLI, Rokit (+ rojo/selene/stylua/lune), the Rojo Studio plugin, sets git name/email, `gh auth login`, registers the Roblox Studio MCP server with the Claude app. Prints `[OK]/[WARN]/[FAIL]` lines and a summary. Flags: `-GitName -GitEmail -NoLogin -Check` |
| `2-NEW-GAME.bat` → `scripts/new-game.ps1` | Copies `template/` to `Documents\RobloxGames\<slug>`, fills `{{GAME_NAME}}`, `rokit install`, `git init` + first commit, `gh repo create --private --push`. Mode 1 = new game (coin demo); Mode 2 = existing Studio game (empties `src/` scripts, swaps in `existing/` files). Flags: `-Name -Parent -Mode -Offline` (`-Offline` = no GitHub/Explorer, for testing) |
| `3-JOIN-A-FRIENDS-GAME.bat` → `scripts/join-game.ps1` | For a partner who also has Claude: `gh repo clone` the friend's game into `Documents\RobloxGames` |
| `existing/` | Files used by Mode 2: a minimal `Config.lua`, matching `config.luau` test, and `IMPORT-FIRST.md` (steps for Claude to copy Studio scripts into `src/` before Rojo connects) |
| `template/` | **The game folder every new game starts from** (see below) |

`{{GAME_NAME}}` is replaced in: `default.project.json`, `CLAUDE.md`, `README.md`, `IDEAS.md`, `docs/PARTNER.md`,
`src/ReplicatedStorage/Shared/Config.lua`. If you add the placeholder to a new file, add the file to that list in `new-game.ps1`.

### `template/` (becomes the user's game folder)
- `CLAUDE.md`: how Claude works in a game folder (tone, session-start routine, two-person workflow, commit checks,
  code rules, Studio MCP tools, testing). This is the most important file in the kit; most behaviour changes go here.
- `.claude/skills/<name>/SKILL.md`: the user's slash commands: `start`, `idea`, `fix`, `test`, `ship`, `teamup`,
  `grab`, `thumbnail`, `launch-ready`, `update-kit`. A new command needs: the skill folder, a line in
  `template/CLAUDE.md` ("Easy commands"), `template/README.md`, and `WHAT-TO-SAY.md`.
- `.claude/settings.json`: pre-approved tools (Bash and PowerShell variants of git/gh/rojo/selene/stylua/lune/rokit, Studio MCP).
- `docs/GAME-TIPS.md`: lessons from a real published game (first 5 minutes, phones, performance, saves, cheating, Robux, rules).
- `docs/PARTNER.md`: guide for a friend working in Studio without Claude.
- `IDEAS.md`: the game's to-do list. `docs/MY-GAME.md` is created by `/start` (not in the template).
- `scripts/watch-pull.ps1`: background `git pull` loop so a partner's pushes reach the owner's Rojo.
- `src/` (Luau, synced by Rojo via `default.project.json`, all with `$ignoreUnknownInstances`):
  - `ServerScriptService/GameServer.server.lua`: remotes (created in code via `remote()`), coin spawning, upgrades, `/coins` test command.
  - `ServerScriptService/DataManager.lua`: DataStore saving with retries, autosave, `defaultData()`, kick-instead-of-blank-save on load failure, `StudioFreshSave` attribute.
  - `ReplicatedStorage/Shared/Config.lua`: every number in the game.
  - `StarterPlayer/StarterPlayerScripts/GameClient/init.client.lua`: UI framework (`App` with `makePanel`, `makeRow`, `button`, `label`, `toast`, `onState`, `fire`, colours `App.C`); panels in `Panels/*.lua` shaped `return function(App) ... end`.
  - `CoinSpin.client.lua`: example of per-frame motion on the client.
  - The coin + upgrades game is **only a demo** to be replaced by the user's idea.
- `tests/config.luau`: lune checks on Config values. `.github/workflows/check.yml`: CI runs selene, stylua --check, lune tests, rojo build.
- `rokit.toml` pins rojo 7.7.0, selene 0.31.0, StyLua 2.5.2, lune 0.10.5.

## How updates reach users
- Games copy `template/` once; after that they get kit changes only through **`/update-kit`**, which downloads
  `https://github.com/akglv-lv/roblox-starter-kit/archive/refs/heads/main.zip`. So: **the repo must stay public and
  changes only reach users once they're on `main`.**
- `/update-kit` replaces skills, `GAME-TIPS.md`, `watch-pull.ps1`; merges `settings.json`, `CLAUDE.md`, `PARTNER.md`;
  never touches `src/`, `tests/`, `default.project.json`, `IDEAS.md`, `docs/MY-GAME.md`. If you add a new
  kit-managed file to the template, add it to `update-kit/SKILL.md` too, or existing games never get it.

## Working on the kit
- Target platform is **Windows**: `.ps1` scripts (CRLF, see `.gitattributes`), PowerShell 5.1-compatible, run with
  `-NoProfile -ExecutionPolicy Bypass`. Scripts prepend `~\.rokit\bin`, GitHub CLI and Git to `$env:Path` because
  freshly installed tools aren't on PATH yet. This cloud container is Linux, so the `.ps1` scripts can't be run
  here as-is; `pwsh` (if installed) can at least syntax-check them, and `new-game.ps1 -Offline` exists for testing.
- Write files as UTF-8 without BOM (the scripts use `New-Object Text.UTF8Encoding $false`).
- Luau in `template/`: tabs, 160 columns (`stylua.toml`), selene must show 0 errors, comments explain *why* in
  beginner-friendly words (the user reads the code to learn).
- User-facing text (docs, script output, skill instructions to say to the user) follows the tone rules above.
- Keep `START-HERE.md`, `WHAT-TO-SAY.md`, `template/README.md` and `template/CLAUDE.md` consistent when commands or steps change.

## History
- 2026-09-29: initial kit (setup scripts, template game, commands, game tips); fewer questions + pre-approved tools,
  `/thumbnail`, `/launch-ready`, `/update-kit`; `/start` API-access step optional; setup verifies the Rojo plugin file installed.
- Add a line here when something notable changes, so future sessions know what was done and why.
