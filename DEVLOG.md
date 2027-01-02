# KeepBug devlog

Newest state first. Read this before working on the addon.

## RESUME HERE

**0.3.5 (2027-01-02): the blocked action the game tells only in chat. Dev copy installed, NOT yet seen in the game; not on CurseForge.**
The owner: a message in chat, "interface action failed because of an addon", and KeepBug caught nothing. Found in the game's source: in combat
`ShowUIPanel` and `HideUIPanel` stop when any addon code is in the chain (`CheckProtectedFunctionsAllowed`, UIParentPanelManager.lua), and
print that line by calling `DisplayInterfaceActionBlockedMessage` themselves: no ADDON_ACTION_BLOCKED, so nothing to hear. The controller's
navigation (Blizzard_GamepadSmartNavigation) does the same. The line comes once per load of the interface, however often it happens.

- `Refused` (Grabber.lua) follows that function: what was being opened or closed, the stack, and an addon in the chain by name.
  With none there, `Marks` lists which of the things such a call reads were written by addons, in front of the locals. That is
  evidence to read, not a verdict: no addon is blamed for it.
- The game's answer to the blocked events prints the same line (EventImplementation.lua): those are left out, KeepBug has them already.
- If Forever refuses this hook too, the reason is in `KeepBugDB.blockedProblem` (nil: it was taken).
- **To see in the game:** after a `/reload`, `blockedProblem` is nil in the saved file; the next such line in chat turns the spider red.
  Which addon caused the owner's message is NOT known: nothing of it was kept.

**0.3.4 (2026-12-30): loads whatever the game makes of the hook. Dev copy installed; the owner: "the test worked" (`/run error("test")`,
`/bug`). On GitHub and uploaded to CurseForge the same day (PUBLISHING.md).**
0.3.3 was broken in the game and never published: no spider, nothing caught ("i cannot find the keepbug icon anywhere"). Proof that
Grabber.lua stopped while loading: the saved session number stayed 268 through its session. The only new thing that ran at load was
`hooksecurefunc("seterrorhandler", ...)`, in the middle of the file. It is last and in a pcall now; when the game refuses it, the
reason is in `KeepBugDB.hookProblem` and unnamed functions in front count as others' handlers. Read back after the owner's reload:
"hooksecurefunc(): seterrorhandler is forbidden for hooking". So on Forever it is always the second way, and it was right in the game: the
test's stack began at `error`, past KeepBug and both other handlers. The stand-in refuses the hook too now. It used to allow it, so tests and fuzzing saw nothing: **anything new that runs at load goes last or
in a pcall, and is seen in the game before it is called done.**

**0.3.3 (2026-12-30): whose error it is; what fuzzing found.**
The owner's list had KeepUI's and the game's own errors under "!KeepBug". Two causes:

- `debugstack(3)` in the handler is the handler itself, not its caller (the real stacks begin with Grabber.lua). So every error
  whose message has no whole path was KeepBug's, with KeepBug's own locals. This was so in every version.
- ForeverCore and ForeverForge set handlers in front that pass the error on. KeepBug loads first, so a hook on `seterrorhandler`
  notes the file that sets one (`handlerFiles`); `Passing` counts the calls to skip: those files, pcalls, tail calls, and the
  game's own call "[C]: ?", which ends it. The same count is the level for `debuglocals`.
- Blocked actions: the addon the game names in the event. "tainted by 'X'": X, if there is an addon of that name.
- Entries saved before 0.3.3 keep their old name.

`tests\fuzz.py` (rules and steps in `fuzz.lua`) is new: random use from seeds. Found and fixed: an error lost whole when
debuglocals or debugstack fail; secret values (lost, or an error in KeepBug's own event handler); every repeat reset the open list's
text and so the selection; one spoilt entry in the saved file stopped KeepBug loading; no limit to a text's length; an addon's
name read across a line's end. All of them have checks in `test_keepbug.lua`.

To see in the game: `/run error("test")` and any real error: the right name, the stack starting at the failing line, locals that
are that code's own; Select all while an error repeats.

**0.3.2 (2026-12-27): `/bug demo`** (`Demo.lua`), the owner's idea ("can we create demo command to put fake errors in there?"), for the
CurseForge pictures: 1. the list with an error open, 2. the spider blue and red (Clear all in the demo turns it blue), 3. the text
selected for copying, 4. locals shown. The examples stand in for the real list and are never saved; real errors are still caught
behind them. All four are taken (`media\screens`). **Public on GitHub and submitted to CurseForge (project 1907532) the same day**, waiting for a
moderator (approved, seen 2027-01-01): see `PUBLISHING.md`, also for what is left to do. Further uploads wait for the owner's word.

**0.3.1 (2026-12-15): the window is sized with the right mouse button; the spider at
128 x 128. Sizing seen by the owner 2026-12-27: "sizing also works".** The owner: "alllllll
windows to be scalable like any other window by just right click dragging the window" (said of
Keepnet and Keepbag; KeepBug's one window does the same).

- `P.Scalable`, `P.ScaleInPlace` at the foot of `Look.lua` (the same code as Keepnet's and
  Keepbag's).
- **The gesture** (my reading of "scalable like any other window by just right click dragging
  the window", not confirmed by the owner): the RIGHT mouse button held on the window's own
  background and dragged. To the right or down is bigger, to the left or up smaller; 400 of
  travel (in the interface's measure) is one whole size, so a short drag is a fine change. The
  window's top left corner stays where it is. The size is rounded to whole percents. The left
  button still moves the window. Anything inside the window that takes the mouse itself (an
  item, a button, a list, a slider) keeps its own right click, so the places to hold are the
  title, the edges and the bare parts: the same places the window can be moved by.
- **Not in combat**: nothing starts, and a sizing under way ends, when combat begins.
- **If the button is let go somewhere the window never hears of**, the next look at the
  pointer (every frame, by one hidden frame shared by all windows) sees the button is up and
  ends it.
- The size is kept in `KeepBugDB.scale` (0.6 to 1.6) when the button is let go; `/bug size`
  forgets it. `tests\test_size.lua` (17 checks).
- **To see in the game:** `/bug`, right-drag the window's bare top: bigger and smaller, corner
  fixed; `/reload`: the size is kept; `/bug size`: 100% again.
- The icons are `Media\Icon.blp` and `IconCaught.blp` now: the game's own picture format,
  128 dots across with averaged smaller copies down to 1, so the game has a smooth picture
  for every size it draws (`write_blp` in `tools\make_art.py`; Keepnet's devlog, 1.2.38, has
  how this was found and what is not known until it is seen in the game: that the client
  reads the file, and that it draws from the smaller copies).
- `tools\check_clients.py` is the
  one that follows each client's own TOC files (the same file as in Keepnet and Keepbag).

**0.3.0 (2026-12-15): KeepBug is a project of its own.** The owner: "keepbug should also [be]
a separate entry to keepui, i want to push the three addons to forever and classic (all
variants) soon. so keepbag, keepnet, keepbug all should be ready for that ... keepui needs
more thinking on my part so should be separate again".

State:
- Installed in the Forever client as the dev copy (`tools\install.ps1`). A full restart of the
  game is needed once (files were renamed and added).
- Not published at the time (it was on 2026-12-27, see above).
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
