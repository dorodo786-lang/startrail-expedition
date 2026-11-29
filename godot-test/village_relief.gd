extends RefCounted
## Shallow architectural relief. The complete original PNG remains one UV surface.
## New painted materials cover only side walls, roof returns and canopy undersides.
const FRONT := preload("res://village_relief.gdshader")
const SURFACE := preload("res://village_relief_surface.gdshader")
const SHADOW := preload("res://village_relief_shadow.gdshader")
const ROOT := "res://assets/village/relief/"
const GRID := 64

static func profile(id: String) -> Dictionary:
	# All coordinates refer to the whole PNG, never a cropped or extracted image.
	var p := {"depth": 1.35, "walls": Rect2(0.10,0.48,0.80,0.42), "roof": [], "roof_art": "terracotta-roof", "roof_tint": Color.WHITE, "features": [], "stall": false}
	match id:
		"bakery":
			p.roof = [Vector2(.03,.52),Vector2(.50,.105),Vector2(.97,.52)]
			p.features = [[Vector4(.33,.32,.68,.49),.15], [Vector4(.12,.68,.36,.88),.18]]
		"tearoom":
			p.walls = Rect2(.10,.46,.73,.42)
			p.roof = [Vector2(.035,.44),Vector2(.18,.27),Vector2(.45,.27),Vector2(.58,.18),Vector2(.71,.27),Vector2(.83,.27),Vector2(.96,.44)]
			p.roof_art = "slate-roof"
			p.roof_tint = Color(1.15,1.25,.55)
			p.features = [[Vector4(.14,.72,.44,.84),.24], [Vector4(.83,.49,.98,.63),.30]]
		"inn":
			p.depth = 1.65
			p.walls = Rect2(.08,.41,.84,.51)
			p.roof = [Vector2(.025,.40),Vector2(.11,.185),Vector2(.40,.185),Vector2(.50,.09),Vector2(.60,.185),Vector2(.89,.185),Vector2(.97,.40)]
			p.roof_art = "slate-roof"
			p.features = [[Vector4(.04,.52,.96,.61),.26], [Vector4(.13,.40,.30,.49),.20], [Vector4(.37,.40,.63,.48),.20], [Vector4(.71,.40,.87,.49),.20]]
		"restaurant":
			p.walls = Rect2(.17,.49,.69,.41)
			p.roof = [Vector2(.04,.48),Vector2(.50,.10),Vector2(.97,.48)]
			p.awning = Vector4(.30,.465,.86,.59)
			p.canopy_tint = Color(1.0,.61,.25)
			p.features = [[Vector4(.58,.70,.84,.79),.20], [Vector4(.02,.54,.16,.71),.32]]
		"workshop":
			p.depth = 1.65
			p.walls = Rect2(.09,.59,.81,.34)
			p.roof = [Vector2(.05,.575),Vector2(.18,.36),Vector2(.42,.36),Vector2(.50,.35),Vector2(.58,.36),Vector2(.82,.36),Vector2(.95,.575)]
			p.roof_art = "slate-roof"
			p.roof_tint = Color(1.28,.77,1.28)
			p.tower = Rect2(.43,.28,.14,.31)
			p.tower_roof = [Vector2(.39,.275),Vector2(.50,.14),Vector2(.61,.275)]
			p.features = [[Vector4(.14,.80,.36,.87),.22], [Vector4(.64,.80,.86,.87),.22]]
		"flower-shop":
			p.walls = Rect2(.14,.46,.75,.46)
			p.roof = [Vector2(.055,.445),Vector2(.19,.215),Vector2(.36,.215),Vector2(.50,.08),Vector2(.64,.215),Vector2(.81,.215),Vector2(.945,.445)]
			p.awning = Vector4(.195,.445,.825,.53)
			p.canopy_tint = Color(.67,.76,.42)
			p.features = [[Vector4(.47,.71,.83,.80),.25], [Vector4(.12,.75,.29,.91),.22]]
		"bathhouse":
			p.depth = 1.7
			p.walls = Rect2(.06,.55,.88,.32)
			p.roof = [Vector2(.02,.43),Vector2(.18,.285),Vector2(.35,.285),Vector2(.65,.285),Vector2(.82,.285),Vector2(.98,.43)]
			p.tower = Rect2(.35,.22,.30,.22)
			p.tower_roof = [Vector2(.31,.215),Vector2(.50,.14),Vector2(.69,.215)]
			p.features = [[Vector4(.035,.51,.97,.56),.26], [Vector4(.36,.56,.65,.71),.25], [Vector4(.18,.68,.31,.90),.25], [Vector4(.69,.68,.81,.90),.25]]
		"southern-chapel":
			p.depth = 1.65
			p.walls = Rect2(.09,.66,.82,.29)
			p.roof = [Vector2(.06,.65),Vector2(.38,.475),Vector2(.62,.475),Vector2(.94,.65)]
			p.roof_art = "slate-roof"
			p.tower = Rect2(.39,.25,.22,.42)
			p.tower_roof = [Vector2(.40,.235),Vector2(.50,.055),Vector2(.60,.235)]
			p.features = [[Vector4(.36,.39,.65,.43),.22], [Vector4(.32,.65,.69,.70),.26], [Vector4(.18,.81,.33,.87),.20], [Vector4(.67,.81,.82,.87),.20]]
		"yakitori-stall", "fruit-stall", "drink-stall", "snack-stall":
			p.stall = true
			p.depth = 1.05
			p.walls = Rect2(.19,.73,.62,.18)
			p.roof = [Vector2(.04,.30),Vector2(.50,.105),Vector2(.96,.30)]
			p.features = [[Vector4(.16,.70,.84,.91),.28], [Vector4(.13,.35,.21,.94),.10], [Vector4(.79,.35,.87,.94),.10]]
			if id == "fruit-stall":
				p.roof = []
				p.walls = Rect2(.20,.66,.59,.20)
				p.awning = Vector4(.12,.18,.87,.365)
				p.canopy_tint = Color(.64,.80,.30)
				p.features[0] = [Vector4(.18,.63,.82,.88),.28]
			elif id == "drink-stall":
				p.roof = [Vector2(.06,.36),Vector2(.50,.10),Vector2(.94,.36)]
				p.roof_art = "slate-roof"
				p.awning = Vector4(.17,.32,.83,.465)
				p.canopy_tint = Color(.35,.73,.90)
			elif id == "snack-stall":
				p.roof = [Vector2(.04,.32),Vector2(.50,.105),Vector2(.96,.32)]
				p.awning = Vector4(.15,.34,.85,.455)
				p.canopy_tint = Color(.79,.58,.87)
			else:
				p.features.append([Vector4(.12,.36,.87,.53),.38])
		_:
			return {}
	return p

static func _rect_weight(uv: Vector2, r: Vector4) -> float:
	var d := minf(minf(uv.x-r.x,r.z-uv.x),minf(uv.y-r.y,r.w-uv.y))
	return smoothstep(-.012,.015,d)

static func depth_at(p: Dictionary, uv: Vector2) -> float:
	var z := 0.0
	# Broad relief follows architectural landmarks, not the image's brightness.
	for feature: Array in p.features:
		z = maxf(z, _rect_weight(uv,feature[0])*float(feature[1]))
	var roof: Array = p.roof
	for i in range(roof.size()-1):
		var a: Vector2 = roof[i]
		var b: Vector2 = roof[i+1]
		var nearest := a+(b-a)*clampf((uv-a).dot(b-a)/(b-a).length_squared(),0.0,1.0)
		z = maxf(z,.22*(1.0-smoothstep(.012,.055,uv.distance_to(nearest))))
	if p.has("awning"):
		var r: Vector4 = p.awning
		var slope := lerpf(.12,.55,clampf((uv.y-r.y)/(r.w-r.y),0.0,1.0))
		z = maxf(z,_rect_weight(uv,r)*slope)
	return z

static func _point(uv: Vector2, size: Vector2, z: float) -> Vector3:
	return Vector3((uv.x-.5)*size.x,(.5-uv.y)*size.y,z)

static func _front_mesh(size: Vector2, p: Dictionary) -> ArrayMesh:
	var vertices := PackedVector3Array()
	var normals := PackedVector3Array()
	var uvs := PackedVector2Array()
	var indices := PackedInt32Array()
	for y in GRID+1:
		for x in GRID+1:
			var uv := Vector2(x,y)/float(GRID)
			var dx := (depth_at(p,uv+Vector2(.002,0))-depth_at(p,uv-Vector2(.002,0)))/(.004*size.x)
			var dy := (depth_at(p,uv+Vector2(0,.002))-depth_at(p,uv-Vector2(0,.002)))/(.004*size.y)
			vertices.append(_point(uv,size,depth_at(p,uv)))
			normals.append(Vector3(-dx,dy,1).normalized())
			uvs.append(uv)
	for y in GRID:
		for x in GRID:
			var a := y*(GRID+1)+x
			indices.append_array(PackedInt32Array([a,a+1,a+GRID+2,a,a+GRID+2,a+GRID+1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = vertices
	arrays[Mesh.ARRAY_NORMAL] = normals
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = indices
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
	return mesh

static func apply_to(board: MeshInstance3D, size: Vector2, id: String) -> void:
	var p := profile(id)
	if p.is_empty():
		return
	var texture: Texture2D = board.material_override.get_shader_parameter("illustration")
	var material := ShaderMaterial.new()
	material.shader = FRONT
	material.set_shader_parameter("illustration",texture)
	board.material_override = material
	board.mesh = _front_mesh(size,p)
	board.sorting_use_aabb_center = false
	board.set_meta("art_size",size)
	board.set_meta("relief_profile",p)
	board.set_meta("relief_hit_triangles",PackedVector3Array())
	var shadow_material := ShaderMaterial.new()
	shadow_material.shader = SHADOW
	shadow_material.set_shader_parameter("illustration",texture)
	_add_shadow(board,board.mesh,shadow_material)
	_walls(board,size,p.walls,float(p.depth),"warm-timber" if p.stall else "ivory-plaster")
	_roof(board,size,p.roof,float(p.depth),p.roof_art,p.roof_tint)
	if p.has("tower"):
		_walls(board,size,p.tower,float(p.depth)*.65,"ivory-plaster")
		_roof(board,size,p.tower_roof,float(p.depth)*.65,p.roof_art,p.roof_tint)
	if p.has("awning"):
		var a: Vector4 = p.awning
		var points := [_point(Vector2(a.x,a.y),size,-.12),_point(Vector2(a.z,a.y),size,-.12),_point(Vector2(a.z,a.w-.018),size,.40),_point(Vector2(a.x,a.w-.018),size,.40)]
		_surface(board,"CanopyUnderside",points,"awning-canvas",p.canopy_tint)
		# A shallow rear return is visible from the sides, inside the existing footprint.
		for edge: float in [a.x,a.z]:
			_surface(board,"CanopyReturn",[_point(Vector2(edge,a.y),size,-.12),_point(Vector2(edge,a.w-.018),size,.40),_point(Vector2(edge,a.w-.018),size,-.85),_point(Vector2(edge,a.y),size,-.85)],"awning-canvas",p.canopy_tint)
	set_visibility(board,1.0)

static func _walls(board: MeshInstance3D, size: Vector2, rect: Rect2, depth: float, material_id: String) -> void:
	var l := rect.position.x
	var r := rect.end.x
	var t := rect.position.y
	var b := rect.end.y
	var front := -.10
	_surface(board,"LeftReturn",[_point(Vector2(l,b),size,front),_point(Vector2(l,t),size,front),_point(Vector2(l,t),size,-depth),_point(Vector2(l,b),size,-depth)],material_id,Color(.89,.85,.77))
	_surface(board,"RightReturn",[_point(Vector2(r,t),size,front),_point(Vector2(r,b),size,front),_point(Vector2(r,b),size,-depth),_point(Vector2(r,t),size,-depth)],material_id,Color(.89,.85,.77))
	_surface(board,"RearWall",[_point(Vector2(l,t),size,-depth),_point(Vector2(r,t),size,-depth),_point(Vector2(r,b),size,-depth),_point(Vector2(l,b),size,-depth)],material_id,Color(.87,.84,.78))
	# A narrow painted timber beam ties each exposed return into the facade.
	for u: float in [l,r]:
		_surface(board,"EaveBeam",[_point(Vector2(u,t),size,front),_point(Vector2(u,t+.023),size,front),_point(Vector2(u,t+.023),size,-depth),_point(Vector2(u,t),size,-depth)],"warm-timber",Color(.67,.57,.45))

static func _roof(board: MeshInstance3D, size: Vector2, outline: Array, depth: float, material_id: String, tint: Color) -> void:
	for i in range(outline.size()-1):
		var a: Vector2 = outline[i]
		var b: Vector2 = outline[i+1]
		_surface(board,"RoofReturn",[_point(a,size,-.08),_point(b,size,-.08),_point(b,size,-depth),_point(a,size,-depth)],material_id,tint)

static func _surface(board: MeshInstance3D, title: String, points: Array, material_id: String, tint: Color) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var normal: Vector3 = (points[1]-points[0]).cross(points[2]-points[0]).normalized()
	# Roof tops face up; returns face outside their shell.
	if title == "RoofReturn" and normal.y < 0:
		normal = -normal
	if title == "LeftReturn":
		normal = Vector3.LEFT
	if title == "RightReturn":
		normal = Vector3.RIGHT
	if title == "RearWall":
		normal = Vector3.FORWARD
	var width: float = points[0].distance_to(points[1])/2.0
	var height: float = points[1].distance_to(points[2])/2.0
	var uv := [Vector2.ZERO,Vector2(width,0),Vector2(width,height),Vector2(0,height)]
	var hit_triangles: PackedVector3Array = board.get_meta("relief_hit_triangles")
	for i: int in [0,1,2,0,2,3]:
		surface.set_normal(normal)
		surface.set_uv(uv[i])
		surface.add_vertex(points[i])
		hit_triangles.append(points[i])
	board.set_meta("relief_hit_triangles",hit_triangles)
	var material := ShaderMaterial.new()
	material.shader = SURFACE
	material.set_shader_parameter("material_art",load(ROOT+material_id+".png"))
	material.set_shader_parameter("tint",tint)
	var node := MeshInstance3D.new()
	node.name = title
	node.mesh = surface.commit()
	node.material_override = material
	# Keep architectural returns behind their own illustration in the transparent pass.
	# Use depth sorting, not global render priority, so foreground trees still occlude it.
	node.sorting_use_aabb_center = false
	node.sorting_offset = -2.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	board.add_child(node)
	_add_shadow(node,node.mesh,StandardMaterial3D.new())

static func _add_shadow(parent: MeshInstance3D, mesh: Mesh, material: Material) -> void:
	var shadow := MeshInstance3D.new()
	shadow.name = "ReliefShadow"
	shadow.mesh = mesh
	shadow.material_override = material
	shadow.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	parent.add_child(shadow)

static func set_visibility(board: MeshInstance3D, opacity: float) -> void:
	(board.material_override as ShaderMaterial).set_shader_parameter("visibility",opacity)
	for node: Node in board.get_children():
		if node is MeshInstance3D:
			if node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
				node.visible = opacity > .45
			else:
				set_visibility(node,opacity)

static func ray_hits(board: MeshInstance3D, mask: BitMap, origin: Vector3, camera_position: Vector3) -> bool:
	var from := board.to_local(origin)
	var to := board.to_local(camera_position)
	var p: Dictionary = board.get_meta("relief_profile")
	# Most buildings are behind the party; reject those without testing every return.
	if (from.z>.60 and to.z>.60) or (from.z<-float(p.depth) and to.z<-float(p.depth)):
		return false
	var direction := to-from
	if absf(direction.z)<.001:
		return false
	var size: Vector2 = board.get_meta("art_size")
	# Solve the shallow height field along the camera ray, then use the original alpha.
	var t := -from.z/direction.z
	var uv := Vector2.ZERO
	for iteration in 4:
		var hit := from+direction*t
		uv = Vector2(.5+hit.x/size.x,.5-hit.y/size.y)
		t = (depth_at(p,uv)-from.z)/direction.z
	if t>0 and t<1 and uv.x>=0 and uv.x<1 and uv.y>=0 and uv.y<1:
		if mask.get_bitv(Vector2i(uv*Vector2(mask.get_size()))):
			return true
	# New side faces also count as occluders; open stall windows remain open.
	var triangles: PackedVector3Array = board.get_meta("relief_hit_triangles")
	for i in range(0,triangles.size(),3):
		if Geometry3D.segment_intersects_triangle(from,to,triangles[i],triangles[i+1],triangles[i+2]) != null:
			return true
	return false
