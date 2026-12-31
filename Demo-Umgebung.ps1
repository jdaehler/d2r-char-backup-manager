# Builds a folder with invented characters and backups for trying out the program
# without touching your own save games.
#
#   powershell.exe -ExecutionPolicy Bypass -File Demo-Umgebung.ps1
#
# Then double-click "Start Demo.cmd" in the new folder. By default it is
# %TEMP%\D2R-Demo, -Ziel chooses another folder. An existing folder is only deleted
# and built again if it is empty or a demo built by this script; any other folder is
# left alone. -DryRun shows what would happen.
#
# Baut einen Ordner mit erfundenen Charakteren und Sicherungen, um das Programm
# auszuprobieren, ohne die eigenen Spielstaende anzufassen.
#
# Danach im neuen Ordner "Start Demo.cmd" doppelklicken. Standard ist
# %TEMP%\D2R-Demo, mit -Ziel ein anderer Ordner. Einen vorhandenen Ordner loescht das
# Skript nur, wenn er leer ist oder eine von ihm gebaute Demo enthaelt; jeden anderen
# laesst es in Ruhe. -DryRun zeigt nur, was passieren wuerde.

param(
    # Zielordner.
    [string]$Ziel = (Join-Path $env:TEMP 'D2R-Demo'),

    # Oberflaeche auf Deutsch statt Englisch.
    [switch]$Deutsch,

    # Nur anzeigen, was passieren wuerde.
    [switch]$DryRun
)

$ErrorActionPreference = 'Stop'

$Basis   = $PSScriptRoot
$Quelle  = Join-Path $Basis 'D2RCharBackupManager.ps1'
$Sprache = if ($Deutsch) { 'de' } else { 'en' }

if (-not (Test-Path -LiteralPath $Quelle)) { throw "Program file not found / Programmdatei nicht gefunden: $Quelle" }

# Full path without "..", with a single backslash at the end, so that two paths can
# be compared by their beginning.
# Voller Pfad ohne "..", mit genau einem Schraegstrich am Ende: so lassen sich zwei
# Pfade am Anfang vergleichen.
function ConvertTo-FullPath([string]$Path) {
    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Path)
    [System.IO.Path]::GetFullPath($full).TrimEnd('\') + '\'
}

# Returns why a folder must not be used, or nothing if it may.
# Liefert den Grund, warum ein Ordner nicht benutzt werden darf, sonst nichts.
function Get-TargetProblem([string]$Target, [string[]]$Protected) {
    foreach ($p in $Protected) {
        $p = ConvertTo-FullPath $p
        # Inside a protected folder, or a folder that contains one.
        # In einem geschuetzten Ordner, oder ein Ordner, der einen enthaelt.
        if ($Target.StartsWith($p, 'OrdinalIgnoreCase') -or $p.StartsWith($Target, 'OrdinalIgnoreCase')) {
            return "This folder is protected: $p", "Dieser Ordner ist geschützt: $p"
        }
    }

    $folder = $Target.TrimEnd('\')
    if (Test-Path -LiteralPath $folder -PathType Leaf) {
        return 'This is a file, not a folder.', 'Das ist eine Datei, kein Ordner.'
    }
    if (Test-Path -LiteralPath $folder) {
        $isEmpty = @(Get-ChildItem -LiteralPath $folder -Force).Count -eq 0
        $isDemo  = (Test-Path -LiteralPath (Join-Path $folder '_LIESMICH-DEMO.txt') -PathType Leaf) -and
                   (Test-Path -LiteralPath (Join-Path $folder 'Start Demo.cmd') -PathType Leaf)
        if (-not $isEmpty -and -not $isDemo) {
            return 'The folder is not empty and was not built by this script.',
                   'Der Ordner ist nicht leer und stammt nicht von diesem Skript.'
        }
    }
}

$target  = ConvertTo-FullPath $Ziel
$problem = @(Get-TargetProblem $target @($Basis, (Join-Path $env:USERPROFILE 'Saved Games')))
if ($problem.Count -gt 0) {
    Write-Host ''
    Write-Host "  Stopped, nothing was changed: $Ziel" -ForegroundColor Red
    Write-Host "  $($problem[0])"
    Write-Host ''
    Write-Host "  Abgebrochen, es wurde nichts geändert: $Ziel" -ForegroundColor Red
    Write-Host "  $($problem[1])"
    Write-Host ''
    exit 1
}
$Ziel = $target.TrimEnd('\')

$saves  = Join-Path $Ziel 'saves'
$backup = Join-Path $Ziel 'backup'

if ($DryRun) {
    Write-Host ''
    Write-Host '  DRY RUN - nothing is written.'
    Write-Host ''
    Write-Host "  Would $(if (Test-Path -LiteralPath $Ziel) { 'delete and rebuild' } else { 'create            ' })       : $Ziel"
    Write-Host "  Save folder in it              : $saves"
    Write-Host "  Backup folder in it            : $backup"
    Write-Host "  Copy of the program from       : $Quelle"
    Write-Host "  Language                       : $Sprache"
    Write-Host ''
    Write-Host '  16 active and 4 parked characters, plus 21 backups.'
    Write-Host '  Your own save games are not touched.'
    Write-Host ''
    Write-Host '  TROCKENLAUF - es wird nichts geschrieben.'
    Write-Host ''
    Write-Host "  Würde $(if (Test-Path -LiteralPath $Ziel) { 'löschen und neu anlegen' } else { 'neu anlegen             ' }) : $Ziel"
    Write-Host "  Darin Spielstand-Ordner        : $saves"
    Write-Host "  Darin Backup-Ordner            : $backup"
    Write-Host "  Programmkopie aus              : $Quelle"
    Write-Host "  Sprache                        : $Sprache"
    Write-Host ''
    Write-Host '  16 aktive und 4 geparkte Charaktere, dazu 21 Sicherungen.'
    Write-Host '  Die eigenen Spielstände werden nicht angefasst.'
    Write-Host ''
    return
}

if (Test-Path -LiteralPath $Ziel) { Remove-Item -LiteralPath $Ziel -Recurse -Force }
New-Item -ItemType Directory -Path $saves, $backup -Force | Out-Null
Add-Type -AssemblyName PresentationFramework -EA SilentlyContinue

# --- Starter und Hinweis ----------------------------------------------------
# First of all: these two files tell the next run that the folder is a demo, even if
# this run is interrupted.
# Zuerst: an diesen beiden Dateien erkennt der naechste Lauf, dass der Ordner eine
# Demo ist, auch wenn dieser Lauf abbricht.
$cmd = @"
@echo off
rem Starts the program with the invented data in this folder.
rem Startet das Programm mit den erfundenen Daten in diesem Ordner.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Sta -WindowStyle Hidden -File "%~dp0D2RCharBackupManager.ps1"
"@
[System.IO.File]::WriteAllText((Join-Path $Ziel 'Start Demo.cmd'), $cmd, (New-Object System.Text.ASCIIEncoding))

$hinweis = @"
DEMO
====

Everything in this folder is invented, the characters as well as the backups. The
program in here works on this folder only.

  Start Demo.cmd    starts the program with the invented data
  saves\            the invented save games, including _Projekte\ (parked characters)
  backup\           ready-made backups with labels, tags and notes

Meant for trying things out. The whole folder can be deleted afterwards.
The notice about liability counts as accepted here.

----------------------------------------------------------------------------

Alles in diesem Ordner ist erfunden, die Charaktere wie die Sicherungen. Das
Programm hier drin arbeitet nur mit diesem Ordner.

  Start Demo.cmd    startet das Programm mit den erfundenen Daten
  saves\            die erfundenen Spielstände, auch _Projekte\ (geparkte Charaktere)
  backup\           fertige Sicherungen mit Labels, Tags und Notizen

Gedacht zum Ausprobieren. Der ganze Ordner kann danach gelöscht werden.
Der Haftungshinweis gilt hier als bestätigt.
"@
[System.IO.File]::WriteAllText((Join-Path $Ziel '_LIESMICH-DEMO.txt'), $hinweis, (New-Object System.Text.UTF8Encoding($true)))

# --- erfundene Spielstaende ------------------------------------------------
# Aufbau des .d2s-Kopfes siehe D2RCharBackupManager.ps1, Abschnitt
# ".d2s Header lesen". Fuer die Anzeige genuegen Magic,
# Version, Status, Klasse, Level und der Zeitstempel.
function New-DemoSave {
    param([string]$Pfad, [int]$Klasse, [int]$Level, [int]$Status, [datetime]$LastPlayed)
    $b = New-Object byte[] 192
    [BitConverter]::GetBytes([uint32]2857740885).CopyTo($b, 0)
    [BitConverter]::GetBytes([uint32]105).CopyTo($b, 4)
    [BitConverter]::GetBytes([uint32]192).CopyTo($b, 8)
    $base = 0x14
    $b[$base] = $Status; $b[$base+4] = $Klasse; $b[$base+5] = 0x10; $b[$base+6] = 0x1E; $b[$base+7] = $Level
    [BitConverter]::GetBytes([uint32]([DateTimeOffset]::new($LastPlayed).ToUnixTimeSeconds())).CopyTo($b, $base+12)
    [System.IO.File]::WriteAllBytes($Pfad, $b)
}

# Invented points in time: t days ago, in the evening, a different minute for each.
# Erfundene Zeitpunkte: vor t Tagen, abends, jeder zu einer anderen Minute.
$today = [datetime]::Today
function Get-DemoTime([int]$DaysAgo, [int]$Index) {
    $today.AddDays(-$DaysAgo).AddHours(17 + ($Index * 5) % 6).AddMinutes(($Index * 23 + 7) % 60).AddSeconds(($Index * 37 + 11) % 60)
}

$aktiv = @(
    @{n='Ironhide';    k=4; l=92; s=0x20; t=1;  label='Level 90 reached'}
    @{n='Frostbite';   k=1; l=88; s=0x20; t=2;  label='Trade backup'}
    @{n='Nightshade';  k=2; l=76; s=0x20; t=3;  label='Before respec'}
    @{n='Sunhammer';   k=3; l=99; s=0x20; t=4;  label='Level 99 reached'}
    @{n='Stormcaller'; k=0; l=64; s=0x20; t=6;  label='Before patch'}
    @{n='Ashwalker';   k=5; l=41; s=0x20; t=7;  label='New build'}
    @{n='Silentblade'; k=6; l=57; s=0x24; t=9;  label='Trade backup'}
    @{n='Hollowvoice'; k=7; l=33; s=0x20; t=11; label='Act 5 done'}
    @{n='Ravenclaw';   k=2; l=84; s=0x20; t=13; label='Before Ubers'}
    @{n='Thornfield';  k=3; l=71; s=0x24; t=15; label='After Baal run'}
    @{n='Glacierborn'; k=1; l=95; s=0x20; t=18; label='Level 95 reached'}
    @{n='Wolfsbane';   k=5; l=60; s=0x20; t=22; label='Before patch'}
    @{n='Quickstrike'; k=6; l=48; s=0x20; t=26; label='New build'}
    @{n='Longbow';     k=0; l=79; s=0x20; t=31; label='Good items'}
    @{n='Warbringer';  k=4; l=66; s=0x24; t=38; label='After Baal run'}
    @{n='Duskcaller';  k=7; l=52; s=0x20; t=45; label='Before respec'}
)
$index = 0
foreach ($a in $aktiv) {
    $a.played = Get-DemoTime $a.t $index; $index++
    New-DemoSave (Join-Path $saves "$($a.n).d2s") $a.k $a.l $a.s $a.played
    foreach ($e in '.ctl','.key','.ma0','.map') { [System.IO.File]::WriteAllText((Join-Path $saves "$($a.n)$e"), ('x' * 900)) }
}
foreach ($n in 'ModernSharedStashSoftCoreV2','ModernSharedStashHardCoreV2') {
    [System.IO.File]::WriteAllText((Join-Path $saves "$n.d2i"), ('s' * 4100))
}
[System.IO.File]::WriteAllText((Join-Path $saves 'Settings.json'), '{ "demo": true }')
foreach ($f in 'loot','endgame') { [System.IO.File]::WriteAllText((Join-Path $saves "$f.fltr"), 'demo') }

$geparkt = @(
    @{n='Grimward';  k=3; l=99; s=0x20; t=210; p='Old heroes'}
    @{n='Emberfall'; k=1; l=99; s=0x20; t=260; p='Old heroes'}
    @{n='Deadeye';   k=0; l=44; s=0x24; t=95;  p='Hardcore run'}
    @{n='Ironmaw';   k=4; l=38; s=0x24; t=110; p='Hardcore run'}
)
foreach ($g in $geparkt) {
    $g.played = Get-DemoTime $g.t $index; $index++
    New-DemoSave (Join-Path $saves "$($g.n).d2s") $g.k $g.l $g.s $g.played
    foreach ($e in '.ctl','.key','.ma0','.map') { [System.IO.File]::WriteAllText((Join-Path $saves "$($g.n)$e"), ('x' * 900)) }
}

# --- Programmkopie ----------------------------------------------------------
# Der Mutex bekommt einen eigenen Namen, sonst laesst sich die Demo nicht
# starten, solange das echte Programm offen ist - und umgekehrt.
$text = [System.IO.File]::ReadAllText($Quelle)
$text = $text.Replace("'D2RCharBackupManager.Einzelinstanz'", "'D2RCharBackupManager.Demo'")
$demoSkript = Join-Path $Ziel 'D2RCharBackupManager.ps1'
[System.IO.File]::WriteAllText($demoSkript, $text, (New-Object System.Text.UTF8Encoding($true)))

foreach ($d in 'ANLEITUNG.md','INSTRUCTIONS.md','LICENSE') {
    $q = Join-Path $Basis $d
    if (Test-Path -LiteralPath $q) { Copy-Item -LiteralPath $q -Destination $Ziel -Force }
}

# --- Konfiguration ----------------------------------------------------------
# Der Haftungshinweis gilt in der Demo als bestaetigt.
# Die Fassungsnummer aus der Programmdatei lesen, damit sie nicht auseinanderlaeuft.
$fassung = 1
$m = [regex]::Match($text, '\$script:DisclaimerVersion\s*=\s*(\d+)')
if ($m.Success) { $fassung = [int]$m.Groups[1].Value }

@{
    SavePath   = $saves
    BackupPath = $backup
    Language   = $Sprache
    Disclaimer = @{ Version = $fassung; AcceptedAt = $today.AddDays(-60).AddHours(19).ToString('o'); AppVersion = 'demo' }
} | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath (Join-Path $Ziel 'config.json') -Encoding UTF8

# --- Sicherungen anlegen ----------------------------------------------------
# Die Funktionen des Programms benutzen statt die Ordner von Hand zu bauen: so
# entsteht dieselbe Ablage wie im echten Betrieb, samt _INFO.txt und index.json.
$ast = [System.Management.Automation.Language.Parser]::ParseFile($demoSkript, [ref]$null, [ref]$null)
foreach ($a in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.AssignmentStatementAst]}, $false)) {
    if ($a.Left.Extent.Text -match '^\$script:(ExcludedExtensions|DefaultClassNames|AppName|AppVersion|TextsEn)$') {
        Invoke-Expression $a.Extent.Text
    }
}
foreach ($f in $ast.FindAll({param($n) $n -is [System.Management.Automation.Language.FunctionDefinitionAst]}, $false)) {
    Invoke-Expression $f.Extent.Text
}
$script:Config = [pscustomobject]@{
    SavePath = $saves; BackupPath = $backup; Language = $Sprache; ClassNames = $script:DefaultClassNames
}
Import-Index

# Time and game check belong to the demo: backups get invented times, and a game that
# happens to be running does not change them.
# Uhrzeit und Spielpruefung gehoeren zur Demo: die Sicherungen bekommen erfundene
# Zeiten, und ein gerade laufendes Spiel veraendert sie nicht.
function Get-Date { param([string]$Format) if ($Format) { $script:DemoNow.ToString($Format) } else { $script:DemoNow } }
function Test-D2RRunning { $false }

# Parked with the program's own function, so each of them gets its backup first.
# Geparkt mit der Funktion des Programms, damit jeder vorher seine Sicherung bekommt.
foreach ($g in $geparkt) {
    $script:DemoNow = $g.played.AddMinutes(12)
    $null = Move-CharacterToProject -CharName $g.n -Project $g.p
}

$tag   = @('manual','weekly','milestone')
$notiz = @('', 'runes moved to stash', '', 'looks stable', '', '', 'keep this one', '')
$i = 0
foreach ($a in $aktiv) {
    $script:DemoNow = $a.played.AddMinutes(9 + ($i * 7) % 20)
    $null = New-Snapshot -Kind char -CharName $a.n -Label $a.label `
                         -Tags @($tag[$i % $tag.Count]) -Note $notiz[$i % $notiz.Count]
    $i++
}
$script:DemoNow = $today.AddDays(-1).AddHours(22).AddMinutes(41).AddSeconds(8)
$null = New-Snapshot -Kind full -Label 'Full folder before patch 2.8' -Tags @('manual','patch')

$counts = @(Get-Characters).Count, @(Get-ParkedCharacters).Count, @(Get-ProjectNames).Count, @($script:Index.snapshots).Count
Write-Host ''
Write-Host "  The demo is ready: $Ziel"
Write-Host ''
Write-Host "    Language           : $Sprache"
Write-Host "    Active characters  : $($counts[0])"
Write-Host "    Parked characters  : $($counts[1]) in $($counts[2]) projects"
Write-Host "    Backups            : $($counts[3])"
Write-Host ''
Write-Host '  To start it:'
Write-Host "    $(Join-Path $Ziel 'Start Demo.cmd')"
Write-Host ''
Write-Host "  Die Demo ist fertig: $Ziel"
Write-Host ''
Write-Host "    Sprache            : $Sprache"
Write-Host "    aktive Charaktere  : $($counts[0])"
Write-Host "    geparkte Charaktere: $($counts[1]) in $($counts[2]) Projekten"
Write-Host "    Sicherungen        : $($counts[3])"
Write-Host ''
Write-Host '  Zum Starten:'
Write-Host "    $(Join-Path $Ziel 'Start Demo.cmd')"
Write-Host ''
