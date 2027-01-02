# Changes

What changed for players, newest first. The section for a version becomes the changelog of
its file on CurseForge (`tools\release.py --notes` prints it for the site's form).

## 0.3.5

- **Catches "Interface action failed because of an AddOn" when it only shows up in chat.** When an addon gets
  in the way of opening or closing one of the game's windows in combat, the game prints that
  line but tells addons nothing, so it was missing from the list. It is listed now, with the window
  and the calls that led to it, and the addon's name when it can be told.

## 0.3.4

- **Errors are listed under the right addon.** Many were listed under "!KeepBug" itself. The
  stack and the locals now start at the code that failed, also when another addon has put an
  error handler of its own in front of KeepBug's. A blocked action is listed under the addon that
  was blocked, and an error the game blames on an addon ("tainted by ...") under that addon.
- Text you have selected in the list stays selected while the same error keeps coming, so it can
  be copied. The list catches up when you are done (Escape).
- An error is no longer lost when the game won't give its stack or locals, or when it contains
  a value the game keeps secret.
- Very long messages are cut at 20,000 characters.
- A damaged saved file no longer stops KeepBug from loading.

## 0.3.2

- `/bug demo` fills the list with made-up examples, to see what it looks like. Your own list
  is kept and still catches errors meanwhile; `/bug demo` again brings it back.

## 0.3.1

- **Size the window with the mouse:** hold the right mouse button on the window's background
  and drag: to the right or down makes it bigger, to the left or up smaller. The size is kept.
  `/bug size` puts it back to 100%.
- The spider is sharper: it is drawn from a much larger picture and saved with smaller copies
  of itself, the way the game's own icons are.

## 0.3.0

KeepBug is an addon of its own.

- **A spider on the minimap:** blue while nothing has been caught this session, red from the
  first error or blocked action until the errors are forgotten or the interface is loaded
  again. Left click opens the list, right click asks whether to forget every error, drag
  moves it. `/bug minimap` shows or hides it. KeepBug is in the minimap's addon menu too.
- **The list has its own look** and needs no other addon.
- **`/bug chat`** switches the lines in chat off and on.
- One download for Forever and the Classic clients.
