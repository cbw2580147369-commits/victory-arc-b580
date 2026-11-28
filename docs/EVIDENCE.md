# Evidence

> **Read this as history.** Everything below was collected on a tree **before** PR #546
> (`VICTORY_MESH_REST`) and before upstream moved to the VIctory-NVIDIA base. It documents what
> the `0x887A0006` hang looked like from the inside, and it is why the mesh-pipeline bind is now
> the accepted cause. For the state of things today see the README:
> with #546 applied there is no device removal, the UI renders, and the world runs at 12-18 fps
> until memory runs out. Logs kept as they were taken.

Log excerpts behind every claim in the README, quoted verbatim. Line wrapping in the original
files is reflowed here; nothing is edited beyond that.

Machine: Windows 10 22H2 19045, Ryzen 5 5600, 16 GB RAM, Intel Arc B580 12 GB,
driver 32.0.101.9175.

---

## 1. The device hang, with breadcrumbs

Diagnostics build, `VICTORY_D3D12_DRED=1`, warm cache, `VICTORY_SKIP_PIPELINES` unset.
Crashes a few seconds after the menu starts loading.

```
ERROR victory_gpu::host: host GPU device removed after 33 submissions sent ahead
(VICTORY_RELAY=1) of 177 lists; breadcrumbs (done/count, list) ["2/2 None", "2/2 None", ...];
list 174 of 175, of its 8: dispatch 1x1x1 [compute c1488f485ad606fb]
  | c1488f485ad606fb Srv s0+0: placed uav=false dim 1 88x1 f0 layout 0x1 at 0xdd65180
  | c1488f485ad606fb Uav s0+8: placed uav=true dim 1 568x1 f0 layout 0x1 at 0xac95780
  | c1488f485ad606fb Uav s0+16: placed uav=true dim 1 2272x1 f0 layout 0x1 at 0xdd64880
  | c1488f485ad606fb Cbv s1+0: Constants
device removed: GPU does not respond to more commands (0x887A0006)
```

Read it as: the frame had 177 lists, the hang landed at list 174, the command was a compute
dispatch of a single 1x1x1 group, and its root signature binds two placed UAVs, one placed SRV
and a root CBV.

## 2. A second hanging compute, during world load

```
load it: E_INVALIDARG (0x80070057)        <- a host root signature was refused
... breadcrumbs ... "24317e785c8688e3 Uav s0+0: placed uav=true dim 1 32x1 f0 layout 0x1"
device removed: 0x887A0006
```

Same shape: placed UAV, tiny dispatch. Two hashes seen so far: `c1488f485ad606fb`,
`24317e785c8688e3`.

## 3. Skipping that compute proves causality

`VICTORY_SKIP_PIPELINES=c1488f485ad606fb`, same build, same cache:

```
20+ minutes of runtime, peak 1729 draws/frame, 19.9 GB private, no device removal
```

No crash, but the menu UI never draws - the compute that was skipped is what produces its
data. So the program is both the crash and the reason the menu has content.

## 4. It is not a TDR timeout

Frames immediately before a hang, on a run where TdrDelay was already 120 s:

```
the card's clock per frame: nothing of ours queued 27.2 ms (the card about 11% busy by this count)
the card's clock per frame: nothing of ours queued 27.1 ms
the card's clock per frame: nothing of ours queued 346.9 ms
... device removed: 0x887A0006
```

Earlier, before raising the limit, one frame did show a near-2-second stall, which is what
prompted the experiment:

```
the card's clock per frame: nothing of ours queued 55.4 ms
the card's clock per frame: nothing of ours queued 1870.3 ms
```

`HKLM\SYSTEM\CurrentControlSet\Control\GraphicsDrivers` -> `TdrDelay=120`, `TdrDdiDelay=120`,
rebooted, verified with `Get-ItemProperty`. Outcome unchanged, so the hang is not the OS giving
up on a slow GPU.

## 5. The allocation failure that looked like a crash

16 GB RAM, default pagefile (commit limit 21.4 GB), while the menu loads:

```
memory allocation of 1114128 bytes failed
```

After moving the pagefile to a second SSD, 40 GB initial / 80 GB max (commit limit 61.4 GB):

```
commit limit 61.4 GB, free 54.1 GB
peak private memory ~21 GB, no allocation failure
```

## 6. Memory growth on a healthy run

```
13 draws/frame, private  7.30 GB   <- account picker
12 draws/frame, private  8.84 GB   <- menu artwork
10 draws/frame, private 10.48 GB   <- loading
11 draws/frame, private 21.40 GB   <- world load in progress
 2 draws/frame? no:  3540 draws/frame, 657 ms/frame, private 20.09 GB   <- world
```

## 7. WARP never creates a pipeline

`VICTORY_D3D12_WARP=1`:

```
0 draws/frame, dropped 14 without a host pipeline (0 being made)
```

## 8. Key presses during load move the hang earlier

Same binary, same switches, same cache:

- three presses, then hands off: reached 3540 draws/frame
- presses every 12 s through the load: died at 430 draws/frame

## 9. Newer trees fault before the first frame

Current main, PR #854 head, jstrdev `0b0074e`, Belobug AMD fork, all with a warm cache:

```
WARN victory_gpu::host: the host has no 64-lane waves: console wave64 compute programs ...
VIctory: unhandled exception 0xc0000005 at victory-image-b99f876b74d4a77f.dll+0xb5a5f8
         (read 0x68: nothing mapped there)
```

No frame is ever presented. The tree that does render here is an older main; see NOTES.md.