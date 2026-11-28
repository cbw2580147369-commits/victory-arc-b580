# VIctory launcher for either tree on the Intel Arc B580.
#
#   .\launch-victory-fx.ps1                                    # 11/25 snapshot, victory-data
#   .\launch-victory-fx.ps1 -Tree fx-latest -Cache victory-data-nv -Console series-s
#   .\launch-victory-fx.ps1 -Keys "60:Enter,90:Enter,120:Enter" -NoKeys:$false
#
# Deterministic input: `VICTORY_KEYS` holds a key 0.2 s at the given second
# after input starts (diagnostics builds only) - `-Keys` wins over the blind
# Enter presses of `-NoKeys:$false`.

param(
    [int]$Attempts = 1,
    [int]$WorldDraws = 1000,
    [string]$Log = "E:\fx-run.log",
    [string]$Skip = "",
    [string]$Cache = "victory-data",
    [string]$Tree = "fx-main",
    [string]$Console = "series-x",
    [string]$Keys = "",
    [switch]$NoKeys,
    [switch]$Wait
)

$ErrorActionPreference = 'SilentlyContinue'

Add-Type -MemberDefinition @'
[DllImport("user32.dll")] public static extern void keybd_event(byte bVk, byte bScan, uint dwFlags, UIntPtr dwExtraInfo);
[DllImport("user32.dll")] public static extern bool SetForegroundWindow(IntPtr h);
[DllImport("user32.dll")] public static extern bool ShowWindow(IntPtr h, int n);
'@ -Name FxKey -Namespace VictoryFx -PassThru | Out-Null

$W     = "C:\Users\niannian\Documents\deepseek-harness\default-workspace"
$ROOT  = Join-Path $W $Tree
$EXE   = Join-Path $ROOT "target\diag\victory.exe"
$GAME  = "E:\Apps\gtaiv\GTA6.Xbox.v1.0.2.1-CYBERLEEK\game_scarlett_master.exe"
$CACHE = Join-Path $W $Cache

if (-not (Test-Path $EXE))  { throw "no exe: $EXE" }
if (-not (Test-Path $GAME)) { throw "no game: $GAME" }
if (-not (Test-Path $CACHE)) { New-Item -ItemType Directory -Path "$CACHE\cache","$CACHE\data" -Force | Out-Null }

$env:VICTORY_LOG         = "info"
$env:VICTORY_CACHE_DIR   = Join-Path $CACHE "cache"
$env:VICTORY_DATA_DIR    = Join-Path $CACHE "data"
$env:VICTORY_GAME_DIR    = "E:\Apps\gtaiv\GTA6.Xbox.v1.0.2.1-CYBERLEEK"
$env:VICTORY_NO_WATCHDOG = "1"
$env:VICTORY_D3D12_DRED  = "1"
if ($Skip) { $env:VICTORY_SKIP_PIPELINES = $Skip } else { Remove-Item Env:VICTORY_SKIP_PIPELINES -ErrorAction SilentlyContinue }
if ($Keys) { $env:VICTORY_KEYS = $Keys } else { Remove-Item Env:VICTORY_KEYS -ErrorAction SilentlyContinue }

function Get-Victory {
    Get-Process -Name victory -ErrorAction SilentlyContinue | Where-Object { $_.MainWindowHandle -ne [IntPtr]::Zero } |
        Sort-Object StartTime -Descending | Select-Object -First 1
}
function Get-Draws {
    $p = Get-Victory
    if (-not $p) { return 0 }
    $m = [regex]::Match($p.MainWindowTitle, '(\d+) draws/frame')
    if ($m.Success) { return [int]($m.Groups[1].Value) } else { return 0 }
}
function Press-Enter {
    [VictoryFx.FxKey]::keybd_event(0x0D, 0, 0, [UIntPtr]::Zero)
    Start-Sleep -Milliseconds 200
    [VictoryFx.FxKey]::keybd_event(0x0D, 0, 2, [UIntPtr]::Zero)
}

Write-Host ""
Write-Host "  VIctory - Arc B580 launcher"
Write-Host "  --------------------------"
Write-Host "  tree     : $ROOT"
Write-Host "  exe      : $EXE"
Write-Host "  cache    : $CACHE"
Write-Host "  console  : $Console"
Write-Host "  skip     : $(if ($Skip) { $Skip } else { '(none)' })"
Write-Host "  keys     : $(if ($Keys) { $Keys } elseif ($NoKeys) { '(scripted only)' } else { 'blind Enter x3 after 45 s' })"
Write-Host "  log      : $Log"
Write-Host ""

Set-Location $ROOT

for ($a = 1; $a -le $Attempts; $a++) {
    Get-Process -Name victory -ErrorAction SilentlyContinue | Stop-Process -Force
    Start-Sleep -Seconds 3
    Remove-Item $Log, "$Log.err" -ErrorAction SilentlyContinue

    Write-Host ("[{0}/{1}] {2} starting" -f $a, $Attempts, (Get-Date -Format HH:mm:ss))
    $proc = Start-Process -FilePath $EXE -ArgumentList @("run", $GAME, "--console", $Console, "--execute") -PassThru `
                -RedirectStandardOutput $Log -RedirectStandardError "$Log.err" -WindowStyle Normal

    $deadline = (Get-Date).AddMinutes(10)
    $win = $null
    while ((Get-Date) -lt $deadline) {
        $win = Get-Victory
        if ($win) { break }
        if ($proc.HasExited) { break }
        Start-Sleep -Seconds 2
    }
    if (-not $win) {
        Write-Host ("    no window (exited={0})" -f $proc.HasExited)
        Get-Content "$Log.err" -Tail 12 -ErrorAction SilentlyContinue | ForEach-Object { "      $_" }
        if (-not $proc.HasExited) { continue }
        continue
    }
    Write-Host ("    window up at {0}" -f (Get-Date -Format HH:mm:ss))

    if (-not $NoKeys -and -not $Keys) {
        Start-Sleep -Seconds 45
        for ($i = 1; $i -le 3; $i++) {
            $w = Get-Victory
            if (-not $w) { break }
            [VictoryFx.FxKey]::SetForegroundWindow($w.MainWindowHandle) | Out-Null
            Start-Sleep -Milliseconds 300
            Press-Enter
            Write-Host ("    Enter {0}/3 at {1} draws/frame" -f $i, (Get-Draws))
            Start-Sleep -Seconds 12
        }
        Write-Host "    hands off"
    }

    $runBest = 0
    $last = Get-Date
    while (-not $proc.HasExited) {
        Start-Sleep -Seconds 5
        $d = Get-Draws
        if ($d -gt $runBest) { $runBest = $d }
        if (((Get-Date) - $last).TotalSeconds -ge 30) {
            $last = Get-Date
            Write-Host ("    {0} {1} draws/frame (best {2}), {3} MB private" -f (Get-Date -Format HH:mm:ss), (Get-Draws), $runBest, [int]((Get-Process -Id $proc.Id -ErrorAction SilentlyContinue).PrivateMemorySize64/1MB))
        }
        if ($runBest -ge $WorldDraws) { break }
    }

    Write-Host ("    attempt {0} over: best {1} draws/frame, exit {2}" -f $a, $runBest, $proc.ExitCode)
    if ($runBest -ge $WorldDraws) { break }
}

Write-Host ""
Get-Process -Name victory -ErrorAction SilentlyContinue | Select-Object Id, MainWindowTitle | Format-Table -AutoSize
Write-Host "  log: $Log"
if ($Wait) { Read-Host "  enter to close this launcher" | Out-Null }