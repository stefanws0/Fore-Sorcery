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
| 2 | Hole, HoleSim with seeded shots, StatSheet, flat strip replay | next |
| 3 | Match loop: purse, stakes, press, big shot, bog witch, run log | |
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

**What you can do in week 1:** drag the five starting pieces from the tray into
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
| `config/services.yaml` parameters | `content/core/run_config.tres` (bag size, starting gold, starting gear) |
| Service with injected dependencies | `Bag`, `RngStreams`, `ContentLint` in `logic/`: plain classes, no scene, given what they need from outside |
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
