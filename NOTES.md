# NOTES - which trees were tried, which one is used now

Every experiment below ran on the same machine with the same game build
(`game_scarlett_master.exe`, title `7952987A`, v1.0.2.1), warm shader cache where noted.

## The tree to use

**`fxceless/victory-fork` main as of 2026-11-28** (the VIctory-NVIDIA base, commit `959dcaf` plus
the 27 November commits), built `--profile diag -p victory --features diagnostics`, with:

1. the Windows 10 Agility exports restored - `patches/windows10-agility/`;
2. PR #546, the mesh-rest patch - `patches/pr546-mesh-rest/` (one hunk hand-merged).

That combination renders the whole start-up UI, gets into the world, and **does not lose the
device**: 12.7 fps in the intro field, 12 fps on the night street, 18 fps in light views, until
the 16 GB machine runs out of memory ~210 s in.

## What was tried before that, and how it failed

| Tree | Build | Result |
|---|---|---|
| `fxceless/victory-fork` main, 2026-11-25 snapshot (`310c6eb6`) + Agility + watchdog hooks | diag | renders artwork only, **no UI text**, 30 fps, stable 20+ min; reaches world with `VICTORY_SKIP_PIPELINES=c1488f485ad606fb` up to 6787 draws/frame, then `0x887A0006` |
| the same tree without the skip | diag | the compute program that hangs the Arc driver kills the device inside the intro |
| `fxceless/victory-fork` main, 2026-11-28, **without** #546 | diag | full UI renders, world loads (5315 draws/frame at 2 fps), dies inside `fbk_stry000_FBK_STRY000_INTRO_min` by the title's own supervisor - and the frames come out all white while the driver is in that state |
| the same tree **with** #546 | diag | **12-18 fps, no device hang, correct colour** - this is the configuration in the README |
| [PR #854](https://github.com/fxceless/victory-fork/pull/854) head | release | fault at `victory-image-*.dll+0xb5a5f8 (read 0x68)` |
| jstrdev `0b0074e` | release | same fault |
| [Belobug AMD fork](https://github.com/Belobug/VIctory-Belobug-AMD) | release | same fault |
| [avatarmanz 7900XTX](https://github.com/avatarmanz/VIctory-7900XTX) | diag | same fault |

The `+0xb5a5f8` fault is in the title image, but it follows the translation path: those trees
report `host pipeline shaders=` **0** and a host root signature refusal (`0x80070057`) before
they die, i.e. no pipeline was ever created. A warm cache does not rescue them.

## How to pick a tree, five minutes after launch

```powershell
Get-Process victory | Select-Object MainWindowTitle
```

- `... N draws/frame` with a window: the tree translates - continue with the README;
- no window, then a `0xc0000005 ... +0xb5a5f8` line: wrong tree, try another;
- a window that shows artwork but never any UI text: the pre-27-November tree, or the new one
  without the Agility exports on Windows 10.

## Switches: what is used now, what was rejected and why

| Switch | Verdict |
|---|---|
| `VICTORY_MESH_REST=bind` | **used**; the fix for the Arc hang (PR #546). Default on Intel cards |
| `VICTORY_TEXTURE_ROOM_PERCENT=60` | **used** on 16 GB: 210 s at the world instead of 40-60 s |
| `VICTORY_SKIP_PIPELINES=c1488f485ad606fb` | was the old tree's workaround; **not needed** with #546, costs the whole UI when set |
| `--series-s` | **used**: 1280x720 inside, the only profile 16 GB can carry. Series X measured 2-4 fps and 24 GB |
| `--res 1080to1440` | rejected on 16 GB: ignored by `--series-s`, and with Series X it was strictly worse |
| `VICTORY_BVH_BUILDER` | now **on** - it is part of upstream's own `play` recipe. The earlier warning in #950 was about the old tree |
| `VICTORY_AMBIENT=0` | rejected: does not explain the all-white frames (228 vs 231 of 255), which were the driver in its hanging state |
| `VICTORY_MESH_TEST=1` (skip mesh draws) | rejected: binding a mesh pipeline is enough to hang the driver, drawing it is not the trigger |
| `VICTORY_D3D12_WARP=1` | rejected: 0 draws/frame |
| `TdrDelay` / `TdrDdiDelay` 120 s | no change; the frames before the hang were 27 ms and 346 ms, so it was never a timeout |
| `VICTORY_THIN` / `VICTORY_JOIN_PARTS` / `VICTORY_UPLOAD_AHEAD` | now set by `victory play`; they were unusable on the trees that faulted at `+0xb5a5f8` |

## Helpers kept in the tree

`VICTORY_HOST_WAVE` / `VICTORY_HOST_MAX_WAVE` do not change the `min=16 max=32` report on Arc;
the wave64 compute programs are translated to the paired form regardless.
`VICTORY_KEYS=<seconds>:<key>,...` (diagnostics builds only) lets a script hold a button - useful
for the account picker, not for walking: **there is no keyboard mapping for the sticks**.