# Integration survey, 2026-11-29: every public effort, and why they cannot be merged

This is what happened when the public field of GTA VI-on-PC efforts was collected and each
project's code was actually tried against this machine (Arc B580 12 GB, Windows 10 19045,
16 GB RAM). Short version: **the furthest public stack is built on an older base than the one
that runs here, and its patches do not port** - so the configuration in the README stays the
best one available, and what is left is memory, exposure and one camera-rotation fault.

## The field

A public tracker (PortWatch VI, 44 efforts, `data/tracker.json`) scores each project on one
scale: 50% for getting in, 50% for how well it plays. Twelve of the 44 have public code:

| Project | Line | Notes |
|---|---|---|
| `Marvisak/VIctory` | upstream | 1 fps in the world, no RT shadows |
| `fxceless/victory-fork` | VIctory + own fixes | **the base used here** (Nov 28, VIctory-NVIDIA tree) |
| `trustno1-coder/VIctory-NVIDIA` | upstream, NVIDIA | where PR #546 and the mesh work live |
| `DexNom/VIctory` (RayTime) | old fxceless line | AMD; ray tracing, FSR 4.1.2, `--no-rt` + `VICTORY_AMBIENT_FALLBACK=1` |
| `Zettrox/ztrx` | old fxceless line | 404 now |
| `uiliannn/VItoriaBr` | independent runtime | cherry-picks upstream commits |
| `stellarr-studio/kelvaroq` | **pinned `f85101b` + 64 patches** | claims 36 min 46 s without a crash on RTX 4090/32 GB |
| `xcl-dev/xcl` | Wine-style HLE | different architecture; cannot be merged |
| `brcly/TuxBox`, `Freminet/ScarlettX`, `omonkeyz/xbox-emulator`, `realdody/americas-recomp` | emulators / relinkers | no GTA VI frame |

Everything else on the board is private: Whiplash (17 fps now, 30 fps target), CGBJ (25 fps
average, 16 GB VRAM), suri, Doomsday, darkworldhm, NotNozy, omonkey. Belobug's AMD fork - the
one that was playable at 13-22 fps - was removed by GitHub on 27 November together with its
account, so its code cannot be inspected any more.

Nothing on the board had been tested on an Intel Arc card: this repository is the Intel entry.

## What was built, and what it did

### kelvaroq's whole stack, reproduced

```powershell
git init kel-stack; git -C kel-stack fetch --depth 1 origin f85101b6095e8cf3cecf8f0647cc7f5428daa177
git -C kel-stack checkout FETCH_HEAD
# 64 patches from kelvaroq/native/patches, in name order:
git apply --whitespace=nowarn <each>.patch          # 64/64 applied with no conflict
copy kelvaroq\native\kelvaroq-render  kel-stack\crates\kelvaroq-render
cargo build --profile diag -p victory --features diagnostics    # OK, 10 MB exe
```

It starts, maps the image, binds imports, then:

```
VIctory: unhandled exception 0xc0000005 at victory-image-b99f876b74d4a77f.dll+0xb5a5f8
         (read 0x68: nothing mapped there)
```

No frame, no window. That is the same fault the tracker records for every tree built on an
older base, and it is why kelvaroq's numbers cannot be reproduced here: its pinned base
predates the fix that made this title's translation path work on the 28 November tree.

### Their patches, on the tree that works

The ten patches with the most to give - `0041-mesh-launch-wide-hash` (mesh draws launched by
the card), `0044-copy-plain`, `0045-watch-reservation`, `0046-async-present-frame-waits`,
`0048-async-present-default`, `0039-rebar-copies`, `0026-pipeline-warm-list`,
`0032-contiguous-readback-copies`, `0035-copy-queue-budget`, `0036-asynchronous-queue-waits`
- were tried against the working base three ways:

| attempt | result |
|---|---|
| `git apply --3way` (with the old base's blobs fetched) | every patch rejected |
| `git apply -C1` (one line of context) | every patch rejected |
| `git apply -C0` (no context) | every patch rejected |

The two lines have diverged too far: the working tree is the VIctory-NVIDIA base, kelvaroq's
is the older fxceless line with 64 patches on top. Porting is a rewrite of each patch against
the new base, not a merge - which is what its own port patches 0001-0037 were for.

### DexNom RayTime

Same lineage as kelvaroq's base, same `+0xb5a5f8` on this game build. Its interesting piece -
`--no-rt` with `VICTORY_AMBIENT_FALLBACK=1`, a per-material diffuse ambient stand-in for the
missing ray-traced indirect light - lives in its `victory-shader` emit path and does not exist
in the newer base.

## Where this leaves the machine

| | here (B580, 16 GB, Series S 720p) | kelvaroq (RTX 5080, 32 GB, 4K) | Belobug (RX 9070 XT, 64 GB) |
|---|---|---|---|
| frame rate | 18-20 light views, 12-12.7 mid, 7-9 heavy | ~10 heavy at 4K | 13-22 |
| one session | **9 min 4 s** | 36 min 46 s | 41 min |
| peak private bytes | 24.7 GB (16 GB of RAM) | fits 32 GB | 40-46 GB |
| device removal | none (`VICTORY_MESH_REST=draw`) | none | none |

Measured on 2026-11-28/29 with the README's configuration:

| scene | draws/frame | fps |
|---|---|---|
| end of load | 367 | 20 |
| light view | 576-603 | 18 |
| intro field | 3691 | 12.7 |
| night street | 1118 | 12 |
| world | 1241-1500 | 9 |
| heaviest seen | 4600 | 7 |

End of session: the title's own breakpad reporter fires with `memory.load_percent=92`,
`system.memory.free=1194488` (1.19 GB). Not `0x887A0006`.

## The three gaps left

1. **Memory.** 24.7 GB of private bytes on 16 GB of RAM. Only more RAM moves that line; the
   texture room and the page file just delay it. kelvaroq's direct-memory layer (the game's
   memory in video memory behind the card's page tables, "22 ms of GPU work per open-world
   frame") is the real fix and is not public yet.
2. **Exposure.** The ocean section renders blown out white (frame brightness 189/255 averaged
   over the window) while interiors are too dark - the same pair of symptoms gilmarcs reports.
   `VICTORY_AMBIENT=0` changes nothing (228 vs 231 of 255), and the tree carries **no**
   exposure, tonemap, bloom or luminance switch at all, so there is no lever: it is a
   translation gap in the title's auto-exposure path.
3. **A GPU page fault when the camera rotates.** jstrdev's DRED trace puts it in `DispatchMesh`
   (mesh shader `f0c7efd2aceb2aaa`). It cannot be reproduced here yet: the keyboard has no
   mapping for the analogue sticks, so the camera never moves. A gamepad is the missing piece
   of test equipment, not of code.

## Reproducing the working configuration

```powershell
# once
git clone https://github.com/fxceless/victory-fork.git
git apply --reject patches/windows10-agility/*.diff      # or copy the two files, see that folder
git apply --reject patches/pr546-mesh-rest/pr546.diff    # one hunk by hand, see that folder
cargo build --profile diag -p victory --features diagnostics

# every run
.\scripts\launch-victory-play.ps1 -Extra 'VICTORY_MESH_REST=draw','VICTORY_TEXTURE_ROOM_PERCENT=60'
```

`--set` values must be separate: `powershell -File` joins an array into one comma-separated
string, and `victory play` deletes every `VICTORY_*` variable it was not told about, so a
joined value silently leaves the default in place (`mode=Bind` instead of `mode=Draw` in the
`victory_gpu::mesh_rest` log line).