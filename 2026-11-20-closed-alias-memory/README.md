# `gren make`'s memory grows with every signature that mentions a large record alias

`./run.sh` expects `gren` 0.6.6 on the path and GNU `time` at
`/usr/bin/time`. For N of 50, 100, 200 and 400 it writes `src/Main.gren`
with `generate.py` and builds it from an empty `.gren` cache:

- **model:** `Model` is a record alias three aliases deep (10 `Mid` fields,
  each 10 `Inner` fields, each 20 `Int`s, and a `count`), and N functions
  `stepK : Model -> Model`, each `{ m | count = m.count + K }`.
- **plain:** the same N functions over `Int`.

`GREN_BIN=/path/to/gren ./run.sh` runs the same with another compiler
binary.

Peak memory, GNU `time`'s maximum resident set, on Linux x86-64:

| signatures | `Model -> Model` | `Int -> Int` |
|---|---|---|
| 50 | 273 MB | 92 MB |
| 100 | 414 MB | 101 MB |
| 200 | 787 MB | 100 MB |
| 400 | 1,531 MB | 96 MB |

The solver builds the alias's whole expansion again at each mention
(`Type.Solve.typeToVar` on the `AliasN` that `Type.Instantiate.fromSrcType`
makes), and none of the copies is freed before the module is solved.
