param([string]$Godot)
$ErrorActionPreference = 'Stop'
$projectRoot = Split-Path -Parent $PSScriptRoot
$localEditor = Join-Path $projectRoot 'work/engine47/Godot_v4.7.2-stable_win64_console.exe'
if ([string]::IsNullOrWhiteSpace($Godot)) {
    if (Test-Path -LiteralPath $localEditor) { $Godot = $localEditor }
    else { $Godot = (Get-Command godot -ErrorAction Stop).Source }
}
$buildFolder = New-Item -ItemType Directory -Force -Path (Join-Path $projectRoot 'Leviathan')
& $Godot --headless --editor --path $PSScriptRoot --import
if ($LASTEXITCODE -ne 0) { throw 'Godot resource import failed.' }
& $Godot --headless --path $PSScriptRoot --export-release 'Windows Desktop' (Join-Path $buildFolder.FullName 'World-of-Wizardry-Online-10.0.exe')
if ($LASTEXITCODE -ne 0) { throw 'Windows export failed.' }

