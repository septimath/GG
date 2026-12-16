extends SceneTree
const R=preload("res://world/region.gd")
const C=preload("res://world/city.gd")
const B=preload("res://world/batch.gd")
const M=preload("res://world/altufyevsky_mall.gd")
const W=preload("res://world/walks.gd")
func _initialize(): verify.call_deferred()
func need(pass_:bool,msg:String)->bool:
	if not pass_:
		printerr("EW ALT8 MALL FAIL ",msg)
		quit(1)
	return pass_

func verify():
	var region=R.new()
	if not need(region.read(),"map fixture"):return
	var polys:Array=region.cell(M.CELL)[0]
	var targets:=polys.filter(M.matches)
	if not need(targets.size()==1,"one 17-vertex OSM ring"):return
	var xy:Array=targets[0][4]
	var ring:=PackedVector2Array()
	for j in range(0,xy.size(),2):ring.append(Vector2(xy[j],xy[j+1]))
	for edge in ring.size():
		var near=B.new()
		var far=B.new()
		var yes:=edge>=1 and edge<=8
		if not need(M.face(near,ring[edge-1],ring[edge],edge,-.45,0.,19.,false)==yes,"west extent"):return
		if not need(M.face(far,ring[edge-1],ring[edge],edge,-.45,0.,19.,true)==yes,"far extent"):return
		if not need((near.count>far.count and far.count>=40) if yes else near.count==0 and far.count==0,"paired tiers edge %d"%edge):return
	var world=C.new()
	root.add_child(world)
	world.setup(region)
	world.anchor=M.CORNER
	world.queue=[M.CELL]
	world.pump()
	if not need(world.obstacle(M.CENTRE,false)!=null and world.obstacle(M.CORNER,false)==null and world.obstacle(M.WIDE,false)==null,"unchanged access and solid building"):return
	if not need(W.SPOTS.has("#alt8-mall") and W.SPOTS.has("#alt8-mall-angle"),"two cameras"):return
	print("EW ALT8 MALL OK")
	quit()
