## Reads gear definitions from a content folder.
##
## Uses ResourceLoader.list_directory(), which still lists the original
## .tres names after export (DirAccess does not). The result is sorted by id,
## because the listing order differs between operating systems and every
## seeded draw (such as the shop) must see the same order on every machine.
class_name ContentLoader
extends RefCounted


static func load_gear(dir: String) -> Array[GearDef]:
	var result: Array[GearDef] = []
	var path: String = dir.trim_suffix("/")
	for file: String in ResourceLoader.list_directory(path):
		if not file.ends_with(".tres") and not file.ends_with(".res"):
			continue
		var res: Resource = ResourceLoader.load(path + "/" + file)
		if res is GearDef:
			result.append(res as GearDef)
		else:
			push_error("ContentLoader: %s/%s is not a GearDef" % [path, file])
	result.sort_custom(func(a: GearDef, b: GearDef) -> bool: return String(a.id) < String(b.id))
	return result
