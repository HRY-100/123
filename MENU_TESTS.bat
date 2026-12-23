@echo off
rem Menu des tests de CITÉ (outils\menu_tests.ps1). Double-cliquer ce fichier.
rem Pour donner le chemin de Godot : MENU_TESTS.bat "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
chcp 65001 >nul
cd /d "%~dp0"
if "%~1"=="" (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0outils\menu_tests.ps1"
) else (
  powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0outils\menu_tests.ps1" -Godot "%~1"
)
pause
