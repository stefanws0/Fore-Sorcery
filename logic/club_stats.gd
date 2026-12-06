## The final numbers for one club after the bag's effects are applied, plus
## a record of who added what (for tooltips and boost flashes).
class_name ClubStats
extends RefCounted

var gear: GearInstance
var power_min: int = 0
var power_max: int = 0
var accuracy: int = 0
var risky_bonus: int = 0
## Flags such as &"ignore_wind", &"ignore_rough", &"over_water".
var flags: Dictionary[StringName, bool] = {}
## Each entry: { "source": String (display name), "stat": StringName, "amount": int }
var contributions: Array[Dictionary] = []


func _init(p_gear: GearInstance = null) -> void:
	gear = p_gear
	if gear != null:
		power_min = gear.def.power_min
		power_max = gear.def.power_max
		accuracy = gear.def.accuracy


func has_flag(flag: StringName) -> bool:
	return flags.get(flag, false)


## Soft-swing clubs ease off when a full swing would fly past the cup.
## Power clubs (the greatsword) always swing full.
func can_ease() -> bool:
	return has_flag(&"soft_swing")


func is_putter() -> bool:
	return gear.def.has_tag(&"putter")


func average_power() -> int:
	return (power_min + power_max) / 2


func display_name() -> String:
	return gear.def.display_name


## e.g. "Greatsword driver: 215-255 paces (+15 Whetstone), 60%"
func describe() -> String:
	var power_bits: PackedStringArray = []
	var acc_bits: PackedStringArray = []
	var flag_bits: PackedStringArray = []
	for c: Dictionary in contributions:
		var stat: StringName = c["stat"]
		var amount: int = c["amount"]
		var src: String = c["source"]
		match stat:
			&"power":
				power_bits.append("%+d %s" % [amount, src])
			&"power_percent":
				power_bits.append("%+d%% %s" % [amount, src])
			&"accuracy":
				acc_bits.append("%+d %s" % [amount, src])
			_:
				flag_bits.append("%s (%s)" % [String(stat).replace("_", " "), src])
	var text: String = "%s: " % display_name()
	if is_putter():
		text += "holes out %d%%" % accuracy
	else:
		text += "%d-%d paces" % [power_min, power_max]
	if not power_bits.is_empty():
		text += " (" + ", ".join(power_bits) + ")"
	if not is_putter():
		text += ", %d%% on line" % accuracy
	if not acc_bits.is_empty():
		text += " (" + ", ".join(acc_bits) + ")"
	for f: StringName in flags:
		if flags[f] and not _flag_from_contribution(f):
			flag_bits.append(String(f).replace("_", " "))
	if not flag_bits.is_empty():
		text += "; " + ", ".join(flag_bits)
	return text


func _flag_from_contribution(flag: StringName) -> bool:
	for c: Dictionary in contributions:
		if c["stat"] == flag:
			return true
	return false
