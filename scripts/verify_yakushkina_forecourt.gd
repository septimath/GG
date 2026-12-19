extends SceneTree
const Forecourt=preload("res://world/yakushkina_forecourt.gd")
const Batch=preload("res://world/batch.gd")

class TestGrade:
	extends RefCounted
	func altitude(p:Vector2) -> float:
		return .012*p.x+.009*p.y+103.
	func point(p:Vector2,h:float) -> Vector3:
		return Vector3(p.x,altitude(p)+h,p.y)

func _initialize():
	var ring:=PackedVector2Array([Vector2(-448.7,1058.6),Vector2(-433.3,1031.8),
		Vector2(-469.8,1011.0),Vector2(-485.3,1037.8)])
	var r:=TestGrade.new()
	var near_count:=0
	for far in [false,true]:
		var b:=Batch.new()
		if not far:
			b.paving=[]
			b.support=Batch.Support.new()
		var f=Forecourt.new(b,r,ring,far)
		f.build(ring[3].distance_to(ring[0]))
		var arr: Array = b.mesh(null).surface_get_arrays(0)
		var xyz:PackedVector3Array=arr[Mesh.ARRAY_VERTEX]
		var uvs:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV]
		var modes:PackedVector2Array=arr[Mesh.ARRAY_TEX_UV2]
		var modes_seen:Dictionary={}
		var marks:=0
		for i in xyz.size():
			var pt:=Vector2(xyz[i].x,xyz[i].z)
			var rel:=xyz[i].y-r.altitude(pt)
			if not check(rel>=-.16 and rel<=Forecourt.WALK_Y+.002,"ground follows the slope, no floating corners"):return
			modes_seen[modes[i]]=true
			if modes[i] in [Forecourt.ROAD,Forecourt.MARKED_LOT]:
				if not check(absf(rel-Forecourt.ROAD_Y)<.001,"one asphalt surface; no elevated paint geometry"):return
				if modes[i]==Forecourt.MARKED_LOT:
					marks+=1
					var meters:=Vector2((pt-f.origin).dot(f.along),(pt-f.origin).dot(f.out))
					if not check(meters.distance_to(uvs[i])<.02,"parking UVs match facade-local metres continuously"):return
			if not check(modes[i] in [Forecourt.ROAD,Forecourt.MARKED_LOT,Forecourt.STONE,Forecourt.WALK],"no separate white quads"):return
		if not check(modes_seen.has(Forecourt.ROAD if far else Forecourt.MARKED_LOT) and modes_seen.has(Forecourt.WALK) and modes_seen.has(Forecourt.STONE),"consistent top, stone and lot at either distance"):return
		if far:
			if not check(marks==0 and b.count<near_count*.4 and b.paving==null,"LOD omits dividers, coalesces surfaces, no masks"):return
		else:
			near_count=b.count
			if not check(marks>=36 and not modes_seen.has(Forecourt.ROAD) and b.paving.size()==3,"visible demarcation and compact clipped masks"):return
			for q in [Vector2(2,2),Vector2(0,9),Vector2(f.half_width+1.,-10.)]:
				if not check(covered(f.pos(q.x,q.y),b.paving),"each verified hard surface suppresses grass"):return
			for q in [Vector2(f.half_width+4.,-12.),Vector2(-f.half_width-4.,2.),Vector2(0.,Forecourt.LOT_END+4.)]:
				if not check(not covered(f.pos(q.x,q.y),b.paving),"south lawn, other road or side not painted over"):return
			if not check(f.rim_y(-f.half_width)<Forecourt.ROAD_Y+.012 and f.rim_y(0.)>Forecourt.ROAD_Y+.075,"end drop and raised central kerb"):return
			if not check(b.support.faces.size()>0,"walkable geometry is indexed"):return
	print("EW YAK FORECOURT OK: matching near/far footprints, three compact vegetation masks, parking/curb grade, original south lawn")
	quit()

func covered(p:Vector2,boxes:Array)->bool:
	for box in boxes:
		var delta:Vector2=(p-box[0]).rotated(box[2]).abs()-box[1]
		if maxf(delta.x,delta.y)<.0:return true
	return false

func check(ok:bool,what:String)->bool:
	if not ok:
		printerr("EW YAK FORECOURT FAIL ",what)
		quit(1)
	return ok
