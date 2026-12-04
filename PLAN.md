# PLAN: Rounds and hearts

Spec: `docs/superpowers/specs/2026-11-23-hearts-design.md` (approved). `DESIGN.md` Progression
System is already updated on the working tree and ships in this PR.

## Feature
Playing a world becomes a round of 10 wins, with the world's level moving underneath it: up one per
win, capped at the top of the difficulty, and down one when a level's 2 hearts are lost, never
below the difficulty's first level. Hearts apply in Forest, Sky, Market and Picnic, outside
shuffle.

## Scope

**Included**
- Worlds-mode rounds:
  - `GameRegistry.ROUND_LENGTH = 10` wins per round.
  - The round count is saved per world and isn't touched by picking a level or changing
    difficulty.
  - The badge shows the world icon and the place in the round (`n/10`) instead of the level number.
- Level movement:
  - A win moves the level up one, capped at `level_range.y`. The 10th win at the top level keeps
    the level at the top.
  - A drop moves it down one, floored at `level_range.x`.
  - The level is always saved exactly with `set_progress`.
  - The old "reset to the first level after the last level" is removed.
- End of round:
  - `world_complete` is emitted and the star screen shows.
  - Restart starts a new round at the world's current level.
  - Home goes to the menu.
  - Next difficulty is shown only when the 10th win was at `level_range.y` and a next difficulty
    exists. It resets the round and starts the next difficulty's first level.
- Entering a world whose round is already finished (left on the star screen) starts a new round
  silently.
- Hearts:
  - `WorldBase.HEARTS = 2`, refilled on every `_load_level`.
  - A failure costs one heart after `_play_lose()`, with a break animation in the HUD.
  - Retry with hearts left keeps the same puzzle, as now.
  - Retry with no hearts saves and loads `max(current − 1, level_range.x)` through the usual fade.
  - The round count is unchanged by a drop.
- Opting out of hearts:
  - A virtual `WorldBase._uses_hearts() -> bool` (default `true`); `memory.gd` and `drive.gd`
    return `false`.
  - Shuffle never uses hearts, and the HUD hides them there.
- Menu: a world new-round button beside the level wheel.
  - It is visible while a world card is centred and that world has 0 < played < 10.
  - Tapping it resets that world's round to 0, keeps the level, and stays on the menu, where the
    button hides.
- Heart art: `assets/sprites/ui/heart_full.svg` and `assets/sprites/ui/heart_empty.svg`.
- Updates to existing tests whose expectations change (see Test Plan), and the context doc.

**Out of scope**
- Changes to shuffle behaviour, keys or its new-round button.
- Hearts in shuffle, Memory or Drive.
- Moving levels across difficulties automatically.
- Round dots instead of `n/10`.
- A heart count per world.
- New sounds.

## Architecture Impact

Layers: `scripts/autoloads` (save, registry), `scripts/worlds` (WorldBase, memory, drive),
`scripts/ui` + `scenes/ui` (HUD, menu), `assets/sprites/ui`, `tests/`, docs. No mechanic and no
`scripts/systems` file changes, and no data changes.

**New files**
- `assets/sprites/ui/heart_full.svg`, `assets/sprites/ui/heart_empty.svg` and their `.import`
  files, made by `tools/import_svgs.sh`.
- `tests/test_rounds_and_hearts.gd`.

**Modified files**
- `scripts/autoloads/save_manager.gd`: a per-world round count.
- `scripts/autoloads/game_registry.gd`: `ROUND_LENGTH`, world round helpers.
- `scripts/worlds/world_base.gd`: the round, level movement and heart flow, and the
  `_uses_hearts()` hook.
- `scripts/worlds/memory.gd`, `scripts/worlds/drive.gd`: `_uses_hearts()` returns `false`.
- `scripts/ui/level_hud.gd`, `scenes/ui/level_hud.tscn`: the badge shows the round in worlds mode,
  a hearts row, and `show_world_complete(offer_next_difficulty)`.
- `scripts/ui/main_menu.gd`, `scenes/ui/main_menu.tscn`: the world new-round button.
- `tests/test_sprites.gd`: sizes for the two hearts.
- Existing tests: `test_world_modes.gd`, `test_level_hud.gd`, `test_main_menu.gd`,
  `test_game_registry.gd`, `test_save_manager.gd`, and the per-world tests (`test_forest_bridge`,
  `test_sky_balloons`, `test_market`, `test_picnic`, `test_world_audio`) wherever they fail twice
  on one puzzle, finish level 10, or read the badge's level number.
- `docs/kids-math-game-context.md`.

No new signals, and no new autoloads. `LevelHud.show_world_complete()` gains a parameter.

## Implementation Steps

1. **SaveManager** (`save_manager.gd`)
   - Add section `_SECTION_ROUNDS := "rounds"` with key = world id.
   - `save_world_round_played(world: String, played: int)` and
     `load_world_round_played(world: String) -> int`. The load returns 0 for a missing, non-int or
     negative value.

2. **GameRegistry** (`game_registry.gd`)
   - `const ROUND_LENGTH := 10`, with `SHUFFLE_ROUND_LENGTH := ROUND_LENGTH` so shuffle code is
     untouched.
   - `world_round_position(world_id) -> Vector2i`: `(mini(played + 1, ROUND_LENGTH), ROUND_LENGTH)`,
     like `shuffle_position()`.
   - `is_world_round_finished(world_id) -> bool`.
   - `start_new_world_round(world_id)`, which saves 0.
   - `is_world_round_unfinished(world_id) -> bool`: `0 < played < ROUND_LENGTH`, for the menu.

3. **Heart SVGs** (`assets/sprites/ui/`)
   - `heart_full.svg` is a warm red heart with the project's dark-brown outline (`#73492e`-ish,
     matching `_BORDER`). `heart_empty.svg` is the same outline with a cream fill.
   - Both at 64×64.
   - Run `tools/import_svgs.sh` and add both to `SIZES` in `tests/test_sprites.gd`.

4. **LevelHud** (`level_hud.gd`, `level_hud.tscn`)
   - Add `Root/Hearts` (an `HBoxContainer`) just right of the badge, top-aligned with it, and
     clear of the ShuffleIcon spot, holding two `TextureRect`s (`Heart1`, `Heart2`), each 56×56.
   - `show_level(world_id, index)` stores `world_id`.
   - `_update_badge_numbers()`:
     - in shuffle, unchanged;
     - otherwise `GameRegistry.world_round_position(_world_id)` → `"4"` + `"/10"`.
   - `show_hearts(remaining: int)`: shows the row, with the first `remaining` hearts full and the
     rest empty, and resets any break-animation scale or modulation.
   - `hide_hearts()`.
   - `lose_heart(remaining: int) -> void`, awaitable: animates heart `remaining` (0-based), a quick
     scale-up then shrink to 0.8 over about 0.35 s, then swaps it to the empty texture. Expose
     `heart_break_duration` as an export, so tests can set it near 0. Kill the previous tween at the
     start of `show_hearts` and `lose_heart`. `lose_heart` waits on
     `get_tree().create_timer(heart_break_duration).timeout`, not on the tween's `finished`. A
     tween killed by a level change would never finish, and the waiting `_on_incorrect` would hang.
   - `get_hearts() -> Array[TextureRect]`, for tests.
   - `show_world_complete(offer_next_difficulty: bool = false)`:
     - the next-difficulty button is visible only if `offer_next_difficulty and next != "" and not
       shuffle`;
     - the restart label is hidden in both modes now, because restart continues at the current
       level rather than the first, and the badge no longer shows levels.
   - Update the class doc comment.

5. **WorldBase** (`world_base.gd`)
   - `const HEARTS := 2`; `var _hearts: int = HEARTS`.
   - `func _uses_hearts() -> bool: return true`, documented as the hook a play-area world
     overrides.
   - `func _hearts_active() -> bool: return _uses_hearts() and not GameRegistry.is_shuffle()`.
   - `_ready`: outside shuffle, if `GameRegistry.is_world_round_finished(_world_id())`, call
     `start_new_world_round` before `_choose_level` or `_resume`.
   - `_load_level`: `_hearts = HEARTS`; call `_hud.show_hearts(HEARTS)` if hearts are active, else
     `_hud.hide_hearts()`. This goes after `_hud.show_level`.
   - `_on_incorrect`:
     - after `await _play_lose()` and the `_load_count` check, if hearts are active and
       `_hearts > 0`: `_hearts -= 1`, then `await _hud.lose_heart(_hearts)`;
     - re-check `_load_count`;
     - show retry.
   - `_on_retry_pressed`:
     - if hearts are active and `_hearts == 0`: hide the prompt, compute
       `maxi(_current_index - 1, range.x)`, `SaveManager.set_progress(_progress_key(), i + 1)`,
       then `_go_to_level(i)`;
     - otherwise, as now.
   - `_advance` (worlds branch):
     - `played = load_world_round_played + 1`; save it.
     - `next_index = mini(_current_index + 1, range.y)`; `set_progress(key, next_index + 1)`.
     - If `played >= ROUND_LENGTH`:
       `_show_world_complete(_current_index == range.y and GameRegistry.next_difficulty() != "")`.
     - Else `_go_to_level(next_index)`.
   - `_show_world_complete(offer_next: bool = false)` passes the flag to the HUD. The shuffle call
     passes `false`.
   - `_on_restart_requested` (worlds): `start_new_world_round(_world_id())`, then `_resume()`,
     which loads the saved, already-advanced level. Shuffle is unchanged.
   - `_on_next_difficulty_requested`: also `start_new_world_round(_world_id())`.
   - Update the class doc comment (rounds, hearts, the hook).

6. **Memory and Drive** (`memory.gd`, `drive.gd`): override `_uses_hearts()` to return `false`,
   with a one-line `##` reason each.

7. **Main menu** (`main_menu.gd`, `main_menu.tscn`)
   - Add `PlayArea/WorldNewRoundButton` (a 110×110 `TextureButton` with `icon_new_round.svg`) to
     the right of the level wheel. Narrow `LevelWheel`'s right offset as needed so they don't
     overlap, and keep `test_main_menu_corner_buttons_do_not_overlap_carousel_or_play` passing.
   - `_show_centred()`: the button is visible only when a world (not Shuffle) is centred and
     `GameRegistry.is_world_round_unfinished(id)`.
   - Pressing it calls `GameRegistry.start_new_world_round(centred_id)`, then `_show_centred()`. It
     plays the tap.
   - Add `get_world_new_round_button()`, and update the class doc comment.
   - Check a 1688×780 screenshot.

8. **Existing tests**: update the expectations listed under "Changed" in the Test Plan. Adjust any
   per-world test that fails twice on one puzzle and expects the same puzzle, by setting shuffle
   on or calling the retry before the second failure, as fits the test's intent.

9. **Docs**: in `docs/kids-math-game-context.md`:
   - update the WorldBase, GameRegistry, SaveManager, LevelHud and MainMenu rows and the "after
     every win" flow notes;
   - remove "Adaptive difficulty" from the open ideas (point at the spec);
   - fix the stale PLAN.md sentence and the pre-#48 shuffle flow note.

10. **Verify**: run GUT, `gdlint scripts/ scenes/` and a headless boot. Take a phone-shaped
    screenshot of a world (hearts beside the badge, full and after a loss) and of the menu with the
    world new-round button.

## Data Changes
None. Level JSON and `difficulty.json` are unchanged.

Save file additions, in section `[rounds]`: `forest=3`, `sky=0`, and so on. These are integer wins
in the world's current round, per world and not per difficulty. Missing means 0, so old saves load
unchanged. Existing `progress` keys keep their meaning: the 1-based level to play next, at that
difficulty.

## Test Plan

**New: `tests/test_rounds_and_hearts.gd`** (played through Forest, with Memory and Drive where
named)

Rounds and level movement:
- `test_rounds_win_adds_one_to_world_round`
- `test_rounds_win_moves_level_up_one`
- `test_rounds_badge_shows_place_in_round_not_level`
- `test_rounds_level_is_capped_at_top_of_difficulty`
- `test_rounds_tenth_win_shows_complete_and_emits_world_complete`
- `test_rounds_tenth_win_at_top_level_offers_next_difficulty`
- `test_rounds_tenth_win_below_top_level_hides_next_difficulty`
- `test_rounds_tenth_win_on_hard_top_level_hides_next_difficulty`
- `test_rounds_restart_starts_new_round_at_current_level`
- `test_rounds_next_difficulty_resets_round_and_loads_first_hard_level`
- `test_rounds_round_survives_leaving_and_returning`
- `test_rounds_choosing_level_keeps_round_count`
- `test_rounds_entering_world_with_finished_round_starts_new_round`

Hearts:
- `test_hearts_level_starts_with_two_full_hearts`
- `test_hearts_first_failure_empties_one_heart_and_retry_keeps_puzzle`
- `test_hearts_second_failure_then_retry_drops_one_level`
- `test_hearts_drop_saves_lower_level`
- `test_hearts_drop_does_not_change_round_count`
- `test_hearts_drop_refills_hearts`
- `test_hearts_at_difficulty_floor_retry_reloads_same_level_with_full_hearts`
- `test_hearts_hard_floor_is_level_11`
- `test_hearts_replay_refills_hearts`
- `test_hearts_hidden_in_shuffle_and_failures_keep_puzzle`
- `test_hearts_hidden_in_memory`
- `test_hearts_hidden_in_drive_and_repeated_failures_keep_level`
- `test_hearts_home_during_lose_does_not_drop_level`

**`tests/test_save_manager.gd`**
- `test_save_manager_world_round_played_defaults_to_zero`
- `test_save_manager_world_round_played_round_trips_per_world`
- `test_save_manager_world_round_played_invalid_value_reads_zero`

**`tests/test_game_registry.gd`**
- `test_game_registry_world_round_position_counts_from_one`
- `test_game_registry_world_round_finished_after_ten`
- `test_game_registry_start_new_world_round_resets_only_that_world`
- `test_game_registry_world_round_unfinished_only_between_zero_and_ten`

**`tests/test_level_hud.gd`**
- `test_level_hud_show_hearts_shows_full_then_empty`
- `test_level_hud_hide_hearts_hides_row`
- `test_level_hud_lose_heart_empties_that_heart`
- `test_level_hud_world_complete_hides_next_difficulty_unless_offered`

**`tests/test_main_menu.gd`**
- `test_main_menu_world_new_round_button_hidden_without_unfinished_round`
- `test_main_menu_world_new_round_button_shown_for_unfinished_round`
- `test_main_menu_world_new_round_button_hidden_on_shuffle_card`
- `test_main_menu_world_new_round_button_resets_round_and_keeps_level`

**Changed**
- `test_world_modes.gd`:
  - "completes after level 10" becomes "after 10 wins";
  - restart goes to the current level, not level 1;
  - the hard-completion test drops "progress resets to 11";
  - the badge tests become round-position tests;
  - the next-difficulty tests set up a 10th win at the top level.
- `test_level_hud.gd`:
  - the badge tests become round position in worlds mode (shuffle is unchanged);
  - the restart-label test now expects the label hidden;
  - the next-difficulty visibility tests pass `offer_next_difficulty`.
- `test_sprites.gd`: SIZES entries for the hearts.

## Definition of Done
- [ ] A win in Forest raises the world round by one and the level by one; the badge shows `n/10`.
- [ ] At level 10 on Easy, further wins keep loading level 10 until the 10th round win.
- [ ] The 10th win shows the star screen. The next-difficulty button is shown only if that win
      was at the difficulty's top level and a harder difficulty exists.
- [ ] Restart after a round starts at the world's current level with the round at 1/10.
- [ ] Next difficulty resets the round and loads level 11.
- [ ] The first failure empties one heart, and retry keeps the puzzle.
- [ ] The second failure, then retry, loads level N−1 (saved), with full hearts and an unchanged
      round count.
- [ ] At level 1 on Easy, or 11 on Hard, losing both hearts reloads the same level with full
      hearts.
- [ ] No hearts are shown in shuffle, Memory or Drive, and repeated failures there keep the puzzle
      and level.
- [ ] Going home or replaying during the lose animation never drops a level afterwards.
- [ ] The menu's world new-round button shows only for a centred world with an unfinished round,
      and resets the round without changing the level.
- [ ] An old save without a `[rounds]` section loads, with every round at 0.
- [ ] Every test case in the Test Plan passes, along with the full GUT suite.
- [ ] `gdlint scripts/ scenes/` is clean, and the game boots headless.
- [ ] Phone-shaped screenshots show the hearts beside the badge and the menu button without
      overlap.
- [ ] The context doc is updated.
