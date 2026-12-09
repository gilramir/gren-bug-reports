# `gren package diff PACKAGE OLD NEW` reports the change backwards

**Repository:** `gren-lang/compiler`
**Found against:** `gren` 0.6.6 (and `main` at `b56c665`)

`./run.sh` diffs, from an empty application, two published versions of `gren-lang/core`. 7.6.0 is a minor
release that added the Ed25519 and PBKDF2 functions to `Crypto`, and
`toHexString` to `Bytes`. `gren package diff gren-lang/core 7.5.0 7.6.0`
calls the change MAJOR and lists everything 7.6.0 added as **removed**:

```
$ gren package diff gren-lang/core 7.5.0 7.6.0
This is a MAJOR change.

---- Bytes - MAJOR ----

    Removed:
        toHexString : { padding : Basics.Bool } -> Bytes.Bytes -> String.String


---- Crypto - MAJOR ----

    Removed:
        type Ed25519Key
```

Swapping the versions (`7.6.0 7.5.0`) gives the right answer: MINOR, with
those names added. A package author checking what a release changed gets a
wrong answer, and gets it in the direction that looks alarming.

`gren package diff VERSION`, which compares the project being worked on with
a published version, is right. Only the two-version form is reversed.

## Cause

The backend's `Package.Diff.run` (`terminal/Package/Diff.hs`) takes its first
package as the current one and its second as the published one:
`Flags _ _ currentPackage publishedPackage`, with the docs generated as
`newDocs` from the first and `oldDocs` from the second. The local form
(`src/Terminal/PackageDiff.gren`) sends the project being worked on first, as
it should. `runGlobal` sends the lower version first and the upper version
second (lines 306–307):

```gren
(installHiddenProject config projectPath packageName lowerVersion)
(installHiddenProject config projectPath packageName upperVersion)
```

## Fix

In `runGlobal`, make the upper version the first package and the lower
version the second, by swapping those two lines or the two record fields.

---

- **Filed as:** [gren-lang/compiler#405](https://github.com/gren-lang/compiler/issues/405)
