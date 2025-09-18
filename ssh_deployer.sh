#!/bin/sh
set -e

# === Configurable variables ===
KEY_NAME="${KEY_NAME:-deploy_key}"        # SSH key file name
GIT_HOST="${GIT_HOST:-github.com}"        # Git host
USER_NAME="${USER_NAME:-git}"             # SSH username (default: git)

# Safe home directory fallback
HOME_DIR="${HOME:-$(getent passwd $(id -u) | cut -d: -f6)}"

# Allow overriding .ssh dir + config
SSH_DIR="${SSH_DIR:-$HOME_DIR/.ssh}"
SSH_CONFIG="${SSH_CONFIG:-$SSH_DIR/config}"
KEY_PATH="${SSH_DIR}/${KEY_NAME}"

# === Ensure .ssh directory exists ===
mkdir -p "${SSH_DIR}"
chmod 700 "${SSH_DIR}"

# === Always overwrite the key ===
echo "🔑 Generating new SSH key: ${KEY_PATH}"
ssh-keygen -t ed25519 -C "deploy-key" -f "${KEY_PATH}" -N ""

# === Overwrite SSH config for this host ===
# Remove old entries for the same host
sed -i.bak "/Host ${GIT_HOST}/,/^$/d" "${SSH_CONFIG}" 2>/dev/null || true

cat >> "${SSH_CONFIG}" <<EOF

Host ${GIT_HOST}
  HostName ${GIT_HOST}
  User ${USER_NAME}
  IdentityFile ${KEY_PATH}
  StrictHostKeyChecking accept-new
EOF

# === Secure permissions ===
chmod 600 "${KEY_PATH}"
chmod 700 "${SSH_DIR}"

# === Print keys ===
echo "✅ Deploy key setup complete."
echo "=== Public key (add to Git provider) ==="
cat "${KEY_PATH}.pub"
echo
echo "=== Private key (keep safe!) ==="
cat "${KEY_PATH}"
echo

# === Test SSH connection loop ===
echo "🔌 Testing SSH connection to ${USER_NAME}@${GIT_HOST} ..."
while true; do
    if ssh -o BatchMode=yes -T "${USER_NAME}@${GIT_HOST}" 2>&1 | grep -q "successfully authenticated"; then
        echo "✅ SSH connection successful!"
        exit 0
    else
        echo "❌ SSH connection failed. Please ensure the public key is added to ${GIT_HOST}."
        echo "Press any key to retry..."
        read -r _
    fi
done
