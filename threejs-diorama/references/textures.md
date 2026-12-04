# Procedural Canvas Textures

Canvas-drawn textures give dioramas readable signage and convincing interiors without any image
assets — everything stays inside the single HTML file.

## Setup

```js
function cvs(w, h) {
  const c = document.createElement('canvas');
  c.width = w; c.height = h;
  return c;
}

function tex(canvas, { mipmaps = true, aniso = 4 } = {}) {
  const t = new THREE.CanvasTexture(canvas);
  t.colorSpace = THREE.SRGBColorSpace;
  t.generateMipmaps = mipmaps;
  if (!mipmaps) t.minFilter = THREE.LinearFilter;
  t.anisotropy = aniso;
  return t;
}
```

Draw at 2–4× the final on-screen size. A sign that is 1.0 units wide at a 13-unit camera distance
occupies roughly 100 px; a 1024 px canvas gives crisp edges at maximum zoom.

## Sign Board

Layered: wood ground → inset cream panel → double border → title → subtitle → small ornaments.

```js
function signTexture() {
  const W = 1024, H = 320;
  const c = cvs(W, H);
  const ctx = c.getContext('2d');

  // wood ground
  const g = ctx.createLinearGradient(0, 0, 0, H);
  g.addColorStop(0, '#4a3b2b');
  g.addColorStop(0.5, '#33281c');
  g.addColorStop(1, '#241b13');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, W, H);

  // grain — irregular horizontal streaks
  ctx.globalAlpha = 0.14;
  for (let i = 0; i < 26; i++) {
    ctx.strokeStyle = i % 3 === 0 ? '#6b563d' : '#1a130d';
    ctx.lineWidth = 1 + Math.random() * 2;
    ctx.beginPath();
    const y = Math.random() * H;
    ctx.moveTo(0, y);
    for (let x = 0; x < W; x += 64) {
      ctx.lineTo(x, y + Math.sin(x * 0.01 + i) * 5);
    }
    ctx.stroke();
  }
  ctx.globalAlpha = 1;

  // inset panel
  ctx.fillStyle = '#f3e7d2';
  ctx.fillRect(52, 46, W - 104, H - 92);

  // panel inner shadow (top edge)
  const sh = ctx.createLinearGradient(0, 46, 0, 86);
  sh.addColorStop(0, 'rgba(120,98,72,.35)');
  sh.addColorStop(1, 'rgba(120,98,72,0)');
  ctx.fillStyle = sh;
  ctx.fillRect(52, 46, W - 104, 40);

  // double border
  ctx.strokeStyle = 'rgba(190,152,102,.85)';
  ctx.lineWidth = 3;
  ctx.strokeRect(66, 60, W - 132, H - 120);
  ctx.strokeStyle = 'rgba(190,152,102,.45)';
  ctx.lineWidth = 1.5;
  ctx.strokeRect(74, 68, W - 148, H - 136);

  // title
  ctx.fillStyle = '#3a2c1e';
  ctx.font = '700 128px "PingFang SC", "Microsoft YaHei", sans-serif';
  ctx.textAlign = 'center';
  ctx.textBaseline = 'middle';
  ctx.fillText('雨夜咖啡', W / 2, 146);

  // subtitle, letter-spaced uppercase
  ctx.fillStyle = 'rgba(102,78,52,.9)';
  ctx.font = '500 30px -apple-system, "Helvetica Neue", sans-serif';
  ctx.fillText('R A I N Y   N I G H T   C A F É', W / 2, 232);

  return tex(c);
}
```

Letter-spacing by literally inserting spaces between characters is the reliable way to get the
tracked-out look without relying on `ctx.letterSpacing` support.

**Sharpness at an angle:** pass `{ mipmaps: false, aniso: 8 }` for signage. Mipmapped thin strokes
smear into stripes at grazing angles, which reads as a rendering bug.

## Shop Interior (Window Texture)

A convincing window is not a flat color — it is a lit room seen through glass. Layer, back to front:

1. Dark interior gradient
2. Warm radial glow (the dominant light source)
3. Hanging lamps with light cones
4. Back-wall shelving with bottles
5. Counter surface with a highlight edge
6. Cups and equipment silhouettes
7. A human figure behind the counter

```js
function windowTexture(warm = '#ffcf8a') {
  const W = 512;
  const c = cvs(W, W);
  const ctx = c.getContext('2d');

  // interior base
  const g = ctx.createLinearGradient(0, 0, 0, W);
  g.addColorStop(0, '#3d3225');
  g.addColorStop(0.5, '#2a2118');
  g.addColorStop(1, '#171310');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, W, W);

  // dominant warm glow
  const rg = ctx.createRadialGradient(256, 210, 10, 256, 210, 320);
  rg.addColorStop(0, warm);
  rg.addColorStop(0.35, 'rgba(255,196,120,.5)');
  rg.addColorStop(0.7, 'rgba(255,170,90,.18)');
  rg.addColorStop(1, 'rgba(255,160,80,0)');
  ctx.fillStyle = rg;
  ctx.fillRect(0, 0, W, W);

  // pendant lamps: wire, shade, bulb bloom
  [120, 256, 392].forEach((x, i) => {
    const ly = 92 + (i === 1 ? 12 : 0);
    ctx.strokeStyle = 'rgba(60,45,30,.8)';
    ctx.lineWidth = 2;
    ctx.beginPath(); ctx.moveTo(x, 0); ctx.lineTo(x, ly); ctx.stroke();

    ctx.fillStyle = '#2c2218';
    ctx.beginPath();
    ctx.moveTo(x - 26, ly + 26); ctx.lineTo(x + 26, ly + 26);
    ctx.lineTo(x + 15, ly);      ctx.lineTo(x - 15, ly);
    ctx.closePath(); ctx.fill();

    const bg = ctx.createRadialGradient(x, ly + 28, 2, x, ly + 28, 42);
    bg.addColorStop(0, 'rgba(255,244,214,1)');
    bg.addColorStop(0.4, 'rgba(255,206,140,.75)');
    bg.addColorStop(1, 'rgba(255,190,110,0)');
    ctx.fillStyle = bg;
    ctx.fillRect(x - 45, ly - 15, 90, 90);
  });

  // back-wall shelving + bottles
  ctx.fillStyle = 'rgba(26,20,14,.88)';
  for (let i = 0; i < 3; i++) ctx.fillRect(48, 296 + i * 62, 186, 10);
  ctx.fillStyle = 'rgba(120,96,66,.9)';
  for (let r = 0; r < 3; r++) {
    for (let i = 0; i < 5; i++) {
      ctx.fillRect(56 + i * 35, 296 + r * 62 - 22, 14, 22);
    }
  }

  // counter with highlight edge
  ctx.fillStyle = '#3a2c1e';
  ctx.fillRect(40, 372, 432, 26);
  ctx.fillStyle = 'rgba(255,214,150,.22)';
  ctx.fillRect(40, 372, 432, 5);

  // cups
  ctx.fillStyle = 'rgba(40,30,20,.85)';
  [96, 150, 300, 356].forEach((x) => {
    ctx.beginPath();
    ctx.moveTo(x, 372); ctx.lineTo(x + 20, 372);
    ctx.lineTo(x + 16, 340); ctx.lineTo(x + 4, 340);
    ctx.closePath(); ctx.fill();
  });

  // figure behind the counter
  ctx.fillStyle = 'rgba(22,17,13,.78)';
  ctx.beginPath(); ctx.ellipse(132, 300, 22, 24, 0, 0, Math.PI * 2); ctx.fill();
  ctx.fillRect(110, 318, 44, 56);

  return tex(c);
}
```

Apply it as both `map` and `emissiveMap` so the interior appears lit at night:

```js
const glassMat = new THREE.MeshStandardMaterial({
  color: 0x2a2520, roughness: 0.1, metalness: 0.12,
  map: winTex, emissive: 0xffb066, emissiveMap: winTex, emissiveIntensity: 0.5,
  transparent: true, opacity: 0.97,
});
```

## Stripes

Used for awnings, parasols, and carts.

```js
function stripeTexture(a = '#e8654f', b = '#fdf6ec', n = 7) {
  const W = 512, H = 64;
  const c = cvs(W, H);
  const ctx = c.getContext('2d');
  const sw = W / n;
  for (let i = 0; i < n; i++) {
    ctx.fillStyle = i % 2 ? a : b;
    ctx.fillRect(i * sw, 0, sw + 1, H);
  }
  return tex(c);
}

// set repeat to match the real proportions
awningTex.repeat.set(3.4, 1);
```

Alternate colors every other band — a single-color awning with a border reads as a tarp.

## Soft Dot (Particles)

For rain and snow.

```js
function dotTexture() {
  const c = cvs(64, 64);
  const ctx = c.getContext('2d');
  const g = ctx.createRadialGradient(32, 32, 0, 32, 32, 32);
  g.addColorStop(0, 'rgba(255,255,255,1)');
  g.addColorStop(0.4, 'rgba(255,255,255,.7)');
  g.addColorStop(1, 'rgba(255,255,255,0)');
  ctx.fillStyle = g;
  ctx.fillRect(0, 0, 64, 64);
  return tex(c);
}
```

## Chalkboard

A dark green-black board with chalk text, a divider rule, and a price.

```js
const cx = ct.getContext('2d');
cx.fillStyle = '#28302c'; cx.fillRect(0, 0, 128, 160);
cx.fillStyle = 'rgba(240,238,225,.9)';
cx.font = '600 22px "PingFang SC", sans-serif';
cx.textAlign = 'center';
cx.fillText('今日', 64, 44);
cx.fillText('热拿铁', 64, 78);
cx.strokeStyle = 'rgba(240,238,225,.7)';
cx.beginPath(); cx.moveTo(28, 96); cx.lineTo(100, 96); cx.stroke();
cx.font = '500 18px sans-serif';
cx.fillText('¥28', 64, 126);
```

Chalk has no anti-aliasing in reality — a slightly low-opacity fill (`0.9` rather than `1`) reads
more like chalk than pure white does.

## Small Hanging Tag

For a logo plaque or menu tag, a 96×66 canvas is plenty.

```js
const ct = cvs(96, 66);
const cx = ct.getContext('2d');
cx.fillStyle = '#6d4f36'; cx.fillRect(0, 0, 96, 66);
cx.strokeStyle = 'rgba(245,232,208,.9)';
cx.lineWidth = 2.5;
// a cup silhouette: body, handle, steam
cx.beginPath();
cx.moveTo(30, 26); cx.lineTo(34, 46); cx.lineTo(56, 46); cx.lineTo(60, 26);
cx.stroke();
cx.beginPath(); cx.arc(62, 34, 7, -Math.PI/2, Math.PI/2); cx.stroke();
cx.beginPath(); cx.moveTo(40, 20); cx.quadraticCurveTo(44, 15, 40, 10); cx.stroke();
cx.beginPath(); cx.moveTo(50, 20); cx.quadraticCurveTo(54, 15, 50, 10); cx.stroke();
```

## Cost Notes

Each canvas texture occupies GPU memory proportional to its pixel count. Keep them modest:

| Use | Canvas size |
|-----|-------------|
| Sign | 1024×320 |
| Shop interior | 512×512 |
| Stripes | 512×64 |
| Small tag / icon | 96×66 – 192×128 |
| Particle dot | 64×64 |

A diorama typically uses 5–8 canvas textures totaling under 3 MB — negligible next to the
geometry.

Reuse textures across meshes wherever the pattern repeats (one stripe texture serves the awning,
parasols, and cart).
