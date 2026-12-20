# The backend does not decode `\u`, `\b`, `\f` or `\/` escapes in the JSON source text it is sent

**Repository:** `gren-lang/compiler`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.0, node 22

## What happens

The visible symptom with `gren make` is that a control character in a
string literal does not compile.

`src/Main.gren` has a string literal with a control character in it: the
BEL character (U+0007), typed directly between `a` and `b`. It is one
character in the file. `cat -A src/Main.gren` shows it as `^G`:

```
"a^Gb"
```

`gren make` refuses the file, and quotes the line with six characters where
the file has one:

```
11|             Stream.writeLineAsBytes (String.fromInt (String.length "a\u0007b")) env.stdout
                                                                         ^^
Here are some examples of valid Unicode escapes:
```

With a form feed (U+000C) instead of the BEL, the line is quoted as
`"a\fb"`, and the error says `\f` is not a valid escape.

## To reproduce

```
./run.sh
```

## What I expected

The compiler to read the string as the three characters the file holds,
`a`, BEL and `b`, as it reads any other character between the quotes.

## Why it happens

The compiler is two programs. The front end reads each source file and
sends its text to the backend inside a JSON string. `JSON.stringify` writes
a control character as an escape: BEL becomes `\u0007`, form feed `\f`.

The backend turns only some escapes back into characters: `\t`, `\r`, `\n`,
`\"` and `\\`. Any other escape, such as `\u0007` or `\f`, is left as it is,
so the parser sees the escape's characters instead of the one character the
file had.

The same happens to any text sent with more escapes than `JSON.stringify`
uses. A string literal holding `é`, sent as `é` (which is valid JSON),
is refused the same way.
