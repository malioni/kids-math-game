extends GutTest

## Rounds of 10 wins with a level that moves underneath, and hearts, played through the forest
## (and Memory and Drive, which have no hearts).

const FOREST := preload("res://scenes/worlds/forest_bridge/forest_bridge.tscn")
const MEMORY := preload("res://scenes/worlds/memory/memory.tscn")
const DRIVE := preload("res://scenes/worlds/drive/drive.tscn")
const _SETTLE := 0.3
const _KEY := "forest:easy"


func before_each() -> void:
	SaveFixture.clear()
	GameRegistry.change_scenes = false


func after_each() -> void:
	SaveFixture.clear()
	GameRegistry.change_scenes = true
	GameRegistry.last_world_request = ""
	GameRegistry.last_scene_request = ""


func _make_world() -> WorldBase:
	var world: WorldBase = FOREST.instantiate()
	world.celebrate_duration = 0.01
	world.puzzle_seed = 99
	world.walk_speed = 50000.0
	world.get_node("AnimationPlayer").speed_scale = 20.0
	world.get_node("LevelHud").heart_break_duration = 0.01
	return add_child_autofree(world)


func _mechanic(world: WorldBase) -> PlacementMechanic:
	return world.get_node("BridgeLayer/PlacementMechanic")


func _hud(world: WorldBase) -> LevelHud:
	return world.get_node("LevelHud")


func _retry(world: WorldBase) -> BaseButton:
	return world.get_node("RetryPrompt/RetryIcon")


func _badge_text(world: WorldBase) -> String:
	var row: Node = _hud(world).get_node("Root/LevelBadge/Row")
	return row.get_node("LevelLabel").text + row.get_node("CountLabel").text


func _full_hearts(world: WorldBase) -> int:
	var full: int = 0
	for heart in _hud(world).get_hearts():
		if heart.texture.resource_path.ends_with("heart_full.svg"):
			full += 1
	return full


## Lays planks that add up to the bridge length and presses Go, then waits for the win.
func _win(world: WorldBase) -> void:
	var mechanic: PlacementMechanic = _mechanic(world)
	var planks: Array[Node] = mechanic.get_planks()
	var target: int = mechanic.get_target_length()
	for mask in range(1, 1 << planks.size()):
		var total: int = 0
		for i in planks.size():
			if mask & (1 << i):
				total += planks[i].length
		if total == target:
			for i in planks.size():
				if mask & (1 << i):
					planks[i].dropped.emit(mechanic.to_global(Vector2.ZERO))
			break
	mechanic.confirm()
	await wait_seconds(_SETTLE)


## Lays only the shortest plank and presses Go, then waits for the fall and the heart.
func _fail(world: WorldBase) -> void:
	_start_fail(world)
	await wait_seconds(_SETTLE)


func _start_fail(world: WorldBase) -> void:
	var mechanic: PlacementMechanic = _mechanic(world)
	var smallest: PlankDrag = null
	for plank: PlankDrag in mechanic.get_planks():
		if smallest == null or plank.length < smallest.length:
			smallest = plank
	smallest.dropped.emit(mechanic.to_global(Vector2.ZERO))
	mechanic.confirm()


func _plank_lengths(world: WorldBase) -> Array[int]:
	var lengths: Array[int] = []
	for plank: PlankDrag in _mechanic(world).get_planks():
		lengths.append(plank.length)
	return lengths


# --- rounds ---


func test_rounds_win_adds_one_to_world_round() -> void:
	var world: WorldBase = _make_world()
	await _win(world)
	assert_eq(SaveManager.load_world_round_played("forest"), 1)


func test_rounds_win_moves_level_up_one() -> void:
	SaveFixture.start_at("forest", 3)
	var world: WorldBase = _make_world()
	await _win(world)
	assert_eq(world._current_index, 4)
	assert_eq(SaveManager.load_progress(_KEY), 5)


func test_rounds_badge_shows_place_in_round_not_level() -> void:
	SaveFixture.start_at("forest", 6)
	SaveManager.save_world_round_played("forest", 2)
	var world: WorldBase = _make_world()
	assert_eq(_badge_text(world), "3/10")
	await _win(world)
	assert_eq(_badge_text(world), "4/10")


func test_rounds_level_is_capped_at_top_of_difficulty() -> void:
	SaveFixture.start_at("forest", 7)
	var world: WorldBase = _make_world()
	for i in 4:
		await _win(world)
	assert_eq(world._current_index, 9)
	assert_eq(SaveManager.load_progress(_KEY), 10)
	assert_false(_hud(world).is_world_complete_shown())


func test_rounds_tenth_win_shows_complete_and_emits_world_complete() -> void:
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	watch_signals(world)
	await _win(world)
	assert_signal_emitted(world, "world_complete")
	assert_true(_hud(world).is_world_complete_shown())


func test_rounds_tenth_win_at_top_level_offers_next_difficulty() -> void:
	SaveFixture.start_at("forest", 9)
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	await _win(world)
	assert_true(_hud(world).get_next_difficulty_button().visible)


func test_rounds_tenth_win_below_top_level_hides_next_difficulty() -> void:
	SaveFixture.start_at("forest", 8)
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	await _win(world)
	assert_true(_hud(world).is_world_complete_shown())
	assert_false(_hud(world).get_next_difficulty_button().visible)


func test_rounds_tenth_win_on_hard_top_level_hides_next_difficulty() -> void:
	SaveFixture.start_at("forest", 19, "hard")
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	await _win(world)
	assert_true(_hud(world).is_world_complete_shown())
	assert_false(_hud(world).get_next_difficulty_button().visible)


func test_rounds_restart_starts_new_round_at_current_level() -> void:
	SaveFixture.start_at("forest", 5)
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	await _win(world)
	_hud(world).restart_requested.emit()
	await wait_seconds(_SETTLE)
	assert_eq(world._current_index, 6)
	assert_eq(_badge_text(world), "1/10")


func test_rounds_next_difficulty_resets_round_and_loads_first_hard_level() -> void:
	SaveFixture.start_at("forest", 9)
	SaveManager.save_world_round_played("forest", 9)
	var world: WorldBase = _make_world()
	await _win(world)
	_hud(world).next_difficulty_requested.emit()
	await wait_seconds(_SETTLE)
	assert_eq(GameRegistry.get_difficulty(), "hard")
	assert_eq(world._current_index, 10)
	assert_eq(SaveManager.load_world_round_played("forest"), 0)


func test_rounds_round_survives_leaving_and_returning() -> void:
	var world: WorldBase = _make_world()
	await _win(world)
	await _win(world)
	world.free()
	var again: WorldBase = _make_world()
	assert_eq(again._current_index, 2)
	assert_eq(_badge_text(again), "3/10")


func test_rounds_choosing_level_keeps_round_count() -> void:
	SaveManager.save_world_round_played("forest", 4)
	GameRegistry.request_level("forest", 7)
	var world: WorldBase = _make_world()
	assert_eq(world._current_index, 7)
	assert_eq(SaveManager.load_world_round_played("forest"), 4)


func test_rounds_entering_world_with_finished_round_starts_new_round() -> void:
	SaveManager.save_world_round_played("forest", 10)
	var world: WorldBase = _make_world()
	assert_eq(SaveManager.load_world_round_played("forest"), 0)
	assert_eq(_badge_text(world), "1/10")


# --- hearts ---


func test_hearts_level_starts_with_two_full_hearts() -> void:
	var world: WorldBase = _make_world()
	assert_true(_hud(world).are_hearts_shown())
	assert_eq(_hud(world).get_hearts().size(), WorldBase.HEARTS)
	assert_eq(_full_hearts(world), 2)


func test_hearts_first_failure_empties_one_heart_and_retry_keeps_puzzle() -> void:
	SaveFixture.start_at("forest", 4)
	var world: WorldBase = _make_world()
	var lengths: Array[int] = _plank_lengths(world)
	await _fail(world)
	assert_eq(_full_hearts(world), 1)
	assert_true(_retry(world).visible)
	_retry(world).pressed.emit()
	assert_eq(world._current_index, 4)
	assert_eq(_plank_lengths(world), lengths)


func test_hearts_second_failure_then_retry_drops_one_level() -> void:
	SaveFixture.start_at("forest", 4)
	var world: WorldBase = _make_world()
	await _fail(world)
	_retry(world).pressed.emit()
	await _fail(world)
	assert_eq(_full_hearts(world), 0)
	assert_eq(world._current_index, 4, "the drop waits for the retry tap")
	_retry(world).pressed.emit()
	assert_eq(world._current_index, 3)


func test_hearts_drop_saves_lower_level() -> void:
	SaveFixture.start_at("forest", 4)
	var world: WorldBase = _make_world()
	for i in 2:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(SaveManager.load_progress(_KEY), 4)


func test_hearts_drop_does_not_change_round_count() -> void:
	SaveFixture.start_at("forest", 4)
	SaveManager.save_world_round_played("forest", 3)
	var world: WorldBase = _make_world()
	for i in 2:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(SaveManager.load_world_round_played("forest"), 3)
	assert_eq(_badge_text(world), "4/10")


func test_hearts_drop_refills_hearts() -> void:
	SaveFixture.start_at("forest", 4)
	var world: WorldBase = _make_world()
	for i in 2:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(_full_hearts(world), 2)
	assert_false(_retry(world).visible)


func test_hearts_at_difficulty_floor_retry_reloads_same_level_with_full_hearts() -> void:
	var world: WorldBase = _make_world()
	var load_count: int = world._load_count
	for i in 2:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(world._current_index, 0)
	assert_eq(world._load_count, load_count + 1, "a fresh puzzle")
	assert_eq(_full_hearts(world), 2)


func test_hearts_hard_floor_is_level_11() -> void:
	SaveFixture.start_at("forest", 10, "hard")
	var world: WorldBase = _make_world()
	for i in 2:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(world._current_index, 10)
	assert_eq(GameRegistry.get_difficulty(), "hard")


func test_hearts_replay_refills_hearts() -> void:
	var world: WorldBase = _make_world()
	await _fail(world)
	_hud(world).replay_requested.emit()
	assert_eq(_full_hearts(world), 2)


func test_hearts_hidden_in_shuffle_and_failures_keep_puzzle() -> void:
	GameRegistry.set_shuffle(true)
	SaveManager.set_progress(SaveManager.progress_key("forest", "easy", true), 5)
	var world: WorldBase = _make_world()
	assert_false(_hud(world).are_hearts_shown())
	var lengths: Array[int] = _plank_lengths(world)
	for i in 3:
		await _fail(world)
		_retry(world).pressed.emit()
	assert_eq(world._current_index, 4)
	assert_eq(_plank_lengths(world), lengths)


func test_hearts_hidden_in_memory() -> void:
	var world: WorldBase = MEMORY.instantiate()
	add_child_autofree(world)
	assert_false(_hud(world).are_hearts_shown())


func test_hearts_hidden_in_drive_and_repeated_failures_keep_level() -> void:
	SaveFixture.start_at("drive", 4)
	var world: WorldBase = DRIVE.instantiate()
	world.lose_duration = 0.01
	add_child_autofree(world)
	assert_false(_hud(world).are_hearts_shown())
	var load_count: int = world._load_count
	for i in 3:
		world._get_mechanic().incorrect.emit()
		await wait_seconds(_SETTLE)
		_retry(world).pressed.emit()
	assert_eq(world._current_index, 4)
	assert_eq(world._load_count, load_count)


func test_hearts_replay_during_last_heart_break_does_not_drop_level() -> void:
	SaveFixture.start_at("forest", 4)
	var world: WorldBase = _make_world()
	await _fail(world)
	_retry(world).pressed.emit()
	_hud(world).heart_break_duration = 0.5
	_start_fail(world)
	await wait_seconds(0.2)
	_hud(world).replay_requested.emit()
	await wait_seconds(1.0)
	assert_eq(world._current_index, 4)
	assert_false(_retry(world).visible)
	assert_eq(_full_hearts(world), 2)
	assert_eq(SaveManager.load_progress(_KEY), 5)
