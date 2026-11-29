extends "res://facility_menu.gd"

const Courses := preload("res://yakitori_stall_courses.gd")


func _init() -> void:
	super("YakitoriStall", Courses, Courses.ENTRANCE_ART,
		Vector2(0.5, 0.48), Vector2(0.5, 0.48), "", 25)
