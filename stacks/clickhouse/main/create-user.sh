#!/usr/bin/env bash

# Usage: stacks/clickhouse/main/create-user.sh NAME
# Creates the user NAME and the database of the same name, with all privileges on that database only, then prints the
# generated password once; it is not stored anywhere else. Fails if either already exists.

set -euo pipefail
shopt -s inherit_errexit

SCRIPT_DIR="$(cd -P -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/../../.."

# Functions
run_clickhouse_client() {
    # Runs as the admin user (CLICKHOUSE_USER); clickhouse-client reads its password from CLICKHOUSE_PASSWORD, keeping it
    # out of argv.
    docker compose exec -T clickhouse-main sh -c \
        'CLICKHOUSE_PASSWORD="$(cat /run/secrets/CLICKHOUSE_MAIN_PASSWORD)" exec clickhouse-client --multiquery'
}

# Run
if [[ $# -ne 1 || ! "$1" =~ ^[a-z0-9]+(-[a-z0-9]+)*$ ]]; then
    echo "Usage: $0 NAME (lowercase letters, digits and single hyphens)" >&2
    exit 1
fi

NAME="$1"
# A fixed-size read: `tr </dev/urandom | head` fails under pipefail once head closes the pipe.
PASSWORD="$(head -c 30 /dev/urandom | base64 | tr -d '+/=')"

# Queries go through stdin, keeping the password out of argv; ClickHouse masks it in its logs.
exists="$(
    run_clickhouse_client <<EOF
SELECT (SELECT count() FROM system.users WHERE name = '${NAME}') + (SELECT count() FROM system.databases WHERE name = '${NAME}');
EOF
)"

if [[ "${exists}" != '0' ]]; then
    echo "Error: user or database \"${NAME}\" already exists" >&2
    exit 1
fi

run_clickhouse_client <<EOF
CREATE DATABASE \`${NAME}\`;
CREATE USER \`${NAME}\` IDENTIFIED BY '${PASSWORD}' DEFAULT DATABASE \`${NAME}\`;
GRANT ALL ON \`${NAME}\`.* TO \`${NAME}\`;
EOF

echo "Database: ${NAME}"
echo "Username: ${NAME}"
echo "Password: ${PASSWORD}"
