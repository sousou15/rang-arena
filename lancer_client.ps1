param(
    [string]$Godot = $env:GODOT,
    [ValidateRange(1,65535)][int]$Port = 7777,
    # Adresse de l'API ; vide = celle des Parametres du jeu.
    [string]$Api = '',
    # Client de developpement sans compte (serveur lance avec -SansCompte).
    [switch]$SansCompte
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host 'Indique le chemin de Godot : .\lancer_client.ps1 -Godot "C:\chemin\Godot.exe"'
        exit 1
    }
    $Godot = $cmd.Source
}
$arguments = @('--path', ('"' + $PSScriptRoot + '"'), '--', "--port=$Port")
if ($Api) { $arguments += "--api=$Api" }
if ($SansCompte) { $arguments += '--sans-compte' }
Start-Process -FilePath $Godot -ArgumentList $arguments
