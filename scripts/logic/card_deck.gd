class_name CardDeck
extends RefCounted
## Draw pile, hand, and discard for one side.
##
## The piles stay readable so a later campaign event can inspect or remove
## cards before a fight. The battle view does not read the enemy piles.


var side: BattleUnit.Team = BattleUnit.Team.FRIENDLY
var draw_pile: Array[CardInstance] = []
var hand: Array[CardInstance] = []
var discard_pile: Array[CardInstance] = []


func shuffle(rng: RandomNumberGenerator) -> void:
	_shuffle(rng)


func draw_ids() -> Array[StringName]:
	var ids: Array[StringName] = []
	for card in draw_pile:
		ids.append(card.data.id)
	return ids


## Removes the first draw-pile copy of this card. Hand and discard stay put.
func remove_from_draw(card_id: StringName) -> bool:
	for index in draw_pile.size():
		if draw_pile[index].data.id == card_id:
			draw_pile.remove_at(index)
			return true
	return false


func draw_up_to(limit: int, rng: RandomNumberGenerator) -> void:
	while hand.size() < limit:
		if draw_pile.is_empty():
			if discard_pile.is_empty():
				return
			var recycled: Array[CardInstance] = []
			for card in discard_pile:
				recycled.append(card)
			discard_pile.clear()
			draw_pile = recycled
			_shuffle(rng)
		hand.append(draw_pile.pop_front())


func take_from_hand(instance_id: int) -> CardInstance:
	for index in hand.size():
		if hand[index].instance_id == instance_id:
			var card := hand[index]
			hand.remove_at(index)
			return card
	return null


func discard(card: CardInstance) -> void:
	if card != null:
		discard_pile.append(card)


func _shuffle(rng: RandomNumberGenerator) -> void:
	for index in range(draw_pile.size() - 1, 0, -1):
		var swap_index := rng.randi_range(0, index)
		var swap: CardInstance = draw_pile[index]
		draw_pile[index] = draw_pile[swap_index]
		draw_pile[swap_index] = swap
