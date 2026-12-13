# larp runtime, exactly as it runs on the Arc B580

This branch is the **running installation**, not source. Everything the layer needs to start is
here; only the compiled pipeline cache is left out, because it rebuilds itself.

```
Larp\
├─ bin\
│  ├─ larp.exe                       16.63 MB   v1.2.3, build eb85fe36 (larpcity/larp)
│  ├─ launch.ps1                                the tuned launcher, switches listed below
│  ├─ configure.ps1
│  ├─ shader-replace\                13.85 MB   247 files: 86 replacement programs + .views/.interface
│  ├─ fsr\
│  │  ├─ amd_fidelityfx_framegeneration_dx12.dll  28.30 MB
│  │  ├─ amd_fidelityfx_loader_dx12.dll            0.04 MB
│  │  ├─ amd_fidelityfx_upscaler_dx12.dll.part1   30.00 MB \
│  │  ├─ amd_fidelityfx_upscaler_dx12.dll.part2   24.99 MB /  run REBUILD-UPSCALER.ps1 in this folder
│  │  └─ REBUILD-UPSCALER.ps1                    rejoins the two parts into the 54.99 MB DLL
│  ├─ D3D12\                         10.21 MB   D3D12Core 4.65 + d3d12SDKLayers 5.56 (Agility 1.620.2)
│  ├─ msvcp140.dll, vcruntime140.dll, vcruntime140_1.dll
├─ configure.cmd, series-s.cmd, series-x.cmd
├─ options.ini                                 frame_rate 60, stream_budget 2500
├─ game-dir.txt                                E:\apps\GTAIV\GTA6.Xbox.v1.0.2.1-CYBERLEEK
├─ data\7952987A\settings.ini                  resolution 1920x1080, upscaler off,
│                                              frame_generation off, async_compute off,
│                                              transfer_queues off, motion_blur off
├─ BUILD.txt, README.txt, INSTALL-UPDATE.txt, controls.example.ini
```

**Not here, on purpose:** `cache\` (1.5 GB of compiled pipelines — rebuilt on first run in 10–20
minutes), `logs\`, the game itself, and `bin\dlss\` (109 MB of NVIDIA DLLs that can never run on
this card — the layer says so and falls back to FSR). `NOT-INCLUDED.md` records that decision.

## Restore in full

1. `git clone -b runtime-larp-v1.2.3 https://github.com/cbw2580147369-commits/victory-arc-b580.git larp`
   (`git clone` needs github.com; if only api.github.com answers, download the branch as a zip from
   the repository page instead.)
2. Put `Larp\` somewhere with 1.5 GB to spare for the cache.
3. In `Larp\bin\fsr\`, run `REBUILD-UPSCALER.ps1` once. It writes the 54,990,032-byte
   `amd_fidelityfx_upscaler_dx12.dll` from the two parts, which only exist because GitHub's blob API
   refuses a single file that size. Only needed if you turn FSR on.
4. Install **Intel graphics driver 32.0.101.8974** — for *this* branch, not 9175. On 9175 this title
   removes the device (`0x887A0020`) while creating its world pipelines; on 8974 it does not. (The
   `runtime-victory-v1` branch is the other way round: that build plays the world on 9175. Different
   layer, different answer.) `gfx_win_101.8974.exe`, 872.2 MB, SHA256
   `55F70B3BF4DF43B46F1C776903DED06E6F5ACDB73538D005F4443D3043BD6853`.
5. Check `<game_dir>\data\ttdb\graphics\ttdb_graphics.ttpf` is exactly **34,411,776** bytes. A short
   one crashes the title seconds after the title screen (`+0x3e42541`).
6. Point `Larp\game-dir.txt` at the game folder, one line, no quotes.
7. Run `series-s.cmd`. The first start compiles ~61,000 pipelines with a counter across the top; do
   not interrupt it — the cache persists and a restart resumes.

## Switches the launcher sets, and why

| switch | value | why |
|---|---|---|
| `LARP_PRELOAD_THREADS` | `max` | 12 cores instead of 1.5 — 295 pipelines/min instead of 77 |
| `LARP_PIPELINE_BLOBS` | `0` | restoring pipelines from disk blobs runs single-threaded here: 78/min against ~600/min compiling, so 13 hours instead of 20 minutes |
| `LARP_LEAVE_OUT` | `7c649c422f6208e4,c3f65a5eb6b8cbb3` | these two replaced pixel programs kill Intel's compiler outright (`igc-default64.dll`, `0xc0000409`); skipping them lets the run continue |
| `LARP_PIPELINE_WAIT_MS` | `8` | spreads compilation across frames instead of bursting |
| `LARP_D3D12_DRED` | `1` | names the command and the pipeline in the log when the device is removed |
| `LARP_CONTROLS` | `mnk` | keyboard and mouse: **left button or `X` fires, right button or `Z` aims**, mouse looks, `F10` is the layer's menu, `F9` the performance panel |
| `LARP_TRAINER` | `1` | the launcher's own default |

`bin\launch.ps1` already carries all of them. `-SeriesS` is the memory profile the B580 runs best
with (`stream_budget = 2500`).

## How far this got on the B580

- Setup flow (language, accessibility, finish setup, legal notices): **renders correctly** — mean
  luma 73.1, 0.1% clipped, left-quarter seam 9.5 luma levels against 47–54 for the older tree.
- Pipeline compilation: completes — 61,083 pipelines, ~20 minutes.
- **World entry: not reached.** Two walls, both inside Intel's stack:
  1. driver 9175 removes the device at the character screen (`0x887A0020`, "the device was removed
     outside our command lists") — cured by 8974;
  2. on 8974, `igc-default64.dll` aborts at `0xc0000409` part-way through the world batch, and the
     run that got furthest was removed right after a **mesh** pipeline was created
     (`[mesh 51536875960f1836, pixel 1f9283aebc006d15]`).

So this branch restores the installation to the state where it draws the title correctly and
compiles everything — not to a state where the world runs. Whoever continues starts at the
mesh-pipeline removal.
