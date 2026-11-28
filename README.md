# VIctory on Intel Arc B580 - field report and working recipe

Everything here was measured on one machine, in November 2026, against
[fxceless/victory-fork](https://github.com/fxceless/victory-fork). It is not a fork: no VIctory
code lives in this repository. It is the deployment path, the configuration that reaches the
game's world frames on an Intel Arc B580, the diagnostics that explain the remaining failure,
and the log evidence behind every claim.

If you are on an NVIDIA or AMD card, this is probably not the guide you want - but the
memory-commit and diagnostics sections apply to everyone.

> **2026-11-28 update - read this first.** Upstream changed base on 27 November: the fork's
> main branch is now the VIctory-NVIDIA tree, and its own line stopped. On that base an Arc
> B580 **does render the title's menu UI** (account picker, first-run wizard, legal notices,
> terms) at 30 fps, which the table below says it does not; the run then ends inside the
> intro mission by the title's own fatal path, not by `0x887A0006`. Windows 10 needs the
> Agility SDK exports restored, which upstream's new base no longer carries:
> [`docs/UPDATE-2026-11-28.md`](docs/UPDATE-2026-11-28.md) and
> [`patches/windows10-agility/`](patches/windows10-agility/) have the numbers, the
> screenshots and the patch. Everything below describes the pre-switch tree.

---

## What actually works

| Stage | Arc B580 (12 GB), driver 32.0.101.9175 |
|---|---|
| Launcher boots the Xbox title | yes |
| Account picker / UI text size / legal notices / terms | yes, renders |
| Boot artwork, Rockstar logo, both menu artworks | yes, renders, correct colours |
| Menu UI (text, buttons) | no - blank unless the hanging compute is allowed to run, and then the driver drops the device |
| Game world | yes, briefly: up to 3540 draws/frame at ~2 fps, ~20 GB private |
| Stays up | no - the Intel driver returns `0x887A0006` after 15 s to 2 min |

Whether a given launch reaches the world is a lottery. See
[why it is a lottery](#why-each-launch-is-a-lottery).

## What you need

### Hardware

- Intel Arc GPU (tested: Arc B580 12 GB). 16 GB of system RAM works, but see below.
- 250 GB free disk for the game, plus ~10 GB for build output and the shader cache.
- A second SSD for the pagefile. This is not optional on a 16 GB machine (see
  [memory](#memory-this-is-a-hard-requirement-not-a-tip)).

### Software, from a clean Windows 10/11 install

| Software | Version used | Why |
|---|---|---|
| Windows 10 22H2 (19045) or Windows 11 | 19045 | Agility SDK needs a recent OS build |
| Intel Arc graphics driver | 32.0.101.9175 | newer than 9034; changed the failure mode from `0x887A0020` to `0x887A0006` |
| Visual Studio 2022 Build Tools, "Desktop development with C++" | 17.x | MSVC linker + Windows SDK |
| Rust (rustup, stable, `x86_64-pc-windows-msvc`) | 1.8x | builds VIctory |
| Git for Windows (or any git) | 2.4x+ | clone the upstream tree |
| DirectX 12 Agility SDK **1.620.2** | `D3D12Core.dll` 620 | the Windows 10 inbox runtime caps at shader model 6.5 |

Nothing else. No Python, no Node, no game mods.

## Setup from scratch

```powershell
# 1. Rust + MSVC toolchain
winget install Rustlang.Rustup
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
rustup default stable-x86_64-pc-windows-msvc

# 2. clone the upstream tree (pick the commit that works for you, see NOTES.md)
git clone https://github.com/fxceless/victory-fork.git
cd victory-fork

# 3. build (release is enough; the diagnostics profile in docs/DIAGNOSTICS.md gives DRED detail)
cargo build --release -p victory

# 4. DirectX 12 Agility SDK next to the binary
#    download the 1.620.2 nuget, unzip, then:
#    <tree>\target\release\D3D12\D3D12Core.dll
```

The Agility SDK matters: without it the title fails to create its device on Windows 10.

## Getting into the game

### 1. Point VIctory at your copy of the game

`victory.toml`, next to the binary:

```toml
game_dir = "D:\\Games\\GTA6.Xbox.v1.0.2.1"
```

Only the read path matters. VIctory does not modify game files - keep a backup anyway, the
game directory is 100+ files and ~200 GB.

### 2. Environment

| Variable | Value | Why |
|---|---|---|
| `VICTORY_CACHE_DIR` | a directory you keep between runs | translated shaders and pipelines live here; a warm cache is the difference between a black screen and a rendered menu |
| `VICTORY_DATA_DIR` | a directory you keep between runs | the title's profile: once the first-boot flow is done, it stops asking |
| `VICTORY_NO_WATCHDOG` | `1` | the watchdog aborts runs that look slow; on Arc everything looks slow |
| `VICTORY_SKIP_PIPELINES` | `c1488f485ad606fb` | skips the compute program that hangs the Intel driver (see [evidence](docs/EVIDENCE.md)). Costs you the menu UI, keeps the process alive |
| `VICTORY_D3D12_DRED` | `1` | only for diagnostics builds: gives breadcrumbs naming the command that killed the device |

### 3. Launch

```powershell
.\scripts\launch-victory.ps1
```

or double-click `scripts\start.bat`. The script:

1. launches the title with the environment above,
2. waits for the window, presses A three times (account picker -> splash -> menu artwork),
3. then stops touching the keyboard and lets the title load,
4. watches the window title (`N draws/frame`) and relaunches if the run died before reaching
   world frames.

Do not press keys during loading. Pressing A while the world loads moves the driver hang much
earlier - 3540 draws/frame becomes 430 in the same run.

First run: the shader cache is empty, so translation happens live. Expect the first launch to
sit on the artwork for several minutes, and expect `dropped N without a host pipeline` in the
log until the cache fills.

### 4. Controls

The keyboard only stands in for buttons while the VIctory window has focus:

```
Enter = A      Backspace = B      arrows = d-pad      Esc = Menu      O = B
```

There is no keyboard mapping for the analogue sticks, so walking needs a real XInput gamepad.

## Why each launch is a lottery

The device hang is not tied to one frame number. With the same command line:

- run 1: reached 3540 draws/frame at 2 fps, then `0x887A0006`
- run 2: died at 430 draws/frame
- run 3: died during world load at ~22 GB private
- run 4: died at 12 draws/frame, within seconds

The deadline lands in a different submission list each time, which is what points at the
driver rather than at a deterministic translation bug. The launcher's retry loop exists
because of this: one attempt in two or three gets far enough to show the world.

## Memory: this is a hard requirement, not a tip

The upstream README for the memory-hungry forks says 40-46 GB of private memory and 64 GB of
RAM recommended. That is accurate. On 16 GB of RAM with a default pagefile:

```
commit limit 21.4 GB  ->  memory allocation of 1114128 bytes failed
```

which looks exactly like a crash. Fix:

```powershell
# elevated
Set-CimInstance -InputObject (Get-CimInstance Win32_ComputerSystem) -Property @{ AutomaticManagedPagefile = $false }
New-CimInstance -ClassName Win32_PageFileSetting -Property @{
    Name = 'D:\pagefile.sys'; InitialSize = [uint32]40960; MaximumSize = [uint32]81920 }
# reboot
```

That takes the commit limit from 21.4 GB to ~61 GB and the allocation failures stop.

## Things that did not help on this GPU

| Attempt | Result |
|---|---|
| `TdrDelay` / `TdrDdiDelay` 2 s -> 120 s (rebooted) | no change; the frames before the hang were 27 ms and 346 ms, so it is not a TDR timeout |
| `VICTORY_MESH_TEST=1` (skip mesh draws) | still `0x887A0006`, 33 submissions ahead |
| 1920x1080 desktop instead of 2560x1440 | no change |
| `VICTORY_TEXTURE_BUDGET_MB=7000` | hangs earlier: 444 draws/frame instead of 3540 |
| `VICTORY_D3D12_WARP=1` | 0 draws/frame, `dropped 14 without a host pipeline (0 being made)` |
| current main, PR #854 head, jstrdev `0b0074e`, Belobug AMD fork | all die at `victory-image-*.dll+0xb5a5f8 (read 0x68)` before drawing anything |

## Repository layout

```
README.md              this file
README.zh-CN.md        中文版
CREDITS.md             whose work this builds on
NOTES.md               which upstream commits/binaries were tried, and how to pick one
docs/EVIDENCE.md       DRED breadcrumbs and log excerpts behind every claim
docs/DIAGNOSTICS.md    how to get the breadcrumbs yourself
scripts/               launchers (config-driven, no hard-coded paths)
```

## Licence and scope

Scripts and text in this repository: MIT. VIctory itself is a separate project under its own
licence - see [CREDITS.md](CREDITS.md).

No game files, no shader caches and no copyrighted assets are included or redistributed here.
You need your own copy of the title.