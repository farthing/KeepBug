# KeepBug

An error catcher and an error list in one small addon for World of Warcraft.

- **Catches from the first moment.** Its folder is `!KeepBug`, so the game loads it before
  every other addon: errors other addons make while they load are caught too.
- **What it catches:** Lua errors in any addon, actions the game blocked or forbade an addon
  or a macro (also those it only mentions in chat), and the game's own Lua warnings. The same error again is counted, not listed
  twice.
- **A spider on the minimap.** Blue while this session has caught nothing, **red** from the
  first thing caught. Left click opens the list, right click asks whether to forget every
  error, drag moves it.
- **The list** (`/bug`): one entry at a time, with its addon, how often, when, the stack, and
  the local variables on request. This session, the last session, or everything kept. The text
  can be selected and copied (Select all, then Ctrl+C) for a report.
- **Quiet.** One line in chat when something is caught, at most one every ten seconds.
- **Needs nothing.** No libraries, no other addon.

## Commands

| | |
|---|---|
| `/bug` | open or close the list |
| `/bug clear` | forget every error kept |
| `/bug minimap` | show or hide the minimap button |
| `/bug chat` | the lines in chat, off or on |
| `/bug demo` | made-up examples, to see what the list looks like; again for your own list, which is kept |
| `/bug size` | the window back to its own size (hold the right mouse button on it and drag to size it) |

`/keepbug` does the same as `/bug`.

## Game versions

One download for World of Warcraft: Forever and for the Classic clients (Classic Era, The
Burning Crusade Classic, Mists of Pandaria Classic). `DEVLOG.md` says which of them it has
actually been run on.

## With BugGrabber

When BugGrabber is installed and switched on, it holds the game's error handler. KeepBug then
leaves the errors to it (two catchers would fight over them), says so once at login, and only
records blocked actions. Switch BugGrabber and BugSack off to use KeepBug fully.

## Also by me

- [Keepnet](https://github.com/farthing/Keepnet): fishing with one key, a live panel and a history of every session.
- [Keepbag](https://github.com/farthing/Keepbag): all your bags in one window, with bank and guild bank windows you can look into anywhere.
- [Keepglow](https://github.com/farthing/Keepglow): Bartender4 buttons that light up when they are worth pressing.

## For developers

- `!KeepBug\` is the addon. `tools\install.ps1` copies it into the game.
- `tests\run_tests.py` runs it outside the game against a stand-in (Python 3 with `lupa`).
- `tools\make_art.py` draws the two icons; `tools\release.py` builds the zip.
- `DEVLOG.md` has the state of the work and what is still unseen in the game.

MIT licence. Credits in `CREDITS.md`.
