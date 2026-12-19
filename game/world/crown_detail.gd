extends RefCounted
## Walking LOD. Keep one small MultiMesh per visible phenotype, independent
## of tile ownership. Never force GPU transform readback or replant trees.
const Plants=preload("res://art/plant_mesh.gd")
const LIMIT=[0,0,16,36]
const RADIUS=[0.,0.,20.,32.]
const STEP=3.
const PROFILES=8
var batches:Dictionary={}
var last=Vector2.INF
var signature:Array=[]
var material:Material
var shown=0

func hide_all():
	for node in batches.values(): node.hide()
	shown=0
	last=Vector2.INF

func batch(city,profile:int)->MultiMeshInstance3D:
	if batches.has(profile): return batches[profile]
	var node:=MultiMeshInstance3D.new()
	var mm:=MultiMesh.new()
	mm.transform_format=MultiMesh.TRANSFORM_3D
	mm.mesh=Plants.detail(material,profile)
	mm.instance_count=LIMIT[3]
	mm.visible_instance_count=0
	node.multimesh=mm
	# The parent crowns already cast the broad moving shadows.
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	city.add_child(node)
	batches[profile]=node
	return node

func follow(city,eye:Vector3,enabled:bool):
	var q:int=city.quality
	if not enabled or q<2:
		if last!=Vector2.INF: hide_all()
		return
	var p:=Vector2(eye.x,eye.z)
	var span:Vector2=Vector2.ONE*(RADIUS[q]+STEP)
	var lo:=Vector2i(((p-span)/256.).floor())
	var hi:=Vector2i(((p+span)/256.).floor())
	# Include the actual local nodes. A teleport, stream replacement or
	# rebuild while stationary must invalidate our reference to the old tile.
	var stamp:=[q]
	var cells:=[]
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var entry=city.loaded.get(Vector2i(x,z))
			if not entry or entry.far or not entry.near: continue
			var node:Node3D=entry.node
			if not node.has_meta(&"sprig_groups"): continue
			stamp.append(node.get_instance_id())
			cells.append(node)
	if last.distance_squared_to(p)<STEP*STEP and signature==stamp: return
	last=p
	signature=stamp
	var selected:=[]
	for cell in cells:
		for row in cell.get_meta(&"sprig_groups"):
			var mm:MultiMesh=row[0]
			var count:=mm.visible_instance_count if mm.visible_instance_count>=0 else mm.instance_count
			for i in count:
				var xf:Transform3D=row[1][i]
				var d:=p.distance_squared_to(Vector2(xf.origin.x,xf.origin.z))
				if d<RADIUS[q]*RADIUS[q]: selected.append([d,row[2],xf])
	selected.sort_custom(func(a,b):return a[0]<b[0])
	var used:=PackedInt32Array()
	used.resize(PROFILES)
	var created:=false
	shown=0
	for i in mini(LIMIT[q],selected.size()):
		var profile:int=selected[i][1]
		if not batches.has(profile):
			# Prepare at most one new prototype per frame on a cold start.
			if created:
				signature=[]
				continue
			created=true
		var node:=batch(city,profile)
		node.multimesh.set_instance_transform(used[profile],selected[i][2])
		used[profile]+=1
		shown+=1
	for profile in batches:
		var node:MultiMeshInstance3D=batches[profile]
		node.multimesh.visible_instance_count=used[profile]
		node.visible=used[profile]>0
