extends Node
## Editor launcher for the Business Gobber development battle.
##
## Open scenes/dev/business_gobber_field.tscn and run the current scene. This
## hands the trial to the existing battle view. Restart Battle rebuilds the
## same field. The campaign is not entered. Press C during the fight to make
## her next landed hit Charm. After that hit, the chance returns to the
## catalog value of 30 percent for six seconds.


const TRIAL := &"business_gobber_field"


func _ready() -> void:
	# The launcher is still entering the tree. Changing scenes immediately
	# tries to remove that scene while the parent is busy.
	call_deferred("_open")


func _open() -> void:
	GameManager.start_development_trial(TRIAL)
	if GameManager.development_trial != TRIAL:
		push_error("Business Gobber launcher: the trial did not open.")
