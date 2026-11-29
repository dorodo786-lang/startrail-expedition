extends RefCounted

const Catalog := preload("res://data/facility_event_data.gd")


static func service(facility: String, course: int) -> Dictionary:
	return Catalog.DATA.facilities[facility].services[course]


static func events_for(facility: String, course: int) -> Array:
	return service(facility, course).events


static func facility_name(facility: String) -> String:
	return Catalog.DATA.facilities[facility].name


static func resolve_art(event: Dictionary, legacy_path: String) -> String:
	# Only explicitly approved art replaces the reference; merely copying a file is not approval.
	if event.art_status == "approved" and ResourceLoader.exists(event.art_path):
		var texture := load(event.art_path) as Texture2D
		if texture != null and absf(float(texture.get_width()) / texture.get_height() - 9.0 / 16.0) < 0.015:
			return event.art_path
	return legacy_path
