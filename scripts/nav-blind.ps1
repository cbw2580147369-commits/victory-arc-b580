param(
  [int]$Tries = 12,
  [string]$Out = "nav"
)
# The title's menus draw no items on this build, so walk them blind: from the
# splash, confirm, then move down one item at a time and confirm again, and stop
# as soon as a frame carries real draw calls.
$ws = "C:\Users\niannian\Documents\deepseek-harness\default-workspace"
function Draws {
  $v = Get-Process victory -ErrorAction SilentlyContinue
  if (-not $v) { return -1 }
  if ($v.MainWindowTitle -match '(\d+)\s*draws/frame') { return [int]$Matches[1] }
  return 0
}
function Key([string]$k, [int]$wait) {
  $tmp = Join-Path $env:TEMP "navshot"
  powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$ws\focus-key.ps1" -Keys $k -Wait $wait -Out $tmp | Out-Null
}

Key "RETURN" 6
Write-Output ("after A: draws {0}" -f (Draws))
Start-Sleep -Seconds 5

for ($i = 1; $i -le $Tries; $i++) {
  Key "DOWN" 2
  Key "RETURN" 5
  $d = Draws
  Write-Output ("try {0}: down+A -> draws {1}" -f $i, $d)
  if ($d -lt 0) { Write-Output "process gone"; exit 1 }
  if ($d -gt 200) { Write-Output "world reached"; exit 0 }
  # give a loading screen its time before judging
  Start-Sleep -Seconds 6
  $d2 = Draws
  Write-Output ("       settled: draws {0}" -f $d2)
  if ($d2 -gt 200) { Write-Output "world reached after settling"; exit 0 }
}
Write-Output "no world after $Tries tries"