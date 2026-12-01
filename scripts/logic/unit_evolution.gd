class_name UnitEvolution
extends RefCounted
## Transforms owned populations through EvolutionRecipe data.
##
## A soldier is not an object here. The army has one count per type.
## This never spends the battle RNG and never touches a simulation that was
## already built. It does not place the destination on the battlefield.

enum Result {
	OK,
	UNKNOWN_RECIPE,
	INVALID_QUANTITY,
	NOT_ENOUGH_SOURCE,
	NOT_ENOUGH_ROOM,
	NOT_ENOUGH_PROVISIONS,
	CONDITION_UNAVAILABLE,
}


static func recipes_for(content: Object, source_id: StringName) -> Array[EvolutionRecipe]:
	var found: Array[EvolutionRecipe] = []
	if content == null:
		return found
	for definition in content.get_all(&"evolutions"):
		var recipe := definition as EvolutionRecipe
		if recipe != null and recipe.source_id == source_id and recipe.destination_id != &"" and recipe.destination_id != recipe.source_id:
			found.append(recipe)
	return found


static func recipe_to(content: Object, source_id: StringName, destination_id: StringName) -> EvolutionRecipe:
	for recipe in recipes_for(content, source_id):
		if recipe.destination_id == destination_id:
			return recipe
	return null


static func explain(result: Result) -> String:
	match result:
		Result.OK:
			return "Evolved."
		Result.INVALID_QUANTITY:
			return "Choose a quantity the recipe can transform in whole steps."
		Result.NOT_ENOUGH_SOURCE:
			return "Not enough soldiers of that type."
		Result.NOT_ENOUGH_ROOM:
			return "That would pass the destination cap of %d. Nothing was changed." % ArmyState.MAX_POPULATION
		Result.NOT_ENOUGH_PROVISIONS:
			return "Not enough Provisions. Nothing was changed."
		Result.CONDITION_UNAVAILABLE:
			return "That evolution has a requirement this campaign cannot meet yet."
		_:
			return "That evolution is not available."


## Largest source quantity that can transform right now, in whole steps.
## Zero when even one step is impossible.
static func max_quantity(session: GameSession, recipe: EvolutionRecipe) -> int:
	if recipe == null or recipe.source_count < 1:
		return 0
	var limit := _count_limit(session, recipe)
	var quantity := limit
	while quantity >= recipe.source_count:
		if check(session, recipe, quantity) == Result.OK:
			return quantity
		quantity -= recipe.source_count
	return 0


static func check(session: GameSession, recipe: EvolutionRecipe, quantity: int) -> Result:
	if not _recipe_shape(recipe):
		return Result.UNKNOWN_RECIPE
	if recipe.condition_id != &"":
		return Result.CONDITION_UNAVAILABLE
	if quantity < recipe.source_count or quantity % recipe.source_count != 0:
		return Result.INVALID_QUANTITY
	if session.army.get_owned(recipe.source_id) < quantity:
		return Result.NOT_ENOUGH_SOURCE
	var steps := quantity / recipe.source_count
	if steps * recipe.yield_count > _room(session.army, recipe.destination_id):
		return Result.NOT_ENOUGH_ROOM
	if recipe.provisions_each * steps > session.provisions:
		return Result.NOT_ENOUGH_PROVISIONS
	return Result.OK


static func apply(session: GameSession, recipe: EvolutionRecipe, quantity: int) -> Result:
	var result := check(session, recipe, quantity)
	if result != Result.OK:
		return result
	var steps := quantity / recipe.source_count
	var produced := steps * recipe.yield_count
	var army := session.army
	var source := recipe.source_id
	var destination := recipe.destination_id
	var carried := army.get_progression(source)
	var destination_progress := army.get_progression(destination)
	var destination_had_doctrine := army.has_doctrine(destination)
	var source_had_doctrine := army.has_doctrine(source)
	var source_doctrine := army.get_doctrine(source)
	army.adopt(destination)
	session.provisions -= recipe.provisions_each * steps
	army.set_owned(source, army.get_owned(source) - quantity)
	army.set_owned(destination, army.get_owned(destination) + produced)
	if source_had_doctrine and not destination_had_doctrine:
		army.set_doctrine(destination, source_doctrine)
	if destination_progress.is_empty() and not carried.is_empty():
		army.set_progression(destination, carried)
	return Result.OK


static func apply_all(session: GameSession, recipe: EvolutionRecipe) -> Result:
	var quantity := max_quantity(session, recipe)
	if quantity < 1:
		var step := recipe.source_count if recipe != null and recipe.source_count > 0 else 1
		return check(session, recipe, step)
	return apply(session, recipe, quantity)


static func _recipe_shape(recipe: EvolutionRecipe) -> bool:
	return recipe != null and recipe.source_id != &"" and recipe.destination_id != &"" and recipe.destination_id != recipe.source_id and recipe.source_count >= 1 and recipe.yield_count >= 1 and recipe.provisions_each >= 0


static func _room(army: ArmyState, unit_id: StringName) -> int:
	if army.is_tracked(unit_id) or army.is_available(unit_id):
		return army.room_for(unit_id)
	return ArmyState.MAX_POPULATION


static func _count_limit(session: GameSession, recipe: EvolutionRecipe) -> int:
	if session == null or not _recipe_shape(recipe):
		return 0
	var steps := session.army.get_owned(recipe.source_id) / recipe.source_count
	steps = mini(steps, _room(session.army, recipe.destination_id) / recipe.yield_count)
	if recipe.provisions_each > 0:
		steps = mini(steps, session.provisions / recipe.provisions_each)
	return steps * recipe.source_count
