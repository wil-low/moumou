extends Node2D

@onready var _player: Label = $Player
@onready var _prev_total: Label = $PrevTotal
@onready var _card_pts: Label = $CardPts
@onready var _tablanette: Label = $Tablanette
@onready var _captured_count: Label = $CapturedCount
@onready var _total: Label = $Total

func set_values(player_idx: int, prev_total: int, card_pts: int, tablanette: int, captured_count: int, most_cards: int) -> void:
	_player.text = "P" + str(player_idx)
	_prev_total.text = str0(prev_total)
	_card_pts.text = str0(card_pts)
	_tablanette.text = str0(tablanette)
	_captured_count.text = str0(captured_count)
	_total.text = str(prev_total + card_pts + tablanette + most_cards)

func str0(value: int) -> String:
	return str(value) if value != 0 else ""
