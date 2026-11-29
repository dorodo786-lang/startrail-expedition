extends "res://facility_menu.gd"

const Courses := preload("res://inn_courses.gd")


func _init() -> void:
	super("Inn", Courses, Courses.HOST_ART,
		Vector2(0.43, 0.5), Vector2(0.48, 0.5), "", 25)
