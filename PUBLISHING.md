# Publishing KeepBug

**State 2026-12-15: nothing is published.** No GitHub repository and no CurseForge project
exist. Both wait for the owner's word. This file says what is ready and what the first
publication still needs, so it can be done in one go.

## Ready

- The zip: `python tools\release.py` builds `dist\KeepBug-<version>.zip` (the `!KeepBug`
  folder with `LICENSE.txt` in it) and prints which game versions the TOC names.
- The changelog for the upload form: `python tools\release.py --notes`.
- A project logo, 400x400: `python tools\make_art.py --logo` writes `media\logo.png`.
- MIT licence, credits, a README written for players.
- The repository has a fresh history with the GitHub no-reply identity and nothing private in
  any tracked file (no character, realm or account names).

## Still to do for the first publication

1. **A look in the game** on every client the upload will name (DEVLOG.md, "To see in the
   game"). As of 2026-12-15 only Forever has had one, and not yet of 0.3.0.
2. **GitHub:** create the repository private, push, check what GitHub holds, then make it
   public (the way Keepnet's and Keepbag's were done).
3. **CurseForge:** a new project (name KeepBug; MIT; contact through GitHub issues only, as
   the other two; category for development tools / bug reporting). Then
   `## X-Curse-Project-ID: <number>` goes into the TOC.
4. **The description** and at least two pictures: the list window, and the minimap with the
   spider blue and red. Any version number in a picture is blurred.
5. In the upload form, tick the game versions `release.py` printed. The descriptions of
   Keepnet and Keepbag link each other ("Also by me"); KeepBug joins them.
