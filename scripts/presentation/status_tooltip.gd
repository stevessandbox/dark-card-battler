class_name StatusTooltip
extends PanelContainer
## Compact status tooltip, with an Alt view of who applied it.
##
## The wording comes from the StatusApplication. Blind, Burning, and Poisoning
## share this panel. Holding Alt adds the ability and the caster stored on that
## application. Releasing Alt leaves the compact lines.


signal layout_changed

const TITLE_SIZE := 15
const BODY_SIZE := 13
## Smaller and dimmer than the effect, so the instruction sits behind the status.
const HINT_SIZE := 11
const HINT_TEXT := "Press Alt for more information."
const PAD := 8
const TITLE_COLOR := Color(0.95, 0.94, 0.9)
const BODY_COLOR := Color(0.78, 0.77, 0.74)
const HINT_COLOR := Color(0.55, 0.54, 0.5)

var _application: StatusApplication
var _expanded := false
var _hovering := false


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_STOP
	_apply_padding()
	var lines := VBoxContainer.new()
	lines.name = "Lines"
	lines.add_theme_constant_override("separation", 6)
	lines.add_child(_label("Title", TITLE_SIZE, TITLE_COLOR))
	lines.add_child(_label("Body", BODY_SIZE, BODY_COLOR))
	var applied := _label("Applied", BODY_SIZE, BODY_COLOR)
	applied.visible = false
	lines.add_child(applied)
	var caster := _label("Caster", BODY_SIZE, BODY_COLOR)
	caster.visible = false
	lines.add_child(caster)
	var hint := _label("Hint", HINT_SIZE, HINT_COLOR)
	hint.text = HINT_TEXT
	lines.add_child(hint)
	add_child(lines)
	_ignore_child_mouse(self)
	set_process_unhandled_input(true)


## The panel itself takes the pointer. Labels would otherwise sit above it and steal the exit.
func _ignore_child_mouse(node: Node) -> void:
	for child in node.get_children():
		var control := child as Control
		if control != null:
			control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_ignore_child_mouse(child)


## True when the words changed and the panel needs to be placed again.
func present(application: StatusApplication) -> bool:
	var next_title := ""
	var next_body := ""
	var next_applied := "Applied by:"
	var next_caster := "Caster:"
	if application != null:
		next_title = application.status_name()
		next_body = application.effect_line()
		next_applied = "Applied by: %s" % application.ability_name
		next_caster = "Caster: %s" % application.caster_name
	var title := get_node("Lines/Title") as Label
	var body := get_node("Lines/Body") as Label
	var applied := get_node("Lines/Applied") as Label
	var caster := get_node("Lines/Caster") as Label
	var hint := get_node("Lines/Hint") as Label
	var show_hint := application != null and application.shows_alt()
	var changed := title.text != next_title or body.text != next_body or applied.text != next_applied or caster.text != next_caster or hint.visible != show_hint
	_application = application
	title.text = next_title
	body.text = next_body
	applied.text = next_applied
	caster.text = next_caster
	hint.visible = show_hint
	if not show_hint:
		_expanded = false
	_show_source()
	return changed


## The indicator, or this panel, is under the pointer. Alt is read only then.
func note_hover(hovering: bool) -> void:
	_hovering = hovering
	if not hovering:
		set_expanded(false)
		return
	if _alt_held():
		set_expanded(true)


func set_expanded(expanded: bool) -> void:
	if _application != null and not _application.shows_alt():
		expanded = false
	if _expanded == expanded:
		return
	_expanded = expanded
	_show_source()
	layout_changed.emit()


func is_expanded() -> bool:
	return _expanded


func _unhandled_input(event: InputEvent) -> void:
	if not _hovering:
		return
	var key := event as InputEventKey
	if key == null or key.echo or not _is_alt(key):
		return
	set_expanded(key.pressed)


func _show_source() -> void:
	var show := _expanded and _application != null and _application.shows_alt()
	var applied := get_node_or_null("Lines/Applied") as CanvasItem
	var caster := get_node_or_null("Lines/Caster") as CanvasItem
	if applied != null:
		applied.visible = show
	if caster != null:
		caster.visible = show


func _alt_held() -> bool:
	return Input.is_key_pressed(KEY_ALT)


func _is_alt(key: InputEventKey) -> bool:
	return key.keycode == KEY_ALT or key.physical_keycode == KEY_ALT


func _label(node_name: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.name = node_name
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _apply_padding() -> void:
	var source := get_theme_stylebox("panel")
	var style := source.duplicate() as StyleBoxFlat if source is StyleBoxFlat else StyleBoxFlat.new()
	if not (source is StyleBoxFlat):
		style.bg_color = Color(0.12, 0.14, 0.22, 1.0)
		style.border_color = Color(0.3, 0.38, 0.6, 1.0)
		style.set_border_width_all(2)
		style.set_corner_radius_all(8)
	style.content_margin_left = PAD
	style.content_margin_top = PAD
	style.content_margin_right = PAD
	style.content_margin_bottom = PAD
	add_theme_stylebox_override("panel", style)
	add_theme_constant_override("margin_left", PAD)
	add_theme_constant_override("margin_top", PAD)
	add_theme_constant_override("margin_right", PAD)
	add_theme_constant_override("margin_bottom", PAD)
