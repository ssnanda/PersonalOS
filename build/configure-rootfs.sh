#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:?Staging root required}")"
[[ "$root" != / && -d "$root/usr/lib/systemd" ]]
mkdir -p "$root/etc/systemd/network" "$root/etc/systemd/system" "$root/etc/systemd/system/multi-user.target.wants" "$root/etc/systemd/system/serial-getty@.service.d"
printf 'NAME=PersonalOS\nID=personalos\nVERSION_ID=0.1.0\nPRETTY_NAME="PersonalOS 0.1.0 (development)"\n' > "$root/etc/os-release"
printf 'personalos\n' > "$root/etc/hostname"
printf '127.0.0.1 localhost\n::1 localhost\n' > "$root/etc/hosts"
printf 'root:x:0:0:root:/root:/bin/sh\nsystemd-network:x:192:192:Network service:/run/systemd:/usr/bin/false\nsystemd-resolve:x:193:193:Resolver service:/run/systemd:/usr/bin/false\n' > "$root/etc/passwd"
printf 'root:x:0:\nsystemd-network:x:192:\nsystemd-resolve:x:193:\n' > "$root/etc/group"
printf 'root:!:0:0:99999:7:::\n' > "$root/etc/shadow"
chmod 0600 "$root/etc/shadow"
printf 'passwd: files\ngroup: files\nshadow: files\nhosts: files dns\n' > "$root/etc/nsswitch.conf"
: > "$root/etc/machine-id"
ln -sfn ../lib/systemd/systemd "$root/usr/sbin/init"
printf '[Match]\nName=en* eth*\n\n[Network]\nDHCP=yes\n' > "$root/etc/systemd/network/20-wired.network"
for unit in systemd-networkd.service systemd-resolved.service; do
  test -f "$root/usr/lib/systemd/system/$unit"
  ln -sfn "/usr/lib/systemd/system/$unit" "$root/etc/systemd/system/multi-user.target.wants/$unit"
done
ln -sfn /run/systemd/resolve/stub-resolv.conf "$root/etc/resolv.conf"
ln -sfn /usr/lib/systemd/system/multi-user.target "$root/etc/systemd/system/default.target"
cat > "$root/etc/systemd/system/serial-getty@.service.d/personalos.conf" <<'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/getty -L 115200 %I vt220
EOF
cat > "$root/etc/systemd/system/personalos-boot-success.service" <<'EOF'
[Unit]
Description=Report a successful PersonalOS boot
After=local-fs.target

[Service]
Type=oneshot
ExecStart=/usr/bin/sh -c 'echo PERSONALOS_BOOT_OK >/dev/console'

[Install]
WantedBy=multi-user.target
EOF
ln -sfn ../personalos-boot-success.service "$root/etc/systemd/system/multi-user.target.wants/personalos-boot-success.service"
# Login remains locked until a separate installer/provisioning step creates a user.
