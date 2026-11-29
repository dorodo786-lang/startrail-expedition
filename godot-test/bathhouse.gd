extends "res://facility_menu.gd"

const Courses := preload("res://bathhouse_courses.gd")


func _init() -> void:
	super("Bathhouse", Courses, "res://assets/bathhouse/host.webp",
		Vector2(0.52, 0.5), Vector2(0.36, 0.5), SHARED_BUTTON_ART, 38)
