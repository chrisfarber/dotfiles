function config {
  run git config --global $1 $2
}

config gc.auto 0

# config user.email chris@chrisfarber.net
# config user.name "Chris Farber"

config core.quotepath false
config core.excludesFile "$HOME/.gitignore"

config push.default tracking
config pull.rebase true

config init.defaultBranch main

config push.autoSetupRemote true

config gpg.format ssh
config user.signingKey "~/.ssh/signing_key.pub"
config commit.gpgsign true
config tag.gpgsign true

# Signing uses plain ssh-keygen with SSH_AUTH_SOCK (see ssh/agent.sh) rather
# than 1Password's op-ssh-sign, so it also works over a forwarded agent.
if git config --global --get gpg.ssh.program >/dev/null; then
  run git config --global --unset gpg.ssh.program
fi
