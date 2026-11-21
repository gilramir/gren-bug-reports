#!/bin/sh
# Peak memory of `gren make` on one module as the number of signatures that
# mention a large closed record alias grows, and the same signatures over Int
# as a control. Expects `gren` on PATH and GNU time at /usr/bin/time.
# GREN_BIN, as the gren command reads it, runs another compiler binary.
set -e
cd "$(dirname "$0")"
for kind in model plain; do
    for n in 50 100 200 400; do
        ./generate.py $n $kind
        rm -rf .gren
        /usr/bin/time -f "$kind, $n signatures: %M KB peak, %e s" gren make Main --output=/dev/null > /dev/null
    done
done
