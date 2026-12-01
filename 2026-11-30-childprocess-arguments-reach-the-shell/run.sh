#!/bin/sh
cd "$(dirname "$0")"

# Everything below needs `gren` and `node` on PATH; devbox provides the pinned ones.
if [ -z "$IN_DEVBOX" ]; then
    exec env IN_DEVBOX=1 devbox run -q sh ./run.sh
fi

gren make Main --output=app >/dev/null || exit 1

echo '$ node app'
node app
