# Launch the victory tree the way the 1 h 49 min run did

Same command line, same switches, same cache and profile directory shape as 2026-12-02, when this
build stayed up for 1 h 49 min 15 s walking the prison with ray tracing off.

```powershell
.\Play-Victory.ps1                 # series-s, dlss off, 30 fps cap, the switches below
.\Play-Victory.ps1 -Extra @('room','60')     # arguments after `victory play` go straight through
```

What the script does, and why each part is there:

| piece | value | why |
|---|---|---|
| `victory play` | `--series-s --dlss off --fps 30` | upstream's own recipe for a 10 GB console profile; 30 fps cap is what the title expects |
| `VICTORY_GAME_DIR` | your game folder | must contain `game_scarlett_master.exe` beside `appdata0.rpf` |
| `VICTORY_CACHE_DIR` | `<this folder>\cache` | translated shaders and pipelines; a warm cache is the difference between a black screen and a picture |
| `VICTORY_DATA_DIR` | `<this folder>\data` | the title's profile — `settings\settings.xml` from that run is in `settings\` and belongs in `data\7952987A\storage\settings\` |
| `VICTORY_MESH_REST` | `bind` | **the fix for the Arc hang**; default on Intel cards, spelled out so the log line is explicit |
| `VICTORY_TEXTURE_ROOM_PERCENT` | `60` | fewer textures resident; at 60 the run reached 210 s at the world where 100 died at 40–60 s |
| `VICTORY_NO_WATCHDOG` | `1` | the watchdog aborts runs that look slow, and at 12 fps everything looks slow |
| `VICTORY_D3D12_DRED` | `light` | breadcrumbs in the log if the device is lost again |

## What this build is

`target\diag\victory.exe`, 14,540,288 bytes, built from the fork snapshot on branch `tree-959dcaf`
with `cargo build --profile diag -p victory`. `target\diag\D3D12\` holds Agility SDK 1.620.2
(`D3D12Core.dll` 4,874,024 / `d3d12SDKLayers.dll` 5,832,504) — `strings victory.exe | findstr D3D12SDK`
shows the build asks for `1.620.2`, and without those two files beside the exe it falls back to the
Windows runtime and says so in the log.

## The save at the shooting point

`Victory\profile\7952987A\` is the profile directory from that session, copied out of the machine
before it was wiped:

| file | what it is |
|---|---|
| `saves\0009000000000001\00000000-…-00007952987a\SARC0015~f3ad35e1a05a7da0\v1\0` — 236.9 KB, 2026-11-29 20:52 | the save slot the 1 h 49 min run was played from |
| `…\Player~333dc56ddffd8ea0\v5\0` — 2 KB | the profile record |
| `…\SettingsProfileSettings~0b4e25fca06268d0\v1\0` — 7.2 KB | the settings the title keeps in the profile |
| `storage\settings\settings.xml` — 3.8 KB | resolution and the rest of the display settings |
| `crashes.log` — 162 KB | the title's own crash log from those runs |

`Play-Victory.ps1` copies `profile\7952987A` into `VICTORY_DATA_DIR` on first launch if it is not
there yet, so the game starts on that save rather than at the first-boot flow. To do it by hand:
copy `Victory\profile\7952987A` so that you end up with `<VICTORY_DATA_DIR>\7952987A\saves\…`.

## Two warnings before you trust it

1. **Run it on Intel driver 32.0.101.9175.** That is the driver the 1 h 49 min 15 s run was made
   on, and the one this build is known to reach the world on. On 32.0.101.8974 this exact build has
   not been tried — 8974 is the driver the *larp* branch needs, because there 9175 removes the
   device while the world pipelines are created. Different layer, different answer; do not mix them.
2. **The picture was wrong in that run.** White frames and a bright left quarter (mean luma 254,
   99.9% clipped) — the title rendered and played, the tone mapping did not. larp on the same card
   and 8974 draws the same screens correctly (mean 73.1, 0.1% clipped) but never reaches the world.
   This branch restores the run that could be played, not the one that looked right.

## What is not here

- the title: keep `<game_dir>` with `game_scarlett_master.exe`, `appdata0.rpf` and
  `data\ttdb\graphics\ttdb_graphics.ttpf` (exactly 34,411,776 bytes)
- the pipeline cache: `cache\` rebuilds on first start, and the first world entry is slow without it
- `data\` beyond the one settings file: the title makes a fresh profile, which means the first-boot
  flow again
