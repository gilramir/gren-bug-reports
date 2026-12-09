# `HttpClient.send` never fails with `BadUrl`: a URL that does not parse is an `UnknownError`

**Repository:** `gren-lang/node`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.1 (and `main` at `e2f2bf0`), node 22.23.2

`./run.sh` builds `src/Main.gren` with the pinned Gren and node (devbox): it
sends a request to `"not a url"` and prints the error. `HttpClient.BadUrl` is
documented for this, and the kernel has a branch for it, but the program
prints:

```
$ node app
UnknownError problem with request: Failed to parse URL from not a url
```

The kernel's `fetch` handlers check `e.code === "ERR_INVALID_URL"`. The error
`fetch` rejects with is a `TypeError` with no `code`, `Failed to parse URL
from ...`; the `ERR_INVALID_URL` error is its `cause`. So the branch never
matches, and every unparsable URL falls through to `UnknownError`. The same
check is in both handlers (`main`'s `src/Gren/Kernel/HttpClient.js`, lines
135 and 177).

## Fix

Check the cause too:

```js
} else if (e.code === "ERR_INVALID_URL" || (e.cause && e.cause.code === "ERR_INVALID_URL")) {
```

---

- **Filed as:** [gren-lang/node#87](https://github.com/gren-lang/node/issues/87)
