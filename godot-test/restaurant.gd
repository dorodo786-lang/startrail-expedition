extends "res://facility_menu.gd"

const Courses := preload("res://restaurant_courses.gd")


func _init() -> void:
	super("Restaurant", Courses, Courses.HOST_ART,
		Vector2(0.51, 0.5), Vector2(0.5, 0.5), "", 26)
