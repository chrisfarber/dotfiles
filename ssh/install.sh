directory_with_mode ".ssh" 700
directory_with_mode ".ssh/config.d" 700
directory_with_mode ".ssh/cm" 700

symlink "config" ".ssh/config.d/99-dotfiles.conf"
ssh_config_prepend "Include ~/.ssh/config.d/*"

unsymlink ".ssh/signing_key.pub"
