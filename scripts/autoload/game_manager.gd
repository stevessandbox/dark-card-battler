extends Node
## Top-level game flow (autoload: GameManager).
##
## Owns the high-level state and is the only place that switches between the
## main menu and gameplay. UI calls these methods; it never changes scenes itself.

enum State { MAIN_MENU, ARMY_MANAGEMENT, IN_GAME, CAMPAIGN_MAP, CAMP }

const MAIN_MENU_SCENE := "res://scenes/main_menu/main_menu.tscn"
const ARMY_SCENE := "res://scenes/army/army_screen.tscn"
const GAME_SCENE := "res://scenes/game/game.tscn"
const MAP_SCENE := "res://scenes/campaign/campaign_map.tscn"
const CAMP_SCENE := "res://scenes/campaign/camp_screen.tscn"
const CARD_BATTLE_SCENE := "res://scenes/card_battle/card_battle.tscn"

## The only region for now. Later regions are reached through RegionData.next_region_id
## (not built yet).
const FIRST_REGION_ID := &"region_1"

var state: State = State.MAIN_MENU
## Active playthrough; null while in the main menu.
var session: GameSession = null
## Set only while a development trial is open. Empty during a campaign battle.
var development_trial: StringName = &""


## Starts a fresh run (a fresh starting army and a fresh region 1 map) and opens
## the campaign map.
func start_new_game() -> void:
	development_trial = &""
	if _change_scene(MAP_SCENE):
		session = GameSession.new()
		session.campaign.enter_region(GameData.get_region(FIRST_REGION_ID))
		state = State.CAMPAIGN_MAP
		EventBus.new_game_started.emit()


## Opens the campaign map for the current session; progress is not changed.
func open_map() -> void:
	ensure_campaign()
	if _change_scene(MAP_SCENE):
		state = State.CAMPAIGN_MAP


## Returns the session's campaign, entering region 1 if it has no region yet (for
## example when the map scene was opened on its own with F6).
func ensure_campaign() -> CampaignState:
	var campaign := ensure_session().campaign
	if campaign.region == null:
		campaign.enter_region(GameData.get_region(FIRST_REGION_ID))
	return campaign


## Opens the army screen for the current session; the army is not changed.
func open_army_screen() -> void:
	ensure_session()
	if _change_scene(ARMY_SCENE):
		state = State.ARMY_MANAGEMENT


## Travels to a map node and opens its encounter: a battle for Battle and Boss
## nodes, the camp screen for Camp nodes. Does nothing if the campaign does not
## allow that node (not connected, already completed, region finished).
func select_node(node_id: StringName) -> void:
	development_trial = &""
	var campaign := ensure_session().campaign
	if not campaign.can_select(node_id):
		return
	var map_node := campaign.region.find_node(node_id)
	if map_node.type == MapNodeData.Type.CAMP:
		if _change_scene(CAMP_SCENE):
			campaign.select_node(node_id)
			state = State.CAMP
	else:
		var session := ensure_session()
		var previous := session.preparation.duplicate_plan()
		var previous_generation := session.preparation_generation
		session.adopt_encounter(node_id)
		if _change_scene(GAME_SCENE):
			campaign.select_node(node_id)
			state = State.IN_GAME
		else:
			session.preparation = previous
			session.preparation_generation = previous_generation


## Finishes the current encounter (a won battle, a visited camp) through
## GameSession, which also pays its reward exactly once. Returns the Provisions
## paid just now (0 for camps and for an already-finished encounter). Does not
## change scene.
func resolve_current_node() -> int:
	if session == null:
		return 0
	return session.resolve_current_encounter()


## The one place a finished battle's survivors are written into the army.
## Ongoing fights, a missing session, and a repeated or stale result do nothing.
## Does not pay rewards or resolve the campaign node.
func commit_finished_battle(simulation: BattleSimulation) -> bool:
	if session == null or simulation == null or simulation.result == BattleSimulation.Result.ONGOING:
		return false
	return session.commit_battle_population(simulation.population_token, simulation.friendly_survivors(), simulation.friendly_entered())


## Opens the battle for the current session's army. The army is not changed. When
## the campaign has a current Battle/Boss node, the battle uses that node's enemies.
func start_battle() -> void:
	ensure_session()
	if _change_scene(GAME_SCENE):
		state = State.IN_GAME


## Returns the active session, creating one if a scene was opened on its own
## (for example by pressing F6 in the editor) so it never runs without state.
func ensure_session() -> GameSession:
	if session == null:
		session = GameSession.new()
	return session


## Opens a development field or a loaded trial. The campaign is not entered and
## no node is selected. An id that is neither is ignored.
func start_development_trial(trial_id: StringName) -> void:
	if not BattleSetup.is_scripted_development_trial(trial_id):
		var defined := GameData.get_trial(trial_id)
		if defined == null or not defined.validate(GameData).is_empty():
			return
	session = GameSession.new()
	development_trial = trial_id
	if _change_scene(GAME_SCENE):
		state = State.IN_GAME


func return_to_main_menu() -> void:
	development_trial = &""
	if _change_scene(MAIN_MENU_SCENE):
		session = null
		state = State.MAIN_MENU
		EventBus.returned_to_main_menu.emit()


func quit_game() -> void:
	get_tree().quit()


## Opens the staged card battle. The real-time campaign is left untouched.
func open_card_battle() -> void:
	development_trial = &""
	if _change_scene(CARD_BATTLE_SCENE):
		state = State.IN_GAME


## Temporary debug shortcut for the Knight battle trial. Debug builds only.
func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey:
		return
	var key := event as InputEventKey
	if not key.pressed or key.echo or not key.ctrl_pressed or not key.shift_pressed or key.keycode != KEY_K:
		return
	get_viewport().set_input_as_handled()
	start_development_trial(&"knight_battle")


func _change_scene(path: String) -> bool:
	var error := get_tree().change_scene_to_file(path)
	if error != OK:
		push_error("GameManager: failed to change scene to '%s' (error %d)." % [path, error])
		return false
	return true
