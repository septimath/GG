extends RefCounted

const CENTER = Vector2(37.62, 55.87)
const HALF = Vector2(8192, 10752)
const FLIGHT_CEILING_AGL=2000.
const FALLBACK_Y=154.
const DEM_BLEND=1792.
var rings = []
var cells: Dictionary
var scale_m: float
var stream: FileAccess
var layer_stream: FileAccess
var layers: Dictionary
var atlas: Texture2D

func read():
	var root = JSON.parse_string(FileAccess.get_file_as_string("res://data/index.json"))
	if not root: return false
	cells = root.cells
	layers = root.get("district", {})
	if not layers.is_empty():
		layer_stream = FileAccess.open("res://data/district.bin", FileAccess.READ)
		if not layer_stream: return false
	scale_m = root.scale
	for part in root.rings:
		var polygon = []
		for outline in part:
			var ring = PackedVector2Array()
			for p in outline:
				ring.append(Vector2(p[0], p[1]))
			polygon.append(ring)
		rings.append(polygon)
	stream = FileAccess.open("res://data/city.bin", FileAccess.READ)
	var buf = FileAccess.get_file_as_bytes("res://data/dem.bin")
	if not stream or buf.size() != 1025*1345*2: return false
	# Retain a compact, read-only grid. Decode signed centimeters in altitude().
	raw = buf
	atlas = texture("atlas")
	return atlas != null

var raw: PackedByteArray

func texture(name):
	var path = "res://data/"+name+".bin"
	if not FileAccess.file_exists(path): return null
	var img = Image.new()
	if img.load_jpg_from_buffer(FileAccess.get_file_as_bytes(path)) != OK: return null
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

func project(lon, lat):
	return Vector2((lon-CENTER.x)/360, (asinh(tan(deg_to_rad(CENTER.y)))-asinh(tan(deg_to_rad(lat))))/TAU)*scale_m

func geo(p):
	return Vector2(CENTER.x+360*p.x/scale_m,rad_to_deg(atan(sinh(asinh(tan(deg_to_rad(CENTER.y)))-TAU*p.y/scale_m))))

func contains(p):
	for polygon in rings:
		if not Geometry2D.is_point_in_polygon(p,polygon[0]): continue
		for j in range(1,polygon.size()):
			if Geometry2D.is_point_in_polygon(p,polygon[j]): return false
		return true
	return false

func cell(id):
	var key = "%d,%d"%[id.x,id.y]
	if not cells.has(key): return [[],[],[],[]]
	var r = cells[key]
	stream.seek(int(r[0]))
	var block = stream.get_buffer(int(r[1])).decompress(int(r[2]), FileAccess.COMPRESSION_DEFLATE)
	return JSON.parse_string(block.get_string_from_utf8())

# Optional companion stream. Old five-array cells and projects remain readable.
func district_data(id: Vector2i) -> Dictionary:
	if not layer_stream: return {}
	var r=layers.get("%d,%d"%[id.x,id.y])
	if r==null: return {}
	layer_stream.seek(int(r[0]))
	var block=layer_stream.get_buffer(int(r[1])).decompress(int(r[2]), FileAccess.COMPRESSION_DEFLATE)
	var parsed=JSON.parse_string(block.get_string_from_utf8())
	return parsed if parsed is Dictionary else {"failed":true}

# Same diagonal and interpolant as the terrain triangles.
func altitude(p: Vector2) -> float:
	var outside=(p.abs()-HALF).max(Vector2.ZERO).length()
	if outside>=DEM_BLEND: return FALLBACK_Y
	var q = ((p+HALF)/16).clamp(Vector2.ZERO,Vector2(1023.999,1343.999))
	var i = (int(q.y)*1025+int(q.x))*2
	var x = q.x-floorf(q.x)
	var y = q.y-floorf(q.y)
	var a = raw.decode_s16(i)
	var d = raw.decode_s16(i+2052)
	var y_dem=(a*(1-x)+raw.decode_s16(i+2)*(x-y)+d*y)*.01 if x>y else (a*(1-y)+raw.decode_s16(i+2050)*(y-x)+d*x)*.01
	if outside==0.: return y_dem
	return lerpf(y_dem,FALLBACK_Y,smoothstep(0.,DEM_BLEND,outside))

func point(p: Vector2,h: float=0.0) -> Vector3:
	return Vector3(p.x,altitude(p)+h,p.y)

# Nearest point of the tile rectangle to the DEM bounds. Never approximate
# a mixed tile: the full raster/interpolant still governs the transition.
func terrain_flat(low:Vector2,high:Vector2)->bool:
	var nearest=Vector2.ZERO.clamp(low,high)
	return (nearest.abs()-HALF).max(Vector2.ZERO).length_squared()>=DEM_BLEND*DEM_BLEND
