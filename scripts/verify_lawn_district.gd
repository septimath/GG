extends SceneTree
## Optional matched probe with the shipped compiled city data. Run identically
## on a baseline checkout: the script does not patch/disguise mask collection.
const Region=preload("res://world/region.gd")
const City=preload("res://world/city.gd")
const Walks=preload("res://world/walks.gd")
const Lawn=preload("res://world/lawn.gd")
var failed:=false

func _initialize(): run.call_deferred()

func settle(grass,city,eye:Vector3):
	for frame in 700:
		grass.follow(city,eye,true)
		if grass.cursor==grass.offsets.size(): return
	failed=true
	push_error("Summer lawn failed to settle")

func run():
	var region=Region.new()
	if not region.read():
		push_error("Need the compiled region in game/data")
		quit(1)
		return
	var city=City.new()
	root.add_child(city)
	city.setup(region)
	city.leaves.set_shader_parameter(&"season",1.)
	city.quality=2
	# First position is the known courtyard/approach in the C20 paving fixture.
	for pos in [Vector2(-781.55,867.98),Walks.point(region,"#severny7")]:
		city.reset()
		var grass=Lawn.new()
		root.add_child(grass)
		var eye:Vector3=region.point(pos,1.65)
		settle(grass,city,eye)
		var cold:int=grass.poses.size()
		var center=Vector2i((pos/256.).floor())
		city.anchor=pos
		city.queue=[center]
		city.pump()
		settle(grass,city,eye)
		var count:int=grass.poses.size()
		# Fresh independent mask collection, never reuse the subject's cache.
		var observer=Lawn.new()
		observer.collect(city,pos)
		var overlaps:=0
		for xf in grass.poses:
			var p=Vector2(xf.origin.x,xf.origin.z)
			var walls=city.loaded[center].wall_bins.get(Vector2i((p/32.).floor()),[])
			if observer.blocked(p,observer.masks,walls): overlaps+=1
		print("EW LAWN DISTRICT camera=",pos," empty-tile roots=",cold," committed roots=",count," overlaps=",overlaps)
		if cold!=0 or count<=0 or overlaps!=0: failed=true
		observer.free()
		grass.free()
	city.free()
	quit(int(failed))
