@echo off
title Infinite Path of the Diabolic Exile
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0launcher.ps1"
if errorlevel 1 pause
