$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName PresentationFramework, System.IO.Compression, System.IO.Compression.FileSystem -EA SilentlyContinue

# Ohne STA laesst sich kein WPF-Fenster bauen, und die Pruefung der
# Live-Namenspruefung baut eines. Windows PowerShell 5.1 und PowerShell 7 starten
# auf Windows beide mit STA. Wer aber mit -Mta startet, bekaeme sonst einen kryptischen Fehler
# aus der Tiefe von WPF statt einer Ansage, was fehlt.
if ([System.Threading.Thread]::CurrentThread.GetApartmentState() -ne 'STA') {
    throw 'Dieser Testlauf braucht STA. Bitte mit dem Schalter -Sta starten.'
}

$src = Join-Path $PSScriptRoot 'D2RCharBackupManager.ps1'
$ast = [System.Management.Automation.Language.Parser]::ParseFile($src, [ref]$null, [ref]$null)
foreach ($a in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst]}, $false)) {
  # Die Fensterbeschreibungen stehen ohne script:-Praefix im Programm. Sie werden
  # gebraucht, um die Dialoge wirklich zu bauen - ohne sie anzuzeigen.
  if ($a.Left.Extent.Text -match '^\$script:(ExcludedExtensions|DefaultClassNames|AppName|AppVersion|TextsEn)$' -or
      $a.Left.Extent.Text -eq '$RestoreXaml' -or
      $a.Left.Extent.Text -eq '$SettingsXaml' -or
      $a.Left.Extent.Text -eq '$NameDialogXaml') { Invoke-Expression $a.Extent.Text }
}
foreach ($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]}, $false)) {
  Invoke-Expression $f.Extent.Text
}

# Die D2R-Erkennung wird fuer den Testlauf ersetzt. Die Sandbox arbeitet in
# einem eigenen Ordner und hat mit dem echten Spiel nichts zu tun -
# ohne diesen Ersatz braeche der Testlauf ab, sobald jemand gerade spielt, und
# der Fall "D2R laeuft" waere ueberhaupt nicht pruefbar, weil man ihn nicht auf
# Kommando herstellen kann. Im Programm bleibt der Schutz unangetastet: jede
# Frage, ob D2R laeuft, geht durch genau diese Funktion.
$script:FakeD2RRunning = $false
function Test-D2RRunning { $script:FakeD2RRunning }

# Feste Sandbox neben dem Skript statt eines Wegwerf-Ordners unter TEMP: sie
# bleibt nach dem Lauf stehen, damit man hineinsehen kann, was die Tests gebaut
# haben. Zu Beginn wird sie geleert - die Tests brauchen einen bekannten
# Ausgangszustand, sonst faenden sie Snapshots vom letzten Durchlauf vor.
$root   = Join-Path $PSScriptRoot '_sandbox'
$saves  = Join-Path $root 'saves'
$backup = Join-Path $root 'backup'

# Sicherung gegen ein falsch gesetztes $root: hier wird rekursiv geloescht, und
# das darf ausschliesslich den Ordner "_sandbox" neben diesem Skript treffen.
if ((Split-Path $root -Leaf) -ne '_sandbox' -or (Split-Path $root -Parent) -ne $PSScriptRoot) {
    throw "Sandbox-Pfad sieht falsch aus, es wird nichts geloescht: $root"
}
if (Test-Path -LiteralPath $root) { [System.IO.Directory]::Delete($root, $true) }
New-Item -ItemType Directory -Path $saves, $backup -Force | Out-Null

function New-FakeD2S($Path, $Version, $ClassId, $Level, $Status) {
  $b = New-Object byte[] 128
  [BitConverter]::GetBytes([uint32]2857740885).CopyTo($b, 0)
  [BitConverter]::GetBytes([uint32]$Version).CopyTo($b, 4)
  [BitConverter]::GetBytes([uint32]128).CopyTo($b, 8)
  $base = if ($Version -ge 100) { 0x14 } else { 0x24 }
  $b[$base] = $Status; $b[$base+4] = $ClassId; $b[$base+5] = 0x10; $b[$base+6] = 0x1E; $b[$base+7] = $Level
  [BitConverter]::GetBytes([uint32]1785000000).CopyTo($b, $base+12)
  [System.IO.File]::WriteAllBytes($Path, $b)
}

$stashPath = Join-Path $saves 'ModernSharedStashSoftCoreV2.d2i'
New-FakeD2S (Join-Path $saves 'TestBarb.d2s') 105 4 42 0x20
New-FakeD2S (Join-Path $saves 'TestHC.d2s')    99 6 88 0x24
foreach ($e in '.ctl','.key','.ma0','.map') { [System.IO.File]::WriteAllText((Join-Path $saves "TestBarb$e"), 'x') }
[System.IO.File]::WriteAllText($stashPath, 'stash-soft')
[System.IO.File]::WriteAllText((Join-Path $saves 'TestBarb143022.bak'), 'nicht-teil-des-chars')
# Reste von Online-Charakteren: drei unter fremdem Namen, einer unter dem Namen
# eines lokalen Charakters - der prueft den Filter auch im Charakter-Dateisatz.
[System.IO.File]::WriteAllText((Join-Path $saves 'OnlineHeld123456789.ctlo'), 'online-steuerung')
[System.IO.File]::WriteAllText((Join-Path $saves 'OnlineHeld123456789.keyo'), 'online-belegung')
[System.IO.File]::WriteAllText((Join-Path $saves 'Geloescht99999999.ctlo'), '')
[System.IO.File]::WriteAllText((Join-Path $saves 'TestBarb.ctlo'), 'gleicher-name-aber-online')

$script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; ClassNames = $script:DefaultClassNames }
Import-Index

$pass = 0; $fail = 0
function Check($name, $cond, $detail = '') {
  if ($cond) { $script:pass++; "  [ok]   $name" } else { $script:fail++; "  [FAIL] $name  $detail" }
}

"--- Header-Parsing ---"
$i1 = Get-D2SInfo (Join-Path $saves 'TestBarb.d2s')
$i2 = Get-D2SInfo (Join-Path $saves 'TestHC.d2s')
Check "v105 Klasse=Barbar"    ($i1.ClassName -eq 'Barbar') $i1.ClassName
Check "v105 Level=42"         ($i1.Level -eq 42)           $i1.Level
Check "v105 Softcore"         (-not $i1.Hardcore)
Check "v99  Klasse=Assassine" ($i2.ClassName -eq 'Assassine') $i2.ClassName
Check "v99  Level=88"         ($i2.Level -eq 88)           $i2.Level
Check "v99  Hardcore erkannt" ($i2.Hardcore)
Check "Zeitstempel gelesen"   ($null -ne $i1.LastPlayed)
# A time stamp of all ones means "never played" and must not turn into a date.
# Ein Zeitstempel aus lauter Einsen heisst "nie gespielt" und darf kein Datum ergeben.
$noStamp = [System.IO.File]::ReadAllBytes((Join-Path $saves 'TestBarb.d2s'))
foreach ($offset in 0..3) { $noStamp[0x14 + 12 + $offset] = 0xFF }
[System.IO.File]::WriteAllBytes((Join-Path $root 'nostamp.d2s'), $noStamp)
Check "leerer Zeitstempel ist kein Datum" ($null -eq (Get-D2SInfo (Join-Path $root 'nostamp.d2s')).LastPlayed)

"--- Dateisatz-Erkennung ---"
$files = Get-CharacterFiles 'TestBarb'
Check "5 Dateien erkannt" ($files.Count -eq 5) $files.Count
Check "zeitgestempelte .bak ausgeschlossen" (@($files | Where-Object { $_.Extension -eq '.bak' }).Count -eq 0)
Check "gleichnamige .ctlo ausgeschlossen" (@($files | Where-Object { $_.Extension -eq '.ctlo' }).Count -eq 0)
Check "2 Charaktere gelistet" ((Get-Characters).Count -eq 2)
Check "Online-Reste sind keine Charaktere" (@(Get-Characters | Where-Object { $_.Name -like 'OnlineHeld*' -or $_.Name -like 'Geloescht*' }).Count -eq 0)

"--- Snapshot anlegen ---"
$snap = New-Snapshot -Kind char -CharName 'TestBarb' -Label 'Vor Uber' -Tags @('hardcore','test') -Note 'Notiz'
$ordner = Join-Path $backup $snap.pfad
Check "Snapshot-Ordner existiert" (Test-Path $ordner) $snap.pfad
Check "Stash mitgesichert"     ($snap.includesStash)
Check "Metadaten Level 42"     ($snap.level -eq 42)
Check "Tags gespeichert"       ((@($snap.tags) -contains 'hardcore') -and (@($snap.tags) -contains 'test'))
Check "index.json geschrieben" (Test-Path (Join-Path $backup 'index.json'))

"--- Ablage im Explorer nachvollziehbar? ---"
Check "liegt unter Charaktere\TestBarb" ($snap.pfad -like 'Charaktere\TestBarb\*') $snap.pfad
Check "Ordnername nennt Level und Klasse" ((Split-Path -Leaf $ordner) -match 'Lvl42 Barbar') (Split-Path -Leaf $ordner)
Check "Ordnername beginnt mit Datum" ((Split-Path -Leaf $ordner) -match '^\d{4}-\d{2}-\d{2}_\d{6}')
$dateien = @(Get-ChildItem $ordner -File | ForEach-Object { $_.Name })
Check "5 Charakterdateien + _INFO.txt" ($dateien.Count -eq 6) ($dateien -join ' ')
Check "_INFO.txt vorhanden" ($dateien -contains '_INFO.txt')
Check "Spielstanddatei direkt greifbar" ($dateien -contains 'TestBarb.d2s')
Check "SharedStash als Unterordner" (Test-Path (Join-Path $ordner 'SharedStash\ModernSharedStashSoftCoreV2.d2i'))
Check "_LIESMICH.txt im Backup-Ordner" (Test-Path (Join-Path $backup '_LIESMICH.txt'))
$info = Get-Content (Join-Path $ordner '_INFO.txt') -Raw
Check "_INFO nennt Charakter und Label" ($info -match 'TestBarb' -and $info -match 'Vor Uber')
Check "_INFO enthaelt Handanleitung" ($info -match 'VON HAND WIEDERHERSTELLEN')
Check "unkomprimiert abgelegt" (((Get-Item (Join-Path $ordner 'TestBarb.d2s')).Length) -eq ((Get-Item (Join-Path $saves 'TestBarb.d2s')).Length))

"--- Wiederherstellen unter anderem Namen ---"
[System.IO.File]::WriteAllText($stashPath, 'STASH-VERAENDERT')
$restored = Restore-Snapshot -Snapshot $snap -TargetName 'NeuerBarb' -SkipSafetyBackup
Check "5 Dateien zurueckgeschrieben" ($restored.Count -eq 5) $restored.Count
Check "NeuerBarb.d2s angelegt" (Test-Path (Join-Path $saves 'NeuerBarb.d2s'))
Check "NeuerBarb.ma0 angelegt" (Test-Path (Join-Path $saves 'NeuerBarb.ma0'))
Check "Original bleibt bestehen" (Test-Path (Join-Path $saves 'TestBarb.d2s'))
$ni = Get-D2SInfo (Join-Path $saves 'NeuerBarb.d2s')
Check "Kopie intakt (Barbar Lvl 42)" ($ni.Valid -and $ni.ClassName -eq 'Barbar' -and $ni.Level -eq 42)
Check "Stash NICHT angefasst" ([System.IO.File]::ReadAllText($stashPath) -eq 'STASH-VERAENDERT')

"--- Wiederherstellen MIT Stash ---"
$null = Restore-Snapshot -Snapshot $snap -TargetName 'TestBarb' -RestoreStash -SkipSafetyBackup
Check "Stash jetzt zurueckgesetzt" ([System.IO.File]::ReadAllText($stashPath) -eq 'stash-soft')

"--- Automatische Sicherheitskopie ---"
$before = $script:Index.snapshots.Count
$null = Restore-Snapshot -Snapshot $snap -TargetName 'TestBarb'
Check "Sicherheitskopie angelegt" ($script:Index.snapshots.Count -eq $before + 1) $script:Index.snapshots.Count
Check "als Auto markiert" (@($script:Index.snapshots)[-1].automatic)

"--- Gesamtstand ---"
$alleImOrdner = @(Get-ChildItem $saves -File)
$expected = @($alleImOrdner | Where-Object { $script:ExcludedExtensions -notcontains $_.Extension.ToLowerInvariant() }).Count
$full = New-Snapshot -Kind full -Label 'Alles'
Check "enthaelt alle nicht ausgeschlossenen Dateien ($expected)" ($full.fileCount -eq $expected) $full.fileCount
Check "Ordner enthielt ueberhaupt Ausschlussware" (@($alleImOrdner).Count -gt $expected) "$(@($alleImOrdner).Count) vs $expected"
$vollOrdner = Join-Path $backup $full.pfad
Check "keine .ctlo in der Komplettsicherung" (@(Get-ChildItem $vollOrdner -File -Filter '*.ctlo').Count -eq 0)
Check "keine .keyo in der Komplettsicherung" (@(Get-ChildItem $vollOrdner -File -Filter '*.keyo').Count -eq 0)
$vollInfo = Get-Content (Join-Path $vollOrdner '_INFO.txt') -Raw
Check "_INFO nennt die Online-Ausnahme" ($vollInfo -match 'Online-Charaktere sind nicht dabei')

"--- Namenspruefung ---"
# Regel laut Arreat Summit: 2-15 Zeichen, nur A-Z, hoechstens ein "_" oder "-"
# und das nicht am Rand. Die Grenzfaelle unten pruefen beide Seiten der Regel.
Check "'Ab' gueltig"              ((Test-D2RName 'Ab') -eq '')
Check "'Neuer_Barb' gueltig"      ((Test-D2RName 'Neuer_Barb') -eq '')
Check "'Test_Paladin' gueltig"    ((Test-D2RName 'Test_Paladin') -eq '')
Check "'TEST-ONE' gueltig"        ((Test-D2RName 'TEST-ONE') -eq '')
Check "'myTest-One' gueltig"      ((Test-D2RName 'myTest-One') -eq '')
Check "15 Zeichen gueltig"        ((Test-D2RName 'Abcdefghijklmno') -eq '')
Check "'1Barb' abgelehnt"         ((Test-D2RName '1Barb') -ne '')
Check "'A' abgelehnt"             ((Test-D2RName 'A') -ne '')
Check "'a_b-c' abgelehnt"         ((Test-D2RName 'a_b-c') -ne '')
Check "16 Zeichen abgelehnt"      ((Test-D2RName 'Abcdefghijklmnop') -ne '')
# Ziffern und ein Trennzeichen am Rand nimmt D2R nicht an.
Check "'MyBarb2' abgelehnt"       ((Test-D2RName 'MyBarb2') -ne '')
Check "'Sorc99' abgelehnt"        ((Test-D2RName 'Sorc99') -ne '')
Check "'MyBarb-' abgelehnt"       ((Test-D2RName 'MyBarb-') -ne '')
Check "'-MyBarb' abgelehnt"       ((Test-D2RName '-MyBarb') -ne '')
Check "'Neuer Barb' abgelehnt"    ((Test-D2RName 'Neuer Barb') -ne '')

"--- Live-Namenspruefung im Dialog ---"
# Der Wiederherstellen-Dialog wird gebaut, aber nicht angezeigt. Dann wird ins
# Namensfeld "getippt" und geprueft, ob Feld und Knopf richtig reagieren - das
# ist der Teil, den man sonst nur von Hand durch Klicken pruefen koennte.
$dlgT = ConvertFrom-Xaml $RestoreXaml
$boxT = $dlgT.FindName('TxtName')
$errT = $dlgT.FindName('TxtNameError')
$okT  = $dlgT.FindName('BtnOk')
$normalBrushT = $boxT.BorderBrush

Register-NameCheck -Box $boxT -ErrBox $errT -Ok $okT

$boxT.Text = 'GuterName'
Check "gueltig: Knopf frei"       ($okT.IsEnabled)
Check "gueltig: kein Fehlertext"  ($errT.Visibility -eq 'Collapsed')

$boxT.Text = 'MyBarb2'
Check "Ziffer: Knopf gesperrt"    (-not $okT.IsEnabled)
Check "Ziffer: Fehler sichtbar"   ($errT.Visibility -eq 'Visible')
Check "Ziffer: Feld rot"          ($boxT.BorderBrush -eq [System.Windows.Media.Brushes]::Firebrick)

$boxT.Text = 'MyBarb-'
Check "Trenner am Ende gesperrt"  (-not $okT.IsEnabled)

$boxT.Text = 'WiederGut'
Check "Erholung: Knopf frei"      ($okT.IsEnabled)
Check "Erholung: Rahmen zurueck"  ($boxT.BorderBrush -eq $normalBrushT)
Check "Erholung: Fehler weg"      ($errT.Visibility -eq 'Collapsed')

# Zusatzpruefung des Aufrufers: warnt nur (orange), sperrt aber nicht - so
# verhaelt sich die Namenskollision im Wiederherstellen-Dialog.
$dlgW = ConvertFrom-Xaml $RestoreXaml
$boxW = $dlgW.FindName('TxtName'); $errW = $dlgW.FindName('TxtNameError'); $okW = $dlgW.FindName('BtnOk')
Register-NameCheck -Box $boxW -ErrBox $errW -Ok $okW -ExtraBlocks $false -Extra { param($n) if ($n -eq 'Belegt') { 'schon da' } else { '' } }
$boxW.Text = 'Belegt'
Check "Warnung: Knopf bleibt frei" ($okW.IsEnabled)
Check "Warnung: Text sichtbar"     ($errW.Text -eq 'schon da')
Check "Warnung: Feld orange"       ($boxW.BorderBrush -eq [System.Windows.Media.Brushes]::DarkOrange)

# Dieselbe Zusatzpruefung, aber sperrend, wie beim Umbenennen.
$dlgB = ConvertFrom-Xaml $RestoreXaml
$boxB = $dlgB.FindName('TxtName'); $errB = $dlgB.FindName('TxtNameError'); $okB = $dlgB.FindName('BtnOk')
Register-NameCheck -Box $boxB -ErrBox $errB -Ok $okB -ExtraBlocks $true -Extra { param($n) if ($n -eq 'Belegt') { 'schon da' } else { '' } }
$boxB.Text = 'Belegt'
Check "sperrende Zusatzpruefung"   (-not $okB.IsEnabled)
$boxB.Text = 'Anders'
Check "danach wieder frei"         ($okB.IsEnabled)

# Der Umbenennen/Duplizieren-Dialog holt seine Bausteine ueber FindName. Ein
# Tippfehler im XAML faellt sonst erst beim Klicken auf - dann steht $null da.
$dlgN = ConvertFrom-Xaml $NameDialogXaml
foreach ($n in 'TxtInfo','TxtName','TxtNameError','TxtNameHint','TxtActionHint','BtnOk','BtnCancel') {
  Check "NameDialog kennt $n" ($null -ne $dlgN.FindName($n))
}
# Die Live-Pruefung muss sich auch an dieses Fenster haengen lassen.
Register-NameCheck -Box $dlgN.FindName('TxtName') -ErrBox $dlgN.FindName('TxtNameError') -Ok $dlgN.FindName('BtnOk')
$dlgN.FindName('TxtName').Text = 'Held9'
Check "NameDialog sperrt bei Ziffer" (-not $dlgN.FindName('BtnOk').IsEnabled)

"--- Snapshot loeschen ---"
$zp = Join-Path $backup $full.pfad
Remove-Snapshot $full
Check "Ordner entfernt" (-not (Test-Path $zp))
Check "aus Index entfernt" (@($script:Index.snapshots | Where-Object { $_.id -eq $full.id }).Count -eq 0)

"--- Letzte Sicherung eines Charakters loeschen ---"
$einzel = New-Snapshot -Kind char -CharName 'TestHC'
$charOrdner = Split-Path -Parent (Join-Path $backup $einzel.pfad)
Check "Charakterordner angelegt" (Test-Path $charOrdner)
Remove-Snapshot $einzel
Check "leerer Charakterordner mit entfernt" (-not (Test-Path $charOrdner)) $charOrdner
Check "Charaktere-Ordner bleibt bestehen" (Test-Path (Join-Path $backup 'Charaktere'))

"--- Neuladen des Index ---"
Import-Index
Check "Snapshots ueberleben Neustart" ($script:Index.snapshots.Count -gt 0) $script:Index.snapshots.Count
$re = @($script:Index.snapshots | Where-Object { $_.id -eq $snap.id })[0]
Check "Tags nach Neuladen erhalten" ((@($re.tags) -contains 'hardcore') -and (@($re.tags) -contains 'test')) (@($re.tags) -join ',')

"--- Projektnamen ---"
Check "leerer Name abgelehnt"        ((Test-ProjectName '') -ne '')
Check "Schraegstrich abgelehnt"      ((Test-ProjectName 'Alte/Helden') -ne '')
Check "fuehrendes Leerzeichen abgelehnt" ((Test-ProjectName ' Lager') -ne '')
Check "41 Zeichen abgelehnt"         ((Test-ProjectName ('x' * 41)) -ne '')
Check "'Alte Helden' gueltig"        ((Test-ProjectName 'Alte Helden') -eq '')

"--- Parken ---"
$projWurzel  = Join-Path $saves '_Projekte'
$projOrdner  = Join-Path $projWurzel 'Alte Helden'
$stashVor    = [System.IO.File]::ReadAllText($stashPath)
$snapsVor    = @($script:Index.snapshots).Count
$aktivVor    = @(Get-Characters).Count

$p = Move-CharacterToProject -CharName 'TestBarb' -Project 'Alte Helden'
Check "5 Dateien verschoben"            ($p.Files.Count -eq 5) $p.Files.Count
Check "aus dem Spielstand-Ordner weg"   (-not (Test-Path (Join-Path $saves 'TestBarb.d2s')))
Check "im Projektordner angekommen"     (Test-Path (Join-Path $projOrdner 'TestBarb.d2s'))
Check "verschoben statt kopiert"        (@(Get-ChildItem $saves -File | Where-Object { $_.BaseName -eq 'TestBarb' -and $script:ExcludedExtensions -notcontains $_.Extension.ToLowerInvariant() }).Count -eq 0)
Check "gleichnamige .ctlo bleibt liegen" (Test-Path (Join-Path $saves 'TestBarb.ctlo'))
Check "Online-Datei nicht mitgeparkt"   (-not (Test-Path (Join-Path $projOrdner 'TestBarb.ctlo')))
Check "Shared Stash bleibt liegen"      ([System.IO.File]::ReadAllText($stashPath) -eq $stashVor)
Check "Stash nicht mitgewandert"        (-not (Test-Path (Join-Path $projOrdner 'ModernSharedStashSoftCoreV2.d2i')))
Check "Pflicht-Snapshot angelegt"       (@($script:Index.snapshots).Count -eq $snapsVor + 1) @($script:Index.snapshots).Count
Check "Snapshot traegt Tag 'geparkt'"   (@(@($script:Index.snapshots)[-1].tags) -contains 'geparkt')
Check "_INFO.txt im Projektordner"      (Test-Path (Join-Path $projOrdner '_INFO.txt'))
$pinfo = Get-Content (Join-Path $projOrdner '_INFO.txt') -Raw
Check "_INFO warnt vor dem Loeschen"    ($pinfo -match 'keine Sicherungen')
Check "_INFO nennt den Charakter"       ($pinfo -match 'TestBarb')
Check "nicht mehr aktiv gelistet"       (@(Get-Characters | Where-Object { $_.Name -eq 'TestBarb' }).Count -eq 0)
Check "ein aktiver Charakter weniger"   (@(Get-Characters).Count -eq $aktivVor - 1)

$geparkt = @(Get-ParkedCharacters)
$g1 = @($geparkt | Where-Object { $_.Name -eq 'TestBarb' })
Check "als geparkt gelistet"            ($g1.Count -eq 1)
Check "Projekt im Datensatz"            ($g1[0].Project -eq 'Alte Helden') $g1[0].Project
Check "Parked-Kennzeichen gesetzt"      ($g1[0].Parked)
Check "Level bleibt lesbar (42)"        ($g1[0].Level -eq 42) $g1[0].Level
Check "Get-AllCharacters zeigt beide"   (@(Get-AllCharacters).Count -eq (@(Get-Characters).Count + $geparkt.Count))

"--- D2R laeuft: die Sperren greifen ---"
# Das laufende Spiel wird vorgetaeuscht, damit der Fall jederzeit pruefbar ist.
$script:FakeD2RRunning = $true
$snapsD = @($script:Index.snapshots).Count

$kamP = $false
try { $null = Move-CharacterToProject -CharName 'TestHC' -Project 'Verboten' } catch { $kamP = $true }
Check "Parken abgelehnt"                $kamP
Check "TestHC blieb im Spielstand"      (Test-Path (Join-Path $saves 'TestHC.d2s'))
Check "Projektordner nicht angelegt"    (-not (Test-Path (Join-Path $projWurzel 'Verboten')))
Check "kein Snapshot entstanden"        (@($script:Index.snapshots).Count -eq $snapsD)

$kamR = $false
try { $null = Restore-CharacterFromProject -Project 'Alte Helden' -CharName 'TestBarb' } catch { $kamR = $true }
Check "Zurueckholen abgelehnt"          $kamR
Check "geparkte Datei unangetastet"     (Test-Path (Join-Path $projOrdner 'TestBarb.d2s'))

# Sichern muss trotzdem gehen: es liest im Spielstand-Ordner nur und veraendert
# dort nichts.
$snapLauf = New-Snapshot -Kind char -CharName 'TestHC' -Label 'Waehrend D2R laeuft'
Check "Sichern bleibt erlaubt"          ($null -ne $snapLauf)

$script:FakeD2RRunning = $false

"--- Parken: Namenskollision im Projekt ---"
New-FakeD2S (Join-Path $saves 'TestBarb.d2s') 105 4 42 0x20
$snapsVor2 = @($script:Index.snapshots).Count
$kam = $false
try { $null = Move-CharacterToProject -CharName 'TestBarb' -Project 'Alte Helden' } catch { $kam = $true }
Check "zweiter gleicher Name abgelehnt" $kam
Check "Datei blieb im Spielstand-Ordner" (Test-Path (Join-Path $saves 'TestBarb.d2s'))
Check "kein Snapshot bei Abbruch"       (@($script:Index.snapshots).Count -eq $snapsVor2) @($script:Index.snapshots).Count

"--- Namenskollision finden ---"
# Hier liegt 'TestBarb' zweimal: aktiv im Spielstand-Ordner und geparkt in
# 'Alte Helden'. Der aktive Fund hat Vorrang, er ist der naeherliegende.
$kolA = Get-NameKollision 'TestBarb'
Check "aktiver Fund gewinnt"            ($kolA.Kind -eq 'active') $kolA.Kind
Remove-Item (Join-Path $saves 'TestBarb.d2s') -Force
# Jetzt nur noch geparkt - genau der Fall, den eine Pruefung ohne Blick in
# _Projekte uebersehen wuerde.
$kolP = Get-NameKollision 'TestBarb'
Check "geparkter Fund erkannt"          ($kolP.Kind -eq 'parked') $kolP.Kind
Check "Projekt wird mitgeliefert"       ($kolP.Project -eq 'Alte Helden') $kolP.Project
$kolF = Get-NameKollision 'GibtEsNicht'
Check "freier Name ist frei"            ($kolF.Kind -eq '') $kolF.Kind

"--- Zurueckholen ---"
$r = Restore-CharacterFromProject -Project 'Alte Helden' -CharName 'TestBarb'
Check "5 Dateien zurueckgeholt"         ($r.Files.Count -eq 5) $r.Files.Count
Check "wieder im Spielstand-Ordner"     (Test-Path (Join-Path $saves 'TestBarb.d2s'))
Check "aus dem Projektordner weg"       (-not (Test-Path (Join-Path $projOrdner 'TestBarb.d2s')))
Check "leerer Projektordner entfernt"   (-not (Test-Path $projOrdner))
Check "_Projekte-Wurzel mit entfernt"   (-not (Test-Path $projWurzel))
Check "wieder aktiv gelistet"           (@(Get-Characters | Where-Object { $_.Name -eq 'TestBarb' }).Count -eq 1)
$rb = Get-D2SInfo (Join-Path $saves 'TestBarb.d2s')
Check "Datei intakt (Barbar Lvl 42)"    ($rb.Valid -and $rb.ClassName -eq 'Barbar' -and $rb.Level -eq 42)

"--- Zurueckholen unter anderem Namen ---"
$null = Move-CharacterToProject -CharName 'TestHC' -Project 'Testlager'
$r2 = Restore-CharacterFromProject -Project 'Testlager' -CharName 'TestHC' -TargetName 'Umbenannt'
Check "unter neuem Namen zurueck"       (Test-Path (Join-Path $saves 'Umbenannt.d2s'))
Check "alter Name nicht wieder da"      (-not (Test-Path (Join-Path $saves 'TestHC.d2s')))
$ui = Get-D2SInfo (Join-Path $saves 'Umbenannt.d2s')
Check "Kopie intakt (Assassine 88 HC)"  ($ui.Valid -and $ui.Level -eq 88 -and $ui.Hardcore)

"--- Zurueckholen: Name schon vergeben ---"
$null = Move-CharacterToProject -CharName 'TestBarb' -Project 'Lager2'
New-FakeD2S (Join-Path $saves 'TestBarb.d2s') 105 4 1 0x20
$kam2 = $false
try { $null = Restore-CharacterFromProject -Project 'Lager2' -CharName 'TestBarb' } catch { $kam2 = $true }
Check "Kollision abgelehnt"             $kam2
Check "geparkte Datei unangetastet"     (Test-Path (Join-Path $saves '_Projekte\Lager2\TestBarb.d2s'))
Check "vorhandener Charakter unangetastet" ((Get-D2SInfo (Join-Path $saves 'TestBarb.d2s')).Level -eq 1)

"--- Kompletter Ordner sieht geparkte Charaktere nicht ---"
# Festgehalten, damit es nicht unbemerkt kippt: "Alles sichern" nimmt nur
# Dateien aus dem Wurzelverzeichnis, geparkte Charaktere liegen im Unterordner
# und sind deshalb NICHT dabei. Abgesichert sind sie durch den Pflicht-Snapshot,
# den das Parken anlegt.
$full2 = New-Snapshot -Kind full -Label 'Mit geparkten Charakteren'
$fullOrdner = Join-Path $backup $full2.pfad
Check "Projektordner nicht im Vollbackup" (-not (Test-Path (Join-Path $fullOrdner '_Projekte')))
Check "geparkte Datei nicht im Vollbackup" (@(Get-ChildItem $fullOrdner -Recurse -File | Where-Object { $_.Name -eq 'TestBarb.map' }).Count -eq 0)

"--- Umbenennen ---"
# Eigener Ausgangszustand, damit dieser Block nicht davon abhaengt, was die
# Abschnitte davor hinterlassen haben.
New-FakeD2S (Join-Path $saves 'RenameMe.d2s') 105 4 30 0x20
foreach ($e in '.ctl','.key','.ma0') { [System.IO.File]::WriteAllText((Join-Path $saves "RenameMe$e"), 'x') }
# Gleichnamiger Online-Rest: darf beim Umbenennen liegen bleiben.
[System.IO.File]::WriteAllText((Join-Path $saves 'RenameMe.ctlo'), 'online')
$snapsVorU = @($script:Index.snapshots).Count

$u = Rename-Character -CharName 'RenameMe' -NewName 'NeuerHeld'
Check "4 Dateien umbenannt"             ($u.Files.Count -eq 4) $u.Files.Count
Check "neuer Name da"                   (Test-Path (Join-Path $saves 'NeuerHeld.d2s'))
Check "alter Name weg"                  (-not (Test-Path (Join-Path $saves 'RenameMe.d2s')))
Check "Begleitdatei mit umbenannt"      (Test-Path (Join-Path $saves 'NeuerHeld.ma0'))
Check "Online-Rest blieb liegen"        (Test-Path (Join-Path $saves 'RenameMe.ctlo'))
Check "Online-Rest nicht umbenannt"     (-not (Test-Path (Join-Path $saves 'NeuerHeld.ctlo')))
$ui2 = Get-D2SInfo (Join-Path $saves 'NeuerHeld.d2s')
Check "Datei intakt (Barbar Lvl 30)"    ($ui2.Valid -and $ui2.ClassName -eq 'Barbar' -and $ui2.Level -eq 30)
Check "Pflicht-Snapshot angelegt"       (@($script:Index.snapshots).Count -eq ($snapsVorU + 1))
Check "Snapshot traegt den alten Namen" (@($script:Index.snapshots | Where-Object { $_.char -eq 'RenameMe' }).Count -ge 1)
Check "Snapshot ist als auto markiert"  ($u.Snapshot.automatic -eq $true)
Check "Ergebnis nennt beide Namen"      ($u.OldName -eq 'RenameMe' -and $u.NewName -eq 'NeuerHeld')

"--- Umbenennen: nur die Schreibweise ---"
# Der Windows-Fall: fuer das Dateisystem ist "neuerHeld" derselbe Name. Es darf
# also weder als belegt gelten noch darf dabei eine Datei verloren gehen.
$u2 = Rename-Character -CharName 'NeuerHeld' -NewName 'neuerHeld'
Check "Schreibweise geaendert"          ($u2.NewName -eq 'neuerHeld')
$echt = @(Get-ChildItem $saves -File -Filter '*.d2s' | Where-Object { $_.BaseName -ceq 'neuerHeld' })
Check "Dateiname wirklich klein"        ($echt.Count -eq 1) (@(Get-ChildItem $saves -File -Filter 'neuerHeld.d2s')[0].BaseName)
Check "keine Datei verloren"            (@(Get-ChildItem $saves -File | Where-Object { $_.BaseName -eq 'neuerHeld' }).Count -eq 4)
Check "kein Zwischenname liegen geblieben" (@(Get-ChildItem $saves -File | Where-Object { $_.Name -like '*~tmp*' }).Count -eq 0)
$ui3 = Get-D2SInfo (Join-Path $saves 'neuerHeld.d2s')
Check "Datei weiterhin intakt"          ($ui3.Valid -and $ui3.Level -eq 30)

"--- Umbenennen: was abgelehnt wird ---"
$snapsVorA = @($script:Index.snapshots).Count
function Umbenennen-Scheitert($alt, $neu) {
  try { $null = Rename-Character -CharName $alt -NewName $neu; return $false } catch { return $true }
}
New-FakeD2S (Join-Path $saves 'Zweiter.d2s') 105 1 5 0x20

Check "ungueltiger Name abgelehnt"      (Umbenennen-Scheitert 'neuerHeld' 'Held2')
Check "identischer Name abgelehnt"      (Umbenennen-Scheitert 'neuerHeld' 'neuerHeld')
Check "belegter Name abgelehnt"         (Umbenennen-Scheitert 'neuerHeld' 'Zweiter')
Check "unbekannter Charakter abgelehnt" (Umbenennen-Scheitert 'GibtEsNicht' 'Egal')
Check "kein Snapshot bei Ablehnung"     (@($script:Index.snapshots).Count -eq $snapsVorA) @($script:Index.snapshots).Count
Check "Dateien unveraendert"            (Test-Path (Join-Path $saves 'neuerHeld.d2s'))

# Ein geparkter Name muss ebenfalls blockieren, sonst gaebe es ihn zweimal,
# sobald der geparkte Charakter zurueckgeholt wird.
$null = Move-CharacterToProject -CharName 'Zweiter' -Project 'Weggeraeumt'
Check "geparkter Name blockiert"        (Umbenennen-Scheitert 'neuerHeld' 'Zweiter')

$script:FakeD2RRunning = $true
$snapsVorD = @($script:Index.snapshots).Count
Check "bei laufendem D2R abgelehnt"     (Umbenennen-Scheitert 'neuerHeld' 'AndersHerum')
Check "dabei kein Snapshot"             (@($script:Index.snapshots).Count -eq $snapsVorD)
$script:FakeD2RRunning = $false

"--- Duplizieren ---"
$snapsVorC = @($script:Index.snapshots).Count
$stashVorC = [System.IO.File]::ReadAllText($stashPath)

$c = Copy-Character -CharName 'neuerHeld' -NewName 'Zwilling'
Check "Kopie angelegt"                  (Test-Path (Join-Path $saves 'Zwilling.d2s'))
Check "Original bleibt stehen"          (Test-Path (Join-Path $saves 'neuerHeld.d2s'))
Check "4 Dateien geschrieben"           ($c.Files.Count -eq 4) $c.Files.Count
Check "Begleitdatei mitkopiert"         (Test-Path (Join-Path $saves 'Zwilling.ma0'))
$ci = Get-D2SInfo (Join-Path $saves 'Zwilling.d2s')
Check "Kopie intakt (Barbar Lvl 30)"    ($ci.Valid -and $ci.ClassName -eq 'Barbar' -and $ci.Level -eq 30)
Check "Shared Stash nicht mitkopiert"   ([System.IO.File]::ReadAllText($stashPath) -eq $stashVorC)
Check "kein Stash unter neuem Namen"    (-not (Test-Path (Join-Path $saves 'Zwilling.d2i')))
Check "Snapshot angelegt"               (@($script:Index.snapshots).Count -eq ($snapsVorC + 1)) @($script:Index.snapshots).Count
Check "Snapshot traegt den Quellnamen"  ($c.Snapshot.char -eq 'neuerHeld') $c.Snapshot.char
Check "Ergebnis nennt Quelle und Kopie" ($c.Source -eq 'neuerHeld' -and $c.Copy -eq 'Zwilling')
# Die Kopie ist ein eigener Charakter, kein Verweis: das Original darf sich
# nicht mitaendern, wenn die Kopie angefasst wird.
New-FakeD2S (Join-Path $saves 'Zwilling.d2s') 105 4 77 0x20
Check "Original unabhaengig von Kopie"  ((Get-D2SInfo (Join-Path $saves 'neuerHeld.d2s')).Level -eq 30)

"--- Duplizieren: was abgelehnt wird ---"
$snapsVorCA = @($script:Index.snapshots).Count
function Duplizieren-Scheitert($alt, $neu) {
  try { $null = Copy-Character -CharName $alt -NewName $neu; return $false } catch { return $true }
}
Check "gleicher Name abgelehnt"         (Duplizieren-Scheitert 'neuerHeld' 'neuerHeld')
# Der gefaehrliche Fall: fuer Windows ist das dieselbe Datei, die Kopie wuerde
# das Original ueberschreiben. Beim Umbenennen ist genau das erlaubt.
Check "nur andere Schreibweise abgelehnt" (Duplizieren-Scheitert 'neuerHeld' 'NEUERHELD')
Check "Original noch da"                ((Get-D2SInfo (Join-Path $saves 'neuerHeld.d2s')).Level -eq 30)
Check "belegter Name abgelehnt"         (Duplizieren-Scheitert 'neuerHeld' 'Zwilling')
Check "ungueltiger Name abgelehnt"      (Duplizieren-Scheitert 'neuerHeld' 'Held9')
Check "geparkter Name abgelehnt"        (Duplizieren-Scheitert 'neuerHeld' 'Zweiter')
Check "unbekannte Quelle abgelehnt"     (Duplizieren-Scheitert 'GibtEsNicht' 'Egal')
Check "kein Snapshot bei Ablehnung"     (@($script:Index.snapshots).Count -eq $snapsVorCA) @($script:Index.snapshots).Count

$script:FakeD2RRunning = $true
Check "bei laufendem D2R abgelehnt"     (Duplizieren-Scheitert 'neuerHeld' 'SpaeterMal')
Check "dabei nichts angelegt"           (-not (Test-Path (Join-Path $saves 'SpaeterMal.d2s')))
$script:FakeD2RRunning = $false

"--- Loeschen: ab in den Papierkorb ---"
New-FakeD2S (Join-Path $saves 'Opferlamm.d2s') 105 3 55 0x20
foreach ($e in '.ctl','.key','.ma0') { [System.IO.File]::WriteAllText((Join-Path $saves "Opferlamm$e"), 'x') }
[System.IO.File]::WriteAllText((Join-Path $saves 'Opferlamm.ctlo'), 'online')
$snapsVorL = @($script:Index.snapshots).Count
$stashVorL = [System.IO.File]::ReadAllText($stashPath)

$l = Remove-CharacterToTrash -CharName 'Opferlamm'
Check "aus dem Spielstand-Ordner weg"   (-not (Test-Path (Join-Path $saves 'Opferlamm.d2s')))
Check "Begleitdatei mit weg"            (-not (Test-Path (Join-Path $saves 'Opferlamm.ma0')))
Check "4 Dateien entfernt"              ($l.Files.Count -eq 4) $l.Files.Count
Check "Online-Rest blieb liegen"        (Test-Path (Join-Path $saves 'Opferlamm.ctlo'))
Check "Shared Stash unangetastet"       ([System.IO.File]::ReadAllText($stashPath) -eq $stashVorL)

$trashOrdner = Join-Path $backup $l.Trash.pfad
Check "Papierkorb-Ordner angelegt"      (Test-Path $trashOrdner)
Check "liegt unter _Papierkorb"         ($l.Trash.pfad -like '_Papierkorb*') $l.Trash.pfad
Check "Ordnername nennt Datum und Name" ((Split-Path $trashOrdner -Leaf) -match '^\d{4}-\d{2}-\d{2}_\d{6}_Opferlamm$') (Split-Path $trashOrdner -Leaf)
Check "Dateien liegen im Papierkorb"    (Test-Path (Join-Path $trashOrdner 'Opferlamm.d2s'))
Check "_INFO.txt geschrieben"           (Test-Path (Join-Path $trashOrdner '_INFO.txt'))
$tinfo = Get-Content (Join-Path $trashOrdner '_INFO.txt') -Raw
Check "_INFO nennt das Loeschen"        ($tinfo -match 'Papierkorb')
Check "_INFO nennt die Sicherung"       ($tinfo -match 'Sicherung angelegt')
# The recycle bin never holds a SharedStash folder, an ordinary backup does.
# Im Papierkorb liegt nie ein Ordner SharedStash, in einer normalen Sicherung schon.
$configThen = $script:Config
foreach ($language in 'de','en') {
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = $language }
  Write-SnapshotInfo $l.Trash; Write-SnapshotInfo $l.Snapshot
  $tinfo = Get-Content (Join-Path $trashOrdner '_INFO.txt') -Raw
  $sinfo = Get-Content (Join-Path (Join-Path $backup $l.Snapshot.pfad) '_INFO.txt') -Raw
  Check "_INFO im Papierkorb ohne SharedStash ($language)" ($tinfo -notmatch 'SharedStash' -and $tinfo -match '(?m)^2\. .*\(.*_INFO\.txt\)' -and $tinfo -match '(?m)^3\. ')
  Check "_INFO der Sicherung mit SharedStash ($language)"  ($sinfo -match '(?m)^4\. .*SharedStash')
}
$script:Config = $configThen
Write-SnapshotInfo $l.Trash; Write-SnapshotInfo $l.Snapshot

# Zwei Eintraege: die Sicherung (Kopie) und der Papierkorb-Eintrag (Originale).
Check "zwei Index-Eintraege dazu"       (@($script:Index.snapshots).Count -eq ($snapsVorL + 2)) @($script:Index.snapshots).Count
Check "Papierkorb-Eintrag als trash"    ($l.Trash.kind -eq 'trash')
Check "Eintrag kennt seine Sicherung"   ($l.Trash.snapshotId -eq $l.Snapshot.id)
Check "Sicherung ist eine echte Kopie"  (Test-Path (Join-Path (Join-Path $backup $l.Snapshot.pfad) 'Opferlamm.d2s'))
Check "Level im Eintrag uebernommen"    ($l.Trash.level -eq 55) $l.Trash.level

"--- Geloeschten zurueckholen ---"
# Zuerst unter ABWEICHENDEM Namen: das legt eine Kopie an, der geloeschte
# Charakter soll erkennbar im Papierkorb bleiben.
$zurueck2 = @(Restore-Snapshot -Snapshot $l.Trash -TargetName 'Wiedergaenger' -SkipSafetyBackup)
Check "auch unter neuem Namen"          (Test-Path (Join-Path $saves 'Wiedergaenger.d2s'))
Check "neuer Name intakt"               ((Get-D2SInfo (Join-Path $saves 'Wiedergaenger.d2s')).Level -eq 55)
Check "Eintrag bleibt bei neuem Namen"  (@($script:Index.snapshots | Where-Object { $_.id -eq $l.Trash.id }).Count -eq 1)
Check "Papierkorb-Ordner bleibt"        (Test-Path $trashOrdner)

# Dann unter dem eigenen Namen: der Papierkorb-Eintrag hat seinen Zweck erfuellt
# und wird mit weggeraeumt. Sonst staende derselbe Charakter aktiv in der einen
# und als "Geloescht" in der anderen Liste.
$zurueck = @(Restore-Snapshot -Snapshot $l.Trash -SkipSafetyBackup)
Check "wieder im Spielstand-Ordner"     (Test-Path (Join-Path $saves 'Opferlamm.d2s'))
Check "alle 4 Dateien zurueck"          ($zurueck.Count -eq 4) $zurueck.Count
$li = Get-D2SInfo (Join-Path $saves 'Opferlamm.d2s')
Check "Datei intakt (Paladin Lvl 55)"   ($li.Valid -and $li.ClassName -eq 'Paladin' -and $li.Level -eq 55)
Check "Papierkorb-Eintrag ist weg"      (@($script:Index.snapshots | Where-Object { $_.id -eq $l.Trash.id }).Count -eq 0)
Check "Papierkorb-Ordner geraeumt"      (-not (Test-Path $trashOrdner))
# Der eigentliche Punkt: der Rueckweg wurde benutzt, nicht weggeworfen. Die
# Sicherung von vor dem Loeschen muss unangetastet bleiben.
Check "Sicherung bleibt bestehen"       (Test-Path (Join-Path (Join-Path $backup $l.Snapshot.pfad) 'Opferlamm.d2s'))

"--- Loeschen: was abgelehnt wird ---"
$snapsVorLA = @($script:Index.snapshots).Count
function Loeschen-Scheitert($name) {
  try { $null = Remove-CharacterToTrash -CharName $name; return $false } catch { return $true }
}
Check "unbekannter Charakter abgelehnt" (Loeschen-Scheitert 'GibtEsNicht')

$script:FakeD2RRunning = $true
Check "bei laufendem D2R abgelehnt"     (Loeschen-Scheitert 'Wiedergaenger')
Check "Charakter noch da"               (Test-Path (Join-Path $saves 'Wiedergaenger.d2s'))
$script:FakeD2RRunning = $false

# Ohne erreichbaren Backup-Ordner gaebe es weder Sicherung noch Papierkorb.
# Dann wird gar nicht erst angefangen, statt auf halbem Weg zu scheitern.
$backupEcht = $script:Config.BackupPath
$script:Config.BackupPath = Join-Path $root 'gibt-es-nicht'
Check "ohne Backup-Ordner abgelehnt"    (Loeschen-Scheitert 'Wiedergaenger')
$script:Config.BackupPath = $backupEcht
Check "Charakter unversehrt"            (Test-Path (Join-Path $saves 'Wiedergaenger.d2s'))
Check "kein Snapshot bei Ablehnung"     (@($script:Index.snapshots).Count -eq $snapsVorLA) @($script:Index.snapshots).Count

"--- Papierkorb ueber die Liste leeren ---"
# Es gibt keinen eigenen "Leeren"-Knopf: man filtert die Liste auf
# Papierkorb, markiert alles und loescht. Genau dieser Weg wird hier geprueft -
# also Remove-Snapshot auf jedem trash-Eintrag. Zwei Eintraege, damit auch das
# Leeren mehrerer auf einmal drin ist.
$t1 = Remove-CharacterToTrash -CharName 'Wiedergaenger'
$t2 = Remove-CharacterToTrash -CharName 'Opferlamm'
$imKorb = @($script:Index.snapshots | Where-Object { $_.kind -eq 'trash' })
Check "zwei Eintraege im Papierkorb"    ($imKorb.Count -eq 2) $imKorb.Count

$sicherungen = @($script:Index.snapshots | Where-Object { $_.kind -eq 'char' }).Count
foreach ($e in $imKorb) { Remove-Snapshot $e }
Check "beide Ordner verschwunden"       (-not (Test-Path (Join-Path $backup $t1.Trash.pfad)) -and
                                         -not (Test-Path (Join-Path $backup $t2.Trash.pfad)))
Check "_Papierkorb-Wurzel mit weg"      (-not (Test-Path (Join-Path $backup '_Papierkorb')))
Check "keine trash-Eintraege mehr"      (@($script:Index.snapshots | Where-Object { $_.kind -eq 'trash' }).Count -eq 0)
# Der eigentliche Punkt: endgueltig ist nur der schnelle Rueckweg, nicht der
# Charakter. Die Sicherungen von vor dem Loeschen muessen liegen bleiben.
Check "Sicherungen bleiben bestehen"    (@($script:Index.snapshots | Where-Object { $_.kind -eq 'char' }).Count -eq $sicherungen)
Check "Sicherung noch auf der Platte"   (Test-Path (Join-Path (Join-Path $backup $l.Snapshot.pfad) 'Opferlamm.d2s'))

"--- Wiederherstellen-Dialog: Papierkorb und Sicherung ---"
# Drives the real dialog without showing it: instead of opening, it gets a name
# typed in and OK pressed. Message boxes are recorded and answered here.
# Bedient den echten Dialog, ohne ihn anzuzeigen: statt aufzugehen, bekommt er
# einen Namen eingetippt und OK gedrueckt. Rueckfragen werden hier mitgeschrieben
# und beantwortet.
$dialogAst = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Show-RestoreDialog'}, $false))[0]
$dialogCode = $dialogAst.Extent.Text.
    Replace('function Show-RestoreDialog', 'function Invoke-RestoreDialogForTest').
    Replace('$dlg.ShowDialog()', '(Submit-DialogForTest $dlg)').
    Replace('$dlg.DialogResult = $true', '$dlg.Resources[''accepted''] = $true').
    Replace('[System.Windows.MessageBox]::Show(', 'Add-QuestionForTest (')
Invoke-Expression $dialogCode

$script:TypedName = ''; $script:Answer = 'Yes'; $script:Questions = @()
function Add-QuestionForTest($Arguments) { $script:Questions += [string]$Arguments[1]; $script:Answer }
function Submit-DialogForTest($Dialog) {
  $script:LastDialog = $Dialog
  if ($script:TypedName) { $Dialog.FindName('TxtName').Text = $script:TypedName }
  $button = $Dialog.FindName('BtnOk')
  if (-not $button.IsEnabled) { return $false }
  $button.RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
  [bool]$Dialog.Resources['accepted']
}
function Use-RestoreDialog($Record, $Name, $Answer = 'Yes') {
  $script:TypedName = $Name; $script:Answer = $Answer; $script:Questions = @()
  Invoke-RestoreDialogForTest $Record
}

New-FakeD2S (Join-Path $saves 'Nachbar.d2s') 105 5 20 0x20
New-FakeD2S (Join-Path $saves 'Korbheld.d2s') 105 3 61 0x20
[System.IO.File]::WriteAllText((Join-Path $saves 'Korbheld.map'), 'x')
$binned = Remove-CharacterToTrash -CharName 'Korbheld'

$opt = Use-RestoreDialog $binned.Trash 'Neuling'
Check "Papierkorb: neuer Name kommt an"   ($opt.TargetName -eq 'Neuling') "'$($opt.TargetName)'"
Check "Papierkorb: freier Name ohne Rueckfrage" ($script:Questions.Count -eq 0) ($script:Questions -join ', ')
$null = Restore-Snapshot -Snapshot $binned.Trash -TargetName $opt.TargetName
Check "unter neuem Namen zurueck"         (Test-Path (Join-Path $saves 'Neuling.d2s'))
Check "nicht unter dem alten Namen"       (-not (Test-Path (Join-Path $saves 'Korbheld.d2s')))
Check "Papierkorb-Eintrag bleibt stehen"  (@($script:Index.snapshots | Where-Object { $_.id -eq $binned.Trash.id }).Count -eq 1)

# A new character now carries the old name.
# Inzwischen traegt ein neuer Charakter den alten Namen.
New-FakeD2S (Join-Path $saves 'Korbheld.d2s') 105 4 7 0x20
$opt = Use-RestoreDialog $binned.Trash 'Korbheld' 'No'
Check "alter Name belegt: Rueckfrage"     (@($script:Questions) -contains 'Name bereits vergeben') ($script:Questions -join ', ')
Check "Nein bricht ab"                    ($null -eq $opt)
$opt = Use-RestoreDialog $binned.Trash 'Korbheld' 'Yes'
Check "Ja uebernimmt den alten Namen"     ($opt.TargetName -eq 'Korbheld') "'$($opt.TargetName)'"
$opt = Use-RestoreDialog $binned.Trash 'Nachbar' 'No'
Check "neuer Name belegt: Rueckfrage"     (@($script:Questions) -contains 'Name bereits vergeben') ($script:Questions -join ', ')
Check "ungueltiger Name kommt nicht durch" ($null -eq (Use-RestoreDialog $binned.Trash 'Korb9'))

# An ordinary backup goes back under its old name without a question. Only the name
# of another character asks first.
# Eine gewoehnliche Sicherung kommt ohne Rueckfrage unter ihrem alten Namen zurueck.
# Nur der Name eines anderen Charakters fragt vorher nach.
$opt = Use-RestoreDialog $binned.Snapshot 'Korbheld'
Check "Sicherung: alter Name ohne Rueckfrage" ($opt.TargetName -eq 'Korbheld' -and $script:Questions.Count -eq 0) ($script:Questions -join ', ')
$opt = Use-RestoreDialog $binned.Snapshot 'Nachbar' 'No'
Check "Sicherung: belegter Name fragt nach" (@($script:Questions) -contains 'Name bereits vergeben' -and $null -eq $opt)

# The decision on its own, including an invalid name, which the dialog stops earlier.
# Die Entscheidung fuer sich, samt ungueltigem Namen, den der Dialog schon vorher abfaengt.
$d1 = Get-RestoreDecision -Record $binned.Trash -TypedName ' Frei '
Check "Entscheidung: Leerzeichen am Rand weg" ($d1.TargetName -eq 'Frei' -and -not $d1.AskOverwrite)
$d2 = Get-RestoreDecision -Record $binned.Trash -TypedName 'Held9'
Check "Entscheidung: ungueltiger Name"    ($d2.ErrorText -ne '')
$d3 = Get-RestoreDecision -Record ([pscustomobject]@{ kind = 'full'; char = '' }) -TypedName ''
Check "Entscheidung: kompletter Ordner"   ($d3.TargetName -eq '' -and $d3.ErrorText -eq '' -and -not $d3.AskOverwrite)

# The name a character already has always works, even if D2R would not accept it for a
# new one. Version 1.2 still allowed digits when restoring under a new name.
# Der Name, den ein Charakter schon hat, geht immer, auch wenn D2R ihn fuer einen neuen
# nicht annaehme. Version 1.2 liess beim Zurueckholen unter neuem Namen noch Ziffern zu.
New-FakeD2S (Join-Path $saves 'Held2.d2s') 105 4 7 0x20
$oldName = New-Snapshot -Kind char -CharName 'Held2'
$opt = Use-RestoreDialog $oldName ''
Check "eigener Name geht immer"           ($opt.TargetName -eq 'Held2') "'$($opt.TargetName)'"
Check "anderer Name mit Ziffer geht nicht" ($null -eq (Use-RestoreDialog $oldName 'Held3'))
[System.IO.File]::Delete((Join-Path $saves 'Held2.d2s'))

# The dialog says so if the character of a backup is parked: afterwards its name would
# exist twice.
# Der Dialog sagt es, wenn der Charakter einer Sicherung geparkt ist: Danach gaebe es
# seinen Namen zweimal.
New-FakeD2S (Join-Path $saves 'Dialogheld.d2s') 105 3 40 0x20
$record = New-Snapshot -Kind char -CharName 'Dialogheld'
$null = Use-RestoreDialog $record 'Dialogheld'
Check "Charakter ist da: kein Hinweis"    ($script:LastDialog.FindName('TxtNameError').Text -eq '') $script:LastDialog.FindName('TxtNameError').Text
$null = Move-CharacterToProject -CharName 'Dialogheld' -Project 'Dialoglager'
$opt = Use-RestoreDialog $record 'Dialogheld'
Check "Charakter ist geparkt: Hinweis"    ($script:LastDialog.FindName('TxtNameError').Text -like "*'Dialoglager'*geparkt*") $script:LastDialog.FindName('TxtNameError').Text
Check "Charakter ist geparkt: geht trotzdem" ($opt.TargetName -eq 'Dialogheld')
$null = Restore-CharacterFromProject -Project 'Dialoglager' -CharName 'Dialogheld'

# A whole-folder backup always brings the stash back, so its checkbox must say so.
# Ein kompletter Ordner bringt die Truhe immer mit zurueck, das Haekchen muss es sagen.
$opt = Use-RestoreDialog $full ''
$box = $script:LastDialog.FindName('ChkStash')
Check "kompletter Ordner: Truhe ist angehakt" ($box.IsChecked -eq $true -and -not $box.IsEnabled)
Check "kompletter Ordner: Hinweis steht da" ($script:LastDialog.FindName('TxtStashHint').Text -like '*immer*') $script:LastDialog.FindName('TxtStashHint').Text
Check "kompletter Ordner: kein Zielname"  ($null -ne $opt -and $opt.TargetName -eq '' -and -not $opt.RestoreStash)

"--- Ansicht zuruecksetzen ---"
$script:ScriptDir = $root
# Presses the button in the real settings dialog, again without showing it.
# Drueckt den Knopf im echten Einstellungsfenster, wieder ohne es anzuzeigen.
$settingsAst = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Show-SettingsDialog'}, $false))[0]
$settingsCode = $settingsAst.Extent.Text.
    Replace('function Show-SettingsDialog', 'function Invoke-SettingsDialogForTest').
    Replace('$dlg.ShowDialog()', '(Submit-ResetForTest $dlg)').
    Replace('$dlg.DialogResult = $false', '').
    Replace('$win.Close()', '').
    Replace('[System.Windows.MessageBox]::Show(', 'Add-QuestionForTest (')
Invoke-Expression $settingsCode
function Submit-ResetForTest($Dialog) {
  $Dialog.FindName('BtnResetView').RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
  $false
}
$configBefore = $script:Config
$script:ConfigPath = Join-Path $root 'config.json'
$script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = 'de'; View = @{ HidePark = $true }; SortChars = @{ Property = 'Name' }; SortSnaps = $null }

$script:SkipViewSave = $false; $script:RestartRequested = $false; $script:Answer = 'No'
$null = Invoke-SettingsDialogForTest
Check "Nein laesst alles, wie es ist"     ($null -ne $script:Config.View -and -not $script:RestartRequested)
$script:Answer = 'Yes'
$null = Invoke-SettingsDialogForTest
Check "Ansicht ist geloescht"             ($null -eq $script:Config.View -and $null -eq $script:Config.SortChars)
Check "alte Ansicht wird nicht wieder gespeichert" ($script:SkipViewSave -eq $true)
Check "Fenster startet neu"               ($script:RestartRequested -eq $true)

# A handler made with GetNewClosure inside a function has its own $script: scope.
# Assignments there are lost, so no handler may contain one.
# Ein Klickblock mit GetNewClosure in einer Funktion hat einen eigenen
# $script:-Bereich. Zuweisungen dort gehen verloren, also darf keiner eine haben.
$lost = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and "$($n.Member)" -eq 'GetNewClosure'}, $true) | ForEach-Object {
    $_.Expression.FindAll({param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -match '^\$script:\w+$'}, $true) } | ForEach-Object { "Zeile $($_.Extent.StartLineNumber)" })
Check "kein Klickblock setzt Werte ins Leere" ($lost.Count -eq 0) ($lost -join ', ')

$script:Config = $configBefore

"--- Programmordner verschieben ---"
# Builds a program folder with a backup in it, moves the folder and reads the
# configuration again, as the next start does.
# Baut einen Programmordner mit einer Sicherung darin, verschiebt den Ordner und liest
# die Konfiguration neu, wie der naechste Start.
$placeBefore = @{ ScriptDir = $script:ScriptDir; ConfigPath = $script:ConfigPath; Index = $script:Index }
function Set-ProgramFolderForTest([string]$Folder) {
  $null = New-Item -ItemType Directory -Force -Path $Folder
  $script:ScriptDir  = $Folder
  $script:ConfigPath = Join-Path $Folder 'config.json'
}
function Read-BackupPathForTest([string]$Folder, [string]$Saved) {
  Set-ProgramFolderForTest $Folder
  @{ SavePath = $saves; BackupPath = $Saved; Language = 'de' } | ConvertTo-Json | Set-Content -LiteralPath $script:ConfigPath -Encoding UTF8
  (Import-Config).BackupPath
}
$oldHome = Join-Path $root 'program-old'
$newHome = Join-Path $root 'program-new'
New-FakeD2S (Join-Path $saves 'Umzugheld.d2s') 105 1 20 0x20
Set-ProgramFolderForTest $oldHome
$script:Config = New-DefaultConfig
$script:Config.SavePath = $saves
$script:Config.Language = 'en'
Import-Index
$snap = New-Snapshot -Kind char -CharName 'Umzugheld'
Export-Config
[System.IO.Directory]::Move($oldHome, $newHome)
Set-ProgramFolderForTest $newHome
$script:Config = Import-Config
Import-Index
Check "umgezogen: Sicherung steht in der Liste"  (@($script:Index.snapshots | Where-Object { $_.id -eq $snap.id }).Count -eq 1) $script:Config.BackupPath
$null = New-Snapshot -Kind char -CharName 'Umzugheld'
Check "umgezogen: naechste liegt am neuen Ort"   (@(Get-ChildItem -LiteralPath (Join-Path $newHome 'Backups\Charaktere\Umzugheld') -Directory).Count -eq 2)
Check "umgezogen: alter Ort bleibt leer"         (-not (Test-Path -LiteralPath $oldHome))
Check "umgezogen: der Rest der Einstellungen gilt" ($script:Config.Language -eq 'en' -and $script:Config.SavePath -eq $saves)

# The stored folder still counts as long as it exists, and also if there is nothing
# better next to the program.
# Der gespeicherte Ordner gilt weiter, solange es ihn gibt, und auch dann, wenn neben
# dem Programm nichts Besseres liegt.
$gone = Join-Path $root 'gone\Backups'
Check "gespeicherter Ordner existiert: bleibt"   ((Read-BackupPathForTest $newHome $backup) -eq $backup)
Check "Ordner fehlt, daneben nichts: bleibt"     ((Read-BackupPathForTest (Join-Path $root 'program-empty') $gone) -eq $gone)
$null = New-Item -ItemType Directory -Force -Path (Join-Path $root 'program-empty\Backups')
Check "Ordner fehlt, daneben ohne Liste: bleibt" ((Read-BackupPathForTest (Join-Path $root 'program-empty') $gone) -eq $gone)
$drive = 'ZYXWVUTSRQPONMLKJIHGFED'.ToCharArray() | Where-Object { -not (Test-Path -LiteralPath "${_}:\") } | Select-Object -First 1
Check "Laufwerk fehlt: Ordner neben dem Programm" ((Read-BackupPathForTest $newHome "${drive}:\Backups") -eq (Join-Path $newHome 'Backups'))

# A drive that is not connected right now: the program uses the folder next to it, says
# so at the start and does not forget the setting when it saves the configuration.
# Ein Laufwerk, das gerade nicht angeschlossen ist: Das Programm nimmt den Ordner neben
# sich, sagt das beim Start und vergisst die Einstellung beim Speichern nicht.
function Read-StoredPathForTest { (Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json).BackupPath }
$offline = "${drive}:\D2R-Sicherungen"
Check "Laufwerk fehlt: vorerst der Ordner daneben" ((Read-BackupPathForTest $newHome $offline) -eq (Join-Path $newHome 'Backups'))
$script:Config = Import-Config
Export-Config
Check "Laufwerk fehlt: Einstellung bleibt"       ((Read-StoredPathForTest) -eq $offline) (Read-StoredPathForTest)
# The same for a folder that happens to be called like the default one.
# Dasselbe bei einem Ordner, der zufaellig so heisst wie der Standardordner.
$null = Read-BackupPathForTest $newHome "${drive}:\Backups"
$script:Config = Import-Config
Export-Config
Check "Laufwerk fehlt, Ordner heisst Backups: bleibt" ((Read-StoredPathForTest) -eq "${drive}:\Backups") (Read-StoredPathForTest)
# A program folder on a USB stick that gets another drive letter: the backups next to the
# program are the ones it used before, so there is nothing missing and nothing to say.
# Ein Programmordner auf einem USB-Stick, der einen anderen Laufwerksbuchstaben bekommt:
# Die Sicherungen neben dem Programm sind die von vorher, es fehlt nichts.
$null = Read-BackupPathForTest $newHome (Join-Path $newHome 'Backups')
$script:Config = Import-Config
Export-Config
$stored = Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json
$stored.BackupPath = "${drive}:\D2R\Backups"
$stored | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $script:ConfigPath -Encoding UTF8
$script:Config = Import-Config
Export-Config
Check "USB-Stick, anderer Buchstabe: Ordner daneben" ($script:Config.BackupPath -eq (Join-Path $newHome 'Backups') -and -not $script:OfflineBackupPath) $script:OfflineBackupPath
Check "USB-Stick, anderer Buchstabe: neuer Pfad gemerkt" ((Read-StoredPathForTest) -eq (Join-Path $newHome 'Backups')) (Read-StoredPathForTest)
$null = Read-BackupPathForTest $newHome $offline
$script:Config = Import-Config

# What the window does right after it has opened.
# Was das Fenster gleich nach dem Oeffnen tut.
$script:Messages = @()
# Without brackets of its own, "text" + $path, $title arrives as one string.
# Ohne eigene Klammern kommt "Text" + $Pfad, $Titel als eine Zeichenkette an.
function Add-MessageForTest($Arguments) { $script:Messages += $(if ($Arguments -is [string]) { $Arguments } else { [string]$Arguments[0] }) }
$renderedAst  = $ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                           $n.Extent.Text.StartsWith('$win.Add_ContentRendered(')}, $true)
$renderedCode = $renderedAst.Arguments[0].Extent.Text.
    Replace('[void][System.Windows.MessageBox]::Show(', '$null = Add-MessageForTest (').
    Replace('Update-All', '')
$afterOpening = Invoke-Expression $renderedCode
$GridChars = [pscustomobject]@{ Items = @() }
foreach ($language in 'de','en') {
  $script:Config.Language = $language
  $script:Messages = @(); & $afterOpening
  $text = $script:Messages -join ' | '
  Check "Laufwerk fehlt: Meldung nennt beide Ordner ($language)" ($script:Messages.Count -eq 1 -and $text.Contains($offline) -and $text.Contains($script:Config.BackupPath)) $text
}

# Pressing Save in the settings accepts the folder shown there.
# Speichern in den Einstellungen uebernimmt den Ordner, der dort steht.
Invoke-Expression ($settingsAst.Extent.Text.
    Replace('function Show-SettingsDialog', 'function Invoke-SettingsSaveForTest').
    Replace('$dlg.ShowDialog()', '(Submit-SettingsForTest $dlg)').
    Replace('$dlg.DialogResult = $true', '$dlg.Resources[''accepted''] = $true').
    Replace('Update-All', ''))
function Submit-SettingsForTest($Dialog) {
  $Dialog.FindName('BtnOk').RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.Primitives.ButtonBase]::ClickEvent)))
  [bool]$Dialog.Resources['accepted']
}
$null = Invoke-SettingsSaveForTest
Check "Einstellungen gespeichert: gezeigter Ordner gilt" ((Read-StoredPathForTest) -eq (Join-Path $newHome 'Backups')) (Read-StoredPathForTest)
$null = Read-BackupPathForTest $newHome $offline
Check "Laufwerk wieder da: eigener Ordner gilt"  ((Read-BackupPathForTest $newHome $backup) -eq $backup)
$script:Config = Import-Config
Export-Config
Check "Laufwerk wieder da: Einstellung stimmt"   ((Read-StoredPathForTest) -eq $backup) (Read-StoredPathForTest)
$script:Messages = @(); & $afterOpening
Check "Laufwerk wieder da: keine Meldung"        (@($script:Messages | Where-Object { $_.Contains($drive + ':') }).Count -eq 0) ($script:Messages -join ' | ')

# The same for the save folder on a drive that is not connected. The usual folder is
# replaced by one in the sandbox, so that the real one is not even read here.
# Dasselbe beim Spielstand-Ordner auf einem Laufwerk, das nicht angeschlossen ist. Der
# uebliche Ordner wird durch einen in der Sandbox ersetzt, damit der echte hier nicht
# einmal gelesen wird.
$usualBefore = ${function:Get-DefaultSavePath}
$usual = Join-Path $root 'saves-usual'
$null  = New-Item -ItemType Directory -Force -Path $usual
function Get-DefaultSavePath { $usual }
function Read-ConfigForTest([string]$SavedSave, [string]$SavedBackup) {
  Set-ProgramFolderForTest $newHome
  @{ SavePath = $SavedSave; BackupPath = $SavedBackup; Language = 'de' } | ConvertTo-Json | Set-Content -LiteralPath $script:ConfigPath -Encoding UTF8
  $script:Config = Import-Config
}
function Read-StoredForTest { Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json }
$offlineSave = "${drive}:\Spielstaende"
$beside      = Join-Path $newHome 'Backups'
foreach ($case in @{ Name = 'Spielstand-Laufwerk fehlt'; Backup = $backup; Paths = @($offlineSave, $usual); Not = @($offline, $beside) },
                  @{ Name = 'beide Laufwerke fehlen'; Backup = $offline; Paths = @($offlineSave, $usual, $offline, $beside); Not = @() }) {
  Read-ConfigForTest $offlineSave $case.Backup
  Check "$($case.Name): vorerst der uebliche Ordner" ($script:Config.SavePath -eq $usual) $script:Config.SavePath
  Export-Config
  $stored = Read-StoredForTest
  Check "$($case.Name): Einstellung bleibt"          ($stored.SavePath -eq $offlineSave -and $stored.BackupPath -eq $case.Backup) "$($stored.SavePath) | $($stored.BackupPath)"
  foreach ($language in 'de','en') {
    $script:Config.Language = $language
    $script:Messages = @(); & $afterOpening
    $text    = $script:Messages -join ' | '
    $missing = @($case.Paths | Where-Object { -not $text.Contains($_) })
    $extra   = @($case.Not | Where-Object { $text.Contains($_) })
    Check "$($case.Name): eine Meldung mit allen Ordnern ($language)" ($script:Messages.Count -eq 1 -and $missing.Count -eq 0 -and $extra.Count -eq 0) $text
  }
}
$null   = Invoke-SettingsSaveForTest
$stored = Read-StoredForTest
Check "Einstellungen gespeichert: beide gezeigten Ordner gelten" ($stored.SavePath -eq $usual -and $stored.BackupPath -eq $beside) "$($stored.SavePath) | $($stored.BackupPath)"
Read-ConfigForTest $offlineSave $backup
Read-ConfigForTest $saves $backup
Export-Config
$script:Messages = @(); & $afterOpening
Check "Spielstand-Laufwerk wieder da: keine Meldung" ((Read-StoredForTest).SavePath -eq $saves -and $script:Messages.Count -eq 0) ($script:Messages -join ' | ')
# Drive there, folder gone: the usual folder, as before.
# Laufwerk da, Ordner weg: der uebliche Ordner, wie bisher.
Read-ConfigForTest (Join-Path $root 'saves-gone') $backup
Export-Config
Check "Spielstand-Ordner geloescht: der uebliche gilt" ((Read-StoredForTest).SavePath -eq $usual) (Read-StoredForTest).SavePath

"--- Unlesbare config.json ---"
# Settings that cannot be read are not replaced without a word and without a copy.
# Unlesbare Einstellungen werden nicht wortlos und nicht ohne Kopie ersetzt.
$errorAst = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Show-ConfigError'}, $false))[0]
if ($errorAst) {
  Invoke-Expression ($errorAst.Extent.Text.
      Replace('function Show-ConfigError', 'function Show-ConfigErrorForTest').
      Replace('[void][System.Windows.MessageBox]::Show(', '$null = Add-MessageForTest ('))
} else { function Show-ConfigErrorForTest { } }
$n = 0
foreach ($case in @{ Name = 'beschaedigt'; Text = '{ "SavePath": "C:\\Sp' }, @{ Name = 'fremd'; Text = '{ "name": "my project" }' }, @{ Name = 'leer'; Text = '' }) {
  $n++
  Set-ProgramFolderForTest (Join-Path $root "program-config-$n")
  [System.IO.File]::WriteAllText($script:ConfigPath, $case.Text)
  # As at a real start, the language is not known yet while the file is read.
  # Wie beim echten Start steht die Sprache beim Lesen der Datei noch nicht fest.
  $script:Config = $null
  $script:Config = Import-Config
  foreach ($language in 'de','en') {
    $script:Config.Language = $language
    $script:Messages = @(); Show-ConfigErrorForTest
    $text = $script:Messages -join ' | '
    Check "config $($case.Name): Meldung ($language)"  ($script:Messages.Count -eq 1 -and $text.Contains('config.json')) $text
    $wrong = @($script:TextsEn.GetEnumerator() | ForEach-Object { if ($language -eq 'en') { $_.Key } else { $_.Value } } | Where-Object { @($_ -split ' ').Count -gt 3 -and $text.Contains($_) })
    Check "config $($case.Name): nur eine Sprache ($language)" ($wrong.Count -eq 0) ($wrong -join ' | ')
  }
  Check "config $($case.Name): Standardwerte"        ($script:Config.SavePath -eq $usual -and $script:Config.BackupPath -eq (Join-Path $script:ScriptDir 'Backups'))
  Check "config $($case.Name): Datei bleibt vorerst" ([System.IO.File]::ReadAllText($script:ConfigPath) -ceq $case.Text)
  Export-Config
  Export-Config
  $copies = @(Get-ChildItem -LiteralPath $script:ScriptDir -File -Filter 'config_*.json')
  Check "config $($case.Name): eine Kopie liegt daneben" ($copies.Count -eq 1 -and [System.IO.File]::ReadAllText($copies[0].FullName) -ceq $case.Text) $copies.Count
  $script:Config = Import-Config
  $script:Messages = @(); Show-ConfigErrorForTest
  Check "config $($case.Name): danach lesbar"        ($script:Messages.Count -eq 0 -and (Read-StoredForTest).SavePath -eq $usual)
}
# A first start has no config.json, and a healthy one gets no copy.
# Ein erster Start hat keine config.json, und eine heile bekommt keine Kopie.
Set-ProgramFolderForTest (Join-Path $root 'program-config-first')
foreach ($round in 'erster Start', 'zweiter Start') {
  $script:Config = Import-Config
  $script:Messages = @(); Show-ConfigErrorForTest
  Export-Config
  Check "config, ${round}: keine Meldung, keine Kopie" ($script:Messages.Count -eq 0 -and @(Get-ChildItem -LiteralPath $script:ScriptDir -File).Count -eq 1)
}
# The message comes before the notice, which has to be accepted once more in that case.
# Die Meldung kommt vor dem Hinweis, der dann noch einmal bestaetigt werden muss.
$calls = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.CommandAst] -and $n.GetCommandName() -in 'Show-ConfigError', 'Confirm-Disclaimer'}, $true) | ForEach-Object { $_.GetCommandName() })
Check "config: Meldung kommt vor dem Hinweis" (($calls -join ',') -eq 'Show-ConfigError,Confirm-Disclaimer') ($calls -join ',')
Set-Item function:Get-DefaultSavePath $usualBefore

# A folder of one's own that was deleted must not bring up an old list.
# Ein geloeschter eigener Ordner darf keine alte Liste hervorholen.
$own = Join-Path $root 'gone\Meine-Sicherungen'
Check "eigener Ordner fehlt: bleibt trotzdem"    ((Read-BackupPathForTest $newHome $own) -eq $own)

# Only parked characters, and those hidden from the list: the save folder is right.
# Nur geparkte Charaktere, und die sind ausgeblendet: Der Spielstand-Ordner stimmt.
$parkedOnly = Join-Path $root 'saves-parked'
$null = New-Item -ItemType Directory -Force -Path (Join-Path $parkedOnly '_Projekte\Weg'), (Join-Path $root 'saves-none')
New-FakeD2S (Join-Path $parkedOnly '_Projekte\Weg\Geparkt.d2s') 105 1 20 0x20
$script:Config = [pscustomobject]@{ SavePath = $parkedOnly; BackupPath = $backup; Language = 'de'; ClassNames = $script:DefaultClassNames }
$script:Messages = @(); & $afterOpening
Check "alle geparkt und ausgeblendet: keine Meldung" ($script:Messages.Count -eq 0) ($script:Messages -join ' | ')
$script:Config.SavePath = Join-Path $root 'saves-none'
$script:Messages = @(); & $afterOpening
Check "wirklich keine Charaktere: Meldung"       ($script:Messages.Count -eq 1) ($script:Messages -join ' | ')
Remove-Variable GridChars

$script:ScriptDir = $placeBefore.ScriptDir; $script:ConfigPath = $placeBefore.ConfigPath; $script:Index = $placeBefore.Index
$script:Config = $configBefore
[System.IO.File]::Delete((Join-Path $saves 'Umzugheld.d2s'))

"--- Unlesbare index.json ---"
# A list that cannot be read is replaced by the next backup. A copy of it must be
# there by then. The same goes for an index.json of some other program.
# Eine unlesbare Liste wird von der naechsten Sicherung ersetzt. Bis dahin muss eine Kopie
# davon da sein. Dasselbe gilt fuer eine index.json, die einem anderen Programm gehoert.
$importAst = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst] -and $n.Name -eq 'Import-Index'}, $false))[0]
Invoke-Expression ($importAst.Extent.Text.
    Replace('function Import-Index', 'function Import-IndexForTest').
    Replace('[void][System.Windows.MessageBox]::Show(', '$null = Add-MessageForTest ('))
$n = 0
foreach ($case in @{ Name = 'beschaedigt'; Text = '{ "version": 1, "snapshots": [ {' }, @{ Name = 'fremd'; Text = '{ "name": "my project" }' }, @{ Name = 'leer'; Text = '' }) {
  $n++
  $place = Join-Path $root "backup-index-$n"
  $null = New-Item -ItemType Directory -Force -Path $place
  [System.IO.File]::WriteAllText((Join-Path $place 'index.json'), $case.Text)
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $place; Language = 'de'; ClassNames = $script:DefaultClassNames }
  $script:Messages = @()
  Import-IndexForTest
  Check "$($case.Name): Meldung und leere Liste" ($script:Messages.Count -eq 1 -and @($script:Index.snapshots).Count -eq 0) $script:Messages.Count
  Check "$($case.Name): Datei bleibt vorerst" ([System.IO.File]::ReadAllText((Join-Path $place 'index.json')) -ceq $case.Text)
  $null = New-Snapshot -Kind char -CharName 'TestBarb'
  $null = New-Snapshot -Kind char -CharName 'TestBarb'
  $copies = @(Get-ChildItem -LiteralPath $place -File -Filter 'index_*.json')
  Check "$($case.Name): eine Kopie liegt daneben" ($copies.Count -eq 1 -and [System.IO.File]::ReadAllText($copies[0].FullName) -ceq $case.Text) $copies.Count
  Import-IndexForTest
  Check "$($case.Name): neue Liste ist lesbar" ($script:Messages.Count -eq 1 -and @($script:Index.snapshots).Count -eq 2) @($script:Index.snapshots).Count
}
$healthy = Join-Path $root 'backup-index-ok'
$script:Config.BackupPath = $healthy
$script:Messages = @()
Import-IndexForTest
$null = New-Snapshot -Kind char -CharName 'TestBarb'
Import-IndexForTest
$null = New-Snapshot -Kind char -CharName 'TestBarb'
Check "lesbar: keine Kopie, keine Meldung" (@(Get-ChildItem -LiteralPath $healthy -File -Filter 'index_*.json').Count -eq 0 -and $script:Messages.Count -eq 0)

# The button "Listen neu einlesen" reads both lists, not only the characters.
# Der Knopf "Listen neu einlesen" liest beide Listen, nicht nur die Charaktere.
$refreshAst = $ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                         $n.Extent.Text.StartsWith("`$win.FindName('BtnRefresh').Add_Click(")}, $true)
$refreshClick = Invoke-Expression ($refreshAst.Arguments[0].Extent.Text.Replace('Update-All', ''))
$file = Join-Path $healthy 'index.json'
$changed = Get-Content -LiteralPath $file -Raw -Encoding UTF8 | ConvertFrom-Json
$changed.snapshots[0].label = 'von aussen geaendert'
$changed | ConvertTo-Json -Depth 8 | Set-Content -LiteralPath $file -Encoding UTF8
& $refreshClick
Check "neu einlesen erfasst auch die Sicherungen" ($script:Index.snapshots[0].label -eq 'von aussen geaendert') $script:Index.snapshots[0].label

# _INFO.txt keeps naming the folder a backup came from, even after the save folder has
# been changed in the settings and the label is saved again.
# _INFO.txt nennt weiter den Ordner, aus dem die Sicherung kam, auch wenn inzwischen ein
# anderer Spielstand-Ordner eingestellt ist und das Label neu gespeichert wird.
$record = @($script:Index.snapshots)[0]
$script:Config.SavePath = Join-Path $root 'saves-none'
Write-SnapshotInfo $record
$info = [System.IO.File]::ReadAllText((Join-Path (Join-Path $healthy $record.pfad) '_INFO.txt'))
Check "_INFO.txt: Quelle bleibt die alte" ($info.Contains($saves) -and -not $info.Contains($script:Config.SavePath))
$script:Index = $placeBefore.Index
$script:Config = $configBefore

"--- Zahlen je nach Sprache ---"
# Checked under both Windows settings: only the interface language may count.
# Unter beiden Windows-Einstellungen geprueft: nur die Sprache der Oberflaeche zaehlt.
$cultureBefore = [System.Threading.Thread]::CurrentThread.CurrentCulture
$sizes = @{}
foreach ($windows in 'de-DE','en-US') {
  foreach ($language in 'de','en') {
    [System.Threading.Thread]::CurrentThread.CurrentCulture = [System.Globalization.CultureInfo]::GetCultureInfo($windows)
    $script:Config = [pscustomobject]@{ Language = $language }
    $sizes["$windows $language"] = (Format-Size 68915) + ' | ' + (Format-Size 1625293)
  }
}
[System.Threading.Thread]::CurrentThread.CurrentCulture = $cultureBefore
$script:Config = $configBefore
foreach ($windows in 'de-DE','en-US') {
  Check "deutsch mit Komma (Windows $windows)"  ($sizes["$windows de"] -eq '67,3 KB | 1,6 MB') $sizes["$windows de"]
  Check "englisch mit Punkt (Windows $windows)" ($sizes["$windows en"] -eq '67.3 KB | 1.6 MB') $sizes["$windows en"]
}

"--- Einstellungen nennen die echten Ordner ---"
$settingsText = [string]$SettingsXaml
foreach ($folder in (Get-CharsDir), (Get-FullDir), (Get-TrashDir)) {
  Check "nennt $(Split-Path -Leaf $folder)" ($settingsText.Contains((Split-Path -Leaf $folder)))
}

"--- Aeltere Sicherungen im ZIP-Format ---"
$null = New-Item -ItemType Directory -Force -Path (Get-SnapshotDir)
$zipFile = Join-Path (Get-SnapshotDir) 'zipheld.zip'
$source  = Join-Path $root 'zip-source'
$null = New-Item -ItemType Directory -Force -Path $source
New-FakeD2S (Join-Path $source 'Zipheld.d2s') 105 2 55 0x20
[System.IO.File]::WriteAllText((Join-Path $source 'Zipheld.ctl'), 'zip-ctl')
[System.IO.File]::WriteAllText((Join-Path $source 'ModernSharedStashSoftCoreV2.d2i'), 'zip-stash')
$stream  = [System.IO.File]::Open($zipFile, [System.IO.FileMode]::Create)
$archive = New-Object System.IO.Compression.ZipArchive($stream, [System.IO.Compression.ZipArchiveMode]::Create)
foreach ($pair in @('Zipheld.d2s','char'), @('Zipheld.ctl','char'), @('ModernSharedStashSoftCoreV2.d2i','stash')) {
  $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $source $pair[0]), "$($pair[1])/$($pair[0])")
}
$archive.Dispose(); $stream.Dispose()
$zipRecord = [pscustomobject]@{ id = 'zip-1'; created = '2026-01-02T20:00:00'; kind = 'char'; char = 'Zipheld'; className = 'Necromancer'; level = 55
                                hardcore = $false; label = ''; tags = @(); note = ''; automatic = $false; sizeBytes = 100; files = @(); zip = 'zipheld.zip' }
$script:Index.snapshots = @($script:Index.snapshots) + $zipRecord
$stashFile   = Join-Path $saves 'ModernSharedStashSoftCoreV2.d2i'
$stashBefore = [System.IO.File]::ReadAllText($stashFile)

$files = @(Restore-Snapshot -Snapshot $zipRecord -SkipSafetyBackup)
Check "ZIP: kommt unter altem Namen zurueck" ((Test-Path (Join-Path $saves 'Zipheld.d2s')) -and $files.Count -eq 2) ($files -join ', ')
Check "ZIP: Inhalt stimmt"                ((Get-FileHash (Join-Path $saves 'Zipheld.d2s')).Hash -eq (Get-FileHash (Join-Path $source 'Zipheld.d2s')).Hash)
Check "ZIP: Truhe bleibt ohne Haken"      ([System.IO.File]::ReadAllText($stashFile) -eq $stashBefore)
$opt = Use-RestoreDialog $zipRecord 'Zipkopie'
Check "ZIP: Dialog nimmt neuen Namen"     ($opt.TargetName -eq 'Zipkopie') "'$($opt.TargetName)'"
$null = Restore-Snapshot -Snapshot $zipRecord -TargetName $opt.TargetName -RestoreStash -SkipSafetyBackup
Check "ZIP: kommt unter neuem Namen zurueck" ((Test-Path (Join-Path $saves 'Zipkopie.d2s')) -and (Test-Path (Join-Path $saves 'Zipkopie.ctl')))
Check "ZIP: Truhe kommt mit Haken mit"    ([System.IO.File]::ReadAllText($stashFile) -eq 'zip-stash')
Remove-Snapshot $zipRecord
Check "ZIP: Loeschen entfernt die Datei"  (-not (Test-Path -LiteralPath $zipFile))
[System.IO.File]::WriteAllText($stashFile, $stashBefore)

"--- Was dem Programm nicht gehoert, bleibt liegen ---"
# Most checks put something of the user's own next to the program's files and then run
# the action. It must still be there afterwards.
# Die meisten Pruefungen legen etwas Eigenes des Nutzers neben die Dateien des
# Programms und fuehren dann die Aktion aus. Danach muss es noch da sein.
function Set-TextForTest([string]$Path, [string]$Text, [switch]$Hidden) {
  $null = New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Path)
  [System.IO.File]::Delete($Path)
  [System.IO.File]::WriteAllText($Path, $Text)
  if ($Hidden) { (Get-Item -LiteralPath $Path -Force).Attributes = 'Hidden' }
}
function Get-TextForTest([string]$Path) { if (Test-Path -LiteralPath $Path) { [System.IO.File]::ReadAllText($Path) } else { '(weg)' } }
function New-HeroForTest([string]$Name) {
  New-FakeD2S (Join-Path $saves "$Name.d2s") 105 3 40 0x20
  Set-TextForTest (Join-Path $saves "$Name.ctl") "ctl $Name"
}
function Get-FolderForTest($Record) { Join-Path $backup $Record.pfad }
# Builds an old backup in ZIP format; every entry holds the text 'old'.
# Baut eine alte Sicherung im ZIP-Format; in jedem Eintrag steht der Text 'old'.
function New-ZipForTest([string]$Kind, [string]$CharName, [string[]]$Entries) {
  $name    = 'test-' + [guid]::NewGuid().ToString('N').Substring(0, 8) + '.zip'
  $stream  = [System.IO.File]::Open((Join-Path (Get-SnapshotDir) $name), [System.IO.FileMode]::Create)
  $archive = New-Object System.IO.Compression.ZipArchive($stream, [System.IO.Compression.ZipArchiveMode]::Create)
  foreach ($entry in $Entries) {
    $writer = New-Object System.IO.StreamWriter($archive.CreateEntry($entry).Open())
    $writer.Write('old'); $writer.Dispose()
  }
  $archive.Dispose(); $stream.Dispose()
  [pscustomobject]@{ id = $name; kind = $Kind; char = $CharName; zip = $name }
}
$projects = Get-ProjectsDir

New-HeroForTest 'Parkeins'
$null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Mit Ordner'
Set-TextForTest (Join-Path $projects 'Mit Ordner\Notizen\mine.txt') 'mine'
$null = Restore-CharacterFromProject -Project 'Mit Ordner' -CharName 'Parkeins'
Check "Projekt: Charakter ist zurueck"    (Test-Path -LiteralPath (Join-Path $saves 'Parkeins.d2s'))
Check "Projekt: eigener Unterordner bleibt" ((Get-TextForTest (Join-Path $projects 'Mit Ordner\Notizen\mine.txt')) -eq 'mine')
$info = Get-TextForTest (Join-Path $projects 'Mit Ordner\_INFO.txt')
Check "Projekt: _INFO.txt ist nachgefuehrt" ($info -match 'Charaktere:\s+0' -and $info -notmatch 'Parkeins')
# The file is rewritten every time, so its date is not the day of parking.
# Die Datei wird jedes Mal neu geschrieben, ihr Datum ist also nicht der Tag des Parkens.
Check "Projekt: Datum heisst Stand"       ($info -match '(?m)^Stand:' -and $info -notmatch 'Geparkt am')

$null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Mit Versteck'
Set-TextForTest (Join-Path $projects 'Mit Versteck\mine.txt') 'mine' -Hidden
$null = Restore-CharacterFromProject -Project 'Mit Versteck' -CharName 'Parkeins'
Check "Projekt: versteckte Datei bleibt"  ((Get-TextForTest (Join-Path $projects 'Mit Versteck\mine.txt')) -eq 'mine')

# A folder that cannot be read does not count as empty.
# Ein Ordner, der sich nicht lesen laesst, gilt nicht als leer.
$null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Unlesbar'
function Get-ChildItem {
  [CmdletBinding()] param([string]$LiteralPath, [string]$Filter, [switch]$File, [switch]$Directory, [switch]$Recurse, [switch]$Force)
  if ((Split-Path -Leaf $LiteralPath) -eq 'Unlesbar' -and -not (Test-Path -LiteralPath (Join-Path $LiteralPath 'Parkeins.d2s'))) {
    Write-Error 'not readable'; return
  }
  Microsoft.PowerShell.Management\Get-ChildItem @PSBoundParameters
}
try { $null = Restore-CharacterFromProject -Project 'Unlesbar' -CharName 'Parkeins' } catch { } finally { Remove-Item function:Get-ChildItem }
Check "Projekt: unlesbarer Ordner bleibt" (Test-Path -LiteralPath (Join-Path $projects 'Unlesbar'))

$null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Nur Eigenes'
$null = Restore-CharacterFromProject -Project 'Nur Eigenes' -CharName 'Parkeins'
Check "Projekt: sonst leerer Ordner geht weg" (-not (Test-Path -LiteralPath (Join-Path $projects 'Nur Eigenes')))

# Key bindings of an online character with the same name, left in an old project.
# Tastenbelegung eines gleichnamigen Online-Charakters, aus einem alten Projekt.
$null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Mit Belegung'
Set-TextForTest (Join-Path $projects 'Mit Belegung\Parkeins.ctlo') 'old'
Set-TextForTest (Join-Path $saves 'Parkeins.ctlo') 'now'
$null = Restore-CharacterFromProject -Project 'Mit Belegung' -CharName 'Parkeins'
Check "Projekt: Online-Belegung bleibt"   ((Get-TextForTest (Join-Path $saves 'Parkeins.ctlo')) -eq 'now')
Check "Projekt: alte Belegung bleibt dort" ((Get-TextForTest (Join-Path $projects 'Mit Belegung\Parkeins.ctlo')) -eq 'old')
Set-TextForTest (Join-Path $projects 'Mit Belegung\Freiname.ctlo') 'old'
Check "Projekt: Belegung sperrt keinen Namen" ((Get-NameKollision 'Freiname').Kind -eq '') (Get-NameKollision 'Freiname').Project
try { $null = Move-CharacterToProject -CharName 'Parkeins' -Project 'Mit Belegung'; $refused = '' } catch { $refused = $_.Exception.Message }
Check "Projekt: Belegung sperrt kein Parken" ($refused -eq '') $refused
if (-not $refused) { $null = Restore-CharacterFromProject -Project 'Mit Belegung' -CharName 'Parkeins' }

# A second character in the folder must not take the place of the first one.
# Ein zweiter Charakter im Ordner darf nicht an die Stelle des ersten treten.
New-HeroForTest 'Fundeins'
$heroFile = Join-Path $saves 'Fundeins.d2s'
$heroText = Get-TextForTest $heroFile
$snap = New-Snapshot -Kind char -CharName 'Fundeins'
Set-TextForTest (Join-Path (Get-FolderForTest $snap) 'Zweitheld.d2s') 'mine'
Set-TextForTest (Join-Path (Get-FolderForTest $snap) 'SharedStash\Zweitheld.d2s') 'mine'
$files = @(Restore-Snapshot -Snapshot $snap -TargetName 'Fundeins' -SkipSafetyBackup)
Check "Sicherung: richtiger Charakter zurueck" ((Get-TextForTest $heroFile) -eq $heroText -and $files.Count -eq 2) ($files -join ', ')
$null = Restore-Snapshot -Snapshot $snap -TargetName 'Fundeins' -RestoreStash -SkipSafetyBackup
Check "SharedStash: nur Truhendateien zurueck" (-not (Test-Path -LiteralPath (Join-Path $saves 'Zweitheld.d2s')))
[System.IO.File]::Delete((Join-Path $saves 'Zweitheld.d2s'))

$zip = New-ZipForTest 'char' 'Fundzip' 'char/Fundzip.d2s', 'char/Zweitheld.ctl', 'stash/Zweitheld.key'
$files = @(Restore-Snapshot -Snapshot $zip -TargetName 'Fundzip' -RestoreStash -SkipSafetyBackup)
Check "ZIP: nur Dateien des Charakters zurueck" (($files -join ',') -eq 'Fundzip.d2s') ($files -join ', ')

$bin = (Remove-CharacterToTrash -CharName 'Fundeins').Trash
$binFolder = Get-FolderForTest $bin
Set-TextForTest (Join-Path $binFolder 'Notizen\mine.txt') 'mine'
Set-TextForTest (Join-Path $binFolder 'mine.txt') 'mine' -Hidden
Set-TextForTest (Join-Path $binFolder 'Zweitheld.d2s') 'mine'
$null = Restore-Snapshot -Snapshot $bin -TargetName 'Fundeins' -SkipSafetyBackup
Check "Papierkorb: richtiger Charakter zurueck" ((Get-TextForTest $heroFile) -eq $heroText)
$lost = @('Notizen\mine.txt', 'mine.txt', 'Zweitheld.d2s' | Where-Object { (Get-TextForTest (Join-Path $binFolder $_)) -ne 'mine' })
Check "Papierkorb: Eigenes bleibt liegen" ($lost.Count -eq 0) ($lost -join ', ')
$left = @('Fundeins.d2s', 'Fundeins.ctl', '_INFO.txt' | Where-Object { Test-Path -LiteralPath (Join-Path $binFolder $_) })
Check "Papierkorb: Zurueckgeholtes ist weg" ($left.Count -eq 0) ($left -join ', ')
Check "Papierkorb: Eintrag ist weg"       (@($script:Index.snapshots | Where-Object { $_.id -eq $bin.id }).Count -eq 0)

# A backup without any file of its character: say so, and change nothing.
# Eine Sicherung ohne Dateien ihres Charakters: sagen und nichts aendern.
$zip = New-ZipForTest 'char' 'Leerheld' 'char/Zweitheld.d2s'
$before = @($script:Index.snapshots).Count
try { $null = Restore-Snapshot -Snapshot $zip -TargetName 'Fundeins'; $refused = '' } catch { $refused = $_.Exception.Message }
Check "nichts zurueckzuholen: Meldung"    ($refused -like '*Leerheld*') $refused
Check "nichts zurueckzuholen: nichts geaendert" ((Get-TextForTest $heroFile) -eq $heroText -and @($script:Index.snapshots).Count -eq $before)

# The real code behind the Restore button, with recorded messages.
# Der echte Code hinter dem Knopf Wiederherstellen, mit mitgeschriebenen Meldungen.
$clickAst = $ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                       $n.Extent.Text.StartsWith("`$win.FindName('BtnRestore').Add_Click(")}, $true)
$script:Messages = @(); $script:ClickedRecord = $null
$clickCode = $clickAst.Arguments[0].Extent.Text.
    Replace('[void][System.Windows.MessageBox]::Show(', '$null = Add-MessageForTest (').
    Replace('Get-SelectedSnapshotRecord', '$script:ClickedRecord').
    Replace('Show-RestoreDialog', 'Invoke-RestoreDialogForTest').
    Replace('Update-All', '').Replace('Set-Status', '$null =')
$restoreClick = Invoke-Expression $clickCode
$configKept = $script:Config
foreach ($case in @{ Language = 'de'; Text = 'Papierkorb-Ordner' }, @{ Language = 'en'; Text = 'recycle bin folder' }) {
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = $case.Language; ClassNames = $configKept.ClassNames }
  foreach ($extra in $true, $false) {
    $bin = (Remove-CharacterToTrash -CharName 'Fundeins').Trash
    if ($extra) { Set-TextForTest (Join-Path (Get-FolderForTest $bin) 'mine.txt') 'mine' }
    $script:ClickedRecord = $bin; $script:Messages = @(); $script:TypedName = ''; $script:Answer = 'Yes'
    & $restoreClick
    $text = $script:Messages -join ' | '
    if ($extra) {
      Check "Meldung nennt den Ordner ($($case.Language))" ($text.Contains((Get-FolderForTest $bin)) -and $text.Contains($case.Text)) $text
    } else {
      Check "Meldung sonst ohne Ordner ($($case.Language))" ($script:Messages.Count -eq 1 -and -not $text.Contains($backup) -and -not (Test-Path -LiteralPath (Get-FolderForTest $bin))) $text
    }
  }
}
$script:Config = $configKept

"--- Aeltere Sicherungen mit Online-Dateien ---"
# Older backups still hold files that are excluded today. Restoring leaves them where
# they are, and the backup itself is not changed.
# Aeltere Sicherungen enthalten noch Dateien, die heute ausgenommen sind. Beim
# Wiederherstellen bleiben sie, wo sie sind, und die Sicherung aendert sich nicht.
$excluded = 'OnlineHeld123456789.ctlo', 'OnlineHeld123456789.keyo', 'Altstand.bak'
$snap = New-Snapshot -Kind full
foreach ($name in $excluded) { Set-TextForTest (Join-Path (Get-FolderForTest $snap) $name) 'old' }
$zipSource = Join-Path $root 'zip-full'
foreach ($name in $excluded + 'Settings.json') { Set-TextForTest (Join-Path $zipSource $name) 'old' }
$zipFile = Join-Path (Get-SnapshotDir) 'full.zip'
$stream  = [System.IO.File]::Open($zipFile, [System.IO.FileMode]::Create)
$archive = New-Object System.IO.Compression.ZipArchive($stream, [System.IO.Compression.ZipArchiveMode]::Create)
foreach ($name in $excluded + 'Settings.json') { $null = [System.IO.Compression.ZipFileExtensions]::CreateEntryFromFile($archive, (Join-Path $zipSource $name), "full/$name") }
$archive.Dispose(); $stream.Dispose()
$zipFull = [pscustomobject]@{ id = 'zip-2'; kind = 'full'; char = ''; zip = 'full.zip' }
foreach ($case in @{ Name = 'Ordner'; Record = $snap; Rest = 'Parkeins.d2s' }, @{ Name = 'ZIP'; Record = $zipFull; Rest = 'Settings.json' }) {
  foreach ($name in $excluded) { Set-TextForTest (Join-Path $saves $name) 'now' }
  $files = @(Restore-Snapshot -Snapshot $case.Record -SkipSafetyBackup)
  $lost  = @($excluded | Where-Object { (Get-TextForTest (Join-Path $saves $_)) -ne 'now' })
  Check "$($case.Name): Online-Dateien und .bak bleiben" ($lost.Count -eq 0) ($lost -join ', ')
  Check "$($case.Name): der Rest kommt zurueck" ($files -contains $case.Rest -and @($files | Where-Object { $excluded -contains $_ }).Count -eq 0) ($files.Count)
}
Check "Sicherung selbst unveraendert"     (@($excluded | Where-Object { (Get-TextForTest (Join-Path (Get-FolderForTest $snap) $_)) -ne 'old' }).Count -eq 0)

foreach ($place in 'Ordner', 'ZIP', 'Papierkorb') {
  New-HeroForTest 'Altheld'
  if ($place -eq 'ZIP') { $record = New-ZipForTest 'char' 'Altheld' 'char/Altheld.d2s', 'char/Altheld.ctlo', 'char/Altheld.keyo', 'char/Altheld.bak' }
  elseif ($place -eq 'Ordner') { $record = New-Snapshot -Kind char -CharName 'Altheld' }
  else { $record = (Remove-CharacterToTrash -CharName 'Altheld').Trash }
  $names = 'Altheld.ctlo', 'Altheld.keyo', 'Altheld.bak'
  foreach ($name in $names) {
    if ($place -ne 'ZIP') { Set-TextForTest (Join-Path (Get-FolderForTest $record) $name) 'old' }
    Set-TextForTest (Join-Path $saves $name) 'now'
  }
  $null = Restore-Snapshot -Snapshot $record -TargetName 'Altheld' -SkipSafetyBackup
  $lost = @($names | Where-Object { (Get-TextForTest (Join-Path $saves $_)) -ne 'now' })
  Check "Charakter, ${place}: Online-Dateien und .bak bleiben" ($lost.Count -eq 0 -and (Test-Path -LiteralPath (Join-Path $saves 'Altheld.d2s'))) ($lost -join ', ')
}

"--- Versteckte Dateien ---"
# A hidden file belongs to its character like any other: it goes wherever the
# character goes, and it is never overwritten unnoticed.
# Eine versteckte Datei gehoert zu ihrem Charakter wie jede andere: sie geht
# ueberall mit und wird nie unbemerkt ueberschrieben.
New-HeroForTest 'Tarneins'
Set-TextForTest (Join-Path $saves 'Tarneins.key') 'hidden key' -Hidden
Set-TextForTest (Join-Path $saves 'Tarntruhe.d2i') 'hidden stash' -Hidden
$hidden = @('.d2s', '.ctl', '.key' | ForEach-Object { 'Tarneins' + $_ }) + 'Tarntruhe.d2i'
$wanted = @{}; foreach ($name in $hidden) { $wanted[$name] = Get-TextForTest (Join-Path $saves $name) }
function Get-LostForTest([string]$NewName = 'Tarneins') {
  @($hidden | Where-Object { (Get-TextForTest (Join-Path $saves $_.Replace('Tarneins', $NewName))) -ne $wanted[$_] })
}
function Get-StayedForTest { @($hidden[0..2] | Where-Object { Test-Path -LiteralPath (Join-Path $saves $_) }) }

$snap = New-Snapshot -Kind char -CharName 'Tarneins'
foreach ($name in $hidden) { [System.IO.File]::Delete((Join-Path $saves $name)) }
$null = Restore-Snapshot -Snapshot $snap -TargetName 'Tarneins' -RestoreStash -SkipSafetyBackup
Check "sichern und zurueck: alles da"     ((Get-LostForTest).Count -eq 0) ((Get-LostForTest) -join ', ')
Set-TextForTest (Join-Path $saves 'Tarneins.key') 'hidden key' -Hidden
Set-TextForTest (Join-Path $saves 'Tarntruhe.d2i') 'hidden stash' -Hidden

$snap = New-Snapshot -Kind full
foreach ($name in $hidden) { [System.IO.File]::Delete((Join-Path $saves $name)) }
$null = Restore-Snapshot -Snapshot $snap -SkipSafetyBackup
Check "kompletter Ordner: alles da"       ((Get-LostForTest).Count -eq 0) ((Get-LostForTest) -join ', ')
Set-TextForTest (Join-Path $saves 'Tarneins.key') 'hidden key' -Hidden
Set-TextForTest (Join-Path $saves 'Tarntruhe.d2i') 'hidden stash' -Hidden

$bin = (Remove-CharacterToTrash -CharName 'Tarneins').Trash
Check "loeschen: nichts bleibt zurueck"   ((Get-StayedForTest).Count -eq 0) ((Get-StayedForTest) -join ', ')
$null = Restore-Snapshot -Snapshot $bin -TargetName 'Tarneins' -SkipSafetyBackup
Check "loeschen und zurueck: alles da"    ((Get-LostForTest).Count -eq 0) ((Get-LostForTest) -join ', ')
Check "loeschen und zurueck: Papierkorb leer" (-not (Test-Path -LiteralPath (Get-FolderForTest $bin)))

$null = Move-CharacterToProject -CharName 'Tarneins' -Project 'Tarnlager'
Check "parken: nichts bleibt zurueck"     ((Get-StayedForTest).Count -eq 0) ((Get-StayedForTest) -join ', ')
$null = Restore-CharacterFromProject -Project 'Tarnlager' -CharName 'Tarneins'
Check "parken und zurueck: alles da"      ((Get-LostForTest).Count -eq 0) ((Get-LostForTest) -join ', ')
Check "parken und zurueck: Projekt weg"   (-not (Test-Path -LiteralPath (Join-Path $projects 'Tarnlager')))

$null = Rename-Character -CharName 'Tarneins' -NewName 'Tarndrei'
Check "umbenennen: alles geht mit"        ((Get-LostForTest 'Tarndrei').Count -eq 0 -and (Get-StayedForTest).Count -eq 0) ((Get-LostForTest 'Tarndrei') -join ', ')

# Names that only a hidden file uses.
# Namen, die nur eine versteckte Datei benutzt.
foreach ($action in 'Rename-Character', 'Copy-Character') {
  Set-TextForTest (Join-Path $saves 'Tarnzwei.ctl') 'hidden' -Hidden
  try { $null = & $action -CharName 'Tarndrei' -NewName 'Tarnzwei'; $refused = '' } catch { $refused = $_.Exception.Message }
  Check "${action}: versteckter Name ist belegt" ($refused -like '*Tarnzwei*' -and (Get-TextForTest (Join-Path $saves 'Tarnzwei.ctl')) -eq 'hidden') $refused
  foreach ($name in 'Tarnzwei.d2s', 'Tarnzwei.ctl', 'Tarnzwei.key') { [System.IO.File]::Delete((Join-Path $saves $name)) }
  if (-not (Test-Path -LiteralPath (Join-Path $saves 'Tarndrei.d2s'))) { New-HeroForTest 'Tarndrei' }
}
Set-TextForTest (Join-Path $projects 'Tarnlager\Tarndrei.ctl') 'hidden' -Hidden
try { $null = Move-CharacterToProject -CharName 'Tarndrei' -Project 'Tarnlager'; $refused = '' } catch { $refused = $_.Exception.Message }
Check "parken: versteckte Datei im Projekt zaehlt" ($refused -like '*Tarndrei*' -and (Get-TextForTest (Join-Path $projects 'Tarnlager\Tarndrei.ctl')) -eq 'hidden') $refused

New-HeroForTest 'Tarnvier'
$null = Move-CharacterToProject -CharName 'Tarnvier' -Project 'Tarnpark'
Set-TextForTest (Join-Path $saves 'Tarnvier.ctl') 'hidden' -Hidden
try { $null = Restore-CharacterFromProject -Project 'Tarnpark' -CharName 'Tarnvier'; $refused = '' } catch { $refused = $_.Exception.Message }
Check "zurueckholen: versteckter Name ist belegt" ($refused -like '*Tarnvier*' -and (Get-TextForTest (Join-Path $saves 'Tarnvier.ctl')) -eq 'hidden') $refused

New-FakeD2S (Join-Path $saves 'Tarnheld.d2s') 105 3 40 0x20
(Get-Item -LiteralPath (Join-Path $saves 'Tarnheld.d2s') -Force).Attributes = 'Hidden'
Check "Liste zeigt versteckte Charaktere" (@(Get-Characters | Where-Object { $_.Name -eq 'Tarnheld' }).Count -eq 1)
(New-Item -ItemType Directory -Force -Path (Join-Path $projects 'Tarnordner')).Attributes = 'Hidden, Directory'
Check "Liste zeigt versteckte Projekte"   ((Get-ProjectNames) -contains 'Tarnordner')

# Restoring over a hidden file: it is in the safety backup, and the new one arrives.
# Zurueckspielen ueber eine versteckte Datei: sie steckt in der Sicherheitskopie, und
# die neue kommt an.
foreach ($place in 'Ordner', 'ZIP') {
  New-HeroForTest 'Tarnfuenf'
  Set-TextForTest (Join-Path $saves 'Tarnfuenf.key') 'old'
  $record = if ($place -eq 'ZIP') { New-ZipForTest 'char' 'Tarnfuenf' 'char/Tarnfuenf.d2s', 'char/Tarnfuenf.key' } else { New-Snapshot -Kind char -CharName 'Tarnfuenf' }
  Set-TextForTest (Join-Path $saves 'Tarnfuenf.key') 'now'
  (Get-Item -LiteralPath (Join-Path $saves 'Tarnfuenf.key') -Force).Attributes = 'Hidden'
  try { $null = Restore-Snapshot -Snapshot $record -TargetName 'Tarnfuenf'; $refused = '' } catch { $refused = $_.Exception.Message }
  $safety = @($script:Index.snapshots | Where-Object { $_.char -eq 'Tarnfuenf' -and $_.automatic })[-1]
  Check "${place}: Verstecktes wird vorher gesichert" ((Get-TextForTest (Join-Path (Get-FolderForTest $safety) 'Tarnfuenf.key')) -eq 'now')
  Check "${place}: Verstecktes wird ersetzt" ((Get-TextForTest (Join-Path $saves 'Tarnfuenf.key')) -eq 'old') $refused
  foreach ($name in 'Tarnfuenf.key', 'Tarnfuenf.d2s', 'Tarnfuenf.ctl') { [System.IO.File]::Delete((Join-Path $saves $name)) }
}

"--- Sicherheitskopie, bevor etwas ueberschrieben wird ---"
# The stash belongs to all characters. If it is restored along with a character that
# comes back under a free name, nothing else would save it.
# Die Truhe gehoert allen Charakteren. Kommt sie mit einem Charakter zurueck, der einen
# freien Namen bekommt, wuerde sie sonst nirgends gesichert.
New-HeroForTest 'Truheneins'
function Remove-TwinForTest { foreach ($e in 'd2s', 'ctl') { [System.IO.File]::Delete((Join-Path $saves "Truhenzwei.$e")) } }
foreach ($place in 'Ordner', 'ZIP') {
  Set-TextForTest $stashPath 'old'
  $record = if ($place -eq 'ZIP') { New-ZipForTest 'char' 'Truheneins' 'char/Truheneins.d2s', "stash/$(Split-Path -Leaf $stashPath)" } else { New-Snapshot -Kind char -CharName 'Truheneins' }
  Set-TextForTest $stashPath 'now'
  $before = @($script:Index.snapshots).Count
  $null = Restore-Snapshot -Snapshot $record -TargetName 'Truhenzwei' -RestoreStash
  $safety = @($script:Index.snapshots)[-1]
  $saved  = Get-TextForTest (Join-Path (Get-FolderForTest $safety) (Split-Path -Leaf $stashPath))
  Check "${place}: Truhe vorher gesichert"  (@($script:Index.snapshots).Count -eq $before + 1 -and $safety.kind -eq 'full' -and $safety.automatic -and $saved -eq 'now') $saved
  Check "${place}: Truhe danach zurueck"    ((Get-TextForTest $stashPath) -eq 'old')
  Remove-TwinForTest

  $before = @($script:Index.snapshots).Count
  $null = Restore-Snapshot -Snapshot $record -TargetName 'Truhenzwei'
  Check "${place}: ohne Truhe nichts zu sichern" (@($script:Index.snapshots).Count -eq $before)
  Remove-TwinForTest
}
$record = New-Snapshot -Kind char -CharName 'Truheneins'
$full   = New-Snapshot -Kind full

# A new PC: the save folder is empty, or holds only what is never backed up.
# Ein neuer PC: Der Spielstand-Ordner ist leer, oder es liegt nur darin, was nie
# gesichert wird.
$freshSaves = Join-Path $root 'saves-fresh'
$configKept = $script:Config
$script:Config = [pscustomobject]@{ SavePath = $freshSaves; BackupPath = $backup; Language = 'de'; ClassNames = $configKept.ClassNames }
foreach ($case in 'leerer Ordner', 'nur Online-Reste') {
  foreach ($kind in 'komplett', 'Charakter mit Truhe') {
    if (Test-Path -LiteralPath $freshSaves) { [System.IO.Directory]::Delete($freshSaves, $true) }
    $null = New-Item -ItemType Directory -Force -Path $freshSaves
    if ($case -ne 'leerer Ordner') { Set-TextForTest (Join-Path $freshSaves 'OnlineHeld123456789.ctlo') 'now' }
    $before = @($script:Index.snapshots).Count
    try {
      $null = if ($kind -eq 'komplett') { Restore-Snapshot -Snapshot $full } else { Restore-Snapshot -Snapshot $record -TargetName 'Truheneins' -RestoreStash }
      $refused = ''
    } catch { $refused = $_.Exception.Message }
    Check "${case}, ${kind}: kommt zurueck" ($refused -eq '' -and (Test-Path -LiteralPath (Join-Path $freshSaves 'Truheneins.d2s')) -and (Test-Path -LiteralPath (Join-Path $freshSaves (Split-Path -Leaf $stashPath)))) $refused
    Check "${case}, ${kind}: keine leere Kopie" (@($script:Index.snapshots).Count -eq $before)
  }
}

# A save folder that cannot be read does not count as empty: no copy, no overwriting.
# Ein Spielstand-Ordner, der sich nicht lesen laesst, gilt nicht als leer: ohne Kopie
# wird nichts ueberschrieben.
$heroFresh = Join-Path $freshSaves 'Truheneins.d2s'
function Get-ChildItem {
  [CmdletBinding()] param([string]$LiteralPath, [string]$Filter, [switch]$File, [switch]$Directory, [switch]$Recurse, [switch]$Force)
  if ($LiteralPath -eq $freshSaves) { Write-Error 'not readable'; return }
  Microsoft.PowerShell.Management\Get-ChildItem @PSBoundParameters
}
try {
  foreach ($kind in 'komplett', 'Charakter') {
    Set-TextForTest $heroFresh 'now'
    try {
      $null = if ($kind -eq 'komplett') { Restore-Snapshot -Snapshot $full } else { Restore-Snapshot -Snapshot $record -TargetName 'Truheneins' }
      $refused = ''
    } catch { $refused = $_.Exception.Message }
    Check "unlesbar, ${kind}: nichts ueberschrieben" ($refused -ne '' -and (Get-TextForTest $heroFresh) -eq 'now') $refused
  }
} finally { Remove-Item function:Get-ChildItem }
$script:Config = $configKept

"--- D2R startet waehrend des Zurueckholens ---"
# The real code behind the button. The game check answers per call: once before the
# click goes on, then before and after each character.
# Der echte Code hinter dem Knopf. Die Pruefung auf das Spiel antwortet je Aufruf: einmal
# vorweg, danach vor und nach jedem Charakter.
$unparkAst = $ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                        $n.Extent.Text.StartsWith("`$win.FindName('BtnUnpark').Add_Click(")}, $true)
$unparkClick = Invoke-Expression ($unparkAst.Arguments[0].Extent.Text.
    Replace('[void][System.Windows.MessageBox]::Show(', '$null = Add-MessageForTest (').
    Replace('[System.Windows.MessageBox]::Show(', 'Add-QuestionForTest (').
    Replace('Get-SelectedCharRows', '$script:ClickedRows').
    Replace('Update-All', '').Replace('Set-Status', '$null ='))
function Test-D2RRunning { $script:Asked++; $script:StartedAt -contains $script:Asked }
foreach ($case in @{ Language = 'de'; Text = 'D2R wurde während des Zurückholens gestartet' }, @{ Language = 'en'; Text = 'D2R was started while bringing' }) {
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = $case.Language; ClassNames = $configKept.ClassNames }
  foreach ($try in @{ Name = 'gestartet'; StartedAt = 3, 5; Warnings = 1; All = 1 }, @{ Name = 'gestartet, zweiter abgelehnt'; StartedAt = 3, 4, 5; Warnings = 1; All = 2 }, @{ Name = 'nicht gestartet'; StartedAt = @(); Warnings = 0; All = 0 }) {
    $script:StartedAt = @(); $script:Asked = 0
    foreach ($name in 'Startheld', 'Startzwei') {
      if (Get-NameKollision $name | Where-Object { $_.Kind -eq 'parked' }) { continue }
      New-HeroForTest $name
      $null = Move-CharacterToProject -CharName $name -Project 'Startlager'
    }
    $script:ClickedRows = @('Startheld', 'Startzwei' | ForEach-Object { [pscustomobject]@{ Name = $_; Project = 'Startlager'; Parked = $true } })
    $script:Messages = @(); $script:Answer = 'Yes'; $script:Asked = 0; $script:StartedAt = @($try.StartedAt)
    & $unparkClick
    $warnings = @($script:Messages | Where-Object { $_.StartsWith($case.Text) }).Count
    Check "$($try.Name) ($($case.Language)): Warnungen $($try.Warnings)" ($warnings -eq $try.Warnings -and $script:Messages.Count -eq $try.All) ($script:Messages -join ' | ')
  }
}
function Test-D2RRunning { $script:FakeD2RRunning }
$script:Config = $configKept

"--- Rueckfrage beim endgueltigen Loeschen ---"
# The real code behind Delete, always answered with No. It may only promise the backup
# made before deleting if that backup is still there afterwards.
# Der echte Code hinter Loeschen, immer mit Nein beantwortet. Die Sicherung von vor dem
# Loeschen darf er nur versprechen, wenn es sie danach noch gibt.
$deleteAst = $ast.Find({param($n) $n -is [System.Management.Automation.Language.InvokeMemberExpressionAst] -and
                        $n.Extent.Text.StartsWith("`$win.FindName('BtnDelete').Add_Click(")}, $true)
$deleteClick = Invoke-Expression ($deleteAst.Arguments[0].Extent.Text.
    Replace('if ([System.Windows.MessageBox]::Show(($kopf + "`n`n" + $hinweis), $titel, ''YesNo'', ''Warning'') -ne ''Yes'') { return }', '$null = Add-MessageForTest (($kopf + "`n`n" + $hinweis), $titel); return').
    Replace('Get-SelectedSnapshotRecords', '$script:ClickedRecords'))
function Get-DeleteTextForTest($Records) {
  $script:Messages = @(); $script:ClickedRecords = @($Records)
  & $deleteClick
  $script:Messages -join ' | '
}
New-HeroForTest 'Korbeins'; $one = Remove-CharacterToTrash -CharName 'Korbeins'
New-HeroForTest 'Korbzwei'; $two = Remove-CharacterToTrash -CharName 'Korbzwei'
$plain = New-Snapshot -Kind char -CharName 'Truheneins'
foreach ($case in @{ Language = 'de'; Stay = 'bleiben bestehen'; Lost = 'auch die Sicherung von vor dem Löschen nicht mehr: '; Nothing = 'Im Spielstand-Ordner ändert sich nichts.' },
                  @{ Language = 'en'; Stay = 'made before deleting remain'; Lost = 'the backup made before deleting is gone as well: '; Nothing = 'Nothing changes in the save folder.' }) {
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = $case.Language; ClassNames = $configKept.ClassNames }
  $l = $case.Language
  $text = Get-DeleteTextForTest $one.Trash
  Check "Papierkorb allein: Sicherung bleibt ($l)" ($text.Contains($case.Stay) -and -not $text.Contains($case.Lost)) $text
  $text = Get-DeleteTextForTest $one.Trash, $one.Snapshot
  Check "samt Sicherung markiert: sagt es ($l)" ($text.Contains($case.Lost + 'Korbeins') -and -not $text.Contains($case.Stay)) $text
  $text = Get-DeleteTextForTest $one.Trash, $two.Trash, $two.Snapshot, $plain
  Check "gemischt: nennt nur den einen ($l)"  ($text.Contains($case.Lost + 'Korbzwei.') -and $text.Contains($case.Nothing)) $text
  $text = Get-DeleteTextForTest $plain
  Check "gewoehnliche Sicherung ($l)"         ($text.Contains($case.Nothing) -and -not $text.Contains($case.Lost)) $text
}
$script:Config = $configKept
[System.IO.Directory]::Move((Get-FolderForTest $one.Snapshot), (Join-Path $root 'by-hand'))
$text = Get-DeleteTextForTest $one.Trash
Check "Ordner von Hand weg: sagt es"        ($text.Contains('nicht mehr: Korbeins') -and -not $text.Contains('bleiben bestehen')) $text
Remove-Snapshot $two.Snapshot
$text = Get-DeleteTextForTest $two.Trash, $one.Trash
Check "Sicherung frueher geloescht: nennt beide" ($text.Contains('nicht mehr: Korbzwei, Korbeins')) $text

"--- _LIESMICH.txt nennt alle Ordner ---"
foreach ($language in 'de','en') {
  $script:Config = [pscustomobject]@{ SavePath = $saves; BackupPath = $backup; Language = $language }
  Write-BackupLiesmich
  $readme  = [System.IO.File]::ReadAllText((Join-Path $backup '_LIESMICH.txt'))
  $missing = @((Get-CharsDir), (Get-FullDir), (Get-TrashDir) | ForEach-Object { Split-Path -Leaf $_ } | Where-Object { -not $readme.Contains("$_\") })
  Check "Ordner vollstaendig ($language)" ($missing.Count -eq 0) ($missing -join ', ')
  $found = @([regex]::Matches($readme, '<\w+>') | ForEach-Object { $_.Value } | Sort-Object -Unique) -join ' '
  Check "Platzhalter in der richtigen Sprache ($language)" ($found -ceq $(if ($language -eq 'de') { '<Datum_Zeit> <Klasse> <n> <Name>' } else { '<class> <date_time> <n> <name>' })) $found
}
$script:Config = $configBefore

"--- Demo-Umgebung loescht nichts Fremdes ---"
# Runs a copy of Demo-Umgebung.ps1 from inside the sandbox, with a user folder of
# its own. The protected folders are only tried with -DryRun. The runs without it use
# folders made up for this test, so nothing real can get lost if the protection fails.
# Startet eine Kopie von Demo-Umgebung.ps1 aus der Sandbox heraus, mit eigenem
# Benutzerordner. Die geschuetzten Ordner werden nur mit -DryRun probiert. Die Laeufe
# ohne -DryRun benutzen Ordner, die nur fuer diesen Test da sind: versagt der Schutz,
# geht nichts Echtes verloren.
$demoRoot    = Join-Path $root 'demo-test'
$demoProject = Join-Path $demoRoot 'above\project'
$demoUser    = Join-Path $demoRoot 'user'
$null = New-Item -ItemType Directory -Force -Path $demoProject, (Join-Path $demoUser 'Saved Games')
foreach ($name in 'Demo-Umgebung.ps1', 'D2RCharBackupManager.ps1') { Copy-Item -LiteralPath (Join-Path $PSScriptRoot $name) -Destination $demoProject }
# These two folders look like a demo, so only the protection of their content counts.
# Diese beiden Ordner sehen aus wie eine Demo, es zaehlt also nur der Schutz ihres Inhalts.
foreach ($folder in (Join-Path $demoRoot 'above'), $demoUser) {
  foreach ($name in '_LIESMICH-DEMO.txt', 'Start Demo.cmd') { Set-Content -LiteralPath (Join-Path $folder $name) -Value 'x' }
}
# Starts the script in a process of its own, without a window.
# Startet das Skript in einem eigenen Prozess, ohne Fenster.
function Start-DemoForTest([string]$Target, [switch]$DryRun) {
  $quoted = foreach ($text in (Join-Path $demoProject 'Demo-Umgebung.ps1'), $Target) { '"' + ($text -replace '(\\+)$', '$1$1') + '"' }
  $info = New-Object System.Diagnostics.ProcessStartInfo
  $info.FileName  = (Get-Process -Id $PID).Path
  $info.Arguments = '-NoProfile -ExecutionPolicy Bypass -File {0} -Ziel {1}{2}' -f $quoted[0], $quoted[1], $(if ($DryRun) { ' -DryRun' })
  $info.WorkingDirectory = $demoProject
  $info.UseShellExecute  = $false
  $info.CreateNoWindow   = $true
  $info.RedirectStandardOutput = $true
  $info.EnvironmentVariables['USERPROFILE'] = $demoUser
  [System.Diagnostics.Process]::Start($info)
}
# A crash must not count as a refusal, so the message is checked as well.
# Ein Absturz darf nicht als Ablehnung zaehlen, deshalb wird auch die Meldung geprueft.
function Wait-DemoForTest($Process) {
  $text = $Process.StandardOutput.ReadToEnd()
  $Process.WaitForExit()
  if ($Process.ExitCode -eq 0) { 'built' } elseif ($text -match 'Stopped, nothing was changed') { 'refused' } else { 'crashed' }
}
function Invoke-DemoForTest([string]$Target) { Wait-DemoForTest (Start-DemoForTest $Target) }

$foreign = Join-Path $demoRoot 'foreign'
$null = New-Item -ItemType Directory -Force -Path $foreign
Set-Content -LiteralPath (Join-Path $foreign 'mine.txt') -Value 'keep'
Check "fremder Ordner: abgelehnt"          ((Invoke-DemoForTest $foreign) -eq 'refused')
Check "fremder Ordner: Datei noch da"      (Test-Path -LiteralPath (Join-Path $foreign 'mine.txt'))
Check "fremder Ordner: nichts dazugelegt"  (@(Get-ChildItem -LiteralPath $foreign -Force -ErrorAction SilentlyContinue).Count -eq 1)
Set-Content -LiteralPath (Join-Path $demoRoot 'file.txt') -Value 'keep'
Check "Datei statt Ordner: abgelehnt"      ((Invoke-DemoForTest (Join-Path $demoRoot 'file.txt')) -eq 'refused')
Check "Datei statt Ordner: noch da"        (Test-Path -LiteralPath (Join-Path $demoRoot 'file.txt') -PathType Leaf)

$empty = Join-Path $demoRoot 'empty'
$null = New-Item -ItemType Directory -Force -Path $empty
Check "leerer Ordner: gebaut"              ((Invoke-DemoForTest $empty) -eq 'built' -and (Test-Path -LiteralPath (Join-Path $empty 'backup\index.json')))
$demoIndex = @((Get-Content -LiteralPath (Join-Path $empty 'backup\index.json') -Raw -Encoding UTF8 | ConvertFrom-Json).snapshots)
$parked    = @(Get-ChildItem -LiteralPath (Join-Path $empty 'saves\_Projekte') -Recurse -Filter '*.d2s')
Check "vier Geparkte, je eine Sicherung"   ($parked.Count -eq 4 -and @($parked | Where-Object { $n = $_.BaseName; @($demoIndex | Where-Object { $_.char -eq $n -and $_.tags -contains 'geparkt' }).Count -eq 1 }).Count -eq 4) $parked.Count
Check "21 Sicherungen, wie angekuendigt"   ($demoIndex.Count -eq 21) $demoIndex.Count
Set-Content -LiteralPath (Join-Path $empty 'saves\Old.d2s') -Value 'x'
Check "eigene Demo: neu gebaut"            ((Invoke-DemoForTest $empty) -eq 'built' -and -not (Test-Path -LiteralPath (Join-Path $empty 'saves\Old.d2s')))

$above = Join-Path $demoRoot 'above'
$cases = @(
    @{ Name = 'ueber dem Projekt';              Target = $above }
    @{ Name = 'Schraegstrich am Ende';          Target = "$above\" }
    @{ Name = 'relativ';                        Target = '..' }
    @{ Name = 'Umweg ueber ..';                 Target = "$demoRoot\foreign\..\above" }
    @{ Name = 'andere Schraegstriche';          Target = $above.Replace('\', '/') }
    @{ Name = 'andere Schreibweise';            Target = $above.ToUpperInvariant() }
    @{ Name = 'Projekt selbst';                 Target = $demoProject }
    @{ Name = 'im Projekt';                     Target = "$demoProject\new" }
    @{ Name = 'ueber Saved Games';              Target = $demoUser }
    @{ Name = 'Saved Games selbst';             Target = "$demoUser\Saved Games\" }
    @{ Name = 'in Saved Games';                 Target = "$demoUser\Saved Games\new" }
    @{ Name = 'Nachbar mit aehnlichem Namen';   Target = "$($demoProject)2"; Allowed = $true })
# Four at a time, to keep the run short. / Immer vier auf einmal, damit es schnell geht.
for ($first = 0; $first -lt $cases.Count; $first += 4) {
  $group = @($cases[$first..([Math]::Min($first + 3, $cases.Count - 1))])
  foreach ($case in $group) { $case.Process = Start-DemoForTest $case.Target -DryRun }
  foreach ($case in $group) {
    $result = Wait-DemoForTest $case.Process
    if ($case.Allowed) { Check "erlaubt: $($case.Name)" ($result -eq 'built') "$result $($case.Target)" }
    else               { Check "gesperrt: $($case.Name)" ($result -eq 'refused') "$result $($case.Target)" }
  }
}

"--- Einzelinstanz ---"
# Der Mutex verhindert, dass zwei Fenster dieselbe index.json beschreiben.
Check "erste Instanz bekommt die Sperre" (Enter-EinzelInstanz)
$script:InstanzErste = $script:Instanz

# Zweiter Versuch im selben Prozess: WaitOne(0) liefert sofort $true, weil ein
# Mutex reentrant ist. Deshalb aus einem eigenen Prozess pruefen - nur so ist der
# Test aussagekraeftig.
$zweiter = powershell.exe -NoProfile -Command @'
$m = New-Object System.Threading.Mutex($false, 'D2RCharBackupManager.Einzelinstanz')
try { if ($m.WaitOne(0)) { 'frei' } else { 'belegt' } } catch { 'belegt' }
'@
Check "zweite Instanz wird abgewiesen" ("$zweiter".Trim() -eq 'belegt') $zweiter

Exit-EinzelInstanz
Check "nach dem Freigeben ist die Sperre weg" ($null -eq $script:Instanz)

# Genau das braucht der Neustart bei Sprachwechsel und "Ansicht zuruecksetzen":
# ohne Freigabe vorher sperrte sich das Programm selbst aus.
$dritter = powershell.exe -NoProfile -Command @'
$m = New-Object System.Threading.Mutex($false, 'D2RCharBackupManager.Einzelinstanz')
try { if ($m.WaitOne(0)) { 'frei' } else { 'belegt' } } catch { 'belegt' }
'@
Check "danach kann wieder gestartet werden" ("$dritter".Trim() -eq 'frei') $dritter

Check "Freigeben ist mehrfach gefahrlos" ($null -eq (Exit-EinzelInstanz))

"--- Uebersetzungen ---"
# Jeder Text, der im Programm sichtbar wird, braucht einen Eintrag in
# $script:TextsEn. Fehlt einer, faellt die Oberflaeche an dieser Stelle still auf
# Deutsch zurueck - das faellt beim Entwickeln nicht auf, einem englischen Nutzer
# aber sofort. Deshalb hier pruefen statt hoffen.
$quelle = [System.IO.File]::ReadAllText($src)

# Nur Aufrufe mit festem Text in einfachen Anfuehrungszeichen: (T $variable) laesst
# sich von aussen nicht aufloesen.
$sichtbar = @{}
foreach ($m in ([regex]"\(T\s+'((?:[^']|'')*)'").Matches($quelle)) {
    $sichtbar[$m.Groups[1].Value.Replace("''","'")] = 'Code'
}
# Beschriftungen aus dem XAML - dieselben Attribute, die Convert-XamlText anfasst.
foreach ($m in ([regex]'(?:Header|Content|Text|ToolTip|Title)="([^"]{2,})"').Matches($quelle)) {
    $t = $m.Groups[1].Value
    if ($t -match '^\{' -or $t -match '^&#x') { continue }   # Bindung bzw. Symbolzeichen
    if (-not $sichtbar.ContainsKey($t)) { $sichtbar[$t] = 'XAML' }
}
foreach ($m in ([regex]'>([A-Za-zÄÖÜäöüß][^<>{]{2,60})</Button>').Matches($quelle)) {
    $t = $m.Groups[1].Value.Trim()
    if (-not $sichtbar.ContainsKey($t)) { $sichtbar[$t] = 'XAML' }
}

# Eigennamen werden bewusst nicht uebersetzt.
$keineUebersetzung = @($script:AppName)

$ohne = @()
foreach ($k in $sichtbar.Keys) {
    if ($keineUebersetzung -contains $k) { continue }
    if (-not $script:TextsEn.ContainsKey($k)) { $ohne += "$($sichtbar[$k]): $k" }
}

Check "sichtbare Texte gefunden (>150)" ($sichtbar.Count -gt 150) $sichtbar.Count
Check "TextsEn gefuellt (>200)"         ($script:TextsEn.Count -gt 200) $script:TextsEn.Count
Check "jeder sichtbare Text hat eine englische Fassung" ($ohne.Count -eq 0) ("`n         " + (($ohne | Sort-Object) -join "`n         "))

# The other way round: texts that never pass through T at all. Everything that
# reads like a phrase must sit inside a T call; names, formats and folder names
# that are the same in both languages are listed here.
# Der umgekehrte Fall: Texte, die gar nicht erst durch T laufen. Alles, was wie
# ein Satz aussieht, muss in einem T-Aufruf stehen. Namen, Formate und
# Ordnernamen, die in beiden Sprachen gleich sind, stehen in dieser Liste.
$sameInBoth = @($script:AppName, 'User Shell Folders', 'Shell Folders', 'Saved Games', 'Diablo II Resurrected',
    'Saved Games\Diablo II Resurrected', 'yyyy-MM-dd HH:mm:ss', 'yyyy-MM-dd HH:mm', 'dd.MM.yyyy HH:mm:ss', 'dd.MM.yyyy HH:mm',
    'Kompletter Ordner', ' KB', ' MB')
# Class names are data and are translated when they are displayed.
# Klassennamen sind Daten und werden erst beim Anzeigen uebersetzt.
$sameInBoth += @($script:DefaultClassNames.Values)
function Test-Translated($Node) {
  for ($x = $Node; $x; $x = $x.Parent) {
    # Zeile translates its first argument itself. / Zeile uebersetzt sein erstes Argument selbst.
    if ($x -is [System.Management.Automation.Language.CommandAst] -and $x.GetCommandName() -in 'T','Zeile') { return $true }
    if ($x -is [System.Management.Automation.Language.AssignmentStatementAst] -and $x.Left.Extent.Text -match 'TextsEn$|Xaml$') { return $true }
  }
  $false
}
$untranslated = @()
foreach ($s in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.StringConstantExpressionAst] -or $n -is [System.Management.Automation.Language.ExpandableStringExpressionAst]}, $true)) {
  $text = $s.Value
  if ($s -is [System.Management.Automation.Language.ExpandableStringExpressionAst]) {
    foreach ($part in $s.NestedExpressions) { $text = $text.Replace($part.Extent.Text, ' ') }
  }
  $looksLikeText = $text -match '\p{L}{2,}[ :,]+\p{L}{2,}' -or $text -match '[\u00C4\u00D6\u00DC\u00E4\u00F6\u00FC\u00DF]' -or $text -match '^\s+\p{L}{2,}'
  if ($looksLikeText -and $sameInBoth -cnotcontains $text -and -not (Test-Translated $s)) { $untranslated += "Zeile $($s.Extent.StartLineNumber): $text" }
}
Check "kein Text laeuft an T vorbei"    ($untranslated.Count -eq 0) ("`n         " + ($untranslated -join "`n         "))

# No leftovers: every translation belongs to a text the program still has.
# Keine Reste: zu jeder Uebersetzung gibt es den Text im Programm noch.
$textsAst  = @($ast.FindAll({param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and $n.Left.Extent.Text -eq '$script:TextsEn'}, $false))[0]
$remaining = $quelle.Remove($textsAst.Extent.StartOffset, $textsAst.Extent.EndOffset - $textsAst.Extent.StartOffset)
$remaining = [regex]::Replace([regex]::Replace($remaining, '(?s)<!--.*?-->', ''), '(?m)^\s*#.*$', '')
$unused = @($script:TextsEn.Keys | Where-Object {
  $k = $_
  -not (@(("'" + $k.Replace("'", "''") + "'"), ('"' + $k.Replace("`n", '`n') + '"'), ('>' + $k + '<')) | Where-Object { $remaining.Contains($_) })
})
Check "keine unbenutzten Uebersetzungen" ($unused.Count -eq 0) ("`n         " + ($unused -join "`n         "))

""
"ERGEBNIS: $pass bestanden, $fail fehlgeschlagen"
"Sandbox bleibt stehen: $root"
