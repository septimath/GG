extends SceneTree
const Stance=preload("res://world/stance.gd")
const Deck=preload("res://world/walk_surface.gd")
const Person=preload("res://art/person.gd")

class Street:
	var NEIGHBORS=[Vector2i.ZERO]
	var loaded={}
	func obstacle(_p,_low): return null
	func altitude(_p): return 0.
	func occupies(_g,_p): return false

class Walker:
	var stance=Stance.new()
	var city=Street.new()
	var region=city
	var drivetrain=city
	var plane={"active":false,"pilot_fall":{"active":false}}
	var mall={"active":false,"ride":false}
	var school={"inside":false,"busy":false}
	var seating={"active":false,"mix_pose":0.}
	var avatar=MeshInstance3D.new()
	var flying=false
	var driving=false
	var third=true
	var ctrl=true
	var p=Vector2(2,2)
	var lift=0.
	var blend=0.
	var vertical=0.
	var gait=0.
	var sprint=0.
	var heading=0.
	var yaw=0.
	func held(key): return key==KEY_CTRL and ctrl

func _initialize():
	var g=Walker.new()
	var s=g.stance
	var ceiling=Deck.new()
	ceiling.faces=PackedVector3Array([Vector3(0,1.45,0),Vector3(5,1.45,0),Vector3(0,1.45,5)])
	ceiling.bounds=AABB(Vector3(0,1.44,0),Vector3(5,.02,5))
	g.city.loaded[Vector2i.ZERO]={"decks":[ceiling]}
	assert(not Deck.can_walk(g,g.p,0.,.346,s.height()))
	s.update(g,.05)
	assert(s.crouch>0. and s.crouch<1. and s.eye()<1.67)
	for i in 5: s.update(g,.05)
	assert(s.crouch==1. and s.speed()<.6 and s.eye()<s.height())
	assert(Deck.can_walk(g,g.p,0.,.346,s.height()))
	g.ctrl=false
	for i in 7: s.update(g,.05)
	assert(s.crouch==1.)
	g.p=Vector2(6,6)
	for i in 7: s.update(g,.05)
	assert(s.crouch==0.)
	g.ctrl=true
	g.flying=true
	s.update(g,.05)
	assert(s.crouch==0. and s.speed()==1.)
	g.flying=false
	g.avatar.mesh=Person.new().build(Color.WHITE,0,true)
	Person.drive(g.avatar,0.,0.)
	s.ladder=Vector4(1.,1.,PI*.5,0.)
	s.ladder_yaw=1.1
	s.pose(g,.016)
	assert(is_equal_approx(g.heading,s.ladder_yaw))
	var mat=g.avatar.material_override
	var left:Vector4=mat.get_shader_parameter("grip_left")
	var right:Vector4=mat.get_shader_parameter("grip_right")
	assert(left.is_finite() and right.is_finite() and left.w==1. and left!=right)
	s.reset()
	g.vertical=5.3
	s.pose(g,.016)
	assert(s.pack_lag<0.)
	g.vertical=-5.
	s.pose(g,.085)
	assert(absf(s.pack_lag)<=.009)
	g.vertical=0.
	for i in 60: s.pose(g,.016)
	assert(absf(s.pack_lag)<.00001)
	s.snow=Vector4(1.,1.,0.,0.)
	s.pose(g,.016)
	assert(s.ball_local().y<.14)
	g.avatar.free()
	print("EW STANCE OK")
	quit()
