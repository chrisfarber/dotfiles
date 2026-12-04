function step {
  local root="$0:A:h"
  cd "$root/$1"
  print_section $1
  source ./install.sh
  if [[ $? -ne 0 ]]; then
  else
  fi
  cd "$root"
}

function print_section {
  echo "\n===> $1\n"
}

function confirm {
  if [[ ! -o interactive ]]; then
    # if we aren't in an interactive shell, then proceed as if the user had confirmed.
    #
    # yeah, this is dangerous, but it helps when setting up dotfiles in a vscode dev container.
    return 0
  fi

  local cont
  while true; do
    vared -p "$1 (y/n): " cont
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

function confirm_overwrite {
  local dest=$1
  if [[ -h $dest ]]; then
    run rm $dest
  elif [[ -e $dest ]]; then
    echo "File exists: $dest"
    if confirm "Overwrite it?"; then
      run rm $dest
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
  local root_path="$(git rev-parse --show-toplevel)"
  if [[ -L $link_path ]]; then
    link_dest=$(readlink $link_path)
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
  if [[ -z $dest ]] dest=".$1"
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

  if [[ -f $authorized_keys ]] && grep -qF "$new_key_blob" "$authorized_keys"; then
    echo "Key already present: authorized_keys"
  else
    echo "Adding key to authorized_keys"
    if [[ ! -v DRY_RUN ]]; then
      echo "RUN: append key to $authorized_keys"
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
    if ! confirm "Overwrite as a directory"; then
      return 1
    fi
    run rm $dest
  fi
  run mkdir -p $dest
}

function directory_with_mode {
  directory $1
  if [[ $? ]]; then
    run chmod $2 $HOME/$1
  else
    return $?
  fi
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
  if [[ -z $nn ]] nn=99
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

# Ensure ~/.ssh/config starts with the given line. ssh config is first-match-wins,
# so an Include on the first line lets dotfiles-managed settings take precedence
# over whatever tools add to the file. Any other copies of the line are removed,
# so re-running never accumulates duplicates even if a tool inserts above it.
function ssh_config_prepend {
  local line="$1"
  local config="$HOME/.ssh/config"

  if [[ -L $config ]]; then
    echo "WARNING: $config is a symlink; not modifying it"
    return 1
  fi
  if [[ -f $config && "$(head -n 1 "$config")" == "$line" ]] &&
     [[ $(grep -cxF -- "$line" "$config") -eq 1 ]]; then
    echo "Already first line of $config: $line"
    return 0
  fi
  if [[ -v DRY_RUN ]]; then
    echo "DRY RUN: move/prepend to top of $config: $line"
    return 0
  fi

  echo "RUN: move/prepend to top of $config: $line"
  local tmp=$(mktemp)
  {
    print -r -- "$line"
    print
    # the rest of the file, minus other copies of the line and leading blank lines
    [[ -f $config ]] && grep -vxF -- "$line" "$config" | awk 'NF { body = 1 } body'
  } > "$tmp"
  mv "$tmp" "$config"
  chmod 600 "$config"
}
