# PR #546 (`VICTORY_MESH_REST`): 3 fps -> 12 fps on the B580, and no more device hang

The Arc B580 hang described in
[trustno1-coder/VIctory-NVIDIA#227](https://github.com/trustno1-coder/VIctory-NVIDIA/issues/227)
is not a shader, an upload or a translation problem: **a mesh pipeline left bound on a command
list is enough** for the Intel driver to hang when the commands recorded after it are copies,
clears, dispatches or barriers. gilmarcs measured that on the same card and wrote a workaround:
put a plain pipeline back in place of the mesh one before anything else is recorded. It went up
as [PR #546](https://github.com/trustno1-coder/VIctory-NVIDIA/pull/546) and switches itself on
for Intel cards.

`pr546.diff` here is that pull request as it stood on 2026-11-28 (5 files, +295 -8,
head `63d8873c27`). Applying it to the tree this repository describes needs one hand-merged
hunk, because `DrawState::set_pipeline` in the newer base has extra diagnostics calls; the
insert is three lines:

```rust
            self.host_pipeline = p.pso.as_raw() as usize;
            if p.mesh {
                list.mesh_bound();
            }
```

Everything else (`host.rs`, `lib.rs`, `list.rs`, new `mesh_rest.rs`) applies cleanly with
`git apply --reject`; delete the `.rej` afterwards.

## Measured here (Arc B580 12 GB, Win10 19045, driver 32.0.101.9175)

Build: `cargo build --profile diag -p victory --features diagnostics` (55 s incremental).
Launch: `victory.exe play <exe> --series-s --dlss off --fps 30 --set VICTORY_MESH_REST=bind`
(Intel cards default to `bind` on their own), caches warm.

| stage | draws/frame | fps | ms/frame |
|---|---|---|---|
| end of load | 367 | 20 | 50 |
| entering the world | 510 | 9 | 106 |
| world | 659 | 13 | 80 |
| world | 1118 | 12 | 81 |
| world | 1241 | 9 | 113 |

Same machine, same scene class, before the patch: **1448 draws/frame at 3 fps (311 ms)**.
So 3 fps -> 12 fps at a comparable draw count, and - the part that matters more - **no
`DXGI_ERROR_DEVICE_HUNG` in the run**: it went from the intro through to the night street in
Vice City with Jason, Lucia and pedestrians on screen, all colours and lights correct
(`evidence/2026-11-28-mesh-rest/world-night-street-12fps.png`).

## Resolution and residency: what helps and what hurts

Two more runs on the same machine, both with #546 in place, to see whether the frame rate can be
pushed past 12 and whether the session can outlive its 40-60 s.

**Series X at 1080p (`--res 1080to1440`) - worse, do not bother on 16 GB.** 2-4 fps at 4649 /
3080 / 1276 / 476 draws, private bytes 21.8 -> 24.3 GB, gone within a minute of the world
appearing. `--res` only means anything without `--series-s`, and the Series X profile's bigger
pools cost more memory than the smaller render target saves. Samples:
`evidence/2026-11-28-mesh-rest/samples-seriesx-1080p-walk*.csv`.

**Series S with `VICTORY_TEXTURE_ROOM_PERCENT=60` - the best configuration found here.** Textures
are allowed 60 % of the card budget instead of about 90, so fewer stay resident and fewer host
copies are made:

| moment | draws/frame | fps | private | free physical |
|---|---|---|---|---|
| entering the world | 3775 | 9 | 15.8 GB | 1.7 GB |
| world | 4600 | 7 | 18.7 GB | 0.6 GB |
| world, light view | 603 | **18** | 18.9 GB | 0.5 GB |
| world, light view | 576 | **18** | 19.3 GB | 0.6 GB |
| world | 1112 | 9 | 20.4 GB | 0.7 GB |
| intro field | 3691 | **12.7** | - | - |
| world | 1702 | 0 (7606 ms/frame) | 23.0 GB | 1.4 GB - paging |

It survived **210 s at the world** against 40-60 s without the change, peaked at 18 fps in the
lightest views and 12.7 fps in the intro field, and then the same wall: 23 GB of private bytes
on a 16 GB machine, page file thrash, gone. The intro field renders with correct colour and
light at that point (`evidence/2026-11-28-mesh-rest/world-intro-field-12fps-room60.png`) - the
earlier all-white frames were the same scene before the driver was being kept out of the hanging
state.

So the recipe to use here is:

```powershell
.\launch-victory-play.ps1 -Extra 'VICTORY_MESH_REST=bind','VICTORY_TEXTURE_ROOM_PERCENT=60'
```

and the next real gain is memory, not a switch: 32 GB of RAM, or a smaller texture budget again
(`40`, `30`) at some cost in visual detail.

## What ends it now

Memory, not the driver. Private bytes reach 19.1-19.2 GB with 611 MB of physical memory left on
a 16 GB machine, and the session ends 40-60 s after the world appears. Both reporters in #227
saw the same thing ("mine is full").

Levers left, in order of likely gain: more RAM (32 GB), `--res 1080to1440` to cut the render
target, and `VICTORY_MESH_REST=draw` instead of `bind` if a later driver still stalls (the
`draw` mode binds the rest pipeline and draws one clipped-away point, for a driver that only
takes a pipeline in at a draw).

## Credit

The diagnosis, the workaround and the patch are gilmarcs' work, measured on an Arc B580; the
PR is against trustno1-coder/VIctory-NVIDIA. Nothing here is mine except the hand-merged hunk
and the numbers.