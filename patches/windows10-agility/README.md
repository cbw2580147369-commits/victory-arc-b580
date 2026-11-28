# Windows 10: put the D3D12 Agility SDK exports back

VIctory's root signatures index the descriptor heaps directly
(`D3D12_ROOT_SIGNATURE_FLAG_CBV_SRV_UAV_HEAP_DIRECTLY_INDEXED |
D3D12_ROOT_SIGNATURE_FLAG_SAMPLER_HEAP_DIRECTLY_INDEXED`,
`crates/victory-gpu/src/host.rs:1129`). Windows 11's in-box D3D12 accepts both and reports
shader model 6.6. Windows 10 22H2 (19045) reports 6.5 and refuses the flags, so on 19045
D3D12 has to be pointed at a newer runtime, `D3D12\D3D12Core.dll` beside the executable.

D3D12 finds that runtime through two exports on the host executable. The old
`fxceless/VIctory` tree had them (`apps/victory/src/agility.rs` + a `build.rs` link-arg);
the tree based on VIctory-NVIDIA (main from 2026-11-27 on) does not, because on Windows 11
nothing needs them.

## Apply

```powershell
copy agility.rs <tree>\apps\victory\src\agility.rs
copy build.rs   <tree>\apps\victory\build.rs
# then, in <tree>\apps\victory\src\main.rs, add one line beside the other modules:
#     mod agility;
cargo build --profile diag -p victory --features diagnostics
# and unpack Agility 1.620.2 next to the executable:
#     <tree>\target\diag\D3D12\D3D12Core.dll      (4874024 bytes)
#     <tree>\target\diag\D3D12\d3d12SDKLayers.dll
```

Check it took: `strings victory.exe | findstr D3D12SDK` should show both names, and the
game should get past device creation instead of stopping at a refused root signature.

Both files are the old tree's own code, unchanged apart from the doc comment; the licence of
the tree they come from applies (GPL-3.0-or-later).