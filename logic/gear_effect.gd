## Base class for one ability of a piece of gear, stored as a sub-resource
## inside a GearDef .tres file.
##
## Most gear reuses a shared effect script with different settings, the way
## several Symfony services can share one class with different arguments in
## services.yaml. Subclasses override apply() and describe().
class_name GearEffect
extends Resource


## Adds this effect's contribution to the context. The base effect does nothing.
func apply(_ctx: EffectContext) -> void:
	pass


## A short player-facing sentence for tooltips.
func describe() -> String:
	return ""
