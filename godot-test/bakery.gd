extends "res://facility_menu.gd"

const Courses := preload("res://bakery_courses.gd")


func _init() -> void:
	super("Bakery", Courses, "res://assets/bakery/host.webp",
		Vector2(0.5, 0.37), Vector2(0.5, 0.42), "", 32)
