# GDScript Conventions

## Indentation & Syntax

- **Tabs** for indentation in GDScript files
- **`value1 if condition else value2`** as ternary expression
- *.tscn (scene) files cannot contain comments
- **snake_case** for file names

## Naming & Structure

- **`class_name`** for all reusable scripts (Card, Player, Deck, Main, Animator, Memory, etc.)
- **`_on_*`** naming for signal handler methods
- **`@onready var`** for node references resolved at `_ready()` time

## Communication

- **Signals** for cross-scene communication — never direct node references between scenes
- Signals pass actual data (cards, ranks), not indices

## Timed Sequences

- **`await Animator.flip/move_card/delay`** for all timed sequences
- **Never** use `yield` or `await get_tree().create_timer` directly

