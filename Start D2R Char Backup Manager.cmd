@echo off
rem Starts the D2R Char Backup Manager. WPF requires -Sta.
rem Startet den D2R Char Backup Manager. WPF braucht -Sta.
powershell.exe -NoProfile -ExecutionPolicy Bypass -Sta -WindowStyle Hidden -File "%~dp0D2RCharBackupManager.ps1"
if errorlevel 1 (
  echo.
  echo D2R Char Backup Manager closed with an error.
  echo Der D2R Char Backup Manager wurde mit einem Fehler beendet.
  pause
)
