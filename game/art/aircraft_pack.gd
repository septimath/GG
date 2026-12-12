extends RefCounted
## Original arcade-only display aircraft. Unarmed, no external stores.
## Local -Z is the nose. Gear/skid contact is -1.56/-1.19 in local Y.
var rotor:MeshInstance3D
var tail_rotor:MeshInstance3D
var control:MeshInstance3D
var rotor_rate:=0.0
var exhaust:MeshInstance3D

func build_exhaust(parent:Node3D) -> void:
	# Both nozzles share a low-overdraw, 12-triangle animated effect.
	var surface:=SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	for x in [-1.01,1.01]:
		for sector in 3:
			var side:=Vector3(cos(PI*sector/3.),sin(PI*sector/3.)*.77,0.)
			var base:=Vector3(x,-.15,6.26)
			var tail:=base+Vector3.BACK*6.6
			for corner in [0,1,2,0,2,3]:
				var uv:Vector2=[Vector2.ZERO,Vector2.RIGHT,Vector2.ONE,Vector2.DOWN][corner]
				surface.set_uv(uv)
				surface.add_vertex(base.lerp(tail,uv.y)+side*(2.*uv.x-1.)*lerpf(.39,.57,uv.y))
	exhaust=MeshInstance3D.new()
	exhaust.mesh=surface.commit()
	exhaust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var effect:=ShaderMaterial.new()
	effect.shader=preload("res://art/jet_exhaust.gdshader")
	exhaust.material_override=effect
	exhaust.visible=false
	parent.add_child(exhaust)

func set_afterburner(strength:float) -> void:
	exhaust.visible=strength>.01
	if exhaust.visible: exhaust.material_override.set_shader_parameter("boost",strength)

func build(parent:Node3D,_mat:ShaderMaterial,type:int) -> void:
	if type==1:
		var jet=preload("res://art/display_jet.gd").new()
		control=jet.airframe(parent)
		build_exhaust(parent)
	else:
		var helicopter=preload("res://art/civil_helicopter.gd").new()
		helicopter.build(parent)
		rotor=helicopter.rotor
		tail_rotor=helicopter.tail_rotor

func animate(dt:float,speed:float,throttle:float,turn:float,pitch:float) -> void:
	var blend:=1.-exp(-dt*8.)
	if rotor!=null:
		rotor_rate=lerpf(rotor_rate,4.5+throttle*21.+minf(speed,25.)*.26,1.-exp(-dt*2.2))
		rotor.rotation.y=fposmod(rotor.rotation.y+dt*rotor_rate,TAU)
		rotor.rotation.z=lerpf(rotor.rotation.z,-turn*.10,blend)
		rotor.rotation.x=lerpf(rotor.rotation.x,-pitch*.13,blend)
		tail_rotor.rotation.x=fposmod(tail_rotor.rotation.x-dt*rotor_rate*2.18,TAU)
	if control!=null:
		control.rotation.x=lerpf(control.rotation.x,-pitch*.19,blend)
