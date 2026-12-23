# Menu des tests de CITÉ, pour le PC Windows du propriétaire (demande du 15 déc. 2026).
# Lance les tests du dossier outils\tests un par un, jamais en parallèle, et range les journaux
# dans journaux_tests\<date_heure>\ (un fichier par test, plus resume.txt).
#
# Lancement : double-cliquer MENU_TESTS.bat (dossier du projet), ou dans PowerShell :
#   powershell -ExecutionPolicy Bypass -File outils\menu_tests.ps1 [-Godot "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"]
#
# Important : les tests écrivent dans les emplacements de sauvegarde du jeu (ville_4.json…).
# Le menu copie d'abord vos sauvegardes dans un dossier daté (voir le message au démarrage).
# Le nom de votre compte Windows est remplacé par <utilisateur> dans les journaux.
param(
    [string]$Godot = ""
)
$ErrorActionPreference = "Continue"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Projet = Split-Path -Parent $PSScriptRoot
$Donnees = Join-Path $env:APPDATA "Godot\app_userdata\Age Of Serenity"

# --- Godot -------------------------------------------------------------------------------
if ($Godot -eq "") {
    $cands = @()
    foreach ($d in @("C:\Godot", (Join-Path $env:USERPROFILE "Downloads"), (Join-Path $env:USERPROFILE "Desktop"))) {
        if (Test-Path $d) {
            $cands += Get-ChildItem -Path $d -Recurse -Depth 2 -File -Filter "Godot_v4.7*win64_console.exe" -ErrorAction SilentlyContinue
        }
    }
    if ($cands.Count -gt 0) { $Godot = $cands[0].FullName }
}
if ($Godot -eq "" -or -not (Test-Path $Godot -PathType Leaf)) {
    Write-Host "Godot (version console) introuvable."
    Write-Host "Relancez avec : powershell -ExecutionPolicy Bypass -File outils\menu_tests.ps1 -Godot ""C:\Godot\Godot_v4.7.2-stable_win64_console.exe"""
    Read-Host "Entrée pour fermer"
    exit 1
}
$Python = $null
foreach ($n in @("python", "py")) {
    $c = Get-Command $n -ErrorAction SilentlyContinue
    if ($c -and $c.Source -notlike "*WindowsApps*") { $Python = $c.Source; break }
}

# --- Listes de tests ---------------------------------------------------------------------
$Serie = @("test_i0401", "test_i0402", "test_i0403", "test_i0404", "test_i0301", "test_i0302", "test_i0303", "test_i0304", "test_i0305", "test_socle", "test_i0101", "test_i0102", "test_i0103", "test_i0104", "test_i0107", "test_i0105",
    "test_i0106", "test_i0108", "test_i0109", "test_i0110", "test_i0111", "test_i0201", "test_i0202",
    "test_i0203", "test_i0204", "test_i0204b", "test_i0204c", "test_i0205", "test_etat", "test_run",
    "test_compat", "test_menages", "test_phase2", "test_phase3", "test_phase3b", "test_phase45", "test_audit",
    "test_i0501", "test_i0502", "test_i0503", "test_i0504", "test_i0505", "test_i0601", "test_i0602", "test_i0603", "test_i0604", "test_i0701",
    "test_i0702", "test_i0703", "test_i0704", "test_i0705", "test_i0706", "test_i0801", "test_i0802", "test_i0803", "test_i0804", "test_i0901",
    "test_v11_simulation", "test_v11_endurance",
    "test_planete", "test_fonder", "test_villes", "test_echanges", "test_systeme", "test_solaire",
    "test_sol_reel", "test_relief", "test_descente", "test_remontee", "test_zoom_joueur", "test_optimisation",
    "test_interface", "test_accueil", "test_orbite")
# Interface : fenêtres et panneaux à toutes les tailles d'écran, écran d'accueil et parcours d'une partie, mouvements des fenêtres et des boutons.
$Interface = @("test_interface", "test_accueil", "test_orbite", "test_i0111", "test_optimisation")
# Planète (10_PLANETE_ZOOM_CONTINU.md) : planète, fonder une ville, plusieurs villes, routes et échanges,
# systèmes, sol réel et terraformation, reliefs, zoom sans chargement dans les deux sens. Ces tests écrivent
# dans planetes_tests (test_relief : emplacement 4), jamais dans les villes du joueur.
$Planete = @("test_planete", "test_fonder", "test_villes", "test_echanges", "test_systeme", "test_solaire",
    "test_sol_reel", "test_relief", "test_descente", "test_remontee", "test_zoom_joueur")
$LotL2 = @("test_menages", "test_i0201", "test_i0202", "test_i0203", "test_i0204", "test_i0204b", "test_i0204c", "test_i0205")
# Lot L3 : ses 5 tests, puis les tests existants adaptés ou touchés à la fin du lot.
$LotL3 = @("test_i0301", "test_i0302", "test_i0303", "test_i0304", "test_i0305", "test_menages", "test_i0105",
    "test_i0201", "test_i0203", "test_i0204", "test_i0205", "test_audit")
# Lot L4 : ses 4 tests, puis les tests adaptés (T-LOG-14) et les tests existants touchés par le lot.
$LotL4 = @("test_i0401", "test_i0402", "test_i0403", "test_i0404", "test_phase2", "test_etat", "test_menages", "test_run",
    "test_i0102", "test_i0104", "test_i0111", "test_i0202", "test_i0203", "test_i0204", "test_i0204c", "test_i0205", "test_audit")
# Lot 5+ (lots 5 à 9 regroupés) : ses 20 tests et les 2 tests de simulation longue (mesure courte ici ;
# mesure complète par le menu P), puis les tests existants adaptés ou touchés par le lot.
$LotL5P = @("test_i0501", "test_i0502", "test_i0503", "test_i0504", "test_i0505", "test_i0601", "test_i0602", "test_i0603", "test_i0604", "test_i0701",
    "test_i0702", "test_i0703", "test_i0704", "test_i0705", "test_i0706", "test_i0801", "test_i0802", "test_i0803", "test_i0804", "test_i0901",
    "test_v11_simulation", "test_v11_endurance",
    "test_i0111", "test_i0302", "test_i0102", "test_phase3b", "test_run", "test_audit")
$Motif = 'TEST .*réussis|TEST FIN|TEST ETAT|ÉCHEC|SCRIPT ERROR|AUDIT _end|COMPARE RÉSULTAT|SONDE vitesse|SONDE arrivées en tout|signal 11|MESURE FIN|MESURE T-SIM|CONSTAT'

$Session = Join-Path $Projet ("journaux_tests\" + (Get-Date -Format "yyyy-MM-dd_HHmm"))
New-Item -ItemType Directory -Force -Path $Session | Out-Null
$Resume = Join-Path $Session "resume.txt"

function Masquer([string]$f) {
    if (-not (Test-Path $f)) { return }
    $t = Get-Content -Raw -Encoding UTF8 $f
    if ($null -eq $t) { return }
    $t = $t -replace [regex]::Escape($env:USERNAME), "<utilisateur>"
    Set-Content -Encoding UTF8 -Path $f -Value $t
}

function Noter([string]$ligne) {
    Write-Host $ligne
    Add-Content -Encoding UTF8 -Path $Resume -Value $ligne
}

# Lance un script de test ; $Fenetre : avec affichage (sinon --headless). Rend le code de sortie.
function Lancer([string]$nom, [string[]]$extra = @(), [bool]$Fenetre = $false, [int]$Limite = 2700, [string]$etiquette = "") {
    if ($etiquette -eq "") { $etiquette = $nom }
    $log = Join-Path $Session "$etiquette.log"
    $err = Join-Path $Session "$etiquette.erreurs.tmp"
    $argl = @()
    if (-not $Fenetre) { $argl += "--headless" }
    $argl += @("--path", "`"$Projet`"", "-s", "res://outils/tests/$nom.gd")
    if ($extra.Count -gt 0) { $argl += "--"; $argl += $extra }
    $t0 = Get-Date
    Write-Host ("[{0}] {1} : en cours… (limite {2} min)" -f $t0.ToString("HH:mm"), $etiquette, [int]($Limite / 60))
    $p = Start-Process -FilePath $Godot -ArgumentList $argl -PassThru -NoNewWindow `
        -RedirectStandardOutput $log -RedirectStandardError $err
    $fini = $p.WaitForExit($Limite * 1000)
    if (-not $fini) { try { $p.Kill() } catch {} ; Start-Sleep -Seconds 2 }
    $code = if ($fini) { $p.ExitCode } else { "délai dépassé" }
    if (Test-Path $err) {
        Add-Content -Encoding UTF8 -Path $log -Value "`n--- sortie d'erreurs (stderr) ---"
        Get-Content -Encoding UTF8 $err | Add-Content -Encoding UTF8 -Path $log
        Remove-Item $err -ErrorAction SilentlyContinue
    }
    Masquer $log
    $duree = [int]((Get-Date) - $t0).TotalMinutes
    $lignes = Select-String -Path $log -Pattern $Motif -Encoding UTF8 | ForEach-Object { $_.Line.Trim() }
    $res = if ($lignes) { ($lignes | Select-Object -Last 4) -join "  |  " } else { "(aucune ligne de résultat : voir $etiquette.log)" }
    Noter ("{0} (code {1}, {2} min) : {3}" -f $etiquette, $code, $duree, $res)
    return $code
}

function Determinisme() {
    # determinisme_30j charge l'emplacement 6, écrit par test_i0107.
    if (-not (Test-Path (Join-Path $Donnees "ville_6.json"))) { Lancer "test_i0107" | Out-Null }
    foreach ($e in @("a", "b")) {
        Lancer "determinisme_30j" @("--etiquette", "pc_$e", "--images", "0") $false 1800 "determinisme_$e" | Out-Null
    }
    if ($Python) {
        $out = & $Python (Join-Path $Projet "outils\tests\compare_determinisme.py") (Join-Path $Donnees "determinisme") "pc_a" "pc_b" 2>&1
        $out | Set-Content -Encoding UTF8 (Join-Path $Session "determinisme_compare.log")
        Noter ("T-INT-09 sans image : " + ($out | Select-Object -Last 1))
    } else {
        Noter "T-INT-09 : les deux parties ont tourné ; comparaison non faite (Python absent). Fichiers : $Donnees\determinisme"
    }
}

function Controle() {
    if ($Python) {
        $out = & $Python (Join-Path $Projet "outils\tests\controle_code.py") 2>&1
        $out | Set-Content -Encoding UTF8 (Join-Path $Session "controle_code.log")
        Noter ("Contrôle du code : " + ($out | Select-Object -Last 1))
    } else {
        Noter "Contrôle du code : non fait (Python absent)."
    }
}

# --- Copie des sauvegardes ---------------------------------------------------------------
$Copie = ""
if (Test-Path $Donnees) {
    $Copie = $Donnees + "_copie_" + (Get-Date -Format "yyyy-MM-dd_HHmm")
    Copy-Item -Recurse -Force $Donnees $Copie
}

Clear-Host
Write-Host "CITÉ — menu des tests"
Write-Host "Godot   : $Godot"
Write-Host ("Python  : " + $(if ($Python) { $Python } else { "absent (T-INT-09 et contrôle du code incomplets)" }))
Write-Host "Journaux: $Session"
if ($Copie -ne "") { Write-Host "Vos sauvegardes sont copiées dans : $Copie" }
Write-Host "Les tests tournent un par un. Pendant les tests avec fenêtre, ne touchez ni la souris ni le clavier."

while ($true) {
    Write-Host ""
    Write-Host " 1. Série complète : 74 tests (environ 4 h, sans affichage)"
    Write-Host " 2. Tests du lot L2 (démographie) : 8 tests (environ 35 min)"
    Write-Host " L. Tests du lot L3 (économie) et tests adaptés : 12 tests (environ 60 min)"
    Write-Host " M. Tests du lot L4 (logement), tests adaptés et touchés : 17 tests (environ 70 min)"
    Write-Host " N. Tests du lot 5+ (lots 5 à 9), tests adaptés et touchés : 28 tests (environ 1 h 45)"
    Write-Host " T. Tests de la planète (planète, villes, échanges, systèmes, sol, reliefs, zoom) : 11 tests (environ 32 min)"
    Write-Host " I. Tests de l'interface (écran d'accueil, fenêtres, tailles d'écran) : 4 tests (environ 10 min)"
    Write-Host " P. Performances sur ce PC (T-PERF, T-SIM complets) : 4 mesures, environ 1 h 30"
    Write-Host " 3. Un test au choix"
    Write-Host " 4. T-INT-09 : déterminisme, 2 parties de 30 jours + comparaison"
    Write-Host " 5. Fenêtre réduite (test_i0111_fenetre)"
    Write-Host " 6. test_input : contrôles clavier et souris (fenêtre visible)"
    Write-Host " 7. Sonde de croissance (vitesse ×8, ×20 ou ×40)"
    Write-Host " 8. Contrôle du code"
    Write-Host " 9. Tout : 1, puis 4, 5 (sans affichage ×1 et avec fenêtre), 6 et 8"
    Write-Host " R. Afficher le résumé de cette session"
    Write-Host " D. Ouvrir le dossier des journaux"
    Write-Host " 0. Quitter"
    $choix = (Read-Host "Votre choix").Trim().ToUpper()
    switch ($choix) {
        "1" { foreach ($t in $Serie) { Lancer $t | Out-Null } }
        "2" { foreach ($t in $LotL2) { Lancer $t | Out-Null } }
        "L" { foreach ($t in $LotL3) { Lancer $t | Out-Null } }
        "M" { foreach ($t in $LotL4) { Lancer $t | Out-Null } }
        "N" { foreach ($t in $LotL5P) { Lancer $t | Out-Null } }
        "T" { foreach ($t in $Planete) { Lancer $t | Out-Null } }
        "I" { foreach ($t in $Interface) { Lancer $t | Out-Null } }
        "P" {
            # I-09-03 (D-274) : verdict des performances sur le PC. Résumés dans
            # %APPDATA%\Godot\app_userdata\Age Of Serenity\mesures (perf_v11.txt, resume.txt).
            Lancer "test_perf" @("jours=6") $false 1800 "test_perf" | Out-Null
            Lancer "mesure_pc" @("--profil", "10000", "--duree", "180", "--qualite", "0") $true 1800 "mesure_pc_10000" | Out-Null
            Lancer "test_v11_simulation" @("graines=5", "jours=360") $false 5400 "test_v11_simulation_5x360" | Out-Null
            Lancer "test_v11_endurance" @("parties=10", "jours=360") $false 7200 "test_v11_endurance_10x360" | Out-Null
            Copy-Item -Force -ErrorAction SilentlyContinue (Join-Path $Donnees "mesures\perf_v11.txt") $Session
            Copy-Item -Force -ErrorAction SilentlyContinue (Join-Path $Donnees "mesures\resume.txt") (Join-Path $Session "mesure_pc_resume.txt")
            Masquer (Join-Path $Session "perf_v11.txt")
            Masquer (Join-Path $Session "mesure_pc_resume.txt")
        }
        "3" {
            $tous = Get-ChildItem (Join-Path $Projet "outils\tests") -Filter "test_*.gd" | Sort-Object Name | ForEach-Object { $_.BaseName }
            for ($i = 0; $i -lt $tous.Count; $i++) { Write-Host ("  {0,2}. {1}" -f ($i + 1), $tous[$i]) }
            $n = Read-Host "Numéro du test"
            if ($n -match '^\d+$' -and [int]$n -ge 1 -and [int]$n -le $tous.Count) {
                $t = $tous[[int]$n - 1]
                $fen = ($t -eq "test_input" -or $t -eq "test_ui" -or $t -eq "test_ui_rapide")
                Lancer $t @() $fen | Out-Null
            }
        }
        "4" { Determinisme }
        "5" {
            Write-Host "  a. sans affichage, vitesse ×1 (critère du test, environ 20 min)"
            Write-Host "  b. sans affichage, vitesse ×40 (essai rapide, environ 3 min ; mesures indicatives)"
            Write-Host "  c. avec fenêtre (charge du processeur, environ 10 min)"
            $s = (Read-Host "Choix").Trim().ToLower()
            if ($s -eq "a") { Lancer "test_i0111_fenetre" @() $false 2700 "test_i0111_fenetre_sans_affichage" | Out-Null }
            if ($s -eq "b") { Lancer "test_i0111_fenetre" @("--vitesse", "40") $false 1200 "test_i0111_fenetre_x40" | Out-Null }
            if ($s -eq "c") { Lancer "test_i0111_fenetre" @() $true 1800 "test_i0111_fenetre_avec_fenetre" | Out-Null }
        }
        "6" { Lancer "test_input" @() $true 900 | Out-Null }
        "7" {
            $v = Read-Host "Vitesse (8, 20 ou 40)"
            if ($v -notmatch '^\d+$') { $v = "40" }
            $m = Read-Host "Durée en minutes (par exemple 5)"
            if ($m -notmatch '^\d+$') { $m = "5" }
            Lancer "sonde_croissance" @("--jours", "200", "--minutes", $m, "--vitesse", $v) $false ([int]$m * 60 + 300) "sonde_croissance_x$v" | Out-Null
        }
        "8" { Controle }
        "9" {
            foreach ($t in $Serie) { Lancer $t | Out-Null }
            Determinisme
            Lancer "test_i0111_fenetre" @() $false 2700 "test_i0111_fenetre_sans_affichage" | Out-Null
            Lancer "test_i0111_fenetre" @() $true 1800 "test_i0111_fenetre_avec_fenetre" | Out-Null
            Lancer "test_input" @() $true 900 | Out-Null
            Controle
        }
        "R" { if (Test-Path $Resume) { Get-Content -Encoding UTF8 $Resume } else { Write-Host "Rien encore." } }
        "D" { Start-Process explorer.exe $Session }
        "0" { break }
        default { Write-Host "Choix inconnu." }
    }
    if ($choix -eq "0") { break }
}
Write-Host "Résumé : $Resume"
