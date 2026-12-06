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
	run_state.bag.changed.connect(_on_bag_changed)
	_grid.message.connect(_show_message)
	_play.pressed.connect(func() -> void: navigate.emit(&"hole"))
	_refresh_clubs()


func _on_bag_changed() -> void:
	_grid.rebuild()
	_tray.rebuild()
	_show_message("")
	_refresh_clubs()


## The final club numbers after every boost, so the effect of a move is
## visible straight away.
func _refresh_clubs() -> void:
	var sheet: StatSheet = StatSheet.resolve(run_state.bag)
	var lines: PackedStringArray = []
	for c: ClubStats in sheet.clubs:
		lines.append(c.describe())
	if lines.is_empty():
		lines.append("No clubs packed. Only gear in the bag counts.")
	elif sheet.putter() == null:
		lines.append("No putter packed: putts hole out at half a club's accuracy.")
	_clubs.text = "\n".join(lines)
	_play.text = "Play hole %d  (%s)" % [run_state.hole_index + 1, run_state.hole(run_state.hole_index).describe()]
	_play.disabled = sheet.long_clubs().is_empty()


func _show_message(text: String) -> void:
	_status.text = text
