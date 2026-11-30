# Project constraints

- Use Godot 4.7.
- Develop for and on Android.
- Make a 2D idle game about managing an ant colony.
- The core objective is “big number goes bigger.”
- Main-game elements use `Polygon2D` nodes or particles, except for the role-specific ant sprites in `assets/Ants` and regular food-source sprites in `assets/Food`; food sprites are cropped to visible bounds and scaled to the existing source diameter.
- Main-game world artwork uses polygons and particles, with role sprites for ants, food-source images, and the transparent pixel-art twig and leaf collectibles documented in `.codex/PROJECT_CONTEXT.md`.
- The shared `AntSource` world root is scaled 4x in both playable scenes, quadrupling every game object's rendered size and world spacing. CanvasLayer GUI elements stay at their original size.

## Ant behavior contract

- Workers spawn in the 10 by 10 pixel queen deposit square and join the smallest eligible leader group, with nearest leader breaking ties. Both variants divide workers as evenly as possible across available queen-led groups; one queen means one group for all workers, with no per-group cap. Group counts and sizes rebalance as queens or workers are added and workers expire. Leaders select the nearest live regular food source. Group ants scatter within the source radius plus 1 pixel immediately on arrival, without waiting for every ant to arrive. Ants gather independently; once every member's gather timer ends, followers keep following the ant ahead of them on the return trip. Each ant deposits food on arrival at its stockpile position; the group waits for everyone to arrive before following the leader to the next source. Depletion recovery follows the rules in `.codex/ant_source_behavior_and_plan.md`. Regular food sources use cropped, size-matched transparent sprites; death drops remain small polygons and are ignored by foraging.
- In Queen Ant 1, workers expire after 30 seconds plus 10 seconds per worker-lifetime upgrade level. Expired workers disappear; carried food becomes a harvestable 1 by 1 pixel food drop at the worker's death position.
- Each depleted food polygon in either variant rolls a 1-in-10 chance to spawn tappable super food at the source. It uses the transparent bee sprite in `assets/Powerups/Bee.png`, with glitter particles that scale with it. Its screen-space size follows camera zoom, with a 30-pixel minimum, and its circular touch target stays at least 48 screen pixels wide. It stays hidden and untappable until its initial camera-scaled size is set, then disappears 50 seconds after spawning. It is player-only, doubles worker movement speed for 10 seconds, and refreshes an active boost. Draw it above ants and below the CanvasLayer UI.
