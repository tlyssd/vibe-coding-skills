#!/usr/bin/env bash
# Bundle a dev diorama project into one double-clickable HTML file.
#
#   ./package_single.sh <project-dir> [output-name.html]
#
# Expects the project layout:
#   <project-dir>/
#   ├── index.html        (contains <script type="module"> ... </script>)
#   ├── vendor/           (three.module.js + addons)
#   └── src/              (created if missing)
#
# Produces <output-name.html> in the project dir, with three.js and the scene inlined.

set -euo pipefail

PROJ="${1:?usage: package_single.sh <project-dir> [output-name.html]}"

if [ ! -d "$PROJ" ]; then
  echo "not a directory: $PROJ" >&2
  exit 1
fi

cd "$PROJ"

if [ ! -f index.html ]; then
  echo "missing index.html in $PROJ" >&2
  exit 1
fi

if [ ! -d vendor ]; then
  echo "missing vendor/ in $PROJ — copy assets/vendor from the skill" >&2
  exit 1
fi

# Derive the output name from the <title> if not supplied.
OUT="${2:-}"
if [ -z "$OUT" ]; then
  OUT="$(python3 - <<'PY'
import re
html = open('index.html', encoding='utf-8').read()
m = re.search(r'<title>(.*?)</title>', html, re.S)
title = (m.group(1).strip() if m else 'scene')
safe = re.sub(r'[\\/:*?"<>|]', '', title) or 'scene'
print(f'{safe}.html')
PY
)"
fi

echo "→ extracting module to src/main.js"
mkdir -p src build

python3 - <<'PY'
import re, sys

html = open('index.html', encoding='utf-8').read()

m = re.search(r'<script type="module">(.*?)</script>', html, re.S)
if not m:
    print('no inline <script type="module"> found; '
          'assuming src/main.js already exists', file=sys.stderr)
    sys.exit(0)

js = m.group(1)
js = js.replace("from 'three/addons/", "from '../vendor/addons/")
js = js.replace("from 'three'", "from '../vendor/three.module.js'")
open('src/main.js', 'w', encoding='utf-8').write(js)
PY

echo "→ bundling with esbuild"
npx --yes esbuild@0.21.5 src/main.js \
  --bundle \
  --format=iife \
  --minify \
  --log-limit=3 \
  --alias:three=./vendor/three.module.js \
  --outfile=build/bundle.js 2>&1 | tail -3

echo "→ inlining into $OUT"
OUT="$OUT" python3 - <<'PY'
import os, re

html = open('index.html', encoding='utf-8').read()
bundle = open('build/bundle.js', encoding='utf-8').read()

# Remove every dev-time script reference.
html = re.sub(r'<script type="importmap">.*?</script>\s*', '', html, flags=re.S)
html = re.sub(r'<script type="module">.*?</script>\s*', '', html, flags=re.S)
html = re.sub(r'<script type="module" src="[^"]*"></script>\s*', '', html, flags=re.S)

inlined = '<script>\n' + bundle + '\n</script>\n</body>'
html = html.replace('</body>', inlined)

out = os.environ['OUT']
open(out, 'w', encoding='utf-8').write(html)

kb = round(len(html.encode('utf-8')) / 1024)
print(f'   {out}  ({kb} KB)')

if kb > 750:
    print('   WARNING: over 750 KB — check for a debug global that defeats tree-shaking',
          file=__import__('sys').stderr)
PY

echo "→ verifying offline"
# Resolve the script's own directory robustly (survives symlinks and relative invocation)
SCRIPT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]:-$0}")" && pwd -P)"
VERIFY="$SCRIPT_DIR/verify.sh"
if [ -x "$VERIFY" ]; then
  TMPDIR_SOLO="$(mktemp -d "${TMPDIR:-/tmp}/diorama-solo-XXXXXX")"
  cp "$OUT" "$TMPDIR_SOLO/t.html"
  PORT=$(( 8820 + RANDOM % 60 ))
  ( cd "$TMPDIR_SOLO" && python3 -m http.server "$PORT" --bind 127.0.0.1 >/dev/null 2>&1 ) &
  SERVER_PID=$!
  sleep 1.5
  "$VERIFY" "http://127.0.0.1:${PORT}/t.html" "$TMPDIR_SOLO/shot.png" night clear || true
  kill "$SERVER_PID" 2>/dev/null || true
  echo "   screenshot: $TMPDIR_SOLO/shot.png"
  echo "   (cleaned up on next run; remove manually to save space: rm -rf $TMPDIR_SOLO)"
else
  echo "   (verify.sh not executable — skipping)"
fi

echo "done: $PROJ/$OUT"
