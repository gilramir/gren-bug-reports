#!/bin/sh
set -e
cd "$(dirname "$0")"

# compiler-common at its latest release, 4.2.1, the commit this
# was checked against.
COMMIT=11a4cb8
if [ ! -d compiler-common ]; then
    mkdir compiler-common
    curl -sL "https://github.com/gren-lang/compiler-common/archive/$COMMIT.tar.gz" \
        | tar -xz --strip-components=1 -C compiler-common
fi

devbox run gren run Main
