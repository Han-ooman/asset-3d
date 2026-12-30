extends SceneTree
var data = preload("res://boot.gd").meta()
var terrain = preload("res://terrain.gd").new(data)
var townsfolk = preload("res://townsfolk.gd").new(data, terrain)
var player = preload("res://player.gd").new(Vector2(data.start[0], data.start[1]), terrain, townsfolk)
var errors := 0
func route(label:String, start:Vector2, end:Vector2, height:float):
	player.pos=start
	player.floor_y=terrain.ground(start,2)
	for dest in [end,start]:
		while player.pos.distance_to(dest)>0.001:
			if not player.advance((dest-player.pos).limit_length(0.35),0):
				print("BLOCK ",label," ",player.pos," ",player.floor_y," toward ",dest)
				errors+=1
				return
		if dest==end and absf(player.floor_y-height)>0.055:
			print("HEIGHT ",label," ",player.floor_y)
			errors+=1

func _init():
	var map=load("res://maps/sambas/map.scn").instantiate()
	terrain.load_map(map)
	route("Taman",Vector2(-9,-8),Vector2(-9,-3),0.485)
	route("Bibir taman",Vector2(-9,-8),Vector2(-9,-7.5),0.385)
	if absf(terrain.npc_ground(Vector2(-9,-6))-0.485)>0.001:
		errors+=1
	if absf(terrain.plaza_stance(Vector2(-9,5.75),0.3)-0.385)>0.001 or terrain.plaza_stance(Vector2(-9,-12),0.3)>-INF:
		errors+=1
	for t in data.trails:
		for i in 101:
			var spot: Vector2 = Vector2(t[0],t[1]).lerp(Vector2(t[2],t[3]),i/100.0)
			if terrain.npc_ground(spot) > 0.13 or not terrain.walkable(spot.x,spot.y,0.13):
				print("Jalur warga terhalang ",t)
				errors+=1
				break
	for x in [-12,-10,-8,-6]:
		for air in [0.0,0.95]:
			player.pos=Vector2(x,-7.9)
			player.floor_y=0.131
			player.takeoff=0.131
			for frame in 12:
				player.advance(Vector2(0,0.4),air)
			if player.pos.y > -5.92 or player.pos.y < -6.11:
				print("Laras ",x," ",player.pos)
				errors+=1
			if player.walkable(x,-4,air) or player.walkable(x,-2.95,air):
				errors+=1
	_same_fence()
	route("Keraton",Vector2(-9,21),Vector2(-9,25),1.335)
	for axis in [Vector2.LEFT,Vector2.RIGHT,Vector2.UP,Vector2.DOWN]:
		var center=Vector2(29,-4)
		route("Masjid"+str(axis),center+axis*20,center+axis*(17.13 if axis.x else 15.13),1.535)
		var edge := 17.06 if axis.x else 15.06
		for air in [0.0, 0.95]:
			for stride in [0.044,0.417]:
				for side in [-1.1,0.0,1.1]:
					player.pos = center + axis*(edge+0.32) + axis.orthogonal()*side
					player.floor_y = 1.535
					player.takeoff = 1.535
					for step in 12:
						player.advance(-axis*stride,air)
					var distance: float = (player.pos-center).dot(axis)
					if distance < edge-0.001 or distance > edge+0.145 or absf(player.floor_y-1.535)>0.01:
						print("Pintu ",axis," ",distance," ",player.floor_y)
						errors+=1
	route("Rumah A",Vector2(29,25),Vector2(26.25,25),1.285)
	route("Rumah B",Vector2(23,29),Vector2(23,31.75),1.285)
	route("Dermaga",Vector2(-9,-30),Vector2(-9,-37.8),-0.165)
	for x in terrain._bridges:
		var y=terrain.bank(terrain._canal,x)+3
		route("Jembatan"+str(x),Vector2(x,y-6),Vector2(x,y),0.405)
		route("Jembatan"+str(x),Vector2(x,y+6),Vector2(x,y),0.405)
	townsfolk._setup_crowd()
	townsfolk._setup_folk()
	var first: PackedVector2Array = townsfolk._crowd_at.duplicate()
	for f in 600:
		townsfolk._pos = Vector2(-9,-12)
		townsfolk._live_crowd(1.0/30)
		townsfolk._live_folk(1.0/30)
	var moved := 0
	for j in townsfolk._walkers:
		var w: Vector2 = townsfolk._crowd_at[j]
		if w.distance_to(first[j]) > 0.5:
			moved += 1
		if not terrain.walkable(w.x,w.y,0.13):
			print("Warga di penghalang ",w)
			errors += 1
		for k in range(j+1,townsfolk._walkers):
			if w.distance_to(townsfolk._crowd_at[k]) < 0.5:
				print("Warga bertumpuk ",w)
				errors += 1
	if moved < townsfolk._walkers / 2:
		print("Warga diam ",moved)
		errors += 1
	# Roof above a stacked test floor. Ground-level query must ignore both.
	var at := Vector2(0,0)
	var base: float = terrain.ground(at,0.5)
	for key in ["Atap","Lantai"]:
		var h := 6.0 if key == "Atap" else 3.0
		var mesh := TriangleMesh.new()
		mesh.create_from_faces(PackedVector3Array([Vector3(-1,h,-1),Vector3(1,h,-1),Vector3(0,h,1)]))
		terrain._surfaces[key] = mesh
	for pair in [[0.5,base],[3.4,3.035],[6.4,6.035]]:
		if absf(terrain.ground(at,pair[0])-pair[1]) > 0.001:
			errors += 1
	if player.walkable(-6,-37.5,0) or player.walkable(29,-4,0):
		errors += 1
	print("errors=",errors)
	map.free()
	player.free()
	townsfolk.free()
	quit(errors)


func _same_fence() -> void:
	var fence := Vector2(-25, 10.95)
	if terrain.walkable(fence.x, fence.y, 0.13) or not terrain.walkable(fence.x, fence.y, 0.13, 0.5):
		print("Pagar taman ", fence)
		errors += 1
	if terrain.walkable(-9, 30, 1.29, 0.95):
		print("Istana tembus saat lompat")
		errors += 1
