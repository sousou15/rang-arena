param(
    [string]$Godot = $env:GODOT,
    [ValidateRange(1,65535)][int]$Port = 7777,
    # Adresse de l'API des comptes (rang-arena-backend).
    [string]$Api = $(if ($env:RANG_API_URL) { $env:RANG_API_URL } else { 'http://127.0.0.1:8000' }),
    # Mode de developpement v0.4 : pas de comptes, pas de resultats officiels.
    [switch]$SansCompte
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host 'Indique le chemin de Godot : .\lancer_serveur.ps1 -Godot "C:\Users\ezzyo\Desktop\Godot_v4.7.2-stable_win64.exe\Godot_v4.7.2-stable_win64.exe"'
        exit 1
    }
    $Godot = $cmd.Source
}
if (-not (Test-Path -LiteralPath $Godot)) {
    $cmd = Get-Command $Godot -ErrorAction SilentlyContinue
    if (-not $cmd) { throw "Godot introuvable : $Godot" }
    $Godot = $cmd.Source
}
$arguments = @('--headless', '--path', $PSScriptRoot, '--', '--serveur', "--port=$Port")
if ($SansCompte) {
    $arguments += '--sans-compte'
    Write-Host "Rang Arena - serveur UDP $Port, mode SANS COMPTE (developpement)"
} else {
    # La cle serveur passe par l'environnement, jamais par la ligne de commande de Godot.
    if (-not $env:RANG_SERVER_KEY) {
        $env:RANG_SERVER_KEY = 'rang-local-result-key-not-for-production-2026'
        Write-Host 'RANG_SERVER_KEY absente : cle de developpement du .env.example utilisee.'
    }
    $env:RANG_API_URL = $Api
    Write-Host "Rang Arena - serveur UDP $Port, API $Api (Ctrl+C pour arreter)"
}
& $Godot @arguments
exit $LASTEXITCODE
