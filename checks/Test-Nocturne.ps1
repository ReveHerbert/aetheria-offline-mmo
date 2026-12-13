[CmdletBinding()]
param([string]$Godot='godot', [switch]$Full)
$ErrorActionPreference='Stop'
$root=Split-Path -Parent $PSScriptRoot
$project=Join-Path $root 'native'
$work=New-Item -ItemType Directory -Force -Path (Join-Path $root 'work/checks')
$envNames='APPDATA','LOCALAPPDATA','ALONE_HZ','ALONE_FULL','DIRECT_VICTORIES','VOYAGE_MATRIX','MODE_LEDGER_RELOAD'
$old=@{}
foreach($key in $envNames){$old[$key]=[Environment]::GetEnvironmentVariable($key)}

function Invoke-NocturneTest([string]$Script,[string]$Label,[string]$Mode='--study',[string]$Id=[guid]::NewGuid().ToString('N')){
    $tmp=Join-Path $work.FullName "$Label-$Id"
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    $env:APPDATA=$tmp
    $env:LOCALAPPDATA=$tmp
    $opts=@('--headless','--audio-driver','Dummy','--path',$project)
    if($Script -eq 'import'){
        $opts+=@('--editor','--import')
    }else{
        $opts+=@('--script',(Join-Path $PSScriptRoot "$Script.gd"),'--quit-after','2400','--',$Mode)
    }
    $lines=@(& $Godot @opts 2>&1 | ForEach-Object {"$_"})
    $result=$LASTEXITCODE
    $log=Join-Path $tmp ($Script+'-'+$env:MODE_LEDGER_RELOAD+'.log')
    $lines | Set-Content -LiteralPath $log -Encoding utf8
    if($result -ne 0 -or ($lines -match 'ERROR:|^WARNING:|^FAIL |^ISSUE |Parse Error|Failed to load')){
        $lines | Select-Object -Last 14
        throw "$Script failed. See $log"
    }
    Write-Output "PASS $Script"
}
try {
    $env:ALONE_HZ='30'
    $env:ALONE_FULL='1'
    $env:DIRECT_VICTORIES=if($Full){'0,1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,16,17,18,19,20'}else{'0,14,19'}
    $env:VOYAGE_MATRIX=if($Full){'all'}else{'9,14,20'}
    $env:MODE_LEDGER_RELOAD='0'
    Invoke-NocturneTest import import
    Invoke-NocturneTest nocturne nocturne --free-flight
    Invoke-NocturneTest leviathan leviathan --free-flight
    Invoke-NocturneTest hub_commands hubcmd --free-flight
    Invoke-NocturneTest pad_travel hubpad --free-flight
    Invoke-NocturneTest pad_chart padchart --free-flight
    Invoke-NocturneTest pad_flight padfly --free-flight
    Invoke-NocturneTest pad_flight padfly
    Invoke-NocturneTest pad_journal padbook --free-flight
    Invoke-NocturneTest pad_combat padfight --free-flight
    Invoke-NocturneTest spell_readout rail --free-flight
    Invoke-NocturneTest raid_triage triage --free-flight
    Invoke-NocturneTest weight_transfer stance --free-flight
    Invoke-NocturneTest stair_support treads --free-flight
    Invoke-NocturneTest leap_motion spring --free-flight
    Invoke-NocturneTest veil veil --study
    Invoke-NocturneTest vespers vespers --free-flight
    $padId=[guid]::NewGuid().ToString('N')
    Invoke-NocturneTest pad_settings padcfg --study $padId
    Invoke-NocturneTest uhd uhdcfg --study $padId
    $env:MODE_LEDGER_RELOAD='1'
    Invoke-NocturneTest pad_settings padcfg --study $padId
    Invoke-NocturneTest uhd uhdcfg --study $padId
    $env:MODE_LEDGER_RELOAD='0'
    Invoke-NocturneTest personal personal
    Invoke-NocturneTest beastnames beastnames
    Invoke-NocturneTest regalia regalia
    $id=[guid]::NewGuid().ToString('N')
    Invoke-NocturneTest mode_ledger modeledger --qa $id
    $env:MODE_LEDGER_RELOAD='1'
    Invoke-NocturneTest mode_ledger modeledger --qa $id
    $bonds=[guid]::NewGuid().ToString('N')
    $env:MODE_LEDGER_RELOAD='0'
    Invoke-NocturneTest bonds bonds --qa $bonds
    $env:MODE_LEDGER_RELOAD='1'
    Invoke-NocturneTest bonds bonds --qa $bonds
    Invoke-NocturneTest triad_play triadplay
    Invoke-NocturneTest direct_victories v6DirectWins --free-flight
    Invoke-NocturneTest voyage voyage --free-flight
    if($Full) {
        Invoke-NocturneTest residents residents
        Invoke-NocturneTest alone alone --free-flight
    }
} finally {
    foreach($key in $envNames){[Environment]::SetEnvironmentVariable($key,$old[$key])}
}
