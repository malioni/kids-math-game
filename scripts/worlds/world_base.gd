class_name WorldBase
extends Node2D

## Level flow shared by every world: loads the world's levels, resumes from the save, keeps the
## level HUD up to date, plays the win and lose flow, moves the level up or down, and offers a new
## round after the last win of a round.
##
## Only the current difficulty's levels are played (easy 1–10, hard 11–20; see GameRegistry).
## Playing a world is a round of GameRegistry.ROUND_LENGTH wins. Each win moves the level up one,
## but never past the top of the difficulty. Each level starts with HEARTS hearts; a failure costs
## one, and with none left retry moves the level down one (never below the difficulty's first
## level) instead of retrying the same puzzle. A world that is a play area opts out of hearts with
## _uses_hearts(). In shuffle mode there are no hearts, and a win moves on to another switched-on
## world's next shuffle level instead, until the round of GameRegistry.SHUFFLE_ROUND_LENGTH wins is
## over; shuffle keeps its own place in each world.
##
## Level changes inside the world fade through Transition (the first level is covered by the
## scene's own fade instead). The world starts at the level the main menu asked for, or resumes from
## its save. In the HUD, replay reloads the current level with a fresh puzzle and home goes back to
## the main menu; after a round, the world-complete screen can start a new round or, if the round
## ended at the top level, move this world on to the next difficulty.
##
## Sounds play through AudioManager: the world's ambience on load, its place and remove sounds
## when the mechanic reports a piece, win and lose on an answer, and complete with the star screen.
##
## A world extends this and overrides _world_id(), _get_mechanic() and _setup_level(), then adds its
## own animations with _play_win(), _play_lose() and _restore_stage(). Its scene needs a Character
## (or an override of _get_character()), CelebrationParticles, RetryPrompt/RetryIcon and a LevelHud.

## Emitted when the player finishes a round in this world, or the last level of a shuffle round.
signal world_complete

## Tries at a level before a failure moves the level down one.
const HEARTS := 2

## Seconds the celebration plays before the next level loads.
@export var celebrate_duration: float = 1.5
## Seed for puzzle generation. 0 picks a random seed, so every run gets different puzzles.
@export var puzzle_seed: int = 0

var _levels: Array[Dictionary] = []
var _current_index: int = 0
var _rng := RandomNumberGenerator.new()
# Bumped on every level load. The win and lose flows check it after each wait, so a win or fall
# from a level the player has since left (e.g. by replaying it) doesn't carry on.
var _load_count: int = 0
var _hearts: int = HEARTS

@onready var _hud: LevelHud = $LevelHud
@onready var _character: AnimatedSprite2D = _get_character()
@onready var _particles: GPUParticles2D = $CelebrationParticles
@onready var _retry_prompt: BaseButton = $RetryPrompt/RetryIcon


func _ready() -> void:
	_levels = LevelLoader.get_levels_for_world(_world_id())
	if puzzle_seed == 0:
		_rng.randomize()
	else:
		_rng.seed = puzzle_seed
	_get_mechanic().correct.connect(_on_correct)
	_get_mechanic().incorrect.connect(_on_incorrect)
	_get_mechanic().piece_placed.connect(_play_world_sound.bind("place"))
	_get_mechanic().piece_removed.connect(_play_world_sound.bind("remove"))
	_retry_prompt.pressed.connect(_on_retry_pressed)
	_retry_prompt.pressed.connect(_play_tap)
	_retry_prompt.visible = false
	_hud.replay_requested.connect(_on_replay_requested)
	_hud.restart_requested.connect(_on_restart_requested)
	_hud.next_difficulty_requested.connect(_on_next_difficulty_requested)
	_hud.home_requested.connect(GameRegistry.go_to_menu)
	SaveManager.save_last_world(_world_id())
	AudioManager.play_music("%s/ambience" % _world_id())
	if not GameRegistry.is_shuffle() and GameRegistry.is_world_round_finished(_world_id()):
		GameRegistry.start_new_world_round(_world_id())
	var start_index: int = GameRegistry.take_requested_level(_world_id())
	if start_index >= 0:
		_choose_level(start_index, false)
	else:
		_resume(false)


## Returns the world's id as registered in GameRegistry. Subclasses must override.
func _world_id() -> String:
	push_error("WorldBase: _world_id() not overridden")
	return ""


## Returns the world's mechanic. Subclasses must override.
func _get_mechanic() -> Mechanic:
	push_error("WorldBase: _get_mechanic() not overridden")
	return null


## Sets up the mechanic with a fresh puzzle for the given level. Subclasses must override.
func _setup_level(_level: Dictionary) -> void:
	push_error("WorldBase: _setup_level() not overridden")


## Returns the fox. Override if it isn't the scene's Character child.
func _get_character() -> AnimatedSprite2D:
	return $Character


## Puts the stage back for a new try, stopping any tween or animation _play_win() or _play_lose() is
## waiting on. Subclasses that override must call super().
func _restore_stage() -> void:
	_character.play("idle")


## Returns whether the world's levels have hearts. A world that is a play area, where a child tries
## things out over many runs, overrides this to return false; failures there just retry the puzzle.
func _uses_hearts() -> bool:
	return true


## Plays what happens between a right answer and the fox's celebration. Nothing by default.
func _play_win() -> void:
	pass


## Plays what happens between a wrong answer and the retry prompt. Nothing by default.
func _play_lose() -> void:
	pass


func _go_to_level(index: int) -> void:
	Transition.run(_load_level.bind(index))


func _load_level(index: int) -> void:
	_current_index = index
	_load_count += 1
	_hud.show_level(_world_id(), index)
	_hearts = HEARTS
	if _hearts_active():
		_hud.show_hearts(_hearts)
	else:
		_hud.hide_hearts()
	_retry_prompt.visible = false
	_restore_stage()
	_setup_level(_levels[index])
	_get_mechanic().set_interactive(true)


func _on_correct() -> void:
	var load_count: int = _load_count
	AudioManager.play_sfx("win")
	_get_mechanic().set_interactive(false)
	await _play_win()
	if load_count != _load_count:
		return
	_character.play("celebrate")
	_particles.restart()
	await get_tree().create_timer(celebrate_duration).timeout
	if load_count != _load_count:
		return
	_advance()


func _on_incorrect() -> void:
	var load_count: int = _load_count
	AudioManager.play_sfx("lose")
	_get_mechanic().set_interactive(false)
	await _play_lose()
	if load_count != _load_count:
		return
	if _hearts_active() and _hearts > 0:
		_hearts -= 1
		await _hud.lose_heart(_hearts)
		if load_count != _load_count:
			return
	_retry_prompt.visible = true


func _on_retry_pressed() -> void:
	_retry_prompt.visible = false
	if _hearts_active() and _hearts == 0:
		var lower: int = maxi(_current_index - 1, GameRegistry.get_level_range().x)
		SaveManager.set_progress(_progress_key(), lower + 1)
		_go_to_level(lower)
		return
	_restore_stage()
	_get_mechanic().reset()
	_get_mechanic().set_interactive(true)


## Moves on after a win: in shuffle, to the next shuffle pick; otherwise adds the win to the round
## and moves the level up one (staying at the difficulty's top level), then shows the next level or,
## after the round's last win, the world-complete screen.
func _advance() -> void:
	# A fade this late means the player has already replayed the level or gone home.
	if Transition.is_busy():
		return
	if GameRegistry.is_shuffle():
		_advance_shuffle()
		return
	var played: int = SaveManager.load_world_round_played(_world_id()) + 1
	SaveManager.save_world_round_played(_world_id(), played)
	var level_range: Vector2i = GameRegistry.get_level_range()
	var next_index: int = mini(_current_index + 1, level_range.y)
	SaveManager.set_progress(_progress_key(), next_index + 1)
	if played >= GameRegistry.ROUND_LENGTH:
		var at_top: bool = _current_index == level_range.y
		_show_world_complete(at_top and GameRegistry.next_difficulty() != "")
	else:
		_go_to_level(next_index)


func _advance_shuffle() -> void:
	SaveManager.set_progress(_progress_key(), _current_index + 2)
	SaveManager.save_shuffle_round_played(SaveManager.load_shuffle_round_played() + 1)
	if GameRegistry.is_shuffle_round_finished():
		_show_world_complete()
	else:
		GameRegistry.go_to_world(GameRegistry.next_shuffle_world(_world_id()))


func _show_world_complete(offer_next_difficulty: bool = false) -> void:
	world_complete.emit()
	_hud.show_world_complete(offer_next_difficulty)
	AudioManager.play_sfx("complete")


func _play_tap() -> void:
	AudioManager.play_sfx("tap")


func _play_world_sound(sound: String) -> void:
	AudioManager.play_sfx("%s/%s" % [_world_id(), sound])


# Loads where the current mode and difficulty left off, fading unless fade is false.
func _resume(fade: bool = true) -> void:
	if GameRegistry.is_shuffle():
		_show_level(GameRegistry.shuffle_next_index(_world_id()), fade)
		return
	var level_range: Vector2i = GameRegistry.get_level_range()
	var index: int = SaveManager.load_progress(_progress_key()) - 1
	_show_level(clampi(index, level_range.x, level_range.y), fade)


# Plays the chosen level outside shuffle, switching difficulty if the level belongs to another.
func _choose_level(index: int, fade: bool = true) -> void:
	index = clampi(index, 0, _levels.size() - 1)
	if not GameRegistry.is_shuffle():
		var level_range: Vector2i = GameRegistry.get_level_range()
		if index < level_range.x or index > level_range.y:
			for difficulty in LevelLoader.DIFFICULTIES:
				var other: Vector2i = LevelLoader.get_difficulty_range(difficulty)
				if index >= other.x and index <= other.y:
					GameRegistry.set_difficulty(difficulty)
		SaveManager.set_progress(_progress_key(), index + 1)
	_show_level(index, fade)


func _show_level(index: int, fade: bool) -> void:
	if fade:
		_go_to_level(index)
	else:
		_load_level(index)


func _hearts_active() -> bool:
	return _uses_hearts() and not GameRegistry.is_shuffle()


func _progress_key() -> String:
	return SaveManager.progress_key(
		_world_id(), GameRegistry.get_difficulty(), GameRegistry.is_shuffle()
	)


func _on_replay_requested() -> void:
	_go_to_level(_current_index)


func _on_restart_requested() -> void:
	if GameRegistry.is_shuffle():
		GameRegistry.start_new_shuffle_round()
		GameRegistry.start_shuffle()
		return
	GameRegistry.start_new_world_round(_world_id())
	_resume()


func _on_next_difficulty_requested() -> void:
	var next: String = GameRegistry.next_difficulty()
	if next == "":
		return
	GameRegistry.set_difficulty(next)
	GameRegistry.start_new_world_round(_world_id())
	var first: int = GameRegistry.get_level_range().x
	SaveManager.set_progress(_progress_key(), first + 1)
	_go_to_level(first)
