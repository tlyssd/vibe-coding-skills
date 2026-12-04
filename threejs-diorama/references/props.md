# Props: Recipes for Diorama Furniture, Lamps, and Accents

Props are what make a diorama read as inhabited. Each recipe here is cheap (10–40 primitives) and
sized for a scene where a person is ~1.45 units tall.

## Scale Reference

Fix this first, then build everything relative to it.

| Thing | Height (units) |
|-------|----------------|
| Person | 1.45 |
| Desk / table | 0.72 |
| Chair seat | 0.44 |
| Door | 1.90 |
| Counter | 1.05 |
| Street lamp | 3.6 |
| Story (floor to floor) | 2.4 |

Units are arbitrary; consistency is not. If a desk is 0.72 tall everywhere, a 0.44 chair seat
will always look right next to it.

## Desk

```js
// top
box(1.74, 0.055, 0.62, topMat, cx, 0.72, FZ - hd + 0.43);
// modesty panel
box(1.74, 0.42, 0.04, panelMat, cx, 0.48, FZ - hd + 0.14);
// four thin metal legs
[[-1,-1],[1,-1],[-1,1],[1,1]].forEach(([sx, sz]) => {
  box(0.04, 0.72, 0.04, M.metal, cx + sx * 0.81, 0.36, zc + sz * 0.25);
});
// drawer pedestal with seams and pulls
box(0.40, 0.50, 0.50, panelMat, cx + 0.66, 0.37, zc);
[0.62, 0.86].forEach((dy) => box(0.36, 0.012, 0.02, darkMat, cx + 0.66, dy, zc + 0.26));
[0.74, 0.98].forEach((dy) => box(0.12, 0.022, 0.03, M.metal, cx + 0.66, dy, zc + 0.27));
```

The 1 cm seam lines and 2 cm pulls are what make it read as furniture rather than a slab. Do not
skip them.

## Monitor

```js
// base, column, bezel, emissive face
cyl(0.16, 0.18, 0.022, 12, M.metal, x, 0.76, z);
box(0.05, 0.24, 0.05, M.metal, x, 0.88, z);
box(0.92, 0.56, 0.04, bezelMat, x, 1.28, z);

const face = new THREE.Mesh(new THREE.PlaneGeometry(0.84, 0.48), screenMat);
face.position.set(x, 1.28, z + 0.025);

// "code lines" — a handful of thin bright strips
const lineMat = new THREE.MeshBasicMaterial({ color: 0xffd8e8, transparent: true, opacity: 0.55 });
for (let i = 0; i < 6; i++) {
  const w = 0.20 + (i % 3) * 0.12;
  const ln = new THREE.Mesh(new THREE.PlaneGeometry(w, 0.022), lineMat);
  ln.position.set(x - 0.42 + w/2 + (i % 2) * 0.05, 1.46 - i * 0.062, z + 0.028);
}
```

Screen lines are the highest-value-per-triangle detail on any desk. Six planes make it read as
"someone is working here".

## Laptop

```js
const nb = new THREE.Group();
// base slab
roundedBox(0.62, 0.028, 0.44, 0.02, shellMat, 0, 0.014, 0, nb);
// keyboard well
box(0.50, 0.006, 0.30, keyWellMat, 0, 0.030, 0.02, nb);
// lid, tilted back
const lid = new THREE.Group();
lid.position.set(0, 0.030, -0.21);
lid.rotation.x = -0.28;
roundedBox(0.62, 0.40, 0.022, 0.015, shellMat, 0, 0.20, 0, lid);
const face = new THREE.Mesh(new THREE.PlaneGeometry(0.55, 0.34), screenMat);
face.position.set(0, 0.20, 0.014);
```

## Office Chair

```js
// gas cylinder
cyl(0.032, 0.032, 0.30, 10, M.metal, cx, 0.34, cz);
// five-star base: legs splayed outward, wheels at the tips
for (let i = 0; i < 5; i++) {
  const a = (i / 5) * Math.PI * 2 + 0.3;
  const leg = cyl(0.022, 0.022, 0.30, 6, M.metal,
    cx + Math.cos(a) * 0.13, 0.06, cz + Math.sin(a) * 0.13);
  leg.rotation.set(Math.cos(a) * 0.9, 0, -Math.sin(a) * 0.9);
  const wh = cyl(0.028, 0.028, 0.022, 8, M.metal,
    cx + Math.cos(a) * 0.26, 0.028, cz + Math.sin(a) * 0.26);
  wh.rotation.z = Math.PI / 2;
}
// seat, back (tilted), armrests
const seat = new THREE.Mesh(new THREE.BoxGeometry(0.44, 0.09, 0.42), seatMat);
seat.position.set(cx, 0.53, cz);
const back = box(0.42, 0.48, 0.07, seatMat, cx, 0.79, cz - 0.20);
back.rotation.x = -0.12;
```

## Bookshelf

Standing, **with side panels reaching the floor**. Shelves alone look like they float.

```js
const shelfY0 = 0.135, shelfH = 1.62, shelfD = 1.15, shelfW = 0.26;

// two side panels, floor to top
[-shelfD/2, shelfD/2].forEach((dz) => {
  box(shelfW, shelfH, 0.022, shelfMat, shelfX, shelfY0 + shelfH/2, zc + dz);
});
// back panel — on the WALL side, so it never hides the books from the viewer
box(0.02, shelfH, shelfD, backMat, shelfX + shelfW/2 - 0.01, shelfY0 + shelfH/2, zc);
// shelves
[0, 0.52, 1.04, shelfH - 0.03].forEach((dy) => {
  box(shelfW, 0.03, shelfD, shelfMat, shelfX, shelfY0 + dy, zc);
});
// books: varying widths and heights, packed against the back panel
[0.55, 1.07].forEach((baseY, si) => {
  let bz = zc - shelfD/2 + 0.06;
  for (let i = 0; i < 7; i++) {
    const bw = 0.055 + Math.random() * 0.035;
    const bh = 0.18 + Math.random() * 0.09;
    box(0.185, bh, bw, bookMat[(i + si) % bookMat.length],
      shelfX + 0.02, shelfY0 + baseY + 0.016 + bh/2, bz);
    bz += bw + 0.016;
  }
});
```

Randomized book widths and heights matter more than their colors — a perfectly regular row reads
as a texture, not as books.

## Coffee Table Set

Two tables and four chairs, for a terrace or plaza.

```js
// round table
cyl(0.30, 0.30, 0.045, 16, topMat, x, 0.72, z);
const rim = new THREE.Mesh(new THREE.TorusGeometry(0.30, 0.018, 6, 20), edgeMat);
rim.rotation.x = Math.PI / 2; rim.position.y = 0.72;
cyl(0.032, 0.032, 0.70, 8, M.metalDark, x, 0.36, z);
cyl(0.16, 0.16, 0.025, 12, M.metalDark, x, 0.014, z);

// tabletop dressing: cup + saucer + candle
cyl(0.038, 0.032, 0.075, 10, cupMat, x + 0.11, 0.78, z + 0.06);
cyl(0.060, 0.060, 0.012, 12, cupMat, x + 0.11, 0.744, z + 0.06);
const handle = new THREE.Mesh(
  new THREE.TorusGeometry(0.026, 0.008, 5, 10, Math.PI * 1.3), cupMat);
handle.position.set(x + 0.155, 0.775, z + 0.06);
handle.rotation.y = Math.PI / 2;
```

## String Lights

Shared emissive material, one bulb mesh reused.

```js
const bulbMat = new THREE.MeshStandardMaterial({
  color: 0xfff2cc, emissive: 0xffbe5e, emissiveIntensity: 1.6, roughness: 0.4,
});
const bulbGeo = new THREE.SphereGeometry(0.032, 8, 6);

// sag along a span
for (let i = 2; i < N - 1; i += 2) {
  const p = pts[i];
  const b = new THREE.Mesh(bulbGeo, bulbMat);
  b.position.set(p.x, p.y - 0.035, p.z);
  // short drop wire
  const drop = new THREE.Line(
    new THREE.BufferGeometry().setFromPoints([
      new THREE.Vector3(p.x, p.y, p.z),
      new THREE.Vector3(p.x, p.y - 0.035, p.z),
    ]),
    wireMat
  );
}
```

## Laundry Line

Two posts to the ground, a crossbar, cloth as **boxes** (never planes).

```js
const LAU = { z: -1.35, x0: 0.15, x1: 2.72, y: 3.75 };

// crossbar
const main = cyl(0.028, 0.028, LAU.x1 - LAU.x0, 8, poleMat);
main.rotation.z = Math.PI / 2;
main.position.set((LAU.x0 + LAU.x1) / 2, LAU.y, LAU.z);

// posts: from bar all the way to the ground, with foot plates
[LAU.x0, LAU.x1].forEach((x) => {
  cyl(0.034, 0.034, LAU.y, 8, poleMat, x, LAU.y / 2, LAU.z);
  box(0.15, 0.05, 0.15, M.metalDark, x, 0.025, LAU.z);
  const br = cyl(0.014, 0.014, 0.95, 6, poleMat, x, LAU.y - 0.3, LAU.z - 0.32);
  br.rotation.x = 0.95;
});

// cloth — BOX, not plane, so it survives grazing angles
const geo = new THREE.BoxGeometry(w, h, 0.022);
geo.translate(0, -h / 2, 0);         // hang from the top edge
```

## Vehicles

A delivery scooter, sized to a person:

```js
// wheels + hubs
[-0.62, 0.62].forEach((x) => {
  cyl(0.24, 0.24, 0.12, 14, tireMat, x, 0.24, 0);
  cyl(0.11, 0.11, 0.13, 10, M.metal, x, 0.24, 0);
});
// body, footboard, front shield, handlebar, mirrors, seat
box(0.86, 0.10, 0.36, bodyMat, -0.05, 0.42, 0);
box(0.50, 0.34, 0.40, bodyMat, -0.28, 0.66, 0);
// insulated delivery box — the identifying prop
box(0.62, 0.62, 0.56, boxMat, -0.62, 1.10, 0);
box(0.64, 0.03, 0.58, rimMat, -0.62, 1.30, 0);   // lid seam
```

## Vegetation

Three forms cover most needs:

```js
// Round tree: trunk + one large sphere + two offset smaller spheres
sphere(0.56, leafMat, 0, 1.16, 0);
sphere(0.34, leafMat, 0.36, 0.92, 0.14);
sphere(0.28, leafMat, -0.30, 0.98, -0.18);

// Conifer: trunk + two stacked cones
new THREE.ConeGeometry(0.50, 0.95, 9) at y=1.02
new THREE.ConeGeometry(0.36, 0.72, 9) at y=1.50

// Shrub: three thin stems with spheres at staggered heights
[[-0.16, 0.10], [0.14, -0.06], [0.02, 0.20]].forEach(([dx, dz], i) => {
  cyl(0.03, 0.04, 0.55 + i * 0.10, 6, trunkMat, dx, (0.55 + i * 0.10)/2, dz);
  sphere(0.30 + i * 0.04, leafMat, dx, 0.68 + i * 0.16, dz);
});
```

Use `flatShading: true` on foliage materials — low-poly leaves read better faceted than smooth.

## Small Accents

These cost almost nothing and dramatically raise perceived detail:

- **Cup + saucer + spoon** on any flat surface
- **Pen cup** with 3 tilted pens
- **Sticky notes** — 3–4 small planes rotated a few degrees off-axis
- **Pinboard** — a tan board, a frame, 4 colored notes, 4 tiny sphere pins
- **Potted plant** — cylinder pot + 3 icosahedron blobs
- **Doormat** — a flat box, slightly darker than the ground
- **Floor litter** — 12–14 tiny planes scattered on the pavement
- **Wall clock** — a thin disc + two thin bars for hands
- **Cat** — a sphere body, a smaller sphere head, two cone ears, a torus tail

## Materials: Flat vs Smooth

```js
// flat — foliage, rocks, low-poly stylization
new THREE.MeshStandardMaterial({ color, roughness: 0.95, flatShading: true })

// smooth — furniture, architecture, vehicles
new THREE.MeshStandardMaterial({ color, roughness: 0.85 })

// glass — windows, canopies
new THREE.MeshPhysicalMaterial({
  color: 0xbfd8e4, roughness: 0.1, metalness: 0,
  transparent: true, opacity: 0.42, transmission: 0.5,
})

// emissive — lamps, screens, signs
new THREE.MeshStandardMaterial({
  color: 0xfff2d0, emissive: 0xffdca0, emissiveIntensity: 1.4, roughness: 0.4,
})
```

Metal wants `metalness: 0.4–0.6` with `roughness: 0.5`; higher metalness without an environment
map renders black.

## Reuse Materials

Create a shared `M` object at the top and reference it. Dioramas easily reach 1000+ meshes; letting
each prop construct its own materials multiplies draw calls and GPU state changes for no visual
gain.

```js
const M = {
  wood:     new THREE.MeshStandardMaterial({ color: 0x8d6244, roughness: 0.88 }),
  woodDark: new THREE.MeshStandardMaterial({ color: 0x5c3f2c, roughness: 0.90 }),
  metal:    new THREE.MeshStandardMaterial({ color: 0x9aa2ab, roughness: 0.55, metalness: 0.55 }),
  cream:    new THREE.MeshStandardMaterial({ color: 0xfdf1dc, roughness: 0.90 }),
  glass:    new THREE.MeshPhysicalMaterial({ color: 0xa8c9d8, roughness: 0.08, transparent: true, opacity: 0.34 }),
};
```
