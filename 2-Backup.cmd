@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Backup.ps1" %*
pause
