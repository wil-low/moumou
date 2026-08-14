class_name Card extends Area2D

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _suit: Sprite2D = $CollisionShape2D/Suit
@onready var _back: Sprite2D = $Back
@onready var _rank_label: Label = $CollisionShape2D/Rank

# 9 ranks for Moumou (6-A)
enum Rank {
	Six = 0,
	Seven,
	Eight,
	Nine,
	Ten,
	Jack,
	Queen,
	King,
	Ace
}

enum Suit { CLUBS, DIAMONDS, HEARTS, SPADES }

const RANK_NAMES: String = "6789TJQKA"
var RANK_LABELS: Array[String] = ["6", "7", "8", "9", "T", "J", "Q", "K", "A"]
const SUIT_NAMES: String = "cdhs"

const RANKS_PER_TYPE := 4
const NUM_RANKS := 9

static func cards_equal(a: Array[Card], b: Array[Card]) -> bool:
	if a.size() != b.size():
		return false
	for i in a.size():
		if not a[i].equals(b[i]):
			return false
	return true

func equals(other: Card) -> bool:
	return rank == other.rank and suit == other.suit

var rank: Card.Rank = Card.Rank.Ace:
	get:
		return rank
	set(value):
		rank = value
		_update_display()

var suit: Card.Suit = Card.Suit.CLUBS:
	get:
		return suit
	set(value):
		suit = value
		_update_display()

var faceup: bool = true:
	get:
		return faceup
	set(value):
		faceup = value
		_update_display()

var selected: bool = false:
	set(value):
		if faceup and _back:
			_back.modulate.a = 0.4 if value else 0
			selected = value

func _update_display() -> void:
	if _back == null:
		return
	_back.frame = 0 if faceup else 1
	if faceup:
		_back.modulate.a = 0
		_suit.frame = suit
		_rank_label.text = RANK_LABELS[rank]
		_collision_shape.modulate.a = 0.6 if suit == Card.Suit.DIAMONDS or suit == Card.Suit.HEARTS else 1
	else:
		_back.modulate.a = 1

## Hand score value for round-over scoring: J=20, A=15, K/Q=10, others=0
func get_value() -> int:
	match rank:
		Rank.Jack: return 20
		Rank.Ace: return 15
		Rank.King, Rank.Queen: return 10
		_: return 0


func _ready() -> void:
	faceup = true
	rank = Card.Rank.Ace
	_back.frame = 0
	selected = false


func get_display_value() -> String:
	return RANK_NAMES[rank] + SUIT_NAMES[suit]


func get_rank_char() -> String:
	return RANK_NAMES[rank]
