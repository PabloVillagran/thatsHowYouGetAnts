# Incremental 1 unlockables (MVP)

This documents the Incremental 1 unlockable plan shown in the in-game Tech Tree. The shared Tech Tree opens from the button below the colony data; icons are connected by arrows where one requirement unlocks another, and hovering/focusing a node shows its description. Purchasing an upgrade requires selecting its icon and pressing Confirm Purchase below the description. Locked, capped, or unaffordable upgrade icons appear dimmed. Only unit purchase buttons remain at the bottom of the screen.

## Upgrade rules

- Food costs grow from the listed starting cost by the listed multiplier after each purchase.
- New Ant cost is rounded up to the next whole food, as explicitly agreed.
- Carry capacity increases by one food per worker per trip per purchase.
- These are the current balance values; saved games keep their food, ants, and upgrade levels, while next prices are recalculated from the current curves.
- Requirements are unlock requirements; no additional per-purchase requirements were specified.

## 1. New Ant

- Available at the start.
- First purchase costs 10 food.
- Each purchase adds one ant.
- Cost multiplier: 1.02 per purchase.
- Round each next cost up to the next whole food.
- No maximum was specified.

## 2. Ant Carry Capacity

- Unlock requirement: 10 ants.
- First purchase costs 100 food.
- Cost multiplier: 1.35 per purchase.
- Each purchase adds 1 food to every worker's trip yield.
- No maximum was specified.

## 3. Ant Speed

- Unlock requirements: 20 ants and at least 1 Ant Carry Capacity upgrade.
- First purchase costs 250 food.
- Cost multiplier: 1.35 per purchase.
- Each purchase multiplies ant speed by 1.1.
- Maximum total speed increase: 100% (2x base speed). Stop allowing purchases at the cap; if a purchase would exceed the cap, clamp speed to the cap.

## 4. Food Source Size

- Unlock requirement: at least 5 Ant Carry Capacity upgrades.
- First purchase costs 250 food.
- Cost multiplier: 1.6 per purchase.
- Each purchase adds 25 food to each live food source and to future food sources.
- No maximum was specified.

## 5. Queen Amount

- Unlock requirement: at least 5 active defenders. Defender purchases themselves require 25 workers.
- First purchase costs 1 protein.
- Cost multiplier: 5 per purchase.
- Each purchase adds one queen and makes one additional leader available for ants to follow at once.
- Maximum: 10 queens total.

## 6. Food Source Amount

- Starts with 1 food source.
- Unlock requirement: at least 2 queens.
- First purchase costs 350 food.
- Cost multiplier: 1.5 per purchase.
- Each purchase adds one food source.
- Maximum: 20 food sources total.

## 7. Worker Gathering Time

- Unlock requirement: at least 1 level of Worker Speed.
- First purchase costs 250 food.
- Cost multiplier: 1.4 per purchase.
- Maximum: 6 upgrades.
- Each purchase reduces the gathering pause by 10% multiplicatively (base duration × 0.9^level).

## Warrior unlock

- Defenders cost a constant 100 food each and unlock for purchase after the colony has 25 workers. Their patrol radius starts at 120 world units and constrains only warriors; queens, workers, farmers, and food-source placement are not bounded by it. Worker exploration can take workers outside that radius. Intruder travel distance and simultaneous intruder count grow with the radius.
- Warrior Damage, Warrior Endurance, Warrior Training, and Patrol Radius are available after 25 workers. Their costs, effects, and caps are implemented and listed in `.codex/ant_source_behavior_and_plan.md`.

## Farmer ants

- Farmers permanently unlock after the first defender purchase and cost 200 food, with each next cost multiplied by 1.8.
- Each farmer maintains one free mushroom farm. Farms mature after 30 seconds, yield once, and are replanted by their farmer after harvest or destruction. Farmers do not collect proteins directly.
- Each farm yields 2 proteins at base level. The colony-wide Farm Yield upgrade starts at 100 food + 1 protein, adds +1 protein to every harvest, has no cap, and multiplies each next resource cost by 1.4.
- Collectors independently unlock after the first defender purchase and cost 200 food, with each next cost multiplied by 1.8. They collect the nearest available protein drop or mature farm, then carry proteins to the nearest queen. Collector Speed starts at 150 food, adds 10% multiplicative speed per level, raises its next cost by 1.5, and is capped at 5 levels.
- Intruders stop at farms and deal 2 damage per second. Farms have 10 health; destruction halts growth and harvesting, removes the farm, and makes assigned ants release it.
- Farm position, growth, health, upgrade levels, and collector carries persist. Legacy farmer counts, costs, carries, and positions migrate to Collectors; older saves begin with no Farmers or farms. Protein drops from defeated intruders remain a separate source. Workers ignore protein drops and farms.
