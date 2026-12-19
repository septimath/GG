"""Match public OSM building, entrance and roadside features to the rendered tiles.

Use the same PBF as Planetiler by default. Only the sidecar depends on these
tags. Keep the five geometry arrays and the keys used by the paint tool intact.
"""
from collections import Counter, defaultdict
from pathlib import Path
import hashlib
import json
import math
import os
import zlib

import numpy as np
import shapely as shp

ROOT = Path(__file__).resolve().parents[1]
BUILD = ROOT / "build"
CACHE_VERSION = 3
PBF = Path(os.environ.get("EW_LOCAL_OSM", BUILD / "Moscow.osm.pbf"))
FIELDS = {"building", "building:part", "building:material", "building:colour",
          "building:levels", "addr:housenumber", "addr:street", "roof:shape", "roof:colour"}


def within(location):
    return (location.valid() and 37.554 < location.lon < 37.650
            and 55.839 < location.lat < 55.889)


def read_osm(project, pbf=PBF):
    if not pbf.is_file():
        print("No PBF. Compiling the district without additional OSM street tags.")
        return {}
    stat = pbf.stat()
    key = f"{CACHE_VERSION}|{pbf.name}|{stat.st_size}|{stat.st_mtime_ns}|{project(37.60,55.865)}"
    cache = BUILD / ("streets-" + hashlib.sha256(key.encode()).hexdigest()[:16] + ".zlib")
    if cache.exists():
        return json.loads(zlib.decompress(cache.read_bytes()))
    import osmium
    data = defaultdict(list)
    keys = ("building", "building:part", "entrance", "highway", "barrier", "leisure",
            "amenity", "landuse", "parking", "crossing", "natural", "waterway")
    source = (osmium.FileProcessor(pbf, osmium.osm.NODE | osmium.osm.WAY)
              .with_locations("flex_mem").with_filter(osmium.filter.KeyFilter(*keys)))
    print("Extracting street details from", pbf.name, flush=True)
    for obj in source:
        if obj.is_node():
            if not within(obj.location):
                continue
            p = project(obj.lon, obj.lat)
            t = obj.tags
            if t.get("entrance") in ("yes", "main", "staircase", "home", "shop", "secondary"):
                # Only public entrance numbers, never apartment ranges or occupants.
                ref = t.get("ref", "")
                data["entries"].append([*p, ref if ref.isdecimal() and len(ref) < 3 else ""])
            highway = t.get("highway")
            if highway in ("traffic_signals", "crossing"):
                signals = highway == "traffic_signals" or t.get("crossing") == "traffic_signals"
                cross = highway == "crossing" or "crossing" in t
                data["crossings"].append([*p, int(signals), int(cross)])
            if t.get("barrier") in ("gate", "lift_gate", "swing_gate", "entrance", "block", "bollard"):
                data["gaps"].append(p)
            continue
        if len(obj.nodes) < 2 or not within(obj.nodes[0].location):
            continue
        t = obj.tags
        kind = ""
        if "building" in t or "building:part" in t:
            kind = "building"
        elif t.get("barrier") in ("fence", "wall", "retaining_wall", "hedge"):
            kind = "fence"
        elif (t.get("leisure") in ("playground", "sports_centre", "pitch", "track", "fitness_station",
                                  "stadium", "ice_rink", "dog_park", "swimming_pool")
              or t.get("amenity") in ("parking", "parking_space", "fuel", "marketplace")
              or t.get("landuse") in ("garages", "railway", "construction")
              or t.get("natural") == "water" or t.get("waterway") == "riverbank"
              or t.get("highway") in ("pedestrian", "platform") and t.get("area") == "yes"):
            kind = "clear"
        elif t.get("highway") in ("primary", "secondary", "tertiary", "trunk", "residential",
                                  "unclassified", "primary_link", "secondary_link", "tertiary_link"):
            kind = "street"
        if not kind or not all(n.location.valid() for n in obj.nodes):
            continue
        points = [project(n.lon, n.lat) for n in obj.nodes]
        if kind == "building":
            if len(points) > 3 and points[0] == points[-1]:
                data["buildings"].append([obj.id, points, {k: v for k, v in t if k in FIELDS}])
        elif kind == "fence":
            data["fences"].append([t["barrier"], t.get("fence_type", ""), points])
        elif kind == "street":
            oneway = {"yes": 1, "1": 1, "-1": -1}.get(t.get("oneway"), 0)
            data["streets"].append([t.get("name", ""), oneway, points])
        elif len(points) >= 4 and points[0] == points[-1]:
            data["clear"].append([t.get("amenity", ""), points])
    print("Local OSM features", {k: len(v) for k, v in data.items()})
    BUILD.mkdir(exist_ok=True)
    cache.write_bytes(zlib.compress(json.dumps(data, ensure_ascii=False, separators=(",", ":")).encode()))
    return data


def valid_polygon(points):
    poly = shp.Polygon(points)
    return poly if poly.is_valid else poly.buffer(0)


def identity(flat):
    return "%.1f,%.1f" % (flat[0] or 0, flat[1] or 0)


def match_buildings(layer, cells, source, avoid):
    """Allow small tile fragments but reject neighbours just touching a ring."""
    shapes = []
    info = []
    for ref, points, tags in source["buildings"]:
        poly = valid_polygon(points)
        if poly.area < 3:
            continue
        shapes.append(poly)
        info.append((ref, tags))
    index = shp.STRtree(shapes)
    doors = source.get("entries", [])
    points = [shp.Point(x, z) for x, z, _ in doors]
    near = shp.STRtree(points)
    avoid.extend((pt, 5.1) for pt in points)
    stats = Counter()
    given = set()
    for cell, data in sorted(cells.items()):
        for h, base, _, sizes, flat, _ in data[0]:
            if h < 1 or base > 0:
                continue
            geom = np.array(flat[:2*sizes[0]]).reshape(-1, 2)
            part = valid_polygon(geom)
            if part.area < 3:
                continue
            best = None
            score = -1
            neighbours = []
            for idx in index.query(part):
                if not info[idx][1]:
                    continue
                area = shapes[idx].area
                overlap = part.intersection(shapes[idx]).area
                fraction = overlap / part.area
                if fraction > .055 and overlap / area > .86 and info[idx][1].get("addr:housenumber"):
                    neighbours.append(idx)
                if fraction < .68:
                    continue
                fit = fraction + .27 * overlap / area
                if fit > score:
                    best = idx
                    score = fit
            # Touching OSM houses with identical heights are sometimes merged by
            # the vector tiler. Preserve the visual identity of each outside wall.
            shared = []
            if len(neighbours) > 1 and shp.union_all([shapes[j] for j in neighbours]).intersection(part).area > .91 * part.area:
                shared = sorted(neighbours, key=lambda j: (-shapes[j].area, info[j][0]))
                best = shared[0]
            if best is None:
                continue
            ref, t = info[best]
            record = {"osm": ref, "kind": t.get("building", t.get("building:part", ""))}
            for tag, name in [("addr:housenumber", "number"), ("addr:street", "street"),
                              ("building:material", "material"), ("building:colour", "colour"),
                              ("roof:shape", "roof"), ("roof:colour", "roof_color")]:
                if t.get(tag):
                    record[name] = t[tag]
                    stats[name] += 1
            if shared:
                extra = []
                for j in shared[1:]:
                    other, tags = info[j]
                    edges = []
                    for edge, end in enumerate(geom):
                        line = shp.LineString([geom[edge-1], end])
                        mid = line.interpolate(.5, normalized=True)
                        if shapes[j].boundary.distance(mid) < 1.5:
                            edges.append(edge)
                    if edges:
                        extra.append({"osm": other, "number": tags["addr:housenumber"],
                                      "street": tags.get("addr:street", ""), "edges": edges})
                if extra:
                    record["others"] = extra
                    stats["shared"] += 1
            number = t.get("building:levels", "")
            if number.isdecimal() and 0 < int(number) < 100:
                record["floors"] = int(number)
                stats["floors"] += 1
            # Project each tagged entrance onto the closest real exterior wall.
            # The extra boundary check rejects internal lines caused by MVT cuts.
            for k in sorted(near.query(part.boundary, predicate="dwithin", distance=1.55)):
                if k in given or all(shapes[j].boundary.distance(points[k]) > 1.15 for j in shared or [best]):
                    continue
                edge = None
                for i, q in enumerate(geom):
                    p = geom[i-1]
                    line = shp.LineString([p, q])
                    if line.length < 1.25 or line.distance(points[k]) > 1.55:
                        continue
                    inset = line.project(points[k])
                    if min(inset, line.length - inset) < .38 and line.length >= 2.1:
                        continue
                    mid = line.interpolate(.5, normalized=True)
                    if all(shapes[j].boundary.distance(mid) > 1.55 for j in shared or [best]):
                        continue
                    rank = (line.distance(points[k]), i, inset)
                    if edge is None or rank < edge:
                        edge = rank
                if edge:
                    _, i, along = edge
                    record.setdefault("doors", []).append([i, round(along, 2), doors[k][2]])
                    stats["doors"] += 1
                    given.add(k)
            # A shared start vertex is possible for adjoining parts. Store
            # length and second point to disambiguate without changing paint IDs.
            key = identity(flat)
            record["next"] = flat[2:4]
            layer[cell].setdefault("fronts", {}).setdefault(key, []).append(record)
            stats["pieces"] += 1
    print("Matched building pieces (buffer included)", dict(stats))

def key_at(point):
    return (math.floor(point[0] / 256), math.floor(point[1] / 256))


def streets(layer, cells, source, area, avoid):
    """Orient crossing signs and queue lines along the rendered road, not north."""
    rows = [(c, r) for c, records in cells.items() for r in records[1] if r[4] >= 6]
    roads = np.asarray([r for c, r in rows])
    lines = shp.linestrings(roads[:, :4].reshape(-1, 2, 2))
    widths = roads[:, 4]
    road_index = shp.STRtree(lines)
    dirs = roads[:, 2:4] - roads[:, :2]
    dirs /= np.linalg.norm(dirs, axis=1)[:, None]
    # A divided carriageway can be digitised in either direction by the tile cutter.
    ways = []
    vectors = []
    for name, sign, pts in source.get("streets", []):
        if not sign:
            continue
        for p, q in zip(pts, pts[1:]):
            length = math.dist(p, q)
            if length < .7:
                continue
            ways.append(shp.LineString([p, q]))
            vectors.append((np.subtract(q, p) * sign / length))
    way_index = shp.STRtree(ways)
    direction = {}
    for i, line in enumerate(lines):
        if widths[i] < 8:
            continue
        center = line.interpolate(.5, normalized=True)
        nearest = way_index.nearest(center)
        if nearest is None or ways[nearest].distance(center) > 1.35:
            continue
        dot = dirs[i].dot(vectors[nearest])
        if abs(dot) > .91:
            direction[i] = 1 if dot > 0 else -1
            if widths[i] == 9:
                cell, r = rows[i]
                layer[cell]["directed"].append([*r[:4], direction[i]])
    nodes = []
    zone = area.buffer(210)
    for x, z, signal, zebra in sorted(source.get("crossings", []), key=lambda r: (-r[3], -r[2], r[0])):
        pt = shp.Point(x, z)
        if not zone.contains(pt) or math.dist((x, z), (-1577, 1352)) < 22:
            continue  # existing hand-built crossing on the two carriageways
        candidates = road_index.query(pt, predicate="dwithin", distance=3.6)
        if not len(candidates):
            continue
        i = min(candidates, key=lambda j: (lines[j].distance(pt) - widths[j] * .034,
                                            -lines[j].length, j))
        pos = np.array(lines[i].interpolate(lines[i].project(pt)).coords[0])
        sign = direction.get(i, 0)
        axis = dirs[i] * (sign or 1)
        # Combine two halves of the same marking, never parallel carriageways.
        merged = False
        for other in nodes:
            delta = pos - other[0]
            if abs(delta[0]) + abs(delta[1]) > 21 or abs(axis.dot(other[1])) < .82:
                continue
            if abs(delta[0] * axis[1] - delta[1] * axis[0]) > 3.5:
                continue
            if abs(delta.dot(axis)) < (8. if zebra else 15.):
                other[3] |= signal
                merged = True
                break
        if not merged:
            nodes.append([pos, axis, widths[i], signal, zebra, int(bool(sign))])
    for pos, axis, width, signal, zebra, directed in nodes:
        # Two non-overlapping signal groups. These are simulation timings.
        group = int(abs(axis[1]) > abs(axis[0]))
        coords = np.round(pos, 2).tolist()
        layer[key_at(pos)]["junctions"].append(
            [*coords, *np.round(axis, 5).tolist(), width, signal, zebra, directed, group])
        avoid.append((shp.Point(pos), width * .5 + 3.4))
    bays = 0
    for c, records in cells.items():
        for x, z, kind, yaw, *rest in records[4]:
            if kind != "bus_stop" or not zone.contains(shp.Point(x, z)):
                continue
            stop = shp.Point(x, z)
            i = road_index.nearest(stop)
            if lines[i].distance(stop) > 14:
                continue
            pos = np.array(lines[i].interpolate(lines[i].project(stop)).coords[0])
            side = dirs[i, 0] * (z - pos[1]) - dirs[i, 1] * (x - pos[0])
            axis = dirs[i] * (1 if side >= 0 else -1)
            # Keep yellow bus markings out of crosswalks even at short stops.
            span = min([abs((p-pos).dot(axis)) - 3 for p, *_ in nodes
                        if np.linalg.norm(p-pos) < 14] + [11.5])
            if span > 4:
                layer[c]["bays"].append([*np.round(pos, 2).tolist(), *np.round(axis, 5).tolist(),
                                         widths[i], round(float(span), 1)])
                bays += 1
    print("Street crossings", len(nodes), "signal groups", sum(r[3] for r in nodes),
          "striped crossings", sum(r[4] for r in nodes), "bus bays", bays)


def fences(layer, cells, source, area, avoid, conflicts):
    zone = area.buffer(160)
    gaps = [shp.Point(p) for p in source.get("gaps", [])]
    doors = [shp.Point(p[:2]) for p in source.get("entries", [])]
    roads = np.asarray([r for data in cells.values() for r in data[1]])
    roads_geo = shp.linestrings(roads[:, :4].reshape(-1, 2, 2))
    widths = roads[:, 4] * .5 + np.where(roads[:, 4] >= 6, 1.64, 0.) + .42
    blocked = conflicts(list(roads_geo) + gaps + doors,
                        list(widths) + [2.25]*len(gaps) + [2.3]*len(doors))
    segments = []
    types = []
    lengths = []
    samples = []
    for kind, style, line in source.get("fences", []):
        if not zone.intersects(shp.LineString(line)):
            continue
        material = (3 if kind == "hedge" else 2 if kind in ("wall", "retaining_wall")
                    or style in ("concrete", "metal_panels", "corrugated_metal")
                    else 1 if style in ("chain_link", "wire", "mesh") else 0)
        for p, q in zip(line, line[1:]):
            if math.dist(p, q) < .46:
                continue
            n = math.ceil(math.dist(p, q) / (3. if material == 3 else 7.5))
            run = np.linspace(p, q, n + 1)
            for a, b in zip(run, run[1:]):
                mid = (a + b) * .5
                if not zone.contains(shp.Point(mid)):
                    continue
                segments.append((a, b))
                types.append(material)
                lengths.append(len(samples))
                samples.extend(np.linspace(a, b, 1 + math.ceil(math.dist(a, b) / .8)))
    if not samples:
        return
    denied = np.logical_or.reduceat(blocked(shp.points(samples)), lengths)
    total = 0
    for (a, b), kind, reject in zip(segments, types, denied):
        if reject:
            continue
        row = np.round([*a, *b], 2).tolist()
        cell = key_at((a+b)*.5)
        if kind == 3:
            layer[cell]["hedges"].append(row)
        else:
            layer[cell]["fences"].append([*row, kind])
        avoid.append((shp.LineString([a, b]), .98))
        total += math.dist(a, b)
    print("Fence and hedge runs outside streets and entrances:", round(total), "m")


def bake(layer, cells, area, project, conflicts):
    data = read_osm(project)
    avoid = []
    if data:
        for kind, pts in data.get("clear", []):
            avoid.append((valid_polygon(pts), .95))
        match_buildings(layer, cells, data, avoid)
        streets(layer, cells, data, area, avoid)
        fences(layer, cells, data, area, avoid, conflicts)
        from footways import bake as bake_footways
        bake_footways(layer, cells, area, avoid, conflicts)
    return avoid
