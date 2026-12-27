#!/usr/bin/env zsh
# Authorize universal keys (with verify-required for hw-* keys) and *-ask keys,
# while deauthorizing *-auto and revoked keys.
set -euo pipefail

script_dir="${0:A:h}"
keys_dir="$script_dir/keys"
revoked_dir="$script_dir/revoked"

source "$script_dir/_keys.zsh"

ensure_authorized_keys

for f in "$keys_dir"/*-hw-[0-9]*.pub(N); do
  [[ -f "$f" ]] || continue
  authorize_key "$f" "verify-required "
done

for f in "$keys_dir"/*.pub(N); do
  [[ -f "$f" ]] || continue
  case "${f:t}" in
    *-hw-[0-9]*.pub|*-auto.pub) continue ;;
  esac
  authorize_key "$f"
done

for f in "$keys_dir"/*-auto.pub(N); do
  [[ -f "$f" ]] || continue
  deauthorize_key "$f"
done

deauthorize_revoked "$revoked_dir"
