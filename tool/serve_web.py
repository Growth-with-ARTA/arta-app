"""Builds the web app for the API on this computer and serves it on port 8081.

`flutter run` serves the same app three times as large: only a build strips the
WebAssembly. Start this again after a change.

    python tool/serve_web.py
"""

import subprocess
import sys
from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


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

    def log_request(self, code="-", size="-"):
        pass


subprocess.run(
    [sys.executable, ROOT / "tool" / "build_web.py", "http://127.0.0.1:8080/api/v1"],
    check=True,
)
print("ARTA is being served at http://localhost:8081", flush=True)
ThreadingHTTPServer(("127.0.0.1", 8081), Handler).serve_forever()
