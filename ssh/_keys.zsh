# Shared helpers for managing ~/.ssh/authorized_keys.
# Sourced by ssh/keys.sh and ssh/keys-auto.sh.

ensure_authorized_keys() {
  local auth_keys="${AUTH_KEYS_FILE:-$HOME/.ssh/authorized_keys}"
  local ssh_dir="${auth_keys:h}"

  mkdir -p "$ssh_dir"
  if [[ -z "${AUTH_KEYS_FILE:-}" ]]; then
    chmod 700 "$ssh_dir"
  fi
  touch "$auth_keys"
  chmod 600 "$auth_keys"
}

read_pub_key() {
  local file="$1"
  local line=""

  [[ -f "$file" ]] || return 1
  IFS= read -r line < "$file" || [[ -n "$line" ]] || return 1
  [[ -n "${line//[[:space:]]/}" ]] || return 1

  REPLY="$line"
}

authorize_key() {
  local file="$1"
  local prefix="${2:-}"
  local auth_keys="${AUTH_KEYS_FILE:-$HOME/.ssh/authorized_keys}"
  local REPLY=""

  read_pub_key "$file" || return 0
  local key="$REPLY"
  local blob="${${=key}[2]:-}"
  if [[ -z "$blob" ]]; then
    print -u2 -r -- "Skipping invalid key file: ${file:t}"
    return 0
  fi

  local desired="${prefix}${key}"
  local matches
  matches=$(grep -cF "$blob" "$auth_keys" 2>/dev/null || true)

  if (( matches == 1 )) && grep -qxF "$desired" "$auth_keys"; then
    print -r -- "Already authorized: ${file:t}"
    return 0
  fi

  if (( matches > 0 )); then
    local tmp
    tmp=$(mktemp "${auth_keys}.XXXXXX")
    chmod 600 "$tmp"
    grep -vF "$blob" "$auth_keys" > "$tmp" || true
    print -r -- "$desired" >> "$tmp"
    mv "$tmp" "$auth_keys"
    print -r -- "Updated: ${file:t}"
  else
    if [[ -s "$auth_keys" && -n "$(tail -c1 "$auth_keys")" ]]; then
      print -- "" >> "$auth_keys"
    fi
    print -r -- "$desired" >> "$auth_keys"
    chmod 600 "$auth_keys"
    print -r -- "Authorized: ${file:t}"
  fi
}

deauthorize_key() {
  local file="$1"
  local auth_keys="${AUTH_KEYS_FILE:-$HOME/.ssh/authorized_keys}"
  local REPLY=""

  read_pub_key "$file" || return 0
  local blob="${${=REPLY}[2]:-}"
  [[ -n "$blob" ]] || return 0

  if ! grep -qF "$blob" "$auth_keys" 2>/dev/null; then
    return 0
  fi

  local tmp
  tmp=$(mktemp "${auth_keys}.XXXXXX")
  chmod 600 "$tmp"
  grep -vF "$blob" "$auth_keys" > "$tmp" || true
  mv "$tmp" "$auth_keys"
  print -r -- "Deauthorized: ${file:t}"
}

deauthorize_revoked() {
  local revoked_dir="$1"
  local f

  for f in "$revoked_dir"/*.pub(N); do
    [[ -f "$f" ]] || continue
    deauthorize_key "$f"
  done
}
