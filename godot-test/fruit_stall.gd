extends "res://facility_menu.gd"

const Courses := preload("res://fruit_stall_courses.gd")


func _init() -> void:
	super("FruitStall", Courses, Courses.ENTRANCE_ART,
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 29)
