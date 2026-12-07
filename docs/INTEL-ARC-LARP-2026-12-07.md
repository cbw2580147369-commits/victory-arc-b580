# Intel Arc B580: larp on 12 GB, and the driver that was killing it

What follows is one machine — Arc B580 12 GB, Windows 10 19045, title build `7952987A`
(Xbox Series master, `b99f876b74d4a77f03af5f878223b27bd647b5c35a79d5decd9f716504239e93`) — and
what changed when the work was moved from this repository's tree to `gamingwithhomie/larp`.

## Where the tracker actually stands

`portwatch-vi.xyz/data/tracker.json`, read on 2026-12-07: 45 tracked efforts, leader 91.3%.

| # | effort | score | repo | state |
|---|---|---|---|---|
| 1 | Belobug | 91.3% | `Belobug/VIctory-Belobug-AMD` | **gone** — account and repo removed 2026-11-27, ToS |
| 2 | VIctory-NVIDIA | 91.0% | `trustno1-coder/VIctory-NVIDIA` | 451 |
| 3 | NotNozy | 89.0% | — | AMD, 16 fps |
| 4 | CGBJ | 88.5% | — | 25 fps |
| 5 | Doomsday | 88.0% | — | AMD + NVIDIA, 4 fps |
| — | **larp** | not tracked under that name | **`gamingwithhomie/larp`, 4,057★** | **alive, pushed daily** |

The leader's code no longer exists, so its 91.3% cannot be tested by anyone. The largest living
effort is `larp`: VIctory renamed (`crates/larp-game`, `crates/larp-gpu`), GPL-3.0, 530 files,
12.8 MB, base commit `1c2a608`, plus a fork branch that ships keyboard and mouse input, an F10
settings menu and a shader-replacement set. `iceboerg00/larp-amd` (538★) is the AMD branch of
the same code.

## What larp has that this tree does not

1. **A 32-lane host is a first-class case, not an approximation.** `crates/larp-shader/src/emit/alike.rs`
   decides, as a greatest fixed point, which console-wave64 blocks every lane runs together and which
   values are wave-uniform; only then does it run the program as two host waves of 32, exchanging
   what the halves cannot supply. Where the rule does not hold, the program is **replaced** instead.
2. **86 replacement programs** in `bin\shader-replace\` (84 compute, 2 pixel, each with a `.views`
   and an `.interface` binding declaration), keyed by title program hash.
3. **77 switches** (`docs/environment-variables.md`), including `LARP_EXPOSURE` (live EV offset),
   `LARP_SHADER_REPLACE`, `LARP_LEAVE_OUT`, `LARP_PRELOAD_THREADS`, `LARP_PIPELINE_WAIT_MS`,
   `LARP_D3D12_DRED`.
4. **Real mouse and keyboard** (`LARP_CONTROLS=mnk`): left mouse fires (RT), right aims (LT), mouse
   looks, F10 opens the layer's own settings, F9 the performance panel.

## The picture: correct

Same card, same title build, the setup flow of the title as drawn by larp:

| frame | mean luma | clipped | crushed | seam (left quarter vs rest) | dark blocks |
|---|---|---|---|---|---|
| language select (city, sea, aircraft) | 71.6 | 0.0% | — | — | — |
| legal notices (text, gradient, building) | 73.1 | **0.1%** | 1.6% | **9.5** | 1.4% |
| this tree, for comparison | 254.4 | **99.9%** | — | 47–54 | 5.2–5.7% |

The white washout and the bright left quarter that this repository spent three days on are absent
in larp's translated output on the same hardware. The seam does not vanish — 9.5 luma levels remain —
but it is a fifth of what it was.

## Three findings specific to Arc

### 1. Compile threads: 77 → 295 pipelines a minute

`LARP_PRELOAD_THREADS` defaults to a fraction of the processors, which on this machine used 1.5 of
12 cores. `max` with `LARP_PIPELINE_HOLD_PRIORITY=normal` used 11.8 and took the rate from 77 to
295 pipelines a minute — the difference between 13 hours and 20 minutes for the first run's 58,280.

### 2. One replacement program kills Intel's compiler

```
shader replaced hash="7c649c422f6208e4" stage="pixel" … digest="kept"
internal compiler error, abnormal program termination
```

Event log, same second: `larp.exe`, module `igc-default64.dll`, `0xc0000409`. `LARP_LEAVE_OUT=7c649c422f6208e4`
skips it and the run goes on. With `LARP_SHADER_REPLACE=0` the run dies the same way, earlier — so
the replacement set is not the problem; Intel's compiler is.

### 3. Driver 32.0.101.9175 removes the device; 32.0.101.8974 does not

```
18.4 fps, 54.3 ms/frame (37.7 ms preparing), 10 draws/frame
ERROR host GPU device removed after 1 submissions sent ahead of 0 lists;
      breadcrumbs []; no list was in flight and no page fault:
      the device was removed outside our command lists     → 0x887A0020
```

`DXGI_ERROR_DRIVER_INTERNAL_ERROR` at the moment the title creates its world pipelines — the
character screen, where the world's programs all arrive at once. Throttling does not help: 12, 6 and
4 compile threads, 1080p, upscaler off, async compute and transfer queues off, motion blur off, and
`LARP_PIPELINE_WAIT_MS=8` all end the same way, at `make of c653741c618ccce7…`.

This is the same `0x887A0020` that ended this repository's longest session at 1 h 49 min. It is not
the tree, the settings or the hardware: it is the driver.

Intel's own community has the same card, the same driver and the same code on 2026-12-06:
*Intel Arc B580 - D3D Device Lost Error and System-Wide GPU Issues with Driver 32.0.101.9175*,
where the reported workaround is a rollback to **32.0.101.8974**
(<https://community.intel.com/t/intel-arc-b580-d3d-device-lost-error-and-system-wide-gpu-issues-with-driver-32-0-101-9175/145441>).

The rollback files, verified against the mirror's published hashes:

| | |
|---|---|
| file | `gfx_win_101.8974.exe` |
| version | 32.0.101.8974 WHQL, 2026-08-18 |
| size | 872.2 MB |
| SHA256 | `55F70B3BF4DF43B46F1C776903DED06E6F5ACDB73538D005F4443D3043BD6853` |

One consequence worth writing down: **larp keys its pipeline blob folder by driver build**
(`blobs-windows-v1-<translator>-00200000006523d7-plain` under 9175, `…65230e…` under 8974), so a
driver change throws the 58,000 compiled pipelines away and the first run after it compiles them
again. Budget two to three hours for that, or keep the driver fixed.

## Where this leaves the Arc

- Rendering: solved on this card. The remaining defect is a 9.5-level seam, not a white screen.
- Running: blocked only by the world batch. On 8974 that batch has not yet been attempted; the
  recompile under the new driver is what stands in the way.
- Input: the layer receives keys on this machine (F10 opens its menu), and the title's own setup
  screens advanced under `Enter`/A until the account flow, where the title stopped taking input
  while the world's programs were still being created.