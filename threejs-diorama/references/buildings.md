# Buildings: Facade Anatomy and Detail

A diorama building reads as "real" through **layering**, not through polygon count. The single
biggest quality jump comes from adding horizontal bands that break the flat wall into zones.

## Vertical Hierarchy

Set up a single dimension object so every layer is positioned relative to it. Hardcoding Y values
is how facades end up with a sign floating above the roof.

```js
const CAFE = { x: -3.4, z: -0.9, w: 5.6, h: 5.15, d: 4.2 };
const FZ = CAFE.z + CAFE.d / 2;        // front wall plane — reuse everywhere
```

A well-proportioned two-story shopfront:

| Zone | Height range | What goes there |
|------|--------------|-----------------|
| Plinth (墙裙) | 0 – 0.34 | darker stone band, grounding the building |
| String course (腰线) | ~0.36 | thin protruding ledge, marks the base line |
| Shopfront glazing | 0.3 – 2.4 | window + frame + sill |
| Door | 0 – 1.9 | recessed, with its own frame and canopy |
| Awning | 2.4 – 2.9 | projecting, angled, with valance |
| Cornice (檐口) | h − 0.22 | protruding ledge under the roof |
| Sign band | below cornice | sign must not overlap either |
| Parapet (女儿墙) | h – h + 0.34 | roof edge wall, with coping |

Always compute the sign's top and the cornice's bottom and assert they do not overlap:

```
sign top  = signY + signH/2   must be <   corniceY
sign base = signY - signH/2   must be >   awning top
```

## Facade Layers

```js
// Plinth — a shallow slab proud of the wall
box(CAFE.w + 0.06, 0.34, 0.05, plinthMat, CAFE.x, 0.17, FZ + 0.028);

// String course
box(CAFE.w + 0.10, 0.055, 0.09, ledgeMat, CAFE.x, 0.36, FZ + 0.045);

// Cornice, plus a thin shadow line just beneath it
box(CAFE.w + 0.14, 0.10, 0.10, ledgeMat, CAFE.x, CAFE.h - 0.16, FZ + 0.05);
box(CAFE.w + 0.08, 0.02, 0.06, shadowMat, CAFE.x, CAFE.h - 0.22, FZ + 0.04);
```

The 2–4 cm projection is what catches light and creates the shadow line. Without it the bands are
invisible at grazing angles.

## Shopfront Glazing

Build the glass as a recessed plane inside a proud frame, not a plane on the wall surface.

```js
// Outer frame — four bars, proud of the wall
box(outerW, t, 0.16, frameMat, CAFE.x, FY + outerH/2, FZ + 0.055);
box(outerW, t, 0.16, frameMat, CAFE.x, FY - outerH/2, FZ + 0.055);
box(t, outerH, 0.16, frameMat, CAFE.x - outerW/2, FY, FZ + 0.055);
box(t, outerH, 0.16, frameMat, CAFE.x + outerW/2, FY, FZ + 0.055);

// Sill — wider, thinner, protruding further
box(outerW + 0.16, 0.07, 0.30, M.concrete, CAFE.x, FY - outerH/2 - 0.06, FZ + 0.13);

// Glass, slightly behind the frame face
box(glassW, glassH, 0.02, glassMat, CAFE.x, FY, FZ + 0.012);
```

Then divide it with mullions — three panes reads better than one big sheet:

```js
for (let i = 1; i < 3; i++) {
  const x = CAFE.x - glassW/2 + (glassW/3) * i;
  box(0.045, glassH, 0.06, frameMat, x, FY, FZ + 0.03);
}
box(glassW, 0.045, 0.06, frameMat, CAFE.x, FY + glassH/2 - 0.32, FZ + 0.03);  // transom
```

The glass itself is a dark material with an emissive canvas texture of the interior — see
`references/textures.md`. Do not use `MeshPhysicalMaterial` transmission for diorama windows; it
costs far more than the payoff and reads as blurry.

## Doors

A door is a small building of its own:

- Frame (slightly proud, darker)
- Leaf (recessed)
- Upper glass panel, emissive, revealing interior warmth
- Cross mullions over the glass
- Lower panel grooves (2–3 horizontal insets)
- Handle: a small sphere plus a short cylinder stem
- Door number plate above

```js
box(doorW + 0.16, doorH + 0.12, 0.10, frameMat, doorX, (doorH + 0.12)/2, doorZ + 0.04);
box(doorW, doorH, 0.07, leafMat, doorX, doorH/2, doorZ + 0.10);

const glass = new THREE.Mesh(
  new THREE.PlaneGeometry(doorW - 0.24, 0.82),
  new THREE.MeshStandardMaterial({
    color: 0xffcf8a, emissive: 0xffb870, emissiveIntensity: 0.7,
    roughness: 0.15, transparent: true, opacity: 0.85,
  })
);
glass.position.set(doorX, 1.30, doorZ + 0.145);
```

## Awnings

The flat-plane awning is the most common weak point. Build it from three parts:

1. **Sloped face** — the visible striped canvas
2. **Dark underside** — a second plane just below, darker. This is what creates the impression of
   fabric thickness.
3. **Valance** — the hanging edge. Make it scalloped by placing one small plane per stripe and
   alternating colors to match the stripes above.

```js
const awningTex = stripeTexture('#d9584a', '#fdf6ea', 9);
awningTex.repeat.set(3.4, 1);

const aw = new THREE.Mesh(new THREE.PlaneGeometry(awW, 1.08), awMat);
aw.rotation.x = -Math.PI/2 + 0.52;
aw.position.set(CAFE.x, 2.66, FZ + 0.42);

// underside — slightly darker, slightly lower
const under = new THREE.Mesh(new THREE.PlaneGeometry(awW, 1.02), underMat);
under.rotation.x = -Math.PI/2 + 0.52;
under.position.set(CAFE.x, 2.62, FZ + 0.41);

// scalloped valance: one small plane per stripe
const segW = awW / 12;
for (let i = 0; i < 12; i++) {
  const v = new THREE.Mesh(
    new THREE.PlaneGeometry(segW * 1.02, 0.26),
    new THREE.MeshStandardMaterial({
      color: i % 2 ? 0xfdf6ea : 0xd9584a,
      roughness: 0.85, side: THREE.DoubleSide,
    })
  );
  v.position.set(CAFE.x - awW/2 + segW * (i + 0.5), 2.34, FZ + 0.90);
  v.rotation.x = 0.06;
}
```

Add the load path: two diagonal support arms into the wall, a wall-mounted bracket at each, and a
front cross-beam. Without these, a projecting awning looks pasted on.

## Signs

Layer a sign rather than texturing one flat box:

1. **Backing board** (wood, with grain) — slightly larger than the text
2. **Inset panel** (light cream) — the field the text sits on
3. **Border** — a 1.5–3 px double line inside the panel
4. **Frame** — four bars wrapping the board, giving edge thickness
5. **Support** — a bottom beam plus two diagonal braces into the wall
6. **Lighting** — two small spot housings above, each with an emissive bulb sphere

```js
// frame: four bars slightly proud of the sign face
const fw = 0.09;
box(signW + fw*2, fw, 0.18, M.woodDark, bx, by + signH/2 + fw/2, bz);
box(signW + fw*2, fw, 0.18, M.woodDark, bx, by - signH/2 - fw/2, bz);
box(fw, signH + fw*2, 0.18, M.woodDark, bx - signW/2 - fw/2, by, bz);
box(fw, signH + fw*2, 0.18, M.woodDark, bx + signW/2 + fw/2, by, bz);

// bottom beam + braces: the load path
box(signW + 0.5, 0.10, 0.26, M.woodDark, bx, by - signH/2 - 0.16, bz);
[-1, 1].forEach((s) => {
  const br = cyl(0.022, 0.022, 0.42, 6, M.metalDark,
    bx + s * (signW/2 - 0.2), by - signH/2 - 0.34, bz + 0.10);
  br.rotation.x = 0.55;
});
```

**Text sharpness:** for a canvas-textured sign viewed at an angle, disable mipmaps or the
antialiased strokes smear into stripes:

```js
const t = new THREE.CanvasTexture(canvas);
t.colorSpace = THREE.SRGBColorSpace;
t.generateMipmaps = false;
t.minFilter = THREE.LinearFilter;
t.anisotropy = 8;
```

## Wall Lanterns

A lamp enclosed in a solid box emits nothing visible. Build it as an open cage:

```js
const cageW = 0.15, cageH = 0.20;
[[-1,-1], [-1,1], [1,-1], [1,1]].forEach(([ux, uz]) => {
  box(0.022, cageH, 0.022, postMat, lx + ux * cageW/2, cy, cz + uz * cageW/2);
});
box(cageW + 0.03, 0.022, cageW + 0.03, postMat, lx, cy + cageH/2, cz);
box(cageW + 0.03, 0.022, cageW + 0.03, postMat, lx, cy - cageH/2, cz);

// emissive core, slightly smaller than the cage
const bulb = new THREE.Mesh(
  new THREE.BoxGeometry(cageW - 0.06, cageH - 0.06, cageW - 0.06),
  lampGlassMat
);
bulb.position.set(lx, cy, cz);

// additive halo to sell the glow at distance
const halo = new THREE.Mesh(
  new THREE.SphereGeometry(0.11, 10, 8),
  new THREE.MeshBasicMaterial({
    color: 0xffcf8a, transparent: true, opacity: 0.24,
    blending: THREE.AdditiveBlending, depthWrite: false,
  })
);
```

## Rooftops

An empty roof looks unfinished from a 35° orbit angle. Add, in this order:

1. **Parapet** on all four sides + coping (a slightly wider cap).
2. **Deck surface** — a different material than the wall, slightly inset.
3. **Planters** — a box plus 3 icosahedron foliage blobs.
4. **Utilities** — water tank on legs, chimney with a cap.
5. **Optional terrace** — if usable, replace the front parapet with a railing so the space is
   legible from outside.

That last point matters: a solid front parapet hides a terrace completely. Replace it with a
low curb plus railing posts so the seating area is visible.

## Terrace Furniture

Two round tables and four chairs is enough to read as a seating area.

```js
// table: top disc, edge torus, single center post, disc foot
cyl(0.30, 0.30, 0.045, 16, topMat, x, 0.72, z, g);
const rim = new THREE.Mesh(new THREE.TorusGeometry(0.30, 0.018, 6, 20), edgeMat);
rim.rotation.x = Math.PI/2; rim.position.y = 0.72;
cyl(0.032, 0.032, 0.70, 8, M.metalDark, x, 0.36, z, g);
cyl(0.16, 0.16, 0.025, 12, M.metalDark, x, 0.014, z, g);

// chair: seat slab, two back posts, three back slats, four legs, seat cushion
box(0.34, 0.045, 0.34, chairMat, 0, 0.44, 0, g);
[-0.14, 0.14].forEach((dx) => {
  box(0.045, 0.42, 0.045, chairMat, dx, 0.65, -0.15, g).rotation.x = -0.08;
});
[0.50, 0.62, 0.74].forEach((hy) => {
  box(0.30, 0.055, 0.035, chairMat, 0, hy, -0.165, g).rotation.x = -0.08;
});
```

## String Lights Overhead

Keep the wire above head height and clear of canopies. Two runs read better than one:

```js
// longitudinal run: front-high to rear-higher, sagging in the middle
const yy = yA + (yB - yA) * tp - Math.sin(tp * Math.PI) * 0.16;

// transverse run along the eave: three repeated sags
const sag = Math.abs(Math.sin(tp * Math.PI * 3)) * 0.16;
```

Bulbs every other sample point, each on a 3–4 cm drop wire. Reuse one shared material.
