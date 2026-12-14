extends RefCounted
## Address overrides for near-only authored models. Common buildings read the
## same source material in both tiers; verify the remaining cases against
## the actual near wall records in scripts/verify_otradnoye_palette.gd.
const COLORS={
	"-1091.0,2161.2":"c49c84",
	"-1115.8,2137.8":"e9b04d",
	"-1172.4,320.1":"e1cea3",
	"-1301.1,776.1":"509055",
	"-1317.2,767.1":"dedfda",
	"-1346.3,797.6":"509055",
	"-147.9,818.3":"bbcdce",
	"-1552.1,-160.0":"f4a460",
	"-1578.5,1473.7":"c2c9ca",
	"-1725.3,766.1":"cbba88",
	"-1819.8,764.7":"d3d3ce",
	"-1835.2,791.5":"d3d3ce",
	"-1977.2,2223.9":"a4a7a7",
	"-1992.0,1686.8":"da9c90",
	"-1992.7,1655.3":"da9c90",
	"-2011.1,1656.6":"da9c90",
	"-2607.1,2149.2":"b66b65",
	"-417.6,589.8":"cbc7c0",
	"-669.2,1060.2":"e4cc88",
	"-669.5,126.1":"e5e3dc",
	"-680.9,1080.0":"e4cc88",
	"-700.0,1047.2":"e4cc88",
	"-733.5,1050.5":"e4cc88",
	"-758.7,1751.1":"c7cbd1",
	"-910.8,362.3":"d9dfe2",
	"-926.5,805.6":"824526",
	"-974.1,757.3":"e1d3b9",
	"-987.2,781.1":"e1d3b9",
}
const PAINT_KEYS={"-974.1,757.3":"vvs-15b","-987.2,781.1":"vvs-15b"}

static func wall(key:String, fallback:Color, edits:Dictionary)->Color:
	if not COLORS.has(key): return fallback
	return Color(edits.get(PAINT_KEYS.get(key,key),COLORS[key]))
