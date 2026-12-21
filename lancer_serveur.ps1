param(
    [string]$Godot = $env:GODOT,
    [ValidateRange(1,65535)][int]$Port = 7777
)
$ErrorActionPreference = 'Stop'
if (-not $Godot) {
    $cmd = Get-Command godot -ErrorAction SilentlyContinue
    if (-not $cmd) {
        Write-Host 'Indique le chemin de Godot : .\lancer_serveur.ps1 -Godot "C:\chemin\Godot.exe"'
        exit 1
    }
    $Godot = $cmd.Source
}
if (-not (Test-Path -LiteralPath $Godot)) {
    $cmd = Get-Command $Godot -ErrorAction SilentlyContinue
    if (-not $cmd) { throw "Godot introuvable : $Godot" }
    $Godot = $cmd.Source
}
Write-Host "Rang Arena - serveur UDP $Port (Ctrl+C pour arreter)"
& $Godot --headless --path $PSScriptRoot -- --serveur "--port=$Port"
exit $LASTEXITCODE
