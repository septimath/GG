extends SceneTree
const R=preload("res://world/region.gd")
const C=preload("res://world/city.gd")
const B=preload("res://world/batch.gd")
const K=preload("res://world/khachaturyana_4.gd")
func _initialize(): verify.call_deferred()
func require(yes:bool,msg:String)->bool:
	if not yes:
		printerr("KHACH 4 FAIL: ",msg)
		quit(1)
	return yes
func verify():
	var region=R.new()
	if not require(region.read(),"compiled map"): return
	var polys:Array=region.cell(K.CELL)[0]
	var target:=polys.filter(K.matches)
	if not require(target.size()==1,"exact eight-point P-43 only"): return
	var ring:=PackedVector2Array()
	for j in range(0,target[0][4].size(),2): ring.append(Vector2(target[0][4][j],target[0][4][j+1]))
	var notes:=[]
	for pair in [[2,3],[4,5]]:
		var a:=Vector3(ring[pair[0]].x,-.45,ring[pair[0]].y)
		var d:=Vector3(ring[pair[1]].x,-.45,ring[pair[1]].y)
		var n:=Vector3.UP.cross(d-a).normalized()
		var near_b=B.new()
		var far_b=B.new()
		K.facade(near_b,a,d,n,ring,0.,59.,K.SAGE,false,region)
		K.facade(far_b,a,d,n,ring,0.,59.,K.SAGE,true,region)
		if not require(near_b.count>400 and far_b.count>125 and far_b.count<near_b.count,"two east elevations retain structure at LOD"): return
		notes.append([near_b.count,far_b.count])
	var world=C.new()
	root.add_child(world)
	world.setup(region)
	world.anchor=K.ENTRY_VIEW
	world.queue=[K.CELL]
	world.pump()
	if not require(world.obstacle(K.CENTER,false)!=null and world.obstacle(K.ENTRY_VIEW,false)==null and world.obstacle(K.VIEW,false)==null,"unchanged tower obstruction and two clear cameras"): return
	print("EW KHACH 4 OK: exact P-43 collision and two verified elevation LOD pairs ",notes)
	quit()
