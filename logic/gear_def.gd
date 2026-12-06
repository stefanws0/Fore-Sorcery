## The read-only definition of one piece of gear, saved as a .tres file.
##
## Think of it as a Doctrine fixture that is never flushed: Godot loads a
## resource file once and hands the SAME object to everyone who loads it,
## so changing a GearDef at runtime would change it for every copy in the
## run. Per-run state (position, rotation, upgrades) lives in GearInstance.
class_name GearDef
extends Resource

enum Kind { CLUB, CHARM, BALL }

## Namespaced id such as &"core:whetstone". Saves and run logs store this id,
## never the resource itself.
@export var id: StringName = &""
@export var display_name: String = ""
@export var kind: Kind = Kind.CLUB
## Cells the piece covers, relative to its top-left cell at rotation 0.
@export var cells: Array[Vector2i] = [Vector2i.ZERO]
## Free-form tags that effects filter on, for example &"bladed" or &"club".
@export var tags: Array[StringName] = []
## Shot distance in paces. Charms leave these at 0.
@export var power_min: int = 0
@export var power_max: int = 0
## Chance in whole percent that a shot holds its line. Integers keep
## seeded results exact on every machine.
@export_range(0, 100) var accuracy: int = 100
@export var price: int = 5
@export var effects: Array[GearEffect] = []
## Grey-box colour used until real art arrives.
@export var color: Color = Color(0.6, 0.6, 0.6)


func has_tag(tag: StringName) -> bool:
	return tags.has(tag)


func is_club() -> bool:
	return kind == Kind.CLUB
