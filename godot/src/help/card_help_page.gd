@tool
extends Node2D

@onready var _name: Label = $Name
@onready var _description: Label = $Description

@export var card_name: String:
	set(value):
		card_name = value
		if _name:
			_name.text = card_name

@export_custom(PROPERTY_HINT_MULTILINE_TEXT, "") var card_description: String:
	set(value):
		card_description = value
		if _description:
			_description.text = card_description


func _ready() -> void:
	_name.text = card_name
	_description.text = card_description
