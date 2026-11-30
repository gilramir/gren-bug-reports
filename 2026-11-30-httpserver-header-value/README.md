# A response header node refuses ends an `HttpServer` program

**Repository:** `gren-lang/node`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.1 (and `main` at `e2f2bf0`), node 22

`./run.sh` builds `src/Main.gren` with the pinned Gren and node (devbox), a
server that answers `/` with `hello`, `/euro` with

```gren
Response.setHeader "Content-Disposition" "attachment; filename=\"price-€.txt\""
```

and `/newline` with

```gren
Response.setHeader "X-Note" "one\ntwo"
```

node's `setHeader` refuses a value with a CR or LF in it, or a character past
U+00FF, by throwing `ERR_INVALID_CHAR`. `Response.send` is a `Cmd` that cannot
fail, so the program has no way to learn of it: the throw is uncaught, and
the whole server exits with status 1, for every client, not only the one whose
response it was. A file name a user uploaded, or any text from a request that
ends up in a header, is enough.

## Output

```
$ node app &
listening on 127.0.0.1:8123
$ curl -s http://127.0.0.1:8123/
hello
$ curl -s -i http://127.0.0.1:8123/euro
node:internal/errors:540
      throw error;
      ^

TypeError [ERR_INVALID_CHAR]: Invalid character in header content ["Content-Disposition"]
    at ServerResponse.setHeader (node:_http_outgoing:703:3)
    at /home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:3365:9
    at Array.forEach (<anonymous>)
    at Function.a2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:3364:11)
    at A2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:78:23)
    at /home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:4240:9
    at Array.map (<anonymous>)
    at Function.a2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:1630:16)
    at A2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:78:23)
    at Function.$gren_lang$node$HttpServer$Response$onEffects$ [as a3] (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:4229:12) {
  code: 'ERR_INVALID_CHAR'
}

Node.js v22.23.2
curl: exit status 52
$ curl -s http://127.0.0.1:8123/
curl: exit status 7
server exit status: 1

$ node app &
listening on 127.0.0.1:8123
$ curl -s http://127.0.0.1:8123/
hello
$ curl -s -i http://127.0.0.1:8123/newline
node:internal/errors:540
      throw error;
      ^

TypeError [ERR_INVALID_CHAR]: Invalid character in header content ["X-Note"]
    at ServerResponse.setHeader (node:_http_outgoing:703:3)
    at /home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:3365:9
    at Array.forEach (<anonymous>)
    at Function.a2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:3364:11)
    at A2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:78:23)
    at /home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:4240:9
    at Array.map (<anonymous>)
    at Function.a2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:1630:16)
    at A2 (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:78:23)
    at Function.$gren_lang$node$HttpServer$Response$onEffects$ [as a3] (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-header-value/app:4229:12) {
  code: 'ERR_INVALID_CHAR'
}

Node.js v22.23.2
curl: exit status 52
$ curl -s http://127.0.0.1:8123/
curl: exit status 7
server exit status: 1

```

(`curl` exit status 52 is "empty reply from server", 7 "failed to connect".)

## Cause

`Gren/Kernel/HttpServer.js`:

```js
var _HttpServer_setHeaders = F2(function (headers, res) {
  headers.forEach(function (h) {
    res.setHeader(h.__$key, h.__$value);
  });
  return res;
});
```

`res.setHeader` validates the value and throws, and nothing between it and
the event loop catches it.

## Fix

Since `send` cannot fail, the kernel can answer such a response itself, with a
500 and no headers and no body, and keep the server up:

```js
var _HttpServer_setHeaders = F2(function (headers, res) {
  try {
    headers.forEach(function (h) {
      res.setHeader(h.__$key, h.__$value);
    });
  } catch (e) {
    res.getHeaderNames().forEach(function (name) {
      res.removeHeader(name);
    });
    res.statusCode = 500;
    res.invalidHeaders = true;
  }
  return res;
});
```

with `_HttpServer_setBody` and `_HttpServer_setBodyAsBytes` writing nothing
when `res.invalidHeaders` is set. Patched into the built `app` by hand, both
`/euro` and `/newline` answer `HTTP/1.1 500 Internal Server Error` with
`Content-Length: 0`, and `/` still answers `hello`. Whether the program should
also be told (a `Response.send` that can fail, or a check in `setHeader`) is
an API choice.
