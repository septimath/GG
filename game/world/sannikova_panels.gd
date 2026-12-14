extends RefCounted
## Address-bound residential profiles, never applied by guessed height alone.
const F=preload("res://world/street_frame.gd")
const P44=[
	[-1598.0,902.1,-1605.3,914.8],[-1543.3,951.3,-1536.0,938.9], # 9к2 seam
	[-1590.6,1253.6,-1600.0,1248.2],[-1628.8,1053.5,-1635.8,1065.9], # 1, 3к1
	[-1521.2,1129.9,-1548.0,1177.7], # both eastern returns across the tile seam
	[-1650.2,1061.9,-1650.6,1048.2],[-1447.2,997.2,-1498.8,1091.1], # 3к2, 7+9к1
]
# Additional panel-series addresses matched to compiled OSM outlines. The
# individually authored Khachaturyana 7 and Kargopolskaya 11k1 stay untouched.
const P44_DISTRICT=[
	[-1807.4,1184.9,-1803.7,1314.5],[-1791.6,919.2,-1810.,919.5],[-1639.5,873.6,-1733.7,820.],[-1804.7,723.8,-1797.3,711.8], # Kargopolskaya 2/6/10/11k2
	[-1214.7,554.6,-1231.4,585.5],[-1496.8,385.8,-1503.5,382.1],[-1855.3,192.4,-1854.3,190.8],[-1565.8,349.6,-1576.2,343.9],[-1847.9,453.1,-1835.8,459.8], # Dekabristov 10k3/10k1/2k1/2k3/4k3
	[-840.1,758.7,-842.1,762.7],[-869.9,789.2,-858.5,795.2],[-771.1,809.3,-765.4,798.2], # Dekabristov 20k1 (split)
	[-528.1,944.3,-532.8,953.4],[-425.9,993.2,-434.,988.9],[-217.9,1119.5,-222.2,1128.9], # Dekabristov 20k3/28k1/28k2
	[-459.5,307.4,-458.4,311.4],[-272.5,612.3,-290.6,541.6],[-122.4,508.4,-124.7,509.1], # Pestelya 11/6/6B
	[6.6,671.2,19.3,667.2],[25.7,729.9,38.4,725.9],[-1946.4,240.4,-1939.,224.6], # Musorgskogo 5k3/5k2; Altufyevskoye 34k2
]
const P3=[
	[-1596.3,675.3,-1572.8,630.4], # Kargopolskaya 16k2, FC Renovation 2025
	[-1346.,748.6,-1358.7,741.6],[-1384.5,788.8,-1371.8,795.9], # Sannikova 15k2
]
const P30=[-1512.5,853.2,-1397.6,918.2] # 11к1
const MILK=Color("e2e6e2")
const WARM=Color("dfd5b2")
const BASE=Color("33424b")
const END_BLUE=Color("437c9e")
const DOOR=Color("693c35")

static func series(poly)->int:
	if not (poly[0] in [44.,63.]) or poly[1]!=0. or poly[3].size()!=1: return 0
	var id:Array=poly[4].slice(0,4)
	if poly[0]==63. and (id in P44 or id in P44_DISTRICT): return 44
	if poly[0]==63. and id in P3: return 317
	return 30 if poly[0]==44. and id==P30 else 0

static func finish(poly)->int:
	var id:Array=poly[4].slice(0,4)
	if id==P3[0]: return 32 # Peach panels and dark faceted loggias.
	if id in P44: return 0 # Blue and white, confirmed on Sannikova.
	if id==P44_DISTRICT[4]: return 16 # Rust-brown trim, official street photograph.
	if id==P44_DISTRICT[1]: return 24 # Coffee-brown trim, current address gallery.
	return 8 # Unconfirmed panel color: light neutral, not assumed blue.

static func current_entry(poly,edge:int)->int:
	var id:Array=poly[4].slice(0,4)
	if id==P44[5] and edge==3: return 1 # Sannikova 3k2, north courtyard.
	if id==P44[6] and edge==1: return 2 # No. 7 side of the merged 7/9k1 outline.
	return 0

static func datum(poly)->Vector2:
	var id:Array=poly[4].slice(0,4)
	if id in [P3[1],P3[2]]: return Vector2(-1372.,781.1)
	if id in [P44[0],P44[1]]: return Vector2(-1548.,940.)
	if id in [P44[2],P44[3],P44[4]]: return Vector2(-1548.,1150.)
	if id in [P44_DISTRICT[9],P44_DISTRICT[10],P44_DISTRICT[11]]: return Vector2(-837.,790.)
	return Vector2(id[0],id[1])

static func internal_edge(poly,a:Vector2,b:Vector2)->bool:
	var id:Array=poly[4].slice(0,4)
	if id in P44 and absf(a.x+1548.)<.05 and absf(b.x+1548.)<.05: return true
	if id in [P3[1],P3[2]] and absf(a.y-781.1)<.05 and absf(b.y-781.1)<.05: return true
	if id in [P44_DISTRICT[9],P44_DISTRICT[10],P44_DISTRICT[11]] and absf(a.y-781.1)<.06 and absf(b.y-781.1)<.06:
		var lo:=minf(a.x,b.x)
		var hi:=maxf(a.x,b.x)
		return (lo>=-865.86 and hi<=-851.04) or (lo>=-824.67 and hi<=-797.43)
	return false

static func p44_face(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,distant:bool,finish_style:int,surveyed_entry:int,region):
	var w:=a.distance_to(d)
	var mid:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(Vector2(mid.x,mid.z)+Vector2(n.x,n.z)*.16,ring): n=-n
	var f=F.new(b,Vector3(mid.x,base,mid.z),atan2(n.x,n.z))
	var lo:=a.y-base
	var panel_style:=float(finish_style)
	var cap:=tint.lightened(.09)
	var pitch:=h/17.
	var stripe:=Color("608eb0") if finish_style==0 else (Color("79594d") if finish_style==16 else (Color("846c60") if finish_style==24 else tint.darkened(.205)))
	# The short faces are tile and joints, not a strip of apartment windows.
	if w<16.:
		f.panel(0.,(h+lo)*.5,0.,w,h-lo,tint,28,panel_style+5.,Vector2(maxf(1.,w/3.),17.))
		f.box(0.,h-.13,.03,w,.22,.31,cap)
		if w>=5.8:
			for side in [-1.,1.]:
				f.panel(w*.5*side-side*.42,h*.5,.048,.16,h,stripe)
		return
	# Panel rows remain the same height from the entrance to the crown. Raised
	# three-window bays and stair cores share this datum and the ground plate.
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,tint,28,panel_style+5.,Vector2(maxf(1.,w/3.3),17.))
	f.panel(0.,(lo+.89)*.5,.043,w,.89-lo,BASE)
	var sections:=maxi(1,roundi(w/20.))
	var span:=w/sections
	for i in sections:
		var x:=span*(i+.5-sections*.5)
		var stair_x:=x-span*.293
		var stair_w:=minf(3.4,span*.178)
		var is_entry:=n.z<.72
		var bay_x:=x+span*.142
		var bay_w:=span*.48
		var left_edge:=x-span*.5
		var stall_l:=stair_x-stair_w*.5
		var stall_r:=stair_x+stair_w*.5
		var inner_left:=bay_x-bay_w*.5-stall_r
		var right_edge:=x+span*.5
		var bay_right:=bay_x+bay_w*.5
		for run in [[left_edge,stall_l],[stall_r,stall_r+inner_left],[bay_right,right_edge]]:
			var flat_w:float=run[1]-run[0]
			if flat_w<.19: continue
			f.panel((run[0]+run[1])*.5,(h+pitch)*.5,.056,flat_w,h-pitch,tint,28,panel_style,Vector2(maxi(1,roundi(flat_w/3.05)),16.))
			f.panel((run[0]+run[1])*.5,pitch*.5+.38,.054,flat_w,pitch-.76,tint,28,panel_style+4.)
			f.box((run[0]+run[1])*.5,h-.15,.035,flat_w,.24,.32,cap)
		# Solid return walls and depth on both tiers, visible from an oblique
		# aerial camera as well as at the entrance. One structural bay per section.
		var bay_depth:=.82 if is_entry else 1.02
		var bottom:=pitch-.12
		var top:=h-.51
		var bay_h:=top-bottom
		f.box(bay_x,bottom+bay_h*.5,bay_depth*.5,bay_w,bay_h,bay_depth,tint.darkened(.045))
		f.panel(bay_x,bottom+bay_h*.5,bay_depth+.021,bay_w-.25,bay_h,tint,28,panel_style+1.,Vector2(3.,16.))
		f.panel(bay_x,pitch*.5+.37,.071,bay_w,pitch-.74,tint,28,panel_style+4.,Vector2(3.,1.))
		f.box(bay_x,top-.19,bay_depth*.53,bay_w+.16,.36,bay_depth+.24,cap)
		f.panel(bay_x,top-.55,bay_depth+.029,bay_w-.41,.46,stripe)
		for side in [-1.,1.]:
			f.box(bay_x+side*(bay_w*.5-.075),bottom+bay_h*.5,bay_depth+.028,.15,bay_h,.10,cap)
		var core_depth:=.32 if is_entry else .20
		var core_top:=h+.31
		f.box(stair_x,core_top*.5,core_depth*.46,stair_w,core_top,core_depth,cap)
		f.panel(stair_x,(core_top+pitch)*.5,core_depth+.013,stair_w-.09,core_top-pitch,tint,28,panel_style+2.,Vector2(1.,16.))
		f.box(stair_x,core_top-.08,core_depth*.4,stair_w+.15,.18,core_depth+.29,cap)
		if not distant and is_entry:
			if surveyed_entry>0:
				var landing:Vector3=f.at(stair_x,0.,2.2)
				var ground:float=region.altitude(Vector2(landing.x,landing.z))
				var door_frame=F.new(b,Vector3(f.origin.x,ground,f.origin.z),f.yaw)
				sannikova_entry(door_frame,stair_x,i,surveyed_entry)
				continue
			f.panel(stair_x,1.39,core_depth+.02,1.54,2.24,DOOR)
			f.panel(stair_x+.27,1.54,core_depth+.039,.48,.96,Color("455760"),6)
			f.box(stair_x,2.77,.72,stair_w+.28,.16,1.47,cap)
			for j in 3: f.box(stair_x,.12-j*.072,.68+j*.32,stair_w-.2,.21,.47,Color("929794"))

static func sannikova_entry(f,x:float,index:int,profile:int):
	var brick:=Color("537d97") if profile==1 else Color("a15449")
	var frame:=Color("dbe2df")
	var glass:=Color("607d86")
	f.box(x,1.39,.84,4.25,2.78,1.64,brick)
	f.panel(x,1.43,1.677,2.08,2.34,glass,6)
	f.panel(x,2.56,1.686,3.68,.39,glass,6)
	for j in [-1.,0.,1.]: f.box(x+j*1.01,1.42,1.699,.075,2.23,.064,frame)
	f.box(x,2.99,1.04,4.79,.24,2.05,frame)
	# Shallow curved lip made of six connected visor bays.
	for i in 6:
		var l:=i/6.*2.-1.
		var r:=(i+1.)/6.*2.-1.
		var z0:=2.11+.28*(1.-l*l if profile==1 else 1.-absf(l)*.20)
		var z1:=2.11+.28*(1.-r*r if profile==1 else 1.-absf(r)*.20)
		var x0:=x+l*2.39
		var x1:=x+r*2.39
		f.b.kind=Vector2(4,0)
		f.b.tint=frame
		f.b.quad(f.at(x0,3.08,z0),f.at(x1,3.08,z1),f.at(x1,3.08,1.78),f.at(x0,3.08,1.78),Vector3.UP)
		f.b.quad(f.at(x1,2.87,z1),f.at(x0,2.87,z0),f.at(x0,3.08,z0),f.at(x1,3.08,z1),f.normal)
	for j in 3: f.box(x,.30-j*.097,1.88+j*.37,4.37,.24,.50,Color("939995"))
	# Use the confirmed parallel approach on the courtyard side without
	# moving the mapped footprint or blocking the sidewalk.
	var side_:=1. if profile==1 else -1.
	var a:Vector3=f.at(x+2.35*side_,.36,2.14)
	var b:Vector3=f.at(x+6.61*side_,.045,2.14)
	f.b.kind=Vector2(4,0)
	f.b.tint=Color("838c8b")
	if side_>0.: f.b.quad(a,a+f.normal,b+f.normal,b,Vector3.UP)
	else: f.b.quad(b,b+f.normal,a+f.normal,a,Vector3.UP)
	for side in [Vector3.ZERO,f.normal]:
		var rail:Vector3=side+Vector3.UP*.80
		F.Models.limb(f.b,a+rail,b+rail,.032,.032,frame)
		for j in 4:
			var p:=a.lerp(b,j/3.)
			F.Models.limb(f.b,p+side,p+rail,.028,.028,frame)
	if index%2==0: f.box(x,2.19,1.736,.48,.082,.054,frame)

static func p3_face(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,distant:bool,finish_style:int):
	var w:=a.distance_to(d)
	var center:=(a+d)*.5
	if Geometry2D.is_point_in_polygon(Vector2(center.x,center.z)+Vector2(n.x,n.z)*.16,ring): n=-n
	var f=F.new(b,Vector3(center.x,base,center.z),atan2(n.x,n.z))
	var lo:=a.y-base
	var photo_finish:=finish_style==32
	var is_part:=not photo_finish
	var end:=w<18.3 and (photo_finish or absf(d.z-a.z)<w*.56)
	var color_band:=float(finish_style)
	# Side wall of the photographed slab is a nearly uninterrupted panel grid.
	f.panel(0.,(h+lo)*.5,0.,w,h-lo,tint,29,color_band+(1. if end else 0.),Vector2(maxi(1,roundi(w/5.2)),17.))
	f.panel(0.,(lo+1.12)*.5,.025,w,1.12-lo,Color("55605f"))
	f.box(0.,h-.13,.01,w,.24,.24,tint.lightened(.10))
	if end: return
	var pitch:=h/17.
	var bottom:=pitch-.10
	var roof:=h-.40
	var log_h:=roof-bottom
	var positions:=[-.448,-.064,.072,.448]
	if is_part:
		positions=[-.405,.0,.405] if w>26. else [0.]
	var shell:=Color("63717a")
	if not photo_finish: shell=Color("747d80")
	for i in positions.size():
		var x:float=w*positions[i]
		var bw:=minf(4.23,w*.19)
		if photo_finish and i==1: bw*=.79
		var dpt:=1.16 if photo_finish else 1.02
		var chamfer:=.45
		f.box(x,bottom+log_h*.5,.24,bw,log_h,.50,shell.darkened(.08))
		f.panel(x,bottom+log_h*.5,dpt,bw-chamfer*2.,log_h,shell,29,color_band+2.,Vector2(1.,16.))
		for side in [-1.,1.]:
			var p1:=f.at(x+side*(bw*.5-chamfer),bottom,dpt)
			var p2:=f.at(x+side*bw*.5,bottom,.43)
			var normal:Vector3=(f.normal*chamfer + f.right*side*(dpt-.43)).normalized()
			b.kind=Vector2(29,color_band+2.)
			b.tint=shell.darkened(.05)
			if side>0.:
				b.quad(p2,p1,p1+Vector3.UP*log_h,p2+Vector3.UP*log_h,normal,Vector2.ZERO,Vector2(1.,16.))
			else:
				b.quad(p1,p2,p2+Vector3.UP*log_h,p1+Vector3.UP*log_h,normal,Vector2.ZERO,Vector2(1.,16.))
		f.box(x,roof-.09,.63,bw+.11,.28,dpt+.19,shell)
		if distant: continue
		for j in range(2,16):
			if (j+i*2)%4!=1: continue
			f.box(x+bw*.55,pitch*(j+.31),.20,.72,.43,.41,Color("b2b6b1"))

static func face(b,a:Vector3,d:Vector3,n:Vector3,ring:PackedVector2Array,base:float,h:float,tint:Color,model:int,distant:bool,finish_style:=8,surveyed_entry:=0,region=null):
	var w:=a.distance_to(d)
	if w<.12: return
	if model==317:
		p3_face(b,a,d,n,ring,base,h,tint,distant,finish_style)
		return
	if model==44:
		p44_face(b,a,d,n,ring,base,h,tint,distant,finish_style,surveyed_entry,region)
		return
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
