extends "res://facility_menu.gd"

const Courses := preload("res://garden_courses.gd")


func _init() -> void:
	super("Garden", Courses, "res://assets/garden/entrance.webp",
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 32)
