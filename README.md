# vibe-coding-skills

Skills that turn a sentence into something you'd actually ship. Built and hardened across real
builds, not written as prompts in the abstract.

<p>
  <a href="https://tlyssd.github.io/vibe-coding-skills/"><b>▶ Live demo</b></a> ·
  <a href="./threejs-diorama/">threejs-diorama docs</a>
</p>

![Rainy night café diorama](./threejs-diorama/screenshots/hero_dusk.jpg)

*Rain night café — built from a single prompt, one self-contained HTML file, no CDN, no network.*

## Why use these instead of asking the model directly

A capable model can already write Three.js. What it gets wrong is the same set of things every
time: sRGB colors double-processed through tone mapping, a sky gradient that never reaches its top
color, shoes detached from legs, feet floating above the ground, canopies with no load path, and
a bundle inflated 30% by one debug global that quietly defeated tree-shaking.

Each skill in this repo is the residue of a real build: the workflow that worked, a defect table
mapping every visible symptom to its cause, and a verification script that catches the problems
your eyes would miss. The expensive mistakes are already paid for.

## Skills

### [`threejs-diorama`](./threejs-diorama/)

Interactive 3D miniature dioramas for the web — street corners, cafés, shopfronts, rooftop
terraces, rooms. Isometric or orbit camera, a day/night × weather state machine, procedural canvas
textures, animated pedestrians, and a build step that inlines everything into **one offline HTML
file**.

| | |
|---|---|
| ![dusk](./threejs-diorama/screenshots/hero_dusk.jpg) | ![night](./threejs-diorama/screenshots/hero_night.jpg) |
| **Dusk** — warm light, string lights on | **Night** — rain, emissive signage and windows |
| ![day](./threejs-diorama/screenshots/shot_day.jpg) | ![detail](./threejs-diorama/screenshots/shot_detail.jpg) |
| **Day** — soft daylight palette | **Detail** — the "personal workspace" annex |

**What you get**

- `SKILL.md` — build order from renderer to UI, plus the hard-won rules
- 9 `references/` docs — scaffold, lighting, buildings, props, animation, textures, palettes,
  verification, packaging (~2,650 lines)
- `scripts/verify.sh` — headless screenshot capture that reports console errors and state values
- `scripts/package_single.sh` — dev project → one offline HTML file, verified from scratch
- `assets/vendor/` — three.js + addons, bundled so the output never needs a CDN

**Two traps it saves you from**

The scene *renders* but the palette is wrong: in headless Chromium `requestAnimationFrame` fires
about once per second, so a lerped day→night transition never converges and you screenshot the
initial colors. No error, and the buttons look right. The skill ships a `__settle()` hook pattern
and wires it into `verify.sh`.

The bundle is 30% too big: one `window.__THREE__ = THREE` line defeats tree-shaking. Documented,
along with the 750 KB threshold that flags it.

## Install

Skills live in one of two places:

| Scope | Path | Available to |
|-------|------|--------------|
| User | `~/.workbuddy/skills/<skill-name>/` | all your projects |
| Project | `<repo>/.workbuddy/skills/<skill-name>/` | everyone on that repo |

```bash
git clone https://github.com/tlyssd/vibe-coding-skills.git
cp -r vibe-coding-skills/threejs-diorama ~/.workbuddy/skills/
```

No `npm install`, no build step to *use* a skill. Requirements are Node 18+ and a Chromium binary
for the verification script only — the skills themselves are plain Markdown plus vendored assets.

## Anatomy of a skill

```
<skill-name>/
├── SKILL.md          # required: YAML frontmatter + workflow instructions
├── README.md         # usage, requirements, examples (for humans)
├── references/       # optional: loaded on demand for detail
├── scripts/          # optional: runnable helpers
└── assets/           # optional: files copied into the output
```

`SKILL.md` frontmatter must include `name`, `description`, and `agent_created: true`.

## Adding a skill

1. Create the directory and `SKILL.md`.
2. Keep the entry point lean — move depth into `references/` and load it on demand.
3. Prefer relative paths inside `SKILL.md` and scripts, so the skill works from any location.
4. Add a row to the table above.

## Notes

- All skill paths are relative to each skill's own root.
- Scripts avoid hardcoded absolute paths and discover tooling at runtime.
- No credentials, `.env` files, or API keys are committed here.

## License

MIT
