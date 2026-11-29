extends "res://facility_menu.gd"

const Courses := preload("res://snack_stall_menu.gd")


func _init() -> void:
	super("SnackStall", Courses, "res://assets/snack_stall/host.webp",
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 29, false)
