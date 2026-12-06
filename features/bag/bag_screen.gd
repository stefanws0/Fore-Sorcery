## The bag screen: the grid, the tray of loose gear and a little help text.
## Like a controller with its template: it receives state through setup(),
## wires the views together and holds no game rules.
extends Control

signal navigate(screen_name: StringName)

var run_state: RunState

@onready var _grid: BagGrid = %BagGrid
@onready var _tray: GearTray = %GearTray
@onready var _seed_label: Label = %SeedLabel
@onready var _gold_label: Label = %GoldLabel
@onready var _status: Label = %StatusLabel
@onready var _clubs: Label = %ClubsLabel
@onready var _play: Button = %PlayButton


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state
	(get_node(^"%BagGrid") as BagGrid).setup(run_state.bag)
	(get_node(^"%GearTray") as GearTray).setup(run_state)


func _ready() -> void:
	_seed_label.text = "Seed %d" % run_state.run_seed
	_gold_label.text = "%d gold" % run_state.gold
	if run_state.rival != null:
		(get_node(^"%RivalBagView") as BagView).setup(run_state.rival_bag, run_state.rival.display_name + "'s bag", run_state.rival.color)
	run_state.bag.changed.connect(_on_bag_changed)
	_grid.message.connect(_show_message)
	_play.pressed.connect(func() -> void: navigate.emit(&"duel"))
	_refresh_clubs()


func _on_bag_changed() -> void:
	_grid.rebuild()
	_tray.rebuild()
	_show_message("")
	_refresh_clubs()


## Every packed piece with what it does and what it works with right now,
## so the effect of a move is visible straight away.
func _refresh_clubs() -> void:
	var bag: Bag = run_state.bag
	var lines: PackedStringArray = []
	var ordered: Array[GearInstance] = bag.pieces()
	ordered.sort_custom(Bag._grid_order)
	for g: GearInstance in ordered:
		var what: PackedStringArray = []
		if g.def.is_club() and not g.def.has_tag(&"putter"):
			what.append("%d-%d paces, %d%%" % [g.def.power_min, g.def.power_max, g.def.accuracy])
		for e: GearEffect in g.def.effects:
			if e != null and e.describe() != "":
				what.append(e.describe())
		var links: Array[GearInstance] = bag.effect_preview(g).boosted_targets()
		var with_text: String = ""
		if not links.is_empty():
			var names: PackedStringArray = []
			for l: GearInstance in links:
				names.append(l.def.display_name)
			with_text = "   [works with: %s]" % ", ".join(names)
		elif TriggerEffect.has_trigger(g.def) and _needs_neighbour(g):
			with_text = "   [touching nothing it works with]"
		lines.append("%s: %s%s" % [g.def.display_name, " ".join(what), with_text])
	if lines.is_empty():
		lines.append("Nothing packed. Only gear in the bag counts.")
	_clubs.text = "\n".join(lines)
	var hole: Hole = run_state.hole(run_state.hole_index)
	_play.text = "Tee off vs %s  ·  hole %d of %d  ·  stake %d" % [run_state.rival.display_name, run_state.hole_index + 1,
			run_state.holes_in_match(), run_state.stake()] if run_state.rival != null else "Play hole %d" % (run_state.hole_index + 1)
	if run_state.rival == null:
		_play.disabled = StatSheet.resolve(bag).long_clubs().is_empty()
		return
	(get_node(^"%HoleInfo") as Label).text = "Next hole: %s.   %s: %d gold.   %s %s" % [hole.describe(),
			run_state.rival.display_name, run_state.rival_gold, run_state.rival.display_name, run_state.rival.rule_text]
	_play.disabled = StatSheet.resolve(bag).long_clubs().is_empty()


func _needs_neighbour(g: GearInstance) -> bool:
	for e: GearEffect in g.def.effects:
		var t := e as TriggerEffect
		if t != null and t.listens_to == &"touching":
			return true
	return false


func _show_message(text: String) -> void:
	_status.text = text
