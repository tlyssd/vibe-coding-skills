# vibe-coding-skills

A collection of WorkBuddy / Claude skills for vibe-coding workflows.

Each top-level directory is one self-contained skill: a `SKILL.md` entry point, optional
`references/` deep-dive docs, runnable `scripts/`, and any bundled `assets/`.

## Skills

| Skill | What it does |
|-------|--------------|
| [`threejs-diorama`](./threejs-diorama/) | Builds interactive 3D miniature diorama web scenes with Three.js — street corners, cafés, shopfronts, rooftop terraces, rooms. Day/night and weather state machines, procedural textures, animated pedestrians, single-file offline packaging. |

## Installing a skill

Skills live in one of two places:

| Scope | Path | Available to |
|-------|------|--------------|
| User | `~/.workbuddy/skills/<skill-name>/` | all your projects |
| Project | `<repo>/.workbuddy/skills/<skill-name>/` | everyone on that repo |

To install one from here:

```bash
git clone https://github.com/tlyssd/vibe-coding-skills.git
cp -r vibe-coding-skills/threejs-diorama ~/.workbuddy/skills/
```

Or copy just the directory you need. Each skill is dependency-free — no `npm install`, no build
step to use it.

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
