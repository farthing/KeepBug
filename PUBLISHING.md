# Publishing KeepBug

**State 2026-12-27: nothing is published.** No GitHub repository and no CurseForge project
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

- The description: `media\curseforge-description.html`; the first file's changelog: `media\curseforge-changelog.html`.
- Summary: "Catches your addons' errors and lists them, ready to copy for a report. A minimap spider turns red when something breaks."
- Four pictures in `media\screens`, taken in the game with `/bug demo` on 2026-12-27 (no names, chat or version numbers in them), in this
  order: 1-list "The list: one error at a time", 4-spider "Blue: nothing caught. Red: something caught", 3-copy "Select all, then
  Ctrl+C, for a report", 2-locals "Show locals, for addon authors". The first is the main one.

## Still to do for the first publication

1. **A look in the game:** done on Forever 2026-12-27 (list, spider, locals, select all, clear, sizing). The Classic clients have not been
   tried: tick only Forever in the upload form until one has.
2. **GitHub:** create the repository private, push, check what GitHub holds, then make it
   public (the way Keepnet's and Keepbag's were done).
3. **CurseForge:** a new project (name KeepBug; MIT; contact through GitHub issues only, as
   the other two; category for development tools / bug reporting). Then
   `## X-Curse-Project-ID: <number>` goes into the TOC.
4. **The description** and the pictures are ready (above).
5. In the upload form, tick Forever only (see 1). The descriptions of
   Keepnet and Keepbag link each other ("Also by me"); KeepBug joins them.
