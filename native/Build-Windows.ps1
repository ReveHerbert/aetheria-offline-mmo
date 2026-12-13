param([string]$Godot, [string]$OutputDirectory, [string]$Runtime)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$localEditor = Join-Path $projectRoot 'work/engine47/Godot_v4.7.2-stable_win64_console.exe'
if ([string]::IsNullOrWhiteSpace($Godot)) {
    if (Test-Path -LiteralPath $localEditor) { $Godot = $localEditor }
    else { $Godot = (Get-Command godot -ErrorAction Stop).Source }
}
$config = Get-Content -LiteralPath (Join-Path $PSScriptRoot 'project.godot') -Raw
if ($config -notmatch '(?m)^config/version="(\d+\.\d+(?:\.\d+)?)"\r?$') { throw 'Missing numeric project version.' }
$title = "Oriveldra-Online-$($Matches[1])"
if ([string]::IsNullOrWhiteSpace($OutputDirectory)) { $OutputDirectory = Join-Path $projectRoot 'Leviathan' }
$buildFolder = [IO.Directory]::CreateDirectory($ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutputDirectory))
$exe = Join-Path $buildFolder.FullName "$title.exe"
$pack = Join-Path $buildFolder.FullName "$title.pck"
if ((Test-Path -LiteralPath $exe) -or (Test-Path -LiteralPath $pack)) {
    throw "A build named $title already exists. Choose a fresh output directory."
}
# Without installed templates, pair a new pack with the verified Windows
# x64 runner from the previous release. The application version lives in the pack.
if ($Runtime) {
    $expected = 'D34D36F3BE1A6C49C56525AE86469B92E4F417DDF0B43CF00DD80C385C4B0562'
    $Runtime = (Resolve-Path -LiteralPath $Runtime).Path
    if ((Get-FileHash -LiteralPath $Runtime -Algorithm SHA256).Hash -ne $expected) {
        throw 'Expected the Godot 4.7.2 Windows x64 release runner.'
    }
}
& $Godot --headless --editor --path $PSScriptRoot --import
if ($LASTEXITCODE -ne 0) { throw 'Godot resource import failed.' }
if ($Runtime) {
    & $Godot --headless --path $PSScriptRoot --export-pack 'Windows Desktop' $pack
} else {
    & $Godot --headless --path $PSScriptRoot --export-release 'Windows Desktop' $exe
}
if ($LASTEXITCODE -ne 0 -or !(Test-Path -LiteralPath $pack -PathType Leaf)) { throw 'Windows export failed.' }
if ($Runtime) {
    [IO.File]::Copy($Runtime, $exe, $false)
    if ((Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash -ne $expected) { throw 'Runner copy mismatch.' }
}
if (!(Test-Path -LiteralPath $exe -PathType Leaf)) { throw 'Missing Windows executable.' }
Write-Output $exe
