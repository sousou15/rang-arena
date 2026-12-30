param(
    [string]$Godot = $env:GODOT,
    [ValidateRange(1,65535)][int]$Port = 7777,
    # Adresse de l'API ; vide = celle des Parametres du jeu.
    [string]$Api = '',
    # Client de developpement sans compte (serveur lance avec -SansCompte).
    [switch]$SansCompte,
    [switch]$ForceImport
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
# Le verrou est propre au projet et libere avant de lancer le client.
# Un second lancement refait le controle apres la fin du premier import.
$cache = Join-Path $PSScriptRoot '.godot'
$manifest = Join-Path $cache 'rang-client-v1.txt'
$classes = Join-Path $cache 'global_script_class_cache.cfg'
$exe = Get-Item -LiteralPath (Get-Command $Godot -CommandType Application -ErrorAction Stop).Source
$Godot = $exe.FullName

function Get-RangInventory([string]$Directory) {
    foreach ($item in (Get-ChildItem -LiteralPath $Directory -Force)) {
        if ($item.Name.StartsWith('.') -or ($item.Attributes -band [IO.FileAttributes]::ReparsePoint)) { continue }
        if ($item.PSIsContainer) {
            if (-not (Test-Path -LiteralPath (Join-Path $item.FullName '.gdignore'))) {
                Get-RangInventory $item.FullName
            }
        } elseif ($item.Extension -notin @('.md','.ps1','.sh','.zip','.log','.uid')) {
            $item
        }
    }
}

function Get-RangState {
    $missing = [Collections.Generic.List[string]]::new()
    $index = [Collections.Generic.List[string]]::new()
    $index.Add("$Godot|$($exe.Length)|$($exe.LastWriteTimeUtc.Ticks)")
    if (-not [IO.File]::Exists($classes) -or (Get-Item -LiteralPath $classes).Length -eq 0) {
        $missing.Add($classes)
    }
    foreach ($file in (Get-RangInventory $PSScriptRoot)) {
        $path = $file.FullName
        $index.Add("$path|$($file.Length)|$($file.LastWriteTimeUtc.Ticks)")
        # Les videos .ogv ne passent pas par l'import : Godot les lit directement (.uid seul).
        if ($file.Extension -in @('.png','.webp','.svg','.jpg','.jpeg','.ttf','.otf','.wav','.ogg','.mp3','.glb','.gltf','.fbx','.obj','.bmp','.tga','.exr','.hdr','.woff','.woff2','.dds','.ktx','.blend')) {
            if (-not [IO.File]::Exists("$path.import")) { $missing.Add("$path.import") }
        }
        if ($file.Extension -ne '.import') { continue }
        $map = [IO.File]::ReadAllText($path)
        if ($map -match '(?m)^importer="(keep|skip)"') { continue }
        $outputs = [regex]::Matches($map,'(?m)^path(?:\.[^=]+)?="res://([^"]+)"')
        if (-not $outputs.Count -or $map -match '(?m)^valid=false') { $missing.Add($path) }
        foreach ($entry in $outputs) {
            $dest = Join-Path $PSScriptRoot $entry.Groups[1].Value
            if (-not [IO.File]::Exists($dest) -or (Get-Item -LiteralPath $dest).Length -eq 0) {
                $missing.Add($dest)
            }
        }
    }
    $index.Sort([StringComparer]::Ordinal)
    return @{ Text = $index -join [Environment]::NewLine; Missing = $missing }
}

$hash = [Security.Cryptography.SHA256]::Create()
try {
    $key = [BitConverter]::ToString($hash.ComputeHash([Text.Encoding]::UTF8.GetBytes($PSScriptRoot.ToLowerInvariant())))
} finally { $hash.Dispose() }
$mutex = [Threading.Mutex]::new($false,"Local\RangArena-$key")
$locked = $false
try {
    try { $locked = $mutex.WaitOne([TimeSpan]::FromMinutes(10)) }
    catch [Threading.AbandonedMutexException] { $locked = $true; $ForceImport = $true }
    if (-not $locked) { throw 'Import deja en cours depuis plus de 10 minutes.' }
    $state = Get-RangState
    if ($ForceImport -or $state.Missing.Count -or -not [IO.File]::Exists($manifest) -or
        [IO.File]::ReadAllText($manifest) -cne $state.Text) {
        Write-Host 'Rang Arena : verification et import des ressources...'
        if ([IO.File]::Exists($manifest)) { [IO.File]::Delete($manifest) }
        $log = [IO.Path]::GetTempFileName()
        $argsImport = @('--headless','--path',('"' + $PSScriptRoot + '"'),'--log-file',('"' + $log + '"'),'--import')
        $process = Start-Process -FilePath $Godot -WorkingDirectory $PSScriptRoot -ArgumentList $argsImport -PassThru -Wait
        if ($process.ExitCode -ne 0 -or [IO.File]::ReadAllText($log) -match '(?m)^(SCRIPT )?ERROR:') {
            throw "Echec de l'import Godot. Journal : $log"
        }
        $state = Get-RangState
        if ($state.Missing.Count) {
            throw "Import incomplet : $($state.Missing[0]). Journal : $log"
        }
        [IO.File]::WriteAllText($manifest,$state.Text)
        [IO.File]::Delete($log)
    }
} finally {
    if ($locked) { $mutex.ReleaseMutex() }
    $mutex.Dispose()
}

$arguments = @('--path', ('"' + $PSScriptRoot + '"'), '--', "--port=$Port")
if ($Api) { $arguments += "--api=$Api" }
if ($SansCompte) { $arguments += '--sans-compte' }
Start-Process -FilePath $Godot -ArgumentList $arguments
