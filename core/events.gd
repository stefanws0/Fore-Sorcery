## Autoload "Events": a handful of run-level signals.
##
## This is the closest thing to Symfony's EventDispatcher. Keep it small:
## only events that several unrelated screens care about belong here.
## Anything local (a bag changed, a button was clicked) stays a signal on
## the object that owns it.
extends Node

@warning_ignore("unused_signal")
signal run_started(run_state: RunState)
@warning_ignore("unused_signal")
signal purse_changed(gold: int)
@warning_ignore("unused_signal")
signal hole_finished(hole_index: int)
