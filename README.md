# Fore & Sorcery

A roguelike magic golf bag builder (working name). Pack fantasy gear into a golf
bag, where pieces boost what they touch, then bet on a round that plays itself
against a rule-bending rival.

This repository is the **stage 1 grey-box prototype**: plain shapes, no art,
built to answer two questions: *is packing the bag fun?* and *is the bet tense?*

- Prototype plan: https://claude.ai/artifact/FEECVc9v6PkYeBRxRvSW5F
- Architecture guide: https://claude.ai/artifact/WA72gegkdUCb1YxWqmTStK
- Concept sheet: https://claude.ai/artifact/DE9e4HxDS8uSZ5zStxEket

## Status

| Week | What | State |
| --- | --- | --- |
| 1 | Project, gear as data, bag grid with drag and drop, neighbour highlight, gdUnit4 tests | done |
| 2 | Hole, HoleSim with seeded shots, StatSheet, flat strip replay, golden seeds | done |
| 2b | Duel prototype: two balls race one hole vs the Bog Witch, gear triggers and chains, bags light up, purses drain | done |
| 3 | Match loop: purse, stakes, press, big shot, bog witch, run log | next |
| 4 | Shop, last five gear, 1,000-hole check, tuning, browser build | |

## Getting started (Windows)

1. Download **Godot 4.7.2** (the standard build, not .NET) from
   https://godotengine.org/download/archive/4.7.2-stable/ and unzip it anywhere,
   for example `C:\Godot\`. The zip contains two exes; the `_console.exe` one
   prints output to the terminal, which is the one to use for tests.
2. Start Godot, choose **Import**, and pick this folder's `project.godot`.
   The first open takes a moment while Godot builds its `.godot/` cache
   (think `var/cache/` in Symfony: generated, never committed).
3. Press **F5** (or the play button) to run. A fixed seed can be passed from the
   command line: `Godot_v4.7.2-stable_win64.exe --path . -- --seed=1234`.

**What you can do so far:** pack the bag (below), watch the "Clubs in the bag"
panel update as boosts change, then press **Play hole 1**. The golfer plays the
hole on a flat strip; **Replay** plays it again with the same dice (always the
same result for the same bag), **Back to bag** lets you repack and try again.
Moving the whetstone next to the greatsword adds 15 paces to every drive.

**Packing:** drag the five starting pieces from the tray into
the 5 by 4 bag and back out, right-click to rotate, and hover a piece to see
what it touches. Green outline: the hovered piece boosts it. Gold: it boosts the
hovered piece. Grey: touching, no effect. Overlapping or out-of-bounds drops are
refused (the cells turn red and the piece goes back).

## Running the tests

Tests use [gdUnit4](https://github.com/godot-gdunit-labs/gdUnit4) 6.2.3, which is
vendored in `addons/gdUnit4` (like a vendored package, so no install step).

```bat
set GODOT_BIN=C:\Godot\Godot_v4.7.2-stable_win64_console.exe
run_tests.cmd
```

```bash
GODOT_BIN=/path/to/godot ./run_tests.sh                               # everything
GODOT_BIN=/path/to/godot ./run_tests.sh -a res://tests/unit/bag_test.gd  # one file
```

Inside the editor there is also a **GdUnit** panel (bottom dock) with a run
button, the equivalent of running PHPUnit from your IDE. GitHub Actions runs the
same suite on every push and pull request (`.github/workflows/tests.yml`).

## Scripted playtests

`tests/playtest/` holds playtests that drive the real game with a simulated
mouse and save screenshots (not part of the unit suite). Each week has one:

```bat
Godot_v4.7.2-stable_win64_console.exe --path . -s res://tests/playtest/duel_playtest.gd -- --seed=1234 --out=C:\temp\playtest
```

A window opens and you can watch it play. On Linux, run the same command under
`xvfb-run -a -s "-screen 0 1280x720x24"` with `--rendering-driver opengl3`.

## The duel (Bazaar-feel prototype)

Press **Tee off** and both balls race the same hole. Whoever is farther from
the cup plays next. Every stroke costs 1 gold into the pot; the winner takes
the pot plus the stake (5, 8, 12), a halved hole splits the pot. Lose all
your gold and the run is over.

Gear can **fire** during play (`logic/effects/trigger_effect.gd`). A trigger
is "when X happens, do Y" set in the `.tres`, like a Symfony event listener
whose event and arguments live in YAML:

- `trigger`: swing, miss, crit, water, holed, hole_start, stroke,
  neighbour_fired, rival_miss
- `listens_to`: self, touching, any
- `action`: carry, crit, sharpen, save, gold, steal, boost_next

`neighbour_fired` is what makes chains: whetstone sharpens the greatsword,
the ember rune next to the whetstone hears it fire and boosts the next shot,
the crit wakes the gambler's coin. `TriggerEngine` caps chains at
`MAX_CHAIN` hops so two pieces can never loop forever. The sim still only
returns events; `features/duel/duel_screen.gd` replays them, flashing the
piece that fired and moving the purse bars.

Rivals are data too (`content/core/rivals/bog_witch.tres`): a purse, a bag
written as `"gear_id@x,y/rotation"` lines, and a bent rule (`flood` turns a
fairway stretch into water each hole). Playtest: `duel_playtest.gd`.

## How a hole is played (week 2 rules)

All numbers live in `content/core/hole_rules.tres`.

1. The golfer picks the club that should leave the ball closest to the cup, skipping
   clubs that would likely land in water (laying up instead) and never repeating
   a club that just splashed from the same spot.
2. Distance is a roll between the club's min and max, minus 25% out of the rough
   (unless the club ignores rough), plus wind (unless it ignores wind).
   Soft-swing clubs (tag `soft_swing`: the mace, the dagger) ease off near the
   cup instead of flying past. Power clubs like the greatsword always swing full
   and can fly the green, so the golfer only takes them when their average shot
   ends closest to the cup.
3. An accuracy roll decides whether the ball holds its line; a miss drifts into
   the rough beside it.
4. Water: one penalty stroke and the ball is played again from the same spot.
5. On the green the putter holes out at its accuracy; a miss leaves a tap-in.

`StatSheet` works out each club's final numbers first: base stats, then flat
bonuses (grid order, top-left first), then percent bonuses, then flags. Every
bonus remembers its source, which is what the "(+15 Whetstone)" text shows.
`HoleSim` returns a list of `ShotEvent`s; the strip only replays that list.

**Golden replays** (`tests/unit/golden_replay_test.gd`) record five seeds with a
fixed test bag. If a rule change alters any of them the test fails and prints the
difference. When the change is intended, regenerate and review the diff in git:
`UPDATE_GOLDEN=1 ./run_tests.sh -a res://tests/unit/golden_replay_test.gd`
(the snapshot-testing pattern, like `--update-snapshots` in PHP snapshot libraries).

## How the project is laid out, in Symfony terms

```
addons/gdUnit4/   test framework (vendor/)
core/             the three autoloads + RunState
logic/            the rules. NO nodes allowed here (like src/Service, src/Domain)
content/core/     data: one .tres per gear piece, run_config.tres (fixtures / config)
features/         screens and widgets (controllers + Twig templates)
main/             Main scene and ScreenHost (the kernel / front controller)
tests/unit/       gdUnit4 tests (tests/)
```

| Symfony idea | Here |
| --- | --- |
| Entity / fixture | `GearDef`, a `Resource` saved as a `.tres` file per gear piece, edited in the Inspector |
| `config/services.yaml` parameters | `content/core/run_config.tres` (bag size, starting gold, starting gear) and `hole_rules.tres` (every hole and shot number) |
| Router | `Main.go_to(&"hole")`: screens emit `navigate(name)`, Main swaps the screen |
| Service with injected dependencies | `Bag`, `StatSheet`, `HoleSim`, `RngStreams` in `logic/`: plain classes, no scene, given what they need (bag, rules, random generator) from outside |
| Controller + Twig template | A scene (`.tscn`) plus its script: shows state, forwards clicks to a service, holds no rules |
| Constructor injection | Every screen gets `setup(run_state)` before it enters the tree |
| EventDispatcher | `Events` autoload for a few run-wide signals; local signals (`Bag.changed`) for everything else |
| Doctrine repository over fixtures | `ContentDB` autoload: every definition by id, loaded once at start-up |
| PHPUnit | gdUnit4, run with `run_tests.cmd` / `run_tests.sh` |
| `declare(strict_types=1)` | Project setting: a variable, parameter or return without a type is a **compile error** |

### Why each choice

- **Rules never touch nodes.** Everything in `logic/` extends `RefCounted` or
  `Resource`, never `Node`. That is what lets the rules be unit-tested without a
  window, and what lets the flat grey-box screens be thrown away for isometric
  art in stage 2 without touching a rule.
- **Three parts per piece of gear.**
  - `GearDef` (`logic/gear_def.gd`) is the read-only definition. Godot loads a
    resource file **once and shares that one object** with everyone who loads
    it, so it must never be changed at runtime, or every copy changes with it.
  - `GearEffect` (`logic/gear_effect.gd`) is one ability, stored as a
    sub-resource inside the gear file. The whetstone and the horseshoe are the
    same `NeighbourStatBonus` script with different settings, like two service
    definitions sharing one class with different arguments.
  - `GearInstance` (`logic/gear_instance.gd`) is the runtime object for one run:
    position, rotation and upgrade level, pointing at its shared `GearDef`.
- **Ids, not paths.** Every gear has a namespaced id like `core:whetstone`.
  Saves and logs will store ids, so files can move and mods can add a
  `content/<pack>/` folder later.
- **Seeded random streams.** `RngStreams` derives one generator per concern
  (layout, shots, shop, rival) from a single run seed. Rerolling the shop can
  never change the next hole, and the same seed always replays the same run.
  Systems receive the stream they need instead of calling a global `randi()`.
- **Sorted content.** `ContentDB` lists files with
  `ResourceLoader.list_directory()` (which still works after export) and sorts by
  id, because the listing order differs per OS and seeded draws must not.
- **Only three autoloads** (`ContentDB`, `Events`, `Game`). Autoloads are global
  singletons; keeping them few keeps screens testable, the same reason you avoid
  static service locators in Symfony.
- **Compatibility renderer**, because it is the one that can export a browser
  build for playtesters in week 4.

## Adding a piece of gear

1. In the FileSystem dock, right-click `content/core/gear/` > **Create New** >
   **Resource...** > `GearDef`.
2. Fill in the Inspector: `id` (`core:something`), name, kind, `cells`
   (the shape, starting at `(0, 0)`), tags, numbers. For a neighbour bonus, add an
   element to `effects` and pick **New NeighbourStatBonus**.
3. Run the tests. `tests/unit/content_test.gd` checks every gear file for a
   unique `pack:name` id, a connected shape that starts at `(0, 0)` and can fit
   the bag, sane numbers and no empty effect slots.

## Conventions

- Typed GDScript everywhere (`var x: int`, `func f(a: Bag) -> bool`). Missing
  types fail to compile.
- Tabs for indentation in `.gd` files (Godot's default).
- Numbers that may need tuning belong in a `.tres` file, not in code.
- Commit `.uid` files and `.import` files; never commit `.godot/`.
