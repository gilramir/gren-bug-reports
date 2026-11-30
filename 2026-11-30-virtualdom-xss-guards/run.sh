#!/bin/sh
set -e
cd "$(dirname "$0")"

devbox run -q gren make Main --optimize --output=main.js >/dev/null
echo "Open index.html in a browser and its console, then click link 2 and link 3."
