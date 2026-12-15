function step {
  local root="$0:A:h"
  cd "$root/$1" || return 1
  print_section $1
  source ./install.sh
  local rc=$?
  cd "$root"
  if [[ $rc -ne 0 ]]; then
    echo "FAILED: $1 (exit $rc)"
  fi
  return $rc
}

function print_section {
  echo "\n===> $1\n"
}

function confirm {
  # without a terminal there is nobody to ask, so proceed. this helps when setting
  # up dotfiles in a vscode dev container. callers must back up what they replace.
  if [[ ! -t 0 ]]; then
    return 0
  fi

  local cont
  while true; do
    read "cont?$1 (y/n): " || return 1
    cont=${cont:l}
    if [[ $cont == "yes" || $cont == "y" ]]; then
      return 0
    fi
    if [[ $cont == "no" || $cont == "n" ]]; then
      return 1
    fi
  done
}

function run {
  if [[ ! -v DRY_RUN ]]; then
    echo "RUN:" $@
    command $@
    return $?
  else
    echo "DRY RUN:" $@
  fi
  return 0
}

# move something out of the way without destroying it
function back_up {
  run mv $1 "$1.backup.$(date +%Y%m%d-%H%M%S)"
}

function confirm_overwrite {
  local dest=$1
  if [[ -h $dest ]]; then
    run rm $dest
  elif [[ -e $dest ]]; then
    echo "File exists: $dest"
    if confirm "Back it up and replace it?"; then
      back_up $dest
    else
      echo "Skipping $dest"
      return 1
    fi
  fi
}

function resolve_file {
  local root="$0:A:h"
  resolved="$root/$1"
}

function symlink {
  local resolved
  resolve_file $1
  local source=$resolved
  local dest=$2
  if [[ -z $dest ]]; then
    dest=".$1"
  fi
  dest="$HOME/$dest"

  # return early if the existing dest is a symlink to the source
  if [[ -h $dest && $(readlink $dest) == $source ]]; then
    echo "Symlink exists: $dest"
    return 0
  fi

  if confirm_overwrite $dest; then
    run ln -s $source $dest
  fi
}

# If a symlink exists and points within our dotfiles repo, remove it
# This is useful as I remove or refactor functionality that has been previously
# symlinked
function unsymlink {
  local link_path="$HOME/$1"
  local root_path
  root_path="$(git rev-parse --show-toplevel 2>/dev/null)"
  if [[ -z $root_path ]]; then
    echo "Not in a git repository, not removing $link_path"
    return 1
  fi
  if [[ -L $link_path ]]; then
    local link_dest=$(readlink $link_path)
    if [[ $link_dest = $root_path/* ]]; then
      run rm $link_path
    else
      echo "Not removing symlink $link_path as it points to a destination outside of this repo: $link_dest"
    fi
  fi
}

function copy_once {
  local resolved
  resolve_file $1
  local source=$resolved
  local dest=$2
  if [[ -z $dest ]]; then
    dest=".$1"
  fi
  dest=$HOME/$dest
  if [[ ! -e $dest ]]; then
    run cp $source $dest
  fi
}

function authorize_ssh_key {
  local resolved
  local authorized_keys="$HOME/.ssh/authorized_keys"

  resolve_file $1
  local new_key=$(< $resolved)
  local new_key_blob=$(awk '{print $2}' $resolved)
  if [[ -z $new_key_blob ]]; then
    echo "No key found in $resolved, skipping"
    return 1
  fi

  if [[ -f $authorized_keys ]] && grep -qF "$new_key_blob" "$authorized_keys"; then
    echo "Key already present: authorized_keys"
  else
    echo "Adding key to authorized_keys"
    if [[ ! -v DRY_RUN ]]; then
      echo "RUN: append key to $authorized_keys"
      # if the file doesn't end in a newline, start a new line so keys don't merge
      if [[ -s $authorized_keys && -n $(tail -c1 "$authorized_keys") ]]; then
        print >> "$authorized_keys"
      fi
      print "$new_key" >> "$authorized_keys"
    else
      echo "DRY RUN: append key to $authorized_keys"
    fi
  fi

  run chmod 600 "$authorized_keys"
}

function deauthorize_ssh_key {
  local resolved
  local authorized_keys="$HOME/.ssh/authorized_keys"

  resolve_file $1
  local old_key_blob=$(awk '{print $2}' $resolved)
  # an empty blob would match every line in grep -F and wipe authorized_keys
  if [[ -z $old_key_blob ]]; then
    echo "No key found in $resolved, skipping"
    return 1
  fi

  if ! grep -qF "$old_key_blob" "$authorized_keys" 2>/dev/null; then
    echo "Key not found in authorized_keys, skipping"
    return 0
  fi

  echo "Removing key from authorized_keys"
  local tmp=$(mktemp)
  grep -vF "$old_key_blob" "$authorized_keys" > "$tmp"
  run mv "$tmp" "$authorized_keys"
  run chmod 600 "$authorized_keys"
}

function directory {
  local dest=$HOME/$1
  if [[ -d $dest ]]; then
    echo "Directory exists: $dest"
    return 0
  elif [[ -e $dest ]]; then
    echo "$1 exists but is not a directory"
    if ! confirm "Back it up and create a directory?"; then
      return 1
    fi
    back_up $dest || return 1
  fi
  run mkdir -p $dest
}

function directory_with_mode {
  directory $1 || return $?
  run chmod $2 "$HOME/$1"
}

function git_clone {
  local repo_url="$1"
  local dest="$HOME/$2"
  if [[ ! -e $dest ]]; then
    run git clone --depth=1 $repo_url $dest
  else
    if [[ ! -d $dest ]]; then
      echo "Does not appear to be a git checkout: $dest"
      return 1
    else
      pushd $dest
      local origin=$(git remote get-url origin)
      if [[ $repo_url == $origin ]]; then
        echo "Git repository $repo_url exists at $dest"
      else
        echo "WARNING: $dest does not appear to have git origin of $repo_url"
      fi
      popd
    fi
  fi
}

function symlink_zsh {
  local destdir=".zsh$1.d"
  directory $destdir
  local nn=$2
  local file=$3
  if [[ -z $nn ]]; then
    nn=99
  fi
  local dest="$destdir/$nn-$file"
  symlink $file $dest
}

function zsh_rc {
  symlink_zsh "rc" $1 $2
}

function zsh_env {
  symlink_zsh "env" $1 $2
}

function purge {
  echo "TODO: rm $1"
}

function macos {
  if [[ $(uname) == "Darwin" ]]; then
    return 0
  fi
  return 1
}

function linux {
  if [[ $(uname) == "Linux" ]]; then
    return 0
  fi
  return 1
}
