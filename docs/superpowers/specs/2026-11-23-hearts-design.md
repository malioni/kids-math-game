# Rounds and hearts: a session of 10 wins, with a level that moves

Status: design agreed in chat (2026-11-23 to 2026-12-03). Not yet planned.

## Intent

Today, in a world, the badge does two jobs at once: it shows how hard the puzzle is (the level)
and how much is left before the star screen (the count to the end of the difficulty). A child who
struggles at a hard level plays that level forever. There is no lower level to fall back to and no
end to the session.

The user wants two things:
- **A bounded session with a real sense of accomplishment.** The child always plays 10 levels and
  gets the star screen, whatever level they were on.
- **Honesty about difficulty.** A child must never seem to have beaten a harder level when they
  actually played an easier one.

The answer is to split the two jobs, the way shuffle already does:
- A **round** is always 10 wins. The badge shows the round.
- The **level** moves underneath it: up on a win, down when the hearts run out. It is saved per
  world, and the next round carries on from it.

Hidden adaptation (showing level N while playing easier puzzles) was considered and turned down.
So was showing the level on the badge with a level that never drops, because a child would play
forever.

## Behaviour (worlds mode)

**Rounds**
- A round is 10 wins in one world (`ROUND_LENGTH = 10`; reuse shuffle's constant if it fits).
- The badge shows the world icon and the place in the round, e.g. `4/10`, as in shuffle. It no
  longer shows the level number. The level is visible to the grown-up on the menu's level wheel.
- After the 10th win the star screen shows:
  - **restart** starts a new round at the world's current level;
  - **home** goes to the menu;
  - **next difficulty** shows only if the 10th win was at the top level of the current difficulty
    (level 10 on Easy) and a harder difficulty exists. It switches to that difficulty and starts a
    new round at its first level (level 11), as today.
- The round count is saved per world, so leaving mid-round and coming back continues the round
  **(Claude's call, matching shuffle)**. It is kept when the grown-up picks another level on the
  menu wheel or changes difficulty **(Claude's call)**. It resets to 0 only when a round finishes
  and a new one starts, or through the new-round button.
- **New-round button (user decision):** on the main menu, while a world card is centred and that
  world has an unfinished round, the existing new-round button (`icon_new_round.svg`, the same one
  as on the Shuffle card) shows beside the level wheel. Tapping it sets that world's round to 0/10
  and leaves the level as it is. It is never shown inside a world.

**The level**
- A win moves the level up one, but never above the top of the current difficulty. If the child
  starts a round at level 8 and reaches level 10, they keep getting fresh level 10 puzzles until
  the round's 10 wins are done. The old "reset to the first level after the last one" is gone.
- The level is saved exactly after every change (`SaveManager.set_progress`), because it can now
  go down. The menu wheel opens on it.
- Easy and Hard stay separate. The level never moves across them on its own.

**Hearts**
- Every level starts with **2 hearts**, shown next to the badge.
- A failure (the mechanic's `incorrect`) costs a heart. With a heart left, the flow is as now: the
  lose animation, the retry button, and retry keeps the same puzzle.
- Losing the last heart: after the lose animation the heart breaks and the retry button appears.
  Tapping retry drops the level by one, with a fresh puzzle and full hearts, through the usual
  level fade. The round count is unchanged, because a drop isn't a win.
- **Floor:** never below the first level of the current difficulty (1 on Easy, 11 on Hard). At the
  floor, losing the last heart makes retry give a fresh puzzle at the same level with full hearts.
- Hearts refill on every puzzle load: a win, a drop, replay from the pause panel, opening from the
  menu and resuming. Replay therefore resets the hearts, which is accepted.

**Where hearts apply**
- Forest, Sky, Market and Picnic.
- **Not in Memory Meadow:** there are no failures there.
- **Not in Country Drive:** it is meant to be a play area where a program is fixed over several
  runs. A failure there retries as now, as often as needed.
- **Not in shuffle.**
- Opting out is a `WorldBase` hook that those worlds override (for example
  `_uses_hearts() -> bool`). Shuffle is checked in `WorldBase`.
- Rounds and the level cap apply to every world, Memory and Drive included. In those worlds the
  level only ever goes up.

## Shuffle

Shuffle is unchanged: 10-win rounds across the worlds switched on, each world's shuffle place
carried over, no hearts, and a failure retries the same puzzle.

## Look (decided by Claude, open to the user's review)

- `n/10` on the badge, the same as shuffle. A row of 10 dots is a possible later polish for both.
- Hearts sit beside the badge and read as part of it. A lost heart becomes an empty outline
  instead of disappearing.
- The last heart plays a short break or shrink animation. There's no extra sound, because `lose`
  has already played. The drop itself is just the normal level fade, and the child never sees a
  number go down.
- New heart SVG(s) go in `assets/sprites/ui/`, drawn in the existing vector style, with a warm red
  that is readable on cream. Run `tools/import_svgs.sh` and add the sizes to
  `tests/test_sprites.gd`.

## Constraints

- Follow the three-layer boundary in CLAUDE.md. Mechanics don't change. Rounds, the level and
  hearts live in `WorldBase`, `GameRegistry` and `SaveManager`. `LevelHud` only draws what it is
  told.
- Keep the `_load_count` and `Transition.is_busy()` guards. Going home or replaying during the lose
  animation must not let a stale drop fire afterwards.
- Old saves keep working: a missing round count means 0, and the saved level is used as is.

## Non-goals

- Dropping or climbing across Easy and Hard, or picking the difficulty automatically.
- Hearts in shuffle, Memory or Drive.
- A record of skill per world beyond the saved level.
- Changing how shuffle works.

## Anti-goals

- The child seeing the level number go down.
- A drop that feels like a punishment: no shaking, red flashes or loud sounds.
- A drop without visible cause. A heart has to visibly go first.
- A round that can't end. Every round has to finish in 10 wins.

## Docs

- `DESIGN.md`, Progression System: updated with this spec (the badge, the difficulty, the hearts
  and the rounds).
- `docs/kids-math-game-context.md`: the builder updates `WorldBase`, `GameRegistry`, `SaveManager`
  and `LevelHud` there, rewrites the "after every win" flow notes, and moves "Adaptive difficulty"
  out of the open ideas.

## Left to the builder

- Exact heart placement, size and animation timing, checked in a phone-shaped screenshot
  (`--resolution 1688x780`).
- Save keys for the per-world round count, and whether worlds mode and shuffle share round code.
- Tests:
  - the round counts only wins, and the star screen comes on the 10th;
  - next difficulty is shown only when the 10th win was at the top level;
  - the level is capped at the top of the difficulty;
  - a heart is lost per failure, and the level drops after the second failure;
  - the floor;
  - hearts refill on load and replay;
  - no hearts in shuffle, Memory or Drive;
  - the level and round survive leaving and returning;
  - the menu's new-round button shows only for a world with an unfinished round, resets the round
    and keeps the level;
  - old saves load.

## Watch in playtesting

- Whether losing hearts upsets the child.
- Whether 10 wins is the right session length for a single world.
