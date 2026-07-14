#!/usr/bin/env bash

set -u
if [[ "${EUID:-$(id -u)}" -ne 0 ]]; then
  printf 'Error: this script must be run with sudo.\n' >&2
  exit 1
fi
printf 'This script will remove the systemd backdoor from this machine.\n'
run()
{
  printf '+ %s\n' "$*"
  "$@"
}

try()
{
  printf '+ %s\n' "$*"
  "$@" || printf '[WARN] command failed or item was absent: %s\n' "$*"
}

UNITS=(
  "systemd-init.socket"
  "systemd-init.service"
  "systemd-user-tty.service"
)
FILES=(
  "/usr/bin/systemd-user-tty"
  "/usr/lib/systemd/system/systemd-user-tty.service"
  "/usr/lib/systemd/system/systemd-init.socket"
  "/usr/lib/systemd/system/systemd-init.service"
  "/run/systemd-init.sock"
)
if command -v systemctl >/dev/null 2>&1; then
  for unit in "${UNITS[@]}"; do
    try systemctl stop "$unit"
  done
  try systemctl disable systemd-init.socket
  try systemctl disable systemd-user-tty.service
  try systemctl mask "${UNITS[@]}"
fi
for file in "${FILES[@]}"; do
  if [[ -e "$file" || -L "$file" ]]; then
    run rm -f "$file"
  fi
done
if command -v systemctl >/dev/null 2>&1; then
  try systemctl unmask "${UNITS[@]}"
  try systemctl daemon-reload
  try systemctl reset-failed
fi
printf '\nQuick verification:\n'
for file in "${FILES[@]}"; do
  if [[ -e "$file" || -L "$file" ]]; then
    printf '[WARN] still exists: %s\n' "$file"
  else
    printf '[ OK ] absent: %s\n' "$file"
  fi
done
ps -ef | grep -E 'systemd-user-tty|systemd-socket-proxyd /run/systemd-init.sock' | grep -v grep || true
printf '\nCleanup complete. You can also check with command: ss -tlnp\n'
