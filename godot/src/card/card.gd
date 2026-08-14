class_name Card extends Area2D

@onready var _collision_shape: CollisionShape2D = $CollisionShape2D
@onready var _suit: Sprite2D = $CollisionShape2D/Suit
@onready var _back: Sprite2D = $Back
@onready var _rank_label: Label = $CollisionShape2D/Rank

# 13 ranks for standard 52-card deck
enum Rank {
	Two = 0,
	Three,
	Four,
	Five,
	Six,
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

const RANK_NAMES: String = "23456789TJQKA"
var RANK_LABELS: Array[String] = [
	"2", "3", "4", "5", "6", "7", "8", "9", String.chr(237) + "0", "J", "Q", "K", "A"
]
const SUIT_NAMES: String = "cdhs"

const RANKS_PER_TYPE := 4
const NUM_RANKS := 13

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

## Capture point value: 2-9 face, 10=10, Ace=1/11 (caller chooses), Q=13, K=14, J=0
func get_point_value() -> int:
	match rank:
		Rank.Two: return 2
		Rank.Three: return 3
		Rank.Four: return 4
		Rank.Five: return 5
		Rank.Six: return 6
		Rank.Seven: return 7
		Rank.Eight: return 8
		Rank.Nine: return 9
		Rank.Ten: return 10
		Rank.Jack: return 0
		Rank.Queen: return 13
		Rank.King: return 14
		Rank.Ace: return 1
	return 0


func _ready() -> void:
	faceup = true
	rank = Card.Rank.Ace
	_back.frame = 0
	selected = false


func get_display_value() -> String:
	return RANK_NAMES[rank] + SUIT_NAMES[suit]


func get_rank_char() -> String:
	return RANK_NAMES[rank]
