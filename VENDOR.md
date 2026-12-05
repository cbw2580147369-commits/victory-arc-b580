# This branch is a source snapshot, so nothing here needs the blocked repository

`fxceless/victory-fork` answers **HTTP 451** since the 2026-12-01 notices. Every guide that
said `git clone https://github.com/fxceless/victory-fork.git` therefore stops working at that
line. This branch carries the tree itself, so a build can start from here:

```powershell
git clone https://github.com/cbw2580147369-commits/victory-arc-b580.git
cd victory-arc-b580
git checkout tree-959dcaf
cargo build --release
```

Or without git:

```powershell
curl -L -o tree.zip https://codeload.github.com/cbw2580147369-commits/victory-arc-b580/zip/refs/heads/tree-959dcaf
Expand-Archive tree.zip -DestinationPath .
```

## What is in it

The working tree this project has been running on, unchanged except as noted:

- **base**: `fxceless/victory-fork` at `959dcaf` (the 28 November main - the `VIctory-NVIDIA`
  base the guide's recipe was written against)
- **Agility SDK** exports, so the D3D12 calls the title makes exist on a shipping driver
- **PR #546** hand-merged: `VICTORY_MESH_REST` with its `off` / `bind` / `draw` modes lives in
  `crates/victory-gpu/src/host/mesh_rest.rs`. `draw` is the mode that keeps sessions alive on
  this card; `bind` is the default on Intel.

Nothing else was changed. There is no `.git` from upstream, so `git log` here starts at the
snapshot.

## What is deliberately not in it

- **no game files**, no packfiles, no keys: this is the recompilation layer only. You bring
  your own copy of the title.
- no `target/`, no shader or pipeline caches, no `victory-data-*` directories.
- no third-party binaries.

## Building it

Rust toolchain is pinned in `rust-toolchain.toml`; `Cargo.lock` is included so the dependency
set is the one that was tested. `apps/` holds the launchers, `scripts/` the helpers this
project's guide refers to.

The build this tree produced is the one measured in the guide: on an Arc B580 12 GB with
driver 32.0.101.9175, Series S profile and ray tracing off, a session ran **1 h 49 min** -
the longest recorded - against 7-23 min with ray tracing on.

## Credit and the takedown

The layer is not this project's work. `VIctory` is a Rust recompilation layer for Xbox
Series X/S titles, and this tree is a fork of a fork: fxceless' fork of the VIctory-NVIDIA
line, from Belobug's and others' work before it. The `VICTORY_MESH_REST` idea and PR #546 are
gilmarcs'; the `draw`-mode recipe and `TEXTURE_ROOM_PERCENT=60` are jstrdev's. `CREDITS.md` on
the main branch lists the rest.

If a rights holder objects to this snapshot, say so in an issue and it comes down.
## Building it, start to finish

Everything below was run on this machine, in this order. Nothing needs the blocked
repositories; the one download is the Agility SDK runtime from nuget.org.

### 1. Toolchain

```powershell
winget install Rustlang.Rustup
winget install Microsoft.VisualStudio.2022.BuildTools --override "--quiet --add Microsoft.VisualStudio.Workload.VCTools --includeRecommended"
rustup default stable-x86_64-pc-windows-msvc
```

`rust-toolchain.toml` pins the exact toolchain; `Cargo.lock` is included, so leave both alone
if you want the dependency set that was tested.

### 2. The build

```powershell
cargo build --profile diag -p victory --features diagnostics
```

Output: `target\diag\victory.exe`. The diagnostics profile matters - every number in the
guide (`docs/STATUS-2026-11-29.md`) was measured on it, and it is the one that writes the
crash and pipeline logs the guide quotes. A plain `--release` build also works and is smaller,
but you lose those logs.

First build takes a while and pulls ~1 GB of crates.

### 3. The Agility SDK runtime, next to the binary

The layer asks for D3D12 features through the Agility SDK, and Windows 10 does not ship a
runtime new enough to answer. Two files go beside the executable.

```powershell
# 33.4 MB, HTTP 200 from nuget.org
curl.exe -L -o agility.nupkg https://api.nuget.org/v3-flatcontainer/microsoft.direct3d.d3d12/1.620.2/microsoft.direct3d.d3d12.1.620.2.nupkg
Copy-Item agility.nupkg agility.zip
Expand-Archive agility.zip -DestinationPath agility

New-Item -ItemType Directory -Force target\diag\D3D12 | Out-Null
Copy-Item agility\build\native\bin\x64\D3D12Core.dll      target\diag\D3D12\
Copy-Item agility\build\native\bin\x64\d3d12SDKLayers.dll target\diag\D3D12\
```

Check the sizes - they identify the version better than the filename does:

| file | bytes |
|---|---|
| `target\diag\D3D12\D3D12Core.dll` | **4874024** |
| `target\diag\D3D12\d3d12SDKLayers.dll` | **5832504** |

Then check the exports made it into the binary:

```powershell
strings target\diag\victory.exe | findstr D3D12SDK
```

You want both `D3D12SDKVersion` and `D3D12SDKPath` printed. If that comes back empty, the
Agility shim did not compile in - that is `patches/windows10-agility` on the main branch, and
this snapshot already has it, so an empty result means something else went wrong in the build.

### 4. Point it at your copy of the title

`victory.toml` next to the binary:

```toml
game_dir = "D:\\Games\\GTA6.Xbox.v1.0.2.1"
```

The layer reads the game directory and nothing else; it does not modify game files. Keep a
backup anyway.

### 5. Run it

The launchers in `apps/` do this for you. What they set, and the two switches that matter on
an Intel Arc card:

| variable | value | why |
|---|---|---|
| `VICTORY_CACHE_DIR` | a directory you keep between runs | translated shaders and pipelines; a warm cache is the difference between a stall every launch and none |
| `VICTORY_DATA_DIR` | a directory you keep between runs | the title's profile - after the first-boot flow it stops asking |
| `VICTORY_MESH_REST` | `draw` | `off` and `bind` both end sessions early on this hardware; `draw` is the one that keeps them alive |
| ray tracing | **off** (`-NoBvh` with the launcher) | the single biggest lever found so far: on, nothing here passed 23 minutes; off, 1 h 49 min |

`victory play` deletes every `VICTORY_*` variable you did not pass to it with `--set`, so set
switches through the launcher rather than by hand in the environment, or the log's
`switches:` line will not match what you thought you asked for.

### 6. If the picture is wrong

Press `F1` in game. The layer has its own settings menu - white text on a black box - with
`WATER LIGHT`, `LIGHT ESTIMATE`, `FOG CAP`, `RAY TRACING (SLOW, BROKEN)` and the rest, plus
`SAVE AND RESTART NOW` and `RESET ALL TO PLAY DEFAULTS`. The keyboard maps to a stand-in pad
as follows: `Z`/`C` are the triggers, `W A S D` and `I J K L` the sticks, `Enter`/`Backspace`
are A/B, `X`/`Y` as labelled, `Esc` is Start, `Tab` is View, `Q`/`E` the bumpers.

One known defect to expect on this card: the left quarter of the screen is lit differently
from the rest - 47 to 54 luma levels bright in the frames measured here - with blocky patches
elsewhere. It is the 32-lane wave approximation, not a bad install.
