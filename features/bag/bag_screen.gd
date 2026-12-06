## The bag screen: the grid, the tray of loose gear and a little help text.
## Like a controller with its template: it receives state through setup(),
## wires the views together and holds no game rules.
extends Control

var run_state: RunState

@onready var _grid: BagGrid = %BagGrid
@onready var _tray: GearTray = %GearTray
@onready var _seed_label: Label = %SeedLabel
@onready var _gold_label: Label = %GoldLabel
@onready var _status: Label = %StatusLabel


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state
	(get_node(^"%BagGrid") as BagGrid).setup(run_state.bag)
	(get_node(^"%GearTray") as GearTray).setup(run_state)


func _ready() -> void:
	_seed_label.text = "Seed %d" % run_state.run_seed
	_gold_label.text = "%d gold" % run_state.gold
	run_state.bag.changed.connect(_on_bag_changed)
	_grid.message.connect(_show_message)


func _on_bag_changed() -> void:
	_grid.rebuild()
	_tray.rebuild()
	_show_message("")


func _show_message(text: String) -> void:
	_status.text = text
