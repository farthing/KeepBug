# KeepBug devlog

Newest state first. Read this before working on the addon.

## RESUME HERE

**0.3.0 (2026-12-15): KeepBug is a project of its own.** The owner: "keepbug should also [be]
a separate entry to keepui, i want to push the three addons to forever and classic (all
variants) soon. so keepbag, keepnet, keepbug all should be ready for that ... keepui needs
more thinking on my part so should be separate again".

State:
- Installed in the Forever client as the dev copy (`tools\install.ps1`). A full restart of the
  game is needed once (files were renamed and added).
- NOT published anywhere: no GitHub repository, no CurseForge project yet. Both wait for the
  owner's word (`PUBLISHING.md` has what is ready and what is still to do).
- Tested offline only (`tests\run_tests.py`, 2 files, all pass). In the game so far, on
  Forever: the catcher and the list worked as 0.2.x inside KeepUI (2026-12-12 to 12-14). The
  minimap button, the window's own look and `/bug chat` are UNSEEN in the game.

To see in the game (Forever first):
1. The spider on the minimap, blue. `/run error("test")`: it turns red, one line in chat, the
   tooltip counts 1.
2. Left click: the list opens in its own dark look; Select all, Ctrl+C copies; the three
   filter buttons; Show locals.
3. Right click, Yes: the list is empty and the spider is blue again.
4. Drag the spider, `/reload`: it is where it was left. `/bug minimap` hides and shows it.
5. `/bug chat`: off, then an error gives no line; on again.
6. The game's addon list and the minimap's addon menu show the spider icon.

### Game versions

The TOC says `## Interface: 16001, 11509, 20506, 38002, 50504`: Forever, Classic Era, The
Burning Crusade Classic (Anniversary), Wrath (the Titan Reforged client) and Mists of Pandaria
Classic, one download for all.

- **Run in the game:** Forever only.
- **Checked against the client's own interface source, never run:** Classic Era 1.15.9, TBC
  2.5.6, Titan 3.80.2, Mists 5.5.4 (`tools\check_clients.py`, 2026-12-15: every global,
  field of a global, event and template KeepBug uses is in all five sources; the three names
  found in none are another addon's `BugGrabber` and `LibStub`, and `GetMinimapShape`, which
  minimap addons define, all behind checks).
- What that check cannot see: methods of frames, and how each client's error handler and
  `debuglocals` behave. KeepBug uses only old, common frame methods (backdrops through
  `BackdropTemplate`, an edit box, a scroll frame), and falls back to `IsAddOnLoaded` /
  `GetAddOnMetadata` where `C_AddOns` is missing. The addon-menu lines of the TOC are ignored
  by clients without that menu.
- None of the Classic clients is installed on the owner's PC (2026-12-15). Before an upload
  names a Classic client as supported, it wants a look in that client: the six steps above.

### How it is built

- `Grabber.lua`: takes the game's error handler as the first addon loaded (the folder's `!`),
  records errors, blocked and forbidden actions and warnings; counts repeats; sessions;
  `KeepBugDB` (`errors`, `session`, `minimap`, `chat`). Steps aside for BugGrabber.
- `Look.lua`: the few pieces the window is made of (panel, button, tick box, text).
- `Sack.lua`: the list window and the `/bug` commands.
- `Minimap.lua`: the button (its own, or LibDBIcon's when another addon brought that), blue or
  red, and the addon-menu entry.
- `Chat.lua`: the lines in chat.

### Decisions

- **The icon** (settled 2026-12-15, the owner: "i like the spider icon"): a spider on a thread
  with a gold mark, in Keepnet's and Keepbag's icon colours; the blue turns red when something
  is caught. Don't redraw it unasked.
- "Caught" means this session has at least one entry. It stays red until the errors are
  forgotten or the interface is loaded again (not: until the list was looked at). My reading
  of "red if something is caught"; the owner has not said otherwise.
- Right click = the "forget every error?" question, only when something is kept. My choice.
- No tie to KeepUI: until 0.2.3 KeepBug was a part of KeepUI (its options page there, its
  window in KeepUI's looks). Cut on the owner's word; if KeepUI wants KeepBug's errors or a
  page for it later, KeepUI asks KeepBug, not the other way round.

### History

- 2026-12-12: begun inside KeepUI as `!KeepBug` (0.1.1), the owner's ask: "call it keepbug and
  include sack and grabber into one as a sub addon".
- 2026-12-15, 0.2.3 (still in KeepUI's repository): the minimap button and the spider; the
  window got a plain look for when KeepUI is absent.
- 2026-12-15, 0.3.0: this project. Fresh history; the older commits stay in KeepUI's
  repository.
