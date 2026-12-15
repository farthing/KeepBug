# Credits

KeepBug's code was copied from no other author's addon. Code was taken over only from the
same author's own addons, Keepbag and Keepnet (MIT). Ideas that came from someone else's work
are listed here and noted where they are used.

| From | Licence | What KeepBug took | Where |
|---|---|---|---|
| **BugGrabber / BugSack** (Funkeh and contributors) | All rights reserved; **nothing read or copied** (their TOC files only, to see how they are named) | The idea of an error catcher whose folder name starts with `!` so the game loads it first, beside a list to read the errors in; the `/bug` command word; stepping aside when BugGrabber is installed | `!KeepBug\Grabber.lua`, `Sack.lua` |
| **Keepbag** and **Keepnet** (farthing; github.com/farthing/Keepbag, github.com/farthing/Keepnet) | MIT | Code, copied and adapted: the minimap button and addon-menu entry, the colours of the list window, the icon's colours and the way it is drawn, the test runner and stand-in game, the install and release scripts. Same author. Their own CREDITS.md say what that code learned from others (LibDBIcon / LibDataBroker for how a minimap button behaves) | `!KeepBug\Minimap.lua`, `Look.lua`, `tools\`, `tests\` |
| **LibDataBroker-1.1** and **LibDBIcon-1.0** | (not bundled, not read) | Used only when another addon has already loaded them: KeepBug then registers its button with them, so minimap addons and button collectors can tidy it away | `!KeepBug\Minimap.lua` |
| **World of Warcraft interface source** (Blizzard; https://github.com/Gethe/wow-ui-source, branches `forever`, `classic_era`, `classic_anniversary`, `classic`) | Blizzard's | Which calls and events exist on each client: `seterrorhandler`, `debugstack`, `debuglocals`, `ADDON_ACTION_BLOCKED` and its kin, `LUA_WARNING`, `C_AddOns`; the event list in `tests\data\forever_events.lua` | `!KeepBug\Grabber.lua`, `tests\` |

The spider icon is KeepBug's own drawing (`tools\make_art.py`), taken from nowhere.
