# A source file's control character reaches the parser as the JSON escape for it

**Repository:** `gren-lang/compiler`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.0, node 22

`./run.sh` builds `src/Main.gren` under `devbox`. Line 11 has a string
literal holding a raw BEL character (U+0007) between `a` and `b`; `cat -A`
shows it as `"a^Gb"`. `gren make` refuses the file, quoting a line that is
not in it:

```
11|             Stream.writeLineAsBytes (String.fromInt (String.length "a\u0007b")) env.stdout
                                                                         ^^
Here are some examples of valid Unicode escapes:
```

With a form feed (U+000C) in its place, the line quoted is `"a\fb"`, and
the error is that `\f` is not a valid escape.

The front end sends each source file to the backend inside a JSON string,
and `JSON.stringify` escapes control characters: `\u0007`, `\b`, `\f`,
`\u001f`. The backend undoes `\t`, `\r`, `\n`, `\"` and `\\` and leaves any
other escape as its characters, so the parser reads `\u0007` where the file
has one character. A JSON string may escape any character, so the same is
true of any other text a front end chooses to send escaped: with every
non-ASCII character as `\uXXXX`, which is valid JSON, a string literal
holding `é` fails the same way.
