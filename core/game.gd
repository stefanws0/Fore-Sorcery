## Autoload "Game": holds the current RunState and starts new runs.
extends Node

var run_state: RunState


func start_run(run_seed: int) -> RunState:
	var config: RunConfig = ContentDB.run_config
	run_state = RunState.new(run_seed, config, ContentDB.hole_rules)
	for id: StringName in config.starting_gear:
		var def: GearDef = ContentDB.gear(id)
		if def != null:
			run_state.add_gear(def)
	var rival_def: RivalDef = ContentDB.rival(config.rival_id)
	if rival_def != null:
		run_state.set_rival(rival_def, ContentDB.gear)
	Events.run_started.emit(run_state)
	return run_state
