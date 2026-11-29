extends "res://facility_menu.gd"

const Courses := preload("res://drink_stall_courses.gd")


func _init() -> void:
	super("DrinkStall", Courses, Courses.ENTRANCE_ART,
		Vector2(0.5, 0.5), Vector2(0.5, 0.5), "", 29)


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	super._ready()
