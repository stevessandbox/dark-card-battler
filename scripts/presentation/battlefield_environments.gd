class_name BattlefieldEnvironments
extends RefCounted
## Finds a battlefield environment by id.
##
## A resource file at res://resources/environments/<id>.tres wins. Otherwise a
## script of the same name may expose build(). GameData does not load these.


static func get_environment(id: StringName) -> BattlefieldEnvironment:
	var folder := "res://resources/environments/%s" % String(id)
	if ResourceLoader.exists(folder + ".tres"):
		var loaded: Resource = load(folder + ".tres")
		if loaded is BattlefieldEnvironment:
			return loaded as BattlefieldEnvironment
	if ResourceLoader.exists(folder + ".gd"):
		var script: GDScript = load(folder + ".gd") as GDScript
		if script != null:
			var built: Variant = script.call("build")
			if built is BattlefieldEnvironment:
				return built as BattlefieldEnvironment
	return null
