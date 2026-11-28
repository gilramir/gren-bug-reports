# `Array.takeLast n` answers the wrong elements when `n` is longer than the array

`Array.takeLast 4 [ 1, 2, 3 ]` is `[ 3 ]` and `Array.takeLast 5 [ 1, 2, 3 ]`
is `[ 2, 3 ]`; both should be `[ 1, 2, 3 ]`, as `Array.takeFirst 5` and
`String.takeLast 5` give the whole input. The start `len - n` is
negative, and `slice` reads a negative index from the end.

    ./run.sh

prints each call, what it answers and what is expected.
