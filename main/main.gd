## Entry scene. Starts a run and shows the bag screen.
## Pass a fixed seed to replay a run: godot --path . -- --seed=1234
extends Control

const BAG_SCREEN: PackedScene = preload("res://features/bag/bag_screen.tscn")

@onready var _host: ScreenHost = %ScreenHost


func _ready() -> void:
	var run_state: RunState = Game.start_run(_seed_from_args())
	_host.show_screen(BAG_SCREEN, run_state)


func _seed_from_args() -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return arg.trim_prefix("--seed=").to_int()
	return randi()
