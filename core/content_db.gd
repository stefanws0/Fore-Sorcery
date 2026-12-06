## Autoload "ContentDB": every content definition by id, read once at start-up.
##
## Comparable to a read-only Doctrine repository over fixtures. Other code
## asks for gear by id (`ContentDB.gear(&"core:whetstone")`) and never loads
## .tres paths itself.
extends Node

const GEAR_DIR := "res://content/core/gear"
const RUN_CONFIG_PATH := "res://content/core/run_config.tres"
const HOLE_RULES_PATH := "res://content/core/hole_rules.tres"
const RIVAL_DIR := "res://content/core/rivals"

var run_config: RunConfig
var hole_rules: HoleRules
var _gear: Dictionary[StringName, GearDef] = {}
var _gear_ids: Array[StringName] = []
var _rivals: Dictionary[StringName, RivalDef] = {}


func _ready() -> void:
	reload()


func reload() -> void:
	run_config = load(RUN_CONFIG_PATH) as RunConfig
	hole_rules = load(HOLE_RULES_PATH) as HoleRules
	_gear.clear()
	_gear_ids.clear()
	for def: GearDef in ContentLoader.load_gear(GEAR_DIR):
		if _gear.has(def.id):
			push_error("ContentDB: duplicate gear id %s" % def.id)
			continue
		_gear[def.id] = def
		_gear_ids.append(def.id)
	_rivals.clear()
	for file: String in ResourceLoader.list_directory(RIVAL_DIR):
		if file.ends_with(".tres") or file.ends_with(".res"):
			var r := load(RIVAL_DIR + "/" + file) as RivalDef
			if r != null:
				_rivals[r.id] = r


func gear(id: StringName) -> GearDef:
	if not _gear.has(id):
		push_error("ContentDB: unknown gear id %s" % id)
		return null
	return _gear[id]


## All gear ids, sorted. Seeded draws must use this order.
func gear_ids() -> Array[StringName]:
	return _gear_ids.duplicate()


func rival(id: StringName) -> RivalDef:
	if not _rivals.has(id):
		push_error("ContentDB: unknown rival %s" % id)
		return null
	return _rivals[id]
