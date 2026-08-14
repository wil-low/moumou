class_name Player
extends Node2D

const _DECK_SCENE := preload("res://deck/deck.tscn")

signal move_chosen(move: Move)
signal card_clicked(card: Card)

enum AI_Level {
	Disabled = -1,
	Human = 0,
	Level_1,
	Level_2,
	Level_3,
	Level_4,
}

var _active: bool = true

# Player state
enum State { IDLE, HUMAN_SELECT }
var _state: State = State.IDLE

@export var idx: int = 0
@onready var hand: Deck = $Hand
@onready var _badge: Sprite2D = $Badge
@onready var current_mark: ColorRect = $Current

var ai_level: AI_Level = AI_Level.Level_1:
	get:
		return ai_level
	set(value):
		ai_level = value
		if ai_level > AI_Level.Human:
			_badge.frame = ai_level - 1
		_badge.visible = ai_level > AI_Level.Human

var previous_score: int = 0     # accumulated game score (from previous rounds)
var round_score: int = 0        # points accumulated this round
var tablanette_points: int = 0  # total points from Tablanettes
var captured_card_points: int = 0  # points from captured cards (this round)
var captured_card_count: int = 0  # number of captured cards


func add_card(card: Card) -> void:
	if is_human():
		card.input_event.connect(_on_card_input_event.bind(card))
	hand.add_card(card)


func is_human() -> bool:
	return ai_level == AI_Level.Human


func is_empty() -> bool:
	return hand.get_card_count() == 0


func is_active() -> bool:
	return ai_level > AI_Level.Disabled and _active


func clear_hand() -> void:
	hand.clear()


func register_capture(card: Card) -> void:
	captured_card_count += 1
	captured_card_points += Capture.compute_card_points(card)


# ─── Capture helpers ────────────────────────────────────────────────────────

func get_capture_options(table_cards: Array[Card]) -> Array[Move]:
	"""Return all valid captures for this player's hand against the given table."""
	var options: Array[Move] = []
	for card in hand.get_children():
		if card is Card:
			var captures := Capture.compute_all_captures(table_cards, card)
			options.append_array(captures)
	return options


func play_card(card: Card, table_cards: Array[Card]) -> Array[Move]:
	"""Attempt to play a card against the table. Returns all valid Move options."""
	return Capture.compute_all_captures(table_cards, card)


# ─── Human input handler ────────────────────────────────────────────────────

func _on_card_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, card: Card) -> void:
	if _state == State.HUMAN_SELECT and event.is_action_pressed("left_click"):
		hand.unselect()
		card.selected = true
		card_clicked.emit(card)


# ─── AI entry point ─────────────────────────────────────────────────────────

func ai_play(table_cards: Array[Card]) -> void:
	var options := get_capture_options(table_cards)
	var my_move := _ai_select_capture(options, table_cards, self, ai_level)
	if my_move:
		move_chosen.emit(my_move)


# ─── AI helpers (moved from src/ai/capture_ai.gd) ───────────────────────────

static func _ai_select_capture(valid_moves: Array[Move], table_cards: Array[Card],
		player: Player, level: int) -> Move:
	if valid_moves.is_empty():
		return null
	if level <= 1:
		return _ai_level_1(valid_moves, table_cards, player)
	elif level <= 2:
		return _ai_level_2(valid_moves, table_cards, player)
	elif level <= 3:
		return _ai_level_3(valid_moves, table_cards, player)
	else:
		return _ai_level_4(valid_moves, table_cards, player)

static func _ai_level_1(valid_moves: Array[Move], _table_cards: Array[Card],
		_player: Player) -> Move:
	var best: Move = valid_moves[0]
	var best_score: int = _ai_capture_value(best)
	for move in valid_moves:
		var val := _ai_capture_value(move)
		if val > best_score:
			best = move
			best_score = val
	return best

static func _ai_level_2(valid_moves: Array[Move], table_cards: Array[Card],
		player: Player) -> Move:
	var best: Move = valid_moves[0]
	var best_score: float = _ai_evaluate_move(valid_moves[0], table_cards, player)
	for move in valid_moves:
		var val := _ai_evaluate_move(move, table_cards, player)
		if val > best_score:
			best = move
			best_score = val
	return best

static func _ai_level_3(valid_moves: Array[Move], table_cards: Array[Card],
		player: Player) -> Move:
	var best: Move = valid_moves[0]
	var best_score: float = _ai_evaluate_move(valid_moves[0], table_cards, player)
	for move in valid_moves:
		var val := _ai_evaluate_move(move, table_cards, player)
		if val > best_score:
			best = move
			best_score = val
	return best

static func _ai_level_4(valid_moves: Array[Move], table_cards: Array[Card],
		player: Player) -> Move:
	var best: Move = valid_moves[0]
	var best_score: float = _ai_evaluate_move(valid_moves[0], table_cards, player)
	for move in valid_moves:
		var val := _ai_evaluate_move(move, table_cards, player)
		if val > best_score:
			best = move
			best_score = val
	return best

static func _ai_capture_value(move: Move) -> int:
	var val: int = 0
	if move.is_tablanette:
		val += 100
	val += move.score
	if move.capturing_card.rank == Card.Rank.Jack:
		val -= 5
	return val

static func _ai_evaluate_move(move: Move, table_cards: Array[Card],
		player: Player) -> float:
	var score: float = float(_ai_capture_value(move))
	if move.is_tablanette:
		score += 100.0
	var remaining_after: Array[Card] = table_cards.duplicate()
	for captured in move.cards_to_capture:
		remaining_after.erase(captured)
	score -= _ai_dangerous_cards_value(remaining_after) * 2.0
	if player.ai_level >= Player.AI_Level.Level_3:
		score -= _ai_dangerous_cards_value(remaining_after) * 0.5
	if player.ai_level >= Player.AI_Level.Level_4:
		var avg_remaining := _ai_avg_table_value(remaining_after)
		score -= avg_remaining * 0.3
	return score

static func _ai_dangerous_cards_value(cards: Array[Card]) -> int:
	var total: int = 0
	for card in cards:
		if card.suit == Card.Suit.CLUBS and card.rank == Card.Rank.Two:
			total += 1
		elif card.rank in [Card.Rank.Ace, Card.Rank.King, Card.Rank.Queen, Card.Rank.Jack]:
			total += 1
		elif card.rank == Card.Rank.Ten and card.suit != Card.Suit.DIAMONDS:
			total += 1
		elif card.rank == Card.Rank.Ten and card.suit == Card.Suit.DIAMONDS:
			total += 2
	return total

static func _ai_avg_table_value(cards: Array[Card]) -> float:
	if cards.is_empty():
		return 0.0
	var total: int = 0
	for card in cards:
		total += card.get_point_value()
	return float(total) / float(cards.size())
