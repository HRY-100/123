# Pack de textures réalistes (ambientCG, licence CC0) pour le city builder — version Windows.
# Équivalent PowerShell de tex_pack.sh (Termux), qui reste dans le dossier pour mémoire.
# Télécharge chaque matériau en 1K, copie couleur / relief / rugosité au bon endroit
# du projet et écrit les fichiers .import (mipmaps ; compression adaptée).
#
# Utilisation (PowerShell, depuis n'importe quel dossier) :
#   powershell -ExecutionPolicy Bypass -File outils\tex_pack.ps1 -Projet "C:\chemin\vers\cb-1"
# Sans -Projet, le dossier parent de outils\ est pris comme racine du projet.
param(
    [string]$Projet = (Split-Path -Parent $PSScriptRoot)
)
$ErrorActionPreference = "Stop"
$P = (Resolve-Path $Projet).Path
$T = Join-Path $env:TEMP "tex_dl"
New-Item -ItemType Directory -Force -Path $T | Out-Null
$Utf8 = New-Object System.Text.UTF8Encoding($false)   # UTF-8 sans BOM, comme Godot

function Write-Import([string]$Res, [int]$Mode, [int]$Normal) {
    # $Res = chemin res://, $Mode = compression (0 sans perte, 2 VRAM), $Normal = 1 si normal map
    $rel = $Res.Substring("res://".Length) -replace "/", "\"
    $txt = @"
[remap]

importer="texture"
type="CompressedTexture2D"

[deps]

source_file="$Res"

[params]

compress/mode=$Mode
compress/high_quality=false
compress/lossy_quality=0.7
compress/hdr_compression=1
compress/normal_map=$Normal
compress/channel_pack=0
mipmaps/generate=true
mipmaps/limit=-1
roughness/mode=0
process/fix_alpha_border=true
process/size_limit=0
detect_3d/compress_to=1
"@
    [System.IO.File]::WriteAllText((Join-Path $P "$rel.import"), ($txt -replace "`r`n", "`n") + "`n", $Utf8)
}

function Get-Material([string]$Id, [string]$Dst, [int]$Mode) {
    # $Id = identifiant ambientCG, $Dst = dossier sous textures/, $Mode = compression
    Write-Host "-> $Id ($Dst)"
    $zip = Join-Path $T "$Id.zip"
    $tmp = Join-Path $T $Id
    $out = Join-Path $P ("textures\" + ($Dst -replace "/", "\"))
    Invoke-WebRequest -UseBasicParsing -Uri "https://ambientcg.com/get?file=${Id}_1K-JPG.zip" -OutFile $zip
    if (Test-Path $tmp) { Remove-Item -Recurse -Force $tmp }
    New-Item -ItemType Directory -Force -Path $tmp, $out | Out-Null
    Expand-Archive -Force -Path $zip -DestinationPath $tmp
    Copy-Item -Force (Get-ChildItem $tmp -Filter "*_Color.jpg" | Select-Object -First 1).FullName (Join-Path $out "albedo.jpg")
    Copy-Item -Force (Get-ChildItem $tmp -Filter "*_NormalGL.jpg" | Select-Object -First 1).FullName (Join-Path $out "normal.jpg")
    $rough = Get-ChildItem $tmp -Filter "*_Roughness.jpg" | Select-Object -First 1
    if ($rough) { Copy-Item -Force $rough.FullName (Join-Path $out "rough.jpg") }
    Write-Import "res://textures/$Dst/albedo.jpg" $Mode 0
    Write-Import "res://textures/$Dst/normal.jpg" $Mode 1
    if ($rough) { Write-Import "res://textures/$Dst/rough.jpg" $Mode 0 }
    Write-Host "   ok"
}

# Sol (HTerrain relit les pixels : textures sans perte).
Get-Material Grass004 terrain/grass 0
Get-Material Rock064 terrain/rock 0
Get-Material Ground108 terrain/sand 0
Get-Material Snow015 terrain/snow 0
# Façades et toits (compression VRAM).
Get-Material Bricks105 facade_brick 2
Get-Material Plaster001 facade_plaster 2
Get-Material RoofingTiles013A roof_tile 2
Write-Host "Terminé. Rouvre le projet dans Godot pour importer les textures."
