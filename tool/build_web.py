"""Builds the web app for Cloudflare Pages into build/pages.

With the URL of another API it goes to build/local, so that it never gets
deployed by mistake.

Flutter gives its files the same names in every release, so a browser has to ask
for each of them on every visit. Here they move to v/<hash of the content>/,
which web/_headers lets the browser keep for good. Only the small entry files
stay at the root and are asked for again.

    python tool/build_web.py [another API base URL]
"""

import hashlib
import re
import shutil
import subprocess
import sys
from pathlib import Path

API = "https://arta.191.222.34.92.sslip.io/api/v1"
ROOT = Path(__file__).resolve().parent.parent
LOCAL = sys.argv[1] if len(sys.argv) > 1 else None
OUT = ROOT / "build" / ("local" if LOCAL else "pages")
MOVED = ["main.dart.js", "main.dart.mjs", "main.dart.wasm", "canvaskit", "assets"]

shutil.rmtree(OUT, ignore_errors=True)
# Flutter reuses its list of web plugins after one is added, which leaves it out.
CACHE = ROOT / ".dart_tool" / "flutter_build"
if CACHE.exists():
    shutil.rmtree(CACHE)
subprocess.run(
    [
        shutil.which("flutter"),
        *"build web --release --wasm --no-web-resources-cdn".split(),
        f"--dart-define=APP_ENV={'development' if LOCAL else 'production'}",
        f"--dart-define=API_BASE_URL={LOCAL or API}",
        f"--output={OUT}",
    ],
    cwd=ROOT,
    check=True,
)

# Never asked for by a browser.
for unused in OUT.rglob("*.symbols"):
    unused.unlink()

digest = hashlib.sha256()
for file in sorted(f for name in MOVED for f in [OUT / name, *(OUT / name).rglob("*")]):
    if file.is_file():
        digest.update(file.relative_to(OUT).as_posix().encode())
        digest.update(file.read_bytes())
base = f"v/{digest.hexdigest()[:12]}/"
(OUT / base).mkdir(parents=True)
for name in MOVED:
    (OUT / name).rename(OUT / base / name)

# Without Flutter's service worker, which is deprecated and caches nothing.
bootstrap = OUT / "flutter_bootstrap.js"
config = (
    f'_flutter.loader.load({{config: {{entrypointBaseUrl: "{base}", '
    f'canvasKitBaseUrl: "{base}canvaskit/", assetBase: "{base}"}}}});'
)
text, count = re.subn(
    r"_flutter\.loader\.load\(\{\s*serviceWorkerSettings:.*?\}\s*\}\);",
    lambda _: config,
    bootstrap.read_text(encoding="utf-8"),
    flags=re.S,
)
assert count == 1, "flutter_bootstrap.js looks different; update this script"
bootstrap.write_text(text, encoding="utf-8", newline="\n")

# The build can hold local paths, and the repository and the app are public.
user = Path.home().name.lower().encode()
leaks = [f for f in OUT.rglob("*") if f.is_file() and user in f.read_bytes().lower()]
assert not leaks, f"the name of this computer's user is in {leaks}"
print("ready:", OUT, base)
