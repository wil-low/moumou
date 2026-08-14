class_name Scores
extends Node2D

signal back_pressed

var _players: Array[Node2D]
@onready var _total: Label = $RowTitles/Total

var max_score: int = 0:
	set(value):
		_total.text = "GOAL:" + str(value)


func _ready() -> void:
	_players = [$Players/P0, $Players/P1, $Players/P2]


func set_values(values: Array[Dictionary]) -> void:
	for p in _players:
		p.hide()
	for item in values:
		var p := _players[item["player_idx"]]
		p.set_values(
			item["player_idx"],
			item["prev_score"],
			item["card_pts"],
			item["tablanette"],
			item["cards_count"],
			item["most_cards"]
		)
		p.show()


func _on_button_pressed() -> void:
	back_pressed.emit()
