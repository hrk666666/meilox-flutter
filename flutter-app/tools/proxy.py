#!/usr/bin/env python3
"""Same-origin proxy for the NetEase Cloud Music endpoints.

The service sends no `Access-Control-Allow-Origin` header, so a browser
cannot call it directly. This proxy forwards the request from the same
origin as the app and returns the body unchanged.

It is a thin pass-through: it does not decrypt, re-sign or alter anything.
The encryption stays in the client, where it is covered by the golden-value
test in `test/netease_crypto_test.dart`.

Usage:
    python3 tools/proxy.py --port 8081 --prefix /netease
    # then point the app at http://127.0.0.1:8081/netease
"""

from __future__ import annotations

import argparse
import json
import urllib.error
import urllib.parse
import urllib.request
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer

# Only these hosts may be reached through the proxy.
ALLOWED_HOSTS = {
    "music.163.com",
    "interface.music.163.com",
    "interface3.music.163.com",
    "p1.music.126.net",
    "p2.music.126.net",
    "p3.music.126.net",
    "p4.music.126.net",
    "p5.music.126.net",
    "p6.music.126.net",
    "p7.music.126.net",
    "p8.music.126.net",
    "p9.music.126.net",
}

USER_AGENT = (
    "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 "
    "(KHTML, like Gecko) Chrome/120.0.0.0 Safari/537.36"
)


class Handler(BaseHTTPRequestHandler):
    prefix = "/netease"
    verbose = False

    def log_message(self, fmt, *args):  # noqa: A003
        if self.verbose:
            super().log_message(fmt, *args)

    def _target(self) -> str:
        """Map the request path onto the upstream URL."""
        path = self.path.split("?", 1)[0]
        query = self.path.split("?", 1)[1] if "?" in self.path else ""
        if not path.startswith(self.prefix):
            raise ValueError("path outside the proxy prefix")
        # /netease/api/... -> https://music.163.com/api/...
        rest = path[len(self.prefix) :]
        suffix = f"?{query}" if query else ""

        # The encrypted channel lives on a different host.
        if rest.startswith("/eapi/"):
            return "https://interface.music.163.com" + rest + suffix
        if rest.startswith("/api/"):
            return "https://music.163.com" + rest + suffix

        # Image hosts are addressed by path only.
        host = rest.strip("/").split("/")[0]
        if host not in ALLOWED_HOSTS:
            raise ValueError(f"host not allowed: {host}")
        return f"https://{host}/" + "/".join(rest.strip("/").split("/")[1:]) + suffix

    def _forward(self, method: str, body: bytes | None) -> None:
        try:
            target = self._target()
        except ValueError as exc:
            self._reply(400, json.dumps({"error": str(exc)}).encode())
            return

        headers = {
            "User-Agent": USER_AGENT,
            "Referer": "https://music.163.com/",
            "Accept": "application/json, text/plain, */*",
            "Accept-Language": "zh-CN,zh;q=0.9",
        }
        # Forward the client's own cookies — the login session lives there.
        cookie = self.headers.get("Cookie")
        if cookie:
            headers["Cookie"] = cookie
        if body is not None:
            headers["Content-Type"] = self.headers.get(
                "Content-Type", "application/x-www-form-urlencoded"
            )

        request = urllib.request.Request(
            target, data=body, headers=headers, method=method
        )
        try:
            with urllib.request.urlopen(request, timeout=20) as response:
                payload = response.read()
                content_type = response.headers.get("Content-Type", "application/json")
                self._reply(response.status, payload, content_type)
        except urllib.error.HTTPError as exc:
            self._reply(exc.code, exc.read(), "application/json")
        except Exception as exc:  # noqa: BLE001
            self._reply(502, json.dumps({"error": str(exc)}).encode())

    def _reply(self, status: int, payload: bytes, content_type: str = "application/json") -> None:
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(payload)))
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,OPTIONS")
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(payload)

    def do_OPTIONS(self):  # noqa: N802
        self._reply(204, b"", "text/plain")

    def do_GET(self):  # noqa: N802
        self._forward("GET", None)

    def do_POST(self):  # noqa: N802
        length = int(self.headers.get("Content-Length", "0"))
        body = self.rfile.read(length) if length else None
        self._forward("POST", body)


def main() -> None:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--port", type=int, default=8081)
    parser.add_argument("--prefix", default="/netease")
    parser.add_argument("--verbose", action="store_true")
    args = parser.parse_args()

    Handler.prefix = args.prefix
    Handler.verbose = args.verbose
    server = ThreadingHTTPServer(("127.0.0.1", args.port), Handler)
    print(f"proxy listening on http://127.0.0.1:{args.port}{args.prefix}")
    server.serve_forever()


if __name__ == "__main__":
    main()
