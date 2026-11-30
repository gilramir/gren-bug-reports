# One request with a bad `Host` header ends an `HttpServer` program

**Repository:** `gren-lang/node`
**Found against:** `gren` 0.6.6, `gren-lang/core` 7.6.1, `gren-lang/node` 6.2.1 (and `main` at `e2f2bf0`), node 22

`./run.sh` builds `src/Main.gren` with the pinned Gren and node (devbox), a
server that answers every request with `hello`. It starts the server twice.
Each time it sends one ordinary request, then one request whose `Host` header
(`Host: [`) or request target (`GET http://[/`) is not a URL, then the ordinary
request again. The server should answer the bad request with an error, or let
the program see it, and go on serving. Instead node throws in the `"request"`
listener and the whole process exits with status 1. Any client that can reach
the server can stop it with one line:

    printf 'GET / HTTP/1.1\r\nHost: [\r\n\r\n' | nc 127.0.0.1 8123

## Output

```
$ node app &
listening on 127.0.0.1:8123
$ curl -s http://127.0.0.1:8123/
hello
$ printf 'GET / HTTP/1.1\r\nHost: [\r\n\r\n' | nc -w 2 127.0.0.1 8123
node:internal/url:818
      href = bindingUrl.parse(input, base, true);
                        ^

TypeError: Invalid URL
    at new URL (node:internal/url:818:25)
    at Server.<anonymous> (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-bad-host/app:3323:15)
    at Server.emit (node:events:519:28)
    at parserOnIncoming (node:_http_server:1186:12)
    at HTTPParser.parserOnHeadersComplete (node:_http_common:125:17) {
  code: 'ERR_INVALID_URL',
  input: '/',
  base: 'http://['
}

Node.js v22.23.2
$ curl -s http://127.0.0.1:8123/
curl: exit status 7
server exit status: 1

$ node app &
listening on 127.0.0.1:8123
$ curl -s http://127.0.0.1:8123/
hello
$ printf 'GET http://[/ HTTP/1.1\r\nHost: 127.0.0.1\r\n\r\n' | nc -w 2 127.0.0.1 8123
node:internal/url:818
      href = bindingUrl.parse(input, base, true);
                        ^

TypeError: Invalid URL
    at new URL (node:internal/url:818:25)
    at Server.<anonymous> (/home/gram/prj/gren-bug-reports/2026-11-30-httpserver-bad-host/app:3323:15)
    at Server.emit (node:events:519:28)
    at parserOnIncoming (node:_http_server:1186:12)
    at HTTPParser.parserOnHeadersComplete (node:_http_common:125:17) {
  code: 'ERR_INVALID_URL',
  input: 'http://[/',
  base: 'http://127.0.0.1'
}

Node.js v22.23.2
$ curl -s http://127.0.0.1:8123/
curl: exit status 7
server exit status: 1

```

(`curl` exit status 7 is "failed to connect": the server is gone.)

## Cause

`Gren/Kernel/HttpServer.js`, in `_HttpServer_addListener`, the first thing
the `"request"` listener does:

```js
let url = new URL(request.url, `http://${request.headers.host}`);
```

node's HTTP parser accepts both requests; `new URL` throws `TypeError:
Invalid URL` for them, nothing catches it inside node's `"request"` event,
and an uncaught exception ends the process.

## Fix

Catch it and answer the request there, before the program sees it:

```js
let url;
try {
  url = new URL(request.url, `http://${request.headers.host}`);
} catch (e) {
  response.statusCode = 400;
  response.setHeader("connection", "close");
  response.end();
  return;
}
```
