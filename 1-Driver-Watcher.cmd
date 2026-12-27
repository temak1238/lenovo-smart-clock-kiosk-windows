@echo off
rem Opens an administrator window. Keep it open.
powershell -NoProfile -Command "Start-Process powershell -Verb RunAs -ArgumentList '-NoProfile','-ExecutionPolicy','Bypass','-NoExit','-File','\"%~dp0scripts\Driver-Watcher.ps1\"'"
