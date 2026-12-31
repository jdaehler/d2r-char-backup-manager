# D2R Char Backup Manager

A desktop tool for backing up, organising and restoring local *Diablo II:
Resurrected* characters. PowerShell + WPF, no installation, no server, no
background process.

![Main window](screenshots/main-window.jpg)

Works with **offline characters only**. Online characters live on Blizzard's
servers and cannot be backed up from outside.

## Open source, and meant to be read

The entire program is **one PowerShell file in plain text**. Nothing is compiled,
nothing is obfuscated, nothing is minified. Before you let it near your save games
you can read every line it will execute — and you do not need to be a programmer
for the parts that matter: search the file for `Remove-Item` and you have found all
eight places where anything is ever deleted. That is not a figure of speech: the
program deliberately uses no other way of deleting, so that the search really does
find every one of them.

That is not a side effect of how it was built; it is the reason it was built this
way. The same thinking runs through the whole design: backups are stored as
ordinary folders instead of archives, so you can reach them with Explorer alone,
and every backup carries an `_INFO.txt` explaining how to restore it by hand
without this program.

Most comments in the code are in German, and so is the output of the helper scripts
for building and testing.

The [transparency section](#transparency-privacy-antivirus-and-your-account) below
answers what people ask first: does it phone home, does it touch the game, and can
it get an account banned.

### Written with AI assistance

Built with AI assistance (Claude). 465 automated checks run against invented save
games, and restoring and parking have been tried out in the game.

## What it does

- **Back up** a single character, several at once, or the entire save folder in
  one piece. Every character backup includes the shared stash.
- **Restore**, optionally **under a different name** — which creates a copy as a
  new character instead of overwriting the original.
- **Rename** a character, or **duplicate** it under a new name — both straight from
  the list, and both take a backup first. Renaming touches file names only; the
  duplicate is a separate character, and the shared stash is not copied along.
- **Park** characters: move them out of the D2R character selection without
  deleting them. Useful once the list in the game has grown too long to scroll.
- **Delete** a character into the program's own recycle bin — safer than deleting
  in D2R, which is final and takes no backup. A backup is made first and survives
  even emptying the bin.
- **Label** every backup with a name, tags and a note; search and filter by them.
- **Safety copy** taken by default before a restore overwrites anything, so there is a
  way back.

The interface is available in **English and German** and switches at the press of
a button.

## Requirements

Windows 10 or 11. Nothing to install — Windows PowerShell is already part of
Windows. No .NET download, no Python, no administrator rights.

## Getting started

1. Download the ZIP from the releases page and unpack it into a folder of your own, not
   into `Program Files`: the program could not write its backups there.
2. Double-click **`Start D2R Char Backup Manager.cmd`**.

Normally there is nothing to configure. The program finds the save folder through the
registry and stores its backups in a `Backups` subfolder next to itself. If it finds no
characters, it says where it looked, and you enter the right folder in the settings.

> If the ZIP came from the internet, Windows blocks it. Right-click the ZIP →
> *Properties* → tick **Unblock** → *OK*, then unpack.

On first start a notice about liability appears that has to be accepted once.

## How backups are stored

**Plain folders with uncompressed files — deliberately not ZIP archives.** The
program creates folders only; it can still restore backups in ZIP format from versions
before 1.0.

```
<backup folder>\
  _LIESMICH.txt
  index.json                                     the list, with labels, tags, notes
  Charaktere\<name>\<date_time> Lvl<n> <class>\
      _INFO.txt, the save files, SharedStash\
  Kompletter Ordner\<date_time>\
      _INFO.txt and all files directly in the save folder, except the online
      leftovers (*.ctlo, *.keyo) and *.bak
  _Papierkorb\<date_time>_<name>\
      _INFO.txt and the files of a deleted character — the originals
```

> **Why do these names stay the same in every language?** `Charaktere` ("characters"),
> `Kompletter Ordner` ("whole folder"), `_Papierkorb` ("recycle bin"), `_Projekte`
> ("projects", the folder for parked characters), `SharedStash` and `_LIESMICH.txt`
> ("readme") keep their names in the English interface as well. They are fixed on
> purpose: if they were translated, switching the language would create a second
> folder tree, and characters parked in one language would be missing from the list in
> the other.
> The *contents* of `_LIESMICH.txt` and of every `_INFO.txt` are written in the
> language the interface has at that moment.

You should be able to see in Explorer what was backed up and when, and to copy it
back **without this program** if you ever need to. Every backup carries an
`_INFO.txt` with all the details and step-by-step instructions for restoring it by
hand. If `index.json` is ever lost, the list in the program is empty, but the backups are
still there and can be copied back by hand. If the file is damaged, the program keeps a
copy of it before the next backup replaces it.

The cost compared to ZIP is more disk space. That is the trade this project
deliberately makes.

## Parking characters

D2R only lists `.d2s` files that sit **directly** in the save folder; anything in a
subfolder is invisible to the game. Parking uses exactly that: the character's file
set is moved to `_Projekte\<project>\` inside the save folder. Nothing is deleted,
nothing is rewritten.

Parked characters stay visible inside the program — greyed out and italic, with
their project in the *Project* column — so you never lose track of what you put away.
A checkbox hides them from the list when they are in the way; that changes the
display only, never the parking itself. Bringing them back is the same move in
reverse.

**A backup of every character is taken before parking it, and this cannot be
switched off.** A backup is a copy; a parked character is the original in a
different place. Delete the project folder and it is gone.

## Safety

- The program checks whether D2R is running and **blocks** parking, bringing back,
  renaming, duplicating and deleting while it is. The game keeps its save files
  open and writes them back on exit. Restoring warns you and asks before it
  continues, because the running game would most likely overwrite the result.
- Backing up is always allowed, including while playing — such a backup is tagged
  automatically, because the saved state may lag behind what is happening in game.
- Renaming is safe: in D2R the character name is **not** stored inside the `.d2s`
  file. It comes from the file name alone, so restoring under a new name is pure
  renaming — no binary editing, no checksum recalculation.
- The shared stash belongs to all characters together. It is always included in a
  backup and never moved when parking. Restoring a character leaves it alone unless you
  ask for it; restoring a whole folder always brings it back too.
- Deleting puts two nets under you, on purpose. The mandatory backup is a *copy*
  and stays even when the recycle bin is emptied; the bin holds the *originals*
  and is the quick way back. What emptying the bin ends is the quick way back, not
  the character, as long as you keep that backup. If it is gone or about to be deleted
  as well, the question before deleting names the character. Nothing is ever cleaned up
  on its own — there is no age limit and no automatic purge.

## Transparency: privacy, antivirus and your account

Everything in this section can be checked in the source — that is the point of
shipping a readable script rather than a compiled program.

### It never goes online

There is no network code in it at all: no web requests, no downloads, no sockets,
no telemetry, no update check, no analytics. Nothing about you or your characters
leaves the machine. The twelve `http://` strings in the source are XML namespace
identifiers of the interface description — names, never fetched.

`config.json` holds your own folder paths and your settings and stays next to the
program.

One thing worth knowing: if you point the backup folder at a cloud-synced location
such as OneDrive or Dropbox, your save games go into that cloud. That is your
choice, not something the program does on its own.

### It does not touch the game

The only question the program ever asks about *Diablo II: Resurrected* is whether
the process is running, so it can refuse to move files underneath a running game.
It never reads or writes the game's memory, never injects anything, never starts or
stops it. It only ever touches files on disk.

### Can this get my account banned?

Honest answer, in two halves.

**It cannot reach online characters at all.** Ladder and other online characters
live on Blizzard's servers. Your disk only holds their key bindings (`*.ctlo`,
`*.keyo`), and the program leaves those files alone. It works on the local files in the
save folder: your offline characters, the shared stash, the settings and the item filters.

**But restoring an old save is still a change to your save game.** Nobody can
promise you what Blizzard makes of that. If you play online and care about your
account, keep in mind that this tool is for your local characters — and that using
it is your decision, as the notice on first start says.

### Why does my antivirus get nervous?

Because it is a PowerShell script that copies files, and malicious scripts do the
same thing. There is no way to look harmless to a heuristic and still do the job.

Better than trusting a promise: **read it.** It is a single plain text file. Search
for `Remove-Item` and you will find all eight places where anything is deleted. Save
games are only ever written by `Copy-Item`, `Move-Item` and, for backups in ZIP format
from versions before 1.0, `ExtractToFile`. `Set-Content` and `WriteAllLines` write the
program's own files: `config.json`, `index.json`, `_INFO.txt` and `_LIESMICH.txt`.

The program carries no code signature, so Windows SmartScreen may warn about an
unknown publisher. A certificate costs real money every year, which is hard to
justify for a tool given away for free.

### Why does the launcher say `-ExecutionPolicy Bypass`?

Windows refuses to run unsigned PowerShell scripts by default. The flag lifts that
**for this one launch only**. It changes no setting, writes nothing to the registry
and leaves the policy on your system exactly as it was. Close the program and
nothing of it stays active.

### What it does to your disk

Backups are never cleaned up automatically — deliberately, so that nothing
disappears behind your back. Every backup is a full copy, even when nothing changed: one
of a character is as large as its files plus the shared stash, one of the whole folder as
large as everything it takes along. *Back up everything* shows that size before it starts.
Delete old backups yourself when you want the space back.

Every backup also records in its `_INFO.txt` which folder it came from. If you ever
hand a backup folder to someone else, that path travels along, and with the save folder
in its usual place your Windows user name is part of it.

## Documentation

| File | For whom |
|---|---|
| [INSTRUCTIONS.md](INSTRUCTIONS.md) | end users, English |
| [ANLEITUNG.md](ANLEITUNG.md) | end users, German |
| [CHANGELOG.md](CHANGELOG.md) | what changed in which version |

## Building and testing

```
powershell.exe -NoProfile -ExecutionPolicy Bypass -Sta -File "Test-Sandbox.ps1"
```

465 checks covering header parsing, backing up, restoring, renaming, the folder
layout, stash behaviour, safety copies, deleting, parking and bringing back, moving the
program folder, a damaged list, plus the restore dialog, the translations and the locks
that apply while D2R is running.
They run against a sandbox in `_sandbox\` next to the script — rebuilt from scratch
at the start of every run, left in place afterwards so you can look inside — and
never touch a real save folder. Green under Windows PowerShell 5.1 **and**
PowerShell 7. The tests build real WPF windows, so they need STA — both shells
default to it on Windows, and the script says so plainly if it ever runs under MTA.

`Pruefe-Oberflaeche.ps1` builds the main window without showing it and checks the
right-click menu, the *Delete* button, the recycle bin filter, the search and the warning
for a running D2R against that same sandbox, so run `Test-Sandbox.ps1` first.
`Demo-Umgebung.ps1` builds a folder with invented characters and backups for trying
out the program without touching your own save games. `Build-Deploy.ps1` produces the
distributable ZIP.

## Licence

**MIT** — see [LICENSE](LICENSE). Free software in the plain sense: use it, change
it, pass it on, build something else from it. The only condition is that the
copyright notice travels along. It comes with no warranty, which is the other half
of "free".

This project is not affiliated with, endorsed by or reviewed by Blizzard
Entertainment. *Diablo II: Resurrected* and all related names are trademarks of
their respective owners.
