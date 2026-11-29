# `Array.takeLast n` and `Array.dropLast n` answer the wrong elements when `n` is longer than the array

`Array.takeLast 4 [ 1, 2, 3 ]` is `[ 3 ]` and `Array.takeLast 5 [ 1, 2, 3 ]`
is `[ 2, 3 ]`; both should be `[ 1, 2, 3 ]`, as `Array.takeFirst 5` and
`String.takeLast 5` give the whole input. `Array.dropLast 4` and `5` keep
`[ 1, 2 ]` and `[ 1 ]` where `dropFirst 5` keeps nothing. The start `len - n` is
negative, and `slice` reads a negative index from the end.

The same reading turns up for a negative count: `Array.takeFirst -1 [ 1, 2, 3 ]`
is `[ 1, 2 ]` and `Array.dropFirst -1` is `[ 3 ]`, where `Array.takeLast -1`
and `String.takeFirst -1` take nothing and `Array.dropLast -1` and
`String.dropFirst -1` drop nothing.

    ./run.sh

prints each call, what it answers and what is expected.
