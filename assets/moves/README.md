# DumbMartial Custom Moves (UGC)

Drop `.json` files into `assets/moves/` or `user://custom_moves/`.
Both the future keyframe puppet editor and in-the-wild video-to-mocap exporters target this same declarative schema:

- `id`, `name`, `tag`: display metadata
- `stat`: `force` | `agility` | `insight` | `grit`
- `dc`: 2d6 execution check target (3–12)
- `reach`, `width`, `tick`, `high`, `force_mod`: spatial & speed frame data
- `keyframes`: normalized `[0..1]` pose snapshots loaded by `custom_moves.gd`
