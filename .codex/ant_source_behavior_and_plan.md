# Ant source behavior

## Visuals and scene structure

- Use transparent role-specific pixel-art sprites for queens, workers, farmers, and defenders from `assets/Ants`; farmers share the worker texture, rendered at 2.5 by 3.75 AntSource-local units with a brighter tint. Regular food sources use pixel-art sprites from `assets/Food`, while drops remain polygons. The shared `AntSource` world root is scaled 4x in both variants. Preserve nearest-neighbor filtering for crisp pixel edges.
- `AntSource` owns queens, workers, farmers, and warriors directly. Workers choose and execute forage tasks independently; queen count does not route their movement or synchronize their trips. Farmers use a separate protein collection loop and never collect regular food.
- Queens spawn at `QUEEN_SPAWN_POSITION`, 32 pixels above the AntSource origin. Workers spawn at random points inside the queen-centered 10 by 10 pixel deposit square and choose tasks independently; any group membership is bookkeeping only and does not route movement or coordinate trips.
- Expired Queen Ant 1 workers disappear completely.

## Warriors and colony defense

- Warriors are separate from worker foraging and do not carry or deposit food. The purchase button and backend purchase/upgrade checks require 25 workers in either variant. A defender costs a constant 100 food and starts with 10 health plus 2 per Warrior Endurance level. Both playable scenes disable free initial warrior spawning.
- Queens form deterministic drop-off points: the first stays at the colony center and each purchased queen spawns beside an existing queen, then walks to its next hexagonal drop-off, 1.9 patrol radii apart. Loading older multi-queen saves sends saved queens from their saved positions to these drop-offs without changing their count. Each queen has its own visible 120-unit base patrol circle; the 10% overlap keeps adjacent coverage connected. Warrior patrol and pursuit can use the union of all queen-centered circles, while worker exploration remains unbounded.
- After a random 12–20 second delay, an intruder crosses a randomized chord through one queen's patrol circle. The simultaneous intruder limit starts at one and increases by one per Patrol Radius level. Each spawn uses the Beetle, Ladybug, or Worm sprite from `assets/Intruders`; the worm sprite flips horizontally every 0.15–0.25 seconds to suggest movement. All intruders have 24 health. Every attack deals 4 base damage plus Warrior Damage levels and costs that warrior 1 health; intruders do not damage warriors. A base warrior dies after its tenth attack if it remains alive that long; Endurance adds attacks they can survive.
- Defeating an intruder removes it and creates one protein drop at its position. Farmers collect it and carry it to the queen; uncollected drops persist across saves. An intruder remains present if it is not defeated before leaving; purchasing a warrior later sends it to the current intruder.
- Warrior count, each warrior's remaining health, and warrior upgrade levels are saved. Loading restores health clamped from 1 to the current upgraded maximum. The 25-worker check gates warrior purchases and upgrade purchases, while saved defenders and upgrade levels remain retained.
- Buying additional queens in either variant unlocks at 5 active defenders. The same requirement is checked by both the Tech Tree purchase button and the backend, including when the colony has no queens left.

## Farmers and protein collection

- Farmers permanently unlock after the colony first purchases a defender. They cost 200 food initially; each purchase raises the next cost by 1.8x, rounded up. There is no farmer cap.
- Farmers reserve the nearest available protein drop so two farmers do not claim the same drop. A farmer collects one protein, carries it to its nearest queen drop-off, credits the colony on arrival, then seeks another drop. With no drops available, it waits near a queen. Protein drops are not `food_polygons`, so worker groups ignore them.
- Farmer count, next purchase cost, and each farmer's carried protein amount persist across saves. Older saves default to zero farmers. Farmers do not expire in Queen Ant 1.

### Warrior upgrades

These independent food upgrades are available in both variants after the colony reaches 25 workers. They do not change worker behavior. Each affects current warriors immediately and applies to warriors purchased later.

- **Warrior Damage:** +1 damage per attack per level, from the base of 4. First cost 250 food, ×1.5 cost growth, maximum 4 levels. This reduces attacks needed to defeat a 24-health worm.
- **Warrior Endurance:** +2 maximum health per level, from the base of 10. First cost 400 food, ×1.6 cost growth, maximum 5 levels. Buying a level adds 2 current health to each living warrior. Warriors still lose 1 health each time they attack.
- **Warrior Training:** +10% movement speed multiplicatively per level. First cost 600 food, ×1.7 cost growth, maximum 5 levels. This applies while pursuing intruders, and does not change worker speed or the attack interval.
- **Patrol Radius:** +20 world units per level, starting at 120, maximum 10 levels. First cost 800 food, ×1.7 cost growth. Only warriors are constrained to patrol and pursue within this radius; other ants and food-source placement are unaffected. Intruders cross the expanded radius, and the simultaneous intruder cap increases from one by one per level.

Upgrade levels are saved with the shared game state, and warrior health saves against the upgraded maximum. The existing warrior purchase cost, attack interval, and intruder/drop behavior remain unchanged.

## Cluster foraging

- Workers sense live regular sources within range, then use weighted choice based on remaining food, distance, source scent, and the number of nearby or already-targeting workers. They hold a target briefly and switch only when a better option appears. Successful harvests strengthen source scent and the return route leaves food scent; both fields fade over time. On the way out workers lay home scent. Ants follow the relevant scent gradient while choosing local movement steps that avoid other ants and danger.
- Each worker scatters to a random point within the source radius plus 1 pixel, harvests its own carry amount, and begins returning when its own gather timer ends. Workers return to separate nearby stockpile points and deliver independently. With no food in sensing range, they explore short random paths biased away from recently searched cells and toward food scent. If a worker makes no progress for 2.5 seconds, it abandons its current route and chooses another task or exploration path.
- A depleted source only interrupts workers that were targeting it. Workers carrying food return home; other workers resume sensing and exploration. Tiny death drops are not valid forage targets, and workers never collect proteins.
- If a worker expires while carrying food, it drops that amount at the worker's death position as a 1 by 1 pixel polygon. The player can tap the drop to collect it; workers do not target it. Death drops and worm food drops persist with their remaining amount and position.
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
- Individual workers choose among live sources in sensing range. Weighted choice favors sources with more food and stronger recent harvest scent, and discounts distance and nearby worker crowding. Source scent and route scent fade over time; source scent is cleared when its source depletes. Collection uses arrival and timers; do not add collision-based collection.
- Keep food behind ants with the `FoodSources` container's negative z-index.
