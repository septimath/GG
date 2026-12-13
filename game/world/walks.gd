extends RefCounted
## Curated street cameras. The camera belongs to the player, so V, G, B and
## the map work normally after entry. Longitudes and latitudes are WGS84.
const SPOTS = {
	"#sann-shops": ["Санникова, 17с2",37.599365,55.862886,282.,4.],
	"#sann-park": ["Санникова · две аллеи",37.598351,55.8619116,71.,4.],
	"#khach20": ["Хачатуряна, 20",37.603167,55.861738,82.,14.],
	"#khach-yard": ["Двор «Титаника»",37.596099,55.857151,336.,15.],
	"#dek-clock": ["Декабристов · часы",37.619625,55.859498,299.,4.],
	"#dek-play": ["Декабристов, 29",37.610842,55.862448,44.,4.],
	"#dek-door": ["Декабристов, 26",37.609078,55.861349,280.,2.],
	"#severny7": ["Северный бульвар, 7",37.6050631,55.8671295,337.,18.],
	"#otradnaya3": ["Отрадная, 3",37.604943,55.858956,82.,13.],
	"#olonetskaya": ["Олонецкая · остановка",37.620390,55.857624,359.,3.],
	"#dek-east": ["Декабристов · восток",37.625485,55.857654,89.,2.]
}

static func point(region, key) -> Vector2:
	var row: Array = SPOTS[key]
	return region.project(row[1],row[2])

static func face(game, key):
	var row: Array = SPOTS[key]
	game.yaw = deg_to_rad(-row[3])
	game.pitch = deg_to_rad(row[4])
	game.heading = game.yaw
	game.camera()
