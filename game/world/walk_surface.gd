extends RefCounted
## A walkable subset of the actual local mesh. No estimated building heights
## or new physics bodies. Cells retain a compact triangle soup until the
## first visit. TriangleMesh then supplies a native BVH for the same faces.
const STEP=.346
const MIN_SLOPE=.60
var faces:=PackedVector3Array()
var bounds:=AABB()
var tree:TriangleMesh

func finish(entry:Dictionary,node):
	if not node or faces.is_empty(): return
	bounds=node.get_aabb().grow(.016)
	entry.get_or_add("decks",[]).append(self)

func at(p:Vector2,lo:float,hi:float)->float:
	if hi<bounds.position.y or lo>bounds.end.y or p.x<bounds.position.x or p.x>bounds.end.x or p.y<bounds.position.z or p.y>bounds.end.z:
		return -INF
	if not tree:
		tree=TriangleMesh.new()
		tree.create_from_faces(faces)
		faces.clear()
	var hit:=tree.intersect_segment(Vector3(p.x,hi+.003,p.y),Vector3(p.x,lo-.003,p.y))
	return hit.position.y if hit else -INF

# All coordinates are absolute. A roof can extend into an adjacent cell or
# share an edge across cells. Missing data is never treated as a solid plane.
static func level(city,p:Vector2,lo:float,hi:float)->float:
	var cell:=Vector2i((p/256.).floor())
	var best:=-INF
	for offset in city.NEIGHBORS:
		var part=city.loaded.get(cell+offset)
		if not part or not part.has("decks"): continue
		for deck in part.decks:
			best=maxf(best,deck.at(p,maxf(best,lo),hi))
	return best

static func below(g,p:Vector2,hi:float)->float:
	var ground:float=g.region.altitude(p)
	return maxf(ground,level(g.city,p,ground,hi))

static func can_walk(g,p:Vector2,feet:float,step:float,height:=1.72)->bool:
	var ground:float=g.region.altitude(p)
	if ground>feet+step: return false
	var wall=g.city.obstacle(p,feet<ground+.53)
	if wall:
		if wall[3]<=0. or feet<ground+.53: return false
		# A building footprint may block lateral entry. Never use its nominal
		# height as the support, especially at holes and clipped parapets.
		var roof:=level(g.city,p,ground+.28,feet+step)
		if roof==-INF and feet<ground+wall[3]+1.8: return false
	if feet-ground<1.8 and g.drivetrain.occupies(g,p): return false
	# Don't step through a chimney, knee-high parapet or raised platform.
	return level(g.city,p,feet+step+.01,feet+height)==-INF

static func grounded(g)->bool:
	if g.vertical!=0.: return false
	if g.lift<.012: return true
	var y:float=g.region.altitude(g.p)+g.lift
	return absf(below(g,g.p,y+.05)-y)<.053

static func walk(g,step:Vector2,dt:float):
	# While a new near cell is being built keep the previous foot position.
	# It is unsafe to integrate gravity against an unloaded roof.
	var part=g.city.loaded.get(Vector2i((g.p/256.).floor()))
	if not part or part.far: return
	var feet:float=g.region.altitude(g.p)+g.lift
	var grounded_now:bool=g.vertical==0.
	var rise:=STEP if grounded_now else .035
	var height:float=g.stance.height()
	var n:=maxi(1,ceili(step.length()/.16))
	for i in n:
		for delta in [Vector2(step.x/n,0.),Vector2(0.,step.y/n)]:
			if delta==Vector2.ZERO: continue
			var q:Vector2=g.p+delta
			if not g.region.contains(q) and g.region.contains(g.p): continue
			if g.lift<.36:
				var door=g.mall.nearby(q,2.31)
				if door>=0 and delta.dot(g.mall.NORMALS[door].rotated(-g.mall.YAW))<0.:
					g.mall.enter(g,door)
					return
			if not can_walk(g,q,feet,rise,height): continue
			g.p=q
			if grounded_now:
				var foot:=below(g,q,feet+rise)
				if foot>=feet-STEP: feet=foot
				else:
					grounded_now=false
					rise=.035
	if not g.helipad.is_empty() and g.p.distance_to(g.helipad.p)>g.helipad.radius:
		g.helipad={}
	var base:float=g.region.altitude(g.p)
	var support:=below(g,g.p,feet+rise)
	g.vertical=maxf(-70.,g.vertical-9.8*dt)
	if g.vertical>0. and level(g.city,g.p,feet+height,feet+height+g.vertical*dt)!=-INF:
		g.vertical=0.
	feet+=g.vertical*dt
	if feet<=support:
		feet=support
		g.vertical=0.
	g.lift=maxf(0.,feet-base)
