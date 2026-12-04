# HTML Shell, Control Panel, and Camera

## Full index.html Skeleton

```html
<!DOCTYPE html>
<html lang="zh-CN">
<head>
<meta charset="UTF-8">
<meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=1.0, user-scalable=no">
<title>场景标题</title>
<style>
  :root {
    --ink: #33393f;
    --ink-soft: #6d7480;
    --panel: rgba(255, 252, 248, 0.86);
    --panel-line: rgba(120, 110, 100, 0.16);
    --accent: #3d4450;
    --radius: 14px;
  }

  * { box-sizing: border-box; -webkit-tap-highlight-color: transparent; }

  html, body {
    margin: 0; padding: 0; height: 100%; overflow: hidden;
    font-family: -apple-system, BlinkMacSystemFont, "PingFang SC",
                 "Microsoft YaHei", "Segoe UI", sans-serif;
    color: var(--ink);
    background: #f3ece4;
    user-select: none;
  }

  #stage { display: block; width: 100%; height: 100%; }

  /* ---------- loader ---------- */
  #loader {
    position: fixed; inset: 0; z-index: 100;
    display: flex; flex-direction: column;
    align-items: center; justify-content: center;
    background: #f3ece4;
    transition: opacity .6s ease, visibility .6s;
  }
  #loader.gone { opacity: 0; visibility: hidden; }
  .spinner {
    width: 34px; height: 34px; margin-bottom: 18px;
    border: 3px solid rgba(120, 110, 100, .22);
    border-top-color: var(--accent);
    border-radius: 50%;
    animation: spin .9s linear infinite;
  }
  @keyframes spin { to { transform: rotate(360deg); } }
  #loader p { font-size: 13px; letter-spacing: .08em; color: var(--ink-soft); margin: 0; }

  /* ---------- title ---------- */
  .title {
    position: fixed; top: 26px; left: 30px; z-index: 20;
    pointer-events: none;
    opacity: 0; transform: translateY(-8px);
    transition: opacity .8s ease .2s, transform .8s ease .2s;
  }
  body.ready .title { opacity: 1; transform: none; }
  .title h1 {
    margin: 0; font-size: 21px; font-weight: 700; letter-spacing: .04em;
  }
  .title .sub {
    margin-top: 5px; font-size: 11px; letter-spacing: .1em;
    color: var(--ink-soft);
  }
  .title .sub span { opacity: .45; margin: 0 4px; }

  /* ---------- control panel ---------- */
  .panel {
    position: fixed; left: 30px; bottom: 30px; z-index: 20;
    padding: 14px 16px;
    background: var(--panel);
    backdrop-filter: blur(14px) saturate(1.3);
    -webkit-backdrop-filter: blur(14px) saturate(1.3);
    border: 1px solid var(--panel-line);
    border-radius: var(--radius);
    box-shadow: 0 8px 28px rgba(80, 70, 60, .10), 0 1px 2px rgba(80, 70, 60, .06);
    opacity: 0; transform: translateY(10px);
    transition: opacity .8s ease .35s, transform .8s ease .35s;
  }
  body.ready .panel { opacity: 1; transform: none; }

  .row { display: flex; align-items: center; gap: 6px; }
  .row + .row { margin-top: 7px; }
  .row > .label {
    width: 34px; font-size: 10px; letter-spacing: .1em;
    color: var(--ink-soft); flex: none;
  }

  .panel button {
    appearance: none; border: 0; cursor: pointer;
    padding: 6px 11px;
    font-size: 11.5px; font-family: inherit; letter-spacing: .04em;
    color: var(--ink-soft);
    background: transparent;
    border-radius: 8px;
    transition: background .2s, color .2s, transform .1s;
  }
  .panel button:hover { background: rgba(120, 110, 100, .09); color: var(--ink); }
  .panel button:active { transform: scale(.96); }
  .panel button.on {
    background: var(--accent); color: #fdfaf6;
    box-shadow: 0 2px 8px rgba(61, 68, 80, .22);
  }

  .divider { height: 1px; margin: 9px 0; background: var(--panel-line); }

  /* ---------- toast ---------- */
  #toast {
    position: fixed; left: 50%; bottom: 44px; z-index: 40;
    transform: translate(-50%, 14px);
    padding: 9px 18px;
    font-size: 12px; letter-spacing: .05em;
    color: #fdfaf6; background: rgba(61, 68, 80, .92);
    border-radius: 20px;
    opacity: 0; pointer-events: none;
    transition: opacity .3s, transform .3s;
  }
  #toast.show { opacity: 1; transform: translate(-50%, 0); }

  /* ---------- responsive ---------- */
  @media (max-width: 720px) {
    .title { top: 18px; left: 18px; }
    .title h1 { font-size: 17px; }
    .title .sub { font-size: 9.5px; }
    .panel { left: 12px; right: 12px; bottom: 12px; padding: 11px 12px; }
    .row > .label { width: 28px; font-size: 9px; }
    .panel button { padding: 5px 8px; font-size: 10.5px; }
  }

  @media (max-height: 560px) {
    .title .sub { display: none; }
    .panel { padding: 9px 11px; }
    .row + .row { margin-top: 4px; }
  }
</style>
</head>
<body>

<div id="loader">
  <div class="spinner"></div>
  <p>正在构建场景…</p>
</div>

<div class="title">
  <h1>雨夜咖啡</h1>
  <div class="sub">Rainy Night Café <span>—</span> 可拖拽 / 旋转 / 缩放 的微缩模型</div>
</div>

<div class="panel">
  <div class="row" id="rowTime">
    <span class="label">时间</span>
    <button data-time="day">白天</button>
    <button data-time="dusk">黄昏</button>
    <button data-time="night" class="on">夜晚</button>
  </div>
  <div class="row" id="rowWeather">
    <span class="label">天气</span>
    <button data-w="clear">晴</button>
    <button data-w="drizzle">小雨</button>
    <button data-w="rain">雨</button>
    <button data-w="storm">雷雨</button>
    <button data-w="snow">雪</button>
  </div>
  <div class="divider"></div>
  <div class="row">
    <span class="label"></span>
    <button id="btnSpin">自动旋转</button>
    <button id="btnReset">复位视角</button>
  </div>
</div>

<div id="toast"></div>

<script type="importmap">
{
  "imports": {
    "three": "./vendor/three.module.js",
    "three/addons/": "./vendor/addons/"
  }
}
</script>
<script type="module" src="./src/main.js"></script>
</body>
</html>
```

## Loader

Do not remove the loader on a timer alone — the first frame can take several seconds on
software-rendered GPUs. Hide it after the first successful render plus a short delay:

```js
let firstFrame = true;
function animate() {
  requestAnimationFrame(animate);
  /* ... */
  renderer.render(scene, camera);

  if (firstFrame) {
    firstFrame = false;
    setTimeout(() => {
      const el = document.getElementById('loader');
      if (el) {
        el.classList.add('gone');
        setTimeout(() => el.remove(), 700);
      }
      document.body.classList.add('ready');
    }, 300);
  }
}
```

The `body.ready` class drives the staggered fade-in of the title and panel — the UI should not pop
in with the canvas.

## Panel Wiring

Keep the DOM handling separate from the scene module. A small controller reads the buttons and
sets state; the render loop only reads state.

```js
let btnLock = false;

function bindRow(rowId, attr, onChange) {
  const row = document.getElementById(rowId);
  row.addEventListener('click', (e) => {
    const btn = e.target.closest('button');
    if (!btn || btnLock) return;
    btnLock = true;
    setTimeout(() => { btnLock = false; }, 220);   // swallow double-taps

    row.querySelectorAll('button').forEach((b) => b.classList.toggle('on', b === btn));
    onChange(btn.dataset[attr]);
  });
}

bindRow('rowTime', 'time', (v) => setTime(v));
bindRow('rowWeather', 'w', (v) => setWeather(v));

document.getElementById('btnSpin').addEventListener('click', (e) => {
  controls.autoRotate = !controls.autoRotate;
  controls.autoRotateSpeed = 0.45;
  e.currentTarget.classList.toggle('on', controls.autoRotate);
});

document.getElementById('btnReset').addEventListener('click', () => {
  controls.autoRotate = false;
  document.getElementById('btnSpin').classList.remove('on');
  tweenCameraHome();
});
```

The 220 ms tap lock matters on mobile — without it a single tap can register twice on the
`button` and its parent row, flipping state twice and appearing to do nothing.

## Toast

```js
let toastTimer;
function toast(msg) {
  const el = document.getElementById('toast');
  el.textContent = msg;
  el.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => el.classList.remove('show'), 1600);
}
```

Use it to confirm state changes ("天晴了", "雨变大了") — voice is better than a silent transition
because the visual change is gradual.

## Camera Tween Home

Resetting the view should ease, not snap, and must tween the orbit target as well as the position
or the framing lands crooked.

```js
let camTween = null;

function tweenCameraHome() {
  applyHome(false);                       // recompute HOME_* for current aspect
  const dir = isTall() ? HOME_DIR_TALL : HOME_DIR;
  const to = dir.clone().multiplyScalar(homeDistance()).add(HOME_TARGET);

  camTween = {
    t: 0,
    from: camera.position.clone(),
    to,
    fromTarget: controls.target.clone(),
    target: HOME_TARGET.clone(),
  };
}

// in the render loop
if (camTween) {
  camTween.t = Math.min(camTween.t + dt * 1.9, 1);
  const e = 1 - Math.pow(1 - camTween.t, 3);          // ease-out cubic
  camera.position.lerpVectors(camTween.from, camTween.to, e);
  controls.target.lerpVectors(camTween.fromTarget, camTween.target, e);
  if (camTween.t >= 1) camTween = null;
}
```

## Renderer Setup

```js
const renderer = new THREE.WebGLRenderer({ canvas, antialias: true });
renderer.setPixelRatio(Math.min(devicePixelRatio, 2));   // cap at 2 — 3x costs 2.25x the fill rate
renderer.shadowMap.enabled = true;
renderer.shadowMap.type = THREE.PCFSoftShadowMap;
renderer.toneMapping = THREE.ACESFilmicToneMapping;
renderer.toneMappingExposure = 1.0;
renderer.outputColorSpace = THREE.SRGBColorSpace;
```

Adding a bloom pass is optional. It helps emissive-heavy night scenes but washes out bright day
scenes; keep `bloom` in the preset so it can be near-zero at midday and strong at night.

```js
const composer = new EffectComposer(renderer);
composer.addPass(new RenderPass(scene, camera));
const bloom = new UnrealBloomPass(
  new THREE.Vector2(innerWidth, innerHeight), 0.4, 0.85, 0.9
);
composer.addPass(bloom);
composer.addPass(new OutputPass());
```

`OutputPass` is required after bloom to restore correct color space — omitting it is a common
cause of a washed-out scene.

## Resize

```js
function resize() {
  const w = innerWidth, h = innerHeight;
  renderer.setSize(w, h, false);
  composer.setSize(w, h);
  camera.aspect = w / h;
  camera.updateProjectionMatrix();
  applyHome(true);        // recompute framing for the new aspect
}
addEventListener('resize', resize);
```

Debounce if the scene is heavy — resizing recomputes the shadow camera and the bloom targets.

## Accessibility and Touch

- `touch-action: none` on the canvas prevents the page from scrolling while orbiting.
- `enablePan = false` on the controls avoids two-finger gestures fighting the page.
- Keep buttons at least 32×32 px on touch; the padding above yields ~30×26, acceptable but do not
  shrink further.
- `user-select: none` on body stops text selection during drag.
