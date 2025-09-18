# SSH Deploy Key Setup Script

## Purpose
This shell script automates the creation and configuration of an SSH deploy key for connecting to a Git repository host (e.g., GitHub, GitLab, Bitbucket). It is designed for automation environments, such as CI/CD servers or Docker containers.

Key features:
- Generates a new SSH key pair (overwriting existing keys if present).
- Configures the SSH `config` file for the specified Git host.
- Secures key and `.ssh` directory permissions.
- Prints both public and private keys for copy/paste or backup.
- Tests the SSH connection to the Git host and allows interactive retries until successful.

---

## External Dependencies
- **ssh-keygen** (for key generation)
- **ssh** (for testing connection)
- **sed** (for editing SSH config)
- Standard shell utilities: `mkdir`, `chmod`, `cat`, `read`, `echo`
- Access to the Git host for connection testing

---

## Environment Variables / Configurable Arguments
The script can be customized via environment variables. Defaults are used if variables are not set.

| Variable      | Default                     | Description |
|---------------|-----------------------------|-------------|
| `KEY_NAME`    | `deploy_key`               | Name of the SSH key file to generate in `.ssh` |
| `GIT_HOST`    | `github.com`               | Hostname of the Git provider |
| `USER_NAME`   | `git`                      | Username for SSH (usually `git`) |
| `SSH_DIR`     | `$HOME/.ssh`               | Directory to store SSH keys; defaults to user’s home `.ssh` |
| `SSH_CONFIG`  | `$SSH_DIR/config`          | Path to the SSH config file |

The script also automatically determines the home directory with a safe fallback:
```sh
HOME_DIR="${HOME:-$(getent passwd $(id -u) | cut -d: -f6)}"
