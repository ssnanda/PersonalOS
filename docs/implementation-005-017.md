# Implementation tracker
- 005: Kernel build entrypoint added; pinned sources, toolchain, config and glibc/systemd root filesystem pending.
- 006: CI validation planned; ISO release publication requires a working image pipeline.
- 007: Installable ISO pending.
- 008: Intel macOS QEMU/HVF launcher added; UEFI firmware path must be supplied; expects release ISO and checksum; not tested on macOS.
- 009: Atomic Btrfs updates and rollback pending. Require authenticated manifests and boot health checks before enabling updates.
- 010: Self-hosting pending; requires installed OS and complete build toolchain.
- 011: Custom desktop pending; graphics stack deliberately undecided.
- 012: Native Rust IDE pending.
- 013: Standalone AI Chat pending.
- 014: Standalone AI Coding Assistant pending.
- 015: Chromium-based native browser pending.
- 016: Read-only Rust CPU, memory and network counter prototype added; orchestration pending.
- 017: Network privacy controls pending; require enforcement, permissions and attribution; counters alone are not per-app monitoring.

No release, successful boot, reproducibility result or completed installer is claimed. SHA-256 alongside a release detects corruption but does not replace independently authenticated signatures. Do not use the launcher on untrusted release assets.
