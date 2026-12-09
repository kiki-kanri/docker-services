#!/usr/bin/env bash

set -euo pipefail
shopt -s inherit_errexit

DRAGONFLY_MAIN_PASSWORD=''

if [ -r /run/secrets/DRAGONFLY_MAIN_PASSWORD ]; then
    DRAGONFLY_MAIN_PASSWORD="$(</run/secrets/DRAGONFLY_MAIN_PASSWORD)"
    DRAGONFLY_MAIN_PASSWORD="${DRAGONFLY_MAIN_PASSWORD#"${DRAGONFLY_MAIN_PASSWORD%%[![:space:]]*}"}"
    DRAGONFLY_MAIN_PASSWORD="${DRAGONFLY_MAIN_PASSWORD%"${DRAGONFLY_MAIN_PASSWORD##*[![:space:]]}"}"

    if [ -z "${DRAGONFLY_MAIN_PASSWORD}" ]; then
        echo 'Warning: "DRAGONFLY_MAIN_PASSWORD" is empty; starting without a password' >&2
    fi
else
    echo 'Warning: "/run/secrets/DRAGONFLY_MAIN_PASSWORD" does not exist or is not readable; starting without a password' >&2
fi

if [ -n "${DRAGONFLY_MAIN_PASSWORD}" ]; then
    if [ "${#DRAGONFLY_MAIN_PASSWORD}" -ge 96 ]; then
        exec dragonfly --logtostderr --requirepass "${DRAGONFLY_MAIN_PASSWORD}" "$@"
    else
        echo 'Error: "DRAGONFLY_MAIN_PASSWORD" length must be at least 96 characters' >&2
        exit 1
    fi
else
    exec dragonfly --logtostderr "$@"
fi
