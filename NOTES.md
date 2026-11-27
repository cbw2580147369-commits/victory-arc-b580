# NOTES - which trees were tried, and why one of them is used

All experiments below were run on the same machine with the same game build
(`game_scarlett_master.exe`, title `7952987A`, v1.0.2.1), a warm shader cache where noted, and
`VICTORY_NO_WATCHDOG=1`.

## Results

| Tree | Build | Result |
|---|---|---|
| older `fxceless/victory-fork` main (window before 2026-11) | release 51-54 s | **renders the whole start-up flow and reaches world frames**; ends in `0x887A0006` |
| same tree, diagnostics profile | `--profile diag` | same, plus DRED breadcrumbs naming the hanging command |
| current `fxceless/victory-fork` main | release | fault at `victory-image-*.dll+0xb5a5f8 (read 0x68)` |
| [PR #854](https://github.com/fxceless/victory-fork/pull/854) head | release 54 s | fault at `+0xb5a5f8` |
| jstrdev `0b0074e` | release 53 s | fault at `+0xb5a5f8` |
| [Belobug AMD fork](https://github.com/Belobug/VIctory-Belobug-AMD) | release 51 s | fault at `+0xb5a5f8` |

The `+0xb5a5f8` fault is in the title image, not in the tree's own code, but it follows the
translation path: those trees report `host pipeline shaders=` **0** and a host root signature
refusal (`0x80070057`) before they die, i.e. no pipeline was ever created.

Warm cache does not rescue them: a run against a copy of the known-good cache faults the same
way. So it is a translation/regression difference, not cache state.

## How to pick a tree

You want the tree that draws the account picker at `13 draws/frame`. Anything that faults at
`+0xb5a5f8` before presenting a frame is not going to work on this GPU, whatever its README
claims, and no combination of switches in `docs/DIAGNOSTICS.md` rescues it.

Practical check, five minutes after launch:

```powershell
Get-Process victory | Select-Object MainWindowTitle
```

- `... N draws/frame` with N >= 6: the tree translates; continue with the guide
- no window, then a `0xc0000005 ... +0xb5a5f8` line: wrong tree, try another

## Switches that were evaluated and rejected

| Switch | Verdict |
|---|---|
| `VICTORY_BVH_BUILDER` | not enabled - warned against in #950 by a user on a 32-lane host |
| `VICTORY_SERIES_S` / `--console series-s` | boots, menu renders black at 11 draws; no gain |
| `VICTORY_THIN` / `VICTORY_JOIN_PARTS` / `VICTORY_UPLOAD_AHEAD` (from the AMD fork's switch set) | not usable here: that tree faults before drawing |
| `VICTORY_RELAY`, `VICTORY_LIST_SLOTS`, `VICTORY_QUEUE_WAIT` | tried in passing, no observable change; the hang is not queue plumbing |

## Helpers kept in the tree

`VICTORY_HOST_WAVE` / `VICTORY_HOST_MAX_WAVE` do not change the `min=16 max=32` report on Arc;
the wave64 compute programs are translated to the paired form regardless, which is what the
breadcrumbs in `docs/EVIDENCE.md` show executing when the device is removed.