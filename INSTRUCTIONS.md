# D2R Char Backup Manager — Instructions

Backs up and manages local *Diablo II: Resurrected* characters. You can label
backups, tag them, attach notes, and restore a character under a **different
name**.

Works for **local (offline) characters** only. Online characters live on
Blizzard's servers and cannot be backed up from outside the game.

---

## What you need

* **Windows 10 or 11** — that is all.
* Windows PowerShell ships with Windows. **Nothing to install** — no .NET, no
  Python, no administrator rights.
* *Diablo II: Resurrected* with at least one local character.

## Starting it

1. Extract the ZIP file into a folder of your own — desktop, documents, USB stick. Not
   into `Program Files`: the program could not write its backups there.
2. Double-click **`Start D2R Char Backup Manager.cmd`**.

Normally there is **nothing to set up**. The program finds your save games by itself and
stores its backups in a **`Backups`** subfolder right next to it. Move the whole
folder somewhere else and the backups in it simply come along.

> **Did the ZIP come from the internet?** Windows blocks downloaded files. The
> easiest fix is **before** extracting: right-click the ZIP → *Properties* →
> tick **Unblock** at the bottom → *OK*. Everything extracted from it is then
> free too. If you already extracted it, do the same with the `.cmd`.

### If no characters show up

Then your save folder is not where Windows usually keeps it. The program tells
you at startup where it looked; enter the correct folder under **Settings**. The
usual location is:

```
C:\Users\<YourName>\Saved Games\Diablo II Resurrected
```

### What the program remembers

Window size, the width of the left half, the column widths of both lists, the
sorting, the checkboxes above the lists and the recycle bin filter are saved when
you close the program and restored on the next start. So you arrange your view once.

The window *position* is deliberately **not** remembered: if you work with two
screens and unplug one, you would otherwise find the window outside the visible
area.

If nothing fits any more, **Settings → Reset view** helps. It only resets the
view — paths, language and your backups are left untouched. The window restarts
briefly.

### Storing backups elsewhere

Under **Settings** you can pick any backup folder. A different drive than the one
holding your save games is a good choice — then your backups survive a disk
failure too.

Backups you already have stay in the old folder, and the list then shows only the new
one. To take them along, move the entire contents of the old folder there first,
including `index.json`.

If the folder is on a drive that is not connected, the program says so at startup and uses
the `Backups` folder next to it for the time being. It does not forget your folder: it is
used again on the next start with the drive connected. What you backed up in the meantime
stays in the other folder. The same goes for a save folder you entered yourself: while its
drive is missing, the program uses the usual one.

## On first start: the notice

Before the first start a **notice about liability and your own responsibility**
appears. It cannot be skipped: only with the checkbox ticked and a click on
*I agree, start the program* does the main window open. After that it stays away —
unless the text changes materially.

The core in one sentence: the program is free and comes with no warranty
whatsoever, you use it on your own responsibility, and **you should make your own
copy of your save folder first** — with Windows Explorer, independently of this
program. It takes a minute and it is the most reliable way back there is.

You can read it again any time via the **About** button in the top right. It also
shows the version, the date you accepted the notice and the licence — and a button
there opens these instructions.

## Language

The **`EN`** button in the top right switches the interface to English (and `DE`
switches back). The window briefly restarts; the setting is remembered.

---

## Using it

### Backing up

| Button | What it does |
|---|---|
| **Back up selected (n)** | Backs up every selected character including the shared stash, each as its own backup; parked ones are passed over. The number tells you up front how many that is |
| Dotted square with a grid (icon) | Select all characters — same as Ctrl+A |
| Dotted square with an arrow (icon) | Clear the selection |
| Open folder (icon) | Show the save folder in Explorer |
| Circular arrow (icon) | Reload the lists |
| **Back up everything** | Sits in its own *Whole folder* group. Backs up the entire save folder in one piece |
| **Park… / Bring back** | Sit in their own *Character selection* group. Take characters out of the D2R character selection and back in — see the separate section further down |

The icon buttons carry no text. Hover over one and it tells you what it does.

**Selecting several:** Ctrl-click for individual ones, Shift-click for a range,
**Ctrl+A** or the dotted square with the grid for all. A plain click selects exactly
one — the normal case.

### What is the difference between "selected" and "everything"?

Selecting all characters and backing them up gives you **one separate backup per
character**. *Back up everything* creates **one** backup of the whole folder — and that
one also contains things no character backup holds:

```
Settings.json    graphics, sound, key bindings
*.fltr           your item filters
```

On top of that, all characters and the shared stash in it come from the same moment. That
makes it the better choice if you ever want to go back to that moment as a whole (see
below).

**Online characters are left out.** The files `*.ctlo` and `*.keyo` are not backed
up. They only hold the key bindings of your Battle.net characters — the characters
themselves live on Blizzard's servers and can neither be backed up nor restored from
here. D2R never cleans these files up: they stay behind even for characters deleted
long ago, often at 0 bytes, and can make up most of the folder over time. Leaving them
out does not just make a backup easier to read, it makes it safer: otherwise restoring
a whole folder would roll the bindings of *every* online character back to how they were
then, when all you wanted was one local character.

Every selected character gets backed up, even if nothing changed since the last backup;
only parked ones are passed over. If you back up a single character, the status bar tells
you afterwards if the backup is identical in content to an earlier one.

Backing up is safe and never changes anything in the game. It also works while
D2R is running — the backup then automatically gets the tag `spiel-lief`, because
the saved state may be older than what is happening in the game right now.

**Suggestion:** press **Back up everything** once after every play session.

### Labelling

At the bottom right you can give each backup a **label**, **tags** (comma
separated) and a **note** — then press *Apply*. Without a label, backups of the same
character differ in the list by little more than date and level.

### Restoring

> **Quit D2R first.** The game writes its state back when it exits and would
> otherwise overwrite your restore. If D2R is running when you switch to the program, it
> shows a red warning in the bottom right, and it asks before it restores anything.

Select a backup → **Restore…**. In the dialog:

* **Target character name** — keep the original name to replace the character. A
  *different* name creates a **copy as a new character**; the original is left
  untouched. If another active character already has that name, the program asks before
  overwriting it.
* **Also restore the shared stash** — **off** by default, and that is usually
  right. See below.
* **Create a safety backup beforehand** — on by default, please leave it on. If the
  restore is about to overwrite something, that state is saved first and appears in the
  list marked *Auto*. That is your way back.

With a backup of the **whole folder** there is no choice of name or stash: all characters
in it go back under their own names, together with the stash, the settings and the item
filters. Characters you have created since then stay as they are.

### The shared stash — the one tricky decision

The stash belongs to **all characters together**. So there is no option that is
always correct:

| Your choice | Consequence |
|---|---|
| Do **not** restore the stash (default) | The stash stays as it is now. If you moved items from the character into the stash since the backup, you will end up with **duplicates**. |
| **Do** restore the stash | Character and stash match each other again. But everything you stored since the backup is **gone**. |

The program does the judging for you: under the checkbox it tells you whether the
stash has changed at all since that backup. If it says *unchanged*, the choice does
not matter. If it says in red that it changed, read the sentence — the checkbox will
cost you real items. Only for backups in ZIP format from versions before 1.0 can it not
tell.

**Rule of thumb:**

* **Only the character went wrong** (died, misspent skills, bad trade)
  → leave the box unticked. This is the normal case.
* **You want a whole moment in time back**, character *and* stash
  → use a **Back up everything** backup instead of a character backup. It brings back all
  characters along with the stash, so that they match each other again.
* **In doubt** → restore without the box first and check in the game. The automatic
  safety backup lets you go back.

### Deleting a backup

The **Delete** button above the snapshot list on the right removes the *backup*, not
the character in the game. For a recycle bin entry it removes the original files of the
deleted character, see *Emptying the recycle bin*. To delete a character itself, use the
left-hand side, see the next section.

This deletes the whole folder of the backup, including anything you put into it
yourself.

---

## Renaming, duplicating and deleting characters

The **Character** group above the left list holds three icon buttons. Each works on
**exactly one** selected character, and **a backup is taken automatically before
every one of them** — that cannot be switched off.

All three need **D2R to be closed**. While the game is running the buttons are
there, but the program will not go through with it.

### Rename

Renames all files of the character together. **Level, gear and progress stay
untouched** — in D2R the name lives in the file name only, not inside the save
file. The program writes nothing into the file itself.

The field checks along as you type:

* **Red field, greyed-out button** → that name will not work. The reason is right
  below it.
* Allowed are **2 to 15 characters in total**: letters (A–Z) and at most **one** `_` or
  `-`, but not as the first or last character. **D2R accepts no digits and no spaces** —
  a name with a digit would produce a character you can no longer find in the game.
* Changing only the capitalisation (`mybarb` → `MyBarb`) works.

Backups made before stay in the list under the old name. When you restore one of them,
enter the new name if you want to replace the renamed character.

### Duplicate

Creates a **copy under a new name**. The original stays exactly as it is, so
afterwards you have two characters. Handy before trying something that might go
wrong.

The **shared stash is not copied along** — it belongs to all characters at once
and exists only a single time.

Here a different capitalisation is **not** enough as a new name: to Windows that
would be the same file, and the copy would overwrite the original. The program
refuses it.

### Delete

The red button behind the separator. It is for "this really has to go". **To only
take a character out of the D2R character selection, park it instead** — see the
next section.

Deleting here is **safer than deleting inside D2R**, which is final and takes no
backup. There are two nets under you:

1. **The mandatory backup** is a copy and lands among the normal backups. It stays
   even when you empty the recycle bin, until you delete it yourself.
2. **The recycle bin** holds the original files and is the quick way back.

This is the **program's own recycle bin**, not the Windows one. It sits next to
your backups as `_Papierkorb\`, with one subfolder per deletion.

Deleted characters appear in the list on the right with the type **Recycle bin**.
From there you bring them back the ordinary way via **Restore…**, under a
different name if you like.

Bringing a character back **under its own name** clears the recycle bin entry along
the way — it has served its purpose, the files are back in the save folder. The
backup made before the deletion remains. Anything you put into that folder yourself
stays there, and the program tells you where. Choosing **a different name** instead
creates a copy, and the deleted character stays in the bin. If an active character
already has the name you chose, the program asks before overwriting it.

There is a filter for it, the last one above the list:

* **all entries** — backups and recycle bin together (default)
* **without recycle bin** — only the ordinary backups
* **recycle bin only** — just the deleted characters, handy for tidying up

This affects the display only; it changes nothing about the recycle bin itself.

### Emptying the recycle bin

There is **no separate button** for it — it works like deleting any other entry:

1. Set this filter to **recycle bin only**.
2. Select everything in the list (**Ctrl+A**, or click the first row and
   shift-click the last).
3. Press **Delete**.

The button then reads *Delete for good*. With several entries selected it shows the count
in brackets, and the confirmation states how many entries and how much disk space are
affected.

A **single** entry goes the same way: select it and delete — or, quicker,
**right-click the row**.

**Nothing is ever cleaned up on its own** — there is no age limit and no automatic
purge. And even after emptying, the characters are not lost as long as you keep the
backups made before each deletion: what is gone is only the quick way back. If such a
backup is selected along with the entry or no longer there, the confirmation says so and
names the character.

### Parked characters are out of scope here

If a character is parked, all three buttons say: bring it back first. That is down
to the mandatory backup — it only reaches characters sitting in the save folder.
Better an honest refusal than working without a backup.

---

## Taking characters out of the game's list (parking)

With many characters you scroll through an endless list in D2R. **Parking** clears
characters out of the character selection without deleting them.

The trick behind it: D2R only shows characters whose files sit **directly** in the
save folder. Anything inside a subfolder is invisible to the game. So the program
moves parked characters into `_Projekte\<project name>\` inside the save folder.
Nothing is deleted, nothing is rewritten — only moved.

### How to do it

1. Select the characters on the left (Ctrl-click for several).
2. In the **Character selection** group press **Park…**.
3. Pick an existing project or type a new name — for example *Old heroes* or
   *Hardcore attempt*.
4. Done. Next time you start D2R they are gone from the selection.

**Bring back** undoes it: select the parked characters, press the button and confirm, and
they are back in the game's list. If an active character has the same name by now, the
program refuses. Rename that one first.

### What you see in the list

Parked characters do **not** disappear from the program — they stay in the list,
just **greyed out and italic**, with their project in the *Project* column. That way
you never lose track of what you put away.

If that gets too crowded, the **hide parked** checkbox in the *Character selection*
group takes them out of the list. This changes nothing about the parking itself —
only the display. The program remembers the checkbox for the next start.

### D2R must be closed

> **The program checks whether D2R is running before every park and bring-back —
> and blocks if it is.** There is no "continue anyway". The game keeps the save
> files open and writes them back when it exits; moving files underneath it would
> leave you with half a file set.

Two things this check honestly **cannot** do:

* It only sees *whether* the game is running, not whether it is writing right now.
  For this purpose that is enough.
* If you start D2R in the very second the files are being moved, the check comes
  too late. That is why it runs immediately before **and** immediately after — if
  something changed in between, the program tells you instead of hiding it.

### Important: parked is not backed up

A backup is a **copy** — if you lose it, you still have the original. A parked
character **is** the original, just somewhere else. Delete the project folder and
the character is gone.

That is why the program **automatically creates a backup of every character before
parking it**. This cannot be switched off. Each project folder also holds an
`_INFO.txt` explaining what is in there and how to move it back by hand if needed.

### Three small things

* **Parked characters cannot be backed up.** They do not sit directly in the save folder.
  If you select only parked ones and press *Back up selected*, the program says so; if
  active ones are selected too, only those are backed up. The number on the button counts
  only the active ones.
* **The shared stash never travels along.** The stash belongs to all characters
  together and always stays in the save folder.
* **"Back up everything" does not cover parked characters** — it backs up the files
  directly in the save folder. Subfolders stay out, and with them the parked characters.
  They are covered by the mandatory backup taken when parking.

---

## Where things are

Backups go into the backup folder you chose:

```
_LIESMICH.txt                                explains the layout
index.json                                   the list, with labels, tags and notes
Charaktere\<name>\<date_time> Lvl<n> <class>\
    _INFO.txt, the save files, SharedStash\
Kompletter Ordner\<date_time>\
    _INFO.txt and all files directly in the save folder, except the online
    leftovers (*.ctlo, *.keyo) and *.bak
_Papierkorb\<date_time>_<name>\
    _INFO.txt and the original files of a deleted character
```

> **Why do these names stay the same in every language?** `Charaktere` ("characters"), `Kompletter Ordner`
> ("whole folder"), `_Papierkorb` ("recycle bin"), `SharedStash` and `_LIESMICH.txt`
> ("readme") keep their names even in the English interface. So does `_Projekte`
> ("projects"), the folder for parked characters. That is deliberate: if they were
> translated, switching the language would create a second set of folders, and characters
> parked in one language would be missing from the list in the other. What you *read*
> inside `_LIESMICH.txt` and every `_INFO.txt` is written in the language the interface
> has at that moment.
>
> The tags the program sets by itself stay German for the same reason: `spiel-lief`
> ("game was running"), `geparkt` ("parked"), `umbenannt` ("renamed"), `dupliziert`
> ("duplicated"), `geloescht` ("deleted") and `papierkorb` ("recycle bin"). Only
> `auto` ("automatic") reads the same in both languages.

**Folders instead of ZIPs, uncompressed** — on purpose. You should be able to see
in Explorer what was backed up when, and to copy it back **without this program**
in an emergency. Every backup holds an `_INFO.txt` with all the details and
step-by-step instructions for copying it back by hand.

If `index.json` is lost, the list in the program is empty; the backups themselves are still
there. If the file is damaged, the program says so and puts a copy of it
(`index_<date_time>.json`) next to it before the next backup replaces it.

Parked characters are **not** here; they live in the save folder under
`_Projekte\<project name>\`.

Next to the program sits `config.json` holding the paths, the language, your view and the
date you accepted the notice. If the file is damaged, the program says so, starts with the
default settings and puts a copy (`config_<date_time>.json`) next to it before replacing it.

## Passing it on

The easiest way is to pass on the ZIP file as you received it. If you copy your program
folder instead, leave two things out of the copy: `config.json` and any copies of it
(`config_<date_time>.json`), because they hold your personal paths, and the `Backups`
folder with your backups.

## Transparency: privacy, antivirus and your account

### It never goes online

There is no network code in it at all: no requests, no downloads, no telemetry, no
update check. Nothing about you or your characters leaves this machine.
`config.json` with your paths stays next to the program.

One thing to know: if you put the backup folder in a cloud — OneDrive, Dropbox —
your save games end up there. That is your choice, not something the program does
by itself.

### It does not touch the game

The only question it ever asks about *Diablo II: Resurrected* is whether it is
running right now, so it can refuse to pull files out from under a running game. It
never reads or writes memory, never hooks into anything, never starts or stops the
game. It works on files and nothing else.

### Can this get my account banned?

Honest answer, in two halves.

**It cannot reach online characters at all.** Ladder and other online characters
live on Blizzard's servers. Your disk only holds their key bindings, and the program
leaves those files alone. It works on the local files in the save folder: your offline
characters, the shared stash, the settings and the item filters.

**But restoring an old save is still a change to your save game.** Nobody can
promise you what Blizzard makes of that. If you play online and care about your
account, keep in mind that this tool is meant for your local characters, and that
using it is your decision.

### Why does my antivirus get nervous?

Because it is a PowerShell script that copies files — malicious scripts use the
same pattern. You cannot look harmless to a heuristic and still do the work.

Better than any promise: **read it.** It is a single plain text file; most comments in
the code are in German. Search for `Remove-Item` and you will find all eight places
where anything is deleted. Save games are only ever written by `Copy-Item`,
`Move-Item` and, for backups in ZIP format from versions before 1.0, `ExtractToFile`.

The program carries no digital signature, so Windows may warn about an unknown
publisher. A certificate costs money every year — hard to justify for something
given away for free.

### Why does the launcher say `-ExecutionPolicy Bypass`?

Windows does not run unsigned PowerShell scripts by default. The flag lifts that
**for this one launch only**. It changes no setting, writes nothing to the registry
and leaves the policy on your system as it was. Once the program closes, nothing of
it stays active.

### What it does to your disk

Nothing is ever cleaned up automatically — on purpose, so nothing disappears behind
your back. Every backup is a full copy, even when nothing changed: one of a character is
as large as its files plus the shared stash, one of the whole folder as large as
everything it takes along. *Back up everything* shows that size before it starts. If you
do that after every session, it adds up — delete old backups yourself when you want the
space.

Every backup also records in its `_INFO.txt` which folder it came from. If you pass
a backup folder on to someone, that path travels with it, and with the save folder in its
usual place your Windows user name is part of it.

## If something goes wrong

| Problem | Cause |
|---|---|
| Nothing happens on click | The status bar at the bottom usually says what the program did |
| No characters listed | Wrong save folder — correct it under *Settings* |
| Window does not open | Right-click the `.cmd` → *Properties* → **Unblock** |
| Restored state is gone again | D2R was still running and overwrote it on exit |
| Parking does not work | D2R is running — the program blocks on purpose. Quit the game and it works |
| Parked character missing in the game | That is the point. Use *Bring back* to put it into the selection again |
