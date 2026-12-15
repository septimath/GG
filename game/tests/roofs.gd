extends SceneTree
const Batch=preload("res://world/batch.gd")
const Deck=preload("res://world/walk_surface.gd")
const Pads=preload("res://world/flight_pads.gd")
var failures:=0

func _initialize(): run.call_deferred()

func check(ok,label):
	if ok: return
	failures+=1
	push_error(label)

func visit(g,p):
	g.enter(p)
	while not g.city.near_ready(p): g.city.pump()
	g.ready_ms=1

func run():
	var g=load("res://main.tscn").instantiate()
	root.add_child(g)
	g.set_process(false)
	var site=Pads.get_pad(g.region,12)
	visit(g,site.p)
	var vertices:=0
	var largest:=0
	for cell in g.city.loaded.values():
		for deck in cell.get("decks",[]):
			vertices+=deck.faces.size()
			largest=maxi(largest,deck.faces.size())
	var start=Time.get_ticks_usec()
	var height:=Deck.below(g,site.p,site.asl+3.)
	print("EW DECK ",height," / ",site.asl," faces ",vertices/3," max ",largest/3," query us ",Time.get_ticks_usec()-start)
	check(absf(height-site.asl)<.04,"central helipad surface")
	g.flying=true
	g.lift=site.asl+3.-g.region.altitude(g.p)
	g.fly()
	for i in 95: g.walk(.016)
	check(not g.flying and Deck.grounded(g) and g.p==site.p,"release free flight over actual roof")
	check(absf(g.region.altitude(g.p)+g.lift-height)<.04,"height after drop")
	g.helipad=site
	g.command(KEY_SPACE)
	check(g.vertical>5.,"jump from roof")
	for i in 98: g.walk(.016)
	check(Deck.grounded(g) and g.lift>53.,"roof after jump")
	# Walk across the red ring onto the roof. Find a direction that isn't
	# blocked by a real rooftop fixture.
	var distance:=0.
	for i in 12:
		g.p=site.p
		g.lift=height-g.region.altitude(g.p)
		g.vertical=0.
		g.helipad=site
		for j in 46:
			Deck.walk(g,Vector2(.15,0.).rotated(TAU*i/12.),.03)
		if g.vertical==0. and g.lift>53.: distance=maxf(distance,g.p.distance_to(site.p))
		if distance>6.4: break
	check(distance>6.4 and g.helipad.is_empty(),"no invisible helipad boundary")
	print("EW DECK walk ",distance)
	# Sloping test deck spans cell x=0. Two triangles lead to a rectangular
	# opening with a 20 cm lip. Actual ground is ~60 m below these panels.
	visit(g,Vector2(-1.,.5))
	var y:float=g.region.altitude(g.p)+60.
	var b=Batch.new()
	b.support=Deck.new()
	b.quad(Vector3(-2.,y,-1.),Vector3(1.,y+1.5,-1.),Vector3(1.,y+1.5,1.),Vector3(-2.,y,1.),Vector3.UP)
	b.box(Vector3(1.1,y+1.45,0.),Vector3(.2,.1,2.),Color.WHITE)
	b.box(Vector3(3.,y+1.45,0.),Vector3(1.,.1,2.),Color.WHITE)
	# Decorative water must not carry the avatar.
	b.kind=Vector2(3.,0.)
	b.quad(Vector3(1.2,y+1.5,-1.),Vector3(2.5,y+1.5,-1.),Vector3(2.5,y+1.5,1.),Vector3(1.2,y+1.5,1.),Vector3.UP)
	var entry=g.city.loaded[Vector2i(-1,0)]
	b.support.finish(entry,b.attach(entry.node,g.city.mat))
	for z in [-.7,.72]:
		for x in [-1.9,-.2,.0,.13,.9]:
			var h=Deck.level(g.city,Vector2(x,z),y-.1,y+2.)
			check(absf(h-y-(x+2.)*.5)<.002,"slope at %s"%x)
	check(absf(Deck.level(g.city,Vector2(1.1,.5),y,y+4.)-y-1.5)<.002,"narrow ledge")
	check(Deck.level(g.city,Vector2(1.32,.5),y,y+4.)==-INF,"opening over water")
	g.lift=y+.5-g.region.altitude(g.p)
	for i in 21: Deck.walk(g,Vector2(.1,0.),.033)
	check(g.p.x>1.07 and g.vertical==0. and absf(g.lift+g.region.altitude(g.p)-y-1.5)<.02,"walk up slope across cell")
	var top:float=g.region.altitude(g.p)+g.lift
	for i in 7: Deck.walk(g,Vector2(.1,0.),.033)
	check(g.p.x>1.75 and g.vertical< -1. and g.region.altitude(g.p)+g.lift<top-.08,"step into opening")
	for i in 160: Deck.walk(g,Vector2.ZERO,.033)
	check(g.vertical==0. and g.lift<30.,"settle without hanging")
	print("EW ROOFS failures=",failures)
	g.queue_free()
	await process_frame
	quit(int(failures>0))
