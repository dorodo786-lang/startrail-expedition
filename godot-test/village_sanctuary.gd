extends Node3D
## The roof ornament is an independent image/node, ready for future story ownership.
const Layout := preload("res://village_layout.gd")
const ROOT := "res://assets/village/south/"
const FACADE := preload("res://village_facade.gdshader")
const BuildingArt := preload("res://village_building_art.gd")
var building: MeshInstance3D
var rainbow_star: MeshInstance3D
var star_socket: Marker3D
var building_mask: BitMap
var building_height := 0.0

func _ready() -> void:
	var metrics: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(ROOT+"metrics.json"))
	building = _board("southern-chapel", Layout.CHAPEL_WIDTH, metrics)
	building.name = "ChapelFacade"
	var rect: Array = metrics["southern-chapel"].visible_rect
	var scale: float = Layout.CHAPEL_WIDTH / rect[2]
	building_height = rect[3]*scale
	building.position.y = 0.14+(rect[1]+rect[3]-metrics["southern-chapel"].size[1]*0.5)*scale
	add_child(building)
	BuildingArt.apply_to(building, "southern-chapel")
	var image: Image = (building.material_override as ShaderMaterial).get_shader_parameter("illustration").get_image()
	if image.is_compressed():
		image.decompress()
	building_mask = BitMap.new()
	building_mask.create_from_image_alpha(image, 0.25)
	star_socket = Marker3D.new()
	star_socket.name = "RoofStarSocket"
	star_socket.position = Vector3(0, 0.14+building_height+0.72, 0.05)
	add_child(star_socket)
	rainbow_star = _board("rainbow-star", 1.8, metrics)
	rainbow_star.name = "RainbowStar"
	rainbow_star.set_meta("story_object", "chapel_rainbow_star")
	star_socket.add_child(rainbow_star)
	# Local light belongs to the star and follows it if it is reparented later.
	var light := OmniLight3D.new()
	light.name = "StarLight"
	light.light_color = Color("#e9d6ff")
	light.light_energy = 0.6
	light.omni_range = 4.0
	rainbow_star.add_child(light)

func _board(id: String, width: float, metrics: Dictionary) -> MeshInstance3D:
	var texture := load(ROOT+id+".png") as Texture2D
	var rect: Array = metrics[id].visible_rect
	var shape := QuadMesh.new()
	shape.size = texture.get_size()*(width/rect[2])
	var material := ShaderMaterial.new()
	material.shader = FACADE
	material.set_shader_parameter("illustration", texture)
	var board := MeshInstance3D.new()
	board.mesh = shape
	board.material_override = material
	board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return board
