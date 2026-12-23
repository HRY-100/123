# Mesure de la fenêtre réduite (intervention I-01-11, test T-PERF-07, décision P7-D6).
# Ne modifie ni le jeu, ni le projet, ni les réglages de Windows.
#
# Ce que fait le script :
#   1. Lance CITÉ (projet du dossier parent) et garde son journal dans outils\mesure_fenetre_jeu.txt.
#   2. Vous chargez une partie et la laissez tourner à vitesse × 1, fenêtre au premier plan.
#   3. Il mesure le temps de processeur du jeu pendant 60 s (tous ses fils).
#   4. Vous réduisez la fenêtre (barre des tâches) ; il refait la même mesure.
#   5. Il affiche les deux charges, la baisse en %, et si le jeu a bien détecté la réduction
#      (ligne « Fenêtre réduite » de son journal). Résultat noté dans outils\mesure_fenetre.txt.
#
# Utilisation (PowerShell, depuis le dossier du projet) :
#   powershell -ExecutionPolicy Bypass -File outils\mesure_fenetre.ps1 -Godot "C:\Godot\Godot_v4.7.2-stable_win64_console.exe"
# Pas besoin des droits administrateur.
param(
    [Parameter(Mandatory = $true)][string]$Godot,
    [int]$Secondes = 60
)
$ErrorActionPreference = "Stop"
[Console]::OutputEncoding = [System.Text.Encoding]::UTF8
$Projet = Split-Path -Parent $PSScriptRoot
$Journal = Join-Path $PSScriptRoot "mesure_fenetre_jeu.txt"
$Erreurs = Join-Path $PSScriptRoot "mesure_fenetre_erreurs.txt"
$Resultat = Join-Path $PSScriptRoot "mesure_fenetre.txt"
if (-not (Test-Path $Godot)) { Write-Host "Godot introuvable : $Godot"; exit 1 }

$p = Start-Process -FilePath $Godot -ArgumentList @("--path", "`"$Projet`"") -PassThru `
    -RedirectStandardOutput $Journal -RedirectStandardError $Erreurs
Write-Host "CITÉ lancé (processus $($p.Id))."

function Mesure([string]$nom) {
    $p.Refresh()
    $c0 = $p.TotalProcessorTime.TotalSeconds
    $t0 = Get-Date
    Start-Sleep -Seconds $Secondes
    $p.Refresh()
    $s = ((Get-Date) - $t0).TotalSeconds
    $charge = 100.0 * ($p.TotalProcessorTime.TotalSeconds - $c0) / $s
    Write-Host ("{0} : {1:N1} % d'un cœur pendant {2:N0} s" -f $nom, $charge, $s)
    return $charge
}

Read-Host "Chargez une partie, laissez-la à vitesse x1, fenêtre au premier plan, puis appuyez sur Entrée ici (sans cliquer dans le jeu ensuite)"
Write-Host "Mesure au premier plan ($Secondes s)… ne touchez à rien."
$avant = Mesure "Premier plan"
Read-Host "Réduisez maintenant la fenêtre du jeu (bouton _ ou barre des tâches), puis appuyez sur Entrée ici"
Start-Sleep -Seconds 3
Write-Host "Mesure fenêtre réduite ($Secondes s)…"
$reduite = Mesure "Réduite"
$baisse = if ($avant -gt 0) { 100.0 * (1.0 - $reduite / $avant) } else { 0 }
$detectee = Select-String -Path $Journal -Pattern "Fenêtre réduite" -Encoding UTF8 -Quiet
$ligne = "{0} ; premier plan {1:N1} % ; réduite {2:N1} % ; baisse {3:N0} % ; réduction détectée par le jeu : {4}" -f `
    (Get-Date -Format "yyyy-MM-dd HH:mm"), $avant, $reduite, $baisse, $(if ($detectee) { "oui" } else { "non" })
Write-Host ""
Write-Host $ligne
Write-Host ("Critère T-PERF-07 (baisse d'au moins 50 %) : {0}" -f $(if ($baisse -ge 50) { "atteint" } else { "NON atteint" }))
Add-Content -Path $Resultat -Value $ligne -Encoding UTF8
Write-Host "Résultat ajouté à $Resultat. Vous pouvez rétablir la fenêtre et quitter le jeu."
Write-Host "Merci d'envoyer mesure_fenetre.txt et mesure_fenetre_jeu.txt."
