extends SceneTree
var game = preload("res://main.gd").new()
var errors := 0
func route(label:String, start:Vector2, end:Vector2, height:float):
	game._pos=start
	game._floor=game._ground(start,2)
	for dest in [end,start]:
		while game._pos.distance_to(dest)>0.001:
			if not game._advance((dest-game._pos).limit_length(0.35),0):
				print("BLOCK ",label," ",game._pos," ",game._floor," toward ",dest)
				errors+=1
				return
		if dest==end and absf(game._floor-height)>0.055:
			print("HEIGHT ",label," ",game._floor)
			errors+=1

func _init():
	var map=load("res://kota/sambas/map.scn").instantiate()
	game._prepare_surfaces(map)
	game._walls.append_array(map.get_meta("walls"))
	route("Taman",Vector2(-9,-8),Vector2(-9,-3),0.485)
	route("Bibir taman",Vector2(-9,-8),Vector2(-9,-7.5),0.385)
	if absf(game._npc_ground(Vector2(-9,-6))-0.485)>0.001:
		errors+=1
	for x in [-12,-10,-8,-6]:
		for air in [0.0,0.95]:
			game._pos=Vector2(x,-7.9)
			game._floor=0.131
			game._takeoff=0.131
			for frame in 12:
				game._advance(Vector2(0,0.4),air)
			if game._pos.y > -5.92 or game._pos.y < -6.11:
				print("Laras ",x," ",game._pos)
				errors+=1
			if game._walkable(x,-4,air) or game._walkable(x,-2.95,air):
				errors+=1
	route("Keraton",Vector2(-9,21),Vector2(-9,25),1.335)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var center=Vector2(29,-4)
		route("Masjid"+str(axis),center+axis*20,center+axis*(17.13 if axis.x else 15.13),1.535)
		var edge := 17.06 if axis.x else 15.06
		for air in [0.0, 0.95]:
			for stride in [0.044,0.417]:
				for side in [-1.1,0.0,1.1]:
					game._pos = center + axis*(edge+0.32) + axis.orthogonal()*side
					game._floor = 1.535
					game._takeoff = 1.535
					for step in 12:
						game._advance(-axis*stride,air)
					var distance: float = (game._pos-center).dot(axis)
					if distance < edge-0.001 or distance > edge+0.145 or absf(game._floor-1.535)>0.01:
						print("Pintu ",axis," ",distance," ",game._floor)
						errors+=1
	route("Rumah A",Vector2(29,25),Vector2(26.25,25),1.285)
	route("Rumah B",Vector2(23,29),Vector2(23,31.75),1.285)
	route("Dermaga",Vector2(-9,-30),Vector2(-9,-37.8),-0.165)
	for x in game._bridges:
		var y=game._bank(game._canal,x)+3
		route("Jembatan"+str(x),Vector2(x,y-6),Vector2(x,y),0.405)
		route("Jembatan"+str(x),Vector2(x,y+6),Vector2(x,y),0.405)
	# Roof above a stacked test floor. Ground-level query must ignore both.
	var at := Vector2(0,0)
	var base: float = game._ground(at,0.5)
	for key in ["Atap","Lantai"]:
		var h := 6.0 if key == "Atap" else 3.0
		var mesh := TriangleMesh.new()
		mesh.create_from_faces(PackedVector3Array([Vector3(-1,h,-1),Vector3(1,h,-1),Vector3(0,h,1)]))
		game._surfaces[key] = mesh
	for pair in [[0.5,base],[3.4,3.035],[6.4,6.035]]:
		if absf(game._ground(at,pair[0])-pair[1]) > 0.001:
			errors += 1
	if game._walkable(-6,-37.5,0) or game._walkable(29,-4,0):
		errors += 1
	print("errors=",errors)
	map.free()
	for obj in [game._grass,game._hero,game._cam,game._ring,game._online,game._self_tag,game._hud,game._music,game._chirp,game]:
		obj.free()
	quit(errors)
