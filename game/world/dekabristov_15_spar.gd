extends RefCounted
## Southeast elevation of the older shopping block, separate from 15А and 15Б.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-5,1)
const KEY="-1081.0,508.7"
const EDGE=7
const RING=[-1081.,508.7,-1079.3,509.7,-1080.3,511.8,-1073.9,515.4,-1072.9,513.8,-1068.9,515.8,-1070.3,517.4,-1023.3,544.3,-993.9,493.3,-1040.8,466.2,-1054.5,488.3,-1066.2,482.3,-1071.6,492.0,-1074.9,490.0,-1082.7,504.4,-1079.3,506.1]
const SILVER=Color("d7d5cf")
const CONCRETE=Color("a6a09a")
const SEAM=Color("a8a8a0")
const GLASS=Color("6b7776")
const POST=Color("686760")
const RED=Color("b83237")
const GREEN=Color("26724e")
const BLUE=Color("597499")
const WHITE=Color("e5e4d7")

static func matches(p)->bool:
	if p[0]!=5. or p[1]!=0 or p[3].size()!=1 or p[3][0]!=16 or p[4].size()!=RING.size():return false
	for i in RING.size():
		if not is_equal_approx(p[4][i],RING[i]):return false
	return true

static func facade(b,p:Vector2,q:Vector2,bottom:float,base:float,h:float,tint:Color,distant:bool,letters=null):
	var m:=(p+q)*.5
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
	var w:=p.distance_to(q)
	var body:=SILVER.lerp(tint,.16)
	# Through to the original footing, so changing the shop front cannot open a terrain gap.
	f.panel(0.,(bottom-base+h)*.5,0.,w,base-bottom+h,body)
	f.panel(0.,.21,.035,w,.50,CONCRETE.darkened(.19))
	var portal_w:=w*.239
	var portal_x:=(w-portal_w)*.5-.47
	var shop_end:=portal_x-portal_w*.5
	var shop_left:=-w*.5+.43
	var shop_w:=shop_end-shop_left
	f.box((shop_end+shop_left)*.5,2.76,.10,shop_w,.31,.35,RED)
	f.panel(0.,4.097,.027,w-.28,1.77,body)
	f.box(0.,h-.069,.049,w,.138,.14,body.lightened(.12))
	for i in range(1,14):
		if distant and (i%2)==1:continue
		f.panel((float(i)/14.-.5)*w,4.085,.047,.026,1.77,SEAM)
	f.panel(0.,4.10,.048,w,.026,SEAM)
	var bays:=7
	var bw:=shop_w/bays
	for j in bays:
		var x:=shop_left+bw*(j+.5)
		f.panel(x,1.46,.054,bw-.36,2.30,GLASS.darkened(float(j%3)*.07),6)
		f.box(x-bw*.50,1.456,.052,.40,2.61,.142,CONCRETE)
		f.panel(x,.34,.085,bw-.44,.102,POST)
		if distant:continue
		for sub in [-.18,.18]:
			f.panel(x+bw*sub,1.48,.082,.064,2.26,POST)
		if j==0:
			f.panel(x,1.25,.093,bw*.40,1.99,GLASS.darkened(.19),6)
			f.panel(x,1.24,.116,.101,2.00,CONCRETE)
			f.panel(x-bw*.20,1.25,.115,.089,2.00,CONCRETE)
			f.panel(x+bw*.20,1.25,.115,.089,2.00,CONCRETE)
			f.panel(x,2.28,.117,bw*.42,.079,CONCRETE)
		else:
			var glass:=GLASS.lightened(float(j%3)*.056)
			f.panel(x,2.31,.059,bw-.48,.52,glass,6)
	# The east entrance is a broad red surround, not a red wash across the rest of the building.
	f.panel(portal_x,2.0,.063,portal_w,4.0,POST)
	f.panel(portal_x,1.47,.085,portal_w-.93,2.73,GLASS.lightened(.065),6)
	for side in [-1.,1.]:
		f.box(portal_x+side*(portal_w*.5-.38),2.12,.16,.76,4.24,.31,RED)
	f.box(portal_x,4.13,.21,portal_w,.50,.38,RED)
	f.box(portal_x,3.44,.40,portal_w-.51,.77,.80,WHITE)
	f.box(portal_x,3.038,.426,portal_w-.40,.097,.83,CONCRETE)
	f.box(portal_x,1.44,.161,.41,2.91,.19,CONCRETE)
	for j in range(1,8):
		if j==4 or (distant and j%2==1):continue
		f.panel(portal_x+float(j-4)*portal_w*.107,1.47,.102,.070,2.74,POST)
	if not distant:
		f.panel(portal_x,2.44,.104,portal_w-.84,.074,POST)
		f.plate(portal_x+portal_w*.39,3.48,.824,"15")
	f.word(-w*.17,4.194,.064,"EUROSPAR",.97,w*.367,RED)
	var icon:=w*.035
	f.disc(icon,4.19,.069,.63,GREEN,20 if not distant else 12)
	f.disc(icon,4.19,.071,.47,WHITE,20 if not distant else 12)
	tree(f,icon)
	f.word(w*.167,4.17,.064,"СУПЕРМАРКЕТ",.60,w*.235,GREEN)
	f.box(portal_x,5.04,-.144,portal_w-.40,.090,.091,POST)
	f.word(portal_x-portal_w*.095,5.48,-.088,"ДЕТСКИЙ МИР",.67,portal_w*.64,BLUE)
	for j in 3:
		var x:=portal_x+portal_w*(.277+float(j)*.081)
		var c:Color=[Color("b66e75"),Color("c4a762"),Color("6ca4ae")][j]
		f.bar(x-.24,5.35,x+.23,5.56,-.089,.31,c)

static func tree(f,x:float):
	f.bar(x-.30,4.066,x+.30,4.066,.079,.12,GREEN)
	f.bar(x-.24,4.11,x,4.52,.079,.115,GREEN)
	f.bar(x+.24,4.11,x,4.52,.079,.115,GREEN)
	f.bar(x,3.89,x,4.43,.080,.097,GREEN)
