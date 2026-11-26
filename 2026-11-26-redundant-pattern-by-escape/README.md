# A string or character pattern spelled with another escape is not redundant

**Repository:** `gren-lang/compiler`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.0, node 22

`./run.sh` builds and runs `src/Main.gren` under `devbox`. Its two `when`s
each have a second branch whose pattern is the first's text written with
another escape:

| `when` | first pattern | second pattern | same text |
|---|---|---|---|
| on a `String` | `"A"` | `"\u{0041}"` | yes, `A` |
| on a `Char` | `'\u{0027}'` | `'\''` | yes, `'` |

Neither second branch can ever be taken, and `gren make` should refuse
each with REDUNDANT PATTERN, as it does when `"A"` is written twice. It
builds the program, which prints:

```
the letter / a quote
```

With the second pattern changed to `"A"`, `gren make` refuses it:

```
-- REDUNDANT PATTERN --------------------------------------------- src/Main.gren

The 2nd pattern is redundant:
```

`Nitpick.PatternMatches` keeps a `Chr` or a `Str` literal as the source's
spelling (`Gren.String`, escapes included, with a `\u{...}` written as
`\uXXXX`) and compares the spellings, so two spellings of one text are two
literals. Comparing them decoded, with the escapes resolved, makes the
second of each redundant; the spelling can stay for the message.
