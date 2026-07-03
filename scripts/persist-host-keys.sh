#!/bin/bash
set -euo pipefail

persist_dir="${HOST_KEY_DIR:-/persist/ssh}"
mkdir -p "$persist_dir"

sync_key() {
  local key_name="$1"
  local current_private="/etc/ssh/$key_name"
  local current_public="${current_private}.pub"
  local persisted_private="$persist_dir/$key_name"
  local persisted_public="${persisted_private}.pub"

  if [ -s "$persisted_private" ]; then
    cp "$persisted_private" "$current_private"
    ssh-keygen -y -f "$current_private" > "$current_public"
    cp "$current_public" "$persisted_public"
  elif [ -s "$current_private" ]; then
    if [ ! -s "$current_public" ]; then
      ssh-keygen -y -f "$current_private" > "$current_public"
    fi
    cp "$current_private" "$persisted_private"
    cp "$current_public" "$persisted_public"
  fi

  chmod 600 "$current_private" "$persisted_private" 2>/dev/null || true
  chmod 644 "$current_public" "$persisted_public" 2>/dev/null || true
}

sync_key ssh_host_ed25519_key
sync_key ssh_host_rsa_key
