---
name: threejs-diorama
description: Builds interactive 3D miniature diorama web scenes with Three.js — isometric or rotatable street corners, cafés, shopfronts, rooftop terraces, rooms. Covers the full pipeline from dependency vendoring through lighting rigs, day/night and weather state machines, procedural canvas textures, animated pedestrians, and single-file packaging. This skill should be used when the user asks for a 3D mini scene, micro-diorama, rotatable 3D model page, "3D 微缩场景", "可旋转 3D 小场景", "3D 街角/店铺/房间", or wants to extend or tune an existing Three.js scene's lighting, palette, or animation.
agent_created: true
---

# Three.js Diorama Builder

Build self-contained, interactive 3D miniature scenes that run in the browser. The output is a
rotatable diorama on a plinth, with a small control panel for time-of-day and weather, delivered
both as a dev version and as a double-clickable single HTML file.

## When to Use

Trigger on: 3D 微缩场景 / diorama / 可交互 3D 小场景 / 3D 街角 / 3D 店铺页面 / 可旋转 3D 模型 /
"做一个 3D 的场景" / extending an existing Three.js diorama (add details, change palette,
fix animation, tune lighting).

Not for: data dashboards with 3D charts, product 3D viewers (CAD/GLTF), VR/AR, or game
development with physics engines.

## Core Workflow

### 1. Scope the scene before writing code

Establish, in one quick round of questions (do not interrogate):

- **Subject**: what the diorama depicts (café corner, flower shop, room, rooftop)
- **Mood**: time-of-day options and weather options, or a single fixed mood
- **Palette**: warm / cool / pink / monochrome — pick concrete hex values up front
- **Interactivity**: rotate only, or also time/weather toggles, hotspots, day-night cycle

Write the palette and mood down as a single object at the top of the script. Every material color
in the scene draws from it. This is the single highest-leverage decision: retrofitting a palette
across 40+ hardcoded materials costs far more than choosing well up front.

### 2. Set up the project skeleton

```
project/
├── index.html          # markup + CSS + importmap → vendor/
├── src/main.js         # the scene module (dev version imports from vendor)
├── vendor/             # copied from this skill's assets/vendor/
└── build/bundle.js     # esbuild output
```

Copy `assets/vendor/` from this skill into the project. It contains `three.module.js` plus the
addons subset used by dioramas (`OrbitControls`, `EffectComposer`, `UnrealBloomPass`, `OutputPass`,
`RenderPass`, `ShaderPass`, `CopyShader`, `OutputShader`, `LuminosityHighPassShader`).
Never depend on a CDN — offline single-file output must keep working.

`index.html` uses an import map so the module version resolves `three` locally:

```html
<script type="importmap">
{ "imports": {
    "three": "./vendor/three.module.js",
    "three/addons/": "./vendor/addons/"
} }
</script>
<script type="module" src="./src/main.js"></script>
```

Read `references/scaffold.md` for the full HTML/CSS shell including the control panel, loader,
and responsive rules.

### 3. Build in this order

Order matters — later steps assume earlier geometry exists.

1. **Renderer + camera rig**: `WebGLRenderer` with ACES tone mapping, soft shadows, and
   `OrbitControls` constrained so the diorama can never be flipped under the floor.
2. **Plinth and ground**: a multi-layer cylinder "soil slice", ground planes, roads, paths.
3. **Lighting rig**: hemisphere + key directional (shadow caster) + fill. See
   `references/lighting.md` — the three-preset pattern (day/dusk/night) with lerped uniforms is
   the backbone of every mood toggle.
4. **Structures**: buildings as box stacks with facade layers (plinth band, string course, cornice).
5. **Facade details**: signs, awnings, window frames, doors. Procedural canvas textures via
   `references/textures.md`.
6. **Props**: furniture, lamps, planters, vehicles, laundry, signage.
7. **Life**: pedestrians and other animated props. `references/animation.md`.
8. **State machine**: time × weather, driving lights, emissive intensities, fog, exposure.
9. **UI panel**: buttons bound to state transitions, plus reset/spin.
10. **Package**: single-file build, then verify offline.

### 4. Verify visually, not by assertion

Never claim a scene "looks right" because the code runs without errors. Render screenshots and
actually look at them. `references/verification.md` has a reusable headless-Chromium capture
script and the specific failure modes to check for (floating objects, z-fighting, feet through
the floor, misplaced signage, camera framing).

Minimum verification set before delivering:

- One screenshot per time preset, at the default camera
- One close-up of the most detailed area (facade, figure, prop cluster)
- Every time × weather combination driven once to catch thrown exceptions
- A mobile aspect (390×844) shot to confirm the subject is not cropped
- The single-file build opened from `file://` or a **fresh** static server port
- The state actually converged — read a value back (`__settle()` return), don't assume the wait
  was long enough

## Hard-Won Rules

These are the mistakes that actually cost time. Each one has a concrete symptom.

### Verification

**`requestAnimationFrame` fires ~1×/sec in headless — waiting does not converge transitions.**
Headless Chromium has no compositor producing frames, so a lerped day→night state machine still
shows its *initial* colors after any amount of waiting. There is no error and the UI buttons look
correct, so the image reads as a wrong palette rather than a stale one. Expose a
`window.__settle(steps)` that runs the same lerps in a tight loop against a fixed `dt` and calls
`composer.render()` once, then invoke it from the capture script and assert on its return value.
See `references/verification.md`.

### Color space and tone mapping

**Never `pow(col, 2.2)` in a fullscreen shader that goes through `EffectComposer`.** This is the
single most expensive mistake in the whole document, because it fails *quietly* and looks like a
design choice.

`ShaderMaterial` fragment output is treated as **linear**. `OutputPass` (or the renderer's output
color space) converts the whole frame to sRGB once. Adding `col = pow(col, vec3(2.2))` at the end
of your shader gamma-encodes twice. Dark values collapse to black — a night sky at `#2a1c38` arrives
as `(1,0,1)` and the entire upper half of the frame reads as empty black. Day scenes just look
muddy and desaturated, which is easy to mistake for "the palette needs tuning".

Measured on the same frame, same uniforms:

| Shader | Sampled sky (top of frame) |
|--------|---------------------------|
| `pow(col, 2.2)` present | `(2, 0, 2)` |
| line removed | `(43, 25, 63)` |

The fix is to delete the line and let `OutputPass` do the conversion. It is never correct to
pre-compensate here — if the scene looks dark, the bug is the extra gamma, not the palette. Do not
"fix" it by brightening the palette; that just hides it and leaves the image washed out.

Verify by sampling: a night sky should land somewhere around `(20,14,33)`–`(50,30,50)`, not below
`(5,5,5)`.

- **ACES desaturates hard.** Colors chosen in sRGB will render noticeably grayer. Compensate by
  picking more saturated source values (roughly +15–25% saturation) rather than cranking exposure.
- **Custom shaders output linear — pass colors through unchanged.** Let `OutputPass` do the single
  sRGB conversion. See the gamma rule above: adding `pow(col, 2.2)` here is the bug, not the fix.
- **Sky gradient must map to the visible range.** A sky sphere's local `vDir.y` under a
  downward-looking orbit camera only spans roughly `[-0.85, -0.3]`. Mapping `(y + 0.85) / 1.0`
  therefore never reaches the top color — the whole sky renders as the dim bottom color and reads
  as gray. Use the world direction and map the actual span:
  `h = clamp((worldDir.y + 0.88) / 0.62, 0.0, 1.0)`.
- **Do not lerp sky toward light gray for overcast weather.** It produces a foggy white haze.
  Reduce saturation and keep luminance instead.
- **Disable fog on the sky dome** (`fog: false` on the material). A dome at radius ~120 with
  `FogExp2` density 0.006 is already ~40% fogged, which alone can flatten the sky.

### Geometry

- **Thin cloth must be a box, not a plane.** `PlaneGeometry` disappears at grazing angles.
  Use `BoxGeometry(w, h, 0.02)` for laundry, banners, pennants.
- **A rigid limb rotating about a joint lifts off the ground.** Legs without knees swing the foot
  up in an arc. Compensate by sinking the whole body: `dip = legLen * (1 - cos(|angle|))`,
  then `group.position.y = -dip`. Do not try to animate the foot separately — that is a symptom of
  a wrong parent/child structure.
- **Attach children to the bone that moves them.** Shoes belong under the leg mesh. A shoe parented
  to the root with a hardcoded ground offset will detach the moment the leg swings.
- **Everything overhead needs a visible load path to the ground.** Canopies, awnings, signs, and
  balcony slabs that only connect to a thin beam read as floating. Add posts, brackets, or diagonal
  braces that terminate in something solid.
- **Light sources need an open cage, not a solid housing.** A lamp bulb inside an opaque box emits
  nothing visible. Build the lantern as corner posts plus top and bottom frames with the emissive
  core exposed.
- **Occlusion is a placement bug, not a texture bug.** If a shelf appears as a blank panel, check
  whether its back panel faces the viewer and hides the contents. If a sign is unreadable, check
  whether a cornice or window overlaps it.
- **Collision-check walk paths against building AABBs.** Sample 10–20 points along every path and
  test against each structure's bounds before shipping. Pedestrians walking through walls is the
  single most common diorama defect.

### Animation

- **Clamp `dt` separately for physics vs. accumulation.** A frame-time clamp of `0.05` makes
  accumulation-based effects (drying laundry, blinking, progress) run 5–10× too slow on
  software-rendered or low-FPS machines. Keep a `rawDt` clamped to ~0.4 for those, and the tight
  `dt` for smoothing.
- **Use exponential smoothing, not linear lerp, for state transitions.** `k = 1 - exp(-rate * dt)`
  is frame-rate independent; `x += (target - x) * 0.1` is not.
- **Emissive intensity is the cheap way to fake lamps.** Pair it with a `PointLight` only where the
  pool of light on the ground actually matters.

### Packaging

- **Do not expose the whole namespace to `window`.** `window.__THREE__ = THREE` defeats
  tree-shaking and can inflate the bundle by ~30%. Expose only the specific handles you need.
- **Stale static servers are a real hazard.** When a change does not appear, `curl` the served
  HTML and grep for a distinctive new identifier before debugging the code. A server that was
  started before the edit may be serving a different directory.
- **Headless Chromium on macOS can crash on the bundled browser.** Use the Playwright cache build
  with SwiftShader software GL. Details in `references/verification.md`.

## Reference Files

Load only what the task needs.

| File | Contents |
|------|----------|
| `references/scaffold.md` | HTML/CSS shell, control panel, loader, responsive camera, import map |
| `references/lighting.md` | Three-preset lighting rig, lerp-driven state machine, sky shader, color-space notes |
| `references/buildings.md` | Facade layering, signs, awnings, windows, doors, rooftop anatomy |
| `references/props.md` | Furniture, lamps, vehicles, laundry, vegetation, signage recipes |
| `references/animation.md` | Pedestrian factory, walk cycles, cloth, emissive flicker, orbit constraints |
| `references/textures.md` | Procedural canvas textures: signs, shop interiors, stripes, window glow |
| `references/palettes.md` | Tested palettes (warm, pink, cool night, monochrome) with hex values |
| `references/verification.md` | Headless capture script, checklist, common defects and their causes |
| `references/packaging.md` | esbuild single-file build, vendoring, offline verification |

## Bundled Assets

| Path | Purpose |
|------|---------|
| `assets/vendor/` | `three.module.js` + addons subset. Copy into every new project. |
| `scripts/verify.sh` | Headless screenshot capture for a local URL. |
| `scripts/package_single.sh` | Bundle a dev project into one double-clickable HTML file. |

## Delivery Checklist

Before handing off:

- [ ] Dev version loads with no console errors
- [ ] Single-file version opens standalone (no network)
- [ ] Every time × weather combination exercised once
- [ ] Screenshots reviewed at default camera, close-up, and mobile aspect
- [ ] No floating objects, no feet through floor, no walk paths through walls
- [ ] Bundle size reasonable (dioramas typically 500–700 KB single-file)
- [ ] Control panel reachable and legible on narrow screens
