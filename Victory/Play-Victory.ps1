# Launch the victory tree the way the 1 h 49 min run did.
param(
    [string]$GameDir = 'E:\apps\GTAIV\GTA6.Xbox.v1.0.2.1-CYBERLEEK',
    [string[]]$Extra = @()
)
$ErrorActionPreference = 'Stop'
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$exe  = Join-Path $here 'target\diag\victory.exe'
if (-not (Test-Path $exe)) { throw "no victory.exe at $exe" }
if (-not (Test-Path (Join-Path $GameDir 'game_scarlett_master.exe'))) {
    throw "no game_scarlett_master.exe in $GameDir - pass -GameDir with your dump folder"
}

# everything the layer reads; the launcher sets none of it for you
$env:VICTORY_GAME_DIR             = $GameDir
$env:VICTORY_CACHE_DIR            = Join-Path $here 'cache'
$env:VICTORY_DATA_DIR             = Join-Path $here 'data'
$env:VICTORY_MESH_REST            = 'bind'      # the fix for the Arc hang
$env:VICTORY_TEXTURE_ROOM_PERCENT = '60'        # fewer textures resident: 210 s at the world instead of 40-60 s
$env:VICTORY_NO_WATCHDOG          = '1'         # at 12 fps everything looks slow to the watchdog
$env:VICTORY_D3D12_DRED           = 'light'     # breadcrumbs if the device is lost

New-Item -ItemType Directory -Force -Path $env:VICTORY_CACHE_DIR, $env:VICTORY_DATA_DIR | Out-Null

# the profile from the 1 h 49 min session: settings, and the save at the shooting point
$seedProfile = Join-Path $here 'profile\7952987A'
$liveProfile = Join-Path $env:VICTORY_DATA_DIR '7952987A'
if ((Test-Path $seedProfile) -and -not (Test-Path $liveProfile)) {
    Copy-Item $seedProfile $liveProfile -Recurse -Force
    Write-Host "seeded the profile from profile\7952987A (settings + the save at the shooting point)"
}

$profile = Join-Path $env:VICTORY_DATA_DIR '7952987A\storage\settings'
New-Item -ItemType Directory -Force -Path $profile | Out-Null
$seed = Join-Path $here 'settings\settings.xml'
if ((Test-Path $seed) -and -not (Test-Path (Join-Path $profile 'settings.xml'))) {
    Copy-Item $seed (Join-Path $profile 'settings.xml')
}

Push-Location $here
try {
    $arguments = @('play', '--series-s', '--dlss', 'off', '--fps', '30') + $Extra
    Write-Host ("{0} {1}" -f $exe, ($arguments -join ' '))
    & $exe @arguments
} finally {
    Pop-Location
}
