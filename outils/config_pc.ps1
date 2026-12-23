# Réglages Windows pour que CITÉ tourne sur la carte NVIDIA, en performances maximales.
# Ne modifie ni le jeu, ni le projet, ni le panneau NVIDIA. Tout est annulable avec -Annuler.
#
# Ce que fait le script :
#   1. Affiche la carte graphique et la version du pilote (lecture seule).
#   2. Demande à Windows d'utiliser la carte « hautes performances » (NVIDIA) pour Godot
#      (les deux versions, normale et console) et pour export\AgeOfSerenity.exe.
#   3. Active le mode d'alimentation « Performances élevées ».
#   L'état d'avant est noté dans outils\config_pc_avant.txt, pour pouvoir revenir en arrière.
#
# Utilisation (PowerShell, depuis le dossier du projet) :
#   powershell -ExecutionPolicy Bypass -File outils\config_pc.ps1 -Godot "C:\chemin\Godot_v4.7.2-stable_win64_console.exe"
#   powershell -ExecutionPolicy Bypass -File outils\config_pc.ps1 -Annuler
# Sans -Godot, le script cherche Godot 4.7 dans Téléchargements et sur le Bureau.
# Pas besoin des droits administrateur.
param(
    [string]$Godot = "",
    [switch]$Annuler
)
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Projet = Split-Path -Parent $PSScriptRoot
$Cle = "HKCU:\Software\Microsoft\DirectX\UserGpuPreferences"
$Memo = Join-Path $PSScriptRoot "config_pc_avant.txt"
$HautePerf = "8c5e7fda-e8bf-4a96-9a85-a6e23a8c635c"   # mode « Performances élevées » de Windows
$Absent = "<absent>"

function Plan-Actif {
    $t = (powercfg /getactivescheme) -join " "
    if ($t -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") { return $Matches[1] }
    return ""
}

# ---------- Annulation ----------
if ($Annuler) {
    if (-not (Test-Path $Memo)) { Write-Host "Rien à annuler : $Memo n'existe pas."; exit 0 }
    foreach ($l in Get-Content $Memo -Encoding UTF8) {
        $p = $l -split "\|", 3
        if ($p[0] -eq "gpu") {
            if ($p[2] -eq $Absent) { Remove-ItemProperty -Path $Cle -Name $p[1] -ErrorAction SilentlyContinue }
            else { Set-ItemProperty -Path $Cle -Name $p[1] -Value $p[2] }
            Write-Host "Carte graphique : réglage d'origine remis pour $($p[1])"
        } elseif ($p[0] -eq "plan" -and $p[1] -ne "") {
            powercfg /setactive $p[1] | Out-Null
            Write-Host "Alimentation : mode d'origine remis ($($p[1]))"
        }
    }
    Remove-Item $Memo
    Write-Host "Annulation terminée."
    exit 0
}

# ---------- 1. Carte graphique et pilote (lecture seule) ----------
Write-Host "== Cartes graphiques =="
foreach ($v in Get-CimInstance Win32_VideoController) {
    $date = if ($v.DriverDate) { $v.DriverDate.ToString("yyyy-MM-dd") } else { "?" }
    Write-Host ("  {0} : pilote {1} du {2}" -f $v.Name, $v.DriverVersion, $date)
}

# ---------- 2. Programmes à mettre sur la carte NVIDIA ----------
$progs = New-Object System.Collections.Generic.List[string]
if ($Godot -ne "" -and -not (Test-Path $Godot -PathType Leaf)) {
    Write-Host "Godot introuvable à l'adresse donnée : $Godot"
    if ($Godot -like "*.zip\*") { Write-Host "  (ce chemin est à l'intérieur d'un .zip : il faut le chemin du fichier décompressé)" }
    Write-Host "  Recherche automatique dans Téléchargements et sur le Bureau..."
    $Godot = ""
}
if ($Godot -ne "") {
    $progs.Add((Resolve-Path $Godot).Path)
} else {
    foreach ($d in @((Join-Path $env:USERPROFILE "Downloads"), [Environment]::GetFolderPath("Desktop"))) {
        if (Test-Path $d) {
            Get-ChildItem -Path $d -Recurse -Depth 2 -File -Filter "Godot_v4.7*win64*.exe" -ErrorAction SilentlyContinue |
                ForEach-Object { $progs.Add($_.FullName) }
        }
    }
}
# La version normale et la version console de Godot vont ensemble.
foreach ($g in @($progs)) {
    $autre = if ($g -like "*_console.exe") { $g -replace "_console\.exe$", ".exe" } else { $g -replace "\.exe$", "_console.exe" }
    if ((Test-Path $autre -PathType Leaf) -and -not $progs.Contains($autre)) { $progs.Add($autre) }
}
if ($progs.Count -eq 0) { Write-Host "Godot introuvable : relancez avec -Godot ""chemin\vers\Godot_v4.7.2-stable_win64_console.exe""." }
$progs.Add((Join-Path $Projet "export\AgeOfSerenity.exe"))   # même s'il n'est pas encore exporté

$premier = -not (Test-Path $Memo)
$notes = New-Object System.Collections.Generic.List[string]
if (-not (Test-Path $Cle)) { New-Item -Path $Cle -Force | Out-Null }
Write-Host "== Carte hautes performances (NVIDIA) =="
foreach ($p in $progs) {
    $avant = (Get-ItemProperty -Path $Cle -Name $p -ErrorAction SilentlyContinue).$p
    if ($premier) { $notes.Add("gpu|$p|" + $(if ($avant) { $avant } else { $Absent })) }
    Set-ItemProperty -Path $Cle -Name $p -Value "GpuPreference=2;"
    Write-Host "  $p"
}

# ---------- 3. Alimentation ----------
Write-Host "== Alimentation =="
$planAvant = Plan-Actif
if ($premier) { $notes.Add("plan|$planAvant|") }
try {
    $guid = $HautePerf
    if (-not ((powercfg /list) -join " ").Contains($HautePerf)) {
        $t = (powercfg /duplicatescheme $HautePerf) -join " "
        if ($t -match "([0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12})") { $guid = $Matches[1] }
    }
    powercfg /setactive $guid | Out-Null
    if ((Plan-Actif) -eq $guid) { Write-Host "  Mode « Performances élevées » activé." }
    else { throw "non activé" }
} catch {
    Write-Host "  Ce PC n'accepte pas ce mode. À régler à la main : Paramètres > Système > Alimentation > Mode d'alimentation > Meilleures performances."
}

if ($premier) { $notes | Set-Content -Path $Memo -Encoding UTF8 }
Write-Host ""
Write-Host "Terminé. Fermez et relancez Godot pour que le changement de carte compte."
Write-Host "Pour revenir en arrière : powershell -ExecutionPolicy Bypass -File outils\config_pc.ps1 -Annuler"
