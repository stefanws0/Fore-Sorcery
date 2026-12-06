## Swaps the full-screen views (bag, hole, shop, results) inside Main.
## Each screen gets the run through setup(run_state) before it enters the
## tree, the Godot version of constructor injection.
class_name ScreenHost
extends Control

var current: Control


func show_screen(scene: PackedScene, run_state: RunState) -> Control:
	if current != null:
		current.queue_free()
	var screen: Control = scene.instantiate()
	if screen.has_method(&"setup"):
		screen.call(&"setup", run_state)
	add_child(screen)
	screen.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	current = screen
	return screen
