"""Local web demo server for AXIOM (standard library only).

    python -m axiom_app serve --port 8000

Serves one page and a tiny JSON API.  Binds to 127.0.0.1 by default: this is a
local research demo, not a hosted service.
"""

from __future__ import annotations

import json
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import urlparse

from . import __version__
from .demo import Demo

STATIC = Path(__file__).resolve().parent.parent / "static"
_demo = Demo()
_lock = threading.Lock()


class Handler(BaseHTTPRequestHandler):
    server_version = "AXIOM-demo/" + __version__

    def log_message(self, fmt, *args):          # quieter console
        print("  " + (fmt % args))

    def _send(self, code: int, body: bytes, ctype: str) -> None:
        self.send_response(code)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _json(self, code: int, obj) -> None:
        self._send(code, json.dumps(obj).encode("utf-8"), "application/json; charset=utf-8")

    def do_GET(self):                            # noqa: N802
        path = urlparse(self.path).path
        if path in ("/", "/index.html"):
            page = (STATIC / "index.html").read_bytes()
            self._send(200, page, "text/html; charset=utf-8")
        elif path == "/api/state":
            with _lock:
                self._json(200, _demo.state())
        elif path == "/api/version":
            self._json(200, {"version": __version__})
        else:
            self._send(404, b"not found", "text/plain")

    def do_POST(self):                           # noqa: N802
        path = urlparse(self.path).path
        if path != "/api/action":
            self._send(404, b"not found", "text/plain")
            return
        try:
            length = int(self.headers.get("Content-Length", "0"))
            data = json.loads(self.rfile.read(length) or b"{}")
        except (ValueError, json.JSONDecodeError):
            self._json(400, {"error": "invalid JSON body"})
            return
        with _lock:
            state = _demo.act(str(data.get("action", "")), data.get("payload") or {})
        self._json(200, state)


def serve(host: str = "127.0.0.1", port: int = 8000) -> None:
    httpd = ThreadingHTTPServer((host, port), Handler)
    print(f"AXIOM demo {__version__} on http://{host}:{port}  (Ctrl-C to stop)")
    try:
        httpd.serve_forever()
    except KeyboardInterrupt:
        print("\nstopped")
    finally:
        httpd.server_close()
