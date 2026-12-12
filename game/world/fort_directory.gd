extends RefCounted
## Hand laid out in metres in the frame of FortDetail. Each run is
## [normal, facade coordinate, span start, span end, depth, tenants].
## Tenant fields are display name, department, fascia colour, frontage weight.
const GROUND=[
	["N",-11,-44,43,10.9,[
		["CALISTA by CHARUEL","wear","cdb595",9],["GERRY WEBER","wear","242629",8],
		["ADAMAS","gold","283348",4],["INCANTO","wear","abaa9b",7],
		["U.S. POLO ASSN.","wear","293652",7],["Marc & André","wear","48444d",5],
		["TEZENIS","wear","1f2025",9],["Intimissimi","wear","e9e2d5",6],
		["Parfum Du Soleil","beauty","463551",3],["Dreame","tech","dfd7cb",4],
		["Franco Vello","wear","5b4238",5],["SAMSUNG","tech","292930",10]]],
	["W",55,-11,-.1,29.9,[["Оптик Сити","gold","1f7478",1]]],
	["W",55,-65,-11,29.9,[
		["GreenCITY","service","468655",4],["ПОДРУЖКА","beauty","ce4775",9],
		["Milavitsa","wear","87333a",5],["ВРД","wear","644636",6],
		["HENDERSON","wear","223446",12],["Terranova","wear","303132",18]]],
	["E",42,-54,-23,10,[
		["Bulmer","wear","e1dbcc",8],["5КармаNов","wear","374763",11],
		["Darmi","wear","ffce51",6],["LABBRA","bags","c8887d",6]]],
	["S",-23,-34,32,11.7,[
		["Л’Окситан","beauty","e0a33d",4],["Calzedonia","wear","272832",5],
		["GLENFIELD","wear","2f4843",6],["Yves Rocher","beauty","487042",4],
		["b.78","wear","394754",5],["WoolStreet","wear","d9bd99",5],
		["Romanova","wear","82534c",5],["befree","wear","333333",17],["Rendez-Vous","bags","22232a",12]]],
	["W",-34,-54,-35,65.9,[["iStudio","tech","232631",5],["ZARINA","wear","d4bcb2",14]]],
	["N",-62,-34,42,7.7,[
		["Алёнка","grocery","9c3f31",6],["Табакон","service","624532",4],
		["Кантата","grocery","5a3d31",5],["MIMAR TRAVEL","service","007d86",4],
		["Раздевалка","wear","3b3f40",5],["GIPFEL","home","b53936",8],
		["Билайн","tech","ffc024",5],["МегаФон","tech","257e58",5],
		["Аптека 36,6","beauty","349580",10],["Авангард","service","224338",4],
		["МУЛЬТИ-МАСТЕР","service","bc3a33",5],["Кружева","beauty","ad7578",4],
		["Фотосфера","service","375cb2",4],["Т2","tech","191824",6],["Cofix","cafe","323032",4]]],
	["S",-71,-84.9,84.9,47.95,[
		["Мои документы","office","923f34",18],["GLORIA JEANS","wear","233752",24],["modi","toys","e2cc73",8],["Zolla","wear","263540",30],["Перекрёсток","grocery","20844d",65]]],
	["S",-43,-84.9,-45,18,[
		["COZY HOME","home","5a6171",13],["SeDelice","cafe","895345",9],
		["SOKOLOV","gold","253039",6],["МТС","tech","cb182c",5],["MIUZ Diamonds","gold","733043",7]]],
	["N",-32,-84.9,-45,31.9,[
		["ЛЭТУАЛЬ","beauty","202328",17],["LIMÉ","wear","edece2",16],["SUNLIGHT","gold","c92e38",7]]]
]
const UPPER=[
	["N",-11,-84.9,23,10.9,[
		["O’STIN","wear","2e3b51",26],["ЧИТАЙ-ГОРОД","books","2468a3",23],
		["Mag Jeans","wear","2c3748",8],["Мр. Сумкин","bags","492521",8],
		["RALF RINGER","bags","272627",10],["Storiz","books","6c5343",6],
		["Mimar СПА","beauty","79735a",17]]],
	["N",-11,23,44,10.9,[["Весёлая Затея","toys","ae4868",1]]],
	["N",-9,54,84.9,8.9,[["Yu Family park","play","24a9a7",1]]],
	["E",-45,-56,-23,39.9,[["М.Видео","tech","cd1b36",1]]],
	["S",-23,-35,29,32,[
		["Respect","bags","333333",10],["KOMFORT","bags","c22330",6],
		["Rieker","bags","9c3530",6],["Scanndi Finland","wear","225986",7],
		["Спортмастер","sport","2754aa",18],["ТВОЕ","wear","292a2a",10],
		["Лена Ленина","beauty","c79085",7]]],
	["S",-69,-84.9,84.9,49.9,[
		["МИРАЖ СИНЕМА","cinema","342742",122],["ROSTIC’S","food","bc2030",8],
		["БУРГЕР КИНГ","food","c15126",10],["Вкусно — и точка","food","21533b",14]]],
	["E",43,-55,-23,13.9,[
		["GAGAWA","food","38483e",10],["Tasty Thai","food","b62b43",5],
		["Burger Club","food","383637",6],["Вах Гоги","food","933f36",6],
		["Tai Tea","food","6e8374",5]]],
	["W",75,-61,-13,9.9,[
		["ТЕРЕМОК","food","b73327",6],["ТОКИО РАМЕН","food","2d3032",7],
		["Крошка Картошка","food","438345",6],["Ho Chu Pho","food","aa3934",6],
		["Лепим и варим","food","38383d",6],["Cinnabon","cafe","22405c",5],
		["Друзья","food","ad6a35",5],["CHICKO","food","c2454c",5]]]
]
# Freestanding counters. The last three are present in the catalogue only.
const ISLANDS=[
	[0,-40,-48,"ЭПЛ Якутские бриллианты","gold"],[0,-40,-15,"Подарки","toys"],
	[0,-10,-16,"Opera","gold"],[0,6,-17,"La Nature","gold"],[0,12,-17,"La’Venti","beauty"],
	[0,49,-29,"Yota","tech"],[0,49,-39,"NOBLE","gold"],[0,49,-46,"Galaxy","tech"],[0,-22,-66,"FRANCHESKA","beauty"],[0,25,-66,"Милти","grocery"],
	[1,51,-59,"Чебуречная история","food"],[1,51,-44,"PIMS","cafe"],
	[1,67,-25,"Кафе мороженое","cafe"],[1,69,-15,"Пицца 25","food"],
	[0,-4,-66,"Seasonal market","home"],[0,49,-54,"Travelata.ru","service"],[1,61,-15,"Мороженое","cafe"]
]
