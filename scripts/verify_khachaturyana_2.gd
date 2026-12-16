extends SceneTree
const R=preload("res://world/region.gd")
const C=preload("res://world/city.gd")
const B=preload("res://world/batch.gd")
const K=preload("res://world/khachaturyana_2.gd")
func _initialize(): verify.call_deferred()
func require(yes:bool,msg:String)->bool:
	if not yes:
		printerr("KHACH 2 FAIL: ",msg)
		quit(1)
	return yes
func verify():
	var region=R.new()
	if not require(region.read(),"read original map"): return
	var polys:Array=region.cell(K.CELL)[0]
	var exact:=polys.filter(K.matches)
	if not require(exact.size()==1 and K.ENTRY_POINTS.size()==9,"one specific P-46 building and nine entries"): return
	var ring:=PackedVector2Array()
	for i in range(0,exact[0][4].size(),2): ring.append(Vector2(exact[0][4][i],exact[0][4][i+1]))
	var west:Array=region.cell(K.CELL+Vector2i.LEFT)[0]
	if not require(west.filter(K.matches).is_empty(),"neighbor cell with similar height stays untouched"): return
	var notes:=[]
	for join in [[1,2],[3,0]]:
		var a:=Vector3(ring[join[0]].x,-.45,ring[join[0]].y)
		var d:=Vector3(ring[join[1]].x,-.45,ring[join[1]].y)
		var n:=Vector3.UP.cross(d-a).normalized()
		var close=B.new()
		var far=B.new()
		K.facade(close,a,d,n,ring,0.,44.,K.WHITE,false,region)
		K.facade(far,a,d,n,ring,0.,44.,K.WHITE,true,region)
		if not require(far.count>900 and close.count>far.count and close.count<18500,"both P-46 faces have useful detail and bounded LOD: %s/%s"%[close.count,far.count]): return
		notes.append([close.count,far.count])
	var city=C.new()
	root.add_child(city)
	city.setup(region)
	city.anchor=K.SOUTH_VIEW
	city.queue=[K.CELL]
	city.pump()
	if not require(city.obstacle(K.CENTER,false)!=null and city.obstacle(K.SOUTH_VIEW,false)==null and city.obstacle(K.NORTH_VIEW,false)==null,"preserved obstacle, two free camera points"): return
	print("EW KHACH 2 OK: exact 12-floor P-46; nine entries; both LOD pairs ",notes,"; old collision preserved")
	quit()
