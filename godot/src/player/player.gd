class_name Player
extends Node2D

const _DECK_SCENE := preload("res://deck/deck.tscn")

signal move_chosen(move: Move)
signal card_clicked(card: Card)

# Moumou move: a card play + optional suit demand
class Move:
	var card: Card
	var cards: Array[Card]  # combo cards
	var suit: Card.Suit
	func _init(p_card: Card = null, p_cards: Array[Card] = [], p_suit: Card.Suit = -1):
		card = p_card
		cards = p_cards
		suit = p_suit

enum AI_Level {
	Human = 0,
	Level_1,
	Level_2,
}

var _active: bool = true

# Player state
enum State { IDLE, HUMAN_SELECT }
var _state: State = State.IDLE

@export var idx: int = 0
var hand = null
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


func _ready() -> void:
	hand = $Hand as Deck

func add_card(card: Card) -> void:
	if is_human():
		card.input_event.connect(_on_card_input_event.bind(card))
	hand.add_card(card)


func is_human() -> bool:
	return ai_level == AI_Level.Human


func is_empty() -> bool:
	return hand.get_card_count() == 0


func is_active() -> bool:
	return _active


func clear_hand() -> void:
	hand.clear()


# ─── Human input handler ────────────────────────────────────────────────────

func _on_card_input_event(_viewport: Node, event: InputEvent, _shape_idx: int, card: Card) -> void:
	if _state == State.HUMAN_SELECT and event.is_action_pressed("left_click"):
		hand.unselect()
		card.selected = true
		card_clicked.emit(card)
