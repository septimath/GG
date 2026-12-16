extends RefCounted
## The one-storey independent street row northwest face, verified 2025.
const F=preload("res://world/street_frame.gd")
const CELL=Vector2i(-4,2)
const KEY="-865.2,740.9"
const RING=[-865.2,740.9,-867.5,736.6,-918.1,763.0,-894.7,777.8,-892.0,773.1,-907.4,763.7]
const WHITE=Color("a4a8a8")
const FASCIA=Color("4b3e37")
const FRAME=Color("333a3c")
const GLASS=Color("4c646a")
const PAPER=Color("d6d4c3")
const GOLD=Color("c6b679")
const PRESS=Color("963b28")
const COLOR_FLORAL=Color("bd7e86")
const PLINTH=Color("585653")

static func matches(poly)->bool:
	if poly[0]!=4. or poly[1]!=0 or poly[3].size()!=1 or poly[3][0]!=6 or poly[4].size()!=RING.size():return false
	for j in RING.size():
		if not is_equal_approx(poly[4][j],RING[j]):return false
	return true

static func face(b,p:Vector2,q:Vector2,base:float,bottom:float,h:float,letters,distant:bool,tint:Color):
	var n:=Vector2(p.y-q.y,q.x-p.x).normalized()
	var m:=(p+q)*.5
	var f=F.new(b,Vector3(m.x,base,m.y),atan2(n.x,n.y),letters)
	var w:=p.distance_to(q)
	var low:=bottom-base
	f.panel(0.,(h+low)*.5,0.,w,h-low,tint)
	f.panel(0.,(.26+low)*.5,.037,w,.26-low,PLINTH)
	f.box(0.,3.50,.202,w+.08,.872,.464,FASCIA)
	f.box(0.,3.945,.137,w+.07,.088,.318,FASCIA.lightened(.09))
	f.panel(0.,3.047,.294,w,.099,FASCIA.darkened(.32))
	if not distant:
		for j in 5:
			f.panel(0.,.42+float(j)*.147,.040,w-.04,.012,tint.darkened(.24))
		for j in 3:
			f.panel(0.,3.23+float(j)*.194,.442,w-.08,.023,FASCIA.darkened(.24))
	for i in [0,1,2,3,4,5]:
		var x:=(float(i)-2.5)*w/6.
		var span:=w/6.
		match i:
			0:
				storefront(f,x+.61,span-3.48,3,WHITE,distant)
				door(f,x-span*.37,true)
			1:
				storefront(f,x-.73,span-3.29,4,FRAME,distant)
				door(f,x+span*.37,false)
			2:
				f.box(x-span*.29,3.32,.358,span*.36,1.17,.53,FASCIA.darkened(.07))
				door(f,x-span*.29,true)
				storefront(f,x+span*.185,span*.59,3,FRAME,distant)
				f.box(x+span*.185,3.52,.469,span*.57,.72,.107,PRESS)
				f.word(x+span*.185,3.54,.543,"ПРЕССА",.63,span*.51,PAPER)
			3:
				f.panel(x,1.65,.053,span-.62,2.84,FASCIA.darkened(.50))
				storefront(f,x-.43,span*.57,3,FRAME,distant)
				f.word(x,3.53,.465,"ПИЦЦА & ГИРОС",.526,span*.96,GOLD)
				if not distant:f.word(x-.25,2.94,.412,"ДОНЕР 24",.269,span*.45,PAPER)
				if not distant:
					for j in 5:
						f.box(x+span*.375+float(j)*.119,1.641,.174,.067,2.69,.154,GOLD.darkened(.17))
			4:
				door(f,x-span*.36,false)
				storefront(f,x+span*.104,span*.54,2,WHITE,distant)
				f.word(x-span*.13,3.52,.465,"РЕМОНТ",.534,span*.50,PAPER)
				if not distant:f.word(x+span*.304,3.52,.465,"ДОМ БЫТА",.289,span*.35,PAPER)
			5:
				door(f,x-span*.30,true)
				storefront(f,x+span*.12,span*.42,3,WHITE,distant)
				f.word(x+span*.181,3.52,.465,"ЦВЕТЫ",.46,span*.54,COLOR_FLORAL)

static func storefront(f,x:float,w:float,n:int,trim:Color,distant:bool):
	f.panel(x,1.799,.061,w,2.241,trim)
	f.panel(x,1.796,.077,w-.274,1.974,GLASS,6)
	f.panel(x,2.435,.088,w-.19,.079,trim)
	f.box(x,.66,.12,w+.07,.071,.237,trim.darkened(.10))
	for j in range(1,n):
		var u:=x+(float(j)/n-.5)*w
		f.panel(u,1.80,.092,.112,1.998,trim)
		if not distant:
			f.panel(u-w/float(n)*.5,1.38,.083,w/float(n)*.79,.046,GLASS.lightened(.30))

static func door(f,x:float,white:bool):
	var paint:=WHITE if white else FRAME
	f.panel(x,1.37,.063,1.47,2.562,paint)
	f.panel(x,1.35,.086,1.265,2.46,FRAME.darkened(.18))
	if white:
		f.panel(x,1.612,.092,1.116,1.502,GLASS.darkened(.137),6)
	f.panel(x+.43,1.415,.102,.052,.26,WHITE)
