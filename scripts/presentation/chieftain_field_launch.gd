extends Node
## Editor launcher for the Goblin Chieftain Field development battle.
##
## Open scenes/dev/chieftain_field.tscn and run the current scene. This hands
## the trial to the existing battle view. Restart Battle rebuilds the same field.
## The campaign is not entered.


const TRIAL := &"chieftain_field"


func _ready() -> void:
	GameManager.start_development_trial(TRIAL)
	if GameManager.development_trial != TRIAL:
		push_error("Goblin Chieftain Field launcher: the trial did not open.")
