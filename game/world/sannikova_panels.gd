extends RefCounted
## Address-bound residential profiles, never applied by guessed height alone.
const F=preload("res://world/street_frame.gd")
const P44=[
	[-1598.0,902.1,-1605.3,914.8],[-1543.3,951.3,-1536.0,938.9], # 9к2 seam
	[-1590.6,1253.6,-1600.0,1248.2],[-1628.8,1053.5,-1635.8,1065.9], # 1, 3к1
	[-1521.2,1129.9,-1548.0,1177.7], # both eastern returns across the tile seam
	[-1650.2,1061.9,-1650.6,1048.2],[-1447.2,997.2,-1498.8,1091.1], # 3к2, 7+9к1
]
const P30=[-1512.5,853.2,-1397.6,918.2] # 11к1
const MILK=Color("dce2df")
const WARM=Color("dfd5b2")
const BASE=Color("33424b")
const END_BLUE=Color("437c9e")
const DOOR=Color("693c35")

static func series(poly)->int:
	if not (poly[0] in [44.,63.]) or poly[1]!=0. or poly[3].size()!=1: return 0
	var id:Array=poly[4].slice(0,4)
	if poly[0]==63. and id in P44: return 44
	return 30 if poly[0]==44. and id==P30 else 0

static func datum(poly)->Vector2:
	var id:Array=poly[4].slice(0,4)
	if id in [P44[0],P44[1]]: return Vector2(-1548.,940.)
	if id in [P44[2],P44[3],P44[4]]: return Vector2(-1548.,1150.)
	return Vector2(id[0],id[1])

static func face(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,model:int,distant:bool):
	var w:=a.distance_to(d)
	if w<.12: return
	# The cut at x=-1548 is inside the joined buildings, not a painted end wall.
	if model==44 and absf(a.x+1548.)<.01 and absf(d.x+1548.)<.01: return
	var floors:=17 if model==44 else 12
	var pitch:=h/floors
	var lo:=a.y-base
	var up:=Vector3.UP*(h-lo)
	var tall:=w>=16.
	b.kind=Vector2(26.,(6. if model==44 else 9.) if tall else 4.)
	b.tint=tint
	b.quad(a,d,d+up,a+up,n,Vector2(0.,lo/pitch),Vector2(maxi(1,roundi(w/3.2)),floors))
	var center:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(Vector2(center.x,center.z)+Vector2(n.x,n.z)*.16,ring): n=-n
	var f=F.new(b,Vector3(center.x,base,center.z),atan2(n.x,n.z))
	f.panel(0.,(.65+lo)*.5,.027,w,.65-lo,BASE)
	f.box(0.,h-.30,.025,w,.42,.32,tint.lightened(.10))
	if not tall:
		if model==44 and w>6.:
			for x in [-w*.5+.38,w*.5-.38]:
				f.panel(x,h*.5,.041,.14,h,END_BLUE)
		return
	var sections:=maxi(1,roundi(w/(18.4 if model==44 else 22.)))
	var span:=w/sections
	for index in sections:
		var x:float=span*(index+.5-sections*.5)
		var entrance:bool=n.z<.72
		var stairs_x:=x-span*.19
		var rack_x:=x+span*.24
		var start:=pitch-.14
		var height:=h-start-.89
		# Light uprights and offset staircase slots break up the repeating flats.
		if model==44 and entrance:
			f.panel(stairs_x,h*.5+.08,.11,2.45,h-.83,tint,26,7.,Vector2(1.,floors))
			for side in [-1.,1.]:
				f.box(stairs_x+side*1.14,h*.5,.105,.27,h-.43,.24,MILK)
		var rack_width:=minf(span*.30,4.26 if model==44 else 5.1)
		f.panel(rack_x,start+height*.5,.79,rack_width,height,tint,27,8. if model==44 else 10.,Vector2(2.,floors-1))
		for side in [-1.,1.]:
			f.box(rack_x+side*(rack_width*.5-.061),start+height*.5,.396,.13,height,.79,tint.darkened(.10))
		for y in [start,h-.87]: f.box(rack_x,y,.42,rack_width,.17,.83,tint)
		if distant: continue
		f.box(rack_x,start+height*.5,.81,.093,height,.07,MILK)
		if entrance:
			f.box(stairs_x,1.27,.12,2.68,2.52,.26,tint)
			f.panel(stairs_x,1.22,.27,1.55,2.12,DOOR)
			f.panel(stairs_x+.16,1.53,.283,.40,.83,Color("334451"),6)
			f.box(stairs_x,2.72,.82,2.93,.19,1.63,tint)
			for j in 2: f.box(stairs_x,.084-j*.09,.63+j*.33,2.46,.18,.53,Color("949a99"))
