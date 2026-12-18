extends MultiMeshInstance3D
# One draw, with no per-piece transforms or rigid bodies in the frame loop.
const School=preload("res://world/school_address_pass.gd")
const PALETTE=["ff3357","ffe12b","a5f541","33edc4","55c2ff","8840ff","ff70bf","ff9827","ffffff"]
var sound:AudioStreamPlayer3D
var paint:=ShaderMaterial.new()
var age:=0.

func _init():
	cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	hide()

func pop(rng:RandomNumberGenerator)->AudioStreamWAV:
	var wave:=AudioStreamWAV.new()
	wave.format=AudioStreamWAV.FORMAT_16_BITS
	wave.mix_rate=22050
	var data:=PackedByteArray()
	data.resize(2*10000)
	# Two close snaps, a short cardboard resonance and outdoor reflections.
	for i in 10000:
		var t:=i/22050.
		var t2:=t-.101
		var crack:=exp(-t*43.)+.17*exp(-t*8.)
		if t2>0.: crack+=exp(-t2*37.)*.84
		if t>.184: crack+=.26*exp(-(t-.184)*22.)
		var v:=rng.randf_range(-.84,.84)+.33*sin(t*TAU*(195.-t*282.))
		data.encode_s16(i*2,roundi(clampf(v*crack,-1.,1.)*31000.))
	wave.data=data
	return wave

func build(g):
	var rng:=RandomNumberGenerator.new()
	rng.seed=962
	var lines:=School.Sannikova.approach_hedges(School.P[School.S33])
	var origins:Array[Vector3]=[]
	for i in 2:
		var h:Array=lines[i]
		origins.append(g.region.point(Vector2(h[0],h[1]+.69),.69))
	position=(origins[0]+origins[1])*.5
	paint.shader=preload("res://art/confetti.gdshader")
	var paper:=QuadMesh.new()
	paper.size=Vector2(.063,.123)
	paper.material=paint
	multimesh=MultiMesh.new()
	multimesh.transform_format=MultiMesh.TRANSFORM_3D
	multimesh.use_colors=true
	multimesh.use_custom_data=true
	multimesh.mesh=paper
	multimesh.instance_count=460
	for i in multimesh.instance_count:
		var p:=origins[i%2]-position+Vector3(rng.randf_range(-.26,.26),0.,rng.randf_range(-.5,.52))
		multimesh.set_instance_transform(i,Transform3D(Basis.IDENTITY,p))
		multimesh.set_instance_color(i,Color(PALETTE[i%PALETTE.size()]))
		multimesh.set_instance_custom_data(i,Color(rng.randf_range(-6.,6.),rng.randf_range(10.,17.),rng.randf_range(-5.,5.),rng.randf()*TAU))
	custom_aabb=AABB(Vector3(-10,-2,-7),Vector3(21,13,14))
	sound=AudioStreamPlayer3D.new()
	add_child(sound)
	sound.stream=pop(rng)
	sound.unit_size=15.
	sound.max_db=-1.
	sound.max_distance=68.

func burst(g):
	if not multimesh: build(g)
	age=0.
	paint.set_shader_parameter("age",age)
	show()
	sound.play()

func tick(dt:float):
	if not visible: return
	age+=dt
	if age>5.2: hide()
	else: paint.set_shader_parameter("age",age)
