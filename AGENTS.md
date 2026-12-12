# DumbMartial

A 2.5D-depth, unarmed martial arts roguelike fighter in **Godot 4.7.2**, built with a zero-budget local open-source toolchain and targeting a 3D-pixel-pseudo-2D aesthetic. Currently entering the **Whitebox Prototype** phase (zero art, zero audio, mechanics-first validation).

## Engineering Guardrails

- **Engine target**: Godot `4.7.2` (GDScript primary). Verify scripts with `godot --headless --check-only --script <path>` and automated scene/unit tests with `GdUnit4` once installed.
- **Sidecar `.uid` discipline**: Always commit `*.uid` sidecar files. Whenever a `.gd`, `.gdshader`, or resource file is moved or renamed, move its companion `.uid` alongside it; never invent `uid://` strings before Godot imports the file.
- **Minimal `.tscn` surface**: Keep `.tscn` files small and structural. Prefer data-driven `.tres` custom `Resource`s, JSON/CSV configs, or script-assembled combat definitions over large hand-edited scene blobs.
- **Domain terminology**: Follow `GLOSSARY.md` terms strictly and check `docs/adr/` before altering combat resolution, rendering pipeline, or tooling boundaries.

## Agent skills

### Issue tracker

GitHub Issues on `clingto7/DumbMartial` (via `gh` CLI). See `docs/agents/issue-tracker.md`.

### Triage labels

Default canonical five-label vocabulary (`needs-triage`, `needs-info`, `ready-for-agent`, `ready-for-human`, `wontfix`). See `docs/agents/triage-labels.md`.

### Domain docs

Single-context layout (`GLOSSARY.md` at repo root and ADRs in `docs/adr/`). See `docs/agents/domain.md`.
