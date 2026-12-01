# `ChildProcess.run` and `spawn` hand their arguments to the shell unquoted

**Repository:** `gren-lang/node`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.1 (and `main` at `e2f2bf0`), node 22

`ChildProcess.run` and `ChildProcess.spawn` take the program's arguments as an
`Array String`, which reads as an argument vector. But `defaultRunOptions` and
`defaultSpawnOptions` set `shell = DefaultShell`, and under a shell the kernel
joins the program and the arguments with spaces and nothing else, so the shell
reads each argument as shell syntax. An argument that comes from outside the
program (a file name, a form field, a line of input) can run commands:

```gren
ChildProcess.run permission "echo" [ "x; echo ran" ] ChildProcess.defaultRunOptions
```

runs `echo x` and then `echo ran`.

`./run.sh` builds `src/Main.gren` with the pinned Gren and node (devbox). The
program runs `echo` with one argument four times, with the default options:
`run` and `spawn`, each with the argument `x; echo ran` and with `$(echo ran)`.
`echo` should print each argument back as it is.

## Output

```
$ node app
ChildProcess.run perm "echo" [ "x; echo ran" ] ChildProcess.defaultRunOptions
  expected stdout: "x; echo ran\n"
  stdout: "x\nran\n"
ChildProcess.run perm "echo" [ "$(echo ran)" ] ChildProcess.defaultRunOptions
  expected stdout: "$(echo ran)\n"
  stdout: "ran\n"
ChildProcess.spawn perm "echo" [ "x; echo ran" ] (ChildProcess.defaultSpawnOptions (Integrated ..) ..)
  expected output: x; echo ran
  output (the child writes it):
x
ran
  exit code 0
ChildProcess.spawn perm "echo" [ "$(echo ran)" ] (ChildProcess.defaultSpawnOptions (Integrated ..) ..)
  expected output: $(echo ran)
  output (the child writes it):
ran
  exit code 0
```

In every row the shell ran the second command (`echo ran`) instead of passing
the text on.

## Cause

`Gren/Kernel/ChildProcess.js`, in `_ChildProcess_run` and in
`_ChildProcess_getSubProc`, when the shell option is set:

```js
childProcess.execFile(
  [options.__$program].concat(options.__$arguments).join(" "),
  cmdOptions,
  cmdCallback,
);
```

```js
childProcess.spawn(
  [options.__$program].concat(options.__$arguments).join(" "),
  spawnOpts,
);
```

node then runs `/bin/sh -c "<that string>"` (`cmd.exe /d /s /c` on Windows).
`DefaultShell` is what both default option records choose.

This join came in with the fix for #33 (node 24's `DEP0190` warning, "Passing
args to a child process with shell option true can lead to security
vulnerabilities, as the arguments are not escaped, only concatenated"). That
change stopped node from doing the concatenation and does it in the kernel
instead, so the warning is gone but the arguments are still concatenated
unescaped. #33 also suggested making `NoShell` the default.

## Fix

1. Default to `NoShell` in `defaultRunOptions` and `defaultSpawnOptions`, so
   the arguments are an argument vector unless the program asks for a shell.
   (Since 6.2.0, `NoShell` passes arguments correctly; before that it did not,
   #69.)
2. Under a shell, quote each argument for the shell that reads it, and leave
   the program as given (it may be shell syntax on purpose). The shell is
   `/bin/sh` for `DefaultShell` (`ComSpec`, else `cmd.exe`, on Windows), or the
   one `CustomShell` names, told apart by its file name:

```js
function _ChildProcess_commandLine(program, args, shell) {
  var name =
    shell === true
      ? process.platform === "win32"
        ? process.env.comspec || "cmd.exe"
        : "/bin/sh"
      : String(shell);
  var base = name.split(/[\\/]/).pop().toLowerCase().replace(/\.exe$/, "");
  var quote =
    base === "cmd"
      ? _ChildProcess_cmdQuoted
      : base === "powershell" || base === "pwsh"
        ? _ChildProcess_powershellQuoted
        : _ChildProcess_posixQuoted;
  return [program].concat(args.map(quote)).join(" ");
}

// sh, bash, zsh, dash and fish read this alike: runs in single quotes, with
// `'` and `\` escaped between them (fish reads `\'` and `\\` inside single
// quotes as escapes, so `\` cannot stay inside them).
function _ChildProcess_posixQuoted(arg) {
  if (arg === "") return "''";
  return arg
    .split(/(['\\])/)
    .map(function (part) {
      return part === "'" || part === "\\"
        ? "\\" + part
        : part === ""
          ? ""
          : "'" + part + "'";
    })
    .join("");
}

// PowerShell's single quotes, in which only `'` is special, doubled.
function _ChildProcess_powershellQuoted(arg) {
  return "'" + arg.replace(/'/g, "''") + "'";
}

// cmd.exe, as cross-spawn escapes an argument: the C runtime's quoting
// (backslashes before a quote doubled, the quote escaped, trailing
// backslashes doubled), the whole in double quotes, then every character
// cmd reads put behind a caret.
function _ChildProcess_cmdQuoted(arg) {
  var crt = arg.replace(/(\\*)"/g, '$1$1\\"').replace(/(\\*)$/, "$1$1");
  return ('"' + crt + '"').replace(/([()\][%!^"`<>&|;, *?])/g, "^$1");
}
```

and in both places:

```js
_ChildProcess_commandLine(options.__$program, options.__$arguments, cmdOptions.shell)
```

(`spawnOpts.shell` in `_ChildProcess_getSubProc`).

With step 2 patched by hand into the built `app` (the options left at
`DefaultShell`), the same program prints each argument back as given:

```
ChildProcess.run perm "echo" [ "x; echo ran" ] ChildProcess.defaultRunOptions
  expected stdout: "x; echo ran\n"
  stdout: "x; echo ran\n"
ChildProcess.run perm "echo" [ "$(echo ran)" ] ChildProcess.defaultRunOptions
  expected stdout: "$(echo ran)\n"
  stdout: "$(echo ran)\n"
ChildProcess.spawn perm "echo" [ "x; echo ran" ] (ChildProcess.defaultSpawnOptions (Integrated ..) ..)
  expected output: x; echo ran
  output (the child writes it):
x; echo ran
  exit code 0
ChildProcess.spawn perm "echo" [ "$(echo ran)" ] (ChildProcess.defaultSpawnOptions (Integrated ..) ..)
  expected output: $(echo ran)
  output (the child writes it):
$(echo ran)
  exit code 0
```

The POSIX quoting was also checked by running `printf '%s\n' <quoted>` under
sh, bash, zsh, dash and fish 4.9.3 for twelve arguments (among them `it's`,
`a\b`, `a\'b`, `` `id` ``, `\`, `''`, the empty string, `*` and one with a
newline); each shell printed every argument back as given. The cmd.exe and
PowerShell forms were not run here.
