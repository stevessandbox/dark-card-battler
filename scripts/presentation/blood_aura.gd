class_name BloodAura
extends Sprite2D
## The Shaman's blood aura, drawn around his feet.
##
## The sheet is 1536×1024, six columns of 256. All 24 cells are the ring.
## It turns while he is alive and fades out for the whole Blood Ritual cast.
## The fade follows ritual_holding and alive every frame, so a death or an
## interrupted cast cannot leave it stuck on or off.


const SHEET_PATH := "res://assets/units/goblin/shaman/source/shaman_aura_original.png"
const CELL := 256
const COLUMNS := 6
const FRAME_COUNT := 24
const PLAYBACK_FPS := 12.0
## Full cell. The sheet is inspected at this size before any later shrink.
const DRAWN_SCALE := 1.0
const PEAK_ALPHA := 0.82
const FADE_SECONDS := 0.35

var _age := 0.0
var _alpha := 0.0
var _atlas: AtlasTexture


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = -1
	position = Vector2.ZERO
	scale = Vector2(DRAWN_SCALE, DRAWN_SCALE)
	_atlas = AtlasTexture.new()
	_atlas.atlas = load(SHEET_PATH) as Texture2D
	_atlas.filter_clip = true
	texture = _atlas
	visible = false
	_show_frame(0)


func alpha() -> float:
	return _alpha


func follow(unit: BattleUnit, delta: float) -> void:
	_age += delta
	var frame := posmod(int(floor(_age * PLAYBACK_FPS)), FRAME_COUNT)
	_show_frame(frame)
	var want := 0.0
	if unit != null and unit.alive and unit.frenzy_bonus > 0.0 and not unit.ritual_holding:
		want = PEAK_ALPHA
	var step := PEAK_ALPHA * delta / FADE_SECONDS
	if want > _alpha:
		_alpha = minf(want, _alpha + step)
	else:
		_alpha = maxf(want, _alpha - step)
	modulate = Color(1.0, 1.0, 1.0, _alpha)
	visible = _alpha > 0.02


func _show_frame(frame: int) -> void:
	var column := frame % COLUMNS
	var row := int(frame / float(COLUMNS))
	_atlas.region = Rect2(column * CELL, row * CELL, CELL, CELL)
