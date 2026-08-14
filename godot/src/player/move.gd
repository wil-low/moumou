class_name Move
extends RefCounted

var capturing_card: Card
var cards_to_capture: Array[Card]
var is_tablanette: bool
var score: int
var description: String

func _init(capturing_card: Card, cards_to_capture: Array[Card] = [], is_tablanette: bool = false,
			   tablanette_score: int = 0) -> void:
	self.capturing_card = capturing_card
	self.cards_to_capture = cards_to_capture
	self.is_tablanette = is_tablanette
	self.score = tablanette_score if is_tablanette else 0
	self.description = _compute_description()


func _compute_description() -> String:
	var parts: Array[String]
	for card in cards_to_capture:
		parts.append(card.get_display_value())
	var desc: String
	if parts.is_empty():
		desc = capturing_card.get_display_value()
	else:
		desc = capturing_card.get_display_value() + ">" + ",".join(parts)
	if is_tablanette:
		desc += " (Tablanette!)"
	return desc


func _to_string() -> String:
	return "Move: " + description + " tablanette=" + str(is_tablanette) + " score=" + str(score)

func get_capture_key() -> String:
	"""Canonical key for deduplication: capturing card + sorted captured cards."""
	var captured_keys: Array[String] = []
	for card in cards_to_capture:
		captured_keys.append(str(card.rank) + "_" + str(card.suit))
	captured_keys.sort()
	return capturing_card.get_display_value() + ">" + ",".join(captured_keys)
