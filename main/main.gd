## Entry scene. Starts a run and shows the bag screen. Screens ask to move
## on by emitting `navigate(screen_name)`; Main maps names to scenes, like a
## tiny router.
## Pass a fixed seed to replay a run: godot --path . -- --seed=1234
extends Control

const SCREENS: Dictionary[StringName, PackedScene] = {
	&"bag": preload("res://features/bag/bag_screen.tscn"),
	&"hole": preload("res://features/hole/hole_screen.tscn"),
	&"duel": preload("res://features/duel/duel_screen.tscn"),
	&"result": preload("res://features/results/results_screen.tscn"),
}

@onready var _host: ScreenHost = %ScreenHost


func _ready() -> void:
	Game.start_run(_seed_from_args())
	go_to(&"bag")


func go_to(screen_name: StringName) -> void:
	if screen_name == &"new_run":
		Game.start_run(randi())
		screen_name = &"bag"
	var screen: Control = _host.show_screen(SCREENS[screen_name], Game.run_state)
	if screen.has_signal(&"navigate"):
		screen.connect(&"navigate", go_to)


func _seed_from_args() -> int:
	for arg: String in OS.get_cmdline_user_args():
		if arg.begins_with("--seed="):
			return arg.trim_prefix("--seed=").to_int()
	return randi()
