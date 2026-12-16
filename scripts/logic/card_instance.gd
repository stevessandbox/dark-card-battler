class_name CardInstance
extends RefCounted
## One copy of a card inside a deck. Copies share a CardData resource.
## instance_id separates two copies of the same card in a hand.


var instance_id := 0
var data: CardData
