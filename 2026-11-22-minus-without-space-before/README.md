# `a-1` is parsed as `a` applied to `-1`

**Repository:** `gren-lang/compiler-common`
**Found against:** `gren` 0.6.6, `gren-lang/compiler-common` 4.2.1 (`11a4cb8`),
`gren-lang/core` 7.6.1, `gren-lang/node` 6.2.0, node 22

`./run.sh` fetches `compiler-common` at `11a4cb8` and builds and runs
`src/Main.gren` under `devbox`. Each row is an expression, the body of
`x =`, given to `Compiler.Parse.Declaration.parser`, and the tree it built:
a call as `call(f; args)`, an operator as `(left op right)`, a negation as
`neg(e)`. The last line is what `gren make` made of `a-1` with `a = 5`.

```
a - 1	(a - 1)
a -1	call(a; neg(1))
a-1	call(a; neg(1))
(a)-1	call(a; neg(1))
f a-1	call(f; a, neg(1))
gren make: a-1 = 4
```

`gren make` reads a `-` as a negation only when a space is before it and
none after (`a -1`); `a-1`, `(a)-1` and `f a-1` are subtractions to it.
`compiler-common` asks only that no space follows, so a tool built on it, a
formatter, reads `a-1` as a call and writes it back as `a -1`, which is a
different program.
