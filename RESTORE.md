# larp runtime, exactly as it runs on the Arc B580

This branch is the **running installation**, not source. Copy `Larp\` out of this branch and it is
the folder that drew the title's setup flow on an Arc B580 12 GB at 1920x1080.

```
Larp\
├─ bin\
│  ├─ larp.exe                 16.63 MB   v1.2.3, build eb85fe36 (larpcity/larp)
│  ├─ launch.ps1                            the operator's tuned launcher, see "switches" below
│  ├─ configure.ps1
│  ├─ shader-replace\          13.85 MB   247 files: 86 replacement programs + .views/.interface
│  ├─ dlss\                   109.49 MB   nvngx_dlss 56.23 / nvngx_dlssd 46.10 / nvngx_dlssg 7.16
│  ├─ fsr\                     83.33 MB   upscaler 54.99 / framegeneration 28.30 / loader 0.04
│  ├─ D3D12\                   10.21 MB   D3D12Core 4.65 + d3d12SDKLayers 5.56 (Agility 1.620.2)
│  ├─ msvcp140.dll, vcruntime140.dll, vcruntime140_1.dll
├─ configure.cmd, series-s.cmd, series-x.cmd
├─ options.ini                             frame_rate 60, stream_budget 2500
├─ game-dir.txt                            E:\apps\GTAIV\GTA6.Xbox.v1.0.2.1-CYBERLEEK
├─ data\7952987A\settings.ini              resolution 1920x1080, upscaler off, frame_generation off,
│                                          async_compute off, transfer_queues off, motion_blur off
├─ BUILD.txt, README.txt, INSTALL-UPDATE.txt, controls.example.ini
```

**Not here, on purpose:** `cache\` (1.5 GB of compiled pipelines — rebuilt on first run, 10–20
minutes), `logs\`, the game itself.

## Restore in full

1. `git clone -b runtime-larp-v1.2.3 https://github.com/cbw2580147369-commits/victory-arc-b580.git`
2. Move `Larp\` anywhere with room for 1.5 GB of cache, e.g. `D:\Larp\`.
3. Install **Intel graphics driver 32.0.101.8974** — not 9175. On 9175 this title removes the
   device (`0x887A0020`) while creating its world pipelines; 8974 does not. Files:
   `gfx_win_101.8974.exe`, 872.2 MB, SHA256 `55F70B3BF4DF43B46F1C776903DED06E6F5ACDB73538D005F4443D3043BD6853`.
4. Check `<game_dir>\data\ttdb\graphics\ttdb_graphics.ttpf` is exactly **34,411,776** bytes. A
   short one crashes the title seconds after the title screen at `+0x3e42541`.
5. Point `Larp\game-dir.txt` at the game folder (one line, no quotes).
6. Run `series-s.cmd`. First start compiles ~61,000 pipelines; watch the counter at the top.
   Do **not** interrupt it: the cache is kept, and a restart resumes.

## Switches the launcher sets, and why

| switch | value | why |
|---|---|---|
| `LARP_PRELOAD_THREADS` | `max` | 12 cores instead of 1.5 — 295 pipelines/min instead of 77 |
| `LARP_PIPELINE_BLOBS` | `0` | restoring pipelines from disk blobs runs single-threaded here: 78/min against ~600/min compiling. Without this a start takes 13 hours instead of 20 minutes |
| `LARP_LEAVE_OUT` | `7c649c422f6208e4,c3f65a5eb6b8cbb3` | these two replaced pixel programs kill Intel's compiler outright (`igc-default64.dll`, `0xc0000409`). Skipping them lets the run continue |
| `LARP_PIPELINE_WAIT_MS` | `8` | spreads compilation across frames instead of bursting |
| `LARP_D3D12_DRED` | `1` | names the command and pipeline in the log when the device is removed |
| `LARP_CONTROLS` | `mnk` | keyboard and mouse: **left button or `X` fires, right button or `Z` aims**, mouse looks, `F10` opens the layer's menu, `F9` the performance panel |
| `LARP_TRAINER` | `1` | the launcher's own default |

`bin\launch.ps1` in this branch already carries all of them; `-SeriesS` is the memory profile the
B580 runs best with (`stream_budget = 2500` in `options.ini`).

## Where this got to on the B580

- Setup flow (language, accessibility, finish setup, legal notices): **renders correctly** — mean
  luma 73.1, 0.1% clipped, left-quarter seam 9.5 luma levels.
- Pipeline compilation: completes, 61,083 pipelines, ~20 minutes.
- **World entry: not reached.** Two walls, both inside Intel's stack:
  1. driver 9175 removes the device at the character screen (`0x887A0020`, "removed outside our
     command lists") — cured by 8974;
  2. on 8974, `igc-default64.dll` aborts at `0xc0000409` part-way through the world batch, and a
     run that got further was removed right after a **mesh** pipeline was created
     (`[mesh 51536875960f1836, pixel 1f9283aebc006d15]`).

So this branch restores the installation to the state in which it draws the title correctly and
compiles everything — not to a state in which the world runs. Whoever picks this up starts at the
mesh-pipeline removal.
