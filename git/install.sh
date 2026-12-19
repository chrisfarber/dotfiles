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

# Remove the old 1Password signing program; ssh-keygen + the SSH agent handle signing now.
git config --global --unset gpg.ssh.program || true
