# D2R Char Backup Manager — Anleitung

Sichert und verwaltet lokale Charaktere von *Diablo II: Resurrected*. Du kannst
Sicherungen beschriften, mit Schlagwörtern versehen, Notizen anhängen und einen
Charakter unter einem **anderen Namen** zurückholen.

Funktioniert nur für **lokale Charaktere** (Offline). Online-Charaktere liegen auf
Blizzards Servern und lassen sich von außen nicht sichern.

---

## Was man braucht

* **Windows 10 oder 11** — mehr nicht.
* Windows PowerShell ist in Windows bereits enthalten. **Nichts zu installieren**,
  kein .NET, kein Python, keine Administratorrechte.
* *Diablo II: Resurrected* mit mindestens einem lokalen Charakter.

## Starten

1. ZIP-Datei in einen eigenen Ordner auspacken — Desktop, Dokumente, USB-Stick. Nicht
   nach `Programme`: Dort dürfte das Programm seine Sicherungen nicht schreiben.
2. Doppelklick auf **`Start D2R Char Backup Manager.cmd`**.

Normalerweise gibt es **nichts einzurichten**. Das Programm sucht deine Spielstände
selbst und legt seine Sicherungen in einen Unterordner **`Backups`** direkt neben sich.
Wer den ganzen Ordner woandershin verschiebt, nimmt die Sicherungen darin einfach mit.

> **Kam die ZIP-Datei aus dem Internet?** Windows blockiert heruntergeladene
> Dateien. Am einfachsten **vor** dem Auspacken: Rechtsklick auf die ZIP-Datei →
> *Eigenschaften* → unten **„Zulassen"** ankreuzen → *OK*. Dann sind auch alle
> ausgepackten Dateien frei. Wurde schon ausgepackt, dasselbe mit der `.cmd`.

### Falls keine Charaktere erscheinen

Dann liegt dein Spielstand-Ordner nicht dort, wo Windows ihn normalerweise
führt. Das Programm sagt dir beim Start, wo es gesucht hat; den richtigen Ordner
trägst du unter **Einstellungen** ein. Üblich ist:

```
C:\Users\<DeinName>\Saved Games\Diablo II Resurrected
```

### Was sich das Programm merkt

Fenstergröße, die Breite der linken Hälfte, die Spaltenbreiten beider Listen, die
Sortierung, die Haken über den Listen und der Papierkorb-Filter werden beim
Schließen gespeichert und beim nächsten Start wiederhergestellt. Du richtest dir die
Ansicht also einmal ein.

Die Fenster*position* wird bewusst **nicht** gemerkt: Wer mit zwei Bildschirmen
arbeitet und einen abzieht, fände das Fenster sonst außerhalb des sichtbaren
Bereichs wieder.

Passt gar nichts mehr, hilft **Einstellungen → Ansicht zurücksetzen**. Das setzt
nur die Ansicht zurück — Pfade, Sprache und deine Sicherungen bleiben unberührt.
Das Fenster startet dabei kurz neu.

### Sicherungen woanders ablegen

Unter **Einstellungen** lässt sich der Backup-Ordner frei wählen. Sinnvoll ist
eine andere Festplatte als die mit den Spielständen — dann sind die Sicherungen
auch bei einem Plattendefekt noch da.

Vorhandene Sicherungen bleiben im alten Ordner, und die Liste zeigt dann nur noch den
neuen. Willst du sie mitnehmen, verschiebe vorher den ganzen Inhalt des alten Ordners
dorthin, samt `index.json`.

Liegt der Ordner auf einem Laufwerk, das gerade nicht angeschlossen ist, sagt das Programm
das beim Start und benutzt vorerst den Ordner `Backups` neben sich. Deinen Ordner vergisst
es nicht: Beim nächsten Start mit angeschlossenem Laufwerk gilt er wieder. Was du
zwischendurch gesichert hast, bleibt in dem anderen Ordner. Dasselbe gilt für einen selbst
eingetragenen Spielstand-Ordner: Solange sein Laufwerk fehlt, benutzt das Programm den
üblichen.

## Beim ersten Start: der Hinweis

Vor dem ersten Start erscheint ein **Hinweis zur Haftung und zur Eigenverantwortung**.
Er lässt sich nicht überspringen: erst mit gesetztem Haken und einem Klick auf
*Einverstanden, Programm starten* öffnet sich das Hauptfenster. Danach kommt er
nicht wieder — es sei denn, der Text ändert sich inhaltlich.

Der Kern in einem Satz: Das Programm gibt es umsonst und ohne jede Gewährleistung,
die Benutzung geschieht auf eigene Verantwortung, und **du solltest dir vorher
selbst eine Kopie deines Spielstand-Ordners anlegen** — mit dem Windows-Explorer,
unabhängig von diesem Programm. Das dauert eine Minute und ist die zuverlässigste
Rückfahrkarte, die es gibt.

Nachlesen kannst du das jederzeit über den Knopf **Über** oben rechts. Dort stehen
auch die Version, das Datum deiner Bestätigung und die Lizenz — und von dort öffnet
ein Knopf diese Anleitung.

## Sprache

Rechts oben schaltet der Knopf **`EN`** auf Englisch um (und `DE` wieder zurück).
Das Fenster startet dabei kurz neu, die Einstellung bleibt gespeichert.

---

## Bedienung

### Sichern

| Knopf | Wirkung |
|---|---|
| **Markierte sichern (n)** | Sichert alle markierten Charaktere samt Shared Stash, jeden als eigene Sicherung; geparkte werden übergangen. Die Zahl sagt dir vorher, um wie viele es geht |
| Gepunktetes Quadrat mit Gitter (Symbol) | Alle Charaktere markieren — entspricht Strg+A |
| Gepunktetes Quadrat mit Pfeil (Symbol) | Markierung aufheben |
| Aufgeklappter Ordner (Symbol) | Spielstand-Ordner im Explorer anzeigen |
| Kreispfeil (Symbol) | Listen neu einlesen |
| **Alles sichern** | Steht in der eigenen Gruppe *Kompletter Ordner*. Sichert den ganzen Spielstand-Ordner in einem Stück |
| **Parken… / Zurückholen** | Stehen in der eigenen Gruppe *Spielanzeige*. Nehmen Charaktere aus der D2R-Charakterauswahl heraus und wieder hinein — siehe eigenen Abschnitt weiter unten |

Die Symbolknöpfe tragen keinen Text. Fahre mit der Maus darüber, dann steht da, was
sie tun.

**Mehrere markieren:** Strg-Klick für einzelne, Umschalt-Klick für einen Bereich,
**Strg+A** oder das gepunktete Quadrat mit Gitter für alle. Ein einzelner Klick
markiert genau einen — das ist der Normalfall.

### Was ist der Unterschied zwischen „Markierte" und „Alles sichern"?

Alle Charaktere markieren und sichern ergibt **je Charakter eine eigene Sicherung**.
*Alles sichern* legt dagegen **eine** Sicherung des ganzen Ordners an — und die enthält
zusätzlich Dinge, die in keiner Charakter-Sicherung stecken:

```
Settings.json    Grafik, Ton, Tastenbelegung
*.fltr           deine Item-Filter
```

Außerdem stammen darin alle Charaktere und die Truhe aus demselben Moment. Willst du
einmal diesen ganzen Moment zurück, ist das deshalb die bessere Wahl (siehe unten).

**Online-Charaktere bleiben außen vor.** Die Dateien `*.ctlo` und `*.keyo` werden
nicht mitgesichert. Sie enthalten nur die Tastenbelegung deiner Battle.net-Charaktere
— die Charaktere selbst liegen auf Blizzards Servern und lassen sich von hier aus
weder sichern noch wiederherstellen. D2R räumt diese Dateien nie auf: auch für längst
gelöschte Charaktere bleiben sie liegen, oft mit 0 Byte, und können mit der Zeit den
größten Teil des Ordners ausmachen. Sie fehlen zu lassen macht die Sicherung nicht nur
übersichtlicher, sondern auch sicherer: sonst würde ein Wiederherstellen des kompletten
Ordners die Belegung *sämtlicher* Online-Charaktere auf den Stand von damals
zurückdrehen, obwohl du nur einen lokalen Charakter zurückholen wolltest.

Jeder markierte Charakter wird gesichert, auch wenn sich seit der letzten Sicherung
nichts geändert hat; nur geparkte werden übergangen. Sicherst du einen einzelnen
Charakter, sagt dir die Statuszeile hinterher, wenn die Sicherung inhaltlich einer
früheren gleicht.

Sichern ist ungefährlich und verändert nie etwas am Spiel. Es geht auch bei
laufendem D2R — die Sicherung bekommt dann automatisch das Schlagwort
`spiel-lief`, weil der Stand älter sein kann als das aktuelle Spielgeschehen.

**Empfehlung:** nach jeder Spielsitzung einmal auf **Alles sichern** drücken.

### Beschriften

Unten rechts lassen sich zu jeder Sicherung **Label**, **Tags** (durch Komma
getrennt) und eine **Notiz** eintragen — dann *Übernehmen*. Ohne Label unterscheiden
sich Sicherungen desselben Charakters in der Liste kaum mehr als durch Datum und Level.

### Wiederherstellen

> **Vorher unbedingt D2R beenden.** Das Spiel schreibt seinen Stand beim Beenden
> zurück und würde die Wiederherstellung sonst wieder überschreiben. Läuft D2R, wenn du
> zum Programm wechselst, warnt es unten rechts in Rot, und vor dem Wiederherstellen
> fragt es nach.

Sicherung auswählen → **Wiederherstellen…**. Im Dialog:

* **Ziel-Charaktername** — Originalname stehen lassen, um den Charakter zu
  ersetzen. Ein *anderer* Name legt eine **Kopie als neuen Charakter** an; das
  Original bleibt unangetastet. Trägt schon ein anderer aktiver Charakter diesen Namen,
  fragt das Programm nach, bevor es ihn überschreibt.
* **Shared Stash aus dem Snapshot mit wiederherstellen** — standardmäßig **aus**, und
  das ist meistens richtig. Siehe unten.
* **Vorher automatisch eine Sicherheitskopie anlegen** — standardmäßig an, bitte
  anlassen. Wird beim Wiederherstellen etwas überschrieben, landet dieser Zustand vorher
  als Sicherung in der Liste (erkennbar am Zusatz *Auto*). Das ist deine Rückfahrkarte.

Bei einer Sicherung des **kompletten Ordners** gibt es bei Name und Truhe nichts zu wählen:
Alle Charaktere darin kommen unter ihrem Namen zurück, zusammen mit der Truhe, den
Einstellungen und den Item-Filtern. Charaktere, die du seitdem angelegt hast, bleiben, wie
sie sind.

### Der Shared Stash — die einzige heikle Entscheidung

Die Truhe gehört **allen Charakteren gemeinsam**. Deshalb gibt es keine Variante,
die immer richtig ist:

| Du wählst | Folge |
|---|---|
| Stash **nicht** zurückspielen (Standard) | Die Truhe bleibt, wie sie jetzt ist. Hattest du seit der Sicherung Gegenstände vom Charakter in die Truhe gelegt, gibt es sie danach **doppelt**. |
| Stash **mit** zurückspielen | Der Charakter und die Truhe passen wieder zueinander. Alles, was du seit der Sicherung eingelagert hast, ist dann aber **weg**. |

Das Programm nimmt dir die Einschätzung ab: Im Wiederherstellen-Dialog steht unter
der Checkbox, ob sich die Truhe seit dieser Sicherung überhaupt verändert hat. Steht
dort *unverändert*, ist die Entscheidung egal. Steht dort in Rot, dass sie sich
geändert hat, lies den Satz — dann kostet das Häkchen dich echte Gegenstände. Nur bei
Sicherungen im ZIP-Format aus Fassungen vor 1.0 kann es das nicht sagen.

**Faustregel:**

* **Nur der Charakter ist schiefgegangen** (gestorben, verskillt, falsch getauscht)
  → Häkchen weglassen. Das ist der Normalfall.
* **Du willst einen kompletten Zeitpunkt zurück**, Charakter *und* Truhe
  → nimm eine Sicherung per **Alles sichern** statt einer Charakter-Sicherung. Damit
  kommen alle Charaktere und die Truhe zurück und passen wieder zueinander.
* **Im Zweifel** → erst ohne Häkchen wiederherstellen, im Spiel nachsehen. Die
  automatische Sicherheitskopie erlaubt dir den Rückweg.

### Eine Sicherung löschen

Der Knopf **Löschen** rechts über der Snapshot-Liste entfernt die *Sicherung*, nicht
den Charakter im Spiel. Bei einem Papierkorb-Eintrag entfernt er die Originaldateien
des gelöschten Charakters, siehe *Papierkorb leeren*. Einen Charakter selbst löschst
du links, siehe den nächsten Abschnitt.

Gelöscht wird der ganze Ordner der Sicherung, auch was du selbst hineingelegt hast.

---

## Charaktere umbenennen, duplizieren und löschen

Über der linken Liste, in der Gruppe **Charakter**, stehen drei Symbolknöpfe. Sie wirken
immer auf **genau einen** markierten Charakter, und **vor jedem von ihnen wird
automatisch gesichert** — das lässt sich nicht abschalten.

Für alle drei gilt: **D2R muss geschlossen sein.** Solange das Spiel läuft, sind
die Knöpfe zwar da, aber das Programm führt sie nicht aus.

### Umbenennen

Benennt alle Dateien des Charakters gemeinsam um. **Level, Ausrüstung und
Fortschritt bleiben unberührt** — in D2R steckt der Name nur im Dateinamen, nicht
in der Spielstanddatei. Das Programm schreibt also nichts in die Datei hinein.

Beim Tippen prüft das Feld sofort mit:

* **Rotes Feld, Knopf grau** → der Name geht nicht. Darunter steht, warum.
* Erlaubt sind **insgesamt 2 bis 15 Zeichen**: Buchstaben (A–Z) und höchstens **ein**
  `_` oder `-`, aber nicht am Anfang oder Ende. **Ziffern und Leerzeichen lässt D2R
  nicht zu** — ein Name mit Ziffer würde einen Charakter erzeugen, den du im Spiel nicht
  mehr findest.
* Nur die Groß-/Kleinschreibung zu ändern (`mybarb` → `MyBarb`) geht.

Frühere Sicherungen bleiben unter dem alten Namen in der Liste. Holst du eine davon zurück,
trage den neuen Namen ein, wenn sie den umbenannten Charakter ersetzen soll.

### Duplizieren

Legt eine **Kopie unter neuem Namen** an. Das Original bleibt unverändert stehen,
und du hast danach zwei Charaktere. Praktisch, bevor du etwas ausprobierst, das
schiefgehen kann.

Der **Shared Stash wird nicht mitkopiert** — er gehört allen Charakteren
gemeinsam und ihn gibt es nur einmal.

Hier reicht eine andere Schreibweise **nicht** als neuer Name: für Windows wäre
das dieselbe Datei, die Kopie würde das Original überschreiben. Das Programm
lehnt es deshalb ab.

### Löschen

Der rote Knopf hinter dem Trennstrich. Er ist für „soll wirklich weg". **Wer
einen Charakter nur aus der Charakterauswahl von D2R haben will, parkt ihn** —
siehe den nächsten Abschnitt.

Das Löschen hier ist **sicherer als das Löschen in D2R selbst**, das endgültig
ist und keine Sicherung anlegt. Es liegen zwei Netze unter dir:

1. **Die Pflicht-Sicherung** ist eine Kopie und landet bei den normalen
   Sicherungen. Sie bleibt auch dann liegen, wenn du den Papierkorb leerst, bis du sie
   selbst löschst.
2. **Der Papierkorb** enthält die Originaldateien und ist der schnelle Rückweg.

Das ist ein **eigener Papierkorb des Programms**, nicht der von Windows. Er liegt
als `_Papierkorb\` bei deinen Sicherungen, mit einem Unterordner je Löschung.

Gelöschte Charaktere erscheinen in der Liste rechts mit dem Typ **Papierkorb**.
Von dort holst du sie ganz normal über **Wiederherstellen…** zurück, auf Wunsch
unter anderem Namen.

Holst du einen Charakter **unter seinem eigenen Namen** zurück, verschwindet der
Papierkorb-Eintrag dabei — er hat seinen Zweck erfüllt, die Dateien liegen ja
wieder im Spielstand-Ordner. Die Sicherung von vor dem Löschen bleibt bestehen.
Hast du selbst etwas in diesen Ordner gelegt, bleibt es dort, und das Programm sagt
dir, wo. Nimmst du dagegen **einen anderen Namen**, entsteht eine Kopie, und der gelöschte
Charakter bleibt im Papierkorb stehen. Trägt inzwischen ein aktiver Charakter den
gewählten Namen, fragt das Programm nach, bevor es ihn überschreibt.

Dafür gibt es einen Filter, den letzten über der Liste:

* **alle Einträge** — Sicherungen und Papierkorb zusammen (Standard)
* **ohne Papierkorb** — nur die normalen Sicherungen
* **nur Papierkorb** — nur die gelöschten Charaktere, praktisch zum Aufräumen

Das betrifft ausschließlich die Anzeige; am Papierkorb selbst ändert es nichts.

### Papierkorb leeren

Dafür gibt es **keinen eigenen Knopf** — es ist derselbe Weg wie bei jedem
anderen Eintrag:

1. Diesen Filter auf **nur Papierkorb** stellen.
2. In der Liste alles markieren (**Strg+A**, oder erste Zeile anklicken und mit
   Umschalt die letzte).
3. **Löschen** drücken.

Der Knopf heißt dann *Endgültig löschen*. Sind mehrere Einträge markiert, nennt er die
Anzahl in Klammern, und die Rückfrage sagt, wie viele Einträge und wie viel Speicherplatz
betroffen sind.

Genauso löschst du einen **einzelnen** Eintrag: markieren, löschen — oder,
schneller, **Rechtsklick auf die Zeile**.

**Es wird nie von selbst aufgeräumt** — es gibt keine Altersgrenze und kein
automatisches Leeren. Und auch nach dem Leeren sind die Charaktere nicht verloren,
solange du die Sicherungen von vor dem Löschen behältst: Weg ist nur der schnelle
Rückweg. Ist so eine Sicherung mit markiert oder gar nicht mehr da, sagt es die Rückfrage
und nennt den Charakter.

### Geparkte Charaktere gehen hier nicht

Ist ein Charakter geparkt, sagen alle drei Knöpfe: erst zurückholen. Das liegt an
der Pflicht-Sicherung — sie erfasst nur Charaktere, die im Spielstand-Ordner
liegen. Lieber ehrlich ablehnen als ohne Sicherung arbeiten.

---

## Charaktere aus der Spielanzeige nehmen (Parken)

Wer viele Charaktere hat, scrollt sich in D2R durch eine endlose Liste. **Parken**
räumt Charaktere aus der Charakterauswahl, ohne sie zu löschen.

Der Trick dahinter: D2R zeigt nur die Charaktere an, deren Dateien **unmittelbar**
im Spielstand-Ordner liegen. Was in einem Unterordner liegt, sieht das Spiel nicht.
Das Programm verschiebt geparkte Charaktere deshalb nach `_Projekte\<Projektname>\`
im Spielstand-Ordner. Nichts wird gelöscht, nichts umgeschrieben — nur verschoben.

### So geht's

1. Links die Charaktere markieren (Strg-Klick für mehrere).
2. In der Gruppe **Spielanzeige** auf **Parken…**.
3. Ein vorhandenes Projekt auswählen oder einen neuen Namen eintippen —
   zum Beispiel *Alte Helden* oder *Hardcore-Versuch*.
4. Fertig. Beim nächsten Start von D2R sind sie aus der Auswahl verschwunden.

**Zurückholen** macht es rückgängig: geparkte Charaktere markieren, Knopf drücken,
bestätigen, und sie stehen wieder in der Spielauswahl. Trägt inzwischen ein aktiver
Charakter denselben Namen, lehnt das Programm ab. Benenne dann zuerst diesen um.

### Was du in der Liste siehst

Geparkte Charaktere verschwinden **nicht** aus dem Programm — sie stehen weiter in
der Liste, nur **blass und kursiv**, mit ihrem Projekt in der Spalte *Projekt*. So
verlierst du nie den Überblick, was du weggeräumt hast.

Wird dir das zu voll, blendet der Haken **Geparkte ausblenden** in der Gruppe
*Spielanzeige* sie aus der Liste aus. Am Parken ändert das nichts — nur an der
Anzeige. Das Programm merkt sich den Haken für den nächsten Start.

### D2R muss dabei geschlossen sein

> **Das Programm prüft vor jedem Parken und Zurückholen, ob D2R läuft — und
> blockiert, wenn ja.** Kein „trotzdem fortfahren". Das Spiel hält die
> Spielstanddateien offen und schreibt sie beim Beenden zurück; würde man
> währenddessen verschieben, käme dabei ein halber Dateisatz heraus.

Zwei Dinge, die diese Prüfung ehrlicherweise **nicht** kann:

* Sie sieht nur, *ob* das Spiel läuft, nicht ob es gerade schreibt. Für diesen
  Zweck genügt das.
* Startest du D2R in genau der Sekunde, in der verschoben wird, kommt die Prüfung
  zu spät. Deshalb wird direkt vorher **und** direkt danach geprüft — hat sich
  dazwischen etwas geändert, sagt das Programm es dir, statt es zu verschweigen.

### Wichtig: geparkt ist nicht gesichert

Eine Sicherung ist eine **Kopie** — geht sie verloren, hast du noch das Original.
Ein geparkter Charakter **ist** das Original, nur an einem anderen Ort. Löschst du
den Projektordner, ist der Charakter weg.

Deshalb legt das Programm **vor jedem Parken automatisch eine Sicherung** von jedem
betroffenen Charakter an. Das lässt sich nicht abschalten. In jedem Projektordner
liegt außerdem eine `_INFO.txt`, die erklärt, was da liegt und wie du es notfalls
von Hand zurückschiebst.

### Drei Kleinigkeiten

* **Geparkte lassen sich nicht sichern.** Sie liegen nicht unmittelbar im
  Spielstand-Ordner. Markierst du nur geparkte und drückst *Markierte sichern*, sagt das
  Programm das; sind auch aktive markiert, werden nur diese gesichert. Die Zahl im Knopf
  zählt nur die aktiven.
* **Der Shared Stash wandert nie mit.** Die Truhe gehört allen Charakteren
  gemeinsam und bleibt immer im Spielstand-Ordner liegen.
* **„Alles sichern" erfasst geparkte Charaktere nicht** — es sichert die Dateien, die
  unmittelbar im Spielstand-Ordner liegen. Unterordner bleiben außen vor, und mit ihnen
  die geparkten. Abgesichert sind sie durch die Pflicht-Sicherung beim Parken.

---

## Wo liegt was

Die Sicherungen landen im gewählten Backup-Ordner:

```
_LIESMICH.txt                                erklärt den Aufbau
index.json                                   die Liste, mit Labels, Tags und Notizen
Charaktere\<Name>\<Datum_Zeit> Lvl<n> <Klasse>\
    _INFO.txt, die Spielstanddateien, SharedStash\
Kompletter Ordner\<Datum_Zeit>\
    _INFO.txt und alle Dateien unmittelbar im Spielstand-Ordner, außer den
    Online-Resten (*.ctlo, *.keyo) und *.bak
_Papierkorb\<Datum_Zeit>_<Name>\
    _INFO.txt und die Originaldateien eines gelöschten Charakters
```

**Ordner statt ZIP, unkomprimiert** — das ist Absicht. Du sollst im Explorer sehen
können, was wann gesichert wurde, und im Notfall **ohne dieses Programm**
zurückkopieren können. In jeder Sicherung liegt eine `_INFO.txt` mit allen Angaben
und einer Schritt-für-Schritt-Anleitung zum Zurückkopieren von Hand.

Geht `index.json` verloren, ist die Liste im Programm leer; die Sicherungen selbst sind noch
da. Ist die Datei beschädigt, sagt das Programm das und legt eine Kopie davon
(`index_<Datum_Zeit>.json`) daneben, bevor die nächste Sicherung sie ersetzt.

Geparkte Charaktere liegen **nicht** hier, sondern im Spielstand-Ordner unter
`_Projekte\<Projektname>\`.

Neben dem Programm liegt `config.json` mit den Pfaden, der Sprache, deiner Ansicht und dem
Datum, an dem du den Hinweis bestätigt hast. Ist die Datei beschädigt, sagt das Programm
das, startet mit den Standardeinstellungen und legt eine Kopie (`config_<Datum_Zeit>.json`)
daneben, bevor es sie ersetzt.

## Weitergeben

Am einfachsten gibst du die ZIP-Datei weiter, wie du sie bekommen hast. Kopierst du
stattdessen deinen Programmordner, lass in der Kopie zwei Dinge weg: `config.json` samt
Kopien davon (`config_<Datum_Zeit>.json`), denn darin stehen deine persönlichen Pfade, und
den Ordner `Backups` mit deinen Sicherungen.

## Transparenz: Datenschutz, Virenscanner und dein Konto

### Das Programm geht nirgendwo ins Netz

Es enthält überhaupt keinen Netzwerkcode: keine Abrufe, keine Downloads, keine
Telemetrie, keine Update-Prüfung. Über dich und deine Charaktere verlässt nichts
diesen Rechner. `config.json` mit deinen Pfaden bleibt neben dem Programm liegen.

Eines solltest du wissen: Wenn du den Backup-Ordner in eine Cloud legst — OneDrive,
Dropbox — landen deine Spielstände dort. Das ist deine Entscheidung, nicht etwas,
das das Programm von sich aus tut.

### Es fasst das Spiel nicht an

Das Einzige, was es über *Diablo II: Resurrected* wissen will, ist: läuft es
gerade? Nur damit es sich weigern kann, Dateien unter einem laufenden Spiel
wegzuziehen. Es liest oder schreibt keinen Speicher, klinkt sich nirgends ein,
startet und beendet das Spiel nicht. Es arbeitet ausschließlich an Dateien.

### Kann ich dafür gebannt werden?

Ehrliche Antwort in zwei Teilen.

**An Online-Charaktere kommt es gar nicht heran.** Ladder- und andere
Online-Charaktere liegen auf Blizzards Servern. Auf deiner Platte liegt nur ihre
Tastenbelegung, und diese Dateien lässt das Programm in Ruhe. Es arbeitet an den
lokalen Dateien im Spielstand-Ordner: deinen lokalen Charakteren, der Truhe, den
Einstellungen und den Item-Filtern.

**Einen alten Stand zurückspielen ist trotzdem eine Änderung am Spielstand.** Was
Blizzard davon hält, kann dir niemand versprechen. Wer online spielt und an seinem
Konto hängt, sollte im Kopf behalten: Dieses Werkzeug ist für die lokalen
Charaktere gedacht, und die Benutzung ist deine Entscheidung.

### Warum wird mein Virenscanner nervös?

Weil es ein PowerShell-Skript ist, das Dateien kopiert — dasselbe Muster benutzen
auch Schadprogramme. Harmlos aussehen *und* die Arbeit tun geht nicht beides.

Was besser hilft als ein Versprechen: **lies es.** Es ist eine einzige Textdatei.
Suche nach `Remove-Item`, dann findest du alle acht Stellen, an denen überhaupt
etwas gelöscht wird. Spielstände schreiben nur `Copy-Item`, `Move-Item` und, für
Sicherungen im ZIP-Format aus Fassungen vor 1.0, `ExtractToFile`.

Eine digitale Signatur hat das Programm nicht, deshalb kann Windows vor einem
unbekannten Herausgeber warnen. Ein Zertifikat kostet jedes Jahr Geld — schwer zu
rechtfertigen für etwas, das verschenkt wird.

### Warum steht im Starter `-ExecutionPolicy Bypass`?

Windows führt unsignierte PowerShell-Skripte standardmäßig nicht aus. Die Angabe
hebt das **nur für diesen einen Start** auf. Sie ändert keine Einstellung,
schreibt nichts in die Registry und lässt die Richtlinie auf deinem System
unverändert. Nach dem Beenden bleibt nichts davon aktiv.

### Was es auf der Festplatte anrichtet

Aufgeräumt wird **nie** automatisch — absichtlich, damit nichts hinter deinem
Rücken verschwindet. Jede Sicherung ist eine volle Kopie, auch wenn sich nichts geändert
hat: Die eines Charakters ist so groß wie seine Dateien samt Truhe, die des kompletten
Ordners so groß wie alles, was sie mitnimmt. *Alles sichern* zeigt diese Größe an, bevor es
losgeht. Wer das nach jeder Sitzung macht, sammelt einiges an — alte Sicherungen löschst du
selbst, wenn du den Platz brauchst.

In jeder Sicherung steht außerdem in der `_INFO.txt`, aus welchem Ordner sie kam.
Gibst du einen Backup-Ordner weiter, geht dieser Pfad mit, und liegt der
Spielstand-Ordner am üblichen Ort, steht dein Windows-Benutzername darin.

## Wenn etwas klemmt

| Problem | Ursache |
|---|---|
| Es passiert nichts beim Klick | Unten in der Statuszeile steht meistens, was das Programm gemacht hat |
| Keine Charaktere in der Liste | Falscher Spielstand-Ordner — unter *Einstellungen* korrigieren |
| Fenster geht nicht auf | Rechtsklick auf die `.cmd` → *Eigenschaften* → **Zulassen** |
| Wiederhergestellter Stand ist wieder weg | D2R lief noch und hat beim Beenden überschrieben |
| Parken geht nicht | D2R läuft — das Programm blockiert dann bewusst. Spiel beenden, dann klappt es |
| Geparkter Charakter fehlt im Spiel | So soll es sein. Über *Zurückholen* kommt er wieder in die Auswahl |
