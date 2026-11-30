#!/bin/sh
cd "$(dirname "$0")"

# Everything below needs `gren` and `node` on PATH; devbox provides the pinned ones.
if [ -z "$IN_DEVBOX" ]; then
    exec env IN_DEVBOX=1 devbox run -q sh ./run.sh
fi

gren make Main --output=app >/dev/null || exit 1

# Starts the server, sends it one good request and then $1, and reports
# whether the server is still there.
try() {
    echo '$ node app &'
    node app &
    pid=$!
    sleep 1

    echo '$ curl -s http://127.0.0.1:8123/'
    curl -s http://127.0.0.1:8123/

    printf '$ printf %s | nc -w 2 127.0.0.1 8123\n' "'$1'"
    printf "$1" | nc -w 2 127.0.0.1 8123
    sleep 1

    echo '$ curl -s http://127.0.0.1:8123/'
    curl -s http://127.0.0.1:8123/ || echo "curl: exit status $?"

    wait $pid
    echo "server exit status: $?"
    echo
}

try 'GET / HTTP/1.1\r\nHost: [\r\n\r\n'
try 'GET http://[/ HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n'
