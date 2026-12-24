extends RefCounted
## Horizonte visual de baixo custo: continua o relevo alem dos chunks jogaveis.
## Sem colisao, NPCs, recursos ou estados de rede; a distancia e so visual.
const TERRAIN := preload("res://landscape_terrain.gd")
const OUTER_CHUNKS := 10
const SUBDIVISIONS_PER_CHUNK := 4
const FADE_END := 164.0
const QUAD_ORDER := [
	Vector2i(0,0), Vector2i(1,0), Vector2i(0,1),
	Vector2i(1,0), Vector2i(1,1), Vector2i(0,1)
]

static func build(center: Vector2i, loaded_radius: int, chunk_size: int) -> MeshInstance3D:
	var horizon := MeshInstance3D.new()
	horizon.name = "HorizonteDistante"
	horizon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var step := float(chunk_size)/float(SUBDIVISIONS_PER_CHUNK)
	var grid_count := (OUTER_CHUNKS*2+1)*SUBDIVISIONS_PER_CHUNK
	var first_x := float((center.x-OUTER_CHUNKS)*chunk_size)
	var first_z := float((center.y-OUTER_CHUNKS)*chunk_size)
	var near_left := float((center.x-loaded_radius)*chunk_size)
	var near_right := float((center.x+loaded_radius+1)*chunk_size)
	var near_top := float((center.y-loaded_radius)*chunk_size)
	var near_bottom := float((center.y+loaded_radius+1)*chunk_size)
	var origin := Vector2((float(center.x)+.5)*float(chunk_size),(float(center.y)+.5)*float(chunk_size))
	var fade_start := maxf(96.0,float(loaded_radius+1)*float(chunk_size)+10.0)

	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	# As alturas sao calculadas apenas uma vez por vertice (nao por triangulo).
	var cached_vertices: Dictionary = {}
	for z_index in range(grid_count):
		var z := first_z+float(z_index)*step
		for x_index in range(grid_count):
			var x := first_x+float(x_index)*step
			# Nunca cobrir ou duplicar a malha do terreno jogavel.
			if x>=near_left and x+step<=near_right and z>=near_top and z+step<=near_bottom:
				continue
			for corner in QUAD_ORDER:
				var grid_key: Vector2i = Vector2i(x_index,z_index)+corner
				if not cached_vertices.has(grid_key):
					var vx := first_x+float(grid_key.x)*step
					var vz := first_z+float(grid_key.y)*step
					var y := TERRAIN.height_at(vx,vz)
					var distance := maxf(absf(vx-origin.x),absf(vz-origin.y))
					var color := Color("#d1d5bc").lerp(Color("#a8b5a2"),clampf((y-3.0)/13.0,0.0,1.0))
					color.a = 1.0-smoothstep(fade_start,FADE_END,distance)
					cached_vertices[grid_key] = [Vector3(vx,y,vz),color]
				var vertex_data: Array = cached_vertices[grid_key]
				var vertex_position: Vector3 = vertex_data[0]
				var vertex_color: Color = vertex_data[1]
				surface.set_uv(Vector2(vertex_position.x,vertex_position.z)*.5)
				surface.set_color(vertex_color)
				surface.add_vertex(vertex_position)
	surface.generate_normals()
	horizon.mesh = surface.commit()

	var background := StandardMaterial3D.new()
	background.albedo_color = Color.WHITE
	background.albedo_texture = preload("res://grass.png")
	background.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	background.vertex_color_use_as_albedo = true
	background.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	background.cull_mode = BaseMaterial3D.CULL_DISABLED
	background.roughness = 1.0
	horizon.material_override = background
	build_distant_river(horizon,first_x,first_z,first_x+grid_count*step,first_z+grid_count*step,near_left,near_right,near_top,near_bottom,origin,fade_start)
	return horizon

## A single cheap visual river strip in the horizon; no collision or simulation.
static func build_distant_river(horizon: MeshInstance3D, first_x: float, first_z: float, last_x: float, last_z: float, near_left: float, near_right: float, near_top: float, near_bottom: float, origin: Vector2, fade_start: float) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var count := 0
	var z := first_z
	while z < last_z:
		var next_z := minf(z+2.0,last_z)
		var left_a := TERRAIN.river_x(z)-TERRAIN.RIVER_HALF_WIDTH
		var right_a := TERRAIN.river_x(z)+TERRAIN.RIVER_HALF_WIDTH
		var left_b := TERRAIN.river_x(next_z)-TERRAIN.RIVER_HALF_WIDTH
		var right_b := TERRAIN.river_x(next_z)+TERRAIN.RIVER_HALF_WIDTH
		# Near chunks already contain water. Clip distant strip to outside their rectangle.
		var intervals: Array[Vector2] = [Vector2(first_x,last_x)]
		if z>=near_top and next_z<=near_bottom:
			intervals = [Vector2(first_x,near_left),Vector2(near_right,last_x)]
		for interval in intervals:
			var a0 := maxf(left_a,interval.x)
			var a1 := minf(right_a,interval.y)
			var b0 := maxf(left_b,interval.x)
			var b1 := minf(right_b,interval.y)
			if a1<=a0 and b1<=b0:
				continue
			if a1<a0:
				a0 = a1
			if b1<b0:
				b0 = b1
			var y := TERRAIN.WATER_LEVEL
			var vertices := [Vector3(a0,y,z),Vector3(a1,y,z),Vector3(b0,y,next_z),Vector3(a1,y,z),Vector3(b1,y,next_z),Vector3(b0,y,next_z)]
			for point: Vector3 in vertices:
				var distance := maxf(absf(point.x-origin.x),absf(point.z-origin.y))
				var shade := Color(.15,.43,.59,.77*(1.0-smoothstep(fade_start,FADE_END,distance)))
				surface.set_color(shade)
				surface.set_normal(Vector3.UP)
				surface.add_vertex(point)
				count += 1
		z = next_z
	if count==0:
		return
	var water := MeshInstance3D.new()
	water.name = "RioDistanteVisual"
	water.mesh = surface.commit()
	water.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = .65
	water.material_override = mat
	horizon.add_child(water)
