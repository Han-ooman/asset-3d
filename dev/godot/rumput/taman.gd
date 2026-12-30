extends MultiMeshInstance3D

@export_range(0, 1200) var jumlah := 420
@export var radius := 6.02
@export var hindari_meriam := true
@export var benih := 1945
@export_range(0.0, 2.0) var angin := 1.0
var bahan := ShaderMaterial.new()

func _ready() -> void:
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	bahan.shader = preload("res://rumput/angin.gdshader")
	bahan.set_shader_parameter("angin",angin)
	material_override = bahan
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_custom_data = true
	mm.mesh = _rumpun()
	mm.instance_count = jumlah
	var rng := RandomNumberGenerator.new()
	rng.seed = benih
	var n := 0
	for i in jumlah * 5:
		if n == jumlah:
			break
		var p := Vector2.from_angle(rng.randf()*TAU)*sqrt(rng.randf())*radius
		if hindari_meriam and _terhalang(p):
			continue
		var tr := Transform3D(Basis(Vector3.UP,rng.randf()*TAU),Vector3(p.x,0,p.y))
		mm.set_instance_transform(n,tr)
		mm.set_instance_custom_data(n,Color(rng.randf(),rng.randf(),rng.randf(),1))
		n += 1
	mm.visible_instance_count = n
	kapasitas = n
	mm.custom_aabb = AABB(Vector3(-radius-0.5,-0.12,-radius-0.5),Vector3(radius*2+1,0.6,radius*2+1))
	multimesh = mm

func _terhalang(p: Vector2) -> bool:
	var a := p.abs()
	if a.length_squared() < 1.0 or a.distance_to(Vector2(3.3,3.3)) < 0.54:
		return true
	return p.y > 1.65 and p.y < 4.63 and minf(absf(a.x-1),absf(a.x-3)) < 0.62

func _rumpun() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 4:
		var direction := Vector3.RIGHT.rotated(Vector3.UP, float(i)*2.4)
		var base := direction*0.047
		var side := Vector3.UP.cross(direction)*0.036
		st.set_uv(Vector2.ZERO)
		st.add_vertex(base-side)
		st.set_uv(Vector2.RIGHT)
		st.add_vertex(base+side)
		st.set_uv(Vector2(0.5,1.0))
		st.add_vertex(base+direction*(0.12-i*0.025)+Vector3.UP*(0.15+i*0.039))
	return st.commit()

func ikuti(kaki: Vector3, zoom: float) -> void:
	visible = Vector2(kaki.x-global_position.x,kaki.z-global_position.z).length_squared() < 36.0*36.0
	if visible:
		bahan.set_shader_parameter("kaki",kaki)
		multimesh.visible_instance_count = mini(kapasitas,roundi(kapasitas*mutu*clampf(zoom,0.5,1.0)))

var kapasitas := 0
## Bagian rumput yang digambar, diatur kualitas render.
var mutu := 1.0
