param(
    [string]$Godot = $env:GODOT,
    [ValidateRange(1,65535)][int]$Port = 7777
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
Start-Process -FilePath $Godot -ArgumentList @('--path', ('"' + $PSScriptRoot + '"'), '--', "--port=$Port")
