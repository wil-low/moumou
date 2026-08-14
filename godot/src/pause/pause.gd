extends Node2D

signal resume_pressed
signal stats_pressed
signal help_pressed
signal mode_changed(mode: int)  # 0=HH, 1=HA, 2=AIH, 3=AA
signal exit_pressed

@onready var _mode_panel: Node = $ModePanel

var _current_mode: int = 0

func _ready() -> void:
	_update_mode_buttons()

func _on_resume_button_pressed() -> void:
	hide()
	resume_pressed.emit()


func _on_stats_button_pressed() -> void:
	hide()
	stats_pressed.emit()


func _on_help_button_pressed() -> void:
	hide()
	help_pressed.emit()


func _on_mode_button_pressed() -> void:
	_mode_panel.visible = not _mode_panel.visible


func _on_mode_hh_pressed() -> void:
	_current_mode = 0
	_update_mode_buttons()
	_mode_panel.visible = false
	mode_changed.emit(0)


func _on_mode_ha_pressed() -> void:
	_current_mode = 1
	_update_mode_buttons()
	_mode_panel.visible = false
	mode_changed.emit(1)


func _on_mode_aih_pressed() -> void:
	_current_mode = 2
	_update_mode_buttons()
	_mode_panel.visible = false
	mode_changed.emit(2)


func _on_mode_aa_pressed() -> void:
	_current_mode = 3
	_update_mode_buttons()
	_mode_panel.visible = false
	mode_changed.emit(3)


func _on_exit_button_pressed() -> void:
	hide()
	exit_pressed.emit()


func _update_mode_buttons() -> void:
	var buttons := [_mode_panel.get_node("ModeVBox/HHButton"),
		_mode_panel.get_node("ModeVBox/HAButton"),
		_mode_panel.get_node("ModeVBox/AIHButton"),
		_mode_panel.get_node("ModeVBox/AAButton")]
	for i in buttons.size():
		buttons[i].modulate = Color.WHITE if i == _current_mode else Color(0.5, 0.5, 0.5)
