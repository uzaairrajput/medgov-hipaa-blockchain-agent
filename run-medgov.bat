@echo off
title MedGov (port 8000)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0run-medgov.ps1"
pause
