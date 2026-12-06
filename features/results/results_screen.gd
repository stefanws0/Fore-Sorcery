## End of the match: who walked away richer.
extends Control

signal navigate(screen_name: StringName)

var run_state: RunState


func setup(p_run_state: RunState) -> void:
	run_state = p_run_state


func _ready() -> void:
	var won: bool = run_state.gold > run_state.config.starting_gold and run_state.gold > 0
	(%Headline as Label).text = "You walk away richer!" if won else ("You're broke." if run_state.gold <= 0 else "The witch takes the day.")
	var lines: PackedStringArray = []
	for i: int in range(run_state.hole_results.size()):
		lines.append("Hole %d: %s" % [i + 1, String(run_state.hole_results[i])])
	lines.append("")
	lines.append("Your purse: %d gold (started with %d)" % [run_state.gold, run_state.config.starting_gold])
	lines.append("%s: %d gold" % [run_state.rival.display_name, run_state.rival_gold])
	(%Details as Label).text = "\n".join(lines)
	(%AgainButton as Button).pressed.connect(func() -> void: navigate.emit(&"new_run"))
