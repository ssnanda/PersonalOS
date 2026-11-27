# Approved architecture decisions

| ID | Decision |
|---|---|
| 001 | Latest stable upstream Linux kernel; independent distribution |
| 002 | x86_64; Intel macOS host; QEMU/HVF; installable ISO; self-hosting |
| 003 | Rust primary language; C and shell where necessary |
| 004 | Custom desktop; graphics implementation deferred |
| 005 | Btrfs |
| 006 | systemd |
| 007 | Custom Rust package manager; signed packages; isolated dependencies; separate app and system updates |
| 008 | glibc |
| 009 | Reproducible source-based builds; custom orchestration |
| 010 | UEFI systemd-boot |
| 011 | Custom Rust installer and recovery |
| 012 | AppArmor, application isolation, granular permissions |
| 013 | Linux, Wine and web compatibility |
| 014 | Chromium engine, custom browser interface |
| 015 | Rolling atomic updates, automatic rollback, milestone ISOs |
