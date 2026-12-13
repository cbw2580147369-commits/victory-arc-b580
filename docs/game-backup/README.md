# The game folder backup, and the hashes that prove it

Made on 2026-11-25, before anything in this repository touched the title. Kept here because the two
files that describe it lived on `C:`, which gets wiped.

| | |
|---|---|
| source | `E:\Apps\gtaiv\GTA6.Xbox.v1.0.2.1-CYBERLEEK` |
| destination | `E:\Apps\gtaiv_backup_20261125_125400\GTA6.Xbox.v1.0.2.1-CYBERLEEK` |
| command | `robocopy E:\Apps\gtaiv E:\Apps\gtaiv_backup_20261125_125400 /S /E /DCOPY:DAT /COPY:DAT /MT:8 /R:1 /W:1` |
| started / ended | 2026-11-25 12:54:00 / 17:50:10 |
| result | 43 dirs, 110 files, **208.617 GB copied, 0 failed** |
| verified afterwards | `game_scarlett_master.exe` 120,181,760 bytes; `data\ttdb\graphics\ttdb_graphics.ttpf` **34,411,776** bytes — the exact size the title needs, a short one crashes it at `+0x3e42541` |

`gtaiv_manifest_original.csv` is one row per file as it was before any of this work: path, size, last
write time, CRC32 (`Hash` column). An `.rpf` bigger than 4 GB gets an empty hash column, which is the
tool's limit, not a missing file. Compare a folder against it with:

```powershell
Import-Csv .\gtaiv_manifest_original.csv | ForEach-Object {
    $f = Join-Path '<game or backup folder>' $_.Path
    if (-not (Test-Path $f)) { "MISSING  $($_.Path)"; return }
    $len = (Get-Item $f).Length
    if ("$len" -ne $_.Size) { "SIZE     $($_.Path)  $len vs $($_.Size)" }
}
```

The title is only ever read. Two engine runs - the victory tree and larp - both open it read-only, so
the folder should still match the manifest exactly; if a row does not, say so before changing anything
else, because that is the one thing no branch of this repository can replace.

`robocopy-2026-11-25.log` is the run's own output, verbatim.
