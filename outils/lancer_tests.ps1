# Lance les tests d'Age of Serenity un par un et écrit un résumé dans journaux_tests\<date_heure>\resume.txt
param([string]$Godot = "")
$ErrorActionPreference = "Continue"
$racine = Split-Path -Parent $PSScriptRoot
if ($Godot -eq "") {
    $cands = @(Get-Command "godot*" -ErrorAction SilentlyContinue | ForEach-Object { $_.Source })
    $cands += @(Get-ChildItem -Path "C:\Godot" -Filter "Godot_v4.7*_console.exe" -ErrorAction SilentlyContinue | ForEach-Object { $_.FullName })
    if ($cands.Count -eq 0) { Write-Host "Godot introuvable. Relancez avec le chemin : LANCER_TESTS.bat `"C:\...\Godot_v4.7.2-stable_win64_console.exe`""; exit 1 }
    $Godot = $cands[0]
}
$tests = @("test_referentiel", "test_controle", "test_monde", "test_vue_monde")
$dossier = Join-Path $racine ("journaux_tests\" + (Get-Date -Format "yyyy-MM-dd_HH-mm-ss"))
New-Item -ItemType Directory -Force -Path $dossier | Out-Null
$resume = @()
Write-Host "Import du projet..."
& $Godot --headless --path $racine --import *> (Join-Path $dossier "import.txt")
foreach ($t in $tests) {
    Write-Host "== $t"
    $journal = Join-Path $dossier "$t.txt"
    & $Godot --headless --path $racine -s "res://outils/tests/$t.gd" *> $journal
    $code = $LASTEXITCODE
    Get-Content $journal | Select-String "TEST |RÉSUMÉ" | ForEach-Object { Write-Host $_.Line }
    $ligne = (Get-Content $journal | Select-String "RÉSUMÉ" | Select-Object -Last 1)
    if ($ligne) { $resume += $ligne.Line } else { $resume += "$t : pas de résumé (code $code), voir $t.txt" }
}
$resume | Set-Content -Encoding UTF8 (Join-Path $dossier "resume.txt")
Write-Host ""
Write-Host "Résumé :"
$resume | ForEach-Object { Write-Host $_ }
Write-Host "Journaux : $dossier"
