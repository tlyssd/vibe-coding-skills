# Lighting, Sky, and the Time-of-Day State Machine

The lighting rig is the backbone of the whole diorama. Build it before the detail work — every
material's apparent color depends on it.

## The Rig

Three lights, no more:

```js
// Ambient bounce. Hemisphere reads as "sky above, bounced ground below".
const hemi = new THREE.HemisphereLight(0xfff4e8, 0xd8cbb8, 1.05);
scene.add(hemi);

// Key light. The only shadow caster.
const sun = new THREE.DirectionalLight(0xfff0dd, 2.0);
sun.position.set(14, 20, 10);
sun.castShadow = true;
sun.shadow.mapSize.set(2048, 2048);
sun.shadow.camera.near = 1;
sun.shadow.camera.far = 60;
const sh = 16;                       // half-extent of the shadow frustum
Object.assign(sun.shadow.camera, { left: -sh, right: sh, top: sh, bottom: -sh });
sun.shadow.bias = -0.0008;           // kills acne on flat ground
sun.shadow.normalBias = 0.02;        // kills acne on curved/angled surfaces
scene.add(sun);

// Fill from the opposite side. No shadow — it only lifts the dark side.
const fill = new THREE.DirectionalLight(0xdfe8f0, 0.55);
fill.position.set(-12, 8, -10);
scene.add(fill);
```

Tune the shadow frustum to the diorama's footprint. An oversized frustum wastes shadow-map
resolution and produces blocky, crawling shadows.

## The Preset Pattern

Define each mood as a flat object of values. Keep them all in one place.

```js
const TIME_PRESETS = {
  day: {
    skyTop: '#a8cfe0', skyBottom: '#fff2db', fog: '#f4e4cd', fogD: 0.006,
    sunColor: '#fff6e0', sunInt: 3.9, sunPos: [11, 16, 10],
    hemiSky: '#cfe6ff', hemiGround: '#c8bca4', hemiInt: 0.92,
    ambColor: '#fff4e2', ambInt: 0.3,
    exposure: 1.08, bloom: 0.04,
    windowGlow: 0.1, lampInt: 0, signGlow: 0.08,
    groundTint: '#e8ddcb', roadTint: '#9a948c',
  },
  dusk: { /* ... */ },
  night: { /* ... */ },
};
```

`windowGlow` is the master switch for every emissive in the scene. Most props read it directly
rather than each having its own flag:

```js
signMat.emissiveIntensity   = state.signGlow * 0.34;
wallLampMat.emissiveIntensity = (0.3 + state.windowGlow * 2.6) * breathe;
lamp.light.intensity        = state.lampInt;
```

## Interpolation

Keep `cur` (what is rendered) and `target` (what the preset asks for). Move `cur` toward `target`
each frame with exponential smoothing so transitions are frame-rate independent:

```js
const k = 1 - Math.exp(-dt * 3.2);     // ~0.3s time constant at any FPS

cur.bg.lerp(target.bg, k);
cur.hemiInt  += (target.hemiInt  - cur.hemiInt)  * k;
cur.exposure += (target.exposure - cur.exposure) * k;
// ... apply to the actual lights
```

Colors must be `THREE.Color` instances on both sides. Interpolate in the working color space and
let tone mapping handle the rest — do not pre-convert.

Sun position interpolates as a `Vector3` so the shadow direction swings smoothly rather than
snapping.

## Sky Dome

A large inverted sphere with a two-color vertical gradient. The subtlety that causes the most
wasted time: **which coordinate you use for the gradient**.

```js
const skyUniforms = {
  topColor:    { value: new THREE.Color('#8fc3e8') },
  bottomColor: { value: new THREE.Color('#f0f4f8') },
};

const sky = new THREE.Mesh(
  new THREE.SphereGeometry(120, 32, 16),
  new THREE.ShaderMaterial({
    uniforms: skyUniforms,
    side: THREE.BackSide,
    depthWrite: false,
    fog: false,                    // IMPORTANT: otherwise ~40% fogged at r=120
    vertexShader: `
      varying vec3 vWorldDir;
      void main() {
        vWorldDir = normalize((modelMatrix * vec4(position, 1.0)).xyz);
        gl_Position = projectionMatrix * modelViewMatrix * vec4(position, 1.0);
      }
    `,
    fragmentShader: `
      uniform vec3 topColor;
      uniform vec3 bottomColor;
      varying vec3 vWorldDir;
      void main() {
        // Orbit cameras look downward, so the visible band sits around
        // y in [-0.85, -0.30]. Map THAT band to 0..1 or the sky renders
        // as one flat dim color.
        float h = clamp((vWorldDir.y + 0.88) / 0.62, 0.0, 1.0);
        vec3 col = mix(bottomColor, topColor, pow(h, 1.05));
        // Output linear, unchanged. OutputPass converts the frame to sRGB
        // exactly once. Do NOT pow(2.2) here: ShaderMaterial output is already
        // treated as linear, so this line used to encode twice and crushed
        // dark values to pure black -- a night sky arrived as (1,0,1).
        gl_FragColor = vec4(col, 1.0);
      }
    `,
  })
);
sky.frustumCulled = false;
scene.add(sky);
```

Diagnose a gray sky by sampling a pixel: `Image.getpixel((w//2, 15))`. If it comes back close to
the *bottom* color regardless of `topColor`, the gradient range is wrong. If it is roughly the
average of both but desaturated, the color-space conversion is missing.

## Night Is Harder Than It Looks

Bright, light palettes (pink, cream, pastel) stay luminous even after you push the mood toward
night — ACES preserves a lot of highlight. Darkening only the ambient light is rarely enough.

Change several things together, in this order of impact:

1. `hemiInt` and `ambInt` — drop hard (e.g. `0.24 → 0.16`, `0.14 → 0.10`)
2. `groundTint` / `roadTint` — the ground is a huge screen area; darken it directly
3. `exposure` — small adjustments only, it affects everything
4. Street-lamp `PointLight` intensity **and** decay radius — a wide pool of light keeps the ground
   bright even when the material is dark. Narrow the radius.

Expected result: facades read as mid-dark, emissive windows and lamps pop, ground retains only
local pools of light.

## Camera Constraints

The orbit camera should feel like inspecting a model on a table.

```js
const controls = new OrbitControls(camera, renderer.domElement);
controls.target.set(0, 0.3, 0);
controls.enableDamping = true;
controls.dampingFactor = 0.075;
controls.enablePan = false;         // panning breaks the diorama illusion
controls.minPolarAngle = 0.55;      // never straight down
controls.maxPolarAngle = 1.15;      // never below the plinth
controls.minZoom = 0.75;
controls.maxZoom = 2.4;
controls.rotateSpeed = 0.55;
```

For a true isometric look use an `OrthographicCamera` with position on a diagonal:

```js
const d = 13.5;
camera = new THREE.OrthographicCamera(-d * aspect, d * aspect, d, -d, 0.1, 200);
camera.position.set(r * 0.72, r * 0.62, r * 0.72);   // ~45° azimuth, ~35° elevation
```

Note that with an orthographic camera, `controls.zoom` changes the frustum, not the position —
handle wheel zoom through `controls.zoomSpeed` or by scaling `left/right/top/bottom`.

## Responsive Framing

Narrow (portrait) viewports have a much smaller horizontal field, so the subject gets cropped.
Track a single "home pose" and recompute it on resize rather than hand-tuning per breakpoint:

```js
function applyHome(hard = true) {
  const tall = innerHeight > innerWidth * 1.15;
  const fov  = tall ? 46 : 34;                  // widen vertically on portrait
  const dist = tall ? base * 1.2 : base;
  if (Math.abs(camera.fov - fov) > 0.01) {
    camera.fov = fov; camera.updateProjectionMatrix();
  }
  if (hard) {
    camera.position.copy(tall ? HOME_DIR_TALL : HOME_DIR).multiplyScalar(dist).add(target);
    controls.target.copy(tall ? TARGET_TALL : TARGET_WIDE);
  }
}
```

If the subject's tall elements fall outside the frame after you raise a building, the fix is
usually to raise the orbit *target* and increase distance — not to widen the FOV, which distorts.
