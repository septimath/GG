"""Optional per-cell additions for Otradnoye. Keep the five original arrays unchanged."""
from collections import defaultdict
from pathlib import Path
import json
import math
import zlib

import numpy as np
import shapely as shp
from scipy.spatial import cKDTree

BASE = Path(__file__).resolve().parents[1]
# Pairs of avenues on the park side of Sannikova, a second belt outside the
# boulevard, and shade on the Otradnaya service drive. The area mask and all
# road/building checks apply to these lines too. Positions are estimates.
ROWS = [
    ((-1392, 1010), (-1279, 808), 8.6),
    ((-1385, 1014), (-1272, 812), 8.8),
    ((-1044, 394), (-901, 311), 8.1),
    ((-1049, 386), (-906, 303), 9.4),
    ((-1267, 1276), (-1150, 1200), 8.2),
    ((-784, 1310), (-526, 1455), 8.4),
    ((40, 1367), (58, 1642), 8.3),
    ((11, 1372), (27, 1661), 9.6),
]
# Continuous, clip-to-fit hedges. Do not turn a footpath into a hedge.
HEDGES = [
    ((-1399, 1054), (-1264, 813)),
    ((-1292, 1289), (-1198, 1229)),
    ((-938, 1221), (-897, 1245)),
    ((-938, 1221), (-928, 1202)),
    ((-802, 1300), (-689, 1363)),
    ((-775, 1344), (-697, 1387)),
    ((-1046, 378), (-929, 310)),
    ((-1544, 1371), (-1462, 1349)),
]
RESERVED = [
    (-1407, 734, 11), (-562, 834, 19), (-681, 961, 6), (-1500, 1441, 12),
    (-1505, 1351, 9), (-1277, 802, 9), (-43, 1144, 11),
    (-1315, 799, 10), (-1000, 732, 17), (167, 1828, 26),
]


def boundary(project):
    geo = json.loads((BASE / "game/world/otradnoye_boundary.json").read_bytes())
    rings = [[project(*pt) for pt in ring] for ring in geo["geometry"]["coordinates"]]
    return shp.Polygon(rings[0], rings[1:])


def in_view(bounds, key, margin=260):
    x, z = key[0] * 256, key[1] * 256
    a, b, c, d = bounds
    return x + 256 >= a - margin and z + 256 >= b - margin and x <= c + margin and z <= d + margin


def key_at(point):
    return (math.floor(point[0] / 256), math.floor(point[1] / 256))


def indices(geometry, distances):
    shapes = np.asarray(geometry)
    radii = np.asarray(distances)
    index = shp.STRtree(shapes)

    def conflicts(points):
        mask = np.zeros(len(points), bool)
        if not len(shapes):
            return mask
        i, j = index.query(points, predicate="dwithin", distance=radii.max())
        mask[i[shp.distance(points[i], shapes[j]) < radii[j]]] = True
        return mask
    return conflicts


def chain(a, b, step):
    return np.linspace(a, b, 1 + math.ceil(math.dist(a, b) / step))


def plant(layer, cells, area, avoid):
    roads = np.asarray([r for c in cells.values() for r in c[1]])
    lines = shp.linestrings(roads[:, :4].reshape(-1, 2, 2))
    widths = roads[:, 4]
    # Both pavement and the slightly wider divided road at Khachaturyana.
    clearance = widths * .5 + np.where(widths >= 6, 1.65, 0) + np.where(widths == 9, 1.87, 1.48)
    highway = indices(lines, clearance)
    buildings = [shp.Polygon(np.array(r[4]).reshape(-1, 2)[:r[3][0]])
                 for c in cells.values() for r in c[0]]
    # Include water, the courtyards of closed rings and access to ground floors.
    structures = indices(buildings, np.full(len(buildings), 4.15))
    zones = {"subway_entrance": 10, "bus_stop": 6.1, "playground": 12.5,
             "soccer": 21, "basketball": 15, "skateboard": 13}
    fixtures = [(shp.Point(x, z), zones.get(k, 7)) for cell in cells.values()
                for x, z, k, *_ in cell[4]]
    fixtures.extend((shp.Point(x, z), r) for x, z, r in RESERVED)
    fixtures.extend(avoid)
    furniture = indices(*zip(*fixtures))
    existing = cKDTree([row[:2] for c in cells.values() for row in c[2] if abs(row[2]) >= 3])
    shp.prepare(area)

    def viable(pts):
        pos = shp.points(pts)
        return shp.contains(area, pos) & ~highway(pos) & ~structures(pos) & ~furniture(pos)

    rng = np.random.default_rng(445282)
    # Jittered strata give repeatable spacing across cell boundaries. Test against
    # the complete local road network, including paths from adjoining cells.
    lo, hi = np.array(area.bounds).reshape(2, 2)
    stride = 17.6
    xs, zs = np.mgrid[lo[0]:hi[0]:stride, lo[1]:hi[1]:stride]
    pts = np.stack((xs.ravel(), zs.ravel()), axis=1)
    pts += rng.uniform(-.36 * stride, .36 * stride, pts.shape)
    alley = np.concatenate([chain(*row) for row in ROWS])
    alley += rng.uniform(-.62, .62, alley.shape)
    alley = alley[viable(alley)]
    pts = pts[cKDTree(alley).query(pts)[0] > 5.7]
    pts = np.round(np.vstack([alley, pts]), 1)
    pts = pts[viable(pts) & (existing.query(pts)[0] > 4.9)]
    # h < 3 always means an understory clump, never a full-height trunk.
    heights = rng.uniform(6.3, 15.8, len(pts))
    low = rng.random(len(pts)) < .22
    heights[low] = rng.uniform(.85, 2.1, low.sum())
    for pt, h in zip(pts.tolist(), heights):
        layer[key_at(pt)]["plants"].append([*pt, round(h, 1)])
    count = 0
    for a, b in HEDGES:
        # Test the entire run in 0.5 m steps before merging adjacent segments.
        samples = chain(a, b, .5)
        valid = viable(samples)
        ends = np.flatnonzero(np.diff(np.r_[False, valid, False])).reshape(-1, 2)
        for start, stop in ends:
            if stop - start < 9:
                continue
            line = chain(samples[start], samples[stop - 1], 3.0)
            for p, q in zip(line, line[1:]):
                layer[key_at((p + q) * .5)]["hedges"].append(np.round([*p, *q], 2).tolist())
                count += 1
    print("Otradnoye candidates:", len(pts) - low.sum(), "trees,", low.sum(),
          "shrubs,", count, "hedge sections")


def bake(out, chunks, project):
    from sign_font import bake as lettering
    lettering(out)
    area = boundary(project)
    cells = {k: c for k, c in chunks.items() if in_view(area.bounds, k)}
    layer = defaultdict(lambda: defaultdict(list))
    from streets_osm import bake as match_streets
    avoid = match_streets(layer, cells, area, project, indices)
    plant(layer, cells, area, avoid)
    bake_occlusion(out, cells, layer)
    index = {}
    with (out / "district.bin").open("wb") as fp:
        for (x, y), record in sorted(layer.items()):
            raw = json.dumps(record, separators=(",", ":"), ensure_ascii=False).encode()
            data = zlib.compress(raw)
            index[f"{x},{y}"] = [fp.tell(), len(data), len(raw)]
            fp.write(data)
    return index

def bake_occlusion(out, cells, layer):
    """Coarse ambient occlusion only. Actual sunlight still uses shadow maps."""
    from PIL import Image, ImageDraw
    from scipy.ndimage import gaussian_filter
    foliage = Image.new("L", (2048, 2048))
    walls = Image.new("L", foliage.size)
    shade = ImageDraw.Draw(foliage)
    shell = ImageDraw.Draw(walls)

    def uv(x, z):
        return ((x + 3136) / 2, (z + 1216) / 2)

    for k, data in cells.items():
        for x, z, h in data[2] + layer.get(k, {}).get("plants", []):
            u, v = uv(x, z)
            r = .14 * abs(h)
            shade.ellipse((u-r, v-r, u+r, v+r), fill=197 if abs(h)>3 else 105)
        for h, base, _, sizes, flat, _ in data[0]:
            if h <= 0 or base > 0:
                continue
            shell.polygon([uv(*pt) for pt in zip(flat[:2*sizes[0]:2], flat[1:2*sizes[0]:2])], fill=250)
    leaves = np.asarray(foliage, dtype=np.float32)
    shadow = .78 * gaussian_filter(leaves, .78) + .22 * gaussian_filter(leaves, 3.4)
    edge = gaussian_filter(np.asarray(walls, dtype=np.float32), 1.5)
    proximity = np.clip(np.maximum(shadow, edge * 1.8), 0, 255)
    Image.fromarray(proximity.astype("uint8")).save(out / "shade.bin", format="JPEG", quality=84)
