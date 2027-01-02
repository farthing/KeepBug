# Publishing KeepBug

**State 2027-01-01: public on GitHub, and APPROVED on CurseForge (project 1907532); 0.3.4 is the latest release there.**
Keepnet's and Keepbag's `PUBLISHING.md` have the site's quirks and how its forms are filled in; only KeepBug's own is here.

## Comments switched on (2027-01-03)

The owner, after a comment of their own on another addon's page got that addon's fault found: "maybe turn on comments in
curseforge for all addons", and "go ahead please" once told that it reverses the GitHub-only rule.

- **"Allow Comments" is ticked** (General tab) on all four projects: Keepnet, Keepbag, KeepBug and Keepglow. Read back
  after a reload; "Unlisted project" is unticked on each.
- **Description:** one paragraph added under "Found a problem? Got an idea?": "Comments are open on this page as well, for questions and feedback. Bugs are better as a GitHub issue, so they don't get lost." Typed into the editor
  by hand (a click at the end of the paragraph, End, Enter, then the text): Save was enabled at once, "Changes saved
  successfully", read back after a reload. `media/curseforge-description.html` has the same line.
- Bugs still go to GitHub issues. A new comment shows under the bell in the authors console. The public pages stood behind
  Cloudflare's "verify you are human" check that day, which the automated browser can't pass: the owner does that.
- **Learned about the site:** the browser window changed size between two rounds of clicks, and clicks by position then
  landed on "Unlisted project" instead of "Allow Comments". Nothing was saved (the Save click missed as well). Click a
  tick box from a fresh picture or by its ref, and look at the form before Save.

## 0.3.4 (2026-12-30)

The owner: "push away", after trying it in the game. Pushed to GitHub (main, tag v0.3.4) and uploaded as the second file, "KeepBug 0.3.4":
release, 1.60.1 only, published automatically once approved. 0.3.2 was still "Under Review"; the site takes a new file all the same.
**The last version on CurseForge is now 0.3.4; next: `release.py --notes --since 0.3.4`.**

- The upload form's editor is no longer TinyMCE: the changelog goes in as a `paste` event with `text/html` on the visible
  `[contenteditable]`. The file field trick (Keepnet's PUBLISHING.md) still works.
- Cloudflare may ask "Verify you are human" when the page is opened: the owner does that.

## 0.3.2, the first version (2026-12-27)

The owner: "go ahead with everything" (GitHub public, then CurseForge for Forever only).

- **Checked first:** all tracked files and all commits for private details: nothing found.
- **GitHub:** https://github.com/farthing/KeepBug, public, whole history and tags, issues on, wiki off.
- **CurseForge project 1907532**, slug `keepbug` (https://www.curseforge.com/wow/addons/keepbug, not visible to others until
  approved): logo, category Development Tools, comments OFF (on since 2027-01-03), MIT, third-party distribution allowed, source tab set.
- **File "KeepBug 0.3.2"**: release, 1.60.1 only, published automatically once approved; status "Under Review". The zip carries
  `## X-Curse-Project-ID`; tag v0.3.2 was made just before that line went in, so the tag lacks it.
- **Gallery:** four pictures, all featured, in the order below, titles read back after a reload.
- **"Also by me"** on all four addons' pages and READMEs names the other three (the owner: "and every addon, cross references
  the others yes?").

### New about the site

- A picture's title can't be saved right after the upload ("There was an error when editing the image"). Reload the Media tab
  first: the pictures then carry their file names, and are featured already. The description starts as the file name too.
- A description saved with a click can be lost if the page is left at once with no "Changes saved successfully" seen
  (Keepbag's was). Look for the green message, then reload and read it back.

## What was prepared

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

## Still to do

1. The issues link, to https://github.com/farthing/KeepBug/issues: NOT SET YET. The Issues tab only leads to the old site
   (`legacy.curseforge.com/wow/addons/keepbug/settings/issues`), which the automated browser may not open, so the owner sets it
   by hand. The project is approved now, so it should take it. The description links the issues page meanwhile.
2. (Done 2027-01-01: the public page opens, the four pictures are in the right order, and all four addons' pages open.)
3. The Classic clients have not been tried: tick only Forever until one has.
