## A rival golfer as data: name, purse, a fixed bag and a bent rule.
class_name RivalDef
extends Resource

@export var id: StringName = &""
@export var display_name: String = ""
@export var starting_gold: int = 30
@export var color: Color = Color(0.6, 0.4, 0.8)
## The bent rule: &"flood" turns one fairway stretch into water each hole.
@export var rule: StringName = &""
@export_multiline var rule_text: String = ""
## Fixed bag: one entry per piece, "gear_id@x,y" or "gear_id@x,y/r" with r
## quarter turns, e.g. "core:crossbow@0,0".
@export var bag_layout: PackedStringArray = []


## Builds the rival's bag from bag_layout using `lookup` (id -> GearDef).
func build_bag(lookup: Callable, width: int = 5, height: int = 4) -> Bag:
	var bag := Bag.new(width, height)
	for entry: String in bag_layout:
		var id: String = entry.get_slice("@", 0)
		var place: String = entry.get_slice("@", 1)
		var rot: int = place.get_slice("/", 1).to_int() if place.contains("/") else 0
		var xy: String = place.get_slice("/", 0)
		var def: GearDef = lookup.call(StringName(id))
		if def == null:
			push_error("RivalDef %s: unknown gear %s" % [id, entry])
			continue
		var g := GearInstance.new(def)
		g.rotation = rot
		if not bag.place(g, Vector2i(xy.get_slice(",", 0).to_int(), xy.get_slice(",", 1).to_int())):
			push_error("RivalDef %s: %s does not fit" % [self.id, entry])
	return bag
