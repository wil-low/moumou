extends Node2D

signal exited

@onready var _title: Label = $Title
@onready var _scores: Label = $Scores


func set_values(winner: int, game_scores: Array[int], players: Array[Player]) -> void:
	_title.text = "PLAYER %d WINS!" % [winner]
	var s: String
	for i in game_scores.size():
		if players[i].is_active():
			s += "P%d: %3d\n" % [i, game_scores[i]]
	_scores.text = s


func _on_exit_pressed() -> void:
	exited.emit()
