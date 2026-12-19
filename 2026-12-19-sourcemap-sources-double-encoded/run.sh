#!/bin/sh
cd "$(dirname "$0")"

# Everything below needs `gren` on PATH; devbox provides the pinned one.
if [ -z "$IN_DEVBOX" ]; then
    exec env IN_DEVBOX=1 devbox run -q sh ./run.sh
fi

echo '$ gren make Main --sourcemaps --output=out.js'
gren make Main --sourcemaps --output=out.js > /dev/null
node show.js out.js
