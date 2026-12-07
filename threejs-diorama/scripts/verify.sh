#!/usr/bin/env bash
# Headless screenshot capture for a Three.js diorama.
#
#   ./verify.sh <url> <out.png> [time] [weather] [width] [height]
#
# Example:
#   ./verify.sh http://127.0.0.1:8810/index.html /tmp/night_rain.png night rain
#
# Requires: node (18+ for global WebSocket/fetch), and a Playwright Chromium in the cache.
# No npm packages needed.

set -euo pipefail

URL="${1:?usage: verify.sh <url> <out.png> [time] [weather] [w] [h]}"
OUT="${2:?missing output path}"
TIME_ARG="${3:-night}"
WEATHER_ARG="${4:-clear}"
W="${5:-1400}"
H="${6:-880}"

# Locate a usable Chromium, in priority order:
#   1. $CHROME_PATH (explicit override)
#   2. newest Playwright cache build under $HOME/Library/Caches/ms-playwright
#   3. a system Chrome / Chromium on PATH
find_chrome() {
  if [ -n "${CHROME_PATH:-}" ] && [ -x "$CHROME_PATH" ]; then
    printf '%s\n' "$CHROME_PATH"
    return 0
  fi

  local cache="${PLAYWRIGHT_CACHE:-$HOME/Library/Caches/ms-playwright}"
  if [ -d "$cache" ]; then
    # sort -V so chromium-1140 loses to chromium-1200, not the reverse
    local build
    build="$(ls -1d "$cache"/chromium-*/ 2>/dev/null | sort -V | tail -1)"
    if [ -n "$build" ]; then
      for candidate in \
        "${build}chrome-mac/Chromium.app/Contents/MacOS/Chromium" \
        "${build}chrome-linux/chrome" \
        "${build}chrome-win/chrome.exe"
      do
        if [ -x "$candidate" ]; then
          printf '%s\n' "$candidate"
          return 0
        fi
      done
    fi
  fi

  local sys
  for sys in google-chrome chromium chromium-browser "/Applications/Google Chrome.app/Contents/MacOS/Google Chrome"; do
    if command -v "$sys" >/dev/null 2>&1; then
      command -v "$sys"
      return 0
    fi
    if [ -x "$sys" ]; then
      printf '%s\n' "$sys"
      return 0
    fi
  done

  return 1
}

CHROME="$(find_chrome)" || {
  echo "No Chromium found." >&2
  echo "  Set CHROME_PATH=/path/to/chrome, or install a Playwright browser:" >&2
  echo "    npx playwright install chromium" >&2
  echo "  Cache searched: ${PLAYWRIGHT_CACHE:-$HOME/Library/Caches/ms-playwright}" >&2
  ls -1 "${PLAYWRIGHT_CACHE:-$HOME/Library/Caches/ms-playwright}" 2>/dev/null >&2 || true
  exit 1
}

# Scratch space: prefer TMPDIR so this works off macOS too.
WORKDIR="$(mktemp -d "${TMPDIR:-/tmp}/diorama-capture-XXXXXX")"
PORT=$(( 9400 + RANDOM % 300 ))

TMPJS="$WORKDIR/capture.mjs"
cat > "$TMPJS" <<'JSEOF'
import { spawn } from 'child_process';
import fs from 'fs';

const [,, exe, url, out, timeArg, weatherArg, portArg, widthArg, heightArg, workDir] = process.argv;
const PORT = Number(portArg);
const W = Number(widthArg);
const H = Number(heightArg);

const chrome = spawn(exe, [
  '--headless=new',
  `--remote-debugging-port=${PORT}`,
  '--no-first-run', '--no-default-browser-check',
  '--disable-extensions', '--disable-background-networking',
  '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--no-sandbox', '--disable-dev-shm-usage',
  `--window-size=${W},${H}`,
  `--user-data-dir=${workDir}/profile`,
], { stdio: 'ignore' });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

let wsUrl;
for (let i = 0; i < 100; i++) {
  try {
    const res = await fetch(`http://127.0.0.1:${PORT}/json/list`);
    const list = await res.json();
    const page = list.find((t) => t.type === 'page');
    if (page) { wsUrl = page.webSocketDebuggerUrl; break; }
  } catch {}
  await sleep(300);
}
if (!wsUrl) {
  console.error('could not connect to Chromium DevTools');
  chrome.kill();
  process.exit(1);
}

const ws = new WebSocket(wsUrl);
let id = 0;
const pending = new Map();
const errors = [];

ws.addEventListener('message', (ev) => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) {
    pending.get(m.id)(m);
    pending.delete(m.id);
  } else if (m.method === 'Runtime.exceptionThrown') {
    const d = m.params.exceptionDetails;
    errors.push(d.text + ' ' + (d.exception?.description || '').slice(0, 300));
  }
});
await new Promise((r) => ws.addEventListener('open', r));

const send = (method, params = {}) => new Promise((res) => {
  const mid = ++id;
  pending.set(mid, res);
  ws.send(JSON.stringify({ id: mid, method, params }));
});

const evaluate = async (expr) => {
  const r = await send('Runtime.evaluate', { expression: expr, returnByValue: true });
  if (r.result?.exceptionDetails) return `EXC: ${r.result.exceptionDetails.text}`;
  return r.result?.result?.value;
};

await send('Runtime.enable');
await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride',
  { width: W, height: H, deviceScaleFactor: 1, mobile: false });
await send('Page.navigate', { url });

// SwiftShader needs a long first-paint window.
await sleep(9000);

// Drive the panel if the expected controls exist.
const drove = await evaluate(`
  (() => {
    const t = document.querySelector('[data-time="${timeArg}"]');
    const w = document.querySelector('[data-w="${weatherArg}"]');
    if (!t && !w) return 'no-controls';
    t?.click();
    w?.click();
    return 'clicked';
  })()
`);

// State transitions are lerped, and headless Chromium fires requestAnimationFrame only about
// once per second (no compositor), so waiting does NOT converge them. Call the scene's settle
// hook if it exposes one; otherwise fall back to a timed wait.
const settled = await evaluate(`
  (() => {
    if (typeof window.__settle !== 'function') return 'no-hook';
    const r = window.__settle(400);
    return 'settled ' + JSON.stringify(r);
  })()
`);
if (String(settled).startsWith('no-hook')) {
  await sleep(7000);
}

// Report whether the scene exposed its debug handles.
const handles = await evaluate(
  `JSON.stringify({
     scene: !!window.__scene,
     camera: !!window.__camera,
     controls: !!window.__controls,
   })`
);

const shot = await send('Page.captureScreenshot', { format: 'png' });
fs.writeFileSync(out, Buffer.from(shot.result.data, 'base64'));

console.log(`saved    ${out}`);
console.log(`controls ${drove}`);
console.log(`state    ${settled}`);
console.log(`handles  ${handles}`);
console.log(`errors   ${errors.length ? JSON.stringify(errors) : 'none'}`);

ws.close();
chrome.kill();
JSEOF

node "$TMPJS" "$CHROME" "$URL" "$OUT" "$TIME_ARG" "$WEATHER_ARG" "$PORT" "$W" "$H" "$WORKDIR"
STATUS=$?
rm -rf "$WORKDIR"
exit $STATUS
