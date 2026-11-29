extends Node
## Global signal hub (autoload: EventBus).
##
## Systems emit and listen to signals here instead of holding direct references
## to each other. Declare signals only; keep this file free of logic.
## Add new signals as systems are introduced (e.g. combat, inventory).

@warning_ignore("unused_signal")
signal new_game_started

@warning_ignore("unused_signal")
signal returned_to_main_menu
