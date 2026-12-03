# GameList Editor RaJa Edition

This is a **RaJa's fork** of [GameList Editor](https://github.com/andresdelcampo/GameList_Editor),
built on top of the GameList Editor 2025. It adds a refreshed UI, a faster and safer
workflow, and a set of new tools for maintaining large game collections.

![GameListEditor](Images/Presentation/GLE2026.1.png)
> The upstream "2025" state (Delphi 12, TLS 1.3 scraping, video support,
> ANY-system recognition, extra filters, languages) is described in
> **[README2025.md](README2025.md)**. This document only lists what **this
> fork** changes on top of it.

---

## New features

### Collection management
- **Advanced game list** (replaces the unused `Lbx_Games` list):
  - Owner-drawn list of the current system's games showing colored **media
    status glyphs** (Image, Video, Box, Manual, Wheel, Tips & Tricks, Map)
    next to each game name.
  - Image/Video presence comes from the resolved `gamelist.xml` paths; the other
    media types are detected by scanning the system `<media>` subfolders for a
    file matching the ROM name.
  - **Sorting** (`cbSortList`) by game name, file name, and presence of image,
    video or description.
  - **Duplicate search** (`bFindDupes`) highlights duplicate games by game name,
    ROM file name or CRC32 (duplicate groups are colored green/red).
- **Find stale records** — select all games with no ROM file via the game list
  context menu, so you can review or delete them.
- **Reload GameList** — re-read the current system's `gamelist.xml` from disk
  (purges cached views and replaces the list) via *Actions → System*.
- **Remove from list / Delete** improvements with colored highlighting of
  newly added ROMs.
- **Scan for ROMs** — recursively scans the current system's folder for ROM
  files matching the **ROM ext** mask and lists the ones not already in the game
  list as new games to add; if the mask finds nothing but the system already has
  games, it infers the extension from the first game in the list and scans again.
- **Save Selected System** — the last selected system (by folder name) is saved
  with the root folder in `Settings.ini` (next to the executable) and restored on
  startup.

### Scraping
- **Batch scraping** of all selected games.
- **"Scrape missing data"** context-menu command: for each selected game it
  scrapes missing text (always replaced), missing picture and missing video,
  skipping games that are already scraped.
  - Progress is shown on the **Scrape** tab with a progress bar; a per-game log
    (including `Old -> New` name changes) is written to the Game List tab.
  - **"Not found" detection** — when the scraper returns the synthetic
    `ZZZ(notgame):#NONGAME` name, the game is counted as *not found* and **none**
    of the scraped data (text/image/video) is applied.
  - A final summary reports processed, skipped (already scraped), not-found and
    applied counts.
- **Save-after-scrape fix** (see Bug fixes) — new games are added to the XML.

### System support
- **Added Atari 800 (Atari 8-bit) system** — new `skAT800` enum entry wired into
  the name/folder/image lookup arrays and Screenscraper ID 43, plus system logos.
- **Proper handling for CPS 1, CPS 2, CPS 3, Famicom and Super Famicom**
  systems (recognition, logos and scraping support).
- **All resources embedded in the binary.** System logos (with alpha) and the
  default picture are compiled into the executable (in the form's
  `TImageCollection`s), so a separate `Resources` folder is not needed at
  runtime; any files there are only unused fallbacks.

### UI / usability
- **Context menus** on the Picture tab (*Change Picture*, *Change Picture to
  default*, *Delete Picture*) and Video tab (*Change Video*, *Delete Video*),
  and a **game list context menu** (scrape, find stale, file-name→game-name,
  change-all-missing-pictures-to-default, and more).
- **Tri-state checkboxes** for Kid Game / Hidden / Favourite (replacing the old
  yes/no comboboxes): checked = apply, unchecked = apply false, **grayed =
  don't change** — so a batch edit only touches the fields you actually choose.
- **"Change all missing pictures to default"** command added to the game list
  context menu.

---

## Design & UI

- **Full layout redesign** — all controls rearranged; controls sizes and
  alignment fixed.
- **Resizable window** that scales to fit large game lists.
- **More compact design**; the video/image preview windows are **auto-sized**.
- **Logo moved to the Scraper page**.
- **64-bit native build** support (Win64), alongside the existing Win32 build.
- **Auto-load gamelist on startup** — the last opened system is loaded
  automatically.

---

## Bug fixes

- **Fixed Windows Media Player package build.** The `pkg_windowsmediaplayer`
  package no longer references the non-existent `..\..\22.0\Imports\WMPLib_TLB.*`
  (Delphi 22.0) paths nor the missing `.dcr` resource, so the Win32 build succeeds
  on Delphi 12/Studio 23. `WMPLib_TLB.pas` is now included in the project.
- **Fixed theme manager.** Incorrect theme indexes prevented the "Windows 10"
  (and other) themes from applying; themes now switch correctly.
- **Fixed settings (INI) save crash.** Saving to a non-existent `Resources`
  folder no longer raises an error; the folder is created when needed.
- **Fixed "Last played" date handling.**
- **Fixed wrong ROM/media paths when loading** a gamelist, and fixed folder
  path handling in general.
- **Fixed null-cases on XML tag checks** — malformed or unexpected gamelist XML
  no longer crashes.
- **Fixed crashes when deleting duplicates and with filters after deletion.**
- **Fixed `FFilteredGames` dangling pointers** when the filtered list references
  freed games.
- **Fixed text color** rendering issues in the game list.
- **Save-after-scrape fix:** scraping now creates a new `<game>` node when the
  scanned game is not yet present in `gamelist.xml` instead of silently doing
  nothing.
- **Save prompt on system switch** — unsaved changes are no longer silently lost.
- **"Delete Video" button** was enabled in the wrong scenario; now it is only
  active when a video is actually present.
- **Fixed the game list display** to correctly reflect the "List by ROM name"
  and "Full ROM name" options.
- **Fixed invalid theme and video update** issues inherited from upstream.

---

## Performance optimizations

- **Progress bar while loading a system folder.** A new two-pass loader counts
  all games first (to size the progress bar accurately) and then fills the list,
  advancing the bar and pumping messages during the long synchronous load.
- **Deferred folder auto-load** (`PostMessage` → `WMAutoLoad`) so the window and
  progress bar are visible while a large system loads on startup.
- **Faster and safer collection editing** through the media-status list and
  duplicate highlighting, reducing the need to open and re-scan the gamelist.

---

## Build

A **`build.cmd`** script is provided for command-line builds:

- Resolves `rsvars.bat` from the `RSVARS` variable or `PATH` (Delphi 12 / Studio 23.0).
- `BUILD_CONFIG` / `BUILD_PLATFORM` are applied after `rsvars.bat` so the Delphi
  environment does not override them.
- Builds `GameListEditor.dproj` for the requested platform; the Win32-only
  `pkg_windowsmediaplayer.dproj` is built separately and only on non-Win64 targets.

```
build.cmd            # Release / Win64 by default
```

---

## Developers

The project remains Delphi-based. See the upstream notes in
[README2025.md](README2025.md) for the tooling history (Indy → `TNetHttpClient`
TLS 1.3, Windows Media Player ActiveX, DxGetText translations). This fork keeps
those foundations and adds the features listed above on top of them.