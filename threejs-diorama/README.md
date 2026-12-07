# threejs-diorama

Build interactive 3D miniature diorama web scenes with Three.js — isometric or rotatable street
corners, cafés, shopfronts, rooftop terraces, rooms. Output is a self-contained HTML file that opens
offline with a double-click.

Based on a full production build of a multi-layer street-corner café diorama (facade detail,
rooftop terrace, animated pedestrians, day/night × weather state machine), distilled into a
repeatable workflow with the concrete failure modes documented.

---

![Dusk, the café diorama with the personal workspace annex](./screenshots/hero_dusk.jpg)

*Dusk. Built with this skill — day/night × weather state machine, animated pedestrians,
procedural textures, one offline HTML file.*

---

## What's in here

```
threejs-diorama/
├── SKILL.md                 # workflow + hard-won rules (load this first)
├── references/              # deep-dive docs, loaded on demand
│   ├── scaffold.md          # HTML/CSS shell, control panel, responsive camera
│   ├── lighting.md          # 3-preset rig, lerped state machine, sky shader
│   ├── buildings.md         # facade layering, signs, awnings, windows, rooftops
│   ├── props.md             # furniture, lamps, vehicles, laundry, vegetation
│   ├── animation.md         # pedestrians, walk cycles, cloth, emissive flicker
│   ├── textures.md          # procedural canvas textures
│   ├── palettes.md          # 4 tested palettes + matching lighting blocks
│   ├── verification.md      # headless capture, defect checklist, pixel sampling
│   └── packaging.md         # single-file build, vendoring, offline verification
├── scripts/
│   ├── verify.sh            # headless screenshot + error capture
│   └── package_single.sh    # dev project → one offline HTML file
└── assets/
    └── vendor/              # three.js + addons subset (no CDN needed)
```

## Requirements

- **Node.js 18+** — the capture script uses the global `WebSocket` and `fetch`
- **A Chromium binary** — the script auto-discovers one from:
  1. `$CHROME_PATH` (explicit override)
  2. the Playwright cache (`~/Library/Caches/ms-playwright/chromium-*/`, newest version wins)
  3. a system Chrome / Chromium on `PATH`
- **`npx`** — for `esbuild` during packaging (fetched on demand, no install step)
- **Python 3** — used for the small inline text-transform steps

Nothing else. No `package.json`, no `npm install`.

## Quick start

### Build a new diorama

1. Read `SKILL.md` for the workflow and the rules section.
2. Copy `assets/vendor/` into your project directory.
3. Follow the build order in `SKILL.md` (renderer → plinth → lighting → structures → detail → life
   → state machine → UI).
4. Serve and iterate:

   ```bash
   python3 -m http.server 8810 --bind 127.0.0.1
   ```

### Capture a screenshot

```bash
./scripts/verify.sh <url> <out.png> [time] [weather] [width] [height]

# examples
./scripts/verify.sh http://127.0.0.1:8810/index.html /tmp/night_rain.png night rain
./scripts/verify.sh http://127.0.0.1:8810/index.html /tmp/mobile.png day clear 390 844
```

Prints the saved path, whether the control panel was driven, which debug handles the scene
exposed, and any thrown exceptions:

```
saved    /tmp/night_rain.png
controls clicked
handles  {"scene":true,"camera":true,"controls":true}
errors   none
```

Override the browser explicitly when needed:

```bash
CHROME_PATH="/Applications/Google Chrome.app/Contents/MacOS/Google Chrome" \
  ./scripts/verify.sh http://127.0.0.1:8810/index.html /tmp/shot.png
```

### Package a single file

```bash
./scripts/package_single.sh <project-dir> [output-name.html]

# example
./scripts/package_single.sh ./my-diorama "雨夜咖啡.html"
```

The script extracts the module, bundles with esbuild, inlines everything into one HTML file, then
automatically serves it from an empty directory and screenshot-verifies it offline. Expected
output:

```
→ extracting module to src/main.js
→ bundling with esbuild
→ inlining into 雨夜咖啡.html
   雨夜咖啡.html  (570 KB)
→ verifying offline
saved    /tmp/diorama-solo-XXXXXX/shot.png
controls clicked
handles  {"scene":true,"camera":true,"controls":true}
errors   none
```

A bundle over 750 KB triggers a warning — almost always a debug global that defeated
tree-shaking (see `references/packaging.md`).

## Project layout a scene expects

`package_single.sh` assumes:

```
my-diorama/
├── index.html       # dev shell with <script type="module"> ... </script>
├── vendor/          # copied from this skill's assets/vendor/
├── src/             # created by the script
└── build/           # created by the script
```

If the project already keeps its module in `src/main.js` and loads it via
`<script type="module" src="...">`, extraction is skipped and packaging still works.

## The rules worth knowing before you start

These are the ones that cost the most time. Full list in `SKILL.md`.

- **Pick the palette before placing materials.** Retrofitting across 40+ hardcoded colors is far
  more expensive than choosing up front.
- **Custom shaders must output linear color.** Writing sRGB hex directly gets double-processed by
  tone mapping and reads washed out: `col = pow(col, vec3(2.2))`.
- **Map the sky gradient to the camera's visible range.** Under an orbit camera looking down, a sky
  sphere's `y` only spans about `[-0.85, -0.30]`; mapping `(y+0.85)/1.0` never reaches the top
  color and the sky renders flat gray.
- **Thin cloth is a box, not a plane.** `PlaneGeometry` disappears at grazing angles.
- **Attach children to the bone that moves them.** Shoes under legs, not under the root.
- **Rigid legs lift off the ground.** Compensate by sinking the body:
  `dip = legLen * (1 - cos(|angle|))`.
- **Everything overhead needs a load path.** Canopies and signs with only a thin beam read as
  floating.
- **Collision-check walk paths** against building AABBs before shipping.
- **Never `window.__THREE__ = THREE`.** It defeats tree-shaking and inflates the bundle ~30%.
- **When a change doesn't appear, `curl` the served HTML and grep for it first.** A stale static
  server pointing at another directory wastes more time than any rendering bug.

## Verification before delivery

- [ ] Dev version loads with no console errors
- [ ] Single-file version opens standalone (no network)
- [ ] Every time × weather combination exercised once
- [ ] Screenshots reviewed: default camera, close-up, mobile aspect
- [ ] No floating objects, no feet through the floor, no walk paths through walls
- [ ] Bundle 500–700 KB

`references/verification.md` has a defect table mapping each visible symptom to its likely cause.

## Notes

- All paths in `SKILL.md` are relative to the skill root.
- The vendored three.js is a subset — `three.module.js` plus the addons dioramas actually use.
  Prune further if a scene imports less.
- Scripts prefer `$TMPDIR` over a hardcoded `/tmp`, and auto-discover the Chromium build rather
  than pinning a version, so they work across machines and Playwright versions.
