extends Node3D
## Four nested sections with nylon slide blocks and rubber shoes. The same
## time curve runs backwards for descending, retracting and setting down.
const Batch=preload("res://world/batch.gd")
const Facade=preload("res://world/school962_sannikova.gd")
const FOOT_Z=2.44
const LIFT=1.05
const EXTEND=1.99
const CLIMB=3.45
const OVER=9.7
const DURATION=11.46
const RAIL=Color("70808f")
const EDGE=Color("a1acb0")
const DARK=Color("394146")
const LOCK=Color("ef921d")
var sections:Array[MeshInstance3D]=[]
var rung:float
var floor_y:float
var slope:float
var landing:Vector3
var sidewalk:Vector3
var folded:Vector3
var eye_start:Transform3D
var start:Vector3
var elapsed:=0.
var down:=false
var was_third:=false
var vault:=0.
var time:=0.
var pickup:=0.

func build(x:float,base:float):
	floor_y=base
	var rise:=Facade.SILL-base-.07
	slope=atan2(FOOT_Z-.155,rise)
	rung=Vector2(FOOT_Z-.155,rise).length()/25.
	landing=Vector3(x,0.,-.685)
	sidewalk=Vector3(x,base,FOOT_Z+.84)
	folded=Vector3(x,base,FOOT_Z+.31)
	position=Vector3(x,base+.043,FOOT_Z)
	var paint:=StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo=true
	paint.vertex_color_is_srgb=true
	paint.roughness=.57
	paint.metallic=.22
	for i in 4:
		var b:=Batch.new()
		var half:=.266-i*.017
		var length:=7.*rung
		for sign_ in [-1.,1.]:
			var dx:float=half*sign_
			b.box(Vector3(dx,length*.5,0.),Vector3(.049,length,.046),RAIL)
			b.box(Vector3(dx+sign_*.014,length*.5,.024),Vector3(.008,length,.003),EDGE)
			for end_y in [.033,length-.033]:
				b.box(Vector3(dx,end_y,0.),Vector3(.059,.069,.05),DARK)
			if i==0:
				b.box(Vector3(dx,.03,.005),Vector3(.088,.059,.073),DARK)
			if i<3:
				b.box(Vector3(dx,length-.17,.018),Vector3(.061,.11,.082),LOCK)
				b.box(Vector3(dx,length-.17,.06),Vector3(.022,.042,.01),DARK)
			if i==0 or i==3:
				b.box(Vector3(dx,length*.61,.024),Vector3(.036,.22,.004),Color("37546d"))
				for k in 3: b.box(Vector3(dx,length*.61+.025*k,.027),Vector3(.025,.01,.002),EDGE)
		for j in 7:
			var y:=(j+.5)*rung
			b.box(Vector3(0.,y,0.),Vector3(2.*half-.044,.031,.041),EDGE)
			b.box(Vector3(0.,y+.016,.004),Vector3(2.*half-.05,.004,.019),Color("727b7f"))
		sections.append(b.attach(self,paint))
	deploy(0.)

func deploy(t:float):
	pickup=smoothstep(LIFT,EXTEND,t)
	var lean:=smoothstep(EXTEND+.62,CLIMB,t)
	rotation.x=-lerpf(PI*.5,.045,pickup)-lean*(slope-.045)
	# Telescoping sections remain overlapped by one rung at full extension.
	var height:=0.
	for i in 4:
		if i>0:
			var delay:float=.22*(3-i)
			height+=6.*rung*smoothstep(EXTEND+delay,EXTEND+delay+.84,t)
		sections[i].position=Vector3(0.,height,.053*i)

func begin(g,descending:bool,feet:Vector3):
	down=descending
	start=feet
	eye_start=g.cam.transform
	was_third=g.third
	g.third=true
	elapsed=0.
	g.stance.ladder_yaw=get_parent().rotation.y
	time=DURATION if down else 0.

# Match the nested rail offsets in build(). Each hand or shoe stays on its
# rung for one step and arcs to the next free rung during the other step.
func bar(index:int)->Vector3:
	if index<0: return Vector3(position.x,floor_y,FOOT_Z)
	return position+basis.y*(rung*(mini(index,24)+.5))+basis.z*(.053*mini(index/6,3))

func contact(step:float,offset:int,hand:bool)->Vector3:
	var n:=floori((step+offset)*.5)*2-offset
	var u:=smoothstep(1.,2.,step-n)
	var k:=n+(5 if hand else 0)
	var target:=bar(k).lerp(bar(k+2),u)
	target.z+=sin(PI*u)*(.071 if hand else .096)
	return target

func sample(g,dt:float)->Vector3:
	elapsed=minf(DURATION,elapsed+dt)
	time=DURATION-elapsed if down else elapsed
	var t:=time
	deploy(t)
	var grab:=smoothstep(.32,1.02,t)*(1.-smoothstep(OVER+.93,DURATION-.07,t))
	var climbing:=smoothstep(CLIMB-.34,CLIMB+.18,t)
	# Short ease regions preserve even rung spacing over the middle of the climb.
	var a:=clampf((t-CLIMB)/(OVER-CLIMB),0.,1.)
	var u:=(a-.04 if a>.08 else a*a/.16)/.92
	if a>.92: u=1.-(1.-a)*(1.-a)/(.16*.92)
	var steps:=u*(Facade.SILL-.53-floor_y)/(rung*cos(slope))
	var phase:=steps*PI
	vault=smoothstep(OVER-.42,OVER+.32,t)*(1.-smoothstep(OVER+.97,DURATION-.08,t))
	g.stance.ladder=Vector4(grab,climbing,phase,vault)
	var feet:Vector3=sidewalk if down else start
	feet=feet.lerp(folded,smoothstep(0.,.61,t))
	# Start behind the rubber shoes. Slide the grip from the first rung
	# up the rails as the pack rises, keeping both feet clear of the metal.
	var slide:=smoothstep(.16,.96,pickup)
	var depth:=.106*(1.-smoothstep(EXTEND,EXTEND+.48,t))
	var reach:=position+basis.y*(rung*(.5+3.*slide))+basis.z*depth
	g.stance.ladder_bend=1.-smoothstep(.149,1.06,reach.y-floor_y)
	var raised:=Vector3(reach.x,floor_y,maxf(FOOT_Z+.29,reach.z+.43))
	feet=feet.lerp(raised,smoothstep(LIFT-.06,LIFT+.19,t))
	var top:=Vector3(position.x,Facade.SILL-.53,.694)
	var stance:=Vector3(position.x,floor_y,FOOT_Z+.322)
	feet=feet.lerp(stance.lerp(top,u),smoothstep(CLIMB-.32,CLIMB+.1,t))
	feet.y+=.024*sin(phase)*sin(phase)*climbing
	# Lift the soles past the top bar before bringing them onto the sill.
	feet.y=lerpf(feet.y,Facade.SILL+.079,smoothstep(OVER-.1,OVER+.36,t))
	feet.z=lerpf(feet.z,.184,smoothstep(OVER+.18,OVER+.49,t))
	feet.z=lerpf(feet.z,-.448,smoothstep(OVER+.4,OVER+1.04,t))
	var end:Vector3=start if down else landing
	feet=feet.lerp(end,smoothstep(OVER+1.,DURATION,t))
	for i in 2:
		var hand:=reach.lerp(contact(steps,1-i,true),climbing)-feet
		g.stance.hands[i]=Vector3(.191,hand.y,hand.z).lerp(Vector3(.226,.53,-.415),vault)
		var foot:=contact(steps,i,false)-feet
		g.stance.shoes[i*2]=foot.y+.028
		g.stance.shoes[i*2+1]=-foot.z-.118
	return feet

func view(g,feet:Vector3):
	var t:=time
	var root:Node3D=get_parent()
	# Pull out for the lift. Follow the rail, then pass through the open
	# leaf at tucked head height, blending back into the selected view.
	var high:=smoothstep(EXTEND-.42,CLIMB+.86,t)
	var follow:=smoothstep(CLIMB,CLIMB+1.7,t)
	var arm:=Vector3(-2.69+1.48*follow,1.76-.74*high,2.57+.6*high)
	arm+=Vector3(-1.24,0.,1.36)*high*(1.-follow)
	var aim:=Vector3(.03,.83+2.14*high-1.70*follow,-.45)
	var look:=Transform3D(Basis.IDENTITY,feet+arm).looking_at(feet+aim)
	var first:=smoothstep(OVER-.65,OVER+.61,t)
	var eye:=feet+Vector3(0.,1.56-.52*vault,0.)
	var enter:=Transform3D(Basis(Vector3.RIGHT,-.09),eye)
	look=look.interpolate_with(enter,first)
	var blend_in:=smoothstep(0.,.61,elapsed)
	var blend_out:=smoothstep(DURATION-.66,DURATION,elapsed)
	var shot:=eye_start.interpolate_with(root.transform*look,blend_in)
	var yaw:float=root.rotation.y+(0. if down else 1.12)
	var target:=root.to_global(feet)+Vector3.UP*1.67
	var facing:=Basis.from_euler(Vector3(-.1,yaw,0.))
	if was_third:
		var offset:=facing.z*3.1+Vector3.UP*.39
		target=target+offset if down else root.camera_limit(target,target+offset)
		facing*=Basis(Vector3.RIGHT,-.14)
	g.cam.transform=shot.interpolate_with(Transform3D(facing,target),blend_out)
	g.avatar.visible=g.cam.position.distance_to(root.to_global(eye))>.68
