extends RefCounted
# Satu indeks per area. Mesh dan material asli tetap dipakai di luar pandangan.
const PATCH = preload("res://rumput/taman.gd")
const CUT = preload("res://shaders/portal_cut.gdshader")
var boats := []
var grass := []
var cells := {}
var painted := {}
var materials := {}
var shapes := {}
var fade := 0.0
var elapsed := 0.0

func setup(root: Node3D, portal) -> void:
	var count := 0
	for obj in root.find_children("*","MeshInstance3D",true,false):
		var m := obj as MeshInstance3D
		var label := String(m.name)
		if m.mesh == null or label in ["Daratan","Sungai"]: continue
		var box: AABB = m.global_transform * m.get_aabb()
		if label.begins_with("Perahu"):
			var base := m.transform
			var depth := -m.get_aabb().position.y
			base.origin.y = portal.data.sungai.tinggi_air + depth * 0.79
			boats.append([m,base,depth])
			m.transform = base
			continue
		if label.begins_with("Tanaman") and m.get_aabb().size.y < 1.6:
			count += 1
			if count%4==1:
				var pos := m.global_position
				var h:float = portal.height(Vector2(pos.x,-pos.z))
				if is_finite(h) and absf(h-1.235)<0.01 and _dry(pos,portal):
					var patch := PATCH.new()
					patch.radius = 1.42
					patch.jumlah = 32
					patch.hindari_meriam = false
					patch.benih = count*103
					patch.position = root.to_local(pos)
					root.add_child(patch)
					grass.append(patch)
		if box.size.y < 0.5: continue
		var inv := m.global_transform.affine_inverse()
		var item := [m,box,inv]
		for x in range(floori(box.position.x/12), floori(box.end.x/12)+1):
			for z in range(floori(box.position.z/12), floori(box.end.z/12)+1):
				var k := Vector2i(x,z)
				if not cells.has(k): cells[k]=[]
				cells[k].append(item)

func _dry(p:Vector3,portal) -> bool:
	for i in 10:
		var q := Vector2(p.x,-p.z)+Vector2.from_angle(i*TAU/10)*1.7
		if absf(portal.height(q)-1.235)>0.01: return false
	return true

func tick(dt:float, feet:Vector3, back:Vector3, zoom:float) -> void:
	elapsed += dt
	var i := 0
	for entry in boats:
		var boat:MeshInstance3D = entry[0]
		var tr:Transform3D = entry[1]
		var phase := elapsed*1.55 + i*2.4
		tr.origin.y += entry[2]*0.064*sin(phase)
		tr.basis = tr.basis * Basis(Vector3.BACK,0.018*sin(phase*0.8)) * Basis(Vector3.RIGHT,0.004*cos(phase))
		boat.transform = tr
		i += 1
	for patch in grass:
		patch.ikuti(feet,zoom)
	_visibility(dt,feet+Vector3.UP*0.95,back)

func _visibility(dt:float,chest:Vector3,back:Vector3) -> void:
	var end := chest+back*80
	var seen := {}
	var close := {}
	var hit := false
	var keys := {}
	for i in range(0,81,8):
		var p := chest+back*i
		var k := Vector2i(floori(p.x/12),floori(p.z/12))
		for x in range(-1,2):
			for z in range(-1,2):
				keys[k+Vector2i(x,z)]=true
	for k in keys:
		for entry in cells.get(k,[]):
			var m:MeshInstance3D=entry[0]
			if seen.has(m): continue
			seen[m]=true
			var box:AABB=entry[1]
			if box.grow(3.2).intersects_segment(chest,end)==null: continue
			close[m]=true
			if hit or box.grow(0.72).intersects_segment(chest,end)==null: continue
			if not shapes.has(m.mesh): shapes[m.mesh]=m.mesh.generate_triangle_mesh()
			var inv:Transform3D=entry[2]
			var shape:TriangleMesh=shapes[m.mesh]
			if shape:
				for y in [0.0,0.72,-0.68]:
					var offset := Vector3.UP*float(y)
					if not shape.intersect_segment(inv*(chest+offset),inv*(end+offset)).is_empty():
						hit=true
						break
	fade=move_toward(fade,1.0 if hit else 0.0,dt*5)
	if fade<=0: close.clear()
	for m in painted:
		if not close.has(m):
			for j in m.mesh.get_surface_count():
				m.set_surface_override_material(j,painted[m][j])
	var next := {}
	for m in close:
		if painted.has(m):
			next[m]=painted[m]
			continue
		var old := []
		for j in m.mesh.get_surface_count():
			old.append(m.get_surface_override_material(j))
			var source = m.get_active_material(j)
			if not source is BaseMaterial3D: continue
			if not materials.has(source):
				var mat := ShaderMaterial.new()
				mat.shader=CUT
				mat.set_shader_parameter("warna",source.albedo_color)
				materials[source]=mat
			m.set_surface_override_material(j,materials[source])
		next[m]=old
	painted=next
	if fade>0:
		for mat in materials.values():
			mat.set_shader_parameter("hero",chest)
			mat.set_shader_parameter("cut",fade)
