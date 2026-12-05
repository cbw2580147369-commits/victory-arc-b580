# This branch is a source snapshot, so nothing here needs the blocked repository

`fxceless/victory-fork` answers **HTTP 451** since the 2026-12-01 notices. Every guide that
said `git clone https://github.com/fxceless/victory-fork.git` therefore stops working at that
line. This branch carries the tree itself, so a build can start from here:

```powershell
git clone https://github.com/cbw2580147369-commits/victory-arc-b580.git
cd victory-arc-b580
git checkout tree-959dcaf
cargo build --release
```

Or without git:

```powershell
curl -L -o tree.zip https://codeload.github.com/cbw2580147369-commits/victory-arc-b580/zip/refs/heads/tree-959dcaf
Expand-Archive tree.zip -DestinationPath .
```

## What is in it

The working tree this project has been running on, unchanged except as noted:

- **base**: `fxceless/victory-fork` at `959dcaf` (the 28 November main - the `VIctory-NVIDIA`
  base the guide's recipe was written against)
- **Agility SDK** exports, so the D3D12 calls the title makes exist on a shipping driver
- **PR #546** hand-merged: `VICTORY_MESH_REST` with its `off` / `bind` / `draw` modes lives in
  `crates/victory-gpu/src/host/mesh_rest.rs`. `draw` is the mode that keeps sessions alive on
  this card; `bind` is the default on Intel.

Nothing else was changed. There is no `.git` from upstream, so `git log` here starts at the
snapshot.

## What is deliberately not in it

- **no game files**, no packfiles, no keys: this is the recompilation layer only. You bring
  your own copy of the title.
- no `target/`, no shader or pipeline caches, no `victory-data-*` directories.
- no third-party binaries.

## Building it

Rust toolchain is pinned in `rust-toolchain.toml`; `Cargo.lock` is included so the dependency
set is the one that was tested. `apps/` holds the launchers, `scripts/` the helpers this
project's guide refers to.

The build this tree produced is the one measured in the guide: on an Arc B580 12 GB with
driver 32.0.101.9175, Series S profile and ray tracing off, a session ran **1 h 49 min** -
the longest recorded - against 7-23 min with ray tracing on.

## Credit and the takedown

The layer is not this project's work. `VIctory` is a Rust recompilation layer for Xbox
Series X/S titles, and this tree is a fork of a fork: fxceless' fork of the VIctory-NVIDIA
line, from Belobug's and others' work before it. The `VICTORY_MESH_REST` idea and PR #546 are
gilmarcs'; the `draw`-mode recipe and `TEXTURE_ROOM_PERCENT=60` are jstrdev's. `CREDITS.md` on
the main branch lists the rest.

If a rights holder objects to this snapshot, say so in an issue and it comes down.