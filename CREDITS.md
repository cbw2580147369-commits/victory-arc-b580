# Credits

This repository contains no code copied from the projects below. It documents how to build,
configure and diagnose them, and it depends on them. Where a specific idea, switch or number
came from one of them, the source is named here and at the point of use.

## Upstream project

**[fxceless/victory-fork](https://github.com/fxceless/victory-fork)**
The compatibility layer this whole guide is about: loads the Xbox Series X build of the title
as a DLL in-process, rebinds HLE imports, translates console shaders to DXIL and maps D3D12
onto the host GPU. Everything that renders here is their work. Licensed under the terms in
that repository - see its `LICENSE`.

**Since 2026-11-27 that repository is based on
[VIctory-NVIDIA](https://github.com/trustno1-coder/VIctory-NVIDIA)** (tree `959dcaf`), the
fork's own line having stopped; the build that renders the title's UI on this GPU in
`docs/UPDATE-2026-11-28.md` is that line, not the fork's. It in turn builds on
[VIctory](https://github.com/Marvisak/VIctory) by Marvisak and its contributors. The
Windows 10 Agility patch in `patches/` is the old `fxceless/victory-fork` tree's own code,
restored unchanged.

Specific pieces used here:

- `VICTORY_CACHE_DIR`, `VICTORY_DATA_DIR`, `VICTORY_NO_WATCHDOG`, `VICTORY_SKIP_PIPELINES`,
  `VICTORY_D3D12_DRED`, `VICTORY_MESH_TEST`, `VICTORY_TEXTURE_BUDGET_MB`, `VICTORY_D3D12_WARP`
  are all their switches, read from their source (`crates/victory-gpu/src/pipeline.rs`,
  `crates/victory-gpu/src/host.rs`, `crates/victory-loader`, `crates/victory-hle/src/modules/gameinput.rs`).
- The DirectX 12 Agility SDK 1.620.2 requirement is theirs.
- The diagnostics profile (`cargo build --profile diag`) and the diagnostics feature are theirs.

### Their issues this report feeds back into

- **[#950](https://github.com/fxceless/victory-fork/issues/950)** - "Black screen on Intel Arc
  (wave32-only host)". Opened from this machine; the comment posted from here corrects the
  original diagnosis (it is not the wave-lane limit, it is a device hang on placed-UAV compute).
- **[#1079](https://github.com/fxceless/victory-fork/issues/1079)** - jstrdev's follow-up
  (`DXGI_ERROR_DEVICE_HUNG`, DRED pointing at `ExecuteIndirect`), supersedes #969. Commented
  from here with the placed-UAV breadcrumbs and the list of things that did not help.
- **[#969](https://github.com/fxceless/victory-fork/issues/969)** - jstrdev's earlier issue on
  the same GPU. Its "skipping mesh draws avoids the hang" finding does **not** reproduce here,
  which is recorded rather than quietly dropped.
- **[PR #854](https://github.com/fxceless/victory-fork/pull/854)** - PiloteCode's paired-form
  translation for wave64 compute on 32-lane hosts. Tried; the tree does not start on this
  machine (faults at `victory-image-*.dll+0xb5a5f8`). Noted in NOTES.md.
- **[#1370](https://github.com/fxceless/victory-fork/issues/1370)** - emil-011's report of a
  second Arc B580 (Windows 11) reaching menus and the opening cutscene before the title's own
  fatal path. Our 2026-11-28 runs land in the same place on the new base; the comment posted
  from here adds the Windows 10 / 16 GB numbers, the three title-written crash logs and the
  first independent confirmation that the new base renders the UI on this GPU.
- **[#402](https://github.com/fxceless/victory-fork/pull/402)** / **#69** / **#22** - the
  Windows 10 Agility SDK question. The comment posted from here states that main no longer
  carries the exports and gives the restored patch that makes 19045 work again.
- **PR #454** - the watchdog disarm patch. The idea of running with the watchdog off comes from
  there; `VICTORY_NO_WATCHDOG=1` is what is actually used here.

## Other people's work used for cross-checking

**gilmarcs' Arc investigation and [PR #546](https://github.com/trustno1-coder/VIctory-NVIDIA/pull/546)**
The cause of the Arc device hang - a mesh pipeline left bound on a command list - and the
workaround that puts a plain pipeline back before anything else is recorded. Measured on an Arc
B580 in [VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227);
`patches/pr546-mesh-rest/pr546.diff` is that pull request as it stood on 2026-11-28. On this
machine it turned 3 fps plus a device hang into 12-18 fps with no hang, which is the
configuration the README describes.

**[avatarmanz/VIctory-7900XTX](https://github.com/avatarmanz/VIctory-7900XTX)**
Its README is the source of the honest memory numbers (40-46 GB private, 64 GB RAM recommended)
and its `scripts/play.ps1` is where the idea of a curated switch set per machine comes from.
Those figures are what sent us looking at the Windows commit limit - see the memory section of
the README. Issue
[#465](https://github.com/avatarmanz/VIctory-7900XTX/issues/465) was filed from this machine.

**[Belobug/VIctory-Belobug-AMD](https://github.com/Belobug/VIctory-Belobug-AMD)**
An AMD-oriented fork; built and tried here, faults at `victory-image-*.dll+0xb5a5f8` on Arc.
Issue [#592](https://github.com/Belobug/VIctory-Belobug-AMD/issues/592) was filed from this
machine with the comparison against upstream.

**[jstrdev](https://github.com/jstrdev)** - the commit `0b0074e` tree, tried here; also faults
at `+0xb5a5f8`. Their `DXGI_ERROR_DEVICE_HUNG` report and the mesh-skip mitigation are the
starting point for the diagnostics in `docs/`.

**[oz-stanislav-zhukov](https://github.com/oz-stanislav-zhukov)** - in #950: reaches gameplay on
an RTX 5060 Ti at 3 fps with 32 lanes, reports `host wave lanes min=32 max=32` on NVIDIA versus
min=16/max=32 on Arc, recommends PR #854, and warns against enabling `VICTORY_BVH_BUILDER`.
That warning is followed here.

## What is original to this repository

Not much, and it is all orchestration rather than engine work:

- the specific combination of switches that reaches world frames on this GPU, and the ordering
  of the investigation (commit limit -> TDR -> DRED -> skip-to-prove-causality);
- the observation that pressing A during world load moves the driver hang much earlier;
- the retry launcher that decides by parsing `N draws/frame` out of the window title whether a
  run actually reached the world (the redirected log is block-buffered, so it cannot be used
  for live progress);
- the pagefile sizing note for 16 GB machines.

If any of it is wrong, the log excerpts in `docs/EVIDENCE.md` are there to be checked.

## Trademarks

Grand Theft Auto, Rockstar and the game itself belong to their owners. This repository
distributes no game data and no assets extracted from the game.