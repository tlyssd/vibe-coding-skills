# Verification: Seeing What You Built

A Three.js scene can run without a single console error and still look broken. Verification means
rendering screenshots and inspecting them, not asserting that the code executed.

## The Headless Capture Setup

On macOS the bundled Chromium in the app can crash on launch (SIGTRAP / exit 133). Use the
Playwright browser cache build with SwiftShader software GL instead.

```bash
ls ~/Library/Caches/ms-playwright/
# chromium-1140  ffmpeg-1010
```

Path to the binary:

```
~/Library/Caches/ms-playwright/chromium-1140/chrome-mac/Chromium.app/Contents/MacOS/Chromium
```

If `playwright-core` is not installable (proxy failures are common), drive Chromium directly over
the DevTools Protocol. Node 22 has a global `WebSocket`, so no dependencies are needed.

## Capture Script (no dependencies)

Save as `capture.mjs` and run with `node capture.mjs <url> <out.png> [time] [weather]`.

```js
import { spawn } from 'child_process';
import fs from 'fs';

const [,, url, out, time = 'night', weather = 'clear'] = process.argv;

const EXE = process.env.HOME +
  '/Library/Caches/ms-playwright/chromium-1140/chrome-mac/Chromium.app/Contents/MacOS/Chromium';
const PORT = 9400 + Math.floor(Math.random() * 200);

const chrome = spawn(EXE, [
  '--headless=new',
  `--remote-debugging-port=${PORT}`,
  '--no-first-run', '--no-default-browser-check',
  '--disable-extensions', '--disable-background-networking',
  '--use-gl=angle', '--use-angle=swiftshader', '--enable-unsafe-swiftshader',
  '--no-sandbox', '--disable-dev-shm-usage',
  '--window-size=1400,880',
  `--user-data-dir=/tmp/cdp-${PORT}`,
], { stdio: 'ignore' });

const sleep = (ms) => new Promise((r) => setTimeout(r, ms));

// discover the page target
let wsUrl;
for (let i = 0; i < 90; i++) {
  try {
    const r = await fetch(`http://127.0.0.1:${PORT}/json/list`);
    const list = await r.json();
    const page = list.find((t) => t.type === 'page');
    if (page) { wsUrl = page.webSocketDebuggerUrl; break; }
  } catch {}
  await sleep(300);
}

const ws = new WebSocket(wsUrl);
let id = 0;
const pending = new Map();
const errors = [];

ws.addEventListener('message', (ev) => {
  const m = JSON.parse(ev.data);
  if (m.id && pending.has(m.id)) { pending.get(m.id)(m); pending.delete(m.id); }
  else if (m.method === 'Runtime.exceptionThrown') {
    errors.push(m.params.exceptionDetails.text + ' ' +
      (m.params.exceptionDetails.exception?.description || '').slice(0, 300));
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
  return r.result?.result?.value;
};

await send('Runtime.enable');
await send('Page.enable');
await send('Emulation.setDeviceMetricsOverride',
  { width: 1400, height: 880, deviceScaleFactor: 1, mobile: false });
await send('Page.navigate', { url });

// SwiftShader is slow — 9s for first paint, then settle
await sleep(9000);

// drive the control panel
await evaluate(
  `(() => {
     document.querySelector('[data-time="${time}"]')?.click();
     document.querySelector('[data-w="${weather}"]')?.click();
     return 'ok';
   })()`
);

// transitions are lerped — wait for them to converge
await sleep(7000);

const shot = await send('Page.captureScreenshot', { format: 'png' });
fs.writeFileSync(out, Buffer.from(shot.result.data, 'base64'));

console.log('saved', out);
console.log('errors:', errors.length ? errors : 'none');

ws.close();
chrome.kill();
```

Run it:

```bash
node capture.mjs http://127.0.0.1:8810/index.html /tmp/scene.png night rain
```

### Why these timings

SwiftShader renders at roughly 2–5 FPS. A page that needs 500 ms of real GPU time needs 9+ seconds
here. Do not shorten the waits; instead script one state per invocation and run several.

### The trap: `requestAnimationFrame` barely fires in headless

Waiting is not enough when the scene animates through **interpolated state**. New headless Chromium
has no compositor driving frames, so `requestAnimationFrame` callbacks fire roughly **once per
second** — measured directly:

```js
// 1 rAF callback per second, not 60
await evaluate(`new Promise(r => {
  let n = 0; const s = performance.now();
  const f = () => { n++; performance.now() - s < 1000 ? requestAnimationFrame(f) : r(n); };
  requestAnimationFrame(f);
})`);
```

With `k = 1 - exp(-2.6 * dt)` per frame and ~1 frame/sec, a day→night transition needs hundreds of
seconds to converge. A screenshot taken after 7 s shows the **initial** colors, not the ones you
clicked.

The symptom is deceptive: no console error, the UI buttons show the right active state, and the
image looks like a plausible-but-wrong palette. Days can be lost tuning colors that were never
applied.

**Fix: expose a synchronous settle hook.** Drive the same lerps the render loop drives, in a tight
loop, then render once:

```js
window.__settle = function (steps = 400) {
  for (let i = 0; i < steps; i++) {
    const k = 1 - Math.exp(-2.6 * 0.05);   // fixed step, matches the loop
    state.skyTop.lerp(target.skyTop, k);
    state.fog.lerp(target.fog, k);
    // ...every lerped field, including scalar ones
  }
  // push to uniforms / materials exactly as the frame does
  skyUniforms.topColor.value.copy(state.skyTop);
  scene.fog.color.copy(state.fog);
  // ...
  composer.render();          // bypass rAF entirely
  return { skyTop: state.skyTop.getHexString() };
};
```

Then in the capture script:

```js
await evaluate(`window.__settle ? window.__settle(400) : 'no-hook'`);
await sleep(300);
```

Confirm it worked by reading a value back rather than trusting the image — `__settle` returning
`skyTop` is enough. If the returned hex still matches the pre-switch palette, the hook is not
wired up.

Continuous animation (walking pedestrians, rain, flicker) still needs real frames. `__settle` only
fixes **state that converges to a target**; for motion, add a separate `window.__advance(seconds)`
that steps the animation with a fixed `dt`.


### Capturing multiple states

Do not try to capture nine screenshots in one process — the DevTools connection often times out
under SwiftShader load. Run the script once per state, each in its own process.

```bash
for t in day dusk night; do
  for w in clear rain storm; do
    node capture.mjs "http://127.0.0.1:8810/index.html" "/tmp/${t}_${w}.png" "$t" "$w"
  done
done
```

## Injecting a Camera Pose

To inspect a specific detail, set the camera directly rather than orbiting blindly.

```js
await evaluate(`
  (() => {
    const c = window.__camera, ctr = window.__controls;
    c.position.set(3.4, 1.9, 3.0);
    ctr.target.set(1.25, 1.30, 0.15);
    ctr.update();
    return 'ok';
  })()
`);
await sleep(2500);   // let damping settle
```

Requires the scene to expose its camera and controls:

```js
window.__camera = camera;
window.__controls = controls;
window.__scene = scene;
```

Expose only these three, not the whole namespace — see the bundling note in `references/packaging.md`.

## Hiding the UI for Clean Shots

```js
await evaluate(`
  document.querySelector('.panel').style.display = 'none';
  document.querySelector('.title').style.display = 'none';
  'ok'
`);
```

Do not hide by tag or by `position: fixed` selector — that can catch the canvas container and
render a blank frame. Target the specific panel and title classes.

## Reading State Directly

Faster and more precise than eyeballing for many classes of bug.

```js
// are pedestrians actually moving?
const a = await evaluate(`JSON.stringify(peds.map(p => +p.group.position.x.toFixed(2)))`);
await sleep(1500);
const b = await evaluate(`JSON.stringify(peds.map(p => +p.group.position.x.toFixed(2)))`);
console.assert(a !== b, 'pedestrians are frozen');

// is a material's emissive actually being driven?
console.log(await evaluate(`+window.__scooter.tailMat.emissiveIntensity.toFixed(2)`));
```

Note: under SwiftShader the frame rate is so low that two samples 300 ms apart may be identical
even when the animation works. Space samples 1.5 s or more.

## Sampling Pixels

For color and brightness questions, read the PNG rather than describing it.

```python
from PIL import Image
im = Image.open('/tmp/scene.png').convert('RGB')
w, h = im.size
print('sky   ', im.getpixel((w // 2, 15)))
print('ground', im.getpixel((300, 700)))
print('facade', im.getpixel((800, 250)))
```

A sky that samples near the *bottom* gradient color regardless of `topColor` means the gradient
mapping is wrong, not that the color value is wrong.

## Defect Checklist

Inspect every screenshot for these. Each has a characteristic cause.

| Symptom | Likely cause |
|---------|--------------|
| Object appears to float | No support column/brace reaching the ground |
| Sky is flat gray | Sky gradient mapped to the wrong `y` range |
| Sky is pure black at night | Manual `pow(col, 2.2)` in the sky shader — double gamma |
| Sign text smeared into stripes | Mipmaps on a thin-stroke canvas texture |
| Feet sink into or hover above ground | Rigid leg rotation without body dip compensation |
| Shoe detached from leg | Shoe parented to the root instead of the leg |
| Figure walks through a wall | Walk path not collision-checked against building AABBs |
| Shelf looks like a blank panel | Back panel on the viewer-facing side |
| Sign overlapped by cornice | Sign Y not recomputed after changing building height |
| Lamp produces no visible light | Emissive core enclosed in an opaque solid box |
| Whole scene washed out | Missing `OutputPass`, or exposure/hemi intensity too high |
| Night looks like dim day | Only ambient was lowered; ground tint and lamp radius untouched |
| Subject cropped on mobile | No portrait-specific camera framing |
| Thin cloth vanishes at an angle | `PlaneGeometry` used instead of `BoxGeometry` |
| Rear half of model dark and muddy | Hemisphere ground color too dark, or fill light missing |
| Shadows blocky / crawling | Shadow frustum much larger than the model |

## Frame the Shot Properly

A close-up that clips the subject teaches nothing. Before judging detail, confirm the subject is
fully inside the frame:

```js
const proj = await evaluate(`
  (() => {
    const c = window.__camera, P = c.position.constructor;
    const top = new P(0, 6.2, 1.2).project(c);
    const bot = new P(0, 0,   1.2).project(c);
    return JSON.stringify({
      topY: Math.round((-top.y * 0.5 + 0.5) * innerHeight),
      botY: Math.round((-bot.y * 0.5 + 0.5) * innerHeight),
    });
  })()
`);
// both values must be within [0, innerHeight]
```

If either is negative or exceeds the viewport height, the subject is outside the frame — move the
camera before drawing conclusions about the model.

## Always Confirm the Server Is Fresh

The single most time-wasting failure: editing a file while a static server serves a different
directory, then debugging code that was never loaded.

```bash
curl -s http://127.0.0.1:8810/index.html | grep -c "distinctiveNewIdentifier"
```

If that returns `0`, the browser is not seeing your edit. Start a new server on a new port and
re-check before doing anything else.

## Offline Single-File Check

The bundled HTML must work with no network. Verify by serving it from a directory that contains
nothing else:

```bash
mkdir -p /tmp/solo && cp dist/scene.html /tmp/solo/t.html
cd /tmp/solo && python3 -m http.server 8820 --bind 127.0.0.1
node capture.mjs http://127.0.0.1:8820/t.html /tmp/solo.png night clear
```

A `Network.loadingFailed` for `favicon.ico` is expected and harmless. Any other load failure means
a dependency was not inlined.
