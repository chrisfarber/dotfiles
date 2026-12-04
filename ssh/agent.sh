# Choose the SSH agent for this shell. Linked into ~/.zshenv.d by ssh/install.sh.
#
# - Logged in over SSH: use the forwarded agent, through a
#   stable symlink so long-lived zellij sessions keep working across reconnects.
# - Local shell with 1Password running: use 1Password's agent directly, so plain
#   ssh-keygen (git/jj commit signing) works without op-ssh-sign.

if [[ -n $SSH_CONNECTION ]]; then
  _stable_sock="$HOME/.ssh/agent.sock"
  if [[ -S $SSH_AUTH_SOCK && $SSH_AUTH_SOCK != $_stable_sock ]]; then
    ln -sfn "$SSH_AUTH_SOCK" "$_stable_sock"
  fi
  [[ -S $_stable_sock ]] && export SSH_AUTH_SOCK=$_stable_sock
  unset _stable_sock
else
  _op_sock="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
  [[ -S $_op_sock ]] && export SSH_AUTH_SOCK=$_op_sock
  unset _op_sock
fi
