# `Crypto.verifyWithRsaPss` with a salt length the key cannot take ends the program

**Repository:** `gren-lang/core`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1 (and `main` at `3fe20b3`), `gren-lang/node` 6.2.1, node 22

`verifyWithRsaPss` is documented to succeed when the signature is valid "and
fail otherwise", with the error type `{}`. When Web Crypto refuses to do the
verification at all, rather than answering `false`, the program ends with an
unhandled promise rejection instead of the task failing.

`./run.sh` builds and runs `src/Main.gren` with the pinned Gren and node
(devbox). It makes a 2048-bit RSA-PSS key with SHA-256, signs `hello` with
salt 32, and verifies the signature three times: with salt 32, 20 and 100000.
The third should print `does not verify`, and then `done`.

## Output

```
$ node app
signed with salt 32, verifyWithRsaPss with salt 32: verifies
signed with salt 32, verifyWithRsaPss with salt 20: does not verify
node:internal/process/promises:392
      new UnhandledPromiseRejection(reason);
      ^

UnhandledPromiseRejection: This error originated either by throwing inside of an async function without a catch block, or by rejecting a promise which was not handled with .catch(). The promise rejected with the reason "There was an unforseen error that occured when attempting to verify with the RSA-PSS algorithm. This shouldn't happen! Please file a ticket in the `gren-lang/core` Github repo (https://github.com/gren-lang/core)".
    at throwUnhandledRejectionsMode (node:internal/process/promises:392:7)
    at processPromiseRejections (node:internal/process/promises:475:17)
    at process.processTicksAndRejections (node:internal/process/task_queues:104:32) {
  code: 'ERR_UNHANDLED_REJECTION'
}

Node.js v22.23.2
exit status: 0
```

The program stops at the third verification; `done` is never printed. (That
it exits 0 after the crash is
[gren-lang/compiler#385](https://github.com/gren-lang/compiler/issues/385).)

Which salt lengths make Web Crypto reject, measured with node 22's
`crypto.subtle.verify` directly on such a key and signature: 20 and 222
answer `false`; 223 and 100000 reject with `OperationError`; -1 rejects with a
`TypeError` (`saltLength` is outside 0 to 4294967295). `signWithRsaPss` already
refuses a salt longer than the hash with `RsaPssSigningErrorInvalidSalt`;
`verifyWithRsaPss` passes the salt through unchecked.

## Cause

`Gren/Kernel/Crypto.js`, the rejection handler of `_Crypto_verifyWithRsaPss`:

```js
_Crypto_impl.subtle.verify(algorithm, key, signature, bytes).then(
  function (res) { ... },
  function (err) {
    throw "There was an unforseen error that occured when attempting to verify with the RSA-PSS algorithm. ...";
  },
);
```

A `throw` in a `.then` handler rejects the promise `.then` returns, which
nothing handles, so node ends the process. The other four verify functions
(`RsaSsaPkcs1V1_5`, `Ecdsa`, `Ed25519`, `Hmac`) have the same handler; only
RSA-PSS was run here.

## Fix

A verification Web Crypto refuses is a signature that does not verify, so the
handler can fail the task the way a `false` result does:

```js
  function (err) {
    return callback(__Scheduler_fail());
  },
```

Patched into the built `app` by hand, the program prints
`signed with salt 32, verifyWithRsaPss with salt 100000: does not verify` and
then `done`.
