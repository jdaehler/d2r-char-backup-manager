$ErrorActionPreference = 'Stop'
# Prueft die Verdrahtung der Oberflaeche, die sich in Test-Sandbox.ps1 nicht
# pruefen laesst, weil sie das ganze Fenster braucht: Kontextmenue, mitlaufende
# Knopfbeschriftungen, Papierkorb-Anzeige, Suche, Warnung bei laufendem D2R. Das Fenster wird aufgebaut, aber nie
# gezeigt.
#
# Voraussetzung: Test-Sandbox.ps1 lief vorher, damit unter _sandbox\ etwas liegt.
$enc = New-Object System.Text.UTF8Encoding($true)
$src = [System.IO.File]::ReadAllText((Join-Path $PSScriptRoot 'D2RCharBackupManager.ps1'))

$sandbox = Join-Path $PSScriptRoot '_sandbox'
if (-not (Test-Path (Join-Path $sandbox 'backup\index.json'))) {
    throw "Keine Sandbox gefunden. Bitte zuerst Test-Sandbox.ps1 laufen lassen."
}

$probe = @'

# The view stored in config.json, as the start has restored it. After that everything is
# shown again, the other checks need that.
# Die Ansicht aus config.json, wie der Start sie hergestellt hat. Danach wird wieder alles
# angezeigt, das brauchen die uebrigen Pruefungen.
$gemerkt = [pscustomobject]@{ Auto = $ChkHideAuto.IsChecked; Papierkorb = $CmbTrash.SelectedIndex; Geparkte = $ChkHidePark.IsChecked; Nur = $ChkOnlySelected.IsChecked }
$datei   = (Get-Content -LiteralPath $script:ConfigPath -Raw -Encoding UTF8 | ConvertFrom-Json).View
$ChkHideAuto.IsChecked = $false; $ChkHidePark.IsChecked = $false; $ChkOnlySelected.IsChecked = $false; $CmbTrash.SelectedIndex = 0

Import-Index
Update-All

# Fuer die Papierkorb-Pruefungen muss einer drin liegen. Liegt keiner darin, hier
# einen anlegen.
if (@($script:Index.snapshots | Where-Object { $_.kind -eq 'trash' }).Count -eq 0) {
    $frei = @(Get-Characters)
    if ($frei.Count -gt 0) { $null = Remove-CharacterToTrash -CharName $frei[0].Name; Update-All }
}

$ok = 0; $fail = 0
function Pruef($text, $bedingung, $zusatz = '') {
  if ($bedingung) { $script:ok++; "  [ok]   $text" }
  else { $script:fail++; "  [FAIL] $text $zusatz" }
}

"--- Gemerkte Ansicht ---"
Pruef "automatische ausgeblendet"   ($gemerkt.Auto -eq $true)
Pruef "Papierkorb-Filter"           ($gemerkt.Papierkorb -eq 1) $gemerkt.Papierkorb
Pruef "Geparkte ausgeblendet"       ($gemerkt.Geparkte -eq $true)
Pruef "nur dieser Charakter"        ($gemerkt.Nur -eq $true)
Pruef "Start aendert nichts daran"  ($datei.HideAuto -and $datei.TrashFilter -eq 1 -and $datei.HidePark -and $datei.OnlySelected) ($datei | ConvertTo-Json -Compress)

"--- Kontextmenue der Snapshot-Liste ---"
$m = $GridSnaps.ContextMenu
Pruef "Menue haengt am Gitter"      ($null -ne $m)
Pruef "zwei Eintraege"              ($m.Items.Count -eq 2) $m.Items.Count
Pruef "erster ist Wiederherstellen" ($m.Items[0].Header -like 'Wiederherstellen*') $m.Items[0].Header

$auf = { $m.RaiseEvent((New-Object System.Windows.RoutedEventArgs([System.Windows.Controls.ContextMenu]::OpenedEvent))) }

$GridSnaps.SelectedItem = $null
& $auf
Pruef "ohne Markierung gesperrt"    (-not $m.Items[1].IsEnabled)

$normal = @($GridSnaps.Items | Where-Object { $_.kind -ne 'trash' })
if ($normal.Count -gt 0) {
  $GridSnaps.SelectedItem = $normal[0]
  & $auf
  Pruef "bei Snapshot: Loeschen"     ($m.Items[1].Header -eq 'Löschen') $m.Items[1].Header
  Pruef "und freigegeben"            ($m.Items[1].IsEnabled)
  Pruef "Knopf sagt dasselbe"        ($BtnDelete.Content -eq 'Löschen') $BtnDelete.Content
}

$trash = @($GridSnaps.Items | Where-Object { $_.kind -eq 'trash' })
if ($trash.Count -gt 0) {
  $GridSnaps.SelectedItem = $trash[0]
  & $auf
  # Beim Papierkorb liegen die Originaldateien - das muss der Knopf sagen.
  Pruef "bei Papierkorb: endgueltig" ($m.Items[1].Header -eq 'Endgültig löschen') $m.Items[1].Header
  Pruef "Knopf zieht mit"            ($BtnDelete.Content -eq 'Endgültig löschen') $BtnDelete.Content
} else {
  "  (kein Papierkorb-Eintrag herstellbar - Teil uebersprungen)"
}

"--- Papierkorb-Filter ---"
# Der Filter ist dreiwertig und wird ueber den Index ausgewertet, nicht ueber den
# angezeigten Text - sonst braeche er in der englischen Oberflaeche.
$CmbTrash.SelectedIndex = 0; Update-SnapshotGrid
$alle = @($GridSnaps.Items).Count
$mitTrash = @($GridSnaps.Items | Where-Object { $_.kind -eq 'trash' }).Count
Pruef "mit anzeigen: Papierkorb dabei" ($mitTrash -gt 0) $mitTrash

$CmbTrash.SelectedIndex = 1; Update-SnapshotGrid
Pruef "ausblenden: kein Papierkorb"  (@($GridSnaps.Items | Where-Object { $_.kind -eq 'trash' }).Count -eq 0)
Pruef "ausblenden: Rest bleibt"      (@($GridSnaps.Items).Count -eq ($alle - $mitTrash)) @($GridSnaps.Items).Count

$CmbTrash.SelectedIndex = 2; Update-SnapshotGrid
Pruef "nur Papierkorb: nichts sonst" (@($GridSnaps.Items | Where-Object { $_.kind -ne 'trash' }).Count -eq 0)
Pruef "nur Papierkorb: alle dabei"   (@($GridSnaps.Items).Count -eq $mitTrash) @($GridSnaps.Items).Count

$CmbTrash.SelectedIndex = 0; Update-SnapshotGrid
Pruef "zurueck auf alles"            (@($GridSnaps.Items).Count -eq $alle)

"--- Mehrfachauswahl ---"
# Den Papierkorb leert man ueber Filter plus Mehrfachauswahl, nicht ueber
# einen eigenen Knopf. Also muss die Liste mehrere Zeilen zulassen.
Pruef "Liste erlaubt mehrere Zeilen" ($GridSnaps.SelectionMode -eq 'Extended') $GridSnaps.SelectionMode

$CmbTrash.SelectedIndex = 2; Update-SnapshotGrid    # nur Papierkorb
$GridSnaps.SelectAll()
$markiert = @(Get-SelectedSnapshotRecords)
Pruef "SelectAll erfasst alle"       ($markiert.Count -eq @($GridSnaps.Items).Count) $markiert.Count
Pruef "nur Papierkorb markiert"      (@($markiert | Where-Object { $_.kind -ne 'trash' }).Count -eq 0)
Update-DeleteButtonLabel
Pruef "Knopf sagt endgueltig"        ($BtnDelete.Content -like 'Endgültig löschen*') $BtnDelete.Content

$CmbTrash.SelectedIndex = 0; Update-SnapshotGrid
$GridSnaps.SelectAll()
$alleM = @(Get-SelectedSnapshotRecords)
Update-DeleteButtonLabel
# Gemischte Auswahl: nicht "endgueltig", denn es sind auch gewoehnliche
# Sicherungen dabei - aber die Anzahl muss dranstehen.
Pruef "gemischt: nicht endgueltig"   ($BtnDelete.Content -notlike 'Endgültig*') $BtnDelete.Content
Pruef "Knopf nennt die Anzahl"       ($BtnDelete.Content -like "*($($alleM.Count))*") $BtnDelete.Content
$GridSnaps.UnselectAll()

"--- Suche ---"
# Whatever is typed is searched for as it is. A "[" used to end the program.
# Gesucht wird genau das Eingetippte. Ein "[" beendete frueher das Programm.
foreach ($zeichen in '[', ']', '*', '?', '`') {
  try { $TxtSearch.Text = $zeichen; $fehlertext = '' } catch { $fehlertext = $_.Exception.Message }
  Pruef "Suche nach $zeichen geht"   ($fehlertext -eq '') $fehlertext
}
$TxtSearch.Text = '*'
Pruef "* ist kein Platzhalter"       (@($GridSnaps.Items).Count -eq 0) @($GridSnaps.Items).Count
$TxtSearch.Text = 'testBARB'
$treffer = @($GridSnaps.Items)
Pruef "Gross und klein ist egal"     ($treffer.Count -gt 0 -and @($treffer | Where-Object { $_.char -ne 'TestBarb' }).Count -eq 0) $treffer.Count
$TxtSearch.Text = ''
Pruef "leere Suche zeigt alles"      (@($GridSnaps.Items).Count -eq $alle) @($GridSnaps.Items).Count

"--- Warnung unten rechts ---"
# Switching to the window checks again whether the game is running.
# Beim Wechsel zum Fenster wird neu geprueft, ob das Spiel laeuft.
$wechsel = [System.Windows.Window].GetMethod('OnActivated', [System.Reflection.BindingFlags]'Instance,NonPublic')
Pruef "ohne D2R keine Warnung"       ($TxtWarn.Text -eq '') $TxtWarn.Text
function Test-D2RRunning { $true }
$null = $wechsel.Invoke($win, @([System.EventArgs]::Empty))
Pruef "D2R gestartet: Warnung da"    ($TxtWarn.Text -like 'D2R läuft*') $TxtWarn.Text
function Test-D2RRunning { $false }
$null = $wechsel.Invoke($win, @([System.EventArgs]::Empty))
Pruef "D2R beendet: Warnung weg"     ($TxtWarn.Text -eq '') $TxtWarn.Text

""
"ERGEBNIS: $ok bestanden, $fail fehlgeschlagen"
if ($fail -gt 0) { exit 1 }
'@

# Startsperre, Einzelinstanz und das Anzeigen des Fensters muessen raus, sonst
# wartet der Lauf auf einen Klick.
#
# The check for a running game is replaced as well, as in Test-Sandbox.ps1: this
# run never touches real save games, so it may run while someone is playing.
# Auch die Pruefung auf ein laufendes Spiel wird ersetzt, wie in Test-Sandbox.ps1:
# dieser Lauf fasst keine echten Spielstaende an und darf deshalb laufen, waehrend
# jemand spielt.
$d = Join-Path $env:TEMP ('d2r-uipruef-' + [guid]::NewGuid().ToString('N').Substring(0,8))
New-Item -ItemType Directory -Path $d -Force | Out-Null
try {
    $ohneFenster = $src.Replace('[void]$win.ShowDialog()', '# aus').
                        Replace('if (Confirm-Disclaimer) {', 'if ($true) {').
                        Replace('if (-not (Enter-EinzelInstanz)) {', 'if ($false) {').
                        Replace('[bool](Get-Process -Name ''D2R'' -ErrorAction SilentlyContinue)', '$false')
    [System.IO.File]::WriteAllText((Join-Path $d 'D2RCharBackupManager.ps1'), $ohneFenster + $probe, $enc)

    # Gegen die Sandbox, niemals gegen echte Spielstaende oder Sicherungen:
    # dieser Lauf legt bei Bedarf einen Papierkorb-Eintrag an, loescht also Dateien.
    @{ SavePath   = (Join-Path $sandbox 'saves')
       BackupPath = (Join-Path $sandbox 'backup')
       Language   = 'de'
       View       = @{ HideAuto = $true; TrashFilter = 1; HidePark = $true; OnlySelected = $true } } | ConvertTo-Json | Set-Content (Join-Path $d 'config.json') -Encoding UTF8

    & powershell.exe -NoProfile -ExecutionPolicy Bypass -Sta -File (Join-Path $d 'D2RCharBackupManager.ps1') 2>&1
} finally {
    [System.IO.Directory]::Delete($d, $true)
}
