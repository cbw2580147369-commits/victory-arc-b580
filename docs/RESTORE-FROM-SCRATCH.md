# Wipe the PC, put it back: what lives where

Written for one situation: the machine is wiped, nothing is left but the game folder and the two
Intel driver installers, and the work has to come back from this repository alone.

## What must survive the wipe (nothing else has to)

| keep | why | size |
|---|---|---|
| `E:\apps\GTAIV\GTA6.Xbox.v1.0.2.1-CYBERLEEK` | the title itself. It cannot live in a repository. Check that `data\ttdb\graphics\ttdb_graphics.ttpf` is exactly **34,411,776** bytes — a short one crashes the title seconds after the title screen at `+0x3e42541` | ~120 GB |
| `gfx_win_101.9175.exe` | the driver the 1 h 49 min run was made on, and **the one that reaches the world**. 862.6 MB, in `Downloads` | 0.86 GB |

That is the list. 8974 — the driver the machine runs today, and the one the larp branch needs — is not
in `Downloads` any more, so a wipe costs you that download and nothing else. Its SHA256 is
`55F70B3BF4DF43B46F1C776903DED06E6F5ACDB73538D005F4443D3043BD6853`; 9175's is in
`docs/INTEL-ECOSYSTEM-2026-12-02.md`. Everything else — caches, logs, build trees, downloaded zips —
is either in this repository or rebuilds itself.

## The three branches

| branch | what it is | how far it gets |
|---|---|---|
| `main` (this one) | the field report, the diagnostics, the switches, the evidence | — |
| `runtime-victory-v1` | **the build that reached the point where the game asks you to shoot**: `victory.exe` 14.54 MB, Agility 1.620.2, the launcher with every switch, and `profile\7952987A\` — the save slot that run was played from (236.9 KB), the profile record, the display settings, the title's own crash log | **in the world, 1 h 49 min 15 s, walking the prison**, on driver **9175**. Picture is wrong (white, mean luma 254, 99.9% clipped) but it plays |
| `runtime-larp-v1.2.3` | larp v1.2.3: `larp.exe` 16.63 MB, the 86 replacement programs, Agility 1.620.2, FSR, the tuned launcher | the setup flow **renders correctly** (mean 73.1, 0.1% clipped) and all 61,083 pipelines compile, but **the world is never reached** — the device is removed at a mesh pipeline. Needs driver **8974** to get that far |
| `tree-959dcaf` | the source snapshot the victory build was made from, plus `VENDOR.md`, the build walkthrough | nothing runs until you build it: Rust toolchain, `cargo build --profile diag -p victory`, Agility 1.620.2 beside the exe |

So: **to play, take `runtime-victory-v1` and driver 9175. To see the picture right, take
`runtime-larp-v1.2.3` and driver 8974, and expect to stop before the world.**

## Order of operations

1. Install the driver that matches the branch you are taking (9175 for victory, 8974 for larp).
2. Fetch the branch:
   ```
   git clone -b runtime-victory-v1 https://github.com/cbw2580147369-commits/victory-arc-b580.git victory
   ```
   If `github.com` refuses to answer on this network (it does, for hours at a time), download the
   branch as a zip from the repository page instead — `api.github.com` and `codeload.github.com`
   keep working when the git port does not.
3. `runtime-victory-v1`: `.\Victory\Play-Victory.ps1 -GameDir "<game folder>"`.
   `runtime-larp-v1.2.3`: run `Larp\bin\fsr\REBUILD-UPSCALER.ps1` once, point `Larp\game-dir.txt`
   at the game folder, then `Larp\series-s.cmd`.
4. First start compiles pipelines: victory ~20 minutes with a warm cache missing, larp 61,083
   pipelines in 10–20 minutes with `LARP_PRELOAD_THREADS=max` and `LARP_PIPELINE_BLOBS=0` (both
   already in its launcher). Do not interrupt — the cache persists and a restart resumes.
5. Controls on the victory build: **`C` is RT (fire), `Z` is LT (aim)**. On larp: left mouse or `X`
   fires, right mouse or `Z` aims.

## The one thing this repository cannot carry

The compiled pipeline caches. victory's cache was 0.97 GB, larp's 1.5 GB, and both rebuild from
nothing on first start. Budget the first launch accordingly and do not judge the frame rate until
the compilation counter has gone away.

## If something looks wrong afterwards

`docs/DIAGNOSTICS.md` has the log lines to look for; `docs/EVIDENCE.md` has the verbatim excerpts
behind every claim here. The short version: a device removal is `0x887A0020` or `0x887A0005` in
`play.log`, a shader compiler abort is `igc-default64.dll` with `0xc0000409` in the Windows
application log, and both are answered by changing the driver before changing anything else.
