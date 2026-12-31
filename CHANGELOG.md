# Changelog

Newest entry first. The version number lives in `$script:AppVersion` and is shown
in the window title and in the header line.

## 1.32 — 2026-12-31

### Fixed

- Restoring a character under a free name together with the shared stash now saves the
  current stash first. Until now it was overwritten without a safety copy.
- A backup of the whole folder can now also be restored into an empty save folder, for
  example on a new PC. Until now the safety copy failed because there was nothing to copy.
- If D2R is started while characters are being brought back from a project, the program
  now tells you, as it already did for parking, renaming, duplicating and deleting.
- The question before deleting for good now names the deleted characters whose backup made
  before deleting is deleted along with them or already missing.
- A backup folder on a drive that is not connected is no longer forgotten. The program
  says at startup which folder it uses in the meantime.
- The same goes for a save folder on a drive that is not connected.
- If `index.json` cannot be read, a copy of it is kept before the next backup replaces it.
- If `config.json` cannot be read, the program now says so and keeps a copy of it before
  replacing it. Until now it started with the default settings without a word.
- *hide parked* and *this character only* now stay ticked after a restart. Until now they
  were lost if the recycle bin filter was set to anything but *all entries*.
- A `[` in the search box no longer closes the program, and `*` and `?` are searched for
  like any other character.
- A character whose name D2R would not accept for a new one, for example with a digit,
  can be restored under its own name again.
- *Reload the lists* now also reloads the list of backups, and the warning for a running
  D2R is updated whenever you switch to the window.
- The program no longer claims to have found no characters when all of them are parked and
  hidden from the list.
- The restore dialog now shows that a whole folder always brings the shared stash back, and
  says so if the character of a backup is parked at the moment.
- `_INFO.txt` keeps naming the folder a backup came from, even if you change the label
  after choosing another save folder.
- Several sentences in the interface and in the instructions promised more than the program
  does, for example about names, parked characters and disk space. They are now correct.
- Bringing a character back, from a project or from the recycle bin, no longer deletes
  anything else you keep in its folder. If a recycle bin folder stays because of that,
  the program tells you where it is.
- Restoring a character now only brings back files that have exactly its name. Until
  now a second character in the same backup folder could take its place.
- Hidden files are now treated like all others: they are backed up, restored, parked,
  renamed and deleted along with their character, and a name that only a hidden file
  uses counts as taken.
- Moving the program folder no longer leaves your backups behind. Until now the program
  kept looking for them in the old place, showed an empty list and put the next backup
  there.
- Older backups and characters parked long ago no longer bring back the key bindings
  of online characters (`*.ctlo`, `*.keyo`) or `*.bak` files.
- Bringing a deleted character back under a different name now uses that name;
  until now the program ignored it, restored the character under its old name and
  removed the recycle bin entry.
- Restoring from the recycle bin now asks before it overwrites an active character
  with the same name; until now it did so without asking.
- *Reset view* in the settings now does what it says; until now it closed the
  program without restarting it and kept the old view.
- Nine messages that always appeared in German now follow the language of the
  interface.
- Sizes now have a decimal point in the English interface and a comma in the German
  one, no matter how Windows is set up.
- The settings now name the folders the program really creates in the backup folder.
- The question and the tooltip for *Back up everything* now say that parked
  characters are not included.
- A save file without a "last played" time no longer shows a date in the year 2106.
- The `_LIESMICH.txt` in the backup folder now also explains the recycle bin folder.
- `Demo-Umgebung.ps1` no longer replaces a folder that holds anything other than a
  demo it built itself.

### Changed

- The notice shown on first start now also covers renaming, duplicating and
  deleting, so you will be asked to accept it once more.
- The launcher shows its error message in English and German.

## 1.31 — 2026-08-08

- **Bringing a deleted character back now clears its recycle bin entry.** Until now
  the entry stayed behind, so the same character stood in one list as active and in
  the other as "Deleted", while its folder kept taking up space. The way back has
  been *used*, not thrown away — the backup made before the deletion remains either
  way, so nothing is lost.
- **Except when you bring it back under a different name.** That creates a copy, and
  the deleted character is meant to stay recognisably in the bin. Then the entry
  remains.

## 1.3 — 2026-08-08

Three actions straight on the character list: **rename**, **duplicate** and
**delete**. Each of them takes a backup first, and that cannot be switched off —
that mandatory backup is the reason these actions belong in a backup program at
all. They sit in their own "Character" group as icon buttons; delete is red and
stands behind a separator, because it is the only one that takes something away.

- **Rename.** All files of the character are renamed together. Nothing inside the
  save file is touched: in D2R the name lives in the file name alone, so this is
  pure file renaming — no binary editing, no checksum. Previously this was only
  possible as a detour through restoring under a different name, which left the
  old character behind to be cleaned up by hand.
  - Changing only the capitalisation works as well (`mybarb` → `MyBarb`). Windows
    treats those as the same file name, so it is done via an intermediate name.
- **Duplicate.** Copies the file set under a new name; the original stays exactly
  as it is. The shared stash is *not* copied along — it belongs to all characters
  at once. Internally this is a backup that is immediately written back under the
  new name, so it uses the same well-tested path as restoring.
  - Here a different capitalisation is **refused**: to Windows the "copy" would be
    the same file and would overwrite the original.
- **Delete, with the program's own recycle bin.** Safer than deleting inside D2R,
  which is final and takes no backup. Two nets, on purpose: the mandatory backup
  is a copy and remains even when the bin is emptied, while the bin holds the
  originals and is the quick way back. Emptying ends the quick way back, not the
  character.
  - Deliberately **not** the Windows recycle bin: restoring from that one in
    Explorer would put the files straight back where they came from, so the
    character would reappear in the D2R selection without this program knowing.
  - Location `_Papierkorb\` next to the backups, one folder per deletion with a
    timestamp in its name and an `_INFO.txt`. Entries show up in the snapshot list
    marked as "Recycle bin" and can be brought back the ordinary way — including
    under a different name.
  - **No separate "empty" button.** Emptying is the same move as any other
    deletion: set the filter to *recycle bin only*, select everything, press
    Delete. For that the snapshot list now allows **multiple selection**; the
    Delete button shows the count and reads *Delete for good* when only recycle
    bin entries are selected.
  - **No automatic cleanup, no age limit.** Deleting happens only when you ask
    for it, and the confirmation states how many entries and how much data it
    concerns.
  - Files are copied and verified first and only then removed, never the other way
    round. If the backup folder cannot be reached, deleting does not start at all.

**Name checking is now correct, and it happens while you type.** The rules follow
Blizzard's official game guide: 2 to 15 characters, letters A–Z only, plus at most one
`_` or `-` that may not be the first or last character. The previous check allowed
digits and a trailing separator — names D2R does not accept, which would have produced
a character missing from the selection. The field now turns red and the button greys out as
soon as a name will not work; orange marks the cases that are allowed but worth a
second thought, such as an existing name that would be overwritten when restoring.
Collision checking includes parked characters, which used to be a blind spot.

**Snapshot list:** multiple selection, a right-click menu with *Restore…* and
*Delete*, and a filter for the recycle bin (*all entries* / *without recycle bin* /
*recycle bin only*). The button group above it is named after what it acts on —
the selected entries — instead of after the kind of thing in the list.

Not covered: parked characters cannot be renamed, duplicated or deleted directly.
Bring them back first. The mandatory backup does not reach into project folders,
and rather than weaken that rule the action is refused with a note.

## 1.21 — 2026-08-06

- **Online characters are no longer backed up.** The files `*.ctlo` and `*.keyo`
  are now excluded everywhere: from the whole-folder backup, from the file count
  shown before it, and from a character's file set. They only ever held the key
  bindings of Battle.net characters — the characters themselves live on Blizzard's
  servers and this program can neither back them up nor restore them.
- Why it matters beyond tidiness: D2R never deletes these files, not even for
  characters deleted long ago, so they pile up and can make up most
  of the folder. Restoring a whole folder used to copy all of them back,
  rolling the bindings of *every* online character to their state at backup time
  when the point was to bring back one local character. That cannot happen with new
  backups — the files are no longer saved.
- According to the Blizzard D2R forums, online characters use `.ctlo` and `.keyo` and nothing
  else; `.d2s`, `.ctl`, `.key`, `.map` and `.ma0`–`.ma3` are local.
- Test suite extended: the sandbox now seeds online leftovers, including one that
  shares its base name with a local character, and checks that they stay out of
  both backup kinds and out of parking.
- Older backups keep the files they were made with. Nothing about them changes,
  and restoring one still works. Since 1.32, restoring an older backup leaves
  these files out.

## 1.2 — 2026-08-04

- **Liability notice on first start.** Has to be accepted once, otherwise the
  program does not start. The acceptance is stored in `config.json` and applies to
  that wording of the text; if the text changes materially, everyone is asked again.
- **About dialog** in the top right: version, the notice together with the date it
  was accepted, the licence read from the `LICENSE` file, and a button that opens
  the instructions. It is the same window as the start gate in a second mode, so
  the text exists only once in the code.
- **The view is remembered:** window size, width of the left half, column widths of
  both lists and all three hide checkboxes. The window *position* deliberately is
  not — unplug a second monitor and the window would come back off-screen.
- **"Reset view" button** in the settings. Resets the view only; paths, language
  and the accepted notice stay.
- `LICENSE` (MIT) is now part of the distributed package.
- Column widths of the snapshot list trimmed — the *Size* column used to sit
  outside the visible area.
- **Dates now follow the interface language.** German keeps `04.08.2026`, English
  gets `2026-08-04` — ISO rather than `08/04/2026`, because the American and
  British orders swap day and month and you cannot tell them apart by looking.
  Sorting is unaffected: it never used the formatted text.
- The test suite checks that every text in the translation has an English counterpart.
  Texts that bypassed the translation were only found in 1.32, see above.
- **Only one window at a time.** Two running instances would both write the same
  `index.json`, and whichever saved last would silently drop the other one's
  labels, tags and notes. A second start now says so and stops. The lock is
  released before the restart that a language switch or "reset view" performs,
  otherwise the program would lock itself out.

## 1.1 — 2026-08-04

- **Parking characters.** The file set moves to `_Projekte\<project>\` inside the
  save folder. D2R only lists `.d2s` files from the root, so the character
  disappears from the character selection without being deleted. Bringing it back is
  the same move in reverse.
- A backup of every character is taken before parking, and it cannot be switched
  off. A parked character is the original, not a copy.
- Parking is refused while D2R is running. The program checks again after the move and
  tells you if the game was started in between.
- Parked characters stay visible in the list: greyed out, italic, with their
  project in the last column. A "hide parked" checkbox takes them out of the view.
- Window widened to 1520 px so the new column fits.

### Tested in the game

- **Parking:** parked characters are gone from the selection and appear again after
  they are brought back.

## 1.0 — 2026-08-03

- Backing up single characters with multi-selection, plus the entire save folder
  in one piece.
- Restoring, optionally under a different name. By default, an automatic safety copy
  is taken before a character is overwritten or the whole folder is restored.
- Labels, tags and notes per backup; search and filters; remembered sort order.
- Duplicate detection via SHA-256.
- Storage as **folders instead of ZIP archives**, uncompressed, with an `_INFO.txt`
  in every backup and a `_LIESMICH.txt` at the root — so the files are reachable
  without this program. Backups in ZIP format from versions before 1.0 can still be
  restored.
- Interface in German and English, picked from the Windows display language on
  first start.
- Distributable package built by `Build-Deploy.ps1`.

### Tested in the game

- **Restoring:** a character brought back under a new name appears in the selection
  and can be played. Checksums (SHA-256) over the entire save folder before and
  after show that no existing file changed or disappeared.
