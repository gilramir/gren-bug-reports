#!/bin/sh
set -e
cd "$(dirname "$0")"
devbox run gren make Main --output=/dev/null
