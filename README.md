# VIctory on Intel Arc B580 - field report and working recipe

Everything here was measured on one machine (November 2026): Intel Arc B580 12 GB, Windows 10
22H2 19045, Ryzen 5 5600, 16 GB RAM, Intel driver 32.0.101.9175, against
[fxceless/victory-fork](https://github.com/fxceless/victory-fork) (which since 27 November 2026
is based on [trustno1-coder/VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA)).

It is not a fork: no VIctory code lives in this repository. It is the deployment path, the
patches a Windows 10 / Arc machine needs, the configuration that reaches the game's world at a
playable-ish frame rate, the diagnostics behind every claim, and the log and screenshot evidence.

If you are on NVIDIA, most of this does not apply - but the memory section and
[`patches/pr546-mesh-rest/`](patches/pr546-mesh-rest/) (the Arc driver hang) still do.

**Starting from a wiped machine?** [`docs/RESTORE-FROM-SCRATCH.md`](docs/RESTORE-FROM-SCRATCH.md)
lists the four branches of this repository, the driver each runtime branch needs, and the three
things that have to survive the wipe. Two of the branches are the running installations themselves -
`runtime-victory-v1` is the build that reached the point where the game asks you to shoot, and
`runtime-larp-v1.2.3` is the one that draws the title correctly but stops before the world.

---

## Where this stands now

| Stage | Arc B580 (12 GB), Windows 10 19045 |
|---|---|
| Launcher boots the Xbox title | yes |
| Account picker / first-run wizard / legal notices / terms | **renders, with text and buttons**, 30 fps |
| Boot artwork, Rockstar logo, splash artworks | yes, correct colours |
| Game world | **yes: intro field at 12.7 fps / 3691 draws/frame, night street at 12 fps / 1118 draws, light views up to 18 fps** |
| Stays up | **yes - 1 h 49 min 15 s with ray tracing off** (walking the prison, 2026-12-02); 544 s (9 min 4 s) walking the night street and 21 min 37 s standing in an interior with ray tracing on; 28 min 25 s in cutscenes. `VICTORY_BVH_BUILDER=0` is the single biggest lever: nothing passed 23 min with it on |
| `DXGI_ERROR_DEVICE_HUNG` | **no longer happens** once the mesh-rest patch is in; the one removal since came from a texture-budget cap, not from the mesh path. The other deaths are the title's memory supervisor, and one crash inside the input method - see [`docs/STATUS-2026-11-29.md`](docs/STATUS-2026-11-29.md) |

That is a different machine than the one this document described in its first revision, where
the UI never rendered and the driver dropped the device within seconds to two minutes. What
changed:

1. **27 November**: upstream moved to the VIctory-NVIDIA base, which renders the title's UI
   where the old tree only drew artwork. Numbers: [`docs/UPDATE-2026-11-28.md`](docs/UPDATE-2026-11-28.md).
2. **The Agility SDK exports** have to be restored on Windows 10, because the new base dropped
   them: [`patches/windows10-agility/`](patches/windows10-agility/).
3. **PR #546, `VICTORY_MESH_REST`** - a mesh pipeline left bound on a command list was enough
   to hang the Intel driver (found by gilmarcs on the same card, discussed in
   [VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227)). With the
   patch: 3 fps -> 12 fps at a comparable draw count and no device hang.
   Numbers, hand-merge note and diff: [`patches/pr546-mesh-rest/`](patches/pr546-mesh-rest/).
4. **`VICTORY_TEXTURE_ROOM_PERCENT=60`** on a 16 GB machine: survives 210 s at the world instead
   of 40-60 s, peaks at 18 fps in light views.

## What you need

### Hardware

- Intel Arc GPU (tested: Arc B580 12 GB).
- **16 GB of RAM gets you three minutes of gameplay; 32 GB is what this actually wants** - both
  other B580 reporters in #227 run out of memory the same way. See [memory](#memory-this-is-what-ends-it).
- 250 GB free disk for the title, ~10 GB for build output and the shader cache.
- A second SSD for the pagefile on a 16 GB machine (see [memory](#memory-this-is-what-ends-it)).

### Software, from a clean Windows install

| Software | Version used | Why |
|---|---|---|
| Windows 10 22H2 (19045) or Windows 11 | 19045 | Windows 10 needs the Agility SDK path below; Windows 11 needs nothing extra |
| Intel Arc graphics driver | 32.0.101.9175 | the version everything here was measured on |
| Visual Studio 2022 Build Tools, "Desktop development with C++" | 17.x | MSVC linker + Windows SDK |
| Rust (rustup, stable, `x86_64-pc-windows-msvc`) | 1.98.1 | the tree pins its toolchain in `rust-toolchain.toml` |
| Git for Windows (or any git) | 2.4x+ | clone, and apply the patches |
| DirectX 12 Agility SDK **1.620.2** | `D3D12Core.dll` 620 | the Windows 10 in-box runtime caps at shader model 6.5 and refuses the title's root flags |

Nothing else. No Python, no Node, no game mods.

## Setup from scratch

```powershell
# 1. Rust + MSVC toolchain
winget install Rustlang.Rustup
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
rustup default stable-x86_64-pc-windows-msvc

# 2. the tree
#    fxceless/victory-fork answers 451 since the 2026-12-01 notices, so take the snapshot
#    this repository carries instead. It is the same 28 November main with the two patches
#    in step 3 already applied.
git clone -b tree-959dcaf https://github.com/cbw2580147369-commits/victory-arc-b580.git
cd victory-arc-b580

# 3. the two patches this machine needs - SKIP THIS STEP with the snapshot above,
#    which already has both. Do it only if you are on a tree of your own.
#    a) Windows 10 Agility SDK exports (the new base dropped them)
copy ..\patches\windows10-agility\agility.rs apps\victory\src\
copy ..\patches\windows10-agility\build.rs   apps\victory\
#       then add one line to apps\victory\src\main.rs:   mod agility;
#    b) PR #546, the mesh-rest patch (Intel driver hang)
git apply --reject --whitespace=nowarn ..\patches\pr546-mesh-rest\pr546.diff
#       one hunk conflicts in DrawState::set_pipeline; insert these three lines
#       after `self.host_pipeline = p.pso.as_raw() as usize;`
#           if p.mesh {
#               list.mesh_bound();
#           }
#       then delete crates\victory-gpu\src\draw.rs.rej

# 4. build - the diagnostics profile is what every number here was measured on
cargo build --profile diag -p victory --features diagnostics

# 5. the Agility SDK runtime next to the binary
#    unzip the 1.620.2 nuget so that you have:
#    <tree>\target\diag\D3D12\D3D12Core.dll      (4874024 bytes)
#    <tree>\target\diag\D3D12\d3d12SDKLayers.dll
```

Check step 3a took: `strings target\diag\victory.exe | findstr D3D12SDK` shows both names.

## Getting into the game

### 1. Point VIctory at your copy of the title

`victory.toml` next to the binary, or the two directory variables below:

```toml
game_dir = "D:\\Games\\GTA6.Xbox.v1.0.2.1"
```

Only the read path matters. VIctory does not modify game files - keep a backup anyway, the
directory is 100+ files and ~200 GB.

### 2. Environment

The launcher and `victory play` set all of this themselves; this is what matters and why:

| Variable | Value | Why |
|---|---|---|
| `VICTORY_CACHE_DIR` | one directory you keep between runs | translated shaders and pipelines; a warm cache is the difference between a black screen and a rendered menu |
| `VICTORY_DATA_DIR` | one directory you keep between runs | the title's profile: once the first-boot flow is done it stops asking |
| `VICTORY_MESH_REST` | `bind` | **the fix for the Arc hang**; already the default on Intel cards, written out only so the log line is explicit |
| `VICTORY_TEXTURE_ROOM_PERCENT` | `60` | on 16 GB: fewer textures resident, 210 s at the world instead of 40-60 s |
| `VICTORY_NO_WATCHDOG` | `1` | the watchdog aborts runs that look slow; at 12 fps everything looks slow |
| `VICTORY_D3D12_DRED` | `light` | diagnostics builds only: breadcrumbs if a device is lost again |

`VICTORY_SKIP_PIPELINES=c1488f485ad606fb` was the workaround on the *old* tree (it skipped the
compute program that hung the driver, at the cost of the entire menu UI). With #546 it is not
needed: leave it at `none`.

### 3. Launch

```powershell
.\scripts\launch-victory-play.ps1
# or, with the 16 GB memory setting and the mesh fix named explicitly:
.\scripts\launch-victory-play.ps1 -Extra 'VICTORY_MESH_REST=bind','VICTORY_TEXTURE_ROOM_PERCENT=60'
```

That script runs upstream's own recipe (`victory play --series-s --dlss off --fps 30`), which
applies the ~60 switches in `apps/victory/src/play.rs` - ambient, relay, thin, upload-ahead and
so on. It also redirects `LOCALAPPDATA` into the tree, because `victory play` keeps its settings
and logs in `%LOCALAPPDATA%\victory` and a confined shell cannot write there.

Then:

1. press **A** at the account picker, and through the first-run wizard and the legal screens;
2. after the terms screen, **stop touching the keyboard**. Each of those screens can take 40-90 s
   the first time in a run while pipelines are built;
3. watch the window title: `N draws/frame`. Under ~1200 draws you should see 9-18 fps; the intro
   field and street scenes sit at 7-12 fps.

Use the mouse/keyboard only through `victory play`'s own menu if you want to change resolution or
the frame cap: **F1** is the settings menu, **F3** the stats panel.

### 4. Controls

The keyboard only stands in for buttons while the VIctory window has focus:

```
Enter = A      Backspace = B      arrows = d-pad      Esc = Menu      O = B
Q/E = bumpers  F/H = stick clicks
```

There is no keyboard mapping for the analogue sticks, so walking needs a real XInput gamepad.

## Why it used to be a lottery, and what fixed it

The old revision of this document recorded four launches with the same command line ending at
3540, 430, ~22 GB and 12 draws/frame, and concluded "the deadline lands in a different
submission list each time, so it is the driver". That was right, and gilmarcs then found the
trigger in [VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227):

> **a mesh pipeline staying bound on a command list** while the title records the commands that
> follow it (copies, clears, dispatches, barriers) is enough to hang the Arc driver. No mesh draw
> is needed - binding the PSO is enough, and the pipeline's contents do not matter.

The workaround puts a plain pipeline back in place before anything else is recorded
(`VICTORY_MESH_REST`, PR #546, on by default for Intel cards). After it, the same machine goes
from 3 fps and a device hang to 12-18 fps and **no `0x887A0006` at all** in every run since.
The old `VICTORY_SKIP_PIPELINES` workaround is no longer needed.

## Frame rate, measured

Series S profile, `--fps 30`, warm cache, #546 in place:

| scene / moment | draws/frame | fps | ms/frame |
|---|---|---|---|
| end of load | 367 | 20 | 50 |
| light view | 576-603 | 18 | 55-57 |
| intro field | 3691 | 12.7 | 79 |
| night street | 1118 | 12 | 81 |
| world, heavier | 1241-1500 | 9 | 113-142 |
| world, heaviest seen | 4600 | 7 | 146 |

For comparison, before the mesh-rest patch: 1448 draws/frame at **3 fps (311 ms)**.

Do not chase the frame rate with resolution on 16 GB: Series X at `--res 1080to1440` measured
2-4 fps and 21.8-24.3 GB private, and died inside a minute. `--res` only applies without
`--series-s`, and the bigger pools cost more than the smaller render target saves.

## Memory: this is what ends it

The title's own supervisor ends the session when it runs out of headroom, and on 16 GB it always
does: private bytes reach 19-23 GB, physical memory is down to 0.4-1.2 GB, the page file takes
over, frames go to seconds each, and the process goes.

What helps, in order:

1. **32 GB of RAM.** Nothing else moves this line.
2. `VICTORY_TEXTURE_ROOM_PERCENT=60` (or `40` for more time, softer textures).
3. A big page file on a second SSD - it does not prevent the end, it delays it. On this machine:

```powershell
# elevated
Set-CimInstance -InputObject (Get-CimInstance Win32_ComputerSystem) -Property @{ AutomaticManagedPagefile = $false }
New-CimInstance -ClassName Win32_PageFileSetting -Property @{
    Name = 'D:\pagefile.sys'; InitialSize = [uint32]40960; MaximumSize = [uint32]81920 }
# reboot
```

That takes the commit limit from 21.4 GB to ~61 GB, and stops the allocation failures that look
exactly like a crash (`memory allocation of 1114128 bytes failed`).

## Things that did not help on this GPU

Kept so nobody repeats them:

| Attempt | Result |
|---|---|
| `TdrDelay` / `TdrDdiDelay` 2 s -> 120 s (rebooted) | no change; the frames before the hang were 27 ms and 346 ms, so it was not a TDR timeout |
| `VICTORY_MESH_TEST=1` (skip mesh draws) | still `0x887A0006` - because binding is enough, not drawing |
| desktop at 1920x1080 instead of 2560x1440 | no change |
| `VICTORY_TEXTURE_BUDGET_MB=7000` on the old tree | hung earlier: 444 draws/frame instead of 3540 |
| `VICTORY_D3D12_WARP=1` | 0 draws/frame, `dropped 14 without a host pipeline (0 being made)` |
| `VICTORY_AMBIENT=0` (to explain all-white frames) | no effect: 228/255 vs 231/255, so the white frames were the driver in its hanging state, not the light estimate. With #546 the same scene renders with correct colour |
| Series X + `--res 1080to1440` on 16 GB | worse: 2-4 fps, 24.3 GB private, dead in a minute |
| old tree, PR #854 head, jstrdev `0b0074e`, Belobug AMD fork | all died at `victory-image-*.dll+0xb5a5f8 (read 0x68)` before drawing anything |

## Repository layout

```
README.md                    this file
README.zh-CN.md              中文版
CREDITS.md                   whose work this builds on
NOTES.md                     which upstream commits/binaries were tried, and how to pick one
docs/UPDATE-2026-11-28.md    the base switch, the UI, the numbers of this revision
docs/INTEGRATION-2026-11-29.md  every public effort tried against this machine, and why none of them
docs/INPUT-AND-MENUS.md       driving the title's menus from the keyboard, and what it cannot reach
docs/STATUS-2026-11-29.md     the state tonight, the mistakes corrected, and who found what
docs/EVIDENCE.md             log excerpts behind the older claims
docs/DIAGNOSTICS.md          how to get DRED breadcrumbs yourself
patches/windows10-agility/   the two D3D12 Agility SDK exports Windows 10 needs
patches/pr546-mesh-rest/     the Arc hang fix: diff, hand-merge note, measurements
scripts/                     launchers (config-driven, no hard-coded paths)
evidence/                    screenshots, per-sample CSVs and title crash logs by date
```

## Licence and scope

Scripts and text in this repository: MIT. VIctory itself is a separate project under its own
licence - see [CREDITS.md](CREDITS.md). The patches under `patches/` are upstream's own code:
the Agility exports from the old `fxceless/victory-fork` tree, PR #546 from gilmarcs.

No game files, no shader caches and no copyrighted assets are included or redistributed here.
You need your own copy of the title.