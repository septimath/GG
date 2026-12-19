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
# The largest search diameter is 70 m, so it can touch at most four
# 256 m cells. Retain integer IDs, never references to unloaded nodes.
var signature:Array[int]=[0,0,0,0]
var cell_keys:Array[Vector2i]=[Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO,Vector2i.ZERO]
var last_count:=0
var last_quality:=-1
var selected:Array=[]
var pending:=false
var used:=PackedInt32Array()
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
	var changed:=last_quality!=q or last.distance_squared_to(p)>=STEP*STEP
	var n:=0
	for x in range(lo.x,hi.x+1):
		for z in range(lo.y,hi.y+1):
			var key:=Vector2i(x,z)
			var entry=city.loaded.get(key)
			if not entry or entry.far or not entry.near: continue
			var node:Node3D=entry.node
			if not node.has_meta(&"sprig_groups"): continue
			var identity:=node.get_instance_id()
			if signature[n]!=identity:
				changed=true
				signature[n]=identity
			cell_keys[n]=key
			n+=1
	if changed or last_count!=n:
		last=p
		last_quality=q
		last_count=n
		selected.clear()
		var radius_sq:float=RADIUS[q]*RADIUS[q]
		for k in n:
			var cell:Node3D=city.loaded[cell_keys[k]].node
			for row in cell.get_meta(&"sprig_groups"):
				var mm:MultiMesh=row[0]
				var count:=mm.visible_instance_count if mm.visible_instance_count>=0 else mm.instance_count
				for i in count:
					var xf:Transform3D=row[1][i]
					var d:=p.distance_squared_to(Vector2(xf.origin.x,xf.origin.z))
					if d<radius_sq: selected.append([d,row[2],xf])
		selected.sort_custom(func(a,b):return a[0]<b[0])
		if selected.size()>LIMIT[q]: selected.resize(LIMIT[q])
	elif not pending: return
	# Resume a cold start from the same nearest candidates instead of
	# sorting the whole neighborhood for each new sprig prototype.
	pending=false
	if used.is_empty(): used.resize(PROFILES)
	used.fill(0)
	var created:=false
	shown=0
	for i in selected.size():
		var profile:int=selected[i][1]
		if not batches.has(profile):
			# Prepare at most one new prototype per frame on a cold start.
			if created:
				pending=true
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
