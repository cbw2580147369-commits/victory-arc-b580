# VIctory launcher for the *old* tree (pre-27-November base, without PR #546).
# Kept for reference only: on that tree each launch really was a lottery.
# Use launch-victory-play.ps1 instead - the current base plus #546 does not lose the device.
#
# VIctory launcher for hosts where the driver may drop the device mid-load.
#
# Each launch is a lottery: the hang lands on a different submission list every time, so this
# script relaunches until one attempt actually reaches world frames. "Reached" is decided from
# the window title ("... N draws/frame"), because the redirected stdout is block-buffered and
# cannot be used for live progress.
#
# Usage:
#   .\launch-victory.ps1              # use config.ps1 next to this script
#   .\launch-victory.ps1 -Attempts 3  # override the number of launches
#   .\launch-victory.ps1 -Once        # single launch, no retry

param(
    [int]$Attempts = 0,
    [switch]$Once
)

$ErrorActionPreference = 'Stop'

$configPath = Join-Path $PSScriptRoot 'config.ps1'
if (-not (Test-Path $configPath)) {
    @"

  config.ps1 not found.

  Copy scripts\config.example.ps1 to scripts\config.ps1 and edit the paths:

      Copy-Item .\scripts\config.example.ps1 .\scripts\config.ps1
      notepad .\scripts\config.ps1

"@ | Write-Host
    exit 1
}

. $configPath

if ($Once) { $Attempts = 1 }
if ($Attempts -le 0) { $Attempts = $MaxAttempts }

foreach ($p in @($VictoryExe, $GameExe)) {
    if (-not (Test-Path $p)) { Write-Host "missing: $p"; exit 1 }
}
foreach ($d in @($CacheDir, $DataDir, (Split-Path $LogPath))) {
    if (-not (Test-Path $d)) { New-Item -ItemType Directory -Force -Path $d | Out-Null }
}

$ErrorActionPreference = 'SilentlyContinue'

Add-Type -MemberDefinition @'
[DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
'@ -Name AutoKey -Namespace VictoryAuto -PassThru | Out-Null

$env:VICTORY_LOG         = 'info'
$env:VICTORY_CACHE_DIR   = $CacheDir
$env:VICTORY_DATA_DIR    = $DataDir
$env:VICTORY_NO_WATCHDOG = '1'
if ($SkipPipelines) { $env:VICTORY_SKIP_PIPELINES = $SkipPipelines } else { Remove-Item Env:\VICTORY_SKIP_PIPELINES -ErrorAction SilentlyContinue }
if ($Dred -eq 1) { $env:VICTORY_D3D12_DRED = '1' } else { Remove-Item Env:\VICTORY_D3D12_DRED -ErrorAction SilentlyContinue }

function Get-TitleWindow {
    $p = Get-Process -Name victory -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $p) { return $null }
    if ($p.MainWindowHandle -eq [IntPtr]::Zero) { return $null }
    return $p
}

function Press-A {
    [VictoryAuto.AutoKey]::keybd_event(0x0D, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 220
    [VictoryAuto.AutoKey]::keybd_event(0x0D, 0, 2, [UIntPtr]::Zero)
}

function Get-CurrentDraws {
    $p = Get-TitleWindow
    if (-not $p) { return 0 }
    $m = [regex]::Match($p.MainWindowTitle, '(\d+) draws/frame')
    if (-not $m.Success) { return 0 }
    return [int]$m.Groups[1].Value
}

Write-Host ""
Write-Host "  VIctory launcher"
Write-Host "  ---------------"
Write-Host "  binary      : $VictoryExe"
Write-Host "  game        : $GameExe"
Write-Host "  cache       : $CacheDir"
Write-Host "  skip        : $(if ($SkipPipelines) { $SkipPipelines } else { '(none)' })"
Write-Host "  attempts    : $Attempts (success = $WorldDraws+ draws/frame)"
Write-Host "  log         : $LogPath"
Write-Host ""

Set-Location $VictoryTree

for ($attempt = 1; $attempt -le $Attempts; $attempt++) {

    Write-Host ("[{0}/{1}] starting" -f $attempt, $Attempts)

    Get-Process -Name victory -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    Remove-Item $LogPath -ErrorAction SilentlyContinue

    $proc = Start-Process -FilePath $VictoryExe `
                -ArgumentList @('run', $GameExe, '--execute') `
                -PassThru -WindowStyle Normal `
                -RedirectStandardOutput $LogPath -RedirectStandardError "$LogPath.err"

    $deadline = (Get-Date).AddMinutes(6)
    $win = $null
    while ((Get-Date) -lt $deadline) {
        $win = Get-TitleWindow
        if ($win) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 2
    }

    if (-not $win) {
        Write-Host "    no window - wrong tree, or it faulted before presenting a frame (see NOTES.md)"
        continue
    }

    Start-Sleep -Seconds 45

    # three presses only: account picker, splash, menu artwork.
    # Pressing during the world load moves the driver hang much earlier - see README.
    for ($i = 1; $i -le 3; $i++) {
        $win = Get-TitleWindow
        if (-not $win) { break }
        [VictoryAuto.AutoKey]::SetForegroundWindow($win.MainWindowHandle) | Out-Null
        Start-Sleep -Milliseconds 300
        Press-A
        Start-Sleep -Seconds 12
    }

    Write-Host "    loading (2-6 minutes, hands off the keyboard)"

    $best = 0
    $lastReport = Get-Date
    while (-not $proc.HasExited) {
        Start-Sleep -Seconds 5
        $d = Get-CurrentDraws
        if ($d -gt $best) { $best = $d }
        if (((Get-Date) - $lastReport).TotalSeconds -ge 30) {
            $lastReport = Get-Date
            Write-Host ("    now {0} draws/frame, best {1}" -f (Get-CurrentDraws), $best)
        }
        if ($best -ge $WorldDraws) { break }
    }

    Write-Host ("    attempt {0} ended: best {1} draws/frame" -f $attempt, $best)

    if ($best -ge $WorldDraws) {
        Write-Host ""
        Write-Host ("  reached the world: {0} draws/frame" -f $best)
        Write-Host "  leaving the window open - the driver will drop the device on its own"
        break
    }
}

Write-Host ""
Write-Host "  done. log: $LogPath"
Get-Process -Name victory -ErrorAction SilentlyContinue | Select-Object Id, MainWindowTitle
Write-Host ""