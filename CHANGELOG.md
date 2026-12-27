# Changes

What changed for players, newest first. The section for a version becomes the changelog of
its file on CurseForge (`tools\release.py --notes` prints it for the site's form).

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
