extends Button

@export_enum("worker", "queen", "warrior", "farmer", "collector", "farm_yield", "collector_speed", "warrior_damage", "warrior_endurance", "warrior_training", "warrior_patrol_radius", "carry_capacity", "speed", "food_source_size", "food_source_amount", "gathering_time") var purchase_kind: String = "worker"
@export var icon_only: bool = false

var ant_source


func _ready() -> void:
	# Let the parent ScrollContainer receive touch drags that begin on a button.
	mouse_filter = Control.MOUSE_FILTER_PASS
	ant_source = get_tree().current_scene.get_node("AntSource")
	pressed.connect(_on_pressed)
	ant_source.worker_count_changed.connect(_refresh_state)
	GameState.food_changed.connect(_refresh_state)
	GameState.proteins_changed.connect(_refresh_state)
	GameState.economy_changed.connect(_refresh_state)
	_refresh_state()


func _on_pressed() -> void:
	if icon_only:
		return
	_purchase()


func can_purchase_from_tech_tree() -> bool:
	if not icon_only:
		return false
	return _is_unlocked() and _can_afford() and not _at_cap()


func purchase_from_tech_tree() -> bool:
	if not can_purchase_from_tech_tree():
		return false
	return _purchase()


func _purchase() -> bool:
	var purchased := false
	match purchase_kind:
		"worker": purchased = ant_source.purchase_worker()
		"queen": purchased = ant_source.purchase_queen()
		"warrior": purchased = ant_source.purchase_warrior()
		"farmer": purchased = ant_source.purchase_farmer()
		"collector": purchased = ant_source.purchase_collector()
		_: purchased = ant_source.purchase_upgrade(purchase_kind)
	if purchased:
		ant_source.save_colony()
	_refresh_state()
	return purchased


func _refresh_state(_unused: int = 0) -> void:
	var unlocked := _is_unlocked()
	visible = icon_only or unlocked
	if not visible:
		return
	var cost := _current_cost()
	var purchase_label := _purchase_label(cost)
	text = "" if icon_only else purchase_label
	var can_afford := _can_afford()
	var can_purchase := unlocked and can_afford and not _at_cap()
	if icon_only:
		disabled = false
		modulate = Color.WHITE if can_purchase else Color(0.48, 0.43, 0.34, 1)
	else:
		disabled = not can_purchase


func tech_tree_status() -> String:
	return _purchase_label(_current_cost())


func _can_afford() -> bool:
	if purchase_kind == "queen":
		return GameState.proteins >= _current_cost()
	if purchase_kind == "farm_yield":
		return GameState.food_amount >= GameState.farm_yield_food_cost and GameState.proteins >= GameState.farm_yield_protein_cost
	return GameState.food_amount >= _current_cost()


func _is_unlocked() -> bool:
	if purchase_kind == "queen":
		return ant_source.warrior_ants.size() >= ant_source.QUEEN_UNLOCK_DEFENDERS
	if purchase_kind in ["warrior", "warrior_damage", "warrior_endurance", "warrior_training", "warrior_patrol_radius"]:
		return ant_source.worker_ants.size() >= ant_source.DEFENDER_UNLOCK_WORKERS
	if purchase_kind in ["farmer", "collector", "farm_yield", "collector_speed"]:
		return GameState.farmer_unlocked
	match purchase_kind:
		"worker": return true
		"carry_capacity": return ant_source.worker_ants.size() >= 10 or GameState.inc1_carry_level > 0
		"speed": return (ant_source.worker_ants.size() >= 20 and GameState.inc1_carry_level > 0) or GameState.inc1_speed_level > 0
		"food_source_size": return GameState.inc1_carry_level >= 5
		"queen": return ant_source.warrior_ants.size() >= ant_source.QUEEN_UNLOCK_DEFENDERS
		"food_source_amount": return ant_source.queen_ants.size() >= 2 or GameState.inc1_source_amount_level > 0
		"gathering_time": return GameState.inc1_speed_level > 0 or GameState.inc1_gathering_time_level > 0
		_: return false


func _at_cap() -> bool:
	match purchase_kind:
		"warrior_training": return GameState.warrior_training_level >= 5
		"warrior_patrol_radius": return GameState.warrior_patrol_radius_level >= ant_source.MAX_PATROL_RADIUS_LEVEL
		"collector_speed": return GameState.collector_speed_upgrade_level >= 5
	match purchase_kind:
		"speed": return minf(2.0, pow(1.1, GameState.inc1_speed_level)) >= 2.0
		"queen": return ant_source.queen_ants.size() >= 10
		"food_source_amount": return 1 + GameState.inc1_source_amount_level >= 20
		"gathering_time": return GameState.inc1_gathering_time_level >= 6
	return false


func _current_cost() -> int:
	match purchase_kind:
		"warrior": return ant_source.WARRIOR_COST
		"farmer": return GameState.farmer_cost
		"collector": return GameState.collector_cost
		"farm_yield": return GameState.farm_yield_food_cost
		"collector_speed": return GameState.collector_speed_cost
		"warrior_damage": return GameState.warrior_damage_cost
		"warrior_endurance": return GameState.warrior_endurance_cost
		"warrior_training": return GameState.warrior_training_cost
		"warrior_patrol_radius": return GameState.warrior_patrol_radius_cost
	match purchase_kind:
		"worker": return GameState.inc1_ant_cost
		"queen": return GameState.queen_protein_cost
		"carry_capacity": return GameState.inc1_carry_cost
		"speed": return GameState.inc1_speed_cost
		"food_source_size": return GameState.inc1_source_size_cost
		"food_source_amount": return GameState.inc1_source_amount_cost
		"gathering_time": return GameState.inc1_gathering_time_cost
	return 0


func _purchase_label(cost: int) -> String:
	var label := ""
	match purchase_kind:
		"farmer": label = "Farmers %s  |  Buy Farmer" % _format_quantity(ant_source.farmer_ants.size())
		"collector": label = "Collectors %s  |  Buy Collector" % _format_quantity(ant_source.collector_ants.size())
		"farm_yield": label = "All Farm Yield +1 protein"
		"collector_speed": label = "Collector Speed +10%"
		"warrior": label = "Defenders %s  |  Buy Defender" % _format_quantity(ant_source.warrior_ants.size())
		"warrior_damage": label = "Warrior Damage +1/attack"
		"warrior_endurance": label = "Warrior Max Health +4"
		"warrior_training": label = "Warrior Move Speed +10%"
		"warrior_patrol_radius": label = "Patrol Radius +20  |  More Intruders"
		"worker": label = "Workers %s  |  Buy Ant" % _format_quantity(ant_source.worker_ants.size())
		"queen": label = "Queens %s / 10  |  +1 leader" % _format_quantity(ant_source.queen_ants.size())
		"carry_capacity": label = "Next Carry +1 food/trip"
		"speed":
			var current_speed_multiplier := minf(2.0, pow(1.1, GameState.inc1_speed_level))
			var next_speed_multiplier := minf(2.0, pow(1.1, GameState.inc1_speed_level + 1))
			var next_speed_increase := (next_speed_multiplier / current_speed_multiplier - 1.0) * 100.0
			label = "Next Speed +%.1f%%  |  Total %.0f%%" % [next_speed_increase, (current_speed_multiplier - 1.0) * 100.0]
		"food_source_size": label = "Source Size +25 food/source"
		"food_source_amount": label = "Food Sources %s / 20  |  +1" % _format_quantity(1 + GameState.inc1_source_amount_level)
		"gathering_time": label = "Gathering Time -10%"
	if purchase_kind == "farm_yield":
		return "%s  Lv.%s  |  Cost: %s food + %s protein" % [label, _format_quantity(GameState.farm_yield_upgrade_level), _format_quantity(GameState.farm_yield_food_cost), _format_quantity(GameState.farm_yield_protein_cost)]
	var level := _current_level()
	var level_text := "" if purchase_kind in ["worker", "queen", "warrior", "farmer", "collector"] else "  Lv.%s" % _format_quantity(level)
	var resource_name := "proteins" if purchase_kind == "queen" else "food"
	return "%s%s  |  Cost: %s %s" % [label, level_text, _format_quantity(cost), resource_name]


func _current_level() -> int:
	match purchase_kind:
		"warrior_damage": return GameState.warrior_damage_level
		"warrior_endurance": return GameState.warrior_endurance_level
		"warrior_training": return GameState.warrior_training_level
		"warrior_patrol_radius": return GameState.warrior_patrol_radius_level
		"farm_yield": return GameState.farm_yield_upgrade_level
		"collector_speed": return GameState.collector_speed_upgrade_level
	match purchase_kind:
		"carry_capacity": return GameState.inc1_carry_level
		"speed": return GameState.inc1_speed_level
		"food_source_size": return GameState.inc1_source_size_level
		"queen": return GameState.inc1_queen_level
		"food_source_amount": return GameState.inc1_source_amount_level
		"gathering_time": return GameState.inc1_gathering_time_level
	return 0


func _format_quantity(amount: int) -> String:
	if amount >= 999950000:
		return "%.1fB" % (float(amount) / 1000000000.0)
	if amount >= 999950:
		return "%.1fM" % (float(amount) / 1000000.0)
	if amount >= 1000:
		return "%.1fK" % (float(amount) / 1000.0)
	return str(amount)
