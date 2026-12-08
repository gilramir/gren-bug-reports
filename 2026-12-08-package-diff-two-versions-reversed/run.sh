#!/bin/sh
cd "$(dirname "$0")"

# Everything below needs `gren` on PATH; devbox provides the pinned one.
if [ -z "$IN_DEVBOX" ]; then
    exec env IN_DEVBOX=1 devbox run -q sh ./run.sh
fi

echo '$ gren package diff gren-lang/core 7.5.0 7.6.0'
gren package diff gren-lang/core 7.5.0 7.6.0 | head -12
