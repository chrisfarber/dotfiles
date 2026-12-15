#!/usr/bin/env zsh

# path_helper runs from /etc/zprofile, so only login shells need this. every
# login shell needs it, including ones nested inside an already fixed shell.
[[ -o login ]] || return 0

disturbed_path=($path[@])
[[ -z "$KNOWN_USER_ENV_PATH" ]] && return 0
PATH=$KNOWN_USER_ENV_PATH
for dir in $disturbed_path; do
  if [[ $path[(Ie)$dir] -eq 0 ]]; then
    path+=($dir)
  fi
done

export path
unset disturbed_path
unset dir
