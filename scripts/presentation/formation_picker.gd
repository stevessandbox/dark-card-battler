class_name FormationPicker
extends HBoxContainer
## Five miniature shapes for one selected unit type. Presentation only: choosing
## one emits formation_chosen and the battle view decides whether it fits.
## Every shape stays available. A shape the current centre cannot hold is
## rejected by the battle view, which keeps the previous formation.

signal formation_chosen(formation_id: StringName)

const FORMATION_IDS: Array[StringName] = [&"line", &"phalanx", &"wedge", &"column", &"loose"]

var _highlighted: StringName = &""


func setup() -> void:
	add_theme_constant_override("separation", 2)
	for formation_id in FORMATION_IDS:
		var data := GameData.get_formation(formation_id)
		var glyph := Glyph.new()
		glyph.name = "FormationGlyph_%s" % formation_id
		glyph.custom_minimum_size = Vector2(26, 24)
		glyph.tooltip_text = _tip(data)
		glyph.set_formation(data)
		glyph.pressed.connect(_on_glyph_pressed.bind(formation_id))
		add_child(glyph)


func set_highlighted(formation_id: StringName) -> void:
	_highlighted = formation_id
	for child in get_children():
		if child is Glyph:
			child.set_chosen(String(child.name) == "FormationGlyph_%s" % formation_id)


func highlighted() -> StringName:
	return _highlighted


func _on_glyph_pressed(formation_id: StringName) -> void:
	formation_chosen.emit(formation_id)


static func _tip(data: FormationData) -> String:
	if data == null:
		return ""
	return "%s\n%s" % [data.display_name, data.description]


class Glyph extends Control:
	signal pressed

	## World pixels per icon pixel. Shared by every shape, so a looser formation
	## looks more spread out instead of being scaled up to fill the same box.
	const SCALE := 0.055
	const SAMPLE_COUNT := 6

	var _formation: FormationData
	var _chosen := false


	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_STOP


	func set_formation(data: FormationData) -> void:
		_formation = data
		queue_redraw()


	func set_chosen(chosen: bool) -> void:
		_chosen = chosen
		queue_redraw()


	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
			pressed.emit()
			accept_event()


	func _draw() -> void:
		if size.x < 2.0 or size.y < 2.0 or _formation == null:
			return
		var fill := Color(0.75, 1.0, 0.8, 0.28) if _chosen else Color(1, 1, 1, 0.05)
		var border := Color(0.75, 1.0, 0.8, 0.95) if _chosen else Color(1, 1, 1, 0.18)
		draw_rect(Rect2(Vector2.ZERO, size), fill)
		draw_rect(Rect2(Vector2.ZERO, size), border, false, 1.0)
		var points := FormationLayout.positions(_formation, SAMPLE_COUNT, Vector2.RIGHT, Vector2.ZERO)
		var dot := Color(0.9, 0.95, 0.9) if _chosen else Color(0.75, 0.78, 0.75)
		for point in points:
			draw_circle(size * 0.5 + point * SCALE, 1.7, dot)
