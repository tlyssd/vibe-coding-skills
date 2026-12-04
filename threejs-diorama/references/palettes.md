# Tested Palettes

Each palette below has been used in a working diorama. Values are sRGB hex, already compensated for
ACES desaturation. Pair each with the matching three-preset lighting block.

## Choosing a Palette

Pick **one** dominant temperature and let everything live inside it. The failure mode is mixing
warm walls with cool props and neutral ground — that reads as "no art direction" rather than as
variety.

Structure every palette in four tiers:

| Tier | Role | Share of screen |
|------|------|-----------------|
| Ground | large, low-contrast, desaturated | ~40% |
| Structures | mid-tone, the subject | ~30% |
| Accents | saturation, small area | ~15% |
| Emissive | light sources | ~5% |

If accents exceed ~20% of the frame the scene looks garish; if emissives exceed ~15% it looks
blown out.

---

## Warm / Cream (日间暖米)

The default. Reads as afternoon sunlight on old stucco.

```js
const WARM = {
  // ground
  ground:      '#e8ddcb',
  road:        '#9a948c',
  sidewalk:    '#f0dfe4',

  // structures
  stuccoLight: '#f2e8da',
  stuccoWarm:  '#efdcc6',
  cream:       '#fdf1dc',
  concrete:    '#cfc8bd',
  concreteDark:'#b3aaa0',

  // wood
  wood:        '#8d6244',
  woodDark:    '#5c3f2c',
  woodLight:   '#d9b492',

  // accents
  red:         '#d85a49',
  green:       '#7fa86a',
  terracotta:  '#c98d6a',
  butter:      '#e8cf9a',

  // metal / fixtures
  metal:       '#9aa2ab',
  metalDark:   '#5b6570',
};
```

Lighting:

```js
day: {
  skyTop: '#a8cfe0', skyBottom: '#fff2db', fog: '#f4e4cd', fogD: 0.006,
  sunColor: '#ffd79a', sunInt: 4.1, sunPos: [11, 15, 10],
  hemiSky: '#ffe0b8', hemiGround: '#d8c4a2', hemiInt: 0.90,
  ambColor: '#ffe7c4', ambInt: 0.36,
  exposure: 1.10, bloom: 0.06,
  windowGlow: 0.10, lampInt: 0, signGlow: 0.08,
  groundTint: '#e8ddcb', roadTint: '#9a948c',
}
```

Evening variant — pull exposure down and let the emissives carry the scene:

```js
dusk: {
  skyTop: '#a68fc0', skyBottom: '#ffb277', fog: '#eeb287', fogD: 0.023,
  sunColor: '#ff9a45', sunInt: 2.1, sunPos: [-11, 4.6, 8],
  hemiSky: '#ffb377', hemiGround: '#9a7052', hemiInt: 0.56,
  ambColor: '#ffae6a', ambInt: 0.28,
  exposure: 0.92, bloom: 0.52,
  windowGlow: 0.85, lampInt: 8, signGlow: 0.60,
  groundTint: '#d8c3ad', roadTint: '#8a8288',
}
```

---

## Pink / Pastel (粉色系)

Soft, editorial, high-key. Needs a firmer hand on the night preset than warm palettes do — see the
note at the end.

```js
const PINK = {
  ground:      '#f0dfe4',
  road:        '#a8979f',
  sidewalk:    '#f0dfe4',

  stuccoLight: '#fae4ec',
  stuccoWarm:  '#f7dce6',
  cream:       '#ffeaf1',
  concrete:    '#e0d0d8',
  concreteDark:'#c4b0bc',

  wood:        '#a8748a',
  woodDark:    '#6e4258',
  woodLight:   '#d9b4c8',

  red:         '#e06a8e',
  green:       '#8fb87a',
  terracotta:  '#d488a2',
  butter:      '#f2c8da',
  lav:         '#c0b6d4',
};
```

Stripes become rose-on-cream rather than red-on-white:

```js
awningTex = stripeTexture('#e0688e', '#fff0f6', 9);
parasolTex = stripeTexture('#d96a90', '#fff0f5', 10);
```

Lighting:

```js
day: {
  skyTop: '#c9a8d8', skyBottom: '#ffe4ec', fog: '#f6dfe6', fogD: 0.006,
  sunColor: '#ffd0dc', sunInt: 3.9, sunPos: [11, 15, 10],
  hemiSky: '#ffdcea', hemiGround: '#d8bcc8', hemiInt: 0.92,
  ambColor: '#ffe2ec', ambInt: 0.40,
  exposure: 1.10, bloom: 0.07,
  windowGlow: 0.12, lampInt: 0, signGlow: 0.10,
  groundTint: '#f0dfe4', roadTint: '#a8979f',
}

dusk: {
  skyTop: '#8f6ba8', skyBottom: '#ffa8c0', fog: '#e8a2b8', fogD: 0.023,
  sunColor: '#ff9ab4', sunInt: 2.2, sunPos: [-11, 4.6, 8],
  hemiSky: '#ffb4cc', hemiGround: '#9a6a7a', hemiInt: 0.60,
  ambColor: '#ffb0c8', ambInt: 0.32,
  exposure: 0.95, bloom: 0.56,
  windowGlow: 0.95, lampInt: 8, signGlow: 0.70,
  groundTint: '#e0c2cc', roadTint: '#94808a',
}

night: {
  skyTop: '#2a1c38', skyBottom: '#5e3654', fog: '#291a28', fogD: 0.030,
  sunColor: '#c48cae', sunInt: 0.34, sunPos: [-9, 11, -7],
  hemiSky: '#34203a', hemiGround: '#160f18', hemiInt: 0.16,
  ambColor: '#3e2038', ambInt: 0.10,
  exposure: 1.08, bloom: 0.78,
  windowGlow: 2.5, lampInt: 6.5, signGlow: 1.35,
  groundTint: '#4e3a48', roadTint: '#28202a',
}
```

### Why pink night needs extra work

Pastel and pink materials stay luminous after you darken ambient light, because they have high
base lightness and ACES preserves highlight. Adjust these **together**:

1. `hemiInt` 0.24 → 0.16, `ambInt` 0.14 → 0.10
2. `groundTint` → a genuinely dark value (`#4e3a48`), not just a darker pastel
3. `roadTint` → near-black (`#28202a`)
4. Street lamp `lampInt` down (9 → 6.5) **and** its light's decay radius narrowed (7.5 → 6.0)

Point 4 matters most and is counterintuitive: a wide pool from each lamp keeps the whole ground
plane lit, so material darkening has little visible effect.

---

## Cool Night / Urban (冷调夜色)

For rain, neon, and moodier dioramas.

```js
const COOL_NIGHT = {
  ground:      '#8b8f9c',
  road:        '#4d515c',
  sidewalk:    '#b8bdc8',

  stuccoLight: '#c8ccd6',
  stuccoWarm:  '#b8bcc8',
  concrete:    '#a8adb8',
  concreteDark:'#8a8f9a',

  wood:        '#5a4a42',
  woodDark:    '#3a3028',

  red:         '#c9554a',
  green:       '#6d8a68',
  metal:       '#8a929c',
  metalDark:   '#3e4650',
};
```

```js
night: {
  skyTop: '#2e4272', skyBottom: '#55689c', fog: '#1b2744', fogD: 0.028,
  sunColor: '#8fa6d8', sunInt: 0.30, sunPos: [-9, 11, -7],
  hemiSky: '#4b6698', hemiGround: '#2b3550', hemiInt: 0.72,
  ambColor: '#556a8e', ambInt: 0.42,
  exposure: 1.32, bloom: 0.55,
  windowGlow: 2.2, lampInt: 9, signGlow: 1.10,
  groundTint: '#8b8f9c', roadTint: '#4d515c',
}
```

Cool palettes tolerate a much higher hemisphere intensity at night than warm ones because the
blue tint reads as ambient skylight rather than as flat gray.

---

## Monochrome / Sketch

Rarely requested but effective: everything in one hue with only value variation, plus one accent.

```js
const MONO = {
  ground:      '#d8d4cc',
  structures:  '#c4bfb5',
  wood:        '#9a938a',
  dark:        '#5a554e',
  accent:      '#c98d6a',    // the ONLY saturated color in the scene
};
```

Use the accent on exactly one object (a sign, an awning, a vehicle). Two accents break the effect.

---

## Emissive Color Pairs

Match emissive color to palette temperature. Mismatched emissives are the fastest way to make a
scene feel wrong.

| Palette | Lamp emissive | Window emissive | Sign emissive |
|---------|---------------|-----------------|---------------|
| Warm | `0xffc878` | `0xffb066` | `0xffc98a` |
| Pink | `0xffb0ce` | `0xffa4c6` | `0xffb4d4` |
| Cool night | `0xffd9a0` | `0xffcf8a` | `0xffe0b0` |
| Mono | `0xfff0d8` | `0xfff0d8` | `0xffd8b0` |

For point lights, use a slightly deeper version of the emissive color — `0xff9ec8` for a pink lamp
whose bulb is `0xffb0ce`. The light should look warmer/deeper than the source.

---

## Ground Tints Matter More Than You Think

The ground occupies ~40% of the frame and is the largest single surface the lighting hits. Two
separate knobs:

- **Material color** (`sidewalkMat.color`) — what the surface *is*
- **`groundTint` in the preset** — how it is *lit*

Set the material once near white, then drive `sidewalkMat.color.copy(state.groundTint)` from the
preset each frame. That lets one material serve all three times of day without rebuilding it.

Wet ground wants the tint lerped toward a darker, slightly cooler value, plus reduced roughness:

```js
target.groundTint.set(T.groundTint).lerp(new THREE.Color('#4a3a44'), W.wet * 0.35);
sidewalkMat.roughness = 0.93 - state.wet * 0.55;
```
