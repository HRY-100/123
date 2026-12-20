@echo off
rem Tests d'Age of Serenity, lancés un par un. Double-cliquer ce fichier.
rem Pour donner le chemin de Godot : LANCER_TESTS.bat "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
chcp 65001 >nul
cd /d "%~dp0"
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0outils\lancer_tests.ps1" %*
pause
