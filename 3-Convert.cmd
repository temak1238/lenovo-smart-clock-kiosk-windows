@echo off
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0scripts\Convert.ps1" %*
pause
