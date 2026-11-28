# 004 — source acquisition
The downloader requires Python 3.12+ and an explicit JSON source lock containing name, HTTPS URL and independently verified SHA-256 for each upstream tar archive. It rejects duplicates, existing destinations, bad hashes, and unsafe archive extraction. The example lock is intentionally empty, not a production lock.

Required source names for the current userspace recipes: linux, glibc, systemd, busybox, libcap, libcap-ng, util-linux. Additional systemd dependencies depend on the pinned release and enabled options. Obtain upstream signatures or independently authenticated checksums before creating a production lock. No verified versions or digests have yet been selected. Toolchain bootstrap and complete build validation are pending.
