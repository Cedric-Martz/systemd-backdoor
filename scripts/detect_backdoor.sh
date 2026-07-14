#!/usr/bin/env bash

set -u
UNITS=(
  "systemd-user-tty.service"
  "systemd-init.socket"
  "systemd-init.service"
)
FILES=(
  "/usr/bin/systemd-user-tty"
  "/usr/lib/systemd/system/systemd-user-tty.service"
  "/usr/lib/systemd/system/systemd-init.socket"
  "/usr/lib/systemd/system/systemd-init.service"
  "/etc/systemd/system/systemd-user-tty.service"
  "/etc/systemd/system/systemd-init.socket"
  "/etc/systemd/system/systemd-init.service"
  "/run/systemd-init.sock"
)

print_section()
{
  printf '\n== %s ==\n' "$1"
}

print_section "Known files"
for file in "${FILES[@]}"; do
  if [[ -e "$file" || -L "$file" ]]; then
    ls -ld "$file"
  fi
done
print_section "Systemd units"
if command -v systemctl >/dev/null 2>&1; then
  for unit in "${UNITS[@]}"; do
    systemctl --no-pager --full status "$unit" 2>/dev/null | sed -n '1,12p'
  done
else
  printf 'systemctl is not available\n'
fi
print_section "Suspicious processes"
ps -ef | grep -E 'systemd-user-tty|systemd-socket-proxyd /run/systemd-init.sock' | grep -v grep || true
print_section "Network and Unix sockets"
if command -v ss >/dev/null 2>&1; then
  ss -lntup 2>/dev/null | grep -E ':(1)\b|systemd-socket-proxyd' || true
  ss -lxap 2>/dev/null | grep 'systemd-init.sock' || true
else
  printf 'ss is not available\n'
fi
print_section "Package ownership"
if command -v dpkg >/dev/null 2>&1; then
  for file in "${FILES[@]}"; do
    [[ -e "$file" && "$file" != /run/* ]] && dpkg -S "$file" 2>/dev/null || true
  done
elif command -v rpm >/dev/null 2>&1; then
  for file in "${FILES[@]}"; do
    [[ -e "$file" && "$file" != /run/* ]] && rpm -qf "$file" 2>/dev/null || true
  done
else
  printf 'dpkg/rpm are not available\n'
fi
print_section "Next step"
printf 'If indicators appear above, read the README and run: sudo ./scripts/remove_backdoor.sh\n'
