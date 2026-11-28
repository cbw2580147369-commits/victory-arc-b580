//! The D3D12 Agility SDK: which D3D12 runtime the host uses.
//!
//! Windows 10's in-box runtime stops at shader model 6.5 and refuses root
//! signatures that index the descriptor heaps directly (flags 0x400, 0x800),
//! which every translated pipeline uses. D3D12 looks for these two exports on
//! the process's executable; when they name a runtime newer than the
//! system's, it loads `D3D12Core.dll` from `D3D12SDKPath` (relative to the
//! executable) instead.
//!
//! Upstream's current main carries no shim of its own: on Windows 11 the
//! in-box runtime already answers 6.6 and takes the directly-indexed heap
//! flags, so nothing there needs it. On Windows 10 22H2 (19045) it does, so
//! this fork keeps the shim from the older tree, next to `build.rs`, which
//! exports both symbols from the binary.
#![allow(non_upper_case_globals)]
#![allow(dead_code)]

/// The runtime's SDK version: the minor number of the
/// `Microsoft.Direct3D.D3D12` package the `D3D12` folder beside the executable
/// came from (1.620.2). Keep the two in step.
#[unsafe(no_mangle)]
pub static D3D12SDKVersion: u32 = 620;

/// A C string pointer D3D12 reads once at device creation.
#[repr(transparent)]
pub struct SdkPath(*const std::ffi::c_char);

// SAFETY: points at a static, immutable C string.
unsafe impl Sync for SdkPath {}

/// Where `D3D12Core.dll` is, relative to the executable.
#[unsafe(no_mangle)]
pub static D3D12SDKPath: SdkPath = SdkPath(c".\\D3D12\\".as_ptr());

/// The folder `D3D12SDKPath` names, beside the running executable.
pub fn runtime_dir() -> Option<std::path::PathBuf> {
    Some(std::env::current_exe().ok()?.parent()?.join("D3D12"))
}

/// Whether the Agility runtime is where D3D12 will look for it.
pub fn runtime_present() -> bool {
    runtime_dir().is_some_and(|d| d.join("D3D12Core.dll").exists())
}