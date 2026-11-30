#!/bin/sh
cd "$(dirname "$0")"

devbox run -q gren make Main --output=app >/dev/null || exit 1
echo '$ node app'
devbox run -q -- sh -c 'node app; echo "exit status: $?"'
