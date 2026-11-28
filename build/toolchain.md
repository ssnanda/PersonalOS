# 005 — Build orchestration

Preflight verifies host tools and the target compiler interface. The orchestrator downloads the candidate source lock, builds a configured kernel, then invokes userspace integration. It deliberately stops before ISO assembly.

The compiler toolchain itself is not yet bootstrapped or hash-pinned. A verified toolchain and full source dependency closure are prerequisites. Kernel builds currently use the Linux host compiler; this must be pinned as well. No successful end-to-end build or reproducibility result has been established. Candidate source checksums must be independently authenticated before release use.
