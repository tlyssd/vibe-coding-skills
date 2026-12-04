# Animation: Pedestrians, Cloth, Emissives

Dioramas feel alive because a few things move. Keep the budget small — 6–10 animated entities is
plenty, and each one can be cheap.

## Pedestrian Factory

One factory, parameterized by coat/pants/skin/hair color, scale, umbrella, and an optional walk
path. Everything else derives from those.

```js
const pedestrians = [];

function makePerson(o) {
  const {
    x = 0, z = 0, rotY = 0, scale = 1,
    coat = 0x4a5a6e, pants = 0x2f3540, skin = 0xe9c6a4, hair = 0x2b241e,
    umbrellaColor = 0x8fa8c4,
    walk = null,           // { axis:'x'|'z', from, to, speed }
  } = o;

  const g = new THREE.Group();
  g.position.set(x, 0, z);
  g.rotation.y = rotY;
  g.scale.setScalar(scale);
  world.add(g);

  // ... materials ...

  // Legs: pivot at the hip. Geometry is translated down so the leg hangs
  // from the pivot rather than being centered on it.
  const legL = box(0.13, 0.60, 0.15, pantsMat, -0.10, 0.32, 0, g);
  const legR = box(0.13, 0.60, 0.15, pantsMat,  0.10, 0.32, 0, g);
  legL.geometry.translate(0, -0.30, 0); legL.position.y = 0.62;
  legR.geometry.translate(0, -0.30, 0); legR.position.y = 0.62;

  // Shoes are CHILDREN OF THE LEG. This is not optional.
  // In the leg's local space the sole is at y = -0.60, shoe height 0.08,
  // so the shoe center sits at -0.56.
  const shoeL = box(0.14, 0.08, 0.23, shoeMat, 0, -0.56, 0.035, legL);
  const shoeR = box(0.14, 0.08, 0.23, shoeMat, 0, -0.56, 0.035, legR);
  shoeL.rotation.x = -0.06;    // toe up slightly
  shoeR.rotation.x = -0.06;

  // ... torso, arms, head ...

  const person = { group: g, legL, legR, armL, armR, head, torso, walker: null };
  pedestrians.push(person);
  return person;
}
```

## Walk Paths

A walker oscillates along one axis. Store a normalized parameter `u ∈ [0,1]` and a direction, so
speed is expressed in world units per second regardless of path length.

```js
walker = {
  axis, from, to,
  speed: walk.speed || 0.85,
  u: Math.random(),                       // stagger start positions
  dir: Math.random() > 0.5 ? 1 : -1,
  len: Math.abs(walk.to - walk.from),
};
```

Per frame:

```js
// Use rawDt (clamped high, ~0.4) — a tight 0.05 clamp makes walkers crawl
// on low-FPS or software-rendered machines.
const step = (w.speed * dtReal) / w.len;
w.u += step * w.dir;
if (w.u >= 1) { w.u = 1; w.dir = -1; }
if (w.u <= 0) { w.u = 0; w.dir =  1; }

const pos = w.from + (w.to - w.from) * w.u;
if (w.axis === 'x') p.group.position.x = pos;
else                p.group.position.z = pos;
```

## Facing Direction

The figure's face is local `+Z`. To point it down the travel axis:

```js
function faceRot(dir, axis) {
  if (axis === 'x') return dir > 0 ? Math.PI / 2 : -Math.PI / 2;
  return dir > 0 ? 0 : Math.PI;
}
```

Do **not** compose this as `base + (dir > 0 ? π/2 : -π/2)` where `base` is already the axis
rotation — that stacks the quarter-turns and leaves X-axis walkers facing 180° away.

Smooth the turn so reversals do not snap:

```js
const targetRot = faceRot(w.dir, w.axis);
let diff = targetRot - p.group.rotation.y;
while (diff >  Math.PI) diff -= Math.PI * 2;
while (diff < -Math.PI) diff += Math.PI * 2;
p.group.rotation.y += diff * Math.min(dtReal * 4, 1);
```

## The Leg-Lift Problem

A leg is a rigid box rotating about the hip. Any rotation lifts the foot off the ground along an
arc — the foot describes a circle, so its height rises by `legLen * (1 - cos θ)`.

Two things go wrong if you ignore this:

1. Both feet float when the legs are spread.
2. Compensating by moving the *shoe* upward is a trap: it breaks the foot away from the ankle,
   and looks like a detached boot.

The correct fix is to sink the **whole body** by the same amount the arc lifted the foot:

```js
const LEG_LEN = 0.60;
const legAngle = sw * 0.42;              // ±0.42 rad ≈ ±24°
p.legL.rotation.x =  legAngle;
p.legR.rotation.x = -legAngle;

const dip = LEG_LEN * (1 - Math.cos(Math.abs(legAngle)));
p.group.position.y = -dip;               // body drops, feet stay planted
```

This is a real effect — a walking human's center of mass does drop when the legs spread — so it
also reads as more natural than a constant-height glide.

Arms swing opposite the legs, but at a reduced amplitude, and the umbrella arm stays fixed
(it is holding the handle):

```js
if (!p.umbGroup) {
  p.armL.rotation.x =  sw * 0.50;
  p.armR.rotation.x = -sw * 0.50;
} else {
  p.armL.rotation.x =  sw * 0.44;        // only the free arm swings
}
```

## Standing Idle

Static figures still need a sign of life. Breathing plus a very slow sway is enough and costs
almost nothing:

```js
const breathe = Math.sin(t * 1.5 + p.phase) * 0.008;
p.torso.position.y = 0.92 + breathe;
p.head.position.y  = 1.34 + breathe * 1.2;
p.group.rotation.z = Math.sin(t * 0.7 + p.phase) * 0.012;
```

## Cloth

Hanging cloth (laundry, banners) swings with a gust term so it is not perfectly periodic:

```js
const gust = 0.6 + Math.sin(t * 0.42) * 0.4 + Math.sin(t * 1.7) * 0.12;
cloth.rotation.x = Math.sin(t * 1.5 + i * 0.9) * 0.045 * gust;
cloth.rotation.y = Math.sin(t * 1.05 + i * 1.4) * 0.03 * gust;
```

When cloth gets wet it should swing *less* (heavier) and read darker:

```js
const heaviness = 1 - cloth.wetness * 0.55;
cloth.rotation.x = Math.sin(t * 1.5 + i) * 0.045 * gust * heaviness;
```

### Wetness as a lerped color pair

Store the dry and wet colors per item; never recompute the wet color per frame.

```js
function wetVariant(hex) {
  const c = new THREE.Color(hex);
  const hsl = {}; c.getHSL(hsl);
  // Wet fabric darkens markedly and gains a little saturation;
  // lowering saturation instead makes it look dusty, not wet.
  c.setHSL(hsl.h, Math.min(1, hsl.s * 1.05), Math.max(0.05, hsl.l * 0.42));
  return c;
}
```

Drive wetness toward a target with exponential smoothing so it is frame-rate independent:

```js
const target = raining ? Math.min(1, rainAmount * 1.15) : 0;
const k = 1 - Math.exp(-(target > 0.02 ? 0.55 : 0.16) * dtRaw);  // wet fast, dry slow
item.wetness += (target - item.wetness) * k;
item.mat.color.copy(item.dry).lerp(item.wet, item.wetness);
item.mat.roughness = 0.92 - item.wetness * 0.16;
```

## Emissive Flicker

Cheap, effective, and needs no geometry.

**Candle** — two sine waves at incommensurate frequencies:

```js
const flick = 0.75 + Math.sin(t * 7.5 + i * 2.1) * 0.18 + Math.sin(t * 13 + i) * 0.07;
candleMat.emissiveIntensity = 0.4 + windowGlow * 0.75 * flick;
candleLight.intensity       = (0.15 + windowGlow * 0.5) * flick;
flame.scale.set(1 + Math.sin(t * 9 + i) * 0.12, 1 + Math.cos(t * 11 + i) * 0.18, 1);
```

**String lights** — a shared breathing term plus per-bulb scale jitter. Do not give each bulb its
own material; scale the mesh instead, otherwise you multiply draw calls for an imperceptible gain.

```js
bulbMat.emissiveIntensity = base * (0.96 + Math.sin(t * 1.1) * 0.04);
bulbs.forEach((b, i) => b.scale.setScalar(0.9 + Math.sin(t * 2.2 + i * 1.7) * 0.1));
```

**Vehicle tail light** — a periodic state cycle reads as activity:

```js
const cycle = t % 14;                                   // 14s loop
const pulse = cycle < 6
  ? ((Math.sin(t * 9) > 0 ? 1 : 0.12) * (0.65 + Math.sin(t * 1.4) * 0.35))  // delivering: fast blink
  : (0.25 + Math.sin(t * 1.8) * 0.1);                                       // parked: gentle breathing
tailMat.emissiveIntensity = base + pulse * (0.6 + windowGlow * 1.8);
tailLight.intensity       = windowGlow > 0.5 ? pulse * 2.4 : 0;
```

**Screen** — a rare dropped frame sells "this machine is working":

```js
const flick = Math.sin(t * 7.3) > 0.985 ? 0.7 : 1;
screenMat.emissiveIntensity = (0.55 + windowGlow * 0.5) * flick;
```

## Weather Particles

Two counter-rotating point clouds are enough for rain and snow. Swap the material's texture and
fall speed rather than rebuilding geometry.

```js
// rain: elongated streak texture, fast fall, slight horizontal drift
// snow: soft round dot texture, slow fall, sinusoidal drift
positions[i * 3 + 1] -= speed * dt;
if (positions[i * 3 + 1] < 0) positions[i * 3 + 1] = height;   // recycle to top
```

Keep the count in the low thousands and the bounding box tight to the diorama; the particles are
decoration, not simulation.

## Path Validation

Before shipping, sample each path and test against every structure's AABB. This catches the most
embarrassing class of bug — pedestrians walking through walls — in milliseconds.

```js
const structures = [{ x0, x1, z0, z1, name }, /* ... */];

walkers.forEach((w) => {
  for (let k = 0; k <= 10; k++) {
    const v = w.from + (w.to - w.from) * (k / 10);
    const x = w.axis === 'x' ? v : w.group.position.x;
    const z = w.axis === 'x' ? w.group.position.z : v;
    structures.forEach((s) => {
      if (x > s.x0 && x < s.x1 && z > s.z0 && z < s.z1) {
        console.warn('path intersects', s.name, { x, z });
      }
    });
  }
});
```

Also verify the path stays inside the plinth footprint and inside any walkable band (sidewalk,
plaza). A path that exits the base looks like a bug even though nothing crashed.
