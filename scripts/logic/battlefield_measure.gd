class_name BattlefieldMeasure
## Ruler for battlefield distances. One tile is 48 logical pixels.
##
## Positions, movement, reach, and areas stay in pixels. These functions convert
## and format that length for text. A radius in tiles is the radius of the same
## Euclidean circle combat already tests.


## Logical pixels along one side of a tile. The only copy of this scale.
const PIXELS_PER_TILE := 48.0


static func pixels_to_tiles(pixels: float) -> float:
	return pixels / PIXELS_PER_TILE


static func tiles_to_pixels(tiles: float) -> float:
	return tiles * PIXELS_PER_TILE


## "1 tile", "2 tiles", "0.38 tiles". Values round to the nearest hundredth.
static func format_tiles(tiles: float) -> String:
	var hundredths := int(round(abs(snapped(tiles, 0.01)) * 100.0))
	var body := _hundredths_text(hundredths)
	if tiles < 0.0 and hundredths != 0:
		body = "-" + body
	if hundredths == 100:
		return body + " tile"
	return body + " tiles"


## Same wording as format_tiles, read from a pixel distance.
static func format_distance(pixels: float) -> String:
	return format_tiles(pixels_to_tiles(pixels))


## "radius of 4 tiles". The radius is the pixel radius combat uses.
static func format_radius(pixels: float) -> String:
	return "radius of " + format_distance(pixels)


static func _hundredths_text(hundredths: int) -> String:
	var whole := hundredths / 100
	var frac := hundredths % 100
	if frac == 0:
		return str(whole)
	if frac % 10 == 0:
		return "%d.%d" % [whole, frac / 10]
	return "%d.%02d" % [whole, frac]
