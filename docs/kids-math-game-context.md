# Kids Math Game: project context

_Last updated 2026-11-20. Everything below describes `main` through PR #44, plus World 6 on the `drive-world` branch: the plank puzzle and phone layout (#17), the level HUD/picker and World 2, Sky Balloons (#18), the GitHub Pages web deploy (#19), World 3, the Market (#20–#22), World 4, the Picnic (#23), fox sprite fixes and a sad animation (#24), Easy/Hard difficulty and Shuffle mode (#25), the badge counting to the end of the difficulty (#26), the shuffle page in the picker (#27), the main menu and fade transitions (#29), menu Play opening the centred world (#30), checks before every deploy (#33), the win and lose flow moving into `WorldBase` (#34), the save kept in memory (#35), small fixes (#36), the sound rework (#38–#41), World 5, Memory Meadow (#42), and the vector art redraw (#43, #44), and World 6, Country Drive (`drive-world`, not merged yet)._

## What it is

A tablet- and phone-first Godot 4 game for children aged 4–7, where math is the physics of the world rather than a quiz. There's no reading, no scores and no difficulty labels for the child; meaning comes from icons and animation. Short sessions of 5–10 minutes. Repo: `github.com/malioni/kids-math-game` (local: `~/Documents/kids-math-game`). The design doc is `DESIGN.md` and the architecture rules are in `CLAUDE.md`, both in the repo. The fox is the main character in every world.

**World 1: The Forest Bridge (addition).** A fox must cross a river to get home. A wooden sign shows the bridge length (e.g. **23**). Below the river is a pile of numbered planks, each drawn to scale (a bigger number means a longer plank). The child drags planks onto one continuous gap, where they lay end to end from the left bank, then presses the Go button.
- Exact fit → the fox walks home, celebrates (confetti), and the next level loads.
- Short → the fox walks across the planks that are there, steps off the end, falls; the planks fade; an icon-only retry button appears. Retry keeps the same puzzle.
- Over-filling is impossible: a plank longer than the remaining gap bounces back.
- Tapping a placed plank returns it to the pile; the others slide left to close the gap.
- Only the target number is shown, never a running total, so the child does the adding.

**World 2: Sky Balloons (subtraction).** The fox floats in a wicker basket under a bunch of numbered balloons (bigger number = bigger balloon, radius = 30 + 8·√n px). A sandbag hanging off the basket shows its **weight** (the target); a blue badge where the strings meet shows the balloons' **lift** (their total). Lift always starts above the weight, so the basket keeps rising: clouds stream down, faster the more extra lift there is (30 px/s per unit, capped at 360). The child taps balloons to pop them; the lift badge updates after each pop.
- Lift = weight → the basket levels out (clouds slow to a stop), the fox celebrates, next level.
- Lift < weight → the basket falls off the bottom of the screen; retry restores the same balloons.
- Popping can't be undone (that's the risk). Both numbers are shown on purpose (the author's choice), so the child is steered to compute lift − weight and pop that much, rather than add up a subset.

**World 3: The Market (multiplication as equal groups).** The fox is the customer and holds up an order slip: an amount and a picture per item (e.g. 12 tomatoes). Each ordered item has a crate of equal-sized bags that never runs out, each bag showing how many it holds. The child drags or taps bags onto the table (one row per item) and presses Go. The number on the table is never shown, so the child works out bags × bag size.
- Bag sizes: tomatoes 2–4, potatoes 5–7, carrots 8–10 (never 1, so it's never just counting). The answer takes 2–10 bags.
- Every item exact → the fox cheers. Any item short or over → the fox lobs a tomato at the table (a six-frame underhand throw; the tomato leaves the paw on frame 3, flies in an arc and splats); retry keeps the same order.
- Tapping a placed bag sends it back; the row closes the gap.

**World 4: The Picnic (division as fair sharing).** The fox sits at a plate with 1–4 friends (2–5 plates in all). Each fruit's basket shows only its total (e.g. 12 strawberries). The child drags or taps fruit onto the fox's plate (one row per fruit) and presses Go; the baskets then deal the fox's amount to every friend in turn. The fox's amount is never shown, so the child works out total ÷ plates.
- Every plate equal and the baskets empty → everyone cheers.
- Too much → the last friends come up short and look sad. Too little → fruit is left in the basket. Either way the fox plays its sad animation (`character_sad.svg`, 4 frames, looping until retry); retry keeps the same baskets.

**World 5: Memory Meadow (visual memory and attention).** Animal cards lie face down in a grid on a meadow, and the fox is always one of the pairs. The child turns over two cards at a time; taps are ignored while two unmatched cards are up.
- A matching pair pops off the board with `memory/match`, and the fox does a short hop. Clearing the board goes through the normal win flow.
- A mismatch shows both faces for 1 s, then turns them back with `memory/remove`. There's no limit on turns, so a mismatch is never wrong: `MemoryMechanic` never emits `incorrect`, and the retry prompt is never shown.
- On easy levels every card shows face up for a short peek before turning down (2 s, falling to 1 s); hard levels have no peek. The first world that isn't arithmetic.

**World 6: Country Drive (spatial reasoning and sequencing).** The fox's car, seen from above, starts on the left of a grassy field and its garage is on the right, with trees, rocks, bushes and ponds in between. The child builds a program from command buttons into a strip of tiles (at most 12), then presses Go. The car drives it square by square and the running tile lights up.
- Adding the same command as the last tile raises that tile's count; tapping a tile takes one step off it. The program is not editable while the car drives.
- The win is the program's last move ending exactly on the garage: `drive/honk`, then the normal win flow.
- Two ways to lose. A bump into an obstacle or the field's edge plays `drive/bump` and the car's bump animation; a program that ends anywhere else plays the sad animation. The mechanic emits `bumped(kind)` or `stopped_short`, then `incorrect`. The tile where it went wrong is marked.
- Retry puts the car back on the start and keeps the program, so the child fixes it instead of starting again. The mechanic emits `stepped` per square and the world plays `drive/step`.
- Easy levels use screen arrows (up, down, left, right); hard levels use forward, turn left and turn right, relative to the way the car faces. The car always starts facing right.

**Level HUD (every world).** A badge in the top-left of the play area: world icon + the place in the world's round of 10 wins (e.g. 4/10); the level itself is shown only on the menu's level wheel. Two hearts sit beside the badge in Forest, Sky, Market and Picnic (not in shuffle, Memory or Drive). While shuffling it shows a small shuffle icon and the place in the shuffle round (e.g. 7/10). Tapping the badge opens the picker:
- A tab per world, showing the current difficulty's 10 levels by their real numbers, current level highlighted, all open. Picking a level loads it and sets that world's saved level for the difficulty (it can lower it). Picking a level in another world switches scenes. Picking a level leaves shuffle.
- Two icon buttons, Easy (a hill) and Hard (a snowy mountain), set the difficulty for the whole game. This is the grown-up's control; the child never sees it named.
- A Shuffle tab with its own page: continue (or start shuffling) and start over (clears shuffle's place in every world and begins again). The picker opens on this page while shuffling.
- After the difficulty's last level, a star screen offers restart from the difficulty's first level (retry icon labelled 1 or 11) or another world's icon. In shuffle, the star screen shows once every world is done, and restart starts a fresh shuffle.
- The game opens on the main menu (`scenes/ui/main_menu.tscn`, via `scenes/ui/boot.tscn`): Play (or tapping the centred card) opens the centred world, which starts as the last world played, and leaves shuffle; Shuffle starts or continues a shuffle; and a swipeable `WorldCarousel` (`scripts/ui/world_carousel.gd`) has a card per registered world. The picker's world row and the star screen's world list use the same carousel; both have a home button. While a world card with an unfinished round is centred, a new-round button (`WorldNewRoundButton`, bottom-right) resets that world's round to 0 and keeps its level; it doesn't start playing. Every level change and scene change fades through the `Transition` autoload (0.3 s); tests run with `Transition.enabled = false` via `tests/pre_run_hook.gd`. Merged in #29 and #30.

## Current state

- Six worlds, 20 levels each, split Easy (1–10) / Hard (11–20) by `data/levels/difficulty.json`.
- Every puzzle is generated at load from per-level ranges, so replays differ. Progress is saved locally per world, per difficulty, and separately for shuffle.
- All art is vector art (issue #7; spec `docs/superpowers/specs/2026-11-16-vector-art-design.md`): hand-drawn SVGs under `assets/sprites/`, imported as scalable textures, at the sizes the scenes were laid out around. The fox's six sheets and the shared `fox_frames.tres` are written by `tools/make_fox_sheets.gd` from a table of poses; everything else is drawn by hand. Each sprite folder's README lists its files and what must not move.
- Every pull request runs lint, tests and a headless boot (`.github/workflows/test.yml`). Every push to `main` runs the same checks, then builds the Web preset and publishes it to GitHub Pages at https://malioni.github.io/kids-math-game/ (`.github/workflows/deploy-web.yml`).
- 615 GUT tests passing (2026-11-20); headless boot and `gdlint` clean, and `gdformat --check` clean except `scripts/systems/level_loader.gd`, which it already reports on `main`. gdtoolkit 4.5.0 is installed with pipx (`~/.local/bin/gdlint`).
- Not yet done: adaptive difficulty, the PIN-gated parent view, native Android/iOS exports (only a Web preset exists), and playtesting with the target age.
- Placeholder sounds generated by `tools/make_audio_placeholders.gd` (see `assets/audio/README.md`): a rising chime for a right answer and three falling notes for a wrong one, complete, tap, and each world's place, remove and background loop. Tuned after the first listen (#38–#40): the menu and the market play short tunes (a slow music box and a bouncy plucked tune), the forest is a bubbling river, and the market adds a splat when the tomato lands. Each sound is seeded from its own name, so changing one leaves the others byte-for-byte the same. A grown-up can turn background sound and effects off with the toggles in the picker's bottom-right corner; Easy/Hard sit in the bottom-left.

## Tech stack and tools

- Godot **4.6.2** (Mobile renderer; web builds use Compatibility), GDScript, GUT **9.6.0** for tests, gdtoolkit for lint/format.
- Mac Godot binary: `/Applications/Godot-2.app/Contents/MacOS/Godot`.
- Viewport 1280×720 landscape; stretch mode `canvas_items`, aspect `expand`.

```bash
# Run / test / lint (from repo root; see CLAUDE.md)
/Applications/Godot-2.app/Contents/MacOS/Godot --path .
/Applications/Godot-2.app/Contents/MacOS/Godot --path . --headless -s addons/gut/gut_cmdln.gd -gconfig=.gut_config.json
gdlint scripts/ scenes/

# Web build and phone testing
tools/export_web.sh            # needs Godot export templates installed (Editor > Manage Export Templates)
tools/serve_web.sh --tunnel    # prints an https://*.trycloudflare.com address; needs `brew install cloudflared`
```

## Architecture

Strict layers (from `CLAUDE.md`): `scenes/` are presentation only; `scripts/mechanics/` hold mechanic behaviour with no world-specific code; `scripts/systems/` and `scripts/autoloads/` hold core systems; `scripts/worlds/` hold world flow (all extend `WorldBase`); `data/levels/` holds all level content as JSON. Mechanics talk to worlds only through signals and public methods. Every mechanic extends `Mechanic`, emits `correct` / `incorrect` and has a `tests/test_<name>.gd` file. Conventions: snake_case, type hints everywhere, `##` doc comments on public methods, signals at the top of the file, `_private` names.

### Key files

| File | Role |
|---|---|
| `scripts/worlds/world_base.gd` | `WorldBase` (extends Node2D): flow shared by every world. Owns the RNG (`puzzle_seed`, 0 = random) and `celebrate_duration`, loads levels, resumes from `GameRegistry.take_requested_level()` or the save for the current difficulty and mode, saves the last world, drives the `LevelHud`, and runs the win, lose and retry flow. `_advance()`: in worlds mode add the win to the world's round (`SaveManager.save_world_round_played`), move the level up one capped at the range's top (saved exactly), then load it, or after the round's 10th win emit `world_complete` and show the star screen, offering the next difficulty only if that win was at the range's top; in shuffle, save the shuffle place and the round, then switch to another world or show the star screen after the 10th win. Hearts: `HEARTS = 2`, refilled in `_load_level`; `_on_incorrect` costs one after `_play_lose()` and awaits `LevelHud.lose_heart()`; `_on_retry_pressed` with none left saves and loads `max(level − 1, range.x)` instead of resetting the puzzle. `_uses_hearts()` (default true; Memory and Drive return false) and never in shuffle. Restart starts a new world round at the saved level; next difficulty also resets the round. Entering a world whose round is finished starts a new one. It does nothing while a fade is running, because that means the player has already picked a level or gone home. `_load_count` is bumped per load, and the flows check it after each `await`. Subclasses override `_world_id()`, `_get_mechanic()` and `_setup_level(level)`, and optionally `_uses_hearts()`, `_play_win()`, `_play_lose()`, `_restore_stage()` (call `super()`) and `_get_character()`. Plays the world's ambience on load, `<world>/place` / `<world>/remove` from the mechanic's `piece_placed` / `piece_removed`, `win`, `lose`, and `complete` with the star screen. |
| `scripts/mechanics/mechanic.gd` | `Mechanic` (extends Node2D): base class of every mechanic. Signals `correct`, `incorrect`; `reset()` and `set_interactive(enabled)` to override. Signals `piece_placed`, `piece_removed` (player moves only). |
| `scripts/mechanics/drag_piece.gd` | `DragPiece`: base class for draggable pieces. `bounce_back()`, `move_to(pos)`, `cancel_drag()`, `is_dragging()`; signals `dropped(release_position)`, `tapped` (press and release within 12 px). `PlankDrag`, `BagDrag` and `FruitDrag` extend it. |
| `scripts/mechanics/plank_puzzle_generator.gd` | `PlankPuzzleGenerator` (static). `generate(params, rng) -> {bridge_length, plank_lengths}`, `count_solutions(lengths, target)`. Pure logic, seedable. |
| `scripts/mechanics/placement_mechanic.gd` + `.tscn` | The bridge puzzle. `setup(target_length, plank_lengths)`, `reset()` (same puzzle), `confirm()`, `set_interactive(bool)`, `get_target_length()`, `get_placed_total()`, `get_remaining_length()`, `get_planks()`, `get_placed_planks()`, `get_bridge_end_position()`. Signals: `correct`, `incorrect`, `total_changed(new_total)`. Exported layout tunables: `bridge_width` (600), `drop_margin`, `pile_left`, `pile_right`, `pile_row_y` (3 rows), `pile_spacing`, `go_texture`. |
| `scripts/mechanics/plank_drag.gd` + `.tscn` | A numbered plank (`DragPiece`). `configure(length, unit_px)`; vars `length`, `is_placed`, `home`, `interactive`. 64 px tall, with an 8×6 px touch margin. |
| `scripts/worlds/forest_bridge.gd` + `scenes/worlds/forest_bridge/` | Generates a plank puzzle per level load and adds its animations (`walk_across`, `bridge_collapse`, `RESET`). Exports `walk_speed` (500 px/s). Has a `Camera2D` centred at (640, 360). |
| `scripts/mechanics/balloon_puzzle_generator.gd` | `BalloonPuzzleGenerator` (static). `generate(params, rng) -> {target, balloon_values}`, `count_solutions(values, extra)`. |
| `scripts/mechanics/balloon_pop_mechanic.gd` + `.tscn` | `BalloonPopMechanic`. `setup(target, values)`, `reset()`, `pop(balloon)`, `set_interactive()`, `get_target()`, `get_lift_total()`, `get_balance()` (lift − weight), `get_balloons()`, `get_unpopped_balloons()`, `radius_for(value)`. Signals `correct` (lift = weight), `incorrect` (lift < weight), `total_changed`. Evaluates after every pop; no Go button. Up to 4 per row, 2 rows (8 balloons max). Local origin = basket rim. |
| `scripts/mechanics/balloon.gd` + `.tscn` | `Balloon`: `configure(value, radius, color, string_end)`, `pop()`, `contains_global_point()`; signal `tapped` (on press). Texture is white and tinted per balloon. |
| `scripts/worlds/sky_balloons.gd` + `scenes/worlds/sky_balloons/` | `Rig` (mechanic + fox + basket) bobs at (640, 486); clouds scroll by `get_balance()`; states rising / level / falling. Exports `rise_speed_per_unit`, `max_cloud_speed`, `fall_duration`, `fall_distance`, `bob_height`. |
| `scripts/mechanics/market_puzzle_generator.gd` | `MarketPuzzleGenerator` (static). `generate(params, rng) -> Array[{item, bag_size, bag_count, quantity}]`, one order per level item. |
| `scripts/mechanics/market_mechanic.gd` + `.tscn` | `MarketMechanic`. `setup(orders)`, `reset()`, `confirm()`, `set_interactive()`, `get_orders()`, `get_placed_count(item)`, `get_placed_total(item)`, `get_placed_bags(item)`, `get_ready_bag(item)`. Signals `correct`, `incorrect`, `bags_changed(item, count)`. Exports `item_icons`, `go_texture`, `crate_texture`, table/row layout, `max_bags_per_row` (12). |
| `scripts/mechanics/bag_drag.gd` + `.tscn` | `BagDrag` (`DragPiece`): `configure(item_id, size, icon)`, `get_width()`. |
| `scripts/worlds/market.gd` + `scenes/worlds/market/` | Market flow: fox cheer, or the underhand throw (tomato released on frame 3 of `throw`, arcing `_ARC_HEIGHT` px above the straight line), splat pop with `market/splat`, and retry. Exports `throw_duration`, `splat_duration`. |
| `scripts/mechanics/sharing_puzzle_generator.gd` | `SharingPuzzleGenerator` (static). `generate(params, rng) -> {plates, orders: [{item, share, total}]}`. |
| `scripts/mechanics/sharing_mechanic.gd` + `.tscn` | `SharingMechanic`. `setup(plates, orders)`, `reset()`, `confirm()` (deals to the friends, `deal_step` s per step), `set_interactive()`, `is_dealing()`, `get_orders()`, `get_plate_count()`, `get_placed_count(item)`, `get_placed_pieces(item)`, `get_ready_piece(item)`, `get_basket_count(item)`, `get_dealt_count(guest, item)`, `get_guest(guest)`. Signals `correct`, `incorrect`. Exports textures, `guest_frames`, `guest_tints` and layout. |
| `scripts/mechanics/fruit_drag.gd` + `.tscn` | `FruitDrag` (`DragPiece`): `configure(item_id, icon)`, `get_width()`. |
| `scripts/worlds/picnic.gd` + `scenes/worlds/picnic/` | Picnic flow: everyone cheers, or the fox's sad loop and retry. Exports `sad_duration`. |
| `scripts/mechanics/memory_puzzle_generator.gd` | `MemoryPuzzleGenerator` (static). `generate(params, rng) -> Array[String]`: a shuffled deck, every animal twice. |
| `scripts/mechanics/memory_mechanic.gd` + `.tscn` | `MemoryMechanic`. `setup(deck, preview_seconds)`, `reset()` (same deck, all face down, no peek), `set_interactive()`, `tap_card(index)`, `get_cards()`, `get_deck()`, `get_matched_count()`, `is_solved()`, `is_previewing()`, `grid_for(card_count)` (static; 4–20 cards). Signals `pair_matched(animal)`, `correct`; `piece_placed` when a card turns over, `piece_removed` when a mismatch turns back. Exports `card_textures`, `board_rect`, `card_gap`, `max_card_size`, `match_delay`, `mismatch_delay`. |
| `scripts/mechanics/memory_card.gd` + `.tscn` | `MemoryCard`: `setup(animal, face_texture, card_size)`, `show_face()` / `show_back()` (a squash turn), `mark_matched()`, `is_face_up()`, `is_matched()`, `contains_global_point()`; signal `tapped`. |
| `scripts/worlds/memory.gd` + `scenes/worlds/memory/` | Memory flow: the match sound and the fox's hop per pair (skipped for the last pair, which goes into the win flow). Exports `hop_duration`. |
| `scripts/ui/level_hud.gd` + `scenes/ui/level_hud.tscn` | `LevelHud` (CanvasLayer 5). `show_level(world_id, index)` (badge: world icon + `GameRegistry.world_round_position()`, or `shuffle_position()` in shuffle), `open_pause()` / `close_pause()` / `is_pause_open()`, `show_hearts(remaining)` / `hide_hearts()` / `lose_heart(remaining)` (awaitable; waits on a timer of `heart_break_duration`, not the tween, since a level change kills the tween) / `get_hearts()` / `are_hearts_shown()`, `show_world_complete(offer_next_difficulty = false)`, `is_world_complete_shown()`, plus test accessors for its buttons. Signals `replay_requested`, `restart_requested`, `next_difficulty_requested`, `home_requested`. Badge anchored to the play area's top-left so it stays inside the iPhone safe area; the hearts sit just right of it. |
| `scripts/mechanics/drive_program.gd` | `DriveProgram` (`RefCounted`). `add(command) -> bool` (merges into the last tile if same command), `can_add(command)`, `take_step(index)`, `get_tiles()` (each `{command, count}`), `is_full()`, `is_empty()`, `clear()`, `expand()` (single moves, each `{command, tile}`). `MAX_TILES` is 12. |
| `scripts/mechanics/drive_simulator.gd` | `DriveSimulator` (static). `run(field, moves) -> {poses, outcome, fail_move, bump_kind}` where `outcome` is `garage`, `bump` or `short`; `step(cell, facing, command)`, `blocker(field, cell)` (`edge`, an obstacle kind or `""`). Global commands face a screen direction and drive one square; relative ones drive forward or turn 90°. |
| `scripts/mechanics/drive_puzzle_generator.gd` | `DrivePuzzleGenerator` (static). `generate(params, rng) -> Dictionary` (`cols`, `rows`, `start`, `garage`, `obstacles`, `fallback`), `fewest_tiles(field, mode) -> {tiles, turns, program}`. `COMMANDS`, `KINDS`, `MAX_ATTEMPTS` (500). |
| `scripts/mechanics/drive_mechanic.gd` + `.tscn` | `DriveMechanic`. `setup(field, mode)`, `reset()` (car back on the start, program and mark kept), `set_interactive()`, `press_command(command)`, `tap_tile(index)`, `go()`, `get_program()`, `get_car()`, `get_field()`, `get_mode()`, `get_tiles()`, `get_command_buttons()`, `get_lit_tile()`, `get_marked_tile()`, `is_driving()`, `cell_position(cell)`. Signals `bumped(kind)`, `stopped_short`, `stepped`, `correct`, `incorrect`; `piece_placed` / `piece_removed` when a step goes into or comes off the program. Exports include `command_textures`, `obstacle_textures`, `car_frames`, `field_rect`, `step_duration`, `turn_duration`. |
| `scripts/mechanics/drive_tile.gd` + `.tscn` | `DriveTile`: `setup(icon, count)`, `set_lit()`, `set_marked()`, `is_lit()`, `is_marked()`. |
| `scripts/worlds/drive.gd` + `scenes/worlds/drive/` | Drive flow: `drive/step` per square, `drive/honk` on the win, `drive/bump` and the car's bump or sad animation on a loss. Exports `honk_duration`, `lose_duration`. The car is the world's character. |
| `tools/make_car_sheets.gd` | Writes the car's animation sheets (SVG) and `car_frames.tres` into `assets/sprites/drive/` from a table of poses; then run `tools/import_svgs.sh`. `tests/test_car_frames.gd` checks the edge rows and columns stay empty (the game rotates the car). |
| `scripts/autoloads/game_registry.gd` | `WORLDS` list (id, scene, icon): forest, sky, market, picnic, memory, drive. `get_worlds()`, `get_world(id)`, `go_to_world(id, level_index = -1)`, `go_to_menu()`, `request_level()` / `take_requested_level()`. Every world needs levels for all of every difficulty's range; a test enforces it. Difficulty and mode read through to `SaveManager`: `get_difficulty()` / `set_difficulty()`, `is_shuffle()` / `set_shuffle()`, `get_level_range()` (0-based `Vector2i`). World rounds: `ROUND_LENGTH = 10`, `world_round_position(id)`, `is_world_round_finished(id)`, `is_world_round_unfinished(id)` (for the menu's new-round button), `start_new_world_round(id)` (keeps the level). Shuffle (`SHUFFLE_ROUND_LENGTH = ROUND_LENGTH`): `shuffle_next_index(id)`, `shuffle_position()`, `shuffle_worlds()` / `set_shuffle_world_on()`, `next_shuffle_world()`, `is_shuffle_round_finished()`, `start_new_shuffle_round()`, `start_shuffle()`. Test seam: `change_scenes = false` makes `go_to_world()` only record `last_world_request`. |
| `scripts/autoloads/save_manager.gd` | `ConfigFile` at `save_path` (`user://save.cfg`), read once by `reload()` and kept in memory; every change is written straight away. Progress keys come from `progress_key(world, difficulty, shuffle)`: `"forest:easy"`, `"shuffle:forest:hard"`, … (1-indexed levels). `save_progress` (only raises) / `set_progress` (exact) / `load_progress` / `reset_progress`, `save_last_world` / `load_last_world`, `save_difficulty` / `load_difficulty` (default `easy`), `save_play_mode` / `load_play_mode` (`worlds` / `shuffle`), `save_/load_world_round_played(world)` (section `rounds`, per world, not per difficulty; missing = 0), `save_/load_shuffle_round_played()`, `save_/load_shuffle_off()`, `migrate_progress(worlds)` (old per-world keys → per-difficulty). |
| `scripts/autoloads/audio_manager.gd` | `AudioManager`: `play_sfx(name)`, `play_music(name)` (0.5 s crossfade; the current loop isn't restarted), `set_/is_music_enabled()`, `set_/is_effects_enabled()` (mute the `Music` / `Effects` bus in `default_bus_layout.tres`, saved by `SaveManager`), `expected_sounds()`. Names map to `assets/audio/<name>.wav`; a missing one warns once and stays silent. Signals `sfx_played`, `music_changed`. |
| `scripts/systems/level_loader.gd` | Autoload. `get_levels_for_world("forest")` reads `data/levels/world_forest/levels.json` and then each level file. `get_difficulty_range(difficulty) -> Vector2i` (0-based, from `difficulty.json`; unknown → easy). `DIFFICULTIES = ["easy", "hard"]`. |
| `scripts/systems/shuffle_picker.gd` | `ShufflePicker.pick(next_levels, last_index, rng) -> String`: a uniformly random world that still has levels left, or `""`. Keys are sorted first, so a seed is deterministic. |
| `scripts/systems/subset_sums.gd` | `SubsetSums.analyze(values, target) -> {count, min_size, max_size}` over distinct multisets. Used by the plank and balloon generators. |
| `scripts/ui/boot.gd` + `scenes/ui/boot.tscn` | Main scene: migrates old saves, then opens the main menu. |
| `tools/export_web.sh`, `tools/serve_web.sh` | Web export and serving (see above). `export_presets.cfg` is committed (single-threaded "Web" preset, no secrets) so CI can see it. `build/` is git-ignored. |
| `.github/workflows/test.yml` | On pull requests, and called by the deploy: installs Godot 4.6.2, runs `gdlint`, GUT and a headless boot. |
| `.github/workflows/deploy-web.yml` | On push to `main` (or manually): runs `test.yml`, installs Godot 4.6.2 and its export templates, imports assets, exports "Web" to `build/web`, and deploys it with GitHub Pages. |

## Puzzle generation

The level JSON holds ranges, not puzzles; every schema is documented in `data/levels/README.md`.

```json
{ "id": "world_forest_10", "world": "forest",
  "bridge_length": { "min": 27, "max": 33 }, "plank_length": { "min": 4, "max": 14 },
  "plank_count": 8, "max_solutions": 2 }
```

Generator rules (it retries up to 500 attempts, then falls back to a puzzle with no decoys, which is always solvable):
- Pick bridge length *L* from its range, then a solution of *k* planks: at least 2, and at most `plank_count − ⌈plank_count / 3⌉`. So at least a third of the pile are decoys, and the child has to choose rather than just leave one plank out.
- Split *L* into parts, each drawn uniformly from the range that keeps the remaining parts feasible. This gives varied lengths rather than everything bunched near the average.
- Decoys are random lengths in `[plank_min, min(plank_max, L − 1)]`, so no single plank ever equals *L*.
- Reject the puzzle unless: there are 1 to `max_solutions` distinct solutions (counted by distinct sets of lengths, so two planks labelled 3 don't count twice); no solution uses more than the *k* cap; and the pile totals at most 2 × *L* (so it fits in 3 rows on screen).
- Scale: `unit_px = 600 / L`, so planks and gap share one scale and a correct set exactly fills the gap.

### Forest difficulty curve

| Lvl | Bridge | Planks | Count | Lvl | Bridge | Planks | Count |
|---|---|---|---|---|---|---|---|
| 1 | 2–4 | 1–3 | 3 | 11 | 29–35 | 4–15 | 8 |
| 2 | 3–5 | 1–3 | 4 | 12 | 31–37 | 4–15 | 8 |
| 3 | 4–7 | 1–4 | 4 | 13 | 33–39 | 5–16 | 8 |
| 4 | 6–9 | 2–5 | 5 | 14 | 35–41 | 5–16 | 8 |
| 5 | 8–12 | 2–6 | 5 | 15 | 37–43 | 5–17 | 8 |
| 6 | 10–15 | 2–7 | 6 | 16 | 39–45 | 5–17 | 8 |
| 7 | 13–18 | 3–8 | 6 | 17 | 41–47 | 5–18 | 8 |
| 8 | 16–22 | 3–10 | 7 | 18 | 43–49 | 5–18 | 8 |
| 9 | 20–26 | 4–12 | 7 | 19 | 45–51 | 5–19 | 8 |
| 10 | 27–33 | 4–14 | 8 | 20 | 47–53 | 5–20 | 8 |

`max_solutions` is 2 everywhere. Each level was checked with 1,000 generated puzzles: no fallbacks, worst case 139 attempts, at most 2 ms per puzzle. The narrowest plank is 57 px, at level 20. The curve is meant to be tuned by editing the JSON after playtesting with the author's 6-year-old. When changing ranges, re-run that kind of simulation and the generator tests; `tests/test_plank_puzzle_generator.gd` checks every property over 200 seeds per level.

### Sky Balloons generation

```json
{ "id": "world_sky_10", "world": "sky",
  "balloon_count": 6, "balloon_value": { "min": 3, "max": 9 }, "pop_count": { "min": 2, "max": 3 },
  "total_max": 36, "max_solutions": 2 }
```

Draw `balloon_count` values; reject if the total exceeds `total_max`; the first *p* (∈ `pop_count`) are the intended pops, extra = their sum, target = total − extra. Reject unless the distinct pop sets summing to extra number ≤ `max_solutions` and every such set pops at least `pop_count.min` balloons (so a level meant to need two pops can't be solved with one). 500 attempts, then a fallback. Prototyped at 300 puzzles per level: no fallbacks, worst case 107 attempts.

| Lvl | Count | Values | Pops | Max total | Lvl | Count | Values | Pops | Max total |
|---|---|---|---|---|---|---|---|---|---|
| 1 | 3 | 1–3 | 1 | 9 | 11 | 6 | 3–10 | 2–3 | 40 |
| 2 | 3 | 1–4 | 1 | 10 | 12 | 6 | 3–11 | 2–3 | 44 |
| 3 | 4 | 1–4 | 1 | 12 | 13 | 7 | 3–11 | 2–3 | 48 |
| 4 | 4 | 1–5 | 1–2 | 14 | 14 | 7 | 3–12 | 2–3 | 52 |
| 5 | 4 | 2–6 | 1–2 | 18 | 15 | 7 | 4–12 | 2–3 | 56 |
| 6 | 5 | 2–6 | 1–2 | 20 | 16 | 7 | 4–13 | 2–4 | 60 |
| 7 | 5 | 2–7 | 2 | 24 | 17 | 8 | 4–13 | 2–4 | 64 |
| 8 | 5 | 2–8 | 2 | 28 | 18 | 8 | 4–14 | 3–4 | 68 |
| 9 | 6 | 2–8 | 2 | 32 | 19 | 8 | 5–14 | 3–4 | 72 |
| 10 | 6 | 3–9 | 2–3 | 36 | 20 | 8 | 5–15 | 3–4 | 76 |

Untested with the target age; the upper levels (subtracting 15–50 from 50–76) are probably hard for a 6-year-old and are the first thing to tune.

### Market generation

```json
{ "id": "world_market_06", "world": "market",
  "items": [
    { "item": "tomato", "bag_size": { "min": 2, "max": 4 }, "bag_count": { "min": 2, "max": 3 } },
    { "item": "potato", "bag_size": { "min": 5, "max": 7 }, "bag_count": { "min": 2, "max": 3 } } ] }
```

Per item, pick a bag size and a bag count from their ranges; the order is size × count. No rejection step: the crates never run out, so every order is solvable and has one answer. Levels 1–5 order tomatoes; 6–10 add potatoes; 11–20 add carrots. Bag counts start low (2–3) each time a new item joins and rise to 8–10 at level 20, so the biggest order is 10 × 10.

### Picnic generation

```json
{ "id": "world_picnic_01", "world": "picnic",
  "plates": { "min": 2, "max": 2 },
  "items": [ { "item": "strawberry", "share": { "min": 2, "max": 3 } } ] }
```

Pick the number of plates (the fox's included), then a share per fruit; each basket holds plates × share. Levels 1–5 share strawberries; 6–10 add apples; 11–20 add bananas. Plates and shares start low each time a fruit joins and rise to 5 plates of 7–10 each at level 20, so the biggest basket is 50.

### Memory generation

```json
{ "id": "world_memory_05", "world": "memory", "pairs": 4, "must_include": ["fox"],
  "pool": ["rabbit", "bear", "owl", "frog", "hedgehog", "mouse", "duck", "pig", "cat", "deer", "squirrel"],
  "preview_seconds": 1.5 }
```

Deal every `must_include` animal, fill up to `pairs` with distinct random picks from `pool`, put each in twice and shuffle with the level's RNG. No rejection step: every deck is solvable. Pairs rise from 2 to 6 on easy (peek 2 s, then 1.5 s, then 1 s) and from 6 to 10 on hard (no peek), two levels per size.

### Drive generation

```json
{ "id": "world_drive_15", "world": "drive", "mode": "relative", "cols": 6, "rows": 4,
  "obstacles": { "min": 5, "max": 6 }, "turns": { "min": 2, "max": 2 }, "max_tiles": 5 }
```

Put the start in a random row of the left column and the garage in a random row of the right column, scatter a random number of obstacles (random kinds) on other squares (never the square just left of the garage, its door), then keep the field only if its shortest program fits `turns` and `max_tiles`; otherwise retry, up to 500 attempts, then fall back to a field with no obstacles (`fallback` true; a test checks no level needs it). The shortest program comes from a 0-1 breadth-first search over (square, facing, current command): a move that repeats the current command merges into its tile and costs 0, any other command starts a tile and costs 1. Turns are tiles − 1 in global mode and the number of turn tiles in relative mode.

| Levels | Mode | Field | Obstacles | Turns | Max tiles |
|---|---|---|---|---|---|
| 1–2 | global | 4×3 | 0–1 | 0–1 | 2 |
| 3–4 | global | 5×3 | 2–3 | 1 | 3 |
| 5–6 | global | 5×4 | 3–5 | 1–2 | 3 |
| 7–8 | global | 6×4 | 5–7 | 2–3 | 4 |
| 9–10 | global | 7×5 | 7–9 | 2–3 | 4 |
| 11–12 | relative | 4×3 | 1–2 | 1 | 3 |
| 13–14 | relative | 5×4 | 3–4 | 1–2 | 5 |
| 15–16 | relative | 6×4 | 5–6 | 2 | 5 |
| 17–18 | relative | 6×5 | 6–8 | 2–3 | 7 |
| 19–20 | relative | 7×5 | 8–10 | 3 | 7 |

The curve is a first guess, to be tuned after playtesting like the other worlds.

## Difficulty and shuffle

- `data/levels/difficulty.json`: `{"easy": {"first": 1, "last": 10}, "hard": {"first": 11, "last": 20}}`, read by `LevelLoader.get_difficulty_range()` as a 0-based `Vector2i`.
- Save file sections: `progress` holds `<world>:<difficulty>` and `shuffle:<world>:<difficulty>` (1-indexed); `meta` holds `difficulty`, `play_mode`, the last world and the shuffle round and switched-off worlds; `rounds` holds each world's wins in its current round. In worlds mode the progress level can go down (a heart drop), so it is always saved with `set_progress`. Boot migrates an old `<world>` value N to `easy = N` if N ≤ 10, else `easy = 1, hard = N`.
- Shuffle after every win: save this world's shuffle place and add one to the round. After the 10th win the star screen shows (restart = a new round; every world keeps its place). Otherwise `ShufflePicker` picks a random switched-on world other than this one, opened at its shuffle place; a place past the range goes back to its first level. No hearts in shuffle.
- Changing difficulty resumes immediately: in worlds mode at that difficulty's saved level, in shuffle at the shuffle place (or the next pick if this world is done).

## Phone and web notes

- Stretch `canvas_items` + aspect `expand` + a centred `Camera2D`: wider phones see extra scenery left and right, and 4:3 iPads see extra above and below. Backgrounds are 1800×1000 with the 1280×720 play area centred, so no bars show. All interactive content stays inside the iPhone landscape safe area.
- The retry icon is anchored to the screen centre (CanvasLayer), 160 px. The Go button is 120 px. The pile rows are kept above the iPhone home indicator.
- Touch works through Godot's default mouse emulation from touch. The input code handles `InputEventMouseButton` / `InputEventMouseMotion` in `_unhandled_input`, with pointer position converted through `get_canvas_transform().affine_inverse()` so it works with the camera.
- **Godot 4 web builds only run in a secure context (https or localhost), even single-threaded.** iPhone Safari rejects a plain `http://` LAN address. GitHub Pages (https) is now the easy way to play on a phone; the Cloudflare quick tunnel (`serve_web.sh --tunnel`) is for testing a local build that isn't on `main`.
- Web export template `web_nothreads_release`; the build is about 38 MB of `.wasm` plus a small `.pck`.
- Native iOS not done yet: it needs Xcode, an Apple ID (a free one means reinstalling every 7 days; the paid $99/yr account adds TestFlight), an iOS export preset, and Developer Mode on the phone. Android needs an Android export preset, the Android SDK and a debug keystore.

## Workflow

- One feature per branch, squash-merged to `main` through PRs. Because of the squash, `git branch -d` refuses merged branches; check the PR is merged and nothing is unpushed, then use `-D`. Commits are authored as `malioni <47998755+malioni@users.noreply.github.com>`.
- `.claude/commands/` holds the project's agent workflow: `/plan` (writes `PLAN.md`), `/plan-review`, `/implement`, `/write-tests`, `/review`, `/write-docs`, `/ship` (all of them in sequence). `PLAN.md` at the repo root holds the current feature's plan, with a revision note at the top whenever implementation departed from it. It currently holds the rounds-and-hearts plan; the next `/plan` replaces it.
- Godot also runs in the Cowork Linux VM (download the `linux.arm64` 4.6 build from GitHub releases into `$HOME`, rsync the repo to a scratch copy, `--import`, then run GUT / `xvfb-run` screenshots there). Run Godot on the scratch copy, not the mounted folder, since deletes are blocked in the mount.
- Before committing: run GUT, `gdlint scripts/ scenes/`, and a headless boot. For visual changes, render screenshots: `xvfb-run` + `--rendering-driver opengl3`, and `--resolution 1688x780` for an iPhone shape.

## Gotchas learned

- macOS ships bash 3.2. Avoid an apostrophe inside `${var:-default}` within double quotes, and don't loop over an empty `"$@"` under `set -u` (use `${1+"$@"}`). Editing a script in place (`sed -i`) can drop its executable bit.
- Set GUT's config `"suffix": ".gd"`, or it tries to load Godot's `.uid` sidecar files as tests.
- Commit Godot 4.6 `.uid` files; the editor creates them for new scripts.
- JSON numbers load as floats in GDScript; assigning them to `int`-typed variables converts them.
- `set_process_input()` on a parent doesn't reach child pieces; use the mechanic's `set_interactive()`.
- Compute piece and bridge positions from the placed total, not from node positions, because pieces may still be mid-tween.
- `bridge_collapse` animates only `Character:position:y`, so the fall happens wherever the walk tween left the fox. Play `RESET` (then `advance(0)`) before each level load and each retry.
- `WorldBase` re-checks `_load_count` after `_play_win()` and `_play_lose()`, because the player can pick another level mid-animation. Kill running tweens in `_restore_stage()`, so those hooks stop rather than carry on. A hook that changes the stage after an `await` must check `_load_count` itself too: the market's throw once waited out a level change and then joined the next level's throw, splatting twice.
- gdlint rejects enum names starting with `_` (`enum-name`).
- `Array.shuffle()` uses the global RNG; the generators have their own seeded shuffle, so puzzles are reproducible from a seed.
- `change_scene_to_file` in a test replaces GUT's own scene; set `GameRegistry.change_scenes = false` in tests that make a world switch (shuffle does this).
- Tests touching difficulty, mode or progress must call `SaveFixture.clear()` first. The suite uses `user://test_save.cfg`, set in `tests/pre_run_hook.gd`, so it leaves the real save alone.
- In tests, don't rely on a very short duration outlasting a frame. A slow machine can finish a 0.01 s celebration before the next check, so set a longer duration when checking the state during it.
- Each fox frame must leave the two outermost columns of its 160-unit cell empty, or a neighbour's pixels bleed in (the stray tail tip fixed in #24); `tests/test_fox_frames.gd` checks every frame.
- The thrown tomato leaves the paw at `_HAND_OFFSET` in `scripts/worlds/market.gd`, which is the paw position `tools/make_fox_sheets.gd` prints when it runs. The tomato the fox holds (the generator's `_tomato`) is a scaled copy of `assets/sprites/market/icon_tomato.svg`, so change the pose, the offset and the icon together. The main menu (`scenes/ui/main_menu.tscn`) shows the same shared fox frames at scale 1.
- Sprites are SVGs imported as `DPITexture` (importer `svg`), which re-renders them at the screen's real resolution. A new SVG imports as a fixed-size texture by default, so run `tools/import_svgs.sh` after adding one; `tests/test_sprites.gd` fails otherwise. Checked sharp at double zoom on desktop and in the web build (2026-11-16) for `Sprite2D`, `AtlasTexture`, `AnimatedSprite2D`, `NinePatchRect`, `TextureRect` and `TextureButton`.
- A sprite shown larger than it is drawn is slightly soft even as a scalable texture (the world icons on the menu's centre card, the memory cards on a small board). A sprite the game tints (`sky_balloons/balloon.svg`, `ui/card_frame.svg`) must stay white and grey inside its outline.
- `tests/test_sprites.gd` fails for a PNG under `assets/sprites/`, for an SVG without the scalable import, and for an SVG whose size is not in its `SIZES` table.

## Open ideas and next steps

- Playtest every world with the target age and tune the level JSON in `data/levels/world_*/`.
- Real sounds to replace the placeholders.
- Adaptive difficulty beyond hearts (spec `docs/superpowers/specs/2026-11-23-hearts-design.md`): e.g. a heart count per world, or a shuffle that leans toward weaker skills, after more playtesting. `skill_tags` and `narrative_key` were removed from the level JSON in #35 because nothing read them; they're in git history if this or a story needs them.
- Parent view (PIN-gated session summaries).
- Skill areas with no world yet: counting, comparison and patterns (mechanics `CountingMechanic`, `SortingMechanic`, `MatchingMechanic`, `BalanceMechanic` in DESIGN.md are unbuilt). Planned worlds: Garden (addition and grouping, World 7), Kitchen (addition and subtraction, World 8).
- Native Android/iOS builds.
- Sky Balloons: burst particles; optionally hide the lift total on later levels so the child also has to add.
