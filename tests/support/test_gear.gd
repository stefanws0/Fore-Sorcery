## Small factory for gear used by tests, so tests do not depend on how the
## real content is tuned. Like a Symfony test fixture builder.
class_name TestGear
extends RefCounted


static func club(id: StringName, cells: Array[Vector2i], tags: Array[StringName] = [&"club"]) -> GearDef:
	var d := GearDef.new()
	d.id = id
	d.display_name = String(id)
	d.kind = GearDef.Kind.CLUB
	d.cells = cells
	d.tags = tags
	d.power_min = 10
	d.power_max = 20
	return d


static func charm(id: StringName, effect: GearEffect = null) -> GearDef:
	var d := GearDef.new()
	d.id = id
	d.display_name = String(id)
	d.kind = GearDef.Kind.CHARM
	d.cells = [Vector2i.ZERO]
	d.tags = [&"charm"]
	if effect != null:
		d.effects = [effect]
	return d


static func bonus(tag: StringName, stat: StringName, amount: int) -> NeighbourStatBonus:
	var e := NeighbourStatBonus.new()
	e.required_tag = tag
	e.stat = stat
	e.amount = amount
	return e


static func vertical(length: int) -> Array[Vector2i]:
	var cells: Array[Vector2i] = []
	for y: int in range(length):
		cells.append(Vector2i(0, y))
	return cells
