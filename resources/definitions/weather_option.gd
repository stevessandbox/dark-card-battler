class_name WeatherOption
extends Resource
## One weather an encounter may resolve. Weight is relative to the other options.
##
## Direction is a logical ground vector. Duration is seconds, or 0 when the
## encounter does not limit it. Neither is simulated yet.

@export var kind: WeatherState.Kind = WeatherState.Kind.CLEAR
@export var weight: int = 1
@export var intensity: float = 1.0
@export var direction: Vector2 = Vector2.RIGHT
@export var duration: float = 0.0
