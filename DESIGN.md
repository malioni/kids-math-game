# Kids Math Game — Design Document

## Vision

A tablet game for children aged 4–7 where mathematical concepts are the physics of the world — not a quiz bolted onto a game. The child never sees a math problem; they live in a world where quantity, pattern, and logic have natural consequences.

## Target Audience

- **Primary player:** Children aged 4–7 (core mechanic complexity scales with age)
- **Co-op mode:** Parent and child playing together (optional, not required)
- **Platform:** Tablet-first (Android and iOS), landscape orientation

## Core Design Philosophy

**Math as world physics, not a gating mechanic.**

- Quantity has consequence: planks that don't add up to the bridge's length make it collapse
- No quiz popups — mathematical concepts emerge through play, not testing
- Short sessions: 5–10 minutes per sitting
- Immediate visual and audio feedback for all interactions
- No reading required — icons, animation, and sound carry all meaning
- The child never sees difficulty named — a grown-up picks Easy or Hard with icon buttons on the main menu

## Skill Areas

| Skill | Description |
|-------|-------------|
| Number sense & counting | One-to-one correspondence, cardinality |
| Quantity comparison | More, less, equal |
| Addition & subtraction | Combining and removing groups |
| Multiplication (equal groups) | Counting in equal groups, groups × group size |
| Pattern recognition | Repeating sequences, odd-one-out |
| Spatial reasoning | Shapes, positions, rotations, sequences |
| Memory & attention | Remembering where things are, matching what looks the same |

## Mechanic Library

Reusable building blocks that any world can compose. Each mechanic is a self-contained Godot scene that emits signals (`correct`, `incorrect`). Worlds listen to signals — they do not modify mechanic internals.

| Mechanic | Primary Skill | Example |
|----------|--------------|---------|
| `PlacementMechanic` | Addition, number composition | Lay numbered planks end to end until they add up to the bridge length |
| `CountingMechanic` | Cardinality | Tap to count a group of objects |
| `SortingMechanic` | Comparison | Order objects by size or quantity |
| `MatchingMechanic` | Equivalence | Match two groups of equal size |
| `BalanceMechanic` | Addition/subtraction | Balance a scale with groups of items |
| `BalloonPopMechanic` | Subtraction | Pop numbered balloons until their total lift equals the basket's weight |
| `MarketMechanic` | Multiplication | Fill the fox's order with equal-sized bags from crates that never run out |
| `SharingMechanic` | Division | Fill the fox's plate so the baskets can share the same amount with every friend |
| `MemoryMechanic` | Memory & attention | Turn over two cards at a time to find every pair of animals |
| `DriveMechanic` | Spatial reasoning | Build a program of driving commands, then watch the car follow it to its garage |

## World Plan

### World 1: The Forest Bridge (v0.1 target)

A small creature needs to cross a river to get home before dark. A gap blocks the path, and a sign shows how long it is. The child picks numbered planks, each drawn to scale, that add up to exactly that length.

- **Teaches:** Addition, number composition (which numbers make a total)
- **Mechanic:** `PlacementMechanic`
- **Levels:** 20 levels, bridge length rising from under 5 to about 30 at level 10 and about 50 at level 20; each puzzle is generated from per-level ranges, so replays differ
- **Win condition:** Creature reaches home; warm celebratory animation
- **Fail state:** Bridge collapses, planks float away — gentle retry prompt, no penalty

### World 2: Sky Balloons

The fox floats in a basket under a bunch of numbered balloons (bigger number = bigger balloon). A
sandbag on the basket shows its weight; a badge where the strings meet shows the balloons' total
lift. The lift starts higher than the weight, so the basket keeps rising (clouds stream past,
faster the more extra lift there is). The child pops balloons to bring the lift down to exactly the
weight. Both numbers are on screen, so the child works out total − weight and pops that much.

- **Teaches:** Subtraction (taking away the difference), number composition
- **Mechanic:** `BalloonPopMechanic`
- **Levels:** 20 levels, total lift under 10 at level 1 rising to about 35 at level 10 and about 70 at level 20; puzzles generated from per-level ranges
- **Win condition:** Lift equals weight — the basket levels out, the fox celebrates
- **Fail state:** Lift below weight — the basket falls; gentle retry with the same balloons, no penalty

### World 3: The Market

The fox shops at a market stall and holds up an order slip: an amount and a picture of each item
it wants (e.g. 12 tomatoes). Each ordered item has a crate of equal-sized bags, each bag showing how
many it holds (e.g. 4 tomatoes). The child drags or taps bags onto the table, one row per item, and presses
Go. The number of items on the table is never shown — the child works out bags × bag size.

- **Teaches:** Multiplication as equal groups (and finding the missing factor)
- **Mechanic:** `MarketMechanic`
- **Bag sizes:** tomatoes 2–4, potatoes 5–7, carrots 8–10 (no bags of 1, so it is never just counting); the answer takes 2–10 bags, so the biggest order is 10 × 10
- **Levels:** 20 levels. Levels 1–5 order tomatoes; 6–10 add potatoes; 11–20 add carrots. Bag counts start low again each time a new item joins, then rise to 10 by level 20; puzzles generated from per-level ranges
- **Win condition:** Every item on the slip matched exactly — the fox cheers
- **Fail state:** Any item short or over — the fox throws a tomato at the table; gentle retry with the same order, no penalty

### World 4: The Picnic

The fox has a picnic with friends, each at their own plate. Each fruit has a basket showing only
how many it holds (e.g. 12 strawberries). The child drags or taps fruit onto the fox's plate, one
row per fruit, and presses Go. The baskets then deal the fox's amount to every friend in turn. The
fox's amount is never shown — the child works out total ÷ plates.

- **Teaches:** Division as fair sharing
- **Mechanic:** `SharingMechanic`
- **Plates and shares:** 2–5 plates (the fox's included); every plate should get 2–10 of each fruit, so the biggest basket is 50
- **Levels:** 20 levels. Levels 1–5 share strawberries; 6–10 add apples; 11–20 add bananas. Plates and shares start low again each time a new fruit joins, then rise to 5 plates of up to 10 by level 20; puzzles generated from per-level ranges
- **Win condition:** Every plate gets the same of every fruit and the baskets are empty — everyone cheers
- **Fail state:** Too much and the last friends come up short (they look sad); too little and fruit is left in the basket. The fox is sad; gentle retry with the same baskets, no penalty

### World 5: Memory Meadow

Animal cards lie face down in a grid in a meadow clearing, the fox beside them. The child turns
over two at a time: a matching pair pops off the board and the fox hops; a mismatch shows both
faces for a moment, then turns back over. The fox's card is always one of the pairs; the others
are picked at random from 11 animals (rabbit, bear, owl, frog, hedgehog, mouse, duck, pig, cat,
deer, squirrel), so replays differ.

- **Teaches:** Visual memory and attention (the first world that isn't arithmetic)
- **Mechanic:** `MemoryMechanic`
- **Levels:** 20 levels, from 2 pairs (4 cards) at level 1 to 6 pairs at level 10, then 6 pairs again at level 11 rising to 10 pairs (a 5×4 grid) at level 20. Easy levels start with a short peek (every card face up for 1–2 s); hard levels start face down
- **Win condition:** Every pair found — the fox celebrates
- **Fail state:** None. There is no limit on turns, so a mismatch just turns back over

### World 6: Country Drive

The fox's car, seen from above, stands on the left of a grassy field and its garage is on the right.
Trees, rocks, bushes and ponds block the way. The child builds the whole program first, a row of
command tiles, then presses Go. The car follows the program square by square and the tile it is
running lights up. The program stays on screen, so it can be fixed and run again.

- **Teaches:** Spatial reasoning and sequencing: planning a route, left and right, counting squares
- **Mechanic:** `DriveMechanic`
- **Levels:** 20 levels, generated from per-level ranges. Easy (1–10) uses screen arrows (up, down, left, right), on fields from 4×3 to 7×5, with up to 3 direction changes. Hard (11–20) uses forward and turn left or right, relative to the car, on fields from 4×3 to 7×5, with up to 3 turns
- **Win condition:** The program's last move ends exactly on the garage. The car honks, toots and celebrates
- **Fail state:** The car bumps into an obstacle or the edge of the field, or the program ends somewhere else. The car bumps (dizzy) or stops and looks sad; gentle retry that keeps the program and marks the tile where it went wrong

### Planned Future Worlds

| World | Theme | Skill focus |
|-------|-------|-------------|
| World 7: The Garden | Plant seeds in rows | Addition, grouping |
| World 8: The Kitchen | Combine ingredients by quantity | Addition and subtraction |

## Progression System

- No stars, scores, or difficulty labels visible to the child. The one exception is hearts: they show how many tries are left at a level
- Narrative completion is the only visible reward (creature reaches home)
- **Main menu:** the only place to choose what to play. The game opens on a start screen with no text apart from level numbers: a swipeable strip of world cards with a Shuffle card last (one card centred, its neighbours smaller at the sides; swipe or use the arrows), a level wheel under it, a big Play button, the fox, Easy/Hard buttons in the top-left corner and sound toggles in the top-right. The strip opens on the last world played, or on the Shuffle card while shuffling. With a world centred, the level wheel shows the current difficulty's levels and opens on that world's saved level; Play, or tapping the centred world or level card, opens that world at that level (leaving shuffle). Tapping a side card slides it to the centre first. With the Shuffle card centred, the wheel gives way to the shuffle setup and Play starts or continues a shuffle. Every registered world gets a card automatically, so the menu scales as worlds are added. A home button in the pause panel and on the star screen returns to the menu
- **Transitions:** every level change, world switch and menu ↔ world change fades through a dark cover in about 0.3 s; taps are ignored while the screen is covered. Levels inside a world change without reloading the scene
- A badge (world icon + place in the round, e.g. 4/10) sits in the top-left corner; tapping it opens a small pause panel: home, replay this level (a fresh puzzle), background sound and effects toggles, and close. Worlds and levels are chosen only on the main menu
- **Rounds:** playing a world is a round of 10 wins. Each win moves the level up one, but never past the top of the difficulty, so a child who reaches level 10 keeps getting fresh level 10 puzzles until the round is done. After the 10th win a star screen offers a new round (at the world's current level), home and, only when that 10th win was at the top level of the difficulty and a harder one exists, a button (that difficulty's icon with its first level number) that switches the game to it and starts this world at its first level. The round count is saved per world, so leaving mid-round continues it later; while a world with an unfinished round is centred on the menu, a new-round button beside the level wheel sets it back to 0 (the level stays). The level itself is saved per world and difficulty and shown only on the menu's level wheel, for the grown-up
- **Difficulty:** every world's levels split into Easy (1–10) and Hard (11–20) (`data/levels/difficulty.json`). A grown-up picks it with two icon buttons on the main menu (a hill and a mountain), or moves on to the next one from the star screen; it applies to every world, and progress is kept separately per difficulty. The child-facing badge never names it, and the level never moves between difficulties on its own
- **Shuffle:** a shuffle round is 10 levels, however many worlds there are. Play on the menu's Shuffle card starts a round or continues an unfinished one. After every win shuffle moves to another world switched on for shuffle (never the same world twice in a row), always that world's next level of the current difficulty. Shuffle keeps its own place in each world between rounds, so every round carries on where each world stopped; a world past its last level of the difficulty goes back to its first. The badge shows the place in the round (e.g. 3/10); after the 10th win the star screen shows and restart starts a new round. The round count is kept when the player leaves shuffle or changes difficulty. With the Shuffle card centred, the menu shows a toggle per world (dimmed when off; at least two always stay on, and the choice is saved; worlds added later start on) and, during an unfinished round, a new-round button. Playing a world from the menu leaves shuffle
- **Sound:** every world has a quiet background loop and the menu has its own; right and wrong answers, placing and removing pieces, the star screen and taps all make a sound. A grown-up can turn background sound and effects off separately with two icons on the main menu or in the pause panel
- **Parent view:** Session summaries accessible via a separate parent-only screen (PIN-gated)
- **Hearts:** every level starts with 2 hearts, shown next to the level badge. A failure costs a heart, and retry keeps the same puzzle. When the last heart goes, it breaks, and retry moves the level down one (and saves it) with a fresh puzzle and full hearts; the round count doesn't change. Winning moves back up as usual. A level never drops below the first level of the current difficulty: at that floor, retry gives a fresh puzzle at the same level. Hearts refill on every puzzle load. There are no hearts in shuffle, Memory Meadow (it has no failures) or Country Drive (a play area where a program is fixed over several runs); there a failure just retries the same puzzle. Spec: `docs/superpowers/specs/2026-11-23-hearts-design.md`
- **Possible later, after more playtesting:** track per-skill mastery and adapt difficulty further, e.g. a heart count per world, or a shuffle that leans toward the child's weaker skills

## Art Direction

- 2D, hand-drawn style (AI-assisted asset generation acceptable)
- Warm, earthy color palette — greens, browns, soft yellows
- Minimal on-screen text; visual cues and animation carry meaning
- Main character: a small expressive animal (fox, rabbit, or similar — TBD)
- Audio: gentle ambient nature sounds; soft celebratory sound on correct actions

## Technical Stack

| Component | Choice |
|-----------|--------|
| Engine | Godot 4 (Mobile renderer) |
| Language | GDScript |
| Testing | GUT (Godot Unit Testing) |
| Level data | JSON files in `data/levels/` |
| Target platforms | Android, iOS |
| Viewport | 1280×720 landscape |

## Out of Scope

- Multiplayer or network features
- Image uploads or camera access
- In-app purchases or ads
- Accounts or cloud save (local save only for now)
- 3D scenes
