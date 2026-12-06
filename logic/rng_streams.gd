## One random generator per concern, all derived from a single run seed.
##
## Because each concern draws from its own stream, rerolling the shop can
## never change the next hole's layout, and the same run seed always replays
## the same run. Systems receive the stream they need from outside, like an
## injected service dependency, so tests can hand them a fixed seed.
class_name RngStreams
extends RefCounted

var run_seed: int
var layout: RandomNumberGenerator
var shots: RandomNumberGenerator
var shop: RandomNumberGenerator
var rival: RandomNumberGenerator


func _init(p_run_seed: int = 0) -> void:
	run_seed = p_run_seed
	layout = _make(&"layout")
	shots = _make(&"shots")
	shop = _make(&"shop")
	rival = _make(&"rival")


## Same run seed and name always give the same stream seed.
static func derive_seed(p_run_seed: int, stream_name: StringName) -> int:
	return ("%d:%s" % [p_run_seed, stream_name]).hash()


func _make(stream_name: StringName) -> RandomNumberGenerator:
	var rng := RandomNumberGenerator.new()
	rng.seed = RngStreams.derive_seed(run_seed, stream_name)
	return rng
