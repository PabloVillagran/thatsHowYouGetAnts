extends Node2D

signal worker_count_changed(count: int)

const ANT_SCENE: PackedScene = preload("res://scenes/ant.tscn")
const FOOD_SOURCE_SCENE: PackedScene = preload("res://scenes/food_source.tscn")
const FOOD_DROP_SCENE: PackedScene = preload("res://scenes/food_drop.tscn")
const SUPER_FOOD_SCENE: PackedScene = preload("res://scenes/super_food.tscn")
const TWIG_COLLECTIBLE_SCENE: PackedScene = preload("res://scenes/twig_collectible.tscn")
const BEETLE_TEXTURE: Texture2D = preload("res://assets/Intruders/Beetle.png")
const LADYBUG_TEXTURE: Texture2D = preload("res://assets/Intruders/Ladybug.png")
const WORM_TEXTURE: Texture2D = preload("res://assets/Intruders/Worm.png")
const QUEEN_Z_INDEX: int = 2
const WARRIOR_Z_INDEX: int = 3
const WORKER_Z_INDEX: int = 4
const SUPER_FOOD_DROP_CHANCE_OUT_OF: int = 10
const SUPER_FOOD_DROP_CHANCE_IN: int = 1
const SUPER_FOOD_SPEED_MULTIPLIER: float = 2.0
const SUPER_FOOD_SPEED_DURATION: float = 10.0
const LEAFS_PER_TWIG: int = 12
const FOOD_PER_LEAF: int = 2
const MAX_FIELD_TWIGS: int = 4
const TWIG_DROP_CHANCE_OUT_OF: int = 10
const TWIG_DROP_CHANCE_IN: int = 5
const QUEEN_COUNT: int = 1
const WORKER_COUNT: int = 10
const WARRIOR_COUNT: int = 3
const ARRIVAL_TOLERANCE: float = 2.0
const QUEEN_DROP_HALF_SIZE: float = 5.0
const STOCKPILE_SLOT_SPACING: float = 3.0
const FOOD_TRAIL_FADE_RATE: float = 0.025
const ROUTE_SCENT_FADE_RATE: float = 0.06
const TRAIL_CELL_SIZE: float = 8.0
const WORKER_SENSE_RADIUS: float = 120.0
const WORKER_DANGER_RADIUS: float = 22.0
const WORKER_STUCK_TIMEOUT: float = 2.5
const ANT_MOVE_DIRECTIONS: Array[Vector2] = [Vector2.RIGHT, Vector2(0.7071, 0.7071), Vector2.DOWN, Vector2(-0.7071, 0.7071), Vector2.LEFT, Vector2(-0.7071, -0.7071), Vector2.UP, Vector2(0.7071, -0.7071)]
const QUEEN_SPAWN_POSITION: Vector2 = Vector2(0.0, -32.0)
const FOLLOW_DISTANCE: float = 6.0
const MAX_WORKERS_PER_CLUSTER: int = 10
const BASE_PATROL_RADIUS: float = 120.0
const QUEEN_RANGE_OVERLAP: float = 0.10
const PATROL_RADIUS_PER_LEVEL: float = 20.0
const MAX_PATROL_RADIUS_LEVEL: int = 10
const WARRIOR_COST: int = 100
const WARRIOR_HEALTH: int = 10
const QUEEN_HEALTH: int = 20
const WARRIOR_DAMAGE: int = 4
const WARRIOR_HEALTH_PER_ENDURANCE_LEVEL: int = 4
const ATTACK_RANGE: float = 5.0
const ATTACK_INTERVAL: float = 1.0
const QUEEN_ATTACK_RANGE: float = 6.0
const WORM_HEALTH: int = 24
const INTRUDER_HEALTH_PER_QUEEN: int = 24
const WORM_SPEED: float = 12.0
const WORM_SPAWN_MARGIN: float = 10.0
const WORM_LANE_OFFSET_FRACTION: float = 0.65
const WORM_FLIP_INTERVAL_MIN: float = 0.15
const WORM_FLIP_INTERVAL_MAX: float = 0.25
const INTRUDER_LENGTH: float = 18.0
const INTRUDER_DROP_PROTEINS: int = 1
const DEFENDER_UNLOCK_WORKERS: int = 25
const QUEEN_UNLOCK_DEFENDERS: int = 5

@export var ant_speed: float = 19.6
@export var spawn_workers: bool = false
@export var spawn_warriors: bool = false
@export var queen_ant_mode: bool = false
@export_range(0.0, 10000.0, 1.0) var food_search_range: float = 120.0
@export_range(0, 20, 1) var active_food_source_count: int = 3
@export_range(1, 100, 1) var food_per_ant_per_trip: int = 1
@export_range(1.0, 20.0, 0.5) var food_gather_pause_duration: float = 5.0

@onready var food_sources_container: Node2D = $FoodSources

var queen_ants: Array[AntParticle] = []
var worker_ants: Array[AntParticle] = []
var worker_groups: Array = []
var worker_spatial_grid: Dictionary = {}
var worker_target_counts: Dictionary = {}
var food_trails: Dictionary = {}
var food_route_trails: Dictionary = {}
var home_route_trails: Dictionary = {}
var danger_route_trails: Dictionary = {}
var exploration_visits: Dictionary = {}
var warrior_ants: Array[AntParticle] = []
var farmer_ants: Array[AntParticle] = []
var random := RandomNumberGenerator.new()
var queen_spawn_elapsed: float = 0.0
var intruders: Array[Dictionary] = []
var worm_spawn_remaining: float = 0.0
var patrol_boundary: Polygon2D
var super_food_speed_remaining: float = 0.0
var _last_observed_food: int = 0
var stockpile_patch: Polygon2D
var stockpile_middle: Polygon2D
var stockpile_core: Polygon2D
var stockpile_grains: Array[Polygon2D] = []
var stockpile_background_skin: String = "grass"


func _ready() -> void:
	add_to_group("ant_colonies")
	GameState.food_changed.connect(_on_stockpile_food_changed)
	_last_observed_food = GameState.food_amount
	GameState.queen_ant_mode_active = queen_ant_mode
	random.randomize()
	# The camera frames the viewport center in both game scenes. Keep the
	# shared spawn origin there regardless of how the scene was entered.
	position = get_viewport_rect().size * 0.5
	_draw_patrol_radius()
	_schedule_intruder()
	_spawn_colonies()
	_create_stockpile_visual()
	_spawn_initial_food_sources()
	if GameState.has_saved_game and GameState.saved_snapshot_mode == queen_ant_mode:
		_restore_scent_fields(GameState.saved_scent_fields)
	# Establish a fresh save timestamp for the selected variant. This prevents
	# time spent in the other variant from being credited at the wrong rate.
	save_colony()


func _process(delta: float) -> void:
	_update_super_food_speed(delta)
	if queen_ant_mode and not queen_ants.is_empty():
		var spawn_interval := GameState.QUEEN_FOOD_INTERVAL / float(1 + GameState.queen_production_level)
		queen_spawn_elapsed += delta * float(queen_ants.size())
		while queen_spawn_elapsed >= spawn_interval:
			queen_spawn_elapsed -= spawn_interval
			_spawn_queen_worker()
	_update_worker_lifetimes(delta)
	_update_danger_trails(delta)
	_update_individual_workers(delta)
	_decay_food_trails(delta)
	_update_idle_queens(delta)
	_update_worm_spawn(delta)
	_update_warriors(delta)
	_update_farmers(delta)
	_update_stockpile_visual()


func _decay_food_trails(delta: float) -> void:
	var fade_multiplier := exp(-FOOD_TRAIL_FADE_RATE * delta)
	for source_id in food_trails.keys():
		var strength := float(food_trails[source_id]) * fade_multiplier
		if strength < 0.02:
			food_trails.erase(source_id)
		else:
			food_trails[source_id] = strength
	_decay_scent_field(food_route_trails, ROUTE_SCENT_FADE_RATE, delta)
	_decay_scent_field(home_route_trails, ROUTE_SCENT_FADE_RATE, delta)
	_decay_scent_field(danger_route_trails, ROUTE_SCENT_FADE_RATE * 2.0, delta)
	_decay_scent_field(exploration_visits, ROUTE_SCENT_FADE_RATE * 1.5, delta)


func _decay_scent_field(field: Dictionary, fade_rate: float, delta: float) -> void:
	var fade_multiplier := exp(-fade_rate * delta)
	for cell in field.keys():
		var strength := float(field[cell]) * fade_multiplier
		if strength < 0.02:
			field.erase(cell)
		else:
			field[cell] = strength


func _update_danger_trails(delta: float) -> void:
	for intruder in intruders:
		var node := intruder.get("node") as Node2D
		if is_instance_valid(node):
			_deposit_route_scent(danger_route_trails, to_local(node.global_position), minf(4.0 * delta, 0.25))


func _trail_cell(position_value: Vector2) -> Vector2i:
	return Vector2i(floori(position_value.x / TRAIL_CELL_SIZE), floori(position_value.y / TRAIL_CELL_SIZE))


func _deposit_route_scent(field: Dictionary, position_value: Vector2, amount: float) -> void:
	var cell := _trail_cell(position_value)
	field[cell] = minf(8.0, float(field.get(cell, 0.0)) + amount)


func _route_scent_at(field: Dictionary, position_value: Vector2) -> float:
	return float(field.get(_trail_cell(position_value), 0.0))


func _update_individual_workers(delta: float) -> void:
	worker_spatial_grid.clear()
	worker_target_counts.clear()
	for ant in worker_ants:
		if not is_instance_valid(ant) or ant.is_dead:
			continue
		var cell := _trail_cell(ant.position)
		var cell_ants: Array = worker_spatial_grid.get(cell, [])
		cell_ants.append(ant)
		worker_spatial_grid[cell] = cell_ants
		if is_instance_valid(ant.food_source) and ant.forage_state in ["to_food", "to_harvest", "harvesting"]:
			var source_id: int = ant.food_source.get_instance_id()
			worker_target_counts[source_id] = int(worker_target_counts.get(source_id, 0)) + 1
	for ant in worker_ants:
		if not is_instance_valid(ant) or ant.is_dead:
			continue
		_update_one_worker(ant, delta)


func _update_one_worker(ant: AntParticle, delta: float) -> void:
	ant.forage_commitment = maxf(0.0, ant.forage_commitment - delta)
	ant.forage_decision_remaining = maxf(0.0, ant.forage_decision_remaining - delta)
	var source := ant.food_source
	if is_instance_valid(source) and int(source.get("food_remaining")) <= 0:
		ant.food_source = null
		if ant.carried_food > 0:
			_begin_worker_return(ant)
		else:
			ant.forage_state = "exploring"
			ant.forage_explore_remaining = 0.0
		source = null
	if ant.carried_food > 0 and ant.forage_state != "returning":
		_begin_worker_return(ant)
	_update_worker_stuck(ant, delta)
	if _worker_should_avoid_danger(ant):
		ant.forage_state = "avoiding"
		ant.forage_avoid_remaining = 1.0
		var intruder := _nearest_intruder(ant.global_position)
		var intruder_node := intruder.get("node") as Node2D
		var away := ant.position - to_local(intruder_node.global_position)
		if away.length_squared() < 0.01:
			away = Vector2.RIGHT.rotated(random.randf_range(0.0, TAU))
		ant.set_target(ant.position + away.normalized() * 24.0)
	match ant.forage_state:
		"returning":
			ant.set_target(ant.forage_return_position)
			_move_worker_step(ant, ant.forage_return_position, delta, -1)
			_deposit_worker_route(ant, food_route_trails, 0.5)
			if ant.position.distance_to(ant.forage_return_position) <= ARRIVAL_TOLERANCE:
				ant.position = ant.forage_return_position
				GameState.add_food(ant.carried_food)
				ant.carried_food = 0
				ant.set_food_carrying_visual(false)
				ant.food_source = null
				ant.is_returning_food = false
				ant.forage_state = "exploring"
				ant.forage_decision_remaining = 0.0
		"harvesting":
			ant.food_gather_remaining = maxf(0.0, ant.food_gather_remaining - delta)
			ant.set_state(AntParticle.State.gathering)
			if ant.food_gather_remaining <= 0.0:
				_begin_worker_return(ant)
		"to_food":
			_update_worker_food_task(ant, source, delta)
		"to_harvest":
			_update_worker_harvest(ant, source, delta)
		"avoiding":
			_move_worker_step(ant, ant.target_position, delta, 0)
			ant.forage_avoid_remaining -= delta
			if ant.forage_avoid_remaining <= 0.0:
				ant.forage_state = "to_food" if is_instance_valid(ant.food_source) else "exploring"
				ant.forage_decision_remaining = 0.0
		_:
			_update_worker_exploration(ant, delta)


func _update_worker_food_task(ant: AntParticle, source: Node2D, delta: float) -> void:
	if not is_instance_valid(source):
		ant.food_source = null
		ant.forage_state = "exploring"
		ant.forage_decision_remaining = 0.0
		ant.forage_explore_remaining = 0.0
		return
	if ant.forage_commitment <= 0.0 and ant.forage_decision_remaining <= 0.0:
		var alternative := _choose_individual_food_source(ant)
		if is_instance_valid(alternative) and alternative != source:
			var current_score := _worker_source_score(ant, source)
			var alternative_score := _worker_source_score(ant, alternative)
			if alternative_score > current_score * 1.25:
				_assign_worker_food_source(ant, alternative)
				source = alternative
				ant.set_target(to_local(source.global_position))
		ant.forage_commitment = random.randf_range(2.5, 5.0)
		ant.forage_decision_remaining = 0.5
	var source_position := to_local(source.global_position)
	var gather_radius := source.scale.x + 2.0
	if ant.position.distance_to(source_position) <= gather_radius:
		var angle := random.randf_range(0.0, TAU)
		var radius := sqrt(random.randf()) * (source.scale.x + 1.0)
		ant.set_target(source_position + Vector2.RIGHT.rotated(angle) * radius)
		ant.forage_state = "to_harvest"
		return
	ant.set_target(source_position)
	_move_worker_step(ant, source_position, delta, 1)
	_deposit_worker_route(ant, home_route_trails, 0.35)


func _update_worker_harvest(ant: AntParticle, source: Node2D, delta: float) -> void:
	if not is_instance_valid(source) or int(source.get("food_remaining")) <= 0:
		ant.food_source = null
		if ant.carried_food > 0:
			_begin_worker_return(ant)
		else:
			ant.forage_state = "exploring"
			ant.forage_explore_remaining = 0.0
		return
	_move_worker_step(ant, ant.target_position, delta, 1)
	if ant.position.distance_to(ant.target_position) > ARRIVAL_TOLERANCE:
		return
	ant.position = ant.target_position
	var carry_bonus := GameState.carry_capacity_level if queen_ant_mode else GameState.inc1_carry_total
	var food_collected := int(source.call("harvest", food_per_ant_per_trip + carry_bonus))
	ant.carried_food += food_collected
	ant.set_food_carrying_visual(ant.carried_food > 0)
	if int(source.get("food_remaining")) > 0:
		_reinforce_food_trail(source, food_collected)
	ant.gathered_this_trip = true
	ant.food_gather_remaining = food_gather_pause_duration * (pow(0.9, GameState.inc1_gathering_time_level) if not queen_ant_mode else 1.0)
	ant.set_state(AntParticle.State.gathering)
	if int(source.get("food_remaining")) <= 0:
		ant.food_source = null
		_begin_worker_return(ant)
	else:
		ant.forage_state = "harvesting"


func _update_worker_exploration(ant: AntParticle, delta: float) -> void:
	ant.forage_explore_remaining = maxf(0.0, ant.forage_explore_remaining - delta)
	if ant.forage_decision_remaining <= 0.0:
		var source := _choose_individual_food_source(ant)
		if is_instance_valid(source):
			_assign_worker_food_source(ant, source)
			ant.forage_state = "to_food"
			ant.forage_commitment = random.randf_range(2.5, 5.0)
			ant.set_target(to_local(source.global_position))
			return
		ant.forage_decision_remaining = random.randf_range(0.6, 1.2)
	if ant.forage_explore_remaining <= 0.0 or ant.position.distance_to(ant.target_position) <= ARRIVAL_TOLERANCE:
		_assign_worker_exploration_target(ant)
	_move_worker_step(ant, ant.target_position, delta, 2)
	_deposit_worker_route(ant, home_route_trails, 0.08)


func _assign_worker_exploration_target(ant: AntParticle) -> void:
	var random_direction := Vector2.RIGHT.rotated(random.randf_range(0.0, TAU))
	var nearest_source := _nearest_live_food_source(ant.position)
	var preferred_direction := Vector2.ZERO
	if is_instance_valid(nearest_source):
		preferred_direction = to_local(nearest_source.global_position) - ant.position
	else:
		preferred_direction = to_local(_random_queen_drop_position(ant.global_position)) - ant.position
	if preferred_direction.length_squared() > 0.01:
		# Keep exploration variable, while making its overall drift follow food.
		var skewed_direction := preferred_direction.normalized() * 0.5 + random_direction * 0.8
		if skewed_direction.length_squared() > 0.01:
			random_direction = skewed_direction.normalized()
	var distance := random.randf_range(18.0, 42.0)
	ant.set_target(ant.position + random_direction * distance)
	ant.forage_explore_remaining = random.randf_range(2.0, 4.5)


func _nearest_live_food_source(from_position: Vector2) -> Node2D:
	var nearest_source: Node2D
	var nearest_distance := INF
	for candidate in get_tree().get_nodes_in_group("food_polygons"):
		var source := candidate as Node2D
		if not is_instance_valid(source) or int(source.get("food_remaining")) <= 0:
			continue
		var distance := from_position.distance_to(to_local(source.global_position))
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_source = source
	return nearest_source


func _choose_individual_food_source(ant: AntParticle) -> Node2D:
	var candidates: Array[Node2D] = []
	var weights: Array[float] = []
	var total_weight := 0.0
	for candidate in get_tree().get_nodes_in_group("food_polygons"):
		var source := candidate as Node2D
		if not is_instance_valid(source) or int(source.get("food_remaining")) <= 0:
			continue
		if ant.position.distance_to(to_local(source.global_position)) > WORKER_SENSE_RADIUS:
			continue
		var weight := _worker_source_score(ant, source)
		if source == ant.food_source:
			weight *= 0.8
		candidates.append(source)
		weights.append(weight)
		total_weight += weight
	if candidates.is_empty():
		return null
	var selection := random.randf_range(0.0, total_weight)
	for index in range(candidates.size()):
		selection -= weights[index]
		if selection <= 0.0:
			return candidates[index]
	return candidates.back()


func _worker_source_score(ant: AntParticle, source: Node2D) -> float:
	var distance := ant.position.distance_to(to_local(source.global_position))
	var source_id: int = source.get_instance_id()
	var scent := float(food_trails.get(source_id, 0.0))
	var remaining := float(source.get("food_remaining"))
	var crowding := _count_workers_near_source(source)
	var claimed_workers := int(worker_target_counts.get(source_id, 0))
	if ant.food_source == source and ant.forage_state in ["to_food", "to_harvest", "harvesting"]:
		claimed_workers = maxi(0, claimed_workers - 1)
	crowding += claimed_workers
	var food_value := 1.0 + log(1.0 + remaining) * 0.35
	return food_value * (1.0 + scent * 0.7) / ((1.0 + distance / 80.0) * (1.0 + float(crowding) * 0.35))


func _assign_worker_food_source(ant: AntParticle, source: Node2D) -> void:
	var previous_source := ant.food_source
	if is_instance_valid(previous_source) and ant.forage_state in ["to_food", "to_harvest", "harvesting"]:
		var previous_id: int = previous_source.get_instance_id()
		worker_target_counts[previous_id] = maxi(0, int(worker_target_counts.get(previous_id, 0)) - 1)
	ant.food_source = source
	if is_instance_valid(source):
		var source_id: int = source.get_instance_id()
		worker_target_counts[source_id] = int(worker_target_counts.get(source_id, 0)) + 1


func _begin_worker_return(ant: AntParticle) -> void:
	ant.set_food_carrying_visual(ant.carried_food > 0)
	ant.forage_state = "returning"
	ant.is_returning_food = true
	var angle := random.randf_range(0.0, TAU)
	var radius := sqrt(random.randf()) * QUEEN_DROP_HALF_SIZE
	var dropoff := to_local(_random_queen_drop_position(ant.global_position))
	ant.forage_return_position = dropoff + Vector2.RIGHT.rotated(angle) * radius
	ant.set_target(ant.forage_return_position)
	ant.set_state(AntParticle.State.walking)


func _worker_should_avoid_danger(ant: AntParticle) -> bool:
	if ant.forage_state in ["returning", "avoiding"]:
		return false
	var intruder := _nearest_intruder(ant.global_position)
	var intruder_node := intruder.get("node") as Node2D
	return is_instance_valid(intruder_node) and ant.global_position.distance_to(intruder_node.global_position) <= WORKER_DANGER_RADIUS


func _nearest_intruder(from_position: Vector2) -> Dictionary:
	var nearest: Dictionary = {}
	var nearest_distance := INF
	for intruder in intruders:
		var node := intruder.get("node") as Node2D
		if not is_instance_valid(node):
			continue
		var distance := from_position.distance_to(node.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = intruder
	return nearest


func _update_worker_stuck(ant: AntParticle, delta: float) -> void:
	if ant.forage_state in ["harvesting", "avoiding"]:
		ant.forage_stuck_timer = 0.0
		return
	ant.forage_stuck_check_remaining -= delta
	if ant.forage_stuck_check_remaining > 0.0:
		return
	var interval := 0.75
	if ant.position.distance_to(ant.forage_last_check_position) < 0.75 and ant.position.distance_to(ant.target_position) > ARRIVAL_TOLERANCE:
		ant.forage_stuck_timer += interval
	else:
		ant.forage_stuck_timer = 0.0
	ant.forage_last_check_position = ant.position
	ant.forage_stuck_check_remaining = interval
	if ant.forage_stuck_timer >= WORKER_STUCK_TIMEOUT:
		ant.forage_stuck_timer = 0.0
		ant.food_source = null if ant.carried_food <= 0 else ant.food_source
		if ant.carried_food > 0:
			_begin_worker_return(ant)
		else:
			ant.forage_state = "exploring"
			ant.forage_commitment = 0.0
			ant.forage_explore_remaining = 0.0
			_assign_worker_exploration_target(ant)


func _deposit_worker_route(ant: AntParticle, field: Dictionary, amount: float) -> void:
	var cell := _trail_cell(ant.position)
	if cell == ant.forage_last_trail_cell:
		return
	ant.forage_last_trail_cell = cell
	_deposit_route_scent(field, ant.position, amount)


func _move_worker_step(ant: AntParticle, destination: Vector2, delta: float, scent_direction: int) -> void:
	ant.set_state(AntParticle.State.walking)
	var offset := destination - ant.position
	if offset.length_squared() <= 0.0001:
		return
	var desired := offset.normalized()
	var look_ahead := TRAIL_CELL_SIZE
	var best_direction := desired
	var best_score := -INF
	var current_food_scent := _route_scent_at(food_route_trails, ant.position)
	var current_home_scent := _route_scent_at(home_route_trails, ant.position)
	for direction in ANT_MOVE_DIRECTIONS:
		var probe := ant.position + direction * look_ahead
		var score := direction.dot(desired) * 2.0
		if scent_direction > 0:
			score += (_route_scent_at(food_route_trails, probe) - current_food_scent) * 0.35
		elif scent_direction < 0:
			score += (_route_scent_at(home_route_trails, probe) - current_home_scent) * 0.35
		else:
			score -= _route_scent_at(exploration_visits, probe) * 0.12
		if scent_direction == 2:
			score += (_route_scent_at(food_route_trails, probe) - current_food_scent) * 0.2
		score -= _route_scent_at(danger_route_trails, probe) * 0.35
		for other_ant in _nearby_workers(probe, 3.5):
			if other_ant != ant and other_ant.position.distance_squared_to(probe) < 12.25:
				score -= 1.4
		score += random.randf_range(-0.04, 0.04)
		if score > best_score:
			best_score = score
			best_direction = direction
	var step_distance := ant.move_speed * delta
	if offset.length() <= step_distance:
		ant.position = destination
		return
	ant.heading = best_direction
	ant.position += best_direction * step_distance
	ant.rotation = ant.heading.angle() + PI * 0.5
	_deposit_route_scent(exploration_visits, ant.position, 0.02)


func _nearby_workers(center: Vector2, radius: float) -> Array[AntParticle]:
	var nearby: Array[AntParticle] = []
	var center_cell := _trail_cell(center)
	var cell_radius := ceili(radius / TRAIL_CELL_SIZE) + 1
	for x_offset in range(-cell_radius, cell_radius + 1):
		for y_offset in range(-cell_radius, cell_radius + 1):
			var cell := center_cell + Vector2i(x_offset, y_offset)
			var cell_ants: Array = worker_spatial_grid.get(cell, [])
			for member in cell_ants:
				var ant := member as AntParticle
				if is_instance_valid(ant) and not ant.is_dead and ant.position.distance_to(center) <= radius:
					nearby.append(ant)
	return nearby


func _reinforce_food_trail(source: Node2D, food_collected: int) -> void:
	if food_collected <= 0:
		return
	var source_id: int = source.get_instance_id()
	var current_strength := float(food_trails.get(source_id, 0.0))
	food_trails[source_id] = minf(8.0, current_strength + 0.5 + float(food_collected) * 0.15)


func _spawn_colonies() -> void:
	var workers_to_spawn := GameState.saved_worker_amount if GameState.has_saved_game else (WORKER_COUNT if spawn_workers else 0)
	var saved_queen_count := mini(GameState.saved_queen_amount, 10) if not queen_ant_mode else GameState.saved_queen_amount
	var queens_to_spawn := saved_queen_count if GameState.has_saved_game else QUEEN_COUNT
	var warriors_to_spawn := GameState.saved_warrior_amount if GameState.has_saved_game else (WARRIOR_COUNT if spawn_warriors else 0)
	var farmers_to_spawn := GameState.saved_farmer_amount if GameState.has_saved_game else 0
	var saved_queen_positions: Variant = GameState.saved_ant_positions.get("queens", []) if GameState.has_saved_game and GameState.saved_snapshot_mode == queen_ant_mode else []
	for index in range(queens_to_spawn):
		var queen := _create_ant(AntParticle.AntType.QUEEN)
		var dropoff_position := _queen_drop_position(index)
		var saved_position := dropoff_position
		if saved_queen_positions is Array and index < saved_queen_positions.size():
			var saved_entry: Variant = saved_queen_positions[index]
			if saved_entry is Array and saved_entry.size() >= 2:
				saved_position = Vector2(float(saved_entry[0]), float(saved_entry[1]))
		queen.position = saved_position
		queen.idle_anchor = dropoff_position
		if saved_position.distance_to(dropoff_position) > ARRIVAL_TOLERANCE:
			queen.set_target(dropoff_position)
			queen.set_state(AntParticle.State.walking)
		queen.combat_health = QUEEN_HEALTH
		queen.combat_max_health = QUEEN_HEALTH
		if index < GameState.saved_queen_health.size():
			queen.combat_health = clampi(int(GameState.saved_queen_health[index]), 0, QUEEN_HEALTH)
		queen._update_health_legs()
		queen_ants.append(queen)
	for _index in range(workers_to_spawn):
		var worker := _create_ant(AntParticle.AntType.WORKER)
		_register_worker(worker)
		if queen_ant_mode and GameState.has_saved_game and GameState.saved_snapshot_mode == queen_ant_mode and _index < GameState.saved_worker_lifetimes.size():
			worker.lifetime_remaining = maxf(0.0, float(GameState.saved_worker_lifetimes[_index]))
	_restore_ant_positions("workers", worker_ants)
	for index in range(warriors_to_spawn):
		var health := _warrior_max_health()
		if index < GameState.saved_warrior_health.size():
			health = clampi(int(GameState.saved_warrior_health[index]), 0, _warrior_max_health())
		_spawn_warrior(health)
	_restore_ant_positions("warriors", warrior_ants)
	for index in range(farmers_to_spawn):
		var farmer := _spawn_farmer()
		if index < GameState.saved_farmer_carries.size():
			farmer.carried_proteins = maxi(0, int(GameState.saved_farmer_carries[index]))
	_restore_ant_positions("farmers", farmer_ants)
	_set_idle_queens()
	_refresh_patrol_boundary()
	GameState.queen_count = queen_ants.size()
	GameState.worker_count = worker_ants.size()
	GameState.warrior_count = warrior_ants.size()
	GameState.farmer_count = farmer_ants.size()


func _on_stockpile_food_changed(amount: int) -> void:
	if amount <= _last_observed_food:
		_last_observed_food = amount
		return
	_last_observed_food = amount
	for queen in queen_ants:
		var queen_sprite := queen.get_node_or_null("AntSprite") as Sprite2D
		if not is_instance_valid(queen_sprite):
			continue
		var tween := create_tween()
		tween.tween_property(queen_sprite, "modulate", Color(1.8, 1.55, 0.75, 1.0), 0.12)
		tween.tween_property(queen_sprite, "modulate", Color.WHITE, 0.55)
	_update_stockpile_visual()


func _create_stockpile_visual() -> void:
	stockpile_patch = _make_stockpile_layer("FoodStockpile", 30.0, 20.0, -3)
	stockpile_middle = _make_stockpile_layer("FoodStockpileMiddle", 21.0, 14.0, -2)
	stockpile_core = _make_stockpile_layer("FoodStockpileCore", 11.0, 8.0, -1)
	var random_grain := RandomNumberGenerator.new()
	random_grain.seed = 483921
	for index in range(54):
		var grain := Polygon2D.new()
		grain.name = "FoodGrain_%d" % index
		grain.z_index = 0
		grain.color = Color(0.95, 0.78, 0.51, 0.0)
		var radius := random_grain.randf_range(0.45, 0.8)
		var grain_polygon := PackedVector2Array()
		for point_index in range(7):
			var angle := TAU * float(point_index) / 7.0
			grain_polygon.append(Vector2(cos(angle), sin(angle)) * radius)
		grain.polygon = grain_polygon
		grain.position = QUEEN_SPAWN_POSITION + Vector2(random_grain.randf_range(-27.0, 27.0), random_grain.randf_range(-17.0, 17.0))
		add_child(grain)
		stockpile_grains.append(grain)
	set_stockpile_background_skin(GameState.background_skin)
	_update_stockpile_visual()


func set_stockpile_background_skin(skin_id: String) -> void:
	stockpile_background_skin = skin_id
	if not is_instance_valid(stockpile_patch):
		return
	stockpile_patch.texture = GameState.get_background_skin_texture(skin_id)
	stockpile_patch.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	var texture_uv := PackedVector2Array()
	for point in stockpile_patch.polygon:
		var world_point := to_global(stockpile_patch.position + point)
		texture_uv.append(world_point / 125.4)
	stockpile_patch.uv = texture_uv
	_update_stockpile_visual()


func _make_stockpile_layer(layer_name: String, radius_x: float, radius_y: float, layer_z: int) -> Polygon2D:
	var layer := Polygon2D.new()
	layer.name = layer_name
	layer.position = QUEEN_SPAWN_POSITION
	layer.z_index = layer_z
	var outline := PackedVector2Array()
	for index in range(48):
		var angle := TAU * float(index) / 48.0
		var edge_noise := 0.94 + 0.06 * sin(angle * 5.0 + 0.7)
		outline.append(Vector2(cos(angle) * radius_x, sin(angle) * radius_y) * edge_noise)
	layer.polygon = outline
	add_child(layer)
	return layer


func _update_stockpile_visual() -> void:
	if not is_instance_valid(stockpile_patch):
		return
	var ant_count := GameState.worker_count + GameState.warrior_count + GameState.farmer_count + GameState.queen_count
	var next_ant_cost := GameState.inc1_ant_cost if not queen_ant_mode else GameState.worker_cost
	var threshold := maxi(1, next_ant_cost * maxi(1, ant_count))
	var fullness := clampf(float(GameState.food_amount) / float(threshold), 0.0, 1.0)
	var visible_brightness := 0.0 if GameState.food_amount <= 0 else 0.24 + 0.76 * sqrt(fullness)
	var patch_tint := Color(0.52, 0.73, 0.28)
	var middle_tint := Color(0.9, 0.63, 0.34)
	match stockpile_background_skin:
		"beach":
			patch_tint = Color(1.0, 0.82, 0.52)
			middle_tint = Color(0.95, 0.70, 0.40)
		"void":
			patch_tint = Color(0.58, 0.65, 0.82)
			middle_tint = Color(0.82, 0.64, 0.39)
		"soil":
			patch_tint = Color(1.0, 0.78, 0.55)
			middle_tint = Color(0.88, 0.55, 0.31)
	stockpile_patch.color = Color(patch_tint.r, patch_tint.g, patch_tint.b, visible_brightness * 0.72)
	stockpile_middle.color = Color(middle_tint.r, middle_tint.g, middle_tint.b, visible_brightness * 0.82)
	stockpile_core.color = Color(1.0, 0.8, 0.48, visible_brightness * 0.92)
	for index in range(stockpile_grains.size()):
		var grain := stockpile_grains[index]
		var visible_fraction := clampf(visible_brightness * 1.8 - float(index % 9) / 10.0, 0.0, 1.0)
		grain.color = Color(0.98, 0.81, 0.54, visible_fraction)


func _create_ant(ant_type) -> AntParticle:
	var ant := ANT_SCENE.instantiate() as AntParticle
	ant.ant_type = ant_type
	match ant_type:
		AntParticle.AntType.QUEEN:
			ant.z_index = QUEEN_Z_INDEX
		AntParticle.AntType.WARRIOR:
			ant.z_index = WARRIOR_Z_INDEX
		AntParticle.AntType.WORKER:
			ant.z_index = WORKER_Z_INDEX
		AntParticle.AntType.FARMER:
			ant.z_index = WORKER_Z_INDEX
	ant.move_speed = _move_speed_for_type(ant_type)
	if ant_type == AntParticle.AntType.WORKER and super_food_speed_remaining > 0.0:
		ant.move_speed *= SUPER_FOOD_SPEED_MULTIPLIER
	add_child(ant)
	return ant


func _move_speed_for_type(ant_type) -> float:
	var speed_multiplier := minf(2.0, pow(1.1, GameState.inc1_speed_level)) if not queen_ant_mode else pow(1.1, GameState.speed_level)
	if ant_type == AntParticle.AntType.WARRIOR:
		speed_multiplier *= pow(1.1, GameState.warrior_training_level)
	return ant_speed * speed_multiplier


func _update_super_food_speed(delta: float) -> void:
	if super_food_speed_remaining <= 0.0:
		return
	super_food_speed_remaining = maxf(0.0, super_food_speed_remaining - delta)
	if super_food_speed_remaining > 0.0:
		return
	for ant in worker_ants:
		if is_instance_valid(ant) and not ant.is_dead:
			ant.move_speed = _base_worker_move_speed()


func _base_worker_move_speed() -> float:
	var speed_multiplier := minf(2.0, pow(1.1, GameState.inc1_speed_level)) if not queen_ant_mode else pow(1.1, GameState.speed_level)
	return ant_speed * speed_multiplier


func _spawn_super_food(source: Node2D) -> void:
	if not get_tree().get_nodes_in_group("super_food_collectibles").is_empty():
		return
	var super_food := SUPER_FOOD_SCENE.instantiate() as Area2D
	add_child(super_food)
	super_food.position = to_local(source.global_position)
	super_food.collected.connect(_on_super_food_collected)


func _on_super_food_collected() -> void:
	if super_food_speed_remaining <= 0.0:
		for ant in worker_ants:
			if is_instance_valid(ant) and not ant.is_dead:
				ant.move_speed *= SUPER_FOOD_SPEED_MULTIPLIER
	super_food_speed_remaining = SUPER_FOOD_SPEED_DURATION


func _spawn_twig_collectible(source: Node2D) -> void:
	if get_tree().get_nodes_in_group("twig_collectibles").size() >= MAX_FIELD_TWIGS:
		return
	var twig := TWIG_COLLECTIBLE_SCENE.instantiate() as Area2D
	food_sources_container.add_child(twig)
	twig.position = food_sources_container.to_local(source.global_position)
	twig.connect("collected", _on_twig_collectible_collected.bind(twig))
	save_colony()


func _on_twig_collectible_collected(twig: Node2D) -> void:
	if not is_instance_valid(twig):
		return
	var twig_position := twig.global_position
	for index in range(LEAFS_PER_TWIG):
		var leaf := FOOD_DROP_SCENE.instantiate() as Polygon2D
		food_sources_container.add_child(leaf)
		var angle := TAU * float(index) / float(LEAFS_PER_TWIG) + random.randf_range(-0.18, 0.18)
		var radius := random.randf_range(6.0, 24.0)
		leaf.position = food_sources_container.to_local(twig_position) + Vector2.RIGHT.rotated(angle) * radius
		leaf.call("initialize_leaf", FOOD_PER_LEAF)
		leaf.connect("player_collected", _on_worker_food_drop_collected)
		leaf.connect("depleted", _on_food_drop_depleted)
	save_colony()


func _register_worker(ant: AntParticle) -> void:
	if not is_instance_valid(ant) or ant.is_dead:
		return
	if queen_ant_mode:
		ant.lifetime_remaining = 30.0 + 10.0 * GameState.worker_lifetime_level
	ant.position = to_local(_random_queen_drop_position(to_global(QUEEN_SPAWN_POSITION)))
	ant.heading = Vector2.RIGHT.rotated(random.randf_range(0.0, TAU))
	ant.idle_anchor = ant.position
	ant.rotation = ant.heading.angle() - PI * 0.5
	ant.forage_state = "exploring"
	ant.forage_decision_remaining = 0.0
	ant.forage_commitment = 0.0
	ant.forage_last_check_position = ant.position
	worker_ants.append(ant)
	_rebalance_worker_groups()
	var group_state := _group_for_new_worker(ant.global_position)
	if group_state.is_empty():
		group_state = _create_worker_group()
	group_state["ants"].append(ant)


func _group_for_new_worker(spawn_position: Vector2, create_if_missing: bool = true) -> Dictionary:
	var desired_group_count := mini(queen_ants.size(), worker_ants.size())
	if create_if_missing and desired_group_count > 0 and _active_worker_group_count() < desired_group_count:
		return _create_worker_group()
	var nearest_group: Dictionary = {}
	var nearest_distance := 0.0
	var smallest_group_size := 2147483647
	for candidate in worker_groups:
		var group_state: Dictionary = candidate
		_prune_dead_workers_from_group(group_state)
		var group_ants: Array = group_state["ants"]
		if group_state["phase"] in ["orphan_return", "waiting"] or group_ants.is_empty():
			continue
		var leader := group_ants[0] as AntParticle
		var distance := spawn_position.distance_to(leader.global_position)
		if group_ants.size() < smallest_group_size or (group_ants.size() == smallest_group_size and (nearest_group.is_empty() or distance < nearest_distance)):
			smallest_group_size = group_ants.size()
			nearest_distance = distance
			nearest_group = group_state
	if not nearest_group.is_empty():
		return nearest_group
	return {}


func _active_worker_group_count() -> int:
	var count := 0
	for group_state in worker_groups:
		if group_state["phase"] != "orphan_return" and not group_state["ants"].is_empty():
			count += 1
	return count


func _create_worker_group() -> Dictionary:
	var dropoff_position := QUEEN_SPAWN_POSITION
	var queen_index := mini(worker_groups.size(), maxi(0, queen_ants.size() - 1))
	if queen_index < queen_ants.size():
		dropoff_position = queen_ants[queen_index].idle_anchor
	var group_state: Dictionary = {
		"ants": [],
		"destination": dropoff_position,
		"dropoff_position": dropoff_position,
		"return_positions": [],
		"food_source": null,
		"phase": "searching",
	}
	worker_groups.append(group_state)
	return group_state


func _split_largest_worker_group() -> void:
	_rebalance_worker_groups()


func _rebalance_worker_groups() -> void:
	var eligible_worker_count := 0
	for group_state in worker_groups:
		_prune_dead_workers_from_group(group_state)
		if group_state["phase"] != "orphan_return":
			eligible_worker_count += group_state["ants"].size()
	var target_group_count := mini(queen_ants.size(), eligible_worker_count)
	if target_group_count <= 0:
		return

	while _active_worker_group_count() < target_group_count:
		var largest_group: Dictionary = {}
		var largest_size := 1
		for candidate in worker_groups:
			var group_state: Dictionary = candidate
			if group_state["phase"] == "orphan_return":
				continue
			var group_ants: Array = group_state["ants"]
			if group_ants.size() > largest_size:
				largest_size = group_ants.size()
				largest_group = group_state
		if largest_group.is_empty():
			break
		var new_group := _create_worker_group()
		new_group["phase"] = largest_group["phase"]
		new_group["destination"] = largest_group["destination"]
		new_group["food_source"] = largest_group["food_source"]
		var original_ants: Array = largest_group["ants"]
		var split_count := int(floor(float(original_ants.size()) / 2.0))
		for _index in range(split_count):
			new_group["ants"].append(original_ants.pop_back())
		if new_group["phase"] == "returning":
			new_group["destination"] = new_group["dropoff_position"]
			_assign_return_positions(new_group, new_group["dropoff_position"])
			for ant in new_group["ants"]:
				ant.has_reached_destination = false
				ant.set_state(AntParticle.State.walking)

	while _active_worker_group_count() > target_group_count:
		var smallest_group: Dictionary = {}
		var smallest_size := 2147483647
		for candidate in worker_groups:
			var group_state: Dictionary = candidate
			if group_state["phase"] == "orphan_return":
				continue
			var group_ants: Array = group_state["ants"]
			if not group_ants.is_empty() and group_ants.size() < smallest_size:
				smallest_size = group_ants.size()
				smallest_group = group_state
		if smallest_group.is_empty():
			break
		var destination_group := _least_populated_worker_group(smallest_group)
		if destination_group.is_empty():
			break
		var moving_ant: AntParticle = smallest_group["ants"].pop_back()
		_attach_worker_to_group(moving_ant, destination_group)
		if smallest_group["ants"].is_empty():
			worker_groups.erase(smallest_group)

	while true:
		var largest_group: Dictionary = {}
		var largest_size := 0
		var smallest_group: Dictionary = {}
		var smallest_size := 2147483647
		for candidate in worker_groups:
			var group_state: Dictionary = candidate
			if group_state["phase"] == "orphan_return" or group_state["ants"].is_empty():
				continue
			var group_size: int = group_state["ants"].size()
			if group_size > largest_size:
				largest_group = group_state
				largest_size = group_size
			if group_size < smallest_size:
				smallest_group = group_state
				smallest_size = group_size
		if largest_group.is_empty() or largest_size - smallest_size <= 1:
			break
		var moving_ant: AntParticle = largest_group["ants"].pop_back()
		_attach_worker_to_group(moving_ant, smallest_group)

	for group_state in worker_groups:
		if group_state["phase"] == "waiting":
			_start_worker_group_foraging(group_state)


func _least_populated_worker_group(exclude: Dictionary = {}) -> Dictionary:
	var result: Dictionary = {}
	var smallest_size := 2147483647
	for candidate in worker_groups:
		var group_state: Dictionary = candidate
		if group_state == exclude or group_state["phase"] == "orphan_return":
			continue
		var group_ants: Array = group_state["ants"]
		if group_ants.size() < smallest_size:
			smallest_size = group_ants.size()
			result = group_state
	return result


func _spawn_queen_worker() -> void:
	var worker := _create_ant(AntParticle.AntType.WORKER)
	_register_worker(worker)
	worker_count_changed.emit(worker_ants.size())
	GameState.worker_count = worker_ants.size()
	GameState.economy_changed.emit()


func _update_worker_lifetimes(delta: float) -> void:
	if not queen_ant_mode:
		return
	for ant in worker_ants.duplicate():
		ant.lifetime_remaining -= delta
		if ant.lifetime_remaining <= 0.0:
			_remove_worker(ant)


func _remove_worker(ant: AntParticle) -> void:
	# Only workers expire in Queen Ant 1; queens are permanent colony members.
	if ant.ant_type != AntParticle.AntType.WORKER or not worker_ants.has(ant):
		return
	if ant.carried_food > 0:
		_drop_carried_food(ant)
	worker_ants.erase(ant)
	for group_state in worker_groups:
		var group_ants: Array = group_state["ants"]
		group_ants.erase(ant)
	ant.mark_dead()
	_rebalance_worker_groups()
	GameState.worker_count = worker_ants.size()
	worker_count_changed.emit(worker_ants.size())


func _drop_carried_food(ant: AntParticle) -> void:
	var drop := FOOD_DROP_SCENE.instantiate() as Polygon2D
	food_sources_container.add_child(drop)
	drop.position = food_sources_container.to_local(ant.global_position)
	drop.call("initialize", ant.carried_food, Color(1.0, 0.78, 0.18, 1.0), 1.0, true)
	drop.connect("player_collected", _on_worker_food_drop_collected)
	drop.connect("depleted", _on_food_drop_depleted)


func _on_worker_food_drop_collected(amount: int) -> void:
	GameState.add_food(amount)
	save_colony()


func _random_queen_drop_position(origin: Vector2 = Vector2.INF) -> Vector2:
	var queen_position := to_global(QUEEN_SPAWN_POSITION)
	if not queen_ants.is_empty():
		var nearest_distance := INF
		for queen in queen_ants:
			var dropoff_world_position := to_global(queen.idle_anchor)
			var distance := origin.distance_to(dropoff_world_position) if origin != Vector2.INF else dropoff_world_position.distance_to(to_global(QUEEN_SPAWN_POSITION))
			if distance < nearest_distance:
				nearest_distance = distance
				queen_position = dropoff_world_position
	var offset := Vector2(
		random.randf_range(-QUEEN_DROP_HALF_SIZE, QUEEN_DROP_HALF_SIZE),
		random.randf_range(-QUEEN_DROP_HALF_SIZE, QUEEN_DROP_HALF_SIZE)
	)
	return queen_position + offset


func _start_worker_group_foraging(group_state: Dictionary) -> void:
	_prune_dead_workers_from_group(group_state)
	var group_ants: Array = group_state["ants"]
	if group_ants.is_empty():
		return
	group_state["return_positions"] = []
	if group_state["phase"] == "waiting":
		group_state["phase"] = "searching"
	var leader := group_ants[0] as AntParticle
	var source := _nearest_food_source(leader.global_position, group_state)
	group_state["food_source"] = source
	if is_instance_valid(source):
		group_state["destination"] = to_local(source.global_position)
		group_state["phase"] = "outbound"
	else:
		var angle := random.randf_range(0.0, TAU)
		var radius := sqrt(random.randf()) * food_search_range
		group_state["destination"] = group_state["dropoff_position"] + Vector2.RIGHT.rotated(angle) * radius
		group_state["phase"] = "scouting"
	for ant in group_ants:
		ant.is_returning_food = false
		ant.has_reached_destination = false
		ant.scatter_started_this_trip = false
		ant.gathered_this_trip = false
		ant.set_state(AntParticle.State.walking)


func _prune_dead_workers_from_group(group_state: Dictionary) -> void:
	var group_ants: Array = group_state["ants"]
	var old_leader: AntParticle = group_ants[0] if not group_ants.is_empty() else null
	for member in group_ants.duplicate():
		var ant := member as AntParticle
		if not is_instance_valid(ant) or ant.is_dead or not worker_ants.has(ant):
			group_ants.erase(member)
			if is_instance_valid(ant):
				worker_ants.erase(ant)
	if group_ants.is_empty():
		group_state["phase"] = "searching"
		group_state["food_source"] = null
		return
	var leader := group_ants[0] as AntParticle
	if leader == old_leader:
		return
	if group_state["phase"] in ["outbound", "scouting", "gathering"]:
		leader.has_reached_destination = false
		leader.set_target(group_state["destination"])
		leader.set_state(AntParticle.State.walking)
	elif group_state["phase"] == "returning":
		_assign_return_positions(group_state, group_state["destination"])
		for ant in group_ants:
			ant.has_reached_destination = false
			ant.set_state(AntParticle.State.walking)


func _update_worker_groups(delta: float) -> void:
	for group_state in worker_groups.duplicate():
		_prune_dead_workers_from_group(group_state)
		var group_ants: Array = group_state["ants"]
		if group_ants.is_empty():
			continue
		match group_state["phase"]:
			"outbound", "scouting":
				_update_group_travel(group_state, delta)
			"gathering":
				_update_group_gathering(group_state, delta)
			"returning":
				_update_group_return(group_state, delta)
			"orphan_return":
				_update_orphan_return(group_state, delta)
			_:
				_start_worker_group_foraging(group_state)


func _update_idle_workers() -> void:
	for ant in worker_ants:
		if ant.is_dead or ant.state != AntParticle.State.idle:
			continue
		# Reconcile idle workers with a nearby active leader. If none is close,
		# form a new group so the worker can resume foraging on its own.
		var current_group: Dictionary = {}
		for candidate in worker_groups:
			var candidate_ants: Array = candidate["ants"]
			if candidate_ants.has(ant):
				current_group = candidate
				break
		if not current_group.is_empty() and current_group["phase"] == "waiting":
			_start_worker_group_foraging(current_group)
			continue
		if not current_group.is_empty():
			var current_ants: Array = current_group["ants"]
			current_ants.erase(ant)
			if current_ants.is_empty():
				worker_groups.erase(current_group)
		var leader_group := _group_for_new_worker(ant.global_position)
		if leader_group.is_empty():
			ant.set_state(AntParticle.State.idle)
			continue
		var destination_group := leader_group
		ant.has_reached_destination = false
		ant.scatter_started_this_trip = false
		ant.gathered_this_trip = false
		_attach_worker_to_group(ant, destination_group)


func _update_group_travel(group_state: Dictionary, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	var source: Node2D
	if is_instance_valid(group_state["food_source"]):
		source = group_state["food_source"]
	if group_state["phase"] == "outbound" and source == null:
		_start_worker_group_foraging(group_state)
		return
	if source != null:
		group_state["destination"] = to_local(source.global_position)
	var destination: Vector2 = group_state["destination"]
	_move_group_in_formation(group_state, destination, delta)
	if group_state["phase"] == "scouting":
		if not _all_group_ants_arrived(group_ants):
			return
		_start_worker_group_foraging(group_state)
		return
	var leader := group_ants[0] as AntParticle
	if not leader.has_reached_destination:
		return
	group_state["phase"] = "gathering"
	for ant in group_ants:
		if ant.has_reached_destination and not ant.scatter_started_this_trip and is_instance_valid(source):
			_assign_gathering_target(ant, source)


func _assign_gathering_target(ant: AntParticle, source: Node2D) -> void:
	var source_radius := source.global_scale.x
	var angle := random.randf_range(0.0, TAU)
	var radius := sqrt(random.randf()) * (source_radius + 1.0)
	var scatter_point := source.global_position + Vector2.RIGHT.rotated(angle) * radius
	ant.gathered_this_trip = false
	ant.scatter_started_this_trip = true
	ant.has_reached_destination = false
	ant.food_gather_remaining = 0.0
	ant.set_target(to_local(scatter_point))
	ant.set_state(AntParticle.State.walking)


func _assign_return_positions(group_state: Dictionary, center: Vector2) -> void:
	var group_ants: Array = group_state["ants"]
	var slots: Array[Vector2] = []
	var spread_radius := maxf(QUEEN_DROP_HALF_SIZE, sqrt(float(group_ants.size())) * STOCKPILE_SLOT_SPACING)
	for index in range(group_ants.size()):
		var slot := center
		var found_spaced_slot := false
		for _attempt in range(24):
			var angle := random.randf_range(0.0, TAU)
			var radius := sqrt(random.randf()) * spread_radius
			var candidate := center + Vector2.RIGHT.rotated(angle) * radius
			var spaced_from_existing := true
			for existing_slot in slots:
				if candidate.distance_to(existing_slot) < STOCKPILE_SLOT_SPACING:
					spaced_from_existing = false
					break
			if spaced_from_existing:
				slot = candidate
				found_spaced_slot = true
				break
		if not found_spaced_slot:
			var angle := random.randf_range(0.0, TAU)
			var radius := sqrt(random.randf()) * spread_radius
			slot = center + Vector2.RIGHT.rotated(angle) * radius
		slots.append(slot)
	if not slots.is_empty():
		var leader_slot_index := 0
		for index in range(1, slots.size()):
			if slots[index].distance_squared_to(center) < slots[leader_slot_index].distance_squared_to(center):
				leader_slot_index = index
		var leader_slot := slots[leader_slot_index]
		slots[leader_slot_index] = slots[0]
		slots[0] = leader_slot
	group_state["return_positions"] = slots.slice(0, group_ants.size())
	group_state["destination"] = center


func _move_group_to_return_positions(group_state: Dictionary, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	var return_positions: Array = group_state["return_positions"]
	if return_positions.size() != group_ants.size():
		_assign_return_positions(group_state, group_state["destination"])
		return_positions = group_state["return_positions"]
	for index in range(group_ants.size()):
		var ant := group_ants[index] as AntParticle
		if ant.has_reached_destination:
			_update_stockpile_resting(ant, return_positions[index], delta)
			continue
		if not ant.is_returning_food:
			continue
		var target: Vector2 = return_positions[index]
		ant.set_target(target)
		ant.set_state(AntParticle.State.walking)
		ant.move_step(delta)
		if ant.position.distance_to(return_positions[index]) <= ARRIVAL_TOLERANCE:
			ant.position = return_positions[index]
			ant.has_reached_destination = true
			ant.idle_anchor = return_positions[index]
			ant.food_gather_remaining = 0.0
			GameState.add_food(ant.carried_food)
			ant.carried_food = 0
			ant.set_food_carrying_visual(false)
			ant.is_returning_food = false


func _update_stockpile_resting(ant: AntParticle, anchor: Vector2, delta: float) -> void:
	ant.set_state(AntParticle.State.walking)
	if ant.food_gather_remaining > 0.0:
		ant.food_gather_remaining = maxf(0.0, ant.food_gather_remaining - delta)
		return
	if ant.is_at_target(ARRIVAL_TOLERANCE):
		var angle := random.randf_range(0.0, TAU)
		var radius := sqrt(random.randf()) * 3.0
		ant.set_target(anchor + Vector2.RIGHT.rotated(angle) * radius)
		ant.food_gather_remaining = random.randf_range(0.2, 0.8)
		return
	ant.move_step(delta)


func _move_group_in_formation(group_state: Dictionary, destination: Vector2, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	for member in group_ants:
		var ant := member as AntParticle
		if ant.has_reached_destination or ant.scatter_started_this_trip:
			continue
		# Workers travel independently to the same task area. Their own arrival
		# state and gathering scatter keep faster ants from waiting in a line.
		ant.set_target(destination)
		ant.set_state(AntParticle.State.walking)
		ant.move_step(delta)
		if ant.position.distance_to(destination) <= ARRIVAL_TOLERANCE:
			ant.position = destination
			ant.has_reached_destination = true


func _all_group_ants_arrived(group_ants: Array) -> bool:
	for ant in group_ants:
		if not (ant as AntParticle).has_reached_destination:
			return false
	return true


func _update_group_gathering(group_state: Dictionary, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	var source := group_state["food_source"] as Node2D
	if is_instance_valid(source):
		_move_group_in_formation(group_state, to_local(source.global_position), delta)
	for ant in group_ants:
		if ant.gathered_this_trip:
			continue
		if not is_instance_valid(source):
			ant.gathered_this_trip = true
			continue
		if ant.has_reached_destination and not ant.scatter_started_this_trip:
			_assign_gathering_target(ant, source)
			continue
		if not ant.scatter_started_this_trip:
			continue
		ant.move_step(delta)
		if ant.position.distance_to(ant.target_position) > ARRIVAL_TOLERANCE:
			continue
		ant.position = ant.target_position
		var carry_bonus := GameState.carry_capacity_level if queen_ant_mode else GameState.inc1_carry_total
		var food_collected := int(source.call("harvest", food_per_ant_per_trip + carry_bonus))
		ant.carried_food += food_collected
		ant.set_food_carrying_visual(ant.carried_food > 0)
		if int(source.get("food_remaining")) > 0:
			_reinforce_food_trail(source, food_collected)
		ant.gathered_this_trip = true
		var gathering_multiplier := pow(0.9, GameState.inc1_gathering_time_level) if not queen_ant_mode else 1.0
		ant.food_gather_remaining = food_gather_pause_duration * gathering_multiplier
		ant.set_state(AntParticle.State.gathering)
	for ant in group_ants:
		if ant.gathered_this_trip and ant.food_gather_remaining > 0.0:
			ant.food_gather_remaining = maxf(0.0, ant.food_gather_remaining - delta)
	var return_positions: Array = group_state["return_positions"]
	var assigned_return_positions := return_positions.size() == group_ants.size()
	for ant in group_ants:
		if ant.gathered_this_trip and ant.food_gather_remaining <= 0.0 and not ant.is_returning_food:
			if not assigned_return_positions:
				_assign_return_positions(group_state, group_state["dropoff_position"])
				return_positions = group_state["return_positions"]
				assigned_return_positions = true
			ant.is_returning_food = true
			ant.has_reached_destination = false
			ant.scatter_started_this_trip = false
			ant.set_state(AntParticle.State.walking)
	if assigned_return_positions:
		_move_group_to_return_positions(group_state, delta)
	if _all_group_ants_arrived(group_ants):
		# Each ant returns as soon as its own gathering pause ends. The group
		# chooses its next source after every member has delivered its cargo.
		group_state["phase"] = "returning"


func _update_group_return(group_state: Dictionary, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	_move_group_to_return_positions(group_state, delta)
	if not _all_group_ants_arrived(group_ants):
		return
	for ant in group_ants:
		ant.gathered_this_trip = false
		ant.has_reached_destination = false
	group_state["food_source"] = null
	_start_worker_group_foraging(group_state)


func _update_orphan_return(group_state: Dictionary, delta: float) -> void:
	var group_ants: Array = group_state["ants"]
	_move_group_to_return_positions(group_state, delta)
	if not _all_group_ants_arrived(group_ants):
		return
	var ant := group_ants[0] as AntParticle
	worker_groups.erase(group_state)
	group_ants.clear()
	_reassign_worker_after_source_depletion(ant)


func _nearest_food_source(origin: Vector2, requesting_group: Dictionary) -> Node2D:
	var candidates: Array[Node2D] = []
	var weights: Array[float] = []
	var total_weight := 0.0
	for candidate in get_tree().get_nodes_in_group("food_polygons"):
		var source := candidate as Node2D
		if not is_instance_valid(source) or int(source.get("food_remaining")) <= 0:
			continue
		var claimed_by_another_group := false
		for other_candidate in worker_groups:
			var other_group: Dictionary = other_candidate
			if other_group == requesting_group or other_group["phase"] not in ["outbound", "gathering"]:
				continue
			if other_group["food_source"] == source:
				claimed_by_another_group = true
				break
		if claimed_by_another_group:
			continue
		var distance := origin.distance_to(source.global_position)
		var source_id: int = source.get_instance_id()
		var trail_strength := float(food_trails.get(source_id, 0.0))
		var remaining_food := float(source.get("food_remaining"))
		var nearby_workers := _count_workers_near_source(source)
		var food_value := 1.0 + log(1.0 + remaining_food) * 0.35
		var trail_value := 1.0 + trail_strength * 0.7
		var distance_cost := 1.0 + distance / 80.0
		var crowding_cost := 1.0 + float(nearby_workers) * 0.35
		var weight := food_value * trail_value / (distance_cost * crowding_cost)
		candidates.append(source)
		weights.append(weight)
		total_weight += weight
	if candidates.is_empty():
		return null
	var choice := random.randf_range(0.0, total_weight)
	for index in range(candidates.size()):
		choice -= weights[index]
		if choice <= 0.0:
			return candidates[index]
	return candidates.back()


func _count_workers_near_source(source: Node2D) -> int:
	var source_position := to_local(source.global_position)
	var crowding_radius := 12.0 + source.scale.x * 2.0
	return _nearby_workers(source_position, crowding_radius).size()


func _set_idle_queens() -> void:
	for queen in queen_ants:
		if queen.state == AntParticle.State.walking:
			continue
		queen.set_state(AntParticle.State.idle)
		_assign_idle_target(queen)


func _update_idle_queens(delta: float) -> void:
	for queen in queen_ants:
		if queen.state == AntParticle.State.walking:
			queen.move_step(delta)
			if queen.is_at_target(ARRIVAL_TOLERANCE):
				queen.position = queen.target_position
				queen.set_state(AntParticle.State.idle)
				_assign_idle_target(queen)
			continue
		if queen.state == AntParticle.State.idle:
			if queen.is_at_target(ARRIVAL_TOLERANCE):
				_assign_idle_target(queen)
			queen.move_step(delta)


func _draw_patrol_radius() -> void:
	patrol_boundary = Polygon2D.new()
	patrol_boundary.name = "PatrolRadius"
	add_child(patrol_boundary)
	_refresh_patrol_boundary()


func _refresh_patrol_boundary() -> void:
	if not is_instance_valid(patrol_boundary):
		return
	for old_circle in get_tree().get_nodes_in_group("patrol_circles"):
		old_circle.queue_free()
	var circles := queen_ants.size() if not queen_ants.is_empty() else 1
	var vertices := PackedVector2Array()
	var segments: Array[PackedInt32Array] = []
	const SEGMENT_COUNT: int = 64
	for index in range(SEGMENT_COUNT):
		var direction := Vector2.RIGHT.rotated(TAU * index / SEGMENT_COUNT)
		vertices.append(direction * _patrol_radius())
		vertices.append(direction * (_patrol_radius() - 1.0))
		var next := (index + 1) % SEGMENT_COUNT
		segments.append(PackedInt32Array([index * 2, next * 2, next * 2 + 1, index * 2 + 1]))
	for circle_index in range(circles):
		var circle := Polygon2D.new()
		circle.name = "PatrolCircle_%d" % circle_index
		circle.add_to_group("patrol_circles")
		circle.color = Color(0.45, 0.7, 0.85, 0.45)
		circle.z_index = -2
		circle.position = queen_ants[circle_index].idle_anchor if circle_index < queen_ants.size() else QUEEN_SPAWN_POSITION
		add_child(circle)
		circle.polygon = vertices
		circle.polygons = segments


func _spawn_warrior(health: int) -> void:
	var warrior := _create_ant(AntParticle.AntType.WARRIOR)
	warrior.position = QUEEN_SPAWN_POSITION
	warrior.combat_health = health
	warrior.set_state(AntParticle.State.walking)
	warrior_ants.append(warrior)
	_refresh_patrol_boundary()


func _spawn_farmer() -> AntParticle:
	var farmer := _create_ant(AntParticle.AntType.FARMER)
	farmer.position = QUEEN_SPAWN_POSITION
	farmer.idle_anchor = farmer.position
	farmer.set_state(AntParticle.State.idle)
	farmer_ants.append(farmer)
	GameState.farmer_count = farmer_ants.size()
	return farmer


func _warrior_max_health() -> int:
	return WARRIOR_HEALTH + WARRIOR_HEALTH_PER_ENDURANCE_LEVEL * GameState.warrior_endurance_level


func _patrol_radius() -> float:
	return BASE_PATROL_RADIUS + PATROL_RADIUS_PER_LEVEL * float(GameState.warrior_patrol_radius_level)


func _update_warriors(delta: float) -> void:
	for warrior in warrior_ants.duplicate():
		warrior.attack_cooldown = maxf(0.0, warrior.attack_cooldown - delta)
		var target_intruder: Dictionary = {}
		var target_distance := INF
		for intruder in intruders:
			var intruder_node := intruder.get("node") as Node2D
			if not is_instance_valid(intruder_node) or not _inside_any_patrol_range(intruder_node.position):
				continue
			var distance: float = warrior.position.distance_to(intruder_node.position)
			if distance < target_distance:
				target_distance = distance
				target_intruder = intruder
		if not target_intruder.is_empty():
			var target_node := target_intruder.get("node") as Node2D
			warrior.combat_target_id = target_node.get_instance_id()
			warrior.set_target(to_local(target_node.global_position))
			if not warrior.is_at_target(ATTACK_RANGE):
				warrior.move_step(delta)
			if not warrior.is_at_target(ATTACK_RANGE) or warrior.attack_cooldown > 0.0:
				continue

			warrior.attack_cooldown = ATTACK_INTERVAL
			warrior.take_combat_damage(1)
			target_intruder["health"] = int(target_intruder.get("health", WORM_HEALTH)) - WARRIOR_DAMAGE - GameState.warrior_damage_level
			if int(target_intruder["health"]) <= 0:
				_drop_intruder_protein(target_intruder)
			if warrior.combat_health < 0:
				warrior_ants.erase(warrior)
				warrior.queue_free()
				GameState.warrior_count = warrior_ants.size()
				GameState.economy_changed.emit()
			save_colony()
			continue

		if warrior.combat_target_id != 0:
			warrior.combat_target_id = 0
			_assign_warrior_patrol_target(warrior)
		elif warrior.is_at_target(ARRIVAL_TOLERANCE):
			_assign_warrior_patrol_target(warrior)
		warrior.set_state(AntParticle.State.walking)
		warrior.move_step(delta)


func _assign_warrior_patrol_target(warrior: AntParticle) -> void:
	var center := _nearest_queen_position(warrior.position)
	var angle := random.randf_range(0.0, TAU)
	var radius := sqrt(random.randf()) * _patrol_radius()
	warrior.set_target(center + Vector2.RIGHT.rotated(angle) * radius)


func _inside_any_patrol_range(point: Vector2) -> bool:
	for queen in queen_ants:
		if point.distance_to(queen.idle_anchor) <= _patrol_radius():
			return true
	return point.distance_to(QUEEN_SPAWN_POSITION) <= _patrol_radius()


func _nearest_queen_position(point: Vector2) -> Vector2:
	var nearest := QUEEN_SPAWN_POSITION
	var nearest_distance := point.distance_to(nearest)
	for queen in queen_ants:
		var distance := point.distance_to(queen.idle_anchor)
		if distance < nearest_distance:
			nearest = queen.idle_anchor
			nearest_distance = distance
	return nearest


func _queen_drop_position(index: int) -> Vector2:
	if index <= 0:
		return QUEEN_SPAWN_POSITION
	var spacing := _patrol_radius() * (2.0 - QUEEN_RANGE_OVERLAP)
	var ring := 1
	var ring_start := 1
	while index >= ring_start + 6 * ring:
		ring_start += 6 * ring
		ring += 1
	var offset_index := index - ring_start
	var side := floori(float(offset_index) / float(ring))
	var step := offset_index % ring
	var axial := Vector2.RIGHT.rotated(PI / 3.0 * float(side)) * float(ring)
	var next_axial := Vector2.RIGHT.rotated(PI / 3.0 * float((side + 1) % 6)) * float(ring)
	var lattice := axial.lerp(next_axial, float(step) / float(ring))
	return QUEEN_SPAWN_POSITION + lattice * spacing


func _next_queen_drop_position() -> Vector2:
	for index in range(maxi(10, queen_ants.size() + 1)):
		var candidate := _queen_drop_position(index)
		var occupied := false
		for queen in queen_ants:
			if queen.idle_anchor.distance_to(candidate) < 1.0:
				occupied = true
				break
		if not occupied:
			return candidate
	return _queen_drop_position(queen_ants.size())


func _spread_queens_for_patrol_radius() -> void:
	for index in range(queen_ants.size()):
		var queen := queen_ants[index]
		var new_anchor := _queen_drop_position(index)
		queen.idle_anchor = new_anchor
		if queen.position.distance_to(new_anchor) > ARRIVAL_TOLERANCE:
			queen.set_target(new_anchor)
			queen.set_state(AntParticle.State.walking)
	_refresh_patrol_boundary()


func _queen_adjacent_spawn_position(destination: Vector2) -> Vector2:
	if queen_ants.is_empty():
		return destination
	var nearest_queen := queen_ants[0]
	var nearest_distance := nearest_queen.position.distance_squared_to(destination)
	for queen in queen_ants:
		var distance := queen.position.distance_squared_to(destination)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest_queen = queen
	var angle := random.randf_range(0.0, TAU)
	return nearest_queen.position + Vector2.RIGHT.rotated(angle) * 8.0


func _update_farmers(delta: float) -> void:
	for farmer in farmer_ants.duplicate():
		if not is_instance_valid(farmer) or farmer.is_dead:
			farmer_ants.erase(farmer)
			continue
		if farmer.carried_proteins > 0:
			farmer.set_state(AntParticle.State.walking)
			var farmer_dropoff: Vector2 = farmer.forage_return_position
			farmer.set_target(farmer_dropoff)
			farmer.move_step(delta)
			if farmer.position.distance_to(farmer_dropoff) <= ARRIVAL_TOLERANCE:
				farmer.position = farmer_dropoff
				GameState.add_proteins(farmer.carried_proteins)
				farmer.carried_proteins = 0
				farmer.set_state(AntParticle.State.idle)
				save_colony()
			continue

		var drop: Node2D = farmer.food_source
		if not is_instance_valid(drop) or str(drop.get("resource_type")) != "protein" or int(drop.get("food_remaining")) <= 0:
			farmer.food_source = null
			drop = _nearest_unclaimed_protein_drop(farmer)
			farmer.food_source = drop
		if is_instance_valid(drop):
			farmer.set_state(AntParticle.State.walking)
			farmer.set_target(to_local(drop.global_position))
			farmer.move_step(delta)
			if farmer.position.distance_to(to_local(drop.global_position)) <= ARRIVAL_TOLERANCE:
				farmer.carried_proteins += int(drop.call("harvest", 1))
				farmer.food_source = null
				if farmer.carried_proteins > 0:
					farmer.forage_return_position = _nearest_queen_position(farmer.position)
					farmer.set_target(farmer.forage_return_position)
					save_colony()
			continue
		farmer.set_state(AntParticle.State.idle)
		farmer.set_target(farmer.position)


func _nearest_unclaimed_protein_drop(farmer: AntParticle) -> Node2D:
	var nearest: Node2D
	var nearest_distance := INF
	for drop_node in get_tree().get_nodes_in_group("protein_drops"):
		if not drop_node is Node2D:
			continue
		var drop := drop_node as Node2D
		if str(drop.get("resource_type")) != "protein" or int(drop.get("food_remaining")) <= 0:
			continue
		var is_claimed := false
		for other_farmer in farmer_ants:
			if not is_instance_valid(other_farmer):
				continue
			if other_farmer != farmer and other_farmer.food_source == drop:
				is_claimed = true
				break
		if is_claimed:
			continue
		var distance := farmer.global_position.distance_to(drop.global_position)
		if distance < nearest_distance:
			nearest_distance = distance
			nearest = drop
	return nearest


func _schedule_intruder() -> void:
	worm_spawn_remaining = random.randf_range(12.0, 20.0)


func _intruder_max_health(texture: Texture2D) -> int:
	if texture == WORM_TEXTURE:
		return WORM_HEALTH
	return INTRUDER_HEALTH_PER_QUEEN * maxi(queen_ants.size(), 1)


func _update_worm_spawn(delta: float) -> void:
	for intruder_index in range(intruders.size() - 1, -1, -1):
		var intruder: Dictionary = intruders[intruder_index]
		var node := intruder.get("node") as Node2D
		if not is_instance_valid(node):
			intruders.remove_at(intruder_index)
			continue
		var direction: Vector2 = intruder.get("direction", Vector2.ZERO)
		node.position += direction * WORM_SPEED * delta
		for queen in queen_ants.duplicate():
			if not is_instance_valid(queen) or queen.is_dead:
				continue
			if node.position.distance_to(queen.position) > QUEEN_ATTACK_RANGE:
				continue
			var damage_cooldown := float(intruder.get("queen_attack_cooldown", 0.0)) - delta
			if damage_cooldown <= 0.0:
				queen.take_combat_damage(1)
				damage_cooldown = ATTACK_INTERVAL
				if queen.combat_health < 0:
					queen_ants.erase(queen)
					queen.queue_free()
					GameState.queen_count = queen_ants.size()
					_refresh_patrol_boundary()
					GameState.economy_changed.emit()
					save_colony()
			intruder["queen_attack_cooldown"] = damage_cooldown
			break
		var sprite := intruder.get("sprite") as Sprite2D
		if is_instance_valid(sprite) and sprite.texture == WORM_TEXTURE:
			var flip_remaining := float(intruder.get("flip_remaining", 0.0)) - delta
			if flip_remaining <= 0.0:
				sprite.flip_h = not sprite.flip_h
				flip_remaining = random.randf_range(WORM_FLIP_INTERVAL_MIN, WORM_FLIP_INTERVAL_MAX)
			intruder["flip_remaining"] = flip_remaining
		var exit_position: Vector2 = intruder.get("exit_position", node.position)
		if (node.position - exit_position).dot(direction) >= 0.0:
			node.position = exit_position
			node.queue_free()
			intruders.remove_at(intruder_index)
	if worm_spawn_remaining > 0.0:
		worm_spawn_remaining -= delta
	if worm_spawn_remaining > 0.0:
		return
	var max_intruders := 1 + GameState.warrior_patrol_radius_level
	if intruders.size() >= max_intruders:
		return

	var intruder_textures: Array[Texture2D] = [BEETLE_TEXTURE, LADYBUG_TEXTURE, WORM_TEXTURE]
	var intruder_texture: Texture2D = intruder_textures[random.randi_range(0, intruder_textures.size() - 1)]
	var intruder_node := Node2D.new()
	intruder_node.name = "Intruder"
	var intruder_sprite := Sprite2D.new()
	intruder_sprite.name = "Sprite"
	intruder_sprite.texture = intruder_texture
	intruder_sprite.centered = true
	intruder_sprite.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	intruder_sprite.rotation = PI * 0.5
	intruder_sprite.scale = Vector2.ONE * (INTRUDER_LENGTH / float(intruder_texture.get_height()))
	intruder_node.add_child(intruder_sprite)
	var travel_angle := random.randf_range(0.0, TAU)
	var travel_direction := Vector2.RIGHT.rotated(travel_angle)
	var perpendicular := travel_direction.orthogonal()
	var patrol_radius := _patrol_radius()
	var lane_offset := random.randf_range(-patrol_radius * WORM_LANE_OFFSET_FRACTION, patrol_radius * WORM_LANE_OFFSET_FRACTION)
	var half_chord := sqrt(patrol_radius * patrol_radius - lane_offset * lane_offset)
	var intruder_center := queen_ants[random.randi_range(0, queen_ants.size() - 1)].idle_anchor if not queen_ants.is_empty() else QUEEN_SPAWN_POSITION
	var center_position := intruder_center + perpendicular * lane_offset
	var start_position := center_position - travel_direction * (half_chord + WORM_SPAWN_MARGIN)
	var exit_position := center_position + travel_direction * (half_chord + WORM_SPAWN_MARGIN)
	intruder_node.position = start_position
	intruder_node.rotation = travel_angle
	add_child(intruder_node)
	intruders.append({
		"node": intruder_node,
		"sprite": intruder_sprite,
		"health": _intruder_max_health(intruder_texture),
	"queen_attack_cooldown": 0.0,
		"flip_remaining": random.randf_range(WORM_FLIP_INTERVAL_MIN, WORM_FLIP_INTERVAL_MAX),
		"direction": travel_direction,
		"exit_position": exit_position,
	})
	_schedule_intruder()


func _drop_intruder_protein(intruder: Dictionary) -> void:
	var intruder_node := intruder.get("node") as Node2D
	if not is_instance_valid(intruder_node):
		intruders.erase(intruder)
		return
	var drop_position := intruder_node.global_position
	var drop := FOOD_DROP_SCENE.instantiate() as Polygon2D
	food_sources_container.add_child(drop)
	drop.position = food_sources_container.to_local(drop_position)
	drop.call("initialize_protein", INTRUDER_DROP_PROTEINS)
	intruder_node.queue_free()
	intruders.erase(intruder)


func purchase_warrior() -> bool:
	if queen_ants.is_empty():
		return false
	if worker_ants.size() < DEFENDER_UNLOCK_WORKERS:
		return false
	if not GameState.spend_food(WARRIOR_COST):
		return false
	_spawn_warrior(_warrior_max_health())
	GameState.farmer_unlocked = true
	GameState.warrior_count = warrior_ants.size()
	GameState.economy_changed.emit()
	return true


func purchase_farmer() -> bool:
	if queen_ants.is_empty():
		return false
	if not GameState.farmer_unlocked:
		return false
	if not GameState.spend_food(GameState.farmer_cost):
		return false
	GameState.farmer_cost = GameState.next_cost(GameState.farmer_cost, 1.8)
	_spawn_farmer()
	GameState.economy_changed.emit()
	return true


func save_colony() -> void:
	var queen_health: Array[int] = []
	var warrior_health: Array[int] = []
	for queen in queen_ants:
		queen_health.append(queen.combat_health)
	for warrior in warrior_ants:
		warrior_health.append(warrior.combat_health)
	var worker_lifetimes: Array[float] = []
	var farmer_carries: Array[int] = []
	for farmer in farmer_ants:
		farmer_carries.append(farmer.carried_proteins)
	if queen_ant_mode:
		for worker in worker_ants:
			worker_lifetimes.append(worker.lifetime_remaining)
	var food_source_states: Array[Dictionary] = []
	for source in food_sources_container.get_children():
		if source.has_method("save_state"):
			var source_state: Dictionary = source.call("save_state")
			if not source_state.is_empty():
				food_source_states.append(source_state)
	var ant_positions := {
		"queens": _serialize_ant_positions(queen_ants),
		"workers": _serialize_ant_positions(worker_ants),
		"warriors": _serialize_ant_positions(warrior_ants),
		"farmers": _serialize_ant_positions(farmer_ants),
	}
	var scent_fields := {
		"food_routes": _serialize_scent_field(food_route_trails),
		"home_routes": _serialize_scent_field(home_route_trails),
		"danger_routes": _serialize_scent_field(danger_route_trails),
		"exploration": _serialize_scent_field(exploration_visits),
	}
	GameState.save_game(queen_ants.size(), worker_ants.size(), warrior_ants.size(), farmer_ants.size(), farmer_carries, warrior_health, worker_lifetimes, food_source_states, ant_positions, scent_fields, queen_health)


func _serialize_ant_positions(ants: Array[AntParticle]) -> Array:
	var positions: Array = []
	for ant in ants:
		if is_instance_valid(ant) and not ant.is_dead:
			positions.append([ant.position.x, ant.position.y])
	return positions


func _restore_ant_positions(role: String, ants: Array[AntParticle]) -> void:
	if not GameState.has_saved_game or GameState.saved_snapshot_mode != queen_ant_mode:
		return
	var positions: Variant = GameState.saved_ant_positions.get(role, [])
	if not positions is Array:
		return
	for index in range(mini(ants.size(), positions.size())):
		var saved_position: Variant = positions[index]
		if not saved_position is Array or saved_position.size() < 2:
			continue
		var ant := ants[index]
		ant.position = Vector2(float(saved_position[0]), float(saved_position[1]))
		ant.target_position = ant.position
		ant.idle_anchor = ant.position
		if role == "workers":
			ant.forage_last_check_position = ant.position


func _serialize_scent_field(field: Dictionary) -> Array:
	var entries: Array = []
	for key in field:
		var cell: Vector2i = key
		entries.append([cell.x, cell.y, float(field[cell])])
	return entries


func _restore_scent_fields(saved_fields: Dictionary) -> void:
	var field_names := {
		"food_routes": food_route_trails,
		"home_routes": home_route_trails,
		"danger_routes": danger_route_trails,
		"exploration": exploration_visits,
	}
	for field_name in field_names:
		var entries: Variant = saved_fields.get(field_name, [])
		if not entries is Array:
			continue
		var field: Dictionary = field_names[field_name]
		for entry in entries:
			if entry is Array and entry.size() >= 3:
				var strength := clampf(float(entry[2]), 0.0, 8.0)
				if strength >= 0.02:
					field[Vector2i(int(entry[0]), int(entry[1]))] = strength


func _assign_idle_target(ant: AntParticle) -> void:
	var angle := random.randf_range(0.0, TAU)
	var radius := sqrt(random.randf()) * 10.0
	ant.set_target(ant.idle_anchor + Vector2.RIGHT.rotated(angle) * radius)


func _spawn_initial_food_sources() -> void:
	var source_count := active_food_source_count if queen_ant_mode else 1 + GameState.inc1_source_amount_level
	var restored_source_count := 0
	if GameState.has_saved_game and GameState.saved_snapshot_mode == queen_ant_mode:
		for state in GameState.saved_food_sources:
			if state is Dictionary:
				if _spawn_food_source_from_state(state) and str(state.get("kind", "source")) == "source":
					restored_source_count += 1
	while restored_source_count < source_count:
		_spawn_food_source()
		restored_source_count += 1


func _spawn_food_source_from_state(state: Dictionary) -> bool:
	var object_kind := str(state.get("kind", "source"))
	var saved_position := Vector2(float(state.get("x", 0.0)), float(state.get("y", 0.0)))
	if object_kind == "twig":
		var twig := TWIG_COLLECTIBLE_SCENE.instantiate() as Area2D
		twig.position = saved_position
		twig.connect("collected", _on_twig_collectible_collected.bind(twig))
		food_sources_container.add_child(twig)
		return false
	if object_kind in ["drop", "protein", "leaf"]:
		if int(state.get("food_remaining", 0)) <= 0:
			return false
		var drop := FOOD_DROP_SCENE.instantiate() as Polygon2D
		var tint_values: Variant = state.get("tint", [1.0, 0.78, 0.18, 1.0])
		var tint := Color(1.0, 0.78, 0.18, 1.0)
		if tint_values is Array and tint_values.size() >= 4:
			tint = Color(float(tint_values[0]), float(tint_values[1]), float(tint_values[2]), float(tint_values[3]))
		if object_kind == "protein":
			drop.call("initialize_protein", maxi(1, int(state.get("food_remaining", 0))))
		elif object_kind == "leaf":
			drop.call("initialize_leaf", maxi(1, int(state.get("food_remaining", 0))))
		else:
			drop.call("initialize", maxi(1, int(state.get("food_remaining", 0))), tint, maxf(0.1, float(state.get("size", 1.0))), bool(state.get("player_collectible", false)))
		drop.position = saved_position
		if object_kind != "protein" and bool(state.get("forage_target", false)):
			drop.add_to_group("food_polygons")
		if bool(state.get("player_collectible", false)):
			drop.connect("player_collected", _on_worker_food_drop_collected)
		drop.connect("depleted", _on_food_drop_depleted)
		food_sources_container.add_child(drop)
		return false
	if int(state.get("food_remaining", 0)) <= 0:
		return false
	var source := FOOD_SOURCE_SCENE.instantiate() as Node2D
	source.call("restore_state", state)
	source.position = saved_position
	source.connect("depleted", _on_food_source_depleted)
	food_sources_container.add_child(source)
	return true


func _spawn_food_source() -> void:
	var source := FOOD_SOURCE_SCENE.instantiate() as Node2D
	if queen_ant_mode:
		source.call("initialize", random, 1.0 + 0.25 * GameState.food_efficiency_level, 0)
	else:
		source.call("initialize", random, 1.0, GameState.inc1_source_size_level * 25)
	var angle := random.randf_range(0.0, TAU)
	var progression_range := food_search_range * (1.0 + sqrt(float(worker_ants.size()) / 10.0))
	var radius := random.randf_range(progression_range * 0.45, progression_range)
	source.position = Vector2.RIGHT.rotated(angle) * radius
	source.connect("depleted", _on_food_source_depleted)
	food_sources_container.add_child(source)


func _on_food_source_depleted(source: Node2D) -> void:
	food_trails.erase(source.get_instance_id())
	if random.randi_range(1, SUPER_FOOD_DROP_CHANCE_OUT_OF) <= SUPER_FOOD_DROP_CHANCE_IN:
		_spawn_super_food(source)
	if random.randi_range(1, TWIG_DROP_CHANCE_OUT_OF) <= TWIG_DROP_CHANCE_IN:
		_spawn_twig_collectible(source)
	_spawn_food_source()
	_redirect_workers_from_depleted_source(source)


func _redirect_workers_from_depleted_source(source: Node2D) -> void:
	for ant in worker_ants:
		if ant.food_source != source:
			continue
		ant.food_source = null
		if ant.carried_food > 0:
			_begin_worker_return(ant)
		else:
			ant.forage_state = "exploring"
			ant.forage_commitment = 0.0
			ant.forage_decision_remaining = 0.0
			ant.forage_explore_remaining = 0.0


func _reassign_worker_after_source_depletion(ant: AntParticle) -> void:
	ant.has_reached_destination = false
	ant.scatter_started_this_trip = false
	ant.gathered_this_trip = false
	ant.is_returning_food = false
	var group_state := _group_for_new_worker(ant.global_position)
	if group_state.is_empty():
		ant.set_state(AntParticle.State.idle)
		_assign_idle_target(ant)
		return
	_attach_worker_to_group(ant, group_state)


func _attach_worker_to_group(ant: AntParticle, group_state: Dictionary) -> void:
	var group_ants: Array = group_state["ants"]
	if not group_ants.has(ant):
		group_ants.append(ant)


func _return_worker_after_gather_source_depletion(ant: AntParticle) -> void:
	ant.has_reached_destination = false
	ant.scatter_started_this_trip = false
	ant.gathered_this_trip = false
	var leader_group := _group_for_new_worker(ant.global_position, false)
	if not leader_group.is_empty():
		_attach_worker_to_group(ant, leader_group)
		return
	var return_group := _create_worker_group()
	return_group["ants"].append(ant)
	return_group["phase"] = "orphan_return"
	_assign_return_positions(return_group, to_local(_random_queen_drop_position()))
	ant.has_reached_destination = false
	ant.is_returning_food = true
	ant.set_state(AntParticle.State.walking)


func _on_food_drop_depleted(_drop: Node2D) -> void:
	return


func purchase_worker() -> bool:
	if queen_ants.is_empty():
		return false
	if queen_ant_mode:
		if not GameState.spend_food(GameState.worker_cost):
			return false
		GameState.worker_cost = GameState.next_cost(GameState.worker_cost, 1.25)
	else:
		if not GameState.spend_food(GameState.inc1_ant_cost):
			return false
		GameState.inc1_ant_cost = GameState.next_cost(GameState.inc1_ant_cost, 1.02)
	_register_worker(_create_ant(AntParticle.AntType.WORKER))
	worker_count_changed.emit(worker_ants.size())
	GameState.economy_changed.emit()
	return true


func purchase_queen() -> bool:
	if warrior_ants.size() < QUEEN_UNLOCK_DEFENDERS:
		return false
	if not queen_ant_mode:
		return purchase_upgrade("queen")
	if not GameState.spend_proteins(GameState.queen_protein_cost):
		return false
	GameState.queen_protein_cost = GameState.next_cost(GameState.queen_protein_cost, 5.0)
	var queen := _create_ant(AntParticle.AntType.QUEEN)
	var dropoff_position := _next_queen_drop_position()
	queen.position = _queen_adjacent_spawn_position(dropoff_position)
	queen.idle_anchor = dropoff_position
	queen.combat_health = QUEEN_HEALTH
	queen_ants.append(queen)
	queen.set_target(dropoff_position)
	queen.set_state(AntParticle.State.walking)
	_rebalance_worker_groups()
	_refresh_patrol_boundary()
	GameState.queen_count = queen_ants.size()
	GameState.economy_changed.emit()
	return true


func purchase_upgrade(upgrade: String) -> bool:
	if upgrade in ["warrior_damage", "warrior_endurance", "warrior_training", "warrior_patrol_radius"]:
		return _purchase_warrior_upgrade(upgrade)
	if not queen_ant_mode:
		return _purchase_incremental_upgrade(upgrade)
	var cost: int
	match upgrade:
		"queen_production": cost = GameState.queen_production_cost
		"carry_capacity": cost = GameState.carry_capacity_cost
		"speed": cost = GameState.speed_cost
		"food_efficiency": cost = GameState.food_efficiency_cost
		"worker_lifetime": cost = GameState.worker_lifetime_cost
		_: return false
	if not GameState.spend_food(cost):
		return false
	match upgrade:
		"queen_production":
			GameState.queen_production_level += 1
			GameState.queen_production_cost = GameState.next_cost(cost, 1.3)
		"carry_capacity":
			GameState.carry_capacity_level += 1
			GameState.carry_capacity_cost = GameState.next_cost(cost, 1.15)
		"speed":
			GameState.speed_level += 1
			GameState.speed_cost = GameState.next_cost(cost, 1.15)
			for ant in queen_ants + worker_ants + warrior_ants + farmer_ants:
				ant.move_speed = _move_speed_for_type(ant.ant_type)
				if ant.ant_type == AntParticle.AntType.WORKER and super_food_speed_remaining > 0.0:
					ant.move_speed *= SUPER_FOOD_SPEED_MULTIPLIER
		"food_efficiency":
			GameState.food_efficiency_level += 1
			GameState.food_efficiency_cost = GameState.next_cost(cost, 1.3)
		"worker_lifetime":
			GameState.worker_lifetime_level += 1
			GameState.worker_lifetime_cost = GameState.next_cost(cost, 1.15)
			for worker in worker_ants:
				worker.lifetime_remaining += 10.0
	GameState.economy_changed.emit()
	return true


func _purchase_incremental_upgrade(upgrade: String) -> bool:
	var cost: int
	match upgrade:
		"carry_capacity": cost = GameState.inc1_carry_cost
		"speed": cost = GameState.inc1_speed_cost
		"food_source_size": cost = GameState.inc1_source_size_cost
		"queen": cost = GameState.queen_protein_cost
		"food_source_amount": cost = GameState.inc1_source_amount_cost
		"gathering_time": cost = GameState.inc1_gathering_time_cost
		_: return false
	if upgrade == "queen":
		if warrior_ants.size() < QUEEN_UNLOCK_DEFENDERS or queen_ants.size() >= 10:
			return false
	if upgrade == "food_source_amount" and (queen_ants.size() < 2 or 1 + GameState.inc1_source_amount_level >= 20):
		return false
	if upgrade == "speed" and minf(2.0, pow(1.1, GameState.inc1_speed_level)) >= 2.0:
		return false
	if upgrade == "gathering_time" and GameState.inc1_gathering_time_level >= 6:
		return false
	if upgrade == "queen":
		if not GameState.spend_proteins(cost):
			return false
		GameState.queen_protein_cost = GameState.next_cost(cost, 5.0)
	else:
		if not GameState.spend_food(cost):
			return false
	match upgrade:
		"carry_capacity":
			GameState.inc1_carry_level += 1
			GameState.inc1_carry_total += 1
			GameState.inc1_carry_cost = GameState.next_cost(cost, 1.35)
		"speed":
			GameState.inc1_speed_level += 1
			GameState.inc1_speed_cost = GameState.next_cost(cost, 1.35)
			for ant in queen_ants + worker_ants + warrior_ants + farmer_ants:
				ant.move_speed = _move_speed_for_type(ant.ant_type)
				if ant.ant_type == AntParticle.AntType.WORKER and super_food_speed_remaining > 0.0:
					ant.move_speed *= SUPER_FOOD_SPEED_MULTIPLIER
		"food_source_size":
			GameState.inc1_source_size_level += 1
			GameState.inc1_source_size_cost = GameState.next_cost(cost, 1.6)
			for source in food_sources_container.get_children():
				source.call("increase_food_capacity", 25)
		"queen":
			var queen := _create_ant(AntParticle.AntType.QUEEN)
			var dropoff_position := _next_queen_drop_position()
			queen.position = _queen_adjacent_spawn_position(dropoff_position)
			queen.idle_anchor = dropoff_position
			queen.combat_health = QUEEN_HEALTH
			queen_ants.append(queen)
			queen.set_target(dropoff_position)
			queen.set_state(AntParticle.State.walking)
			GameState.inc1_queen_level = queen_ants.size() - 1
			GameState.queen_count = queen_ants.size()
			_refresh_patrol_boundary()
			_split_largest_worker_group()
		"food_source_amount":
			GameState.inc1_source_amount_level += 1
			GameState.inc1_source_amount_cost = GameState.next_cost(cost, 1.5)
			_spawn_food_source()
		"gathering_time":
			GameState.inc1_gathering_time_level += 1
			GameState.inc1_gathering_time_cost = GameState.next_cost(cost, 1.4)
	GameState.economy_changed.emit()
	return true


func _purchase_warrior_upgrade(upgrade: String) -> bool:
	if worker_ants.size() < DEFENDER_UNLOCK_WORKERS:
		return false
	var cost: int
	match upgrade:
		"warrior_damage":
			cost = GameState.warrior_damage_cost
		"warrior_endurance":
			cost = GameState.warrior_endurance_cost
		"warrior_training":
			if GameState.warrior_training_level >= 5:
				return false
			cost = GameState.warrior_training_cost
		"warrior_patrol_radius":
			if GameState.warrior_patrol_radius_level >= MAX_PATROL_RADIUS_LEVEL:
				return false
			cost = GameState.warrior_patrol_radius_cost
		_:
			return false
	if not GameState.spend_food(cost):
		return false
	match upgrade:
		"warrior_damage":
			GameState.warrior_damage_level += 1
			GameState.warrior_damage_cost = GameState.next_cost(cost, 1.15)
		"warrior_endurance":
			GameState.warrior_endurance_level += 1
			GameState.warrior_endurance_cost = GameState.next_cost(cost, 1.15)
			for warrior in warrior_ants:
				warrior.combat_health += WARRIOR_HEALTH_PER_ENDURANCE_LEVEL
		"warrior_training":
			GameState.warrior_training_level += 1
			GameState.warrior_training_cost = GameState.next_cost(cost, 1.7)
			for warrior in warrior_ants:
				warrior.move_speed = _move_speed_for_type(warrior.ant_type)
		"warrior_patrol_radius":
			GameState.warrior_patrol_radius_level += 1
			GameState.warrior_patrol_radius_cost = GameState.next_cost(cost, 1.7)
			_spread_queens_for_patrol_radius()
	GameState.economy_changed.emit()
	return true
