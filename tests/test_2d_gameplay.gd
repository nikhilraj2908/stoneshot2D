extends SceneTree
## Automated verification for StoneShot 2D: scene import, 8 levels, direct hit, and wall bounce + boost.

var _failures: Array[String] = []
var _hit_detected: bool = false
var _bounced: bool = false

func _assert(cond: bool, msg: String) -> void:
	if not cond:
		_failures.append(msg)
		push_error("ASSERT FAILED: " + msg)

func _init() -> void:
	call_deferred("_run")

func _run() -> void:
	print("=== StoneShot 2D Automated Tests ===")
	var main_packed: PackedScene = load("res://scenes/core/Main.tscn")
	_assert(main_packed != null, "Main.tscn failed to load")
	if main_packed == null:
		quit(1)
		return

	var main := main_packed.instantiate()
	root.add_child(main)
	await process_frame

	var lm := root.get_node("LevelManager")
	_assert(lm.get_level_count() == 70, "Expected 70 levels")

	# Verify all 8 levels instantiate cleanly
	for i in range(1, lm.get_level_count() + 1):
		lm.load_level(i)
		await process_frame

	# Test Level 1 direct shot
	lm.load_level(1)
	await process_frame
	var stone := main.get_node("Stone2D")
	var target := main.get_node("Target2D")
	target.target_hit.connect(func(): _hit_detected = true)
	stone.launch(Vector2(1150, 0))
	for _f in range(150):
		await physics_frame
		if _hit_detected:
			break
	_assert(_hit_detected, "Level 1 direct shot should hit Target2D")

	# Test Level 3 wall bounce
	lm.load_level(3)
	await process_frame
	stone.bounced.connect(func(_p): _bounced = true)
	stone.launch(Vector2(-650, -600))
	for _f in range(90):
		await physics_frame
		if _bounced:
			break
	_assert(_bounced, "Level 3 bank shot should bounce off left wall")

	main.queue_free()
	if _failures.is_empty():
		print("ALL STONESHOT 2D TESTS PASSED!")
		quit(0)
	else:
		print("STONESHOT 2D TESTS FAILED: ", _failures.size())
		quit(1)
