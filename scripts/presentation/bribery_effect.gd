class_name BriberyEffect
extends Sprite2D
## One money burst over a soldier Business Gobber has just hit.
##
## The sheet is a grid of animation frames. Row 0, column 0 is the only early
## cell whose notes stay inside the cell on every side, so this uses that
## region as a single texture. The source image is not modified.


const SHEET_PATH := "res://assets/animation/bribery_attack/birbery_attack_animation.png"
const SOURCE_ID := &"business_gobber"
const CELL := 256
## Complete artwork. Later cells cut notes on the top or bottom edge.
const ART_ORIGIN := Vector2i(0, 0)
const DURATION := 0.45
const START_SCALE := 1.0
const GROWTH := 1.3
const OPACITY := 0.8
## Placeholder bodies are about 28 px. A sprite child already matches the body at scale 1.
const PLACEHOLDER_START := 28.0 / float(CELL)

static var _texture: Texture2D


## True only for a Business Gobber hit that dealt damage. Charm is irrelevant.
static func plays_for(attacker: BattleUnit, amount: int) -> bool:
	return amount > 0 and attacker != null and attacker.data != null and attacker.data.id == SOURCE_ID


static func money_texture() -> Texture2D:
	if _texture != null:
		return _texture
	var atlas := AtlasTexture.new()
	atlas.atlas = load(SHEET_PATH) as Texture2D
	atlas.region = Rect2(ART_ORIGIN, Vector2(CELL, CELL))
	atlas.filter_clip = true
	_texture = atlas
	return _texture


var _age := 0.0
var _origin := START_SCALE


func _ready() -> void:
	centered = true
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	texture = money_texture()
	z_index = 0
	restart()


func restart() -> void:
	_age = 0.0
	_origin = PLACEHOLDER_START if not get_parent() is UnitBattleSprite else START_SCALE
	scale = Vector2(_origin, _origin)
	modulate = Color(1.0, 1.0, 1.0, OPACITY)


func age() -> float:
	return _age


func _process(delta: float) -> void:
	var motion := delta
	var battle := BattleHost.find(self)
	if battle != null:
		motion = battle.combat_delta(delta)
	_age += motion
	var t := clampf(_age / DURATION, 0.0, 1.0)
	# Ease out so the cloud opens quickly, then settles as it fades.
	var grow := 1.0 - (1.0 - t) * (1.0 - t)
	var shown := lerpf(_origin, _origin * GROWTH, grow)
	scale = Vector2(shown, shown)
	modulate.a = OPACITY * (1.0 - t)
	if _age >= DURATION:
		queue_free()
