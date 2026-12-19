# `--sourcemaps` encodes every non-ASCII character of the sources twice

**Repository:** `gren-lang/compiler`
**Found against:** `gren` 0.6.6 (and `main` at `d225285`)

`./run.sh` builds a one-line browser program whose string literal is
`"café"` with `--sourcemaps`, then prints that line from the file and from
the source map's `sourcesContent`:

```
$ gren make Main --sourcemaps --output=out.js
in the file:         Html.text "café"
in the map:          Html.text "cafÃ©"
```

A debugger shows the map's text as the source, so every non-ASCII character
of every module is shown as two or more wrong ones: `é` as `Ã©`, an emoji
as four.

## Why

`gatherSources` in `terminal/Make.hs` turns each module's bytes into a
`String` with `Data.ByteString.Char8.unpack`, one `Char` a byte, and
`Json.Encode.chars` writes that `String` back out as UTF-8. So each byte of
a multi-byte character becomes a character of its own, encoded again.

Decoding the bytes as UTF-8 instead of unpacking them fixes it.
