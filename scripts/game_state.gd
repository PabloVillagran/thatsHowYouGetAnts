extends Node

signal food_changed(amount: int)
signal proteins_changed(amount: int)
signal economy_changed
signal background_skin_changed(skin_id: String)
signal gui_skin_changed(skin_id: String)

const SKIN_IDS := ["standard", "blue", "black", "green", "pink"]
const SKIN_PRICE := 50
const FREE_SKINS := {"ants": "standard", "backgrounds": "grass", "gui": "standard"}
const MILESTONES := [
	{"role": "Workers", "target": 25},
	{"role": "Workers", "target": 50},
	{"role": "Workers", "target": 150},
	{"role": "Farmers", "target": 10},
	{"role": "Queens", "target": 4},
	{"role": "Workers", "target": 250},
	{"role": "Queens", "target": 7},
]

const STARTING_FOOD: int = 250
const WORKER_START_COST: int = 5
const FARMER_START_COST: int = 200
const QUEEN_START_COST: int = 300
const UPGRADE_START_COST: int = 25
const MAX_PURCHASE_COST: int = 2000000000
const WARRIOR_DAMAGE_START_COST: int = 250
const WARRIOR_ENDURANCE_START_COST: int = 400
const WARRIOR_TRAINING_START_COST: int = 600
const WARRIOR_PATROL_RADIUS_START_COST: int = 800
const SAVE_PATH: String = "user://game_state.json"
const SAVE_TEMP_PATH: String = "user://game_state.json.tmp"
const AUTOSAVE_INTERVAL: float = 10.0
const MAX_OFFLINE_SECONDS: float = 86400.0
const BACKGROUND_TEXTURES: Dictionary = {
	"grass": preload("res://assets/Backgrounds/Grass.png"),
	"beach": preload("res://assets/Backgrounds/BeachSand.png"),
	"void": preload("res://assets/Backgrounds/Void.png"),
	"soil": preload("res://assets/Backgrounds/ColonySoil.png"),
	"street": preload("res://assets/Backgrounds/Street.png"),
}
const QUEEN_FOOD_INTERVAL: float = 5.0

var food_amount: int = STARTING_FOOD:
	set(value):
		food_amount = maxi(value, 0)
		food_changed.emit(food_amount)

var proteins: int = 0:
	set(value):
		proteins = maxi(value, 0)
		proteins_changed.emit(proteins)

var queen_food_elapsed: float = 0.0
var queen_count: int = 1
var completed_milestones := 0
var worker_count: int = 0
var warrior_count: int = 0
var farmer_count: int = 0
var collector_count: int = 0
var farmer_unlocked: bool = false
var warrior_damage_level: int = 0
var warrior_endurance_level: int = 0
var warrior_training_level: int = 0
var warrior_patrol_radius_level: int = 0
var warrior_damage_cost: int = WARRIOR_DAMAGE_START_COST
var warrior_endurance_cost: int = WARRIOR_ENDURANCE_START_COST
var warrior_training_cost: int = WARRIOR_TRAINING_START_COST
var warrior_patrol_radius_cost: int = WARRIOR_PATROL_RADIUS_START_COST
var worker_cost: int = WORKER_START_COST
var farmer_cost: int = FARMER_START_COST
var collector_cost: int = FARMER_START_COST
var farm_yield_upgrade_level: int = 0
var farm_yield_food_cost: int = 100
var farm_yield_protein_cost: int = 1
var collector_speed_upgrade_level: int = 0
var collector_speed_cost: int = 150
var queen_cost: int = QUEEN_START_COST
const QUEEN_PROTEIN_START_COST: int = 1
var queen_protein_cost: int = QUEEN_PROTEIN_START_COST
var queen_production_level: int = 0
var carry_capacity_level: int = 0
var speed_level: int = 0
var food_efficiency_level: int = 0
var queen_production_cost: int = UPGRADE_START_COST
var carry_capacity_cost: int = UPGRADE_START_COST
var speed_cost: int = UPGRADE_START_COST
var food_efficiency_cost: int = UPGRADE_START_COST
const INC1_ANT_START_COST: int = 10
const INC1_CARRY_START_COST: int = 100
const INC1_SPEED_START_COST: int = 250
const INC1_SOURCE_SIZE_START_COST: int = 250
const INC1_QUEEN_START_COST: int = 500
const INC1_SOURCE_AMOUNT_START_COST: int = 350
const INC1_GATHERING_TIME_START_COST: int = 250
var inc1_ant_cost: int = INC1_ANT_START_COST
var inc1_queen_cost: int = INC1_QUEEN_START_COST
var inc1_carry_cost: int = INC1_CARRY_START_COST
var inc1_speed_cost: int = INC1_SPEED_START_COST
var inc1_source_size_cost: int = INC1_SOURCE_SIZE_START_COST
var inc1_source_amount_cost: int = INC1_SOURCE_AMOUNT_START_COST
var inc1_gathering_time_cost: int = INC1_GATHERING_TIME_START_COST
var inc1_carry_level: int = 0
var inc1_carry_gain: float = 1.0
var inc1_carry_total: int = 0
var inc1_speed_level: int = 0
var inc1_source_size_level: int = 0
var inc1_queen_level: int = 0
var inc1_source_amount_level: int = 0
var inc1_gathering_time_level: int = 0
var has_saved_game: bool = false
var saved_queen_amount: int = 1
var saved_worker_amount: int = 0
var saved_farmer_amount: int = 0
var saved_collector_amount: int = 0
var saved_collector_carries: Array = []
var saved_mushroom_farms: Array = []
var saved_warrior_amount: int = 0
var saved_warrior_health: Array = []
var saved_queen_health: Array = []
var saved_food_sources: Array = []
var saved_ant_positions: Dictionary = {}
var saved_scent_fields: Dictionary = {}
var update_time: int = 0
var autosave_elapsed: float = 0.0
var unlocked_skins: Array[String] = []
var gui_skin: String = "standard"
var ant_skin: String = "standard"
var background_skin: String = "grass"


func _valid_skin(category: String, skin_id: String) -> bool:
	match category:
		"ants", "gui": return skin_id in SKIN_IDS
		"backgrounds": return BACKGROUND_TEXTURES.has(skin_id)
	return false


func owns_skin(category: String, skin_id: String) -> bool:
	return _valid_skin(category, skin_id) and (skin_id == FREE_SKINS[category] or category + "/" + skin_id in unlocked_skins)


func purchase_skin(category: String, skin_id: String) -> bool:
	if not _valid_skin(category, skin_id) or owns_skin(category, skin_id):
		return false
	if not spend_proteins(SKIN_PRICE):
		return false
	# Save ownership and the payment together before equipping the skin.
	var key := category + "/" + skin_id
	unlocked_skins.append(key)
	if not _save_active_game():
		unlocked_skins.erase(key)
		add_proteins(SKIN_PRICE)
		return false
	return true


func set_gui_skin(skin_id: String) -> void:
	if not owns_skin("gui", skin_id) or skin_id == gui_skin:
		return
	gui_skin = skin_id
	_save_appearance()
	gui_skin_changed.emit(gui_skin)


func set_ant_skin(skin_id: String) -> void:
	if not owns_skin("ants", skin_id):
		return
	ant_skin = skin_id
	_save_appearance()
	for ant in get_tree().get_nodes_in_group("ants"):
		if ant.has_method("apply_type_appearance"):
			ant.apply_type_appearance()


func set_background_skin(skin_id: String) -> void:
	if not owns_skin("backgrounds", skin_id):
		return
	background_skin = skin_id
	_save_appearance()
	background_skin_changed.emit(background_skin)
	var scene := get_tree().current_scene
	if scene == null:
		return
	var background := scene.get_node_or_null("SoilBackground")
	if background != null and background.has_method("set_background_skin"):
		background.set_background_skin(background_skin)
	var colony := get_tree().get_first_node_in_group("ant_colonies")
	if colony != null and colony.has_method("set_stockpile_background_skin"):
		colony.set_stockpile_background_skin(background_skin)


func get_background_skin_texture(skin_id: String) -> Texture2D:
	return BACKGROUND_TEXTURES.get(skin_id, BACKGROUND_TEXTURES["grass"]) as Texture2D


func _save_appearance() -> void:
	var config := ConfigFile.new()
	config.set_value("appearance", "ant_skin", ant_skin)
	config.set_value("appearance", "gui_skin", gui_skin)
	config.set_value("appearance", "background_skin", background_skin)
	config.save("user://appearance.cfg")


func _ready() -> void:
	_load_game()


func _process(delta: float) -> void:
	queen_food_elapsed += delta
	while queen_food_elapsed >= QUEEN_FOOD_INTERVAL:
		queen_food_elapsed -= QUEEN_FOOD_INTERVAL
		add_food(queen_count * (1 + queen_production_level))
	autosave_elapsed += delta
	if autosave_elapsed >= AUTOSAVE_INTERVAL:
		autosave_elapsed = 0.0
		_save_active_game()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		_save_active_game()


func _save_active_game() -> bool:
	var scene := get_tree().current_scene
	if scene == null:
		return false
	var ant_source := scene.get_node_or_null("AntSource")
	if ant_source == null:
		return false
	return ant_source.call("save_colony")


func add_food(amount: int) -> void:
	if amount > 0:
		food_amount += amount


func spend_food(amount: int) -> bool:
	if amount < 0 or food_amount < amount:
		return false
	food_amount -= amount
	return true


func add_proteins(amount: int) -> void:
	if amount > 0:
		proteins += amount


func spend_proteins(amount: int) -> bool:
	if amount < 0 or proteins < amount:
		return false
	proteins -= amount
	return true


func next_cost(cost: int, multiplier: float) -> int:
	return mini(MAX_PURCHASE_COST, int(ceil(float(cost) * multiplier)))


func _cost_after_purchases(start_cost: int, multiplier: float, purchases: int) -> int:
	var cost := start_cost
	for _index in range(maxi(0, purchases)):
		if cost >= MAX_PURCHASE_COST:
			break
		cost = next_cost(cost, multiplier)
	return cost


# Existing colonies can already satisfy several consecutive goals.
func advance_milestones(population: Dictionary) -> void:
	while completed_milestones < MILESTONES.size():
		var goal: Dictionary = MILESTONES[completed_milestones]
		if population[goal.role] < goal.target:
			break
		completed_milestones += 1


func save_game(queen_amount: int, worker_amount: int, warrior_amount: int, farmer_amount: int, collector_amount: int, collector_carries: Array, warrior_health: Array = [], food_sources: Array = [], ant_positions: Dictionary = {}, scent_fields: Dictionary = {}, queen_health: Array = [], mushroom_farms: Array = []) -> bool:
	queen_count = queen_amount
	worker_count = worker_amount
	warrior_count = warrior_amount
	farmer_count = farmer_amount
	collector_count = collector_amount
	saved_collector_carries = collector_carries.duplicate(true)
	saved_mushroom_farms = mushroom_farms.duplicate(true)
	var state := {
		"update_time": int(Time.get_unix_time_from_system()),
		"queen_food_elapsed": queen_food_elapsed,
		"food_amount": food_amount,
		"proteins": proteins,
		"unlocked_skins": unlocked_skins,
		"queen_amount": queen_amount,
		"worker_amount": worker_amount,
		"completed_milestones": completed_milestones,
		"warrior_amount": warrior_amount,
		"farmer_amount": farmer_amount,
		"collector_amount": collector_amount,
		"farmer_unlocked": farmer_unlocked,
		"collector_carries": collector_carries,
		"mushroom_farms": mushroom_farms,
		"warrior_health": warrior_health,
		"queen_health": queen_health,
		"food_sources": food_sources,
		"ant_positions": ant_positions,
		"scent_fields": scent_fields,
		"warrior_damage_level": warrior_damage_level,
		"warrior_endurance_level": warrior_endurance_level,
		"warrior_training_level": warrior_training_level,
		"warrior_patrol_radius_level": warrior_patrol_radius_level,
		"worker_cost": worker_cost,
		"farmer_cost": farmer_cost,
		"collector_cost": collector_cost,
		"farm_yield_upgrade_level": farm_yield_upgrade_level,
		"collector_speed_upgrade_level": collector_speed_upgrade_level,
		"queen_cost": queen_cost,
		"queen_protein_cost": queen_protein_cost,
		"queen_production_level": queen_production_level,
		"carry_capacity_level": carry_capacity_level,
		"speed_level": speed_level,
		"food_efficiency_level": food_efficiency_level,
		"queen_production_cost": queen_production_cost,
		"carry_capacity_cost": carry_capacity_cost,
		"speed_cost": speed_cost,
		"food_efficiency_cost": food_efficiency_cost,
		"inc1_ant_cost": inc1_ant_cost,
		"inc1_queen_cost": inc1_queen_cost,
		"inc1_carry_cost": inc1_carry_cost,
		"inc1_speed_cost": inc1_speed_cost,
		"inc1_source_size_cost": inc1_source_size_cost,
		"inc1_source_amount_cost": inc1_source_amount_cost,
		"inc1_gathering_time_cost": inc1_gathering_time_cost,
		"inc1_carry_level": inc1_carry_level,
		"inc1_carry_gain": inc1_carry_gain,
		"inc1_carry_total": inc1_carry_total,
		"inc1_speed_level": inc1_speed_level,
		"inc1_source_size_level": inc1_source_size_level,
		"inc1_queen_level": inc1_queen_level,
		"inc1_source_amount_level": inc1_source_amount_level,
		"inc1_gathering_time_level": inc1_gathering_time_level,
	}
	var file := FileAccess.open(SAVE_TEMP_PATH, FileAccess.WRITE)
	if file == null:
		push_error("Could not save game state: %s" % error_string(FileAccess.get_open_error()))
		return false
	file.store_string(JSON.stringify(state))
	file.flush()
	file.close()
	var temp_path := ProjectSettings.globalize_path(SAVE_TEMP_PATH)
	var save_path := ProjectSettings.globalize_path(SAVE_PATH)
	var backup_path := save_path + ".bak"
	var had_previous_save := FileAccess.file_exists(SAVE_PATH)
	if had_previous_save:
		if FileAccess.file_exists(SAVE_PATH + ".bak"):
			var stale_backup_error := DirAccess.remove_absolute(backup_path)
			if stale_backup_error != OK:
				push_error("Could not clear previous game-state backup: %s" % error_string(stale_backup_error))
				return false
		var backup_error := DirAccess.rename_absolute(save_path, backup_path)
		if backup_error != OK:
			push_error("Could not preserve previous game state: %s" % error_string(backup_error))
			return false
	var replace_error := DirAccess.rename_absolute(temp_path, save_path)
	if replace_error != OK:
		if had_previous_save:
			DirAccess.rename_absolute(backup_path, save_path)
		push_error("Could not replace saved game state: %s" % error_string(replace_error))
		return false
	if had_previous_save:
		DirAccess.remove_absolute(backup_path)
	update_time = state["update_time"]
	saved_queen_amount = queen_amount
	saved_worker_amount = worker_amount
	saved_warrior_amount = warrior_amount
	saved_farmer_amount = farmer_amount
	saved_collector_amount = collector_amount
	saved_collector_carries = collector_carries.duplicate(true)
	saved_mushroom_farms = mushroom_farms.duplicate(true)
	saved_warrior_health = warrior_health
	saved_queen_health = queen_health.duplicate(true)
	saved_food_sources = food_sources.duplicate(true)
	saved_ant_positions = ant_positions.duplicate(true)
	saved_scent_fields = scent_fields.duplicate(true)
	has_saved_game = true
	return true


func _load_game() -> void:
	var load_path := SAVE_PATH
	if not FileAccess.file_exists(load_path) and FileAccess.file_exists(SAVE_PATH + ".bak"):
		load_path = SAVE_PATH + ".bak"
	if not FileAccess.file_exists(load_path):
		return
	var file := FileAccess.open(load_path, FileAccess.READ)
	if file == null:
		push_error("Could not load game state: %s" % error_string(FileAccess.get_open_error()))
		return
	var parsed: Variant = JSON.parse_string(file.get_as_text())
	file.close()
	if not parsed is Dictionary:
		var backup_path := SAVE_PATH + ".bak"
		if load_path == backup_path or not FileAccess.file_exists(backup_path):
			push_warning("Saved game state is invalid; starting a new game.")
			return
		file = FileAccess.open(backup_path, FileAccess.READ)
		if file == null:
			push_warning("Saved game state is invalid; starting a new game.")
			return
		parsed = JSON.parse_string(file.get_as_text())
		file.close()
		if not parsed is Dictionary:
			push_warning("Saved game state and backup are invalid; starting a new game.")
			return
	var state: Dictionary = parsed
	var saved_skins: Variant = state.get("unlocked_skins", [])
	if saved_skins is Array:
		for key in saved_skins:
			if key is String and key not in unlocked_skins:
				unlocked_skins.append(key)
	var appearance := ConfigFile.new()
	if appearance.load("user://appearance.cfg") == OK:
		var saved_gui := str(appearance.get_value("appearance", "gui_skin", "standard"))
		var saved_ant := str(appearance.get_value("appearance", "ant_skin", "standard"))
		var saved_background := str(appearance.get_value("appearance", "background_skin", "grass"))
		if owns_skin("gui", saved_gui):
			gui_skin = saved_gui
		if owns_skin("ants", saved_ant):
			ant_skin = saved_ant
		if owns_skin("backgrounds", saved_background):
			background_skin = saved_background
	food_amount = maxi(0, int(state.get("food_amount", 0)))
	proteins = maxi(0, int(state.get("proteins", 0)))
	var now := int(Time.get_unix_time_from_system())
	update_time = int(state.get("update_time", now))
	queen_food_elapsed = clampf(float(state.get("queen_food_elapsed", 0.0)), 0.0, QUEEN_FOOD_INTERVAL)
	# A colony can lose every queen to intruders; keep zero saved so purchases
	# remain locked until the player buys a replacement queen.
	saved_queen_amount = maxi(0, int(state.get("queen_amount", 1)))
	saved_worker_amount = maxi(0, int(state.get("worker_amount", 0)))
	saved_warrior_amount = maxi(0, int(state.get("warrior_amount", 0)))
	var has_collector_save := state.has("collector_amount")
	var legacy_farmer_amount := maxi(0, int(state.get("farmer_amount", 0)))
	saved_farmer_amount = legacy_farmer_amount if has_collector_save else 0
	completed_milestones = clampi(int(state.get("completed_milestones", 0)), 0, MILESTONES.size())
	advance_milestones({"Workers": saved_worker_amount, "Farmers": saved_farmer_amount, "Queens": saved_queen_amount})
	saved_collector_amount = maxi(0, int(state.get("collector_amount", legacy_farmer_amount)))
	var collector_carries: Variant = state.get("collector_carries", state.get("farmer_carries", []))
	saved_collector_carries = collector_carries if collector_carries is Array else []
	var saved_farms: Variant = state.get("mushroom_farms", [])
	saved_mushroom_farms = saved_farms if saved_farms is Array else []
	warrior_damage_level = maxi(0, int(state.get("warrior_damage_level", 0)))
	warrior_endurance_level = maxi(0, int(state.get("warrior_endurance_level", 0)))
	warrior_training_level = clampi(int(state.get("warrior_training_level", 0)), 0, 5)
	warrior_patrol_radius_level = clampi(int(state.get("warrior_patrol_radius_level", 0)), 0, 10)
	var health: Variant = state.get("warrior_health", [])
	saved_warrior_health = health if health is Array else []
	var queen_health: Variant = state.get("queen_health", [])
	saved_queen_health = queen_health if queen_health is Array else []
	var saved_sources: Variant = state.get("food_sources", [])
	saved_food_sources = saved_sources if saved_sources is Array else []
	var positions: Variant = state.get("ant_positions", {})
	saved_ant_positions = positions if positions is Dictionary else {}
	if not has_collector_save and not saved_ant_positions.has("collectors"):
		saved_ant_positions["collectors"] = saved_ant_positions.get("farmers", [])
	var scents: Variant = state.get("scent_fields", {})
	saved_scent_fields = scents if scents is Dictionary else {}
	queen_count = saved_queen_amount
	worker_count = saved_worker_amount
	warrior_count = saved_warrior_amount
	farmer_count = saved_farmer_amount
	collector_count = saved_collector_amount
	farmer_unlocked = bool(state.get("farmer_unlocked", saved_warrior_amount > 0))
	worker_cost = maxi(1, int(state.get("worker_cost", WORKER_START_COST)))
	farmer_cost = FARMER_START_COST if not has_collector_save else maxi(1, int(state.get("farmer_cost", FARMER_START_COST)))
	collector_cost = maxi(1, int(state.get("collector_cost", state.get("farmer_cost", FARMER_START_COST))))
	farm_yield_upgrade_level = maxi(0, int(state.get("farm_yield_upgrade_level", 0)))
	farm_yield_food_cost = _cost_after_purchases(100, 1.4, farm_yield_upgrade_level)
	farm_yield_protein_cost = _cost_after_purchases(1, 1.4, farm_yield_upgrade_level)
	collector_speed_upgrade_level = clampi(int(state.get("collector_speed_upgrade_level", 0)), 0, 5)
	collector_speed_cost = _cost_after_purchases(150, 1.5, collector_speed_upgrade_level)
	queen_cost = maxi(1, int(state.get("queen_cost", QUEEN_START_COST)))
	queen_protein_cost = maxi(1, int(state.get("queen_protein_cost", QUEEN_PROTEIN_START_COST)))
	queen_production_level = maxi(0, int(state.get("queen_production_level", 0)))
	carry_capacity_level = maxi(0, int(state.get("carry_capacity_level", 0)))
	speed_level = maxi(0, int(state.get("speed_level", 0)))
	food_efficiency_level = maxi(0, int(state.get("food_efficiency_level", 0)))
	queen_production_cost = maxi(1, int(state.get("queen_production_cost", UPGRADE_START_COST)))
	carry_capacity_cost = maxi(1, int(state.get("carry_capacity_cost", UPGRADE_START_COST)))
	speed_cost = maxi(1, int(state.get("speed_cost", UPGRADE_START_COST)))
	food_efficiency_cost = maxi(1, int(state.get("food_efficiency_cost", UPGRADE_START_COST)))
	inc1_ant_cost = maxi(1, int(state.get("inc1_ant_cost", INC1_ANT_START_COST)))
	inc1_queen_cost = maxi(1, int(state.get("inc1_queen_cost", INC1_QUEEN_START_COST)))
	inc1_carry_cost = maxi(1, int(state.get("inc1_carry_cost", INC1_CARRY_START_COST)))
	inc1_speed_cost = maxi(1, int(state.get("inc1_speed_cost", INC1_SPEED_START_COST)))
	inc1_source_size_cost = maxi(1, int(state.get("inc1_source_size_cost", INC1_SOURCE_SIZE_START_COST)))
	inc1_source_amount_cost = maxi(1, int(state.get("inc1_source_amount_cost", INC1_SOURCE_AMOUNT_START_COST)))
	inc1_gathering_time_cost = maxi(1, int(state.get("inc1_gathering_time_cost", INC1_GATHERING_TIME_START_COST)))
	inc1_carry_level = maxi(0, int(state.get("inc1_carry_level", 0)))
	inc1_carry_gain = maxf(1.0, float(state.get("inc1_carry_gain", pow(1.005, inc1_carry_level))))
	inc1_carry_total = maxi(0, int(state.get("inc1_carry_total", inc1_carry_level)))
	inc1_speed_level = clampi(int(state.get("inc1_speed_level", 0)), 0, 8)
	inc1_source_size_level = maxi(0, int(state.get("inc1_source_size_level", 0)))
	inc1_queen_level = clampi(int(state.get("inc1_queen_level", 0)), 0, 9)
	inc1_source_amount_level = clampi(int(state.get("inc1_source_amount_level", 0)), 0, 19)
	inc1_gathering_time_level = clampi(int(state.get("inc1_gathering_time_level", 0)), 0, 6)
	# Recalculate next prices from saved progress so balance changes also reach
	# existing colonies without resetting food, ants, or upgrade levels.
	queen_protein_cost = _cost_after_purchases(QUEEN_PROTEIN_START_COST, 5.0, saved_queen_amount - 1)
	farmer_cost = _cost_after_purchases(FARMER_START_COST, 1.8, saved_farmer_amount)
	collector_cost = _cost_after_purchases(FARMER_START_COST, 1.8, saved_collector_amount)
	farm_yield_food_cost = _cost_after_purchases(100, 1.4, farm_yield_upgrade_level)
	farm_yield_protein_cost = _cost_after_purchases(1, 1.4, farm_yield_upgrade_level)
	collector_speed_cost = _cost_after_purchases(150, 1.5, collector_speed_upgrade_level)
	warrior_damage_cost = _cost_after_purchases(WARRIOR_DAMAGE_START_COST, 1.15, warrior_damage_level)
	warrior_endurance_cost = _cost_after_purchases(WARRIOR_ENDURANCE_START_COST, 1.15, warrior_endurance_level)
	warrior_training_cost = _cost_after_purchases(WARRIOR_TRAINING_START_COST, 1.7, warrior_training_level)
	warrior_patrol_radius_cost = _cost_after_purchases(WARRIOR_PATROL_RADIUS_START_COST, 1.7, warrior_patrol_radius_level)
	queen_production_cost = _cost_after_purchases(UPGRADE_START_COST, 1.3, queen_production_level)
	food_efficiency_cost = _cost_after_purchases(UPGRADE_START_COST, 1.3, food_efficiency_level)
	carry_capacity_cost = _cost_after_purchases(UPGRADE_START_COST, 1.15, carry_capacity_level)
	speed_cost = _cost_after_purchases(UPGRADE_START_COST, 1.15, speed_level)
	inc1_queen_cost = _cost_after_purchases(INC1_QUEEN_START_COST, 1.5, inc1_queen_level)
	inc1_carry_cost = _cost_after_purchases(INC1_CARRY_START_COST, 1.35, inc1_carry_level)
	inc1_speed_cost = _cost_after_purchases(INC1_SPEED_START_COST, 1.35, inc1_speed_level)
	inc1_source_size_cost = _cost_after_purchases(INC1_SOURCE_SIZE_START_COST, 1.6, inc1_source_size_level)
	inc1_source_amount_cost = _cost_after_purchases(INC1_SOURCE_AMOUNT_START_COST, 1.5, inc1_source_amount_level)
	inc1_gathering_time_cost = _cost_after_purchases(INC1_GATHERING_TIME_START_COST, 1.4, inc1_gathering_time_level)
	has_saved_game = true
	var offline_seconds := clampf(float(now - update_time), 0.0, MAX_OFFLINE_SECONDS)
	if queen_food_elapsed + offline_seconds >= QUEEN_FOOD_INTERVAL:
		var total_production_seconds := queen_food_elapsed + offline_seconds
		var production_ticks := floori(total_production_seconds / QUEEN_FOOD_INTERVAL)
		var offline_food := production_ticks * saved_queen_amount * (1 + queen_production_level)
		queen_food_elapsed = fmod(total_production_seconds, QUEEN_FOOD_INTERVAL)
		if offline_food > 0:
			add_food(offline_food)
			# Persist the credited amount and a fresh timestamp immediately so
			# reopening the app cannot credit the same offline interval again.
			save_game(saved_queen_amount, saved_worker_amount, saved_warrior_amount, saved_farmer_amount, saved_collector_amount, saved_collector_carries, saved_warrior_health, saved_food_sources, saved_ant_positions, saved_scent_fields, saved_queen_health, saved_mushroom_farms)
	economy_changed.emit()


func reset_game() -> void:
	for user_path in [SAVE_PATH, SAVE_PATH + ".bak", SAVE_TEMP_PATH]:
		if FileAccess.file_exists(user_path):
			var remove_error := DirAccess.remove_absolute(ProjectSettings.globalize_path(user_path))
			if remove_error != OK:
				push_error("Could not remove saved game file %s: %s" % [user_path, error_string(remove_error)])
				return

	food_amount = STARTING_FOOD
	proteins = 0
	queen_food_elapsed = 0.0
	queen_count = 1
	worker_count = 0
	completed_milestones = 0
	unlocked_skins.clear()
	ant_skin = FREE_SKINS.ants
	gui_skin = FREE_SKINS.gui
	background_skin = FREE_SKINS.backgrounds
	_save_appearance()
	warrior_count = 0
	farmer_count = 0
	collector_count = 0
	farmer_unlocked = false
	warrior_damage_level = 0
	warrior_endurance_level = 0
	warrior_training_level = 0
	warrior_patrol_radius_level = 0
	warrior_damage_cost = WARRIOR_DAMAGE_START_COST
	warrior_endurance_cost = WARRIOR_ENDURANCE_START_COST
	warrior_training_cost = WARRIOR_TRAINING_START_COST
	warrior_patrol_radius_cost = WARRIOR_PATROL_RADIUS_START_COST
	worker_cost = WORKER_START_COST
	farmer_cost = FARMER_START_COST
	collector_cost = FARMER_START_COST
	farm_yield_upgrade_level = 0
	farm_yield_food_cost = 100
	farm_yield_protein_cost = 1
	collector_speed_upgrade_level = 0
	collector_speed_cost = 150
	queen_cost = QUEEN_START_COST
	queen_protein_cost = QUEEN_PROTEIN_START_COST
	queen_production_level = 0
	carry_capacity_level = 0
	speed_level = 0
	food_efficiency_level = 0
	queen_production_cost = UPGRADE_START_COST
	carry_capacity_cost = UPGRADE_START_COST
	speed_cost = UPGRADE_START_COST
	food_efficiency_cost = UPGRADE_START_COST
	inc1_ant_cost = INC1_ANT_START_COST
	inc1_queen_cost = INC1_QUEEN_START_COST
	inc1_carry_cost = INC1_CARRY_START_COST
	inc1_speed_cost = INC1_SPEED_START_COST
	inc1_source_size_cost = INC1_SOURCE_SIZE_START_COST
	inc1_source_amount_cost = INC1_SOURCE_AMOUNT_START_COST
	inc1_gathering_time_cost = INC1_GATHERING_TIME_START_COST
	inc1_carry_level = 0
	inc1_carry_gain = 1.0
	inc1_carry_total = 0
	inc1_speed_level = 0
	inc1_source_size_level = 0
	inc1_queen_level = 0
	inc1_source_amount_level = 0
	inc1_gathering_time_level = 0
	has_saved_game = false
	saved_queen_amount = 1
	saved_worker_amount = 0
	saved_farmer_amount = 0
	saved_collector_amount = 0
	saved_collector_carries = []
	saved_mushroom_farms = []
	saved_warrior_amount = 0
	saved_warrior_health = []
	saved_queen_health = []
	saved_food_sources = []
	saved_ant_positions = {}
	saved_scent_fields = {}
	update_time = 0
	autosave_elapsed = 0.0
	get_tree().reload_current_scene()
