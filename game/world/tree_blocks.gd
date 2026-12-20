extends RefCounted
## Distant cells use the same non-shadow-casting models. Group four
## neighbours per species instead of submitting many tiny MultiMeshes. Keep
## the source arrays by density tier, so a quality change is O(blocks).
const Models=preload("res://art/models.gd")
var blocks:Dictionary={}

func clear():
	for rows in blocks.values():
		for row in rows:
			if row: row[0].queue_free()
	blocks.clear()

func preset(quality:int):
	for rows in blocks.values():
		for row in rows:
			if row: row[0].multimesh.visible_instance_count=row[1][mini(quality,2)]

func key(id:Vector2i)->Vector2i:
	return Vector2i(id.x&~1,id.y&~1)

func rebuild(city,base:Vector2i):
	var inputs=[]
	for offset in [Vector2i.ZERO,Vector2i.RIGHT,Vector2i.DOWN,Vector2i.ONE]:
		var cell=city.loaded.get(base+offset)
		if cell and cell.has("remote"): inputs.append(cell.remote)
	var rows=blocks.get(base,[])
	rows.resize(Models.TREE_COUNT)
	var any:=false
	for species in Models.TREE_COUNT:
		var count:=[]
		var poses:=[]
		for tier in 3:
			for group in inputs: poses.append_array(group[species][tier])
			count.append(poses.size())
		var current=rows[species]
		if poses.is_empty():
			if current: current[0].queue_free()
			rows[species]=null
			continue
		any=true
		var node:MultiMeshInstance3D
		if current:
			node=current[0]
			var mm:=node.multimesh
			mm.visible_instance_count=-1
			if mm.instance_count!=poses.size(): mm.instance_count=poses.size()
			for i in poses.size(): mm.set_instance_transform(i,poses[i])
			if Engine.has_meta(&"ew_census"): node.set_meta(&"source_poses",poses)
		else:
			node=Models.instances(city,city.far_trees[species],poses)
			node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		node.multimesh.visible_instance_count=count[mini(city.quality,2)]
		rows[species]=[node,count]
	if any: blocks[base]=rows
	else: blocks.erase(base)
