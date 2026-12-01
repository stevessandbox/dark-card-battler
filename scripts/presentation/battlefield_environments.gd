class_name BattlefieldEnvironments
extends RefCounted
## Finds a battlefield environment by id.
##
## A resource file at res://resources/environments/<id>.tres wins. Otherwise a
## script of the same name may expose build(). GameData does not load these.


## Open ground used when an encounter does not name an environment.
## Larger than the combat arena, with a short composition margin and no scenery.
static func plain_ground() -> BattlefieldEnvironment:
	var environment := BattlefieldEnvironment.new()
	environment.id = &"plain_ground"
	environment.display_name = "Open Ground"
	environment.description = "Bare ground around the combat arena."
	environment.terrain_id = &"dry"
	environment.arena_scale = Vector2.ONE
	environment.ground_padding = Vector2(0.29, 0.28)
	environment.composition_margin = Vector2(0.035, 0.06)
	environment.ground_color = Color(0.17, 0.22, 0.17, 1.0)
	return environment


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
