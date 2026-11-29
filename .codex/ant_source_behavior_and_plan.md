# Ant source behavior

## Visuals and scene structure

- Use transparent role-specific pixel-art sprites for queens, workers, farmers, and defenders from `assets/Ants`; farmers share the worker texture, rendered at 2.5 by 3.75 AntSource-local units with a brighter tint. Regular food sources use pixel-art sprites from `assets/Food`, while drops remain polygons. The shared `AntSource` world root is scaled 4x in both variants. Preserve nearest-neighbor filtering for crisp pixel edges.
- `AntSource` owns queens, workers, farmers, and warriors directly. In both variants, workers are divided as evenly as possible among queen-led groups, with group sizes differing by at most one. One queen means one group contains all workers; there is no per-group cap. Farmers use a separate protein collection loop and never join worker groups.
- Queens spawn at `QUEEN_SPAWN_POSITION`, 32 pixels above the AntSource origin. Workers spawn at random points inside the queen-centered 10 by 10 pixel deposit square, then join the smallest eligible leader group, with nearest leader breaking ties.
- Expired Queen Ant 1 workers disappear completely.
- Each worker-group leader uses the triangular step grid as a route-cost map. A grid edge's cost is its distance divided by the average speed multiplier at its endpoints, so route planning favors well-stepped terrain when that makes the trip faster overall. The leader moves through selected grid waypoints to food, stockpile, and other targets; before any points have been stepped, it keeps its direct route. Followers track the ant ahead without calculating their own routes. Existing step counts persist across saves and load into route planning.

## Warriors and colony defense

- Warriors are separate from worker foraging and do not carry or deposit food. The purchase button and backend purchase/upgrade checks require 25 workers in either variant. A defender costs a constant 100 food and starts with 10 health plus 2 per Warrior Endurance level. Both playable scenes disable free initial warrior spawning.
- A warrior spawns at the queen's position and patrols around grid points that have reached 100 steps, wandering within 3 pixels of its assigned point. It pursues an intruder anywhere inside the 120-pixel colony boundary and attacks within 5 pixels at most once per second, then returns to patrol. Warriors engage even before any grid point is fully stepped; with no fully stepped points, they hold position between attacks. Warriors use the active variant's ant speed upgrades. Super food speed boosts affect workers only.
- After a random 12–20 second delay, an intruder spawns just outside one side of the 120-pixel colony radius and travels across to just outside the opposite side. Each spawn uses the Beetle, Ladybug, or Worm sprite from `assets/Intruders`; the worm sprite flips horizontally every 0.15–0.25 seconds to suggest movement. The route is a randomized chord that may miss the colony center; the intruder despawns after crossing the far edge. All intruders have 24 health. Defenders pursue intruders inside the colony boundary and attack within 5 pixels at most once per second. Every attack deals 4 base damage plus Warrior Damage levels and costs that warrior 1 health; intruders do not damage warriors. A base warrior dies after its tenth attack if it remains alive that long; Endurance adds attacks they can survive. A new spawn delay is scheduled after an intruder is defeated or escapes.
- Defeating an intruder removes it and creates one protein drop at its position. Farmers collect it and carry it to the queen; uncollected drops persist across saves. An intruder remains present if it is not defeated before leaving; purchasing a warrior later sends it to the current intruder.
- Warrior count, each warrior's remaining health, and warrior upgrade levels are saved. Loading restores health clamped from 1 to the current upgraded maximum. The 25-worker check gates warrior purchases and upgrade purchases, while saved defenders and upgrade levels remain retained.

## Farmers and protein collection

- Farmers permanently unlock after the colony first purchases a defender. They cost 200 food initially; each purchase raises the next cost by 1.8x, rounded up. There is no farmer cap.
- Farmers reserve the nearest available protein drop so two farmers do not claim the same drop. A farmer collects one protein, carries it to `QUEEN_SPAWN_POSITION`, credits the colony on arrival, then seeks another drop. With no drops available, it waits near the queen. Protein drops are not `food_polygons`, so worker groups ignore them.
- Farmer count, next purchase cost, and each farmer's carried protein amount persist across saves. Older saves default to zero farmers. Farmers do not expire in Queen Ant 1.

### Warrior upgrades

These independent food upgrades are available in both variants after the colony reaches 25 workers. They do not change worker behavior. Each affects current warriors immediately and applies to warriors purchased later.

- **Warrior Damage:** +1 damage per attack per level, from the base of 4. First cost 250 food, ×1.5 cost growth, maximum 4 levels. This reduces attacks needed to defeat a 24-health worm.
- **Warrior Endurance:** +2 maximum health per level, from the base of 10. First cost 400 food, ×1.6 cost growth, maximum 5 levels. Buying a level adds 2 current health to each living warrior. Warriors still lose 1 health each time they attack.
- **Warrior Training:** +10% movement speed multiplicatively per level. First cost 600 food, ×1.7 cost growth, maximum 5 levels. This applies while patrolling and pursuing worms, and does not change worker speed or the attack interval.

Upgrade levels are saved with the shared game state, and warrior health saves against the upgraded maximum. The existing warrior purchase cost, patrol radius, attack interval, and worm/drop behavior remain unchanged.

## Cluster foraging

- Workers spawn at random points in the queen-centered 10 by 10 pixel deposit square and join the smallest eligible leader group; ties favor the nearest leader. The number of active groups is limited by the queen count, and group sizes rebalance when queens or workers are added or workers expire.
- Each cluster leader chooses the nearest live regular food source not already assigned to another group traveling outbound or gathering. If that source is claimed, the leader checks the next-nearest live source; when all live sources are claimed, it scouts and searches again after arrival. All cluster ants travel there in order with 10 pixels between ant centers. Each ant immediately scatters to a random point within the source radius plus 1 pixel upon arrival, without waiting for the rest of the cluster, and harvests its carry amount.
- Ants scatter and gather independently after arrival. The group waits until every member has finished its gather timer, then followers track the ant ahead of them on the return trip. Each ant deposits its carried food as soon as it reaches its stockpile position. Ants spread to scattered nearby positions and wander locally while waiting for the whole group; once everyone arrives, the leader searches for another source and the group follows together.
- A worker that enters the idle state joins the smallest eligible leader group, with nearest leader breaking ties; if none is eligible, it starts a group and resumes searching.
- If a target polygon depletes while a group is traveling to it, affected ants leave that trip and rejoin the smallest eligible leader group, with nearest leader breaking ties. An ant without an eligible leader starts a new group and immediately resumes searching.
- If a target polygon depletes while a group is gathering, each ant looks for the smallest eligible leader group, with nearest leader breaking ties. An ant without one returns to the deposit square and delivers carried food; there it searches for a leader again, joining the smallest group or starting one if needed.
- If no live regular food source exists, the cluster scouts within `food_search_range` of the queen's spawn point and searches again after arrival. Tiny death drops are not valid forage targets.
- If a worker expires while carrying food, it drops that amount at the worker's death position as a 1 by 1 pixel polygon. The player can tap the drop to collect it; cluster leaders do not target it. Death drops and worm food drops persist with their remaining amount and position.
- Regular food sources use the existing `food_polygons` group and expose `food_remaining` and `harvest(amount)`. Death drops use a separate group and are ignored by foraging. Regular depleted sources respawn; depleted drops are removed without creating replacement sources.

## Queen Ant 1

- `scenes/queen_ant_1.tscn` uses the shared foraging system. Each queen spawns one worker every five seconds. The queen production upgrade increases this spawn rate; queens do not generate food directly.
- Workers live for 30 seconds plus 10 seconds per worker-lifetime upgrade level. Each lifetime upgrade adds 10 seconds to current workers and increases the lifetime of future workers. Remaining worker lifetimes persist across saves. Queen Ant 1 does not sell workers directly.
- Carry adds one food per trip per level; speed adds 10% per level; food efficiency increases new source stockpiles by 10% per level.

## Incremental 1 and economy

- Incremental 1 keeps passive queen production and its worker purchase. Worker prices start at 5 food and grow by 1.25x; queen prices start at 1,000 and grow by 1.5x.
- Upgrades start at 25 food and their independent next prices grow by 1.15x. Large UI values use K, M, and B abbreviations.
- `GameState` owns food, counts, prices, upgrade levels, and the `user://game_state.json` save. New/reset games start with 250 food and one queen.

## Food source behavior

- Regular sources select an apple, green apple, leaf, or candy sprite and show the supplied partially eaten variants as food is harvested. Their 50–300 starting food, size range, shrink steps, and source-capacity upgrades remain unchanged. Source positions, remaining food, depletion appearance, and food-drop state persist across saves.
- Workers choose the nearest unclaimed live source globally, skipping sources another group is traveling to or gathering from. Collection uses arrival and timers; do not add collision-based collection.
- Keep food behind ants with the `FoodSources` container's negative z-index.
