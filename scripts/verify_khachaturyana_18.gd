extends SceneTree
const R=preload("res://world/region.gd")
const C=preload("res://world/city.gd")
const B=preload("res://world/batch.gd")
const K=preload("res://world/khachaturyana_18.gd")
func _initialize(): verify.call_deferred()
func require(yes:bool,msg:String)->bool:
	if not yes:
		printerr("KHACH 18 FAIL: ",msg)
		quit(1)
	return yes
func verify():
	var region=R.new()
	if not require(region.read(),"read preserved city snapshot"): return
	var polys:Array=region.cell(K.CELL)[0]
	var target:=polys.filter(K.matches)
	if not require(target.size()==1,"exact one four-vertex building, neighboring L-shaped outline skipped"): return
	var ring:=PackedVector2Array()
	for j in range(0,target[0][4].size(),2): ring.append(Vector2(target[0][4][j],target[0][4][j+1]))
	var a:=Vector3(ring[2].x,-.45,ring[2].y)
	var d:=Vector3(ring[3].x,-.45,ring[3].y)
	if not require(K.ENTRIES.size()==6,"six exact entrance nodes"): return
	for pos:Vector2 in K.ENTRIES:
		if not require(Geometry2D.get_closest_point_to_segment(pos,ring[2],ring[3]).distance_to(pos)<.24,"entrance nodes on north edge"): return
	var normal:=Vector3.UP.cross(d-a).normalized()
	var near_b=B.new()
	var far_b=B.new()
	K.facade(near_b,a,d,normal,ring,0.,44.,K.WHITE,false,region)
	K.facade(far_b,a,d,normal,ring,0.,44.,K.WHITE,true,region)
	if not require(near_b.count>1000 and far_b.count>800 and far_b.count<near_b.count,"near/far façade and reduced detailing"): return
	var world=C.new()
	root.add_child(world)
	world.setup(region)
	world.anchor=K.ENTRY_VIEW
	world.queue=[K.CELL]
	world.pump()
	if not require(world.obstacle(K.CENTER,false)!=null and world.obstacle(K.ENTRY_VIEW,false)==null and world.obstacle(K.VIEW,false)==null,"original building blocks movement, both cameras clear"): return
	print("EW KHACH 18 OK: six placed entries; north face near/far ",near_b.count,"/",far_b.count," vertices; two review views; neighboring slabs untouched")
	quit()
