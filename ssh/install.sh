directory_with_mode ".ssh" 700
directory_with_mode ".ssh/config.d" 700
directory_with_mode ".ssh/cm" 700

symlink "config" ".ssh/config.d/99-dotfiles.conf"
ssh_config_prepend "Include ~/.ssh/config.d/*"

# Keep ~/.ssh/agent.sock pointing at the newest forwarded agent (see rc), and
# point SSH_AUTH_SOCK at 1Password locally or at that stable socket otherwise.
symlink "rc" ".ssh/rc"
zsh_env 05 "agent.sh"

symlink "chris_2026.pub" ".ssh/signing_key.pub"
authorize_ssh_key "chris_2026.pub"

deauthorize_ssh_key "chris_2022.pub"
