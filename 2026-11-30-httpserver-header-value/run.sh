#!/bin/sh
cd "$(dirname "$0")"

# Everything below needs `gren` and `node` on PATH; devbox provides the pinned ones.
if [ -z "$IN_DEVBOX" ]; then
    exec env IN_DEVBOX=1 devbox run -q sh ./run.sh
fi

gren make Main --output=app >/dev/null || exit 1

# Starts the server, asks it for / and then for $1, and reports whether the
# server is still there.
try() {
    echo '$ node app &'
    node app &
    pid=$!
    sleep 1

    echo '$ curl -s http://127.0.0.1:8123/'
    curl -s http://127.0.0.1:8123/

    echo "\$ curl -s -i http://127.0.0.1:8123$1"
    curl -s -i "http://127.0.0.1:8123$1" || echo "curl: exit status $?"
    sleep 1

    echo '$ curl -s http://127.0.0.1:8123/'
    curl -s http://127.0.0.1:8123/ || echo "curl: exit status $?"

    wait $pid
    echo "server exit status: $?"
    echo
}

try /euro
try /newline
