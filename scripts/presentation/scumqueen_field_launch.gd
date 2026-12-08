extends Node
## Editor launcher for the Scumqueen Field development battle.
##
## Open scenes/dev/scumqueen_field.tscn and run the current scene. This hands
## the trial to the existing battle view. Restart Battle rebuilds the same field.
## The campaign is not entered.


const TRIAL := &"scumqueen_field"


func _ready() -> void:
	GameManager.start_development_trial(TRIAL)
	if GameManager.development_trial != TRIAL:
		push_error("Scumqueen Field launcher: the trial did not open.")
