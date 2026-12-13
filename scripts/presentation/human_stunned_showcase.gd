extends Control
## Side-by-side stunned clips for one faction at a time.
##
## Open scenes/dev/human_stunned_showcase.tscn or scenes/dev/goblin_stunned_showcase.tscn
## and run the current scene. Neither is on the main menu, and neither starts a battle.
## Another faction is another entry in FACTIONS, with the same unit records.


const GAP := 56.0
const PLACEHOLDER_WIDTH := 150.0

## Which FACTIONS entry this scene shows. The goblin scene sets this to "Goblin".
@export var faction: String = "Human"

## Each unit names its catalog resource when battle already has one.
## sheet is the presentation used when that catalog unit is still a placeholder.
const FACTIONS: Array[Dictionary] = [
	{
		"title": "Human",
		"units": [
			{"label": "Footman", "unit": "res://data/units/footman.tres", "sheet": "res://data/presentation/showcase/footman.tres"},
			{"label": "Archer", "unit": "res://data/units/archer.tres"},
			{"label": "Crossbowman", "unit": "res://data/units/crossbowman.tres"},
			{"label": "Knight", "unit": "res://data/units/knight.tres"},
			{"label": "Ballista", "unit": "res://data/units/ballista.tres"},
			{"label": "Warden", "unit": "res://data/units/warden.tres"},
			{"label": "Justiciar", "sheet": "res://data/presentation/showcase/justiciar.tres"},
		],
	},
	{
		"title": "Goblin",
		"units": [
			{"label": "Slimebug", "unit": "res://data/units/slimebug.tres"},
			{"label": "Hobgoblin", "unit": "res://data/units/hobgoblin.tres"},
			{"label": "Scumbucket", "unit": "res://data/units/scumbucket.tres"},
			{"label": "Scumqueen", "unit": "res://data/units/scumqueen.tres"},
			{"label": "Business Gobber", "unit": "res://data/units/business_gobber.tres"},
			{"label": "Shaman", "unit": "res://data/units/shaman.tres"},
			{"label": "Slave", "unit": "res://data/units/slave.tres"},
		],
	},
]

var _stage: Node2D
var _shown: Array[UnitBattleSprite] = []
var _missing: Array[String] = []
## View-local opaque bounds for each shown sprite, in lineup order.
var _bounds: Array[Rect2] = []
var _labels: Array[Label] = []


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	var backdrop := ColorRect.new()
	backdrop.color = Color(0.14, 0.15, 0.17)
	backdrop.set_anchors_preset(Control.PRESET_FULL_RECT)
	backdrop.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(backdrop)
	_stage = Node2D.new()
	_stage.name = "Stage"
	add_child(_stage)
	var ground := Line2D.new()
	ground.width = 2.0
	ground.default_color = Color(0.42, 0.4, 0.36, 0.9)
	ground.points = PackedVector2Array([Vector2(-2400.0, 1.0), Vector2(2400.0, 1.0)])
	_stage.add_child(ground)
	var title := Label.new()
	title.text = "%s stunned animations" % faction
	title.position = Vector2(24.0, 16.0)
	title.add_theme_font_size_override("font_size", 22)
	title.add_theme_color_override("font_color", Color(0.93, 0.9, 0.84))
	add_child(title)
	var found := false
	for index in FACTIONS.size():
		if String(FACTIONS[index]["title"]) != faction:
			continue
		found = true
		_add_faction(FACTIONS[index], 0)
	if not found:
		push_error("stunned showcase: unknown faction %s" % faction)
		if DisplayServer.get_name() == "headless" and get_tree().current_scene == self:
			get_tree().quit(1)
		return
	if DisplayServer.get_name() != "headless" or get_tree().current_scene != self:
		return
	var problem := _problem()
	if problem.is_empty():
		problem = await _loop_problem()
	if problem.is_empty():
		print("%s stunned showcase: %d looping" % [faction, _shown.size()])
		get_tree().quit(0)
	else:
		push_error("human stunned showcase: %s" % problem)
		get_tree().quit(1)


func _add_faction(faction: Dictionary, row: int) -> void:
	var units: Array = faction["units"]
	var row_y := float(row) * 520.0
	var heading := Label.new()
	heading.text = String(faction["title"])
	heading.position = Vector2(24.0, 48.0)
	heading.add_theme_font_size_override("font_size", 16)
	heading.add_theme_color_override("font_color", Color(0.75, 0.72, 0.64))
	add_child(heading)
	var views: Array[UnitView] = []
	var labels: Array[Label] = []
	var bounds: Array[Rect2] = []
	for entry in units:
		var built := _make_unit(entry)
		views.append(built["view"] as UnitView)
		labels.append(built["label"] as Label)
		bounds.append(built["bounds"] as Rect2)
	# Pack by the drawn silhouette. The view origin is the foot, and the
	# sprite sits at its own planted offset, so the parent x is derived from
	# that offset rather than assumed to be the art's centre.
	var cursor := 0.0
	var top := 0.0
	for index in views.size():
		var box: Rect2 = bounds[index]
		views[index].position = Vector2(cursor - box.position.x, row_y)
		cursor += box.size.x + GAP
		top = minf(top, box.position.y)
	var width := cursor - GAP
	var shift := -width * 0.5
	for view in views:
		view.position.x += shift
	_fit_stage(shift, shift + width, top)
	for index in views.size():
		var box: Rect2 = bounds[index]
		var centre := views[index].position.x + box.position.x + box.size.x * 0.5
		var screen := _stage.position + Vector2(centre, row_y + box.position.y) * _stage.scale
		labels[index].position = screen + Vector2(-70.0, -40.0)
		labels[index].size = Vector2(140.0, 40.0)


func _fit_stage(local_left: float, local_right: float, local_top: float) -> void:
	var screen := get_viewport_rect().size
	if screen.x < 10.0:
		screen = Vector2(1280.0, 720.0)
	var width := maxf(local_right - local_left, 1.0)
	# The title and the name labels sit in screen space above the painted heads.
	var height := maxf(-local_top, 1.0)
	var scale := minf((screen.x - 48.0) / width, (screen.y - 148.0) / height)
	scale = minf(scale, 1.0)
	_stage.scale = Vector2(scale, scale)
	var row_screen := width * scale
	_stage.position = Vector2((screen.x - row_screen) * 0.5 - local_left * scale, screen.y - 48.0)


func _make_unit(entry: Dictionary) -> Dictionary:
	var label := Label.new()
	label.text = String(entry["label"])
	label.add_theme_font_size_override("font_size", 15)
	label.add_theme_color_override("font_color", Color(0.93, 0.9, 0.84))
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	add_child(label)
	_labels.append(label)
	var view := UnitView.new()
	_stage.add_child(view)
	var source := _source_for(entry)
	if source != null and source.clip(&"stunned") != null:
		view.attach_presentation(source)
		view.play_stunned()
	var sprite := view.get_node_or_null("UnitSprite") as UnitBattleSprite
	if sprite == null:
		label.text = "%s\nno stunned sheet" % String(entry["label"])
		_missing.append(String(entry["label"]))
		return {"view": view, "label": label, "bounds": Rect2(-PLACEHOLDER_WIDTH * 0.5, -80.0, PLACEHOLDER_WIDTH, 80.0)}
	_shown.append(sprite)
	var box := _opaque_bounds(sprite)
	_bounds.append(box)
	return {"view": view, "label": label, "bounds": box}


## Union of the painted pixels across the stunned clip, in the view's space.
## The sprite is centred on its frame and then planted on the foot.
func _opaque_bounds(sprite: UnitBattleSprite) -> Rect2:
	var body := sprite.scale
	var origin := sprite.position
	var left := INF
	var right := -INF
	var top := INF
	var frames := sprite.sprite_frames.get_frame_count(&"stunned")
	for index in frames:
		var texture := sprite.sprite_frames.get_frame_texture(&"stunned", index)
		var image := texture.get_image() if texture != null else null
		var used := Rect2()
		if image == null or image.is_empty():
			var span := texture.get_size() if texture != null else Vector2(256.0, 256.0)
			used = Rect2(Vector2.ZERO, span)
		else:
			used = image.get_used_rect()
		var frame_centre := texture.get_size() * 0.5 if texture != null else Vector2(128.0, 128.0)
		var edge_left := origin.x + (used.position.x - frame_centre.x) * body.x
		var edge_right := origin.x + (used.position.x + used.size.x - frame_centre.x) * body.x
		var edge_top := origin.y + (used.position.y - frame_centre.y) * body.y
		left = minf(left, edge_left)
		right = maxf(right, edge_right)
		top = minf(top, edge_top)
	if left > right:
		left = origin.x - 128.0 * body.x
		right = origin.x + 128.0 * body.x
		top = origin.y - 128.0 * body.y
	return Rect2(left, top, right - left, 0.0)


func _source_for(entry: Dictionary) -> UnitPresentation:
	var unit_path := String(entry.get("unit", ""))
	if unit_path != "" and ResourceLoader.exists(unit_path):
		var data := load(unit_path) as UnitData
		if data != null:
			var live := UnitBattleSprite.presentation_for(data.id)
			if live != null and live.clip(&"stunned") != null:
				return live
	var sheet_path := String(entry.get("sheet", ""))
	if sheet_path != "" and ResourceLoader.exists(sheet_path):
		return load(sheet_path) as UnitPresentation
	return null


func _problem() -> String:
	if _shown.is_empty() or not _missing.is_empty():
		return "shown %d missing %s" % [_shown.size(), ", ".join(_missing)]
	if _bounds.size() != _shown.size():
		return "bounds"
	var feet: float = _shown[0].get_parent().position.y
	var previous_right := -INF
	for index in _shown.size():
		var sprite := _shown[index]
		var view := sprite.get_parent() as Node2D
		if sprite.animation != &"stunned" or not sprite.is_playing():
			return "%s is %s" % [sprite.presentation.unit_id, sprite.animation]
		if not sprite.sprite_frames.get_animation_loop(&"stunned"):
			return "%s stunned clip does not loop" % sprite.presentation.unit_id
		var clip := sprite.presentation.clip(&"stunned")
		if clip == null or sprite.sprite_frames.get_frame_count(&"stunned") != clip.last_frame - clip.first_frame + 1:
			return "%s frame count" % sprite.presentation.unit_id
		if not is_equal_approx(sprite.sprite_frames.get_animation_speed(&"stunned"), clip.fps):
			return "%s stunned speed" % sprite.presentation.unit_id
		var atlas := sprite.sprite_frames.get_frame_texture(&"stunned", 0) as AtlasTexture
		var cell := clip.first_frame - 1
		var expected := Vector2((cell % clip.sheet_columns) * clip.sheet_frame_size, int(cell / float(clip.sheet_columns)) * clip.sheet_frame_size)
		if atlas == null or not atlas.region.position.is_equal_approx(expected):
			return "%s opened on the wrong sheet cell" % sprite.presentation.unit_id
		if not is_equal_approx(view.position.y, feet):
			return "ground"
		if view.get_node_or_null("DamageFloater") != null or view.get_node_or_null("StatusIcons") != null or view.get_node_or_null("WheelDust") != null:
			return "%s still has battlefield ui" % sprite.presentation.unit_id
		var box := _bounds[index]
		var visual_left := view.position.x + box.position.x
		var visual_right := visual_left + box.size.x
		if visual_left < previous_right + GAP - 1.0:
			return "%s overlaps the previous unit" % sprite.presentation.unit_id
		previous_right = visual_right
		var label := _labels[index]
		var visual_centre := _stage.position.x + (view.position.x + box.position.x + box.size.x * 0.5) * _stage.scale.x
		if absf(label.position.x + label.size.x * 0.5 - visual_centre) > 2.0:
			return "%s is not under its label" % sprite.presentation.unit_id
	var screen := get_viewport_rect().size
	if screen.x < 10.0:
		screen = Vector2(1280.0, 720.0)
	var first_view := _shown[0].get_parent() as Node2D
	var last_view := _shown[_shown.size() - 1].get_parent() as Node2D
	var row_left := _stage.position.x + (first_view.position.x + _bounds[0].position.x) * _stage.scale.x
	var row_right := _stage.position.x + (last_view.position.x + _bounds[_bounds.size() - 1].position.x + _bounds[_bounds.size() - 1].size.x) * _stage.scale.x
	var row_top := _stage.position.y + _bounds[0].position.y * _stage.scale.y
	for box in _bounds:
		row_top = minf(row_top, _stage.position.y + box.position.y * _stage.scale.y)
	if row_left < 8.0 or row_right > screen.x - 8.0 or row_top < 72.0 or _stage.position.y > screen.y - 16.0:
		return "camera clips the lineup"
	for label in _labels:
		if label.position.y < 44.0:
			return "label clips the title"
	return ""


func _loop_problem() -> String:
	var before: Array[int] = []
	for sprite in _shown:
		before.append(sprite.frame)
	await get_tree().create_timer(0.45).timeout
	for index in _shown.size():
		var sprite := _shown[index]
		if sprite.animation != &"stunned":
			return "%s left the stunned clip" % sprite.presentation.unit_id
		if sprite.frame == before[index] and sprite.sprite_frames.get_frame_count(&"stunned") > 1:
			return "%s frame did not advance" % sprite.presentation.unit_id
	var planted: Array[float] = []
	var longest := 0.0
	for sprite in _shown:
		planted.append(sprite.get_parent().position.x)
		var clip := sprite.presentation.clip(&"stunned")
		if clip != null and clip.fps > 0.0:
			longest = maxf(longest, float(clip.last_frame - clip.first_frame + 1) / clip.fps)
	await get_tree().create_timer(longest * 2.0 + 0.2).timeout
	for index in _shown.size():
		var sprite := _shown[index]
		if sprite.animation != &"stunned" or not sprite.is_playing():
			return "%s did not keep looping" % sprite.presentation.unit_id
		if not is_equal_approx(sprite.get_parent().position.x, planted[index]):
			return "%s moved during playback" % sprite.presentation.unit_id
		if sprite.get_parent().get_node_or_null("DamageFloater") != null:
			return "ui"
	return ""
