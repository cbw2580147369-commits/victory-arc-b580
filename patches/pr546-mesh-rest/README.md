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