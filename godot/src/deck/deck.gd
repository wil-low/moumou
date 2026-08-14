class_name Deck extends Node2D

var _selected_cards: Array[int] = []

@export var card_scene: PackedScene
@export var fan_offset := 0
@export var max_show := -1  # -1 = no limit, 0..N = max fanned; extras stack under last

const NUM_RANKS := 9  # 6-A
const RANKS_PER_TYPE := 4


func clear() -> void:
	clear_selection()
	while true:
		var c := pop()
		if c:
			c.queue_free()
		else:
			break


func prepare_standard() -> void:
	"""Prepare a 36-card Moumou deck: 9 ranks (6-A) × 4 suits."""
	clear()
	var cards := []
	for s in range(Card.Suit.size()):
		for r in range(NUM_RANKS):
			cards.append({"rank": r, "suit": s})
	shuffle()
	for c_data in cards:
		_create_and_add(c_data.rank, c_data.suit)


func shuffle(seed: int = -1) -> void:
	"""Fisher-Yates shuffle with optional seed for reproducibility."""
	var arr := []
	for child in get_children():
		arr.append(child)
	
	var rng := RandomNumberGenerator.new()
	if seed >= 0:
		rng.seed = seed
	
	for i in range(arr.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var tmp: Node = arr[i]
		arr[i] = arr[j]
		arr[j] = tmp
	
	clear()
	for c in arr:
		add_child(c)


func draw_card() -> Card:
	"""Return top card and remove from deck."""
	return pop()


func is_empty() -> bool:
	return get_child_count() == 0


func pop() -> Card:
	if get_child_count() > 0:
		var c := get_child(0)
		remove_child(c)
		return c
	return null


func unselect() -> void:
	for c in get_children():
		c.selected = false


func shift_to(idx: int) -> void:
	for i in range(idx, get_child_count()):
		var pos := Vector2(global_position.x + i * fan_offset, global_position.y)
		Animator.move_card(get_child(i), pos)


func _create_and_add(rank: int, suit: int) -> Card:
	var c := card_scene.instantiate()
	add_child(c)
	c.rank = rank
	c.suit = suit
	return c


func add_card(card: Card) -> void:
	card.reparent(self)


func prepend_card(card: Card) -> void:
	card.reparent(self)
	move_child(card, 0)


func insert_card_at(card: Card, index: int) -> void:
	card.reparent(self)
	if index > get_child_count():
		index = get_child_count()
	move_child(card, index)


func remove_card(card: Card) -> Card:
	var c := card
	remove_child(c)
	return c


func card_selected(idx: int, selected: bool) -> void:
	if selected:
		if not _selected_cards.has(idx):
			_selected_cards.append(idx)
	else:
		_selected_cards.erase(idx)


func clear_selection() -> void:
	_selected_cards.clear()


func _is_card_selected(idx: int) -> bool:
	return _selected_cards.has(idx)


func get_selected_count() -> int:
	return _selected_cards.size()


func get_selected_cards() -> Array[Card]:
	var result: Array[Card]
	for idx in _selected_cards:
		result.append(get_child(idx))
	return result


func get_append_position() -> Vector2:
	# Stack cards under the last visible when we've reached max_show
	if max_show >= 0 and get_child_count() >= max_show:
		var last_idx := max_show - 1
		return Vector2(
			global_position.x + last_idx * fan_offset,
			global_position.y
		)
	return Vector2(global_position.x + get_child_count() * fan_offset, global_position.y)


func get_card_count() -> int:
	return get_child_count()
