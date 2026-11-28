# One-click launch on the new base (VIctory-NVIDIA tree), using the author's own recipe
# (`victory play`, apps/victory/src/play.rs) - the set the fork is played with:
#   VICTORY_AMBIENT=0.8, VICTORY_AMBIENT_AIR=1.5, VICTORY_AMBIENT_SPECULAR=1,
#   VICTORY_BVH_BUILDER=1 (the title's own ray tracing), VICTORY_WATER_LIGHT=1,
#   VICTORY_RELAY=2, VICTORY_THIN=1, VICTORY_TEXTURE_NO_WAIT=1, ...
#
# Why this script exists: `victory play` keeps its settings and logs in
# %LOCALAPPDATA%\victory, which a confined shell cannot write, so LOCALAPPDATA is
# redirected into the workspace here. Everything else is the author's default.
#
# Examples
#   .\launch-victory-play.ps1                       # author recipe, Series S, 30 fps cap
#   .\launch-victory-play.ps1 -Ambient 0            # stand-in light OFF (tests the white screen)
#   .\launch-victory-play.ps1 -NoBvh                # no ray tracing (a third faster, less light)
#   .\launch-victory-play.ps1 -Extra 'VICTORY_AMBIENT_AIR=0'
param(
    [string]$Tree = "fx-latest\victory-fork-main",
    [string]$Exe  = "E:\Apps\gtaiv\GTA6.Xbox.v1.0.2.1-CYBERLEEK\game_scarlett_master.exe",
    [string]$Cache = "victory-data-nv",
    [ValidateSet('series-s', 'series-x')][string]$Console = 'series-s',
    # 1440: scene and output 2560x1440; 1080to1440: scene 1920x1080, upscaled by the title;
    # 4k: the stock 3840x2160 output. Ignored for the Series S profile.
    [ValidateSet('1440', '1080to1440', '4k')][string]$Res = '1440',
    [int]$Fps = 30,
    [string]$Ambient,          # e.g. 0.8 (author) or 0 (off)
    [string]$AmbientAir,       # e.g. 1.5 (author)
    [switch]$NoBvh,
    [string[]]$Extra = @(),
    [switch]$NoCap             # -Fps 1000
)
$ErrorActionPreference = 'Stop'
$root = Split-Path -Parent $MyInvocation.MyCommand.Path
$treeDir = if ([System.IO.Path]::IsPathRooted($Tree)) { $Tree } else { Join-Path $root $Tree }
$victory = Join-Path $treeDir 'target\diag\victory.exe'
if (-not (Test-Path $victory)) { throw "no diag build at $victory" }
if (-not (Test-Path $Exe))      { throw "no title at $Exe" }

$local = Join-Path $root 'appdata-local'
New-Item -ItemType Directory -Path (Join-Path $local 'victory') -Force | Out-Null
$env:LOCALAPPDATA       = $local
$env:VICTORY_CACHE_DIR  = Join-Path $root "$Cache\cache"
$env:VICTORY_DATA_DIR   = Join-Path $root "$Cache\data"
New-Item -ItemType Directory -Path $env:VICTORY_CACHE_DIR,$env:VICTORY_DATA_DIR -Force | Out-Null
$env:VICTORY_LOG        = 'info'

if ($Console -eq 'series-s') { $consoleArg = '--series-s' } else { $consoleArg = '' }
$fpsArg = if ($NoCap) { '1000' } else { "$Fps" }

$setArgs = @()
if ($PSBoundParameters.ContainsKey('Ambient') -and $Ambient -ne '') { $setArgs += @('--set', "VICTORY_AMBIENT=$Ambient") }
if ($PSBoundParameters.ContainsKey('AmbientAir') -and $AmbientAir -ne '') { $setArgs += @('--set', "VICTORY_AMBIENT_AIR=$AmbientAir") }
if ($NoBvh) { $setArgs += @('--set', 'VICTORY_BVH_BUILDER=0') }
foreach ($e in $Extra) { $setArgs += @('--set', $e) }

Write-Host "tree      : $treeDir"
Write-Host "cache     : $Cache"
Write-Host "console   : $Console   res: $Res   fps cap: $fpsArg"
if ($setArgs.Count) { Write-Host "overrides : $($setArgs -join ' ')" }
Write-Host "RAM free  : $([math]::Round((Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory/1KB,0)) MB"
Write-Host ''
Write-Host 'Enter advances: ACCOUNT PICKER -> splash(2) -> UI TEXT SIZE -> LEGAL NOTICES -> terms -> world.'
Write-Host 'Each of those screens can take 40-90 s the first time in a run.'
Write-Host ''

$ErrorActionPreference = 'Continue'
Push-Location $treeDir
try {
    & $victory play $Exe $consoleArg --res $Res --dlss off --fps $fpsArg @setArgs
} finally { Pop-Location }