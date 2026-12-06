## Gives every touching club that carries `required_tag` a flat bonus to one
## stat. The whetstone, horseshoe, wind banner and gambler's coin are all
## this one script with different settings in their .tres files.
class_name NeighbourStatBonus
extends GearEffect

## Only neighbours with this tag are boosted. &"club" means any club.
@export var required_tag: StringName = &"club"
## Which stat to raise: &"power", &"accuracy", &"ignore_wind", &"risky_odds".
@export var stat: StringName = &"power"
@export var amount: int = 0
## Player-facing text, e.g. "Bladed clubs touching it gain 15 paces".
@export_multiline var description: String = ""


func apply(ctx: EffectContext) -> void:
	for n: GearInstance in ctx.neighbours:
		if n.def.is_club() and n.def.has_tag(required_tag):
			ctx.add_bonus(n, stat, amount)


func describe() -> String:
	return description
