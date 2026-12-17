#!/usr/bin/env bash

# Usage: stacks/registry/create-user.sh NAME
# Adds the user NAME to auth/htpasswd, then prints the generated password once; only its bcrypt hash is stored. Fails if
# the user already exists. The registry rereads htpasswd when its mtime changes, so no restart is needed.

set -euo pipefail
shopt -s inherit_errexit

SCRIPT_DIR="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}"

# Constants/Variables
readonly HTPASSWD_IMAGE='httpd:2.4-alpine'
readonly HTPASSWD_PATH='./auth/htpasswd'

# Run
if [[ $# -ne 1 || ! "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "Usage: $0 NAME (lowercase letters, digits and single hyphens)" >&2
    exit 1
fi

NAME="$1"
if [[ -f "${HTPASSWD_PATH}" ]] && grep -q "^${NAME}:" "${HTPASSWD_PATH}"; then
    echo "Error: user \"${NAME}\" already exists" >&2
    exit 1
fi

# A fixed-size read: `tr </dev/urandom | head` fails under pipefail once head closes the pipe.
PASSWORD="$(head -c 30 /dev/urandom | base64 | tr -d '+/=')"
# -i reads the password from stdin, keeping it out of argv. The registry accepts only bcrypt (-B) entries.
entry="$(printf '%s' "${PASSWORD}" | docker run --rm -i "${HTPASSWD_IMAGE}" htpasswd -niB "${NAME}")"

umask 077
mkdir -p "$(dirname -- "${HTPASSWD_PATH}")"
printf '%s\n' "${entry}" >>"${HTPASSWD_PATH}"

echo "Username: ${NAME}"
echo "Password: ${PASSWORD}"
