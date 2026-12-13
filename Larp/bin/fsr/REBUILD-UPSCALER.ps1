# Rebuilds the FSR upscaler from its parts: GitHub's blob API takes about 40 MB a call.
$here = Split-Path -Parent $MyInvocation.MyCommand.Path
$dll = Join-Path $here 'amd_fidelityfx_upscaler_dx12.dll'
if (Test-Path $dll) { Remove-Item $dll -Force }
$out = [System.IO.File]::Create($dll)
try {
  Get-ChildItem $here -Filter 'amd_fidelityfx_upscaler_dx12.dll.part*' |
    Sort-Object Name | ForEach-Object {
      $bytes = [System.IO.File]::ReadAllBytes($_.FullName)
      $out.Write($bytes, 0, $bytes.Length)
    }
} finally { $out.Close() }
Write-Host ('rebuilt ' + $dll + '  ' + (Get-Item $dll).Length + ' bytes')
# expected size: 57664272 bytes
