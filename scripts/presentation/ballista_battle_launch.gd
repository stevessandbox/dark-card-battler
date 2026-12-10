extends Node
## Editor launcher for the Ballista Battle development field.
##
## Open scenes/dev/ballista_battle.tscn and run the current scene. This hands
## the trial to the existing battle view. Restart Battle rebuilds the same field.
## The campaign is not entered.


const TRIAL := &"ballista_battle"


func _ready() -> void:
	GameManager.start_development_trial(TRIAL)
	if GameManager.development_trial != TRIAL:
		push_error("Ballista Battle launcher: the trial did not open.")
