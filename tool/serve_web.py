"""Builds the web app for the API on this computer and serves it on port 8081.

`flutter run` serves the same app three times as large: only a build strips the
WebAssembly. Start this again after a change.

    python tool/serve_web.py [--production]

With --production it is served on port 8082 and passes /api on to the released
API: real accounts and real data. Both builds go to build/local, so run one at a
time.
"""

import http.client
import subprocess
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent
PRODUCTION = "--production" in sys.argv[1:]
PORT = 8082 if PRODUCTION else 8081
API_HOST = "arta.191.222.34.92.sslip.io"
PASSED = ("Authorization", "Content-Type", "Accept", "Idempotency-Key", "Range")


class Handler(SimpleHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    # Windows may have other ideas about these.
    extensions_map = {
        **SimpleHTTPRequestHandler.extensions_map,
        ".js": "text/javascript",
        ".mjs": "text/javascript",
        ".wasm": "application/wasm",
    }

    def __init__(self, *args):
        super().__init__(*args, directory=ROOT / "build" / "local")

    def end_headers(self):
        # As in web/_headers: isolated, and only v/ is kept.
        self.send_header("Cross-Origin-Opener-Policy", "same-origin")
        self.send_header("Cross-Origin-Embedder-Policy", "require-corp")
        kept = self.path.startswith("/v/")
        self.send_header(
            "Cache-Control",
            "public, max-age=31536000, immutable" if kept else "no-cache",
        )
        super().end_headers()

    def pass_on(self):
        """The released API only lets its own web address in, so this asks for it."""
        if not (PRODUCTION and self.path.startswith("/api/")):
            self.send_error(405)
            return
        body = self.rfile.read(int(self.headers.get("Content-Length", 0)))
        api = http.client.HTTPSConnection(API_HOST, timeout=120)
        try:
            headers = {k: self.headers[k] for k in PASSED if self.headers[k]}
            api.request(self.command, self.path, body or None, headers)
            answer = api.getresponse()
            self.send_response(answer.status)
            for name, value in answer.getheaders():
                if name.lower() in ("content-type", "content-disposition", "retry-after"):
                    self.send_header(name, value)
            self.send_header("Connection", "close")
            self.end_headers()
            # As it comes in: answers of Tanya ARTA are streamed.
            while chunk := answer.read1(65536):
                self.wfile.write(chunk)
                self.wfile.flush()
        finally:
            api.close()
            self.close_connection = True

    do_POST = do_PUT = do_PATCH = do_DELETE = pass_on

    def do_GET(self):
        if PRODUCTION and self.path.startswith("/api/"):
            self.pass_on()
        else:
            super().do_GET()

    def log_request(self, code="-", size="-"):
        pass


subprocess.run(
    [
        sys.executable,
        ROOT / "tool" / "build_web.py",
        f"http://{'localhost:8082' if PRODUCTION else '127.0.0.1:8080'}/api/v1",
    ],
    check=True,
)
print(f"ARTA is being served at http://localhost:{PORT}", flush=True)
ThreadingHTTPServer(("127.0.0.1", PORT), Handler).serve_forever()
