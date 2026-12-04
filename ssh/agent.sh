# Choose the SSH agent for this shell. Linked into ~/.zshenv.d by ssh/install.sh.
#
# - Local shell with 1Password running: use 1Password's agent directly, so plain
#   ssh-keygen (git/jj commit signing) works without op-ssh-sign.
# - Otherwise, use ~/.ssh/agent.sock if it's live. ssh/rc points it at the
#   newest forwarded agent on every login, so long-lived sessions keep working
#   across reconnects. This includes shells that don't look like SSH logins at
#   all, such as terminals started by herdr's remote core.

_op_sock="$HOME/Library/Group Containers/2BUA8C4S2C.com.1password/t/agent.sock"
_stable_sock="$HOME/.ssh/agent.sock"

if [[ -z $SSH_CONNECTION && -S $_op_sock ]]; then
  export SSH_AUTH_SOCK=$_op_sock
elif [[ -S $_stable_sock ]]; then
  export SSH_AUTH_SOCK=$_stable_sock
fi

unset _op_sock _stable_sock
