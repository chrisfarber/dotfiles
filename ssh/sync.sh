#!/usr/bin/env zsh
# Sync SSH authorized_keys to remote hosts using local keys.sh / keys-auto.sh policies.
# Reads host list and modes from ~/.ssh/sync-hosts (not tracked in this repo).
set -euo pipefail

script_dir="${0:A:h}"
hosts_file="${SSH_SYNC_HOSTS:-$HOME/.ssh/sync-hosts}"
dry_run=0

usage() {
  cat <<'EOF'
Usage: sync.sh [-n|--dry-run] [host[:mode] ...]

Syncs ~/.ssh/authorized_keys on remote hosts using ssh/keys.sh (ask) or
ssh/keys-auto.sh (auto), without requiring dotfiles to be pulled remotely.

With no host arguments, syncs all hosts listed in ~/.ssh/sync-hosts
(override path with SSH_SYNC_HOSTS).

~/.ssh/sync-hosts format (blank lines and # comments ignored):
  # host [ask|auto]
  mini auto
  box1 ask
  box2

Options:
  -n, --dry-run   Show changes without modifying remote authorized_keys
  -h, --help      Show this help message
EOF
}

typeset -a cli_targets=()
while (( $# > 0 )); do
  case "$1" in
    -n|--dry-run) dry_run=1 ;;
    -h|--help) usage; exit 0 ;;
    --) shift; cli_targets+=("$@"); break ;;
    -*) print -u2 -r -- "Unknown option: $1"; usage >&2; exit 2 ;;
    *) cli_targets+=("$1") ;;
  esac
  shift
done

# Load host -> mode mapping from hosts_file if present.
typeset -A host_modes=()
typeset -a ordered_hosts=()

if [[ -f "$hosts_file" ]]; then
  while IFS= read -r line || [[ -n "$line" ]]; do
    line="${line%%#*}"
    line="${line#"${line%%[![:space:]]*}"}"
    line="${line%"${line##*[![:space:]]}"}"
    [[ -z "$line" ]] && continue

    typeset -a parts=(${=line})
    h="${parts[1]}"
    m="${parts[2]:-ask}"
    case "$m" in
      ask|auto) ;;
      *)
        print -u2 -r -- "Invalid mode '$m' for host '$h' in $hosts_file (expected 'ask' or 'auto')"
        exit 2
        ;;
    esac
    if [[ -z "${host_modes[$h]+x}" ]]; then
      ordered_hosts+=("$h")
    fi
    host_modes[$h]="$m"
  done < "$hosts_file"
fi

# Build final target list as "host:mode" pairs.
typeset -a targets=()
if (( ${#cli_targets[@]} > 0 )); then
  for arg in "${cli_targets[@]}"; do
    if [[ "$arg" == *:* ]]; then
      h="${arg%%:*}"
      m="${arg#*:}"
    else
      h="$arg"
      m="${host_modes[$h]:-ask}"
    fi
    case "$m" in
      ask|auto) ;;
      *)
        print -u2 -r -- "Invalid mode '$m' for host '$h' (expected 'ask' or 'auto')"
        exit 2
        ;;
    esac
    targets+=("${h}:${m}")
  done
else
  if [[ ! -f "$hosts_file" ]]; then
    print -u2 -r -- "Host registry not found: $hosts_file"
    print -u2 -r -- "Create it with one host per line, e.g.:"
    print -u2 -r -- "  mini auto"
    print -u2 -r -- "  server ask"
    exit 1
  fi
  if (( ${#ordered_hosts[@]} == 0 )); then
    print -u2 -r -- "No hosts found in $hosts_file"
    exit 1
  fi
  for h in "${ordered_hosts[@]}"; do
    targets+=("${h}:${host_modes[$h]}")
  done
fi

work_dir=$(mktemp -d /tmp/ssh-sync.XXXXXX)
cleanup() {
  for sock in "$work_dir"/ctl-*(N); do
    ssh -S "$sock" -O exit _ 2>/dev/null || true
  done
  rm -rf "$work_dir"
}
trap cleanup EXIT

sync_host() {
  local host="$1"
  local mode="$2"
  local script="$script_dir/keys.sh"
  [[ "$mode" == "auto" ]] && script="$script_dir/keys-auto.sh"

  print -r -- "==> $host ($mode)"

  local host_dir="$work_dir/${host//[^a-zA-Z0-9._-]/_}"
  mkdir -p "$host_dir"
  local orig="$host_dir/orig"
  local updated="$host_dir/authorized_keys"
  local ctl="$work_dir/ctl-${host//[^a-zA-Z0-9._-]/_}"

  local -a ssh_opts=(
    -o ControlMaster=auto
    -o "ControlPath=$ctl"
    -o ControlPersist=30s
  )

  if ! ssh "${ssh_opts[@]}" "$host" \
    'mkdir -p ~/.ssh && chmod 700 ~/.ssh && [ -f ~/.ssh/authorized_keys ] && cat ~/.ssh/authorized_keys || true' \
    > "$orig"; then
    print -u2 -r -- "  ERROR: failed to fetch authorized_keys from $host"
    return 1
  fi

  cp "$orig" "$updated"
  chmod 600 "$updated"

  local output
  if ! output=$(AUTH_KEYS_FILE="$updated" "$script" 2>&1); then
    print -u2 -r -- "$output"
    print -u2 -r -- "  ERROR: failed to compute keys for $host"
    ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
    return 1
  fi

  if [[ -n "$output" ]]; then
    print -r -- "$output" | sed 's/^/  /'
  fi

  if cmp -s "$orig" "$updated"; then
    print -r -- "  No changes."
    ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
    return 0
  fi

  if [[ ! -s "$updated" ]]; then
    print -u2 -r -- "  ERROR: refusing to push empty authorized_keys to $host"
    ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
    return 1
  fi

  if (( dry_run )); then
    print -r -- "  [dry-run] Would update ~/.ssh/authorized_keys on $host"
    ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
    return 0
  fi

  if ! ssh "${ssh_opts[@]}" "$host" \
    'umask 077 && tmp=$(mktemp ~/.ssh/authorized_keys.XXXXXX) && cat > "$tmp" && chmod 600 "$tmp" && mv "$tmp" ~/.ssh/authorized_keys' \
    < "$updated"; then
    print -u2 -r -- "  ERROR: failed to write authorized_keys to $host"
    ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
    return 1
  fi

  ssh -S "$ctl" -O exit "$host" 2>/dev/null || true
  print -r -- "  Synced."
}

failures=0
for entry in "${targets[@]}"; do
  h="${entry%%:*}"
  m="${entry#*:}"
  if ! sync_host "$h" "$m"; then
    (( failures += 1 ))
  fi
done

(( failures == 0 ))
