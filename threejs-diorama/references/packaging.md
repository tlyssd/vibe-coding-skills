# Packaging: Single-File Offline Delivery

Deliver two artifacts: a dev version that loads modules from `vendor/`, and a single HTML file that
opens with a double-click and no network.

## Step 1 — Convert the Module

The dev `index.html` inlines `src/main.js` as a `<script type="module">` block for convenience
during development. Before bundling, extract it and rewrite the import specifiers to relative
paths, because esbuild resolves `three` through the alias flag, not through an import map.

```python
import re

html = open('index.html').read()
js = re.search(r'<script type="module">(.*?)</script>', html, re.S).group(1)

js = js.replace("from 'three/addons/", "from '../vendor/addons/")
js = js.replace("from 'three'", "from '../vendor/three.module.js'")

open('src/main.js', 'w').write(js)
```

If the project already keeps the module in `src/main.js` and references it with
`<script type="module" src="./src/main.js">`, this step is a no-op — skip it.

## Step 2 — Bundle

```bash
npx --yes esbuild@0.21.5 src/main.js \
  --bundle \
  --format=iife \
  --minify \
  --log-limit=3 \
  --alias:three=./vendor/three.module.js \
  --outfile=build/bundle.js
```

Flag notes:

- `--format=iife` wraps everything in an immediately-invoked function expression so the single file
  needs no `type="module"` and therefore no server.
- `--alias:three=./vendor/three.module.js` is what makes the bare `three` specifier resolve without
  an import map. It must match the path used inside `src/main.js`; if `main.js` was rewritten in
  step 1 to relative paths, the alias is redundant but harmless.
- `--minify` drops the bundle to roughly 500–600 KB with three.js included.

Typical output: `build/bundle.js  570.0kb`.

## Step 3 — Inline into the HTML

```python
import re

html = open('index.html').read()
bundle = open('build/bundle.js').read()

# drop the dev-only script tags
html = re.sub(r'<script type="importmap">.*?</script>\s*', '', html, flags=re.S)
html = re.sub(r'<script type="module">.*?</script>\s*', '', html, flags=re.S)
html = re.sub(r'<script type="module" src="[^"]*"></script>\s*', '', html, flags=re.S)

html = html.replace('</body>', '<script>\n' + bundle + '\n</script>\n</body>')

open('scene.html', 'w').write(html)
```

Name the output with the scene's title so the file is identifiable when downloaded — e.g.
`雨夜咖啡.html`.

## Step 4 — Verify Offline

Serve it from an otherwise-empty directory and capture a screenshot. See
`references/verification.md` for the capture script.

```bash
mkdir -p /tmp/solo && cp 雨夜咖啡.html /tmp/solo/t.html
cd /tmp/solo && python3 -m http.server 8820 --bind 127.0.0.1
node capture.mjs http://127.0.0.1:8820/t.html /tmp/solo.png night clear
```

Expected: `errors: none`, or at most a `Network.loadingFailed` for `favicon.ico`.

## Size Budget

| Content | Approximate |
|---------|-------------|
| three.js core (minified, tree-shaken) | ~480 KB |
| OrbitControls + postprocessing addons | ~30 KB |
| Scene code | ~40 KB |
| Canvas textures | 0 KB (generated at runtime) |
| **Total** | **~550 KB** |

If the file exceeds ~750 KB, something is being bundled that should not be.

### The tree-shaking trap

Exposing the whole namespace defeats tree-shaking:

```js
window.__THREE__ = THREE;   // DON'T — pulls in everything, +30% bundle
```

The bundler can no longer prove which exports are unused, so it keeps them all. Expose only the
specific objects needed for debugging:

```js
window.__camera   = camera;
window.__controls = controls;
window.__scene    = scene;
window.__renderer = renderer;
```

Verify by watching the bundle size after adding any debug global. A jump from ~570 KB to ~740 KB is
this exact mistake.

## Vendoring

Never reference a CDN. Copy the addons subset the project actually needs; the full three.js
addons tree is several megabytes.

```
vendor/
├── three.module.js
└── addons/
    ├── controls/
    │   └── OrbitControls.js
    ├── postprocessing/
    │   ├── EffectComposer.js
    │   ├── RenderPass.js
    │   ├── ShaderPass.js
    │   ├── MaskPass.js
    │   ├── Pass.js
    │   ├── OutputPass.js
    │   ├── SMAAPass.js
    │   └── UnrealBloomPass.js
    └── shaders/
        ├── CopyShader.js
        ├── OutputShader.js
        ├── LuminosityHighPassShader.js
        └── VignetteShader.js
```

Total ~1.4 MB on disk, of which only the imported modules end up in the bundle.

Copy `assets/vendor/` from this skill as the starting point, then prune what the scene does not
import.

## Directory Layout

```
project/
├── index.html          # dev: import map + module block, or module src
├── src/main.js         # extracted module (generated in step 1)
├── vendor/             # three.js + addons
├── build/bundle.js     # esbuild output
└── 场景名.html          # single-file deliverable
```

Check in `index.html`, `src/`, and `vendor/`. `build/` is disposable.

## Rebuild Command (one line)

Once the layout is stable, keep the whole pipeline in a single shell command so rebuilds are
trivial:

```bash
python3 -c "
import re
h=open('index.html').read()
j=re.search(r'<script type=\"module\">(.*?)</script>',h,re.S).group(1)
j=j.replace(\"from 'three/addons/\",\"from '../vendor/addons/\").replace(\"from 'three'\",\"from '../vendor/three.module.js'\")
open('src/main.js','w').write(j)
" && npx --yes esbuild@0.21.5 src/main.js --bundle --format=iife --minify \
  --alias:three=./vendor/three.module.js --outfile=build/bundle.js 2>&1 | tail -2 && python3 -c "
import re
h=open('index.html').read(); b=open('build/bundle.js').read()
h=re.sub(r'<script type=\"importmap\">.*?</script>\s*','',h,flags=re.S)
h=re.sub(r'<script type=\"module\">.*?</script>\s*','',h,flags=re.S)
h=h.replace('</body>','<script>\n'+b+'\n</script>\n</body>')
open('场景名.html','w').write(h)
print('KB', round(len(h)/1024))
"
```

## Delivering

Present both files. The single file is the one a user can actually open; the dev version is for
further editing.

- Single file: double-clickable, shareable, works offline
- Dev version: needs a local server for the import map to resolve module specifiers

When presenting, name the concrete files and state the bundle size, so the user knows what they
received.
