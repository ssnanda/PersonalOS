# Userspace source build (018)

The build stages Linux UAPI headers, glibc, dependency sources and systemd into a fresh merged-/usr root, then emits the squashfs image used by assemble-iso.sh.

Required inputs: verified and pinned source trees, a matching cross-toolchain, a source dependency builder (systemd libraries, shell, core utilities and related tools), a matching Meson cross file, and source epoch. The toolchain must support the chosen target sysroot and glibc loader location. No host distribution binaries may be copied into the target.

This is an integration entrypoint, not a complete upstream bootstrap. The dependency builder, source lock, cross-toolchain and Meson file remain to be supplied. Login is deliberately locked; installer provisioning is still required. Build, dependency closure, runtime behavior and reproducibility are unverified. Do not mark 018 complete until a clean build produces and validates the target root filesystem.
