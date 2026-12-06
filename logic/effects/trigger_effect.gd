## A gear ability that FIRES during play: "when X happens, do Y".
## One script covers every piece; each .tres sets the trigger, who it listens
## to, and the action. Think of it as an event subscriber configured in data
## (like a Symfony event listener whose event and arguments live in YAML).
class_name TriggerEffect
extends GearEffect

## When it fires:
##   &"swing"           a club is swung
##   &"miss"            a shot goes off line
##   &"crit"            a club crits
##   &"water"           a ball goes in the water
##   &"holed"           a putt drops (see min_distance)
##   &"hole_start"      the hole begins
##   &"stroke"          every `every_n` strokes of this golfer
##   &"neighbour_fired" a touching piece just fired (this is how chains work)
##   &"rival_miss"      the other golfer misses
@export var trigger: StringName = &"swing"
## Whose event counts: &"self" (this piece), &"touching" (a piece touching
## this one), &"any" (anything in this bag).
@export var listens_to: StringName = &"touching"
## For &"touching": the other piece must carry this tag. Empty = any.
@export var required_tag: StringName = &""
@export_range(0, 100) var chance: int = 100
@export var once_per_hole: bool = false
@export var every_n: int = 0
## For &"holed": only putts from at least this far.
@export var min_distance: int = 0
## What it does:
##   &"carry"      +amount paces on this shot
##   &"crit"       +amount paces on this shot and counts as a crit
##   &"sharpen"    the club gets +amount paces for the rest of the hole (stacks)
##   &"save"       the missed shot holds its line after all
##   &"gold"       +amount gold
##   &"steal"      take amount gold from the other golfer
##   &"boost_next" +amount paces on this golfer's next shot
@export var action: StringName = &"carry"
@export var amount: int = 0
@export_multiline var description: String = ""


func describe() -> String:
	return description


## For the bag screen: which touching pieces this trigger works with.
func apply(ctx: EffectContext) -> void:
	if listens_to != &"touching":
		return
	for n: GearInstance in ctx.neighbours:
		if _relates_to(n):
			ctx.add_link(n)


func _relates_to(n: GearInstance) -> bool:
	match trigger:
		&"neighbour_fired":
			return TriggerEffect.has_trigger(n.def)
		&"crit":
			for e: GearEffect in n.def.effects:
				var t := e as TriggerEffect
				if t != null and t.action == &"crit":
					return true
			return false
		_:
			return n.def.is_club() and (required_tag == &"" or n.def.has_tag(required_tag))


static func has_trigger(def: GearDef) -> bool:
	for e: GearEffect in def.effects:
		if e is TriggerEffect:
			return true
	return false
