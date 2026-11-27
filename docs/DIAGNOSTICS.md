# Getting the breadcrumbs yourself

The upstream binary can tell you exactly which command killed the device, if you build it with
the diagnostics feature and ask for DRED.

## Build

```powershell
cargo build --profile diag -p victory --features diagnostics
```

The binary lands in `target\diag\victory.exe`. Copy the Agility SDK next to it:

```
target\diag\D3D12\D3D12Core.dll
```

## Run with DRED

```powershell
$env:VICTORY_D3D12_DRED = "1"
$env:VICTORY_LOG = "info"
.\target\diag\victory.exe run "<game>\game_scarlett_master.exe" --execute *> E:\dred.log
```

When the device is removed, the log contains a `host GPU device removed after ...` entry. The
useful part is after `breadcrumbs (done/count, list)`:

- `"2/2 None"` entries are lists with nothing interesting in them
- the entry that carries a shader hash plus `Srv`/`Uav`/`Cbv` bindings is the command that was
  executing
- `list N of M, of its K:` right after tells you where in the frame it sat

If the log shows `no breadcrumbs`, DRED did not engage - check that you are running the
diagnostics build, not `--release`.

## Narrowing it down

Once you have a hash, skip it and see whether the crash moves:

```powershell
$env:VICTORY_SKIP_PIPELINES = "<16 hex digit hash>"
```

`VICTORY_SKIP_PIPELINES` takes a comma-separated list of 16-hex-digit shader hashes
(`crates/victory-gpu/src/pipeline.rs`, `parse_skip_hashes`). Skipping the program that hangs
either

- removes the crash and leaves the data that program computed missing (what happens here: the
  menu UI stays blank), or
- moves the crash to a different program (then that is the next hash to look at).

## Other switches worth knowing when diagnosing

| Switch | Use |
|---|---|
| `VICTORY_SHADER_CENSUS=1` | count shaders/pipelines per stage |
| `VICTORY_SHADER_SAVE=<dir>` | write out the translated shaders |
| `VICTORY_EMIT_DUMP=<dir>` | dump the emitted HLSL, useful when reporting a bad translation |
| `VICTORY_SKIP_PIPELINES=<hashes>` | skip specific programs (see above) |
| `VICTORY_D3D12_DEBUG=1` | debug layer; very slow, but names invalid API usage |
| `VICTORY_CRASH_SAVE=<dir>` | keep the title's crash dump |
| `VICTORY_TEXTURE_BUDGET_MB=<n>` | cap texture memory; on this machine it made things worse |

## What to attach to an upstream report

1. the `host GPU device removed` line including the whole breadcrumb list,
2. `list N of M` and the dispatch line for the fatal breadcrumb,
3. whether `VICTORY_SKIP_PIPELINES` on that hash removes the crash,
4. your `host wave lanes min=.. max=..` line and the driver version,
5. how much RAM you have and what the commit limit is (`(Get-CimInstance Win32_OperatingSystem).TotalVirtualMemorySize`),
6. whether the failure is reproducible on a cold cache or only on a warm one.

Point 5 is not a formality - on a 16 GB machine, an allocation failure looks identical to a
GPU crash in the log tail.