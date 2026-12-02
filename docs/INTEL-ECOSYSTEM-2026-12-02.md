# The Intel Arc problem, as every PortWatch project reports it

Gathered 2026-12-02 from [portwatch-vi.xyz/data/tracker.json](https://portwatch-vi.xyz/data/tracker.json)
(45 projects and 22 tools at the time of the scan), by pulling every issue in every repository
that was still reachable and filtering the title and body for Intel, Arc, B580, A770, Battlemage
and Alchemist. Repositories that answered HTTP 451 were counted as gone, not as empty.

The point of the page is that there is exactly **one** public body of work that is about our
card, and it is not one of the leaders: `TeoAra/VIctory-ArcLab`. Everything else mentions Intel
either as a CPU or as a crash.

## First, the repositories that are gone

On 2026-12-01 Take-Two sent 11 new notices, and the GitHub API now answers **451 "Repository
access blocked"** for the whole VIctory line this project was built on:

| repository | on 2026-12-02 |
|---|---|
| `fxceless/victory-fork` (this project's upstream) | 451 |
| `trustno1-coder/VIctory-NVIDIA` | 451 |
| `DexNom/VIctory` | 451 |
| `Marvisak/VIctory` | 451 |
| `LooperSalty/AnyXboxX` | 451 |
| `stellarr-studio/kelvaroq` | **200, still up** |
| `TeoAra/VIctory-ArcLab` | **200, still up** |

Mirrors are already appearing under new names, all pushed on 2026-12-01 and 12-02:
`HUAXIANs/VIctory-RTX`, `vi-rdna4/VIctory-9070XT`, `ToLIManl/VIctory-Hydra` (124 stars),
`iFrosty-tech/VIctory16r16vr`, `lucif3roo/LCF`, `amedevteam/AME`, `Wallsy19/scorpion-emu`,
`DesignWithTommy/ClaudeTheftAuto`, `atomicnuke373-stack/Coastline-Emulator`. Only Hydra and
RTX say anything about Intel, and both only in passing: RTX's switch table notes that
`VICTORY_MESH_REST` defaults to `bind` **on Intel cards**, and Hydra's GUI turns Reflex off on
AMD and Intel.

Our tree is local, so nothing here stops; but the issue threads that carried the Intel
knowledge (VIctory-NVIDIA#227, #1650) are behind the 451 now.

## The one B580 project

`TeoAra/VIctory-ArcLab` - an Intel Arc B580 test fork of Belobug's VIctory, same card (12 GB),
same driver (32.0.101.9175) as this machine, `TdrDelay` raised to 10 s. Its
`docs/arc-b580-status.md` is the only document in the ecosystem written for this GPU. State on
2026-11-27: 1080p Series X at 1.7-3.3 fps, runs of 2-8 minutes that mostly end by hand.

### The switches it added for the B580, and whether our tree has them

| ArcLab switch | what it fixes there | in our tree? |
|---|---|---|
| `VICTORY_ALIAS_FLOAT=1` | the card stopped **11-20 s in**, in the copies between an `R9G9B9E5` view and an `R32_UINT` texture; this makes the alias an `R16G16B16A16_FLOAT` a shader decodes into | **no** |
| `VICTORY_WAVE_WIDE=last` | wave-wide branches only where every other form leaves a 64-lane wave. `=1` changed 55 programs and stopped the card **55 s in**; `last` changes 21 and turned 3 of 5 refused pipelines into wave32 | the switch exists, the `last` mode does not |
| `VICTORY_DEPTH16_AS_32=1` | shadow-map mesh draws into D16 arrays ended runs in page faults at 56-513 s | **no** |
| `VICTORY_RELAY=0` | two runs ended in an access violation inside `igd12um64xe2.dll` with the relay on | the switch exists (stage 1 against stage 2) |
| `VICTORY_PORT_DESCRIPTORS=0` | renderer port 2 off; not settled, a page fault ended a run with it off too | **no** |

Kept off there and the reason: `VICTORY_ALIAS_COPY=0` (lighting wrong), `VICTORY_ALIAS_COMPUTE=1`
(the card still stopped in the second half of the copy), `VICTORY_DEPTH_PS_DROP=1`.

Of the tools, `VICTORY_MESH_TEST`, `VICTORY_D3D12_DEBUG`, `VICTORY_WAVE_LOCAL` (including the
`idiom` mode), `VICTORY_RELAY` and `VICTORY_ALIAS_COPY` are in our tree; `VICTORY_HOST_WAVE`,
`VICTORY_CLAMP_AFTER_WRITER` and the three switches above are not.

### Its picture report, which is ours

- "a vertical strip about a quarter of the screen wide on the left differs from the rest (blocks
  of dark squares in it), and lit surfaces have blocky dark specks" - the same seam InakiMB
  reports in #1079 as "the left quarter brighter and more detailed, along with pronounced block
  artifacts", and the same blocks this project has been measuring since 2026-11-28.
- Its explanation: **37 programs the B580 runs in the APPROXIMATE wave form**, where each 32-lane
  half of a console wave takes its own wave results. The list it gives is
  `CS_GenerateShadowMasks`, the temporal-resolve family, the irradiance-cache family,
  `CS_ClusterLightsWorldSpace`, `CS_ResolveVolumetrics`, `ptfx_CS_lightAtlas_Sprite`, and about
  twenty more across `shadowmask`, `sr_denoising`, `indirect_light_probes`,
  `indirect_diffuse_lighting`, `tiled_lighting`, `sr_tracing`.
- Two compute pipelines are still refused outright on the card because they ask for
  `WaveSize(64)` on 32 lanes: `alphaResolve:CS_AlphTransmissionPrefilterMip` (`2da4beb386509b77`)
  and `02384a60fda6f2d0`. This is the Intel shape of the "refused pipeline" that the NVIDIA
  threads blame on their driver.

## Every Intel-attributed issue across the tracker

| project | issue | card | what it says | state |
|---|---|---|---|---|
| **TuxBox** | [#416](https://github.com/brcly/TuxBox/issues/416) | **Arc B580** (`8086:e20b`), Linux | `0xc0000005` in `libvulkan_intel.so` inside `vkCreateGraphicsPipelines`, then glibc heap corruption (`free(): invalid size`, `tcache_thread_shutdown(): unaligned tcache chunk`). 75 min / 300,789 frames in one run, 195 s and 97 s in the others. Also `compute pipeline creation failed (0x80004001 / host lacks wave64, supported wave range [16, 32])` with 20-65 s compiles | **closed: fixed** by kernel `7.3.6` + `6e2c5da` with `VK_EXT_descriptor_heap` active |
| **XCL** | [#3398](https://github.com/xcl-dev/xcl/issues/3398) | Arc A550M, **Windows 10 19045** | shader preparation with 16 workers: the counter reaches 25,938 of 26,503 in 30 s and then sits for **78 minutes**; workers then die with `0xC0000374` (`STATUS_HEAP_CORRUPTION`) inside the Intel driver, and the surviving thread cannot be terminated (`NtTerminateProcess` returns `0xC000010A`) **until reboot** | open; the maintainer rejected the "DXIL cap" cause |
| **XCL** | [#3519](https://github.com/xcl-dev/xcl/issues/3519) | RTX 3090 (not Intel, but the same shape as the above) | a **cold driver cache** hangs the GPU at 150-170 s in the world; the same tree with warm blobs played 1,500 s | open |
| **Five Star Recomp** | [#13](https://github.com/ThatRecompDev/five-star-recomp/issues/13) | RTX 3060 12 GB | a 12 GB card cannot back the title's **6.2 GiB section**; `68b6d06` survived and reached the story load, every later build dies at boot with `0xE0434352` | closed |
| **OpenScarlett** | [#33](https://github.com/californiaAlmonds/OpenScarlett/issues/33) | **Arc B390** | the card reports **Wave 16..32** (no 64), `MeshTier=10`, `DXR=11`, `VK_EXT_mesh_shader=task+mesh`; 60 of 67 hardware tests pass, 7 fail | closed |
| **GTA6-BootTest** | [#2](https://github.com/OnlyMoisties/GTA6-BootTest/issues/2) | Intel CPU | `0xC000001D` at `0F 01 FC` - an instruction Intel does not have, i.e. the console's AMD-only opcodes. In VIctory terms this is what `VICTORY_PATCH_SSE4A` exists for | open |
| **PercyScarlett** | [#1](https://github.com/rpatty-dev/PercyScarlett/issues/1) | Intel UHD iGPU | 5 of 8 shim exports missing; a laptop picking the iGPU by default | closed |
| **Five Star Recomp** | [#36](https://github.com/ThatRecompDev/five-star-recomp/issues/36) | asks for Intel Arc | "reports from other hardware help a lot: AMD RDNA2/3, NVIDIA 30/40/50, **Intel Arc**, and 16/32 GB machines" | open |
| **kelvaroq** | #6, #17, #22, #23, #27, #29 | NVIDIA only | its eight "Intel" hits are all CPUs (i5-9400F, i7-14700) in NVIDIA testers' reports | open |

Nothing else in the 45 projects has an Intel GPU report: `Xbox2Windows`, `keylime`,
`ScarlettX`, `NativeX-Runtime`, `AnyBox`, `xvalkyrie`, `GTAVI-Recomp`, `palmetto` and the tools
never mention the vendor.

## The four Intel faults, put together

1. **No wave64.** The card's wave range is 16..32, so every console wave of 64 lanes has to run
   as two host waves. Where the layer keeps those halves in one wave the programs are refused
   (`2da4beb386509b77` and `02384a60fda6f2d0` on the B580); where it splits them the *approximate*
   forms are what the left strip, the blocky specks and part of the bad indirect lighting are
   made of. This is the same 16..32 that our own log prints as `host wave lanes min=16 max=32`.
2. **The driver's heap.** Two independent projects see structures being freed inside the Intel
   user-mode driver with the wrong size: `libvulkan_intel` on Linux, `0xC0000374` on Windows 10.
   In XCL's case the thread stays inside the driver and **only a reboot clears it**.
3. **Alias copies between formats.** `R9G9B9E5` over `R32_UINT` stops the B580 11-20 s in;
   ArcLab's `ALIAS_FLOAT` is the workaround, and it is not in our tree.
4. **D16 shadow arrays.** Mesh draws into 16-bit depth arrays page-fault the card at 56-513 s;
   `DEPTH16_AS_32` is the workaround, and it is not in our tree either.

## What this machine can test today

Our tree is the fxceless 959dcaf line plus the Agility exports and PR #546, so of ArcLab's five
fixes only two are reachable as switches: `VICTORY_RELAY` and `VICTORY_WAVE_LOCAL` (`idiom`,
which refuses the approximate forms - ArcLab used exactly that to enumerate the 37 programs).
Everything else there is a patch, and the base it patches (Belobug's AMD fork) is a different
lineage from ours.

The trial run and its measurements are in the section below.

## What was measured here today

Everything below is from this machine (B580 12 GB, 16 GB RAM, Windows 10 19045, driver
32.0.101.9175), on the local tree.

### The layer has a settings menu, and it names our artifacts

`F1` opens `victory-gpu/src/host/menu.rs`: white text on a black box, Up/Down to pick,
Left/Right to change, Enter to run the line, Esc to close. It lists the launcher's own
choices and then the switches themselves. What matters for Intel:

| line | values | what it says about our picture |
|---|---|---|
| `WATER LIGHT` | `OFF (NO DARK BLOCKS)` / `ON (GREEN, DARK BLOCKS)` | **the dark blocks have a switch of their own, and it is on by default** |
| `LIGHT ESTIMATE` | 0.8 / 1 / 0.5 / OFF | `VICTORY_AMBIENT` |
| `FOG CAP` | 1.5 / 1 / 2 / NONE | `VICTORY_AMBIENT_AIR` |
| `RAY TRACING (SLOW, BROKEN)` | ON / OFF | `VICTORY_BVH_BUILDER`, on by default |
| `HEAT HAZE AND DECAL DEFRAG` | `LEFT OUT` / `RUN (SLOWER, SMEARS)` | `VICTORY_LEAVE_OUT=02384a60fda6f2d0,731a39171b568298` - **the hash ArcLab refused as a wave64 compute pipeline is on this list** |
| `SERIES X PICTURE` | 2560x1440 / 1080p to 1440p / 3840x2160 | there is no 720p entry; the Series S console profile plus this line is what our earlier 720p runs actually used |
| `SOFT VIEWS (NO CUT FREEZES)`, `EARLY DEPTH TEST`, `SKIP BIG COPY-BACKS`, `RELAY`, `CARD STEPS`, `INDIRECT BATCH` | | the switches we had been passing by hand |

`RESET ALL TO PLAY DEFAULTS` is one of the four actions. The play defaults are why the menu
reads the way it does: `AMBIENT=0.8`, `AMBIENT_AIR=1.5`, `AMBIENT_SPECULAR=1`,
`BVH_BUILDER=1`, `WATER_LIGHT=1`, `RELAY=2`.

### The washout has a named cause in our own log

A run on 2026-12-02 that ended on the title's own crash path (7 min 13 s, `crashes.log`
shows `victory-image-b99f876b74d4a77f.dll+0x23cf683`) left this in its log, 29 times:

```
FFX FSR4 ACO: DeserializeComputePipelineStateX FAILED hr=0x80004001
  for 'FFX_FSR4_PASS_21' .. 'PASS_26', 'FFX_FSR4_SPD_AUTOEXPOSURE_PASS', 'FFX_FSR4_RCAS_PASS'
  -- falling back to NewBE
```

`0x80004001` is `E_NOTIMPL`: the layer never implements the pipeline-deserialise call, so the
title's own FSR4 auto-exposure pass never loads and it falls back. serrot1005 reported exactly
this line in #1650 and guessed it was behind the blown-out frames; here it is again, on our
machine, next to a picture that is 93 % clipped. That is the strongest evidence yet that the
washout is **missing auto-exposure**, not the ambient probe, and it explains why the title's
brightness slider is the only lever that moves it (it scales a curve that is no longer
adapting).

### The left-quarter seam, measured

On a frame where the scene was visible (the 2026-12-02 control run, before the panel was
opened), `scripts/frame-stats.py` reports:

| frame | left quarter | rest | seam | blocks left / rest |
|---|---|---|---|---|
| c1 (sky shot) | 237.2 | 183.4 | **53.8** | 0.00 % / 5.20 % |
| c2 | 213.7 | 166.0 | **47.7** | 0.43 % / 5.68 % |
| c3 | 213.2 | 165.9 | **47.3** | 0.45 % / 5.68 % |

So the seam InakiMB calls "the left quarter brighter and more detailed" is **47 to 54 luma
levels** wide on this machine, and the blocky patches live in the rest of the frame, not in
the strip. Both numbers are now part of the tool, so any later fix can be checked against
them instead of argued about.

### `VICTORY_WAVE_LOCAL=idiom` is not usable

ArcLab used `idiom` to enumerate the 37 programs the card runs in the approximate wave form.
On this tree the same switch produced a **pure white frame** (mean 254.4, 99.9 % clipped,
0.00 % blocks) with the world still drawing 1,500-2,003 draws a frame at 19-23 fps. The
approximate forms are not a defect to switch off: they are what produces any picture at all
here. Any further work on the strip has to change *how the halves meet*, not refuse them -
which is exactly what ArcLab's open note says about
`alphaResolve:CS_AlphTransmissionPrefilterMip`.
### The picture can be right

`evidence/2026-12-02-intel/series-s-sunset-window.jpg` - Series S, `--res 1440`, ray tracing
off, `WATER_LIGHT=1`, `AMBIENT=0.8`, `MESH_REST=draw`, `ROOM_PERCENT=60`, 4026 draws a frame
at 11 fps: Lucia at a window at sunset, correctly exposed - **0.0 % clipped, 26.7 % crushed,
0.26 % blocks, spread 225**. Nothing is blown out. The washout this page is about is not a
property of the card or of the layer: it appears in the frames where the exposure fallback
has replaced the title's own curve, and not in this one. Which also means the comparison can
be made inside one session, sunlit against shadowed, instead of across runs.

## What would settle it

1. Give `DeserializeComputePipelineStateX` a real implementation, or make the fallback carry
   the exposure curve the title expects. Everything about the washout points there.
2. Port ArcLab's `DEPTH16_AS_32` and `ALIAS_FLOAT` to this base: those two page-fault classes
   end runs here as well.
3. Try `WATER LIGHT` off against on inside one session - it is one menu line, and it is named
   after the artifact this project has been measuring since 2026-11-28.
