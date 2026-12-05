extends Node2D
## Root 2D game controller that builds each level's arena, stone, target, and obstacles.

const CanyonBackdrop := preload("res://scripts/ui/CanyonBackdrop.gd")

@onready var arena: Arena2D = $Arena2D
@onready var obstacles_root: Node2D = $ObstaclesRoot
@onready var target: Target2D = $Target2D
@onready var stone: Stone2D = $Stone2D
@onready var aim_guide: AimGuide2D = $AimGuide2D

var _bg_layer: CanvasLayer = null

func _ready() -> void:
	var cam := Camera2D.new()
	cam.position = Vector2(640, 360)
	cam.enabled = true
	add_child(cam)

	_bg_layer = CanvasLayer.new()
	_bg_layer.layer = -10
	_bg_layer.add_child(CanyonBackdrop.new("cavern"))
	add_child(_bg_layer)

	GameManager.state_changed.connect(_on_state_changed)
	LevelManager.level_loaded.connect(_on_level_loaded)
	aim_guide.throw_released.connect(_on_throw_released)
	stone.settled.connect(_on_stone_settled)
	stone.recovered.connect(_on_stone_recovered)
	target.target_hit.connect(_on_target_hit)
	_sync_world_visibility(GameManager.current_state)
	GameManager.transition_to(GameManager.State.MAIN_MENU)

func _on_state_changed(_old_s: GameManager.State, new_s: GameManager.State) -> void:
	_sync_world_visibility(new_s)

func _sync_world_visibility(s: GameManager.State) -> void:
	var show_world := not (s in [GameManager.State.BOOT, GameManager.State.MAIN_MENU, GameManager.State.LEVEL_SELECT])
	if _bg_layer:
		_bg_layer.visible = show_world
	arena.visible = show_world
	obstacles_root.visible = show_world
	target.visible = show_world
	stone.visible = show_world
	aim_guide.visible = show_world

func _on_level_loaded(def: Dictionary) -> void:
	_clear_obstacles()

	for s in def.get("sand", []):
		var z := SurfaceZone2D.new()
		obstacles_root.add_child(z)
		z.setup(s["rect"], SurfaceZone2D.ZoneType.SAND)

	for ic in def.get("ice", []):
		var z := SurfaceZone2D.new()
		obstacles_root.add_child(z)
		z.setup(ic["rect"], SurfaceZone2D.ZoneType.ICE)

	for w in def.get("water", []):
		var z := SurfaceZone2D.new()
		obstacles_root.add_child(z)
		z.setup(w["rect"], SurfaceZone2D.ZoneType.WATER)

	for b in def.get("boosts", []):
		var bp := BoostPad2D.new()
		obstacles_root.add_child(bp)
		bp.setup(b["pos"], b["size"], b["dir"], float(b["power"]))

	for blk in def.get("blocks", []):
		var ob := BlockObstacle2D.new()
		obstacles_root.add_child(ob)
		ob.setup(blk["rect"], float(blk.get("angle_deg", 0.0)))

	for mv in def.get("moving", []):
		var mb := MovingBlocker2D.new()
		obstacles_root.add_child(mb)
		mb.setup(mv["start"], mv["end"], mv["size"], float(mv["duration"]))

	stone.reset_to(def["stone_pos"])
	target.position = def["target_pos"]
	target.reset_target()
	aim_guide.setup(stone)

func _clear_obstacles() -> void:
	for c in obstacles_root.get_children():
		c.queue_free()

func _on_throw_released(launch_vel: Vector2) -> void:
	if not GameManager.can_aim():
		return
	if GameManager.transition_to(GameManager.State.STONE_MOVING):
		LevelManager.register_shot()
		stone.launch(launch_vel)

func _on_stone_settled(_pos: Vector2) -> void:
	_resolve_turn()

func _on_stone_recovered(_pos: Vector2, _reason: String) -> void:
	_resolve_turn()

func _resolve_turn() -> void:
	if GameManager.current_state in [GameManager.State.COMPLETE, GameManager.State.FAILED]:
		return
	if LevelManager.get_remaining_shots() <= 0:
		LevelManager.notify_out_of_shots()
	else:
		GameManager.transition_to(GameManager.State.READY)
		aim_guide.sync_manual_mode()

func _on_target_hit() -> void:
	stone.is_moving = false
	stone.velocity = Vector2.ZERO
	LevelManager.notify_target_hit()
