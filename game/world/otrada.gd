extends RefCounted
const Models=preload("res://art/models.gd")
const Batch=preload("res://world/batch.gd")
# © OpenStreetMap contributors, ODbL. OpenMapTiles z14/9902/5113, waterway and
# transportation layers, projected to the local grid. No surface over the culverts.
const CHANNEL=[
	Vector2(-2164.5, 2087.5),Vector2(-2154.1, 2080.8),Vector2(-2137.7, 2067.7),
	Vector2(-2117.6, 2058.7),Vector2(-2081.4, 2034.2),Vector2(-2060.7, 2008.8),
	Vector2(-2048.6, 1999.1),Vector2(-2010.7, 1982.6),Vector2(-2003.7, 1971.2),
	Vector2(-2002.0, 1955.2),Vector2(-2023.8, 1919.3),Vector2(-2023.8, 1905.2),
	Vector2(-2015.4, 1895.9),Vector2(-1983.3, 1888.8),Vector2(-1975.9, 1886.1),
	Vector2(-1971.9, 1878.4),Vector2(-1973.2, 1864.0),Vector2(-1971.5, 1840.6),
	Vector2(-1961.2, 1827.8),Vector2(-1951.4, 1807.7),Vector2(-1948.4, 1782.3),
	Vector2(-1919.6, 1745.4),Vector2(-1919.6, 1718.3),Vector2(-1910.6, 1661.0),
	Vector2(-1903.2, 1654.3),
]
const BRIDGES=[[Vector2(-2049.9,2008.4),Vector2(-2066,1994.7)],[Vector2(-1967.5,1876.4),Vector2(-1976.9,1875.8)]]
const BANK=Color("70665a")
const STEEL=Color("374744")
const WOOD=Color("a1774f")

static func nearby(q):
	return q.x>=-2172 and q.x<=-1895 and q.y>=1646 and q.y<=2096

static func on_bridge(q,margin=0.):
	for span in BRIDGES:
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,span[0],span[1]))<pow(1.32+margin,2): return true
	return false

static func in_water(q,margin=0.):
	if not nearby(q): return false
	for i in range(1,CHANNEL.size()):
		if q.distance_squared_to(Geometry2D.get_closest_point_to_segment(q,CHANNEL[i-1],CHANNEL[i]))<pow(3.1+margin,2): return true
	return false

static func normal(i):
	var a=CHANNEL[maxi(0,i-1)].direction_to(CHANNEL[i])
	var c=CHANNEL[i].direction_to(CHANNEL[mini(CHANNEL.size()-1,i+1)])
	var tangent=(a+c).normalized()
	return Vector2(-tangent.y,tangent.x)/maxf(.8,tangent.dot(c if c!=Vector2.ZERO else a))

static func deck(d,b,span):
	var a=span[0]
	var z=span[1]
	var dir=a.direction_to(z)
	var side=Vector2(-dir.y,dir.x)
	var yaw=atan2(dir.x,dir.y)
	var n=ceili(a.distance_to(z)/.22)
	for i in n:
		var q=a.lerp(z,(i+.5)/n)
		b.box(d.region.point(q,.12),Vector3(2.94,.118,a.distance_to(z)/n-.007),WOOD.lightened(.025*(i%4)),yaw)
	for s in [-1,1]:
		var count=ceili(a.distance_to(z)/1.8)
		for j in range(count+1):
			var q=a.lerp(z,float(j)/count)+side*s*1.4
			b.box(d.region.point(q,.64),Vector3(.11,1.37,.11),STEEL,yaw)
			if not j: continue
			var prev=q-dir*a.distance_to(z)/count
			for h in [.45,.83,1.29]:
				b.box(d.region.point(q.lerp(prev,.5),h),Vector3(.117,.086,q.distance_to(prev)+.03),WOOD if h>1. else STEEL,yaw)
			Models.limb(b,d.region.point(q,.84),d.region.point(prev,.44),.027,.027,STEEL)
			Models.limb(b,d.region.point(prev,.84),d.region.point(q,.44),.027,.027,STEEL)

static func reeds(mat):
	var b=Batch.new()
	var rng=RandomNumberGenerator.new()
	rng.seed=152
	for i in 24:
		var a=TAU*i/24
		var out=Vector3(sin(a),0,cos(a))
		var side=Vector3(out.z,0,-out.x)*.034
		var root=out*rng.randf_range(.01,.24)
		var tip=root+out*rng.randf_range(.14,.34)+Vector3.UP*rng.randf_range(.42,1.04)
		b.tint=[Color("6c873f"),Color("939855"),Color("537244")][i%3]
		b.tri(root-side,root+side,tip)
		if i%7==0:
			b.box(root+Vector3.UP*.56,Vector3(.018,1.12,.018),Color("858150"))
			b.box(root+Vector3.UP*1.1,Vector3(.049,.22,.049),Color("72452d"))
	return b.mesh(mat)

static func populate(d,id,b,groups):
	if id.x < -9 or id.x > -8 or id.y<6 or id.y>8: return
	for span in BRIDGES:
		if d.owns(id,span[0]): deck(d,b,span)
	for i in range(1,CHANNEL.size()):
		var a=CHANNEL[i-1]
		var z=CHANNEL[i]
		if not d.owns(id,a.lerp(z,.5)): continue
		if not d.props.has("reed"): d.props.reed=reeds(d.mat)
		var n=ceili(a.distance_to(z)/2.6)
		var left=normal(i-1)
		var right=normal(i)
		for j in n:
			var u=float(j)/n
			var v=float(j+1)/n
			var p=a.lerp(z,u)
			var q=a.lerp(z,v)
			var x=left.lerp(right,u)
			var y=left.lerp(right,v)
			b.kind=Vector2(3,0)
			b.tint=Color.WHITE
			b.quad(d.region.point(p-x*3.15,.067),d.region.point(p+x*3.15,.067),d.region.point(q+y*3.15,.067),d.region.point(q-y*3.15,.067),Vector3.UP)
			for s in [-1,1]:
				var start=p+x*s*3.09
				var end=q+y*s*3.09
				if on_bridge(start,1.): continue
				b.kind=Vector2(4,0)
				b.tint=BANK
				b.quad(d.region.point(start,.077),d.region.point(end,.077),d.region.point(end+y*s*.51,.17),d.region.point(start+x*s*.51,.17),Vector3.UP)
				if (i+j+s)%4!=0:
					d.add(groups,"reed",d.region.point(start,.055),i*1.57+j)
					d.add(groups,"reed",d.region.point(start.lerp(end,.42),.055),i+j)

# Riparian planting, seeded against the buffered path, building and fixture geometry.
const GROVE=[
	Vector2(-1889.8,1717.0),Vector2(-2014.9,1946.3),Vector2(-2028.7,1981.4),Vector2(-1963.3,1879.7),
	Vector2(-1990.0,1823.3),Vector2(-1993.3,1965.3),Vector2(-2131.8,2025.8),Vector2(-2032.8,2012.7),
	Vector2(-2016.5,1967.5),Vector2(-1962.0,1894.8),Vector2(-2143.3,2040.6),Vector2(-1918.2,1785.1),
	Vector2(-1893.8,1650.0),Vector2(-1918.5,1648.0),Vector2(-2129.9,2045.7),Vector2(-1888.9,1672.7),
	Vector2(-1992.6,1929.2),Vector2(-1982.6,1992.1),Vector2(-1937.0,1825.4),Vector2(-2005.0,1998.4),
	Vector2(-2024.9,1976.7),Vector2(-1979.7,1796.6),Vector2(-1958.4,1789.9),Vector2(-1898.5,1721.8),
	Vector2(-1930.7,1778.6),Vector2(-1996.3,1978.7),Vector2(-2010.2,1967.8),Vector2(-2018.7,1888.8),
	Vector2(-2059.6,1977.1),Vector2(-2112.6,2031.8),Vector2(-1978.8,1906.0),Vector2(-1943.0,1750.7),
	Vector2(-1935.4,1673.8),Vector2(-1924.3,1781.3),Vector2(-1982.6,1850.2),Vector2(-1926.7,1716.3),
	Vector2(-1987.4,1972.3),Vector2(-1945.4,1764.3),Vector2(-2036.9,1929.2),Vector2(-2028.3,1925.4),
	Vector2(-1965.2,1809.8),Vector2(-1920.4,1779.1),Vector2(-1925.9,1736.2),Vector2(-2164.9,2061.5),
	Vector2(-2080.5,2050.0),Vector2(-2053.3,1995.3),Vector2(-1951.2,1863.2),Vector2(-1931.1,1829.0),
	Vector2(-2085.0,2080.4),Vector2(-2091.2,2029.3),Vector2(-2034.7,2023.5),Vector2(-1949.0,1822.1),
	Vector2(-1944.1,1736.3),Vector2(-1925.3,1742.0),Vector2(-1943.9,1725.3),Vector2(-1955.6,1848.1),
	Vector2(-2050.1,2034.6),Vector2(-2115.7,2048.1),Vector2(-1985.8,1915.6),Vector2(-1912.7,1748.2),
	Vector2(-2130.4,2049.9),Vector2(-1921.7,1697.2),Vector2(-1998.3,1862.1),Vector2(-1969.9,1797.0),
	Vector2(-1956.8,1842.0),Vector2(-2132.2,2096.1),Vector2(-1979.0,1830.8),Vector2(-1935.3,1801.8),
	Vector2(-1995.5,1948.8),Vector2(-2126.0,2053.4),Vector2(-1899.4,1703.1),Vector2(-1994.4,1916.1),
	Vector2(-1929.6,1848.4),Vector2(-2078.9,2055.8),Vector2(-1959.3,1798.4),Vector2(-2012.8,1972.5),
	Vector2(-1904.4,1759.6),Vector2(-1925.9,1788.0),Vector2(-1900.8,1743.8),Vector2(-1998.1,1841.7),
	Vector2(-1926.4,1819.1),Vector2(-2036.8,1946.1),Vector2(-1984.8,1808.1),Vector2(-1958.4,1749.4),
	Vector2(-1891.2,1654.0),Vector2(-1943.6,1704.0),Vector2(-1988.5,1930.3),Vector2(-2022.8,1936.7),
	Vector2(-2136.2,2034.9),Vector2(-2072.2,1977.3),Vector2(-2001.6,1914.7),Vector2(-1900.0,1764.4),
	Vector2(-1953.5,1753.3),Vector2(-1934.1,1683.4),Vector2(-2134.3,2057.8),Vector2(-2153.8,2063.3),
	Vector2(-2100.1,2082.1),Vector2(-2064.8,2052.6),Vector2(-1977.9,1780.5),Vector2(-1968.7,1890.0),
	Vector2(-2057.3,2041.5),Vector2(-2130.9,2071.9),Vector2(-1983.4,1920.7),Vector2(-2018.4,1961.2),
	Vector2(-1990.2,1940.1),Vector2(-2081.0,2021.6),Vector2(-1884.8,1694.2),Vector2(-2053.6,1966.9),
	Vector2(-1964.3,1773.8),Vector2(-2123.5,2072.7),Vector2(-2003.3,1919.0),Vector2(-2130.8,2084.7),
	Vector2(-1988.7,1993.6),Vector2(-1997.0,1941.1),Vector2(-2089.0,1985.5),Vector2(-2010.1,1962.3),
	Vector2(-2043.0,1990.1),Vector2(-1971.0,1750.4),Vector2(-2000.8,1927.1),Vector2(-1903.6,1723.6),
	Vector2(-1958.8,1757.7),Vector2(-2145.4,2063.6),Vector2(-2157.8,2069.4),Vector2(-2114.1,2096.2),
	Vector2(-2040.0,1967.8),Vector2(-2140.6,2059.8),Vector2(-2086.0,1993.8),Vector2(-2043.3,1980.3),
	Vector2(-1897.2,1715.5),Vector2(-1930.7,1738.2),Vector2(-2013.6,1887.5),Vector2(-2011.2,1999.6),
	Vector2(-2062.0,2029.5),Vector2(-2101.8,2069.3),Vector2(-1896.2,1740.3),Vector2(-2130.1,2055.8),
	Vector2(-2156.2,2048.0),Vector2(-1998.7,1868.0),Vector2(-2009.9,1952.7),Vector2(-1986.0,1842.3),
	Vector2(-2004.3,1885.3),Vector2(-2097.9,2015.8),Vector2(-1999.5,1828.7),Vector2(-2150.5,2044.5),
	Vector2(-2114.4,2079.1),Vector2(-1996.9,1922.5),Vector2(-1992.6,1867.4),Vector2(-1986.5,1813.8),
	Vector2(-1938.6,1791.5),Vector2(-2123.3,2049.1),Vector2(-1972.5,1897.3),Vector2(-2073.3,2048.7),
	Vector2(-1987.0,1925.2),Vector2(-2143.7,2081.3),Vector2(-2126.5,2083.9),Vector2(-2092.6,2060.3),
	Vector2(-1911.8,1709.7),Vector2(-2146.1,2110.7),Vector2(-2120.6,2032.5),Vector2(-1938.8,1847.8),
	Vector2(-2044.9,2016.4),Vector2(-1971.8,1788.9),Vector2(-1996.8,1973.7),Vector2(-1959.4,1891.0),
	Vector2(-2038.0,1958.4),Vector2(-2136.5,2077.5),Vector2(-1941.7,1864.5),Vector2(-2169.2,2106.3),
	Vector2(-2049.1,1906.5),Vector2(-1892.8,1677.3),Vector2(-1973.6,1778.5),Vector2(-2136.6,2096.3),
	Vector2(-1978.4,1896.0),Vector2(-2038.4,1978.5),Vector2(-2136.2,2049.3),Vector2(-1974.2,1800.7),
	Vector2(-2013.8,2019.4),Vector2(-2016.1,1956.9),Vector2(-2109.2,2059.8),Vector2(-1979.9,1854.5),
	Vector2(-2105.3,2019.5),Vector2(-1963.1,1843.0),Vector2(-2167.5,2095.0),Vector2(-1929.8,1769.5),
	Vector2(-2062.5,2036.9),Vector2(-2001.3,2002.5),Vector2(-2118.3,2068.0),Vector2(-2153.3,2072.3),
	Vector2(-2070.5,2008.1),Vector2(-1929.1,1729.1),Vector2(-2005.8,1865.5),Vector2(-2040.8,1905.8),
	Vector2(-2099.1,2021.0),Vector2(-1902.7,1731.0),Vector2(-2000.9,1835.9),Vector2(-2028.9,1964.0),
	Vector2(-2149.4,2067.5),Vector2(-1947.9,1743.9),Vector2(-2105.4,2028.0),Vector2(-1974.7,1806.2),
	Vector2(-1955.4,1913.9),Vector2(-1959.6,1882.9),Vector2(-2006.0,2007.3),Vector2(-1944.8,1730.0),
	Vector2(-1963.3,1815.1),Vector2(-1920.6,1667.5),Vector2(-2159.3,2061.1),Vector2(-1974.5,1914.9),
	Vector2(-2065.5,1983.6),Vector2(-1896.6,1674.9),Vector2(-1999.9,1932.7),Vector2(-2027.9,1930.8),
	Vector2(-1892.2,1734.4),Vector2(-1920.0,1660.0),
]

static func grove(d,id,rows):
	if id.x < -9 or id.x > -8 or id.y<6 or id.y>8: return
	for i in GROVE.size():
		var p=GROVE[i]
		if d.owns(id,p):
			rows.append([p.x,p.y,-(2.6 if i%5==0 else 8.+(i*17)%11)])
