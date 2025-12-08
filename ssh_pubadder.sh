#!/bin/sh
set -e

# === Configurable variables ===
KEY_NAME="${KEY_NAME:-deploy_key}"                         # base name for the public key file (without .pub)
HOME_DIR="${HOME:-$(getent passwd $(id -u) | cut -d: -f6)}" # safe fallback for home dir
SSH_DIR="${SSH_DIR:-$HOME_DIR/.ssh}"
PUB_PATH_FILE="${SSH_DIR}/${KEY_NAME}.pub"                 # default public key file path
AUTHORIZED_KEYS="${SSH_DIR}/authorized_keys"

# === Ensure .ssh directory exists with secure perms ===
mkdir -p "${SSH_DIR}"
chmod 700 "${SSH_DIR}"

# === Obtain public key content ===
# Priority: PUBLIC_KEY env var -> file at $SSH_DIR/$KEY_NAME.pub
if [ -n "${PUBLIC_KEY:-}" ]; then
    echo "📥 Using public key from PUBLIC_KEY environment variable"
    # Normalize single-line key (preserve newlines if any)
    PUB_CONTENT="$(printf '%s\n' "${PUBLIC_KEY}" | sed '/^[[:space:]]*$/d')"
elif [ -f "${PUB_PATH_FILE}" ]; then
    echo "📥 Reading public key from file: ${PUB_PATH_FILE}"
    PUB_CONTENT="$(cat "${PUB_PATH_FILE}")"
else
    echo "❌ No public key provided. Set PUBLIC_KEY or place ${KEY_NAME}.pub in ${SSH_DIR}." >&2
    exit 2
fi

# Validate that PUB_CONTENT looks like an SSH public key (basic check)
case "${PUB_CONTENT}" in
    ssh-*|ecdsa-*|ed25519-*)
        ;;
    *)
        echo "❌ The provided content does not look like a valid SSH public key." >&2
        exit 3
        ;;
esac

# === Ensure authorized_keys exists and has secure perms ===
touch "${AUTHORIZED_KEYS}"
chmod 600 "${AUTHORIZED_KEYS}"

# === Append public key if not already present ===
# Use exact-line match to avoid duplicates
if ! grep -Fxq "${PUB_CONTENT}" "${AUTHORIZED_KEYS}"; then
    printf '%s\n' "${PUB_CONTENT}" >> "${AUTHORIZED_KEYS}"
    echo "✅ Public key added to ${AUTHORIZED_KEYS}"
else
    echo "ℹ️ Public key already present in ${AUTHORIZED_KEYS}"
fi

# === Final summary (no private key output) ===
echo
echo "=== Summary ==="
echo "Public key source: ${PUBLIC_KEY:+environment variable}${PUBLIC_KEY:+ }${PUBLIC_KEY:+ }${PUBLIC_KEY:+ }${PUBLIC_KEY:+ }${PUBLIC_KEY:+ }$( [ -f "${PUB_PATH_FILE}" ] && printf 'file:'${PUB_PATH_FILE} )"
echo "Authorized keys: ${AUTHORIZED_KEYS}"
echo
echo "=== Public key (for verification) ==="
printf '%s\n' "${PUB_CONTENT}"

# # Override the SSH directory (useful in containers or CI)
# docker run --rm \
#   -e PUBLIC_KEY="ssh-ed25519 AAAA... user@example.com" \
#   -e SSH_DIR=/tmp/custom_ssh \
#   -e KEY_NAME=ci_key \
#   your-image-name \
#   /path/to/ssh_pubadder.sh

# # Usage: Local Shell Examples
# # Use PUBLIC_KEY from environment
# PUBLIC_KEY="ssh-ed25519 AAAA... user@example.com" KEY_NAME=deploy_key ./ssh_pubadder.sh

# # Place a file at ~/.ssh/deploy_key.pub and run
# KEY_NAME=deploy_key ./ssh_pubadder.sh

# # Use a custom .ssh directory
# SSH_DIR=/srv/keys PUBLIC_KEY="ssh-ed25519 AAAA... user@example.com" ./ssh_pubadder.sh

# # Usage: Provide the public key directly (Docker-friendly)
# docker run --rm \
#   -e PUBLIC_KEY="ssh-ed25519 AAAA... user@example.com" \
#   -e KEY_NAME=deploy_key \
#   your-image-name \
#   /path/to/ssh_pubadder.sh

# # Use a public key file placed in the user's .ssh directory
# # (script will read $SSH_DIR/$KEY_NAME.pub)
# docker run --rm \
#   -v /host/path/to/ssh:/root/.ssh:ro \
#   -e KEY_NAME=my_key \
#   your-image-name \
#   /path/to/ssh_pubadder.sh
