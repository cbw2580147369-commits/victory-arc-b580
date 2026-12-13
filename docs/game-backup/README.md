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
write time, and a **SHA1** in the `Hash` column. The tool that made it hashed only files under about
100 MB, so 46 of the 109 rows carry a hash and 63 are blank — the biggest ones, `game_scarlett_master.exe`,
`anim.rpf`, `audio.rpf`, `levels.rpf` among them. Blank means "not hashed here", not "modified": their
sizes are recorded and all of them match. Compare a folder against it with:

```powershell
Import-Csv .\gtaiv_manifest_original.csv | ForEach-Object {
    $f = Join-Path '<game or backup folder>' $_.Path
    if (-not (Test-Path $f)) { "MISSING  $($_.Path)"; return }
    $len = (Get-Item $f).Length
    if ("$len" -ne $_.Size) { "SIZE     $($_.Path)  $len vs $($_.Size)"; return }
    if ($_.Hash) {
        $h = (Get-FileHash $f -Algorithm SHA1).Hash
        if ($h -ne $_.Hash) { "HASH     $($_.Path)" }
    }
}
```

Check made on 2026-12-13 against the live folder: **109 files present, 109 sizes match, 46 of 46 SHA1
match, 0 mismatches.** Both engine runs open the title read-only, so this is what it should look like.

`robocopy-2026-11-25.log` is the run's own output, verbatim.
