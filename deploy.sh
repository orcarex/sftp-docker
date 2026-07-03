#!/bin/sh
set -eu

root_dir=$(CDPATH= cd -- "$(dirname -- "$0")" && pwd)
cd "$root_dir"

if ! command -v ssh-keygen >/dev/null 2>&1; then
  printf '%s\n' "ssh-keygen is required to provision client keys." >&2
  exit 1
fi

if [ ! -f users.conf ]; then
  if [ -f users.conf.example ]; then
    cp users.conf.example users.conf
  else
    printf '%s\n' "Missing users.conf. Create one before deploying." >&2
    exit 1
  fi
fi

mkdir -p data hostkeys
mkdir -p client-keys
mkdir -p .generated

awk -F: '
  /^[[:space:]]*($|#)/ { next }
  {
    gsub(/^[[:space:]]+|[[:space:]]+$/, "", $1)
    if ($1 != "") print $1
  }
' users.conf | while IFS= read -r user; do
  mkdir -p "data/$user/upload"
  mkdir -p "data/$user/.ssh/keys"

  has_public_key=false
  for public_key in "data/$user/.ssh/keys"/*.pub; do
    [ -e "$public_key" ] || continue
    has_public_key=true
    break
  done

  if [ "$has_public_key" = false ]; then
    mkdir -p "client-keys/$user"
    private_key="client-keys/$user/id_ed25519"
    public_key="${private_key}.pub"

    if [ ! -f "$private_key" ]; then
      ssh-keygen -q -t ed25519 -f "$private_key" -N "" -C "$user@sftp"
    fi

    ssh-keygen -y -f "$private_key" > "$public_key"
    cp "$public_key" "data/$user/.ssh/keys/id_ed25519.pub"

    printf '%s\n' "Provisioned SSH key for $user: $private_key"
  fi
done

generated_compose=".generated/compose.users.yaml"
{
  printf '%s\n' 'services:'
  printf '%s\n' '  sftp:'
  printf '%s\n' '    volumes:'

  awk -F: '
    /^[[:space:]]*($|#)/ { next }
    {
      gsub(/^[[:space:]]+|[[:space:]]+$/, "", $1)
      if ($1 != "") print $1
    }
  ' users.conf | while IFS= read -r user; do
    printf '      - ./data/%s/upload:/home/%s/upload\n' "$user" "$user"
    printf '      - ./data/%s/.ssh/keys:/home/%s/.ssh/keys\n' "$user" "$user"
  done
} > "$generated_compose"

docker compose -f compose.yaml -f "$generated_compose" up -d --force-recreate
