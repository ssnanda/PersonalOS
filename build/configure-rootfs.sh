#!/usr/bin/env bash
set -euo pipefail
root="$(realpath "${1:?Staging root required}")"
[[ "$root" != / && -d "$root/usr/lib/systemd" ]]
mkdir -p \
  "$root/etc/systemd/network" \
  "$root/etc/systemd/system/multi-user.target.wants" \
  "$root/etc/systemd/system/timers.target.wants" \
  "$root/etc/systemd/system/serial-getty@.service.d" \
  "$root/etc/systemd/system/getty@.service.d" \
  "$root/etc/tmpfiles.d" \
  "$root/home/personalos"
printf 'NAME=PersonalOS\nID=personalos\nVERSION_ID=0.1.0\nPRETTY_NAME="PersonalOS 0.1.0 (development)"\n' > "$root/etc/os-release"
printf 'personalos\n' > "$root/etc/hostname"
printf '127.0.0.1 localhost\n::1 localhost\n' > "$root/etc/hosts"
printf 'root:x:0:0:root:/root:/bin/sh\npersonalos:x:1000:1000:PersonalOS Live User:/home/personalos:/bin/sh\nsystemd-network:x:192:192:Network service:/run/systemd:/usr/bin/false\nsystemd-resolve:x:193:193:Resolver service:/run/systemd:/usr/bin/false\n' > "$root/etc/passwd"
printf 'root:x:0:\npersonalos:x:1000:\nsystemd-network:x:192:\nsystemd-resolve:x:193:\n' > "$root/etc/group"
printf 'root:!:0:0:99999:7:::\npersonalos:!:0:0:99999:7:::\n' > "$root/etc/shadow"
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
printf 'd /home/personalos 0750 1000 1000 -\n' > "$root/etc/tmpfiles.d/personalos.conf"
cat > "$root/usr/bin/personalos-autologin" <<'EOF'
#!/bin/sh
exec /usr/bin/login -f personalos
EOF
chmod 0755 "$root/usr/bin/personalos-autologin"
cat > "$root/etc/systemd/system/serial-getty@.service.d/personalos.conf" <<'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/getty -n -l /usr/bin/personalos-autologin -L 115200 %I vt220
EOF
cat > "$root/etc/systemd/system/getty@.service.d/personalos.conf" <<'EOF'
[Service]
ExecStart=
ExecStart=-/usr/bin/getty -n -l /usr/bin/personalos-autologin 115200 %I linux
EOF
# This minimal live environment does not ship kbd or a D-Bus daemon. Console
# login is provided directly by BusyBox, so do not start services that require
# those omitted components.
ln -sfn /dev/null "$root/etc/systemd/system/systemd-vconsole-setup.service"
ln -sfn /dev/null "$root/etc/systemd/system/systemd-logind.service"
ln -sfn /dev/null "$root/etc/systemd/system/systemd-logind-varlink.socket"
cat > "$root/usr/bin/personalos-boot-validate" <<'EOF'
#!/bin/sh
failed="$(/usr/bin/systemctl --failed --no-legend --plain 2>/dev/null || true)"
if [ -n "$failed" ]; then
  echo "PersonalOS boot validation: failed systemd units" >/dev/console
  echo "$failed" >/dev/console
  exit 1
fi
echo PERSONALOS_BOOT_OK >/dev/console
EOF
chmod 0755 "$root/usr/bin/personalos-boot-validate"
cat > "$root/etc/systemd/system/personalos-boot-validation.service" <<'EOF'
[Unit]
Description=Validate a completed PersonalOS boot
After=multi-user.target

[Service]
Type=oneshot
ExecStart=/usr/bin/personalos-boot-validate
EOF
cat > "$root/etc/systemd/system/personalos-boot-validation.timer" <<'EOF'
[Unit]
Description=Run PersonalOS boot validation after startup

[Timer]
OnBootSec=2s
Unit=personalos-boot-validation.service
EOF
ln -sfn ../personalos-boot-validation.timer "$root/etc/systemd/system/timers.target.wants/personalos-boot-validation.timer"
# Root and password authentication remain locked. Live consoles automatically
# enter the unprivileged PersonalOS account.
