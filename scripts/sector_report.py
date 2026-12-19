"""Report the administrative footprint and survey backlog on the game's 256 m grid.

No browser/network access; this is evidence accounting, not visual QA.
"""
import argparse
import csv
import json
import math
from pathlib import Path
import zlib

import shapely as shp

from district_layers import boundary
from otradnoye_audit import nearby

ROOT = Path(__file__).resolve().parents[1]
CELL = 256
STATUS_FIELD = {"frontage_reference": "overrides", "osm_only": "osm_only",
                "unclassified": "unclassified"}


def tile_key(x, z):
    return f"{math.floor(x / CELL)},{math.floor(z / CELL)}"


def districts(area):
    """Discard point/line contact (zero land area), retaining partial edge cells."""
    x0, z0, x1, z1 = area.bounds
    result = {}
    for i in range(math.floor(x0 / CELL), math.ceil(x1 / CELL)):
        for j in range(math.floor(z0 / CELL), math.ceil(z1 / CELL)):
            overlap = area.intersection(shp.box(i * CELL, j * CELL, (i+1) * CELL, (j+1) * CELL))
            if overlap.area > 0:
                result[f"{i},{j}"] = dict(
                    overlap_m2=round(overlap.area, 3), outlines=0, linked=0, overrides=0,
                    osm_only=0, unclassified=0, different_owner=0, mapped_tree_sites=0,
                    scatter_tree_sites=0, district_tree_sites=0, district_shrub_sites=0,
                    owner_hedge_segments=0, owner_kerb_runs=0, owner_kerb_m=0)
    return result


def append_outline(tiles, row):
    # A record's streaming owner is NOT necessarily its representative point.
    t = tiles[row["survey_cell"]]
    t["outlines"] += 1
    t[STATUS_FIELD[row["survey_status"]]] += 1
    t["linked"] += bool(row["osm_ways"])
    t["different_owner"] += row["cell"] != row["survey_cell"]


def append_plants(tiles, area, rows, stream):
    if not rows:
        return
    # Only count the actual anchors inside the district, not everything in a
    # boundary-intersecting square. Intersects includes the boundary itself.
    mask = shp.intersects_xy(area, [r[0] for r in rows], [r[1] for r in rows])
    for (x, z, height), inside in zip(rows, mask):
        if not inside:
            continue
        key = tile_key(x, z)
        if key not in tiles:
            # A trunk exactly on the district's north/east outer grid line
            # may belong to a tile with no positive-area overlap.
            continue
        if stream == "city":
            field = "mapped_tree_sites" if height >= 0 else "scatter_tree_sites"
        else:
            field = "district_tree_sites" if abs(height) >= 3 else "district_shrub_sites"
        tiles[key][field] += 1


def make(data, inventory):
    index = json.loads((data / "index.json").read_bytes())
    area = boundary(lambda x, y: nearby(x, y, index["scale"]))
    tiles = districts(area)
    with inventory.open(encoding="utf-8-sig", newline="") as src:
        for row in csv.DictReader(src):
            append_outline(tiles, row)
    shp.prepare(area)
    for stream, ids in (("city", "cells"), ("district", "district")):
        with (data / (stream+".bin")).open("rb") as f:
            for key, t in tiles.items():
                record = index[ids].get(key)
                if record is None:
                    if stream == "city":
                        raise ValueError(f"{key}: no city chunk")
                    continue  # The district sidecar is sparse by design.
                offset, size, unpacked = record
                f.seek(offset)
                raw = zlib.decompress(f.read(size))
                if len(raw) != unpacked:
                    raise ValueError(f"{stream}/{key}: bad uncompressed length")
                block = json.loads(raw)
                append_plants(tiles, area, block[2] if stream == "city" else block.get("plants", []), stream)
                if stream == "district":
                    paths = block.get("footways", [])
                    t["owner_hedge_segments"] = len(block.get("hedges", []))
                    t["owner_kerb_runs"] = len(paths)
                    t["owner_kerb_m"] = round(sum(end-start for _, _, start, end in paths), 1)
    return tiles, area


def draw_map(path, tiles, area):
    """Small offline review map, clipped to the administrative boundary (including holes)."""
    x0,z0,x1,z1 = area.bounds
    width = 760
    margin, top, foot = 28, 68, 70
    factor = (width-2*margin) / (x1-x0)
    height = int(top+(z1-z0)*factor+foot)
    def xy(x,z):
        return margin+(x-x0)*factor, top+(z-z0)*factor
    def ring_path(r):
        return "M" + " L".join("%.2f,%.2f" % xy(x,z) for x,z in r.coords) + " Z"
    outline = " ".join(ring_path(r) for r in [area.exterior, *area.interiors])
    out = [f'<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 {width} {height}" role="img" aria-labelledby="title desc">',
           '<title id="title">Отрадное: привязки к проверенным фасадам</title>',
           '<desc id="desc">Сетка 256 метров. Цвет отмечает наличие привязки в реестре, но не полноту сверки.</desc>',
           '<style>text{font-family:system-ui,sans-serif;fill:#263e42}.tile{stroke:#fff;stroke-width:.7}</style>',
           '<rect width="100%" height="100%" fill="#f8faf8"/>',
           '<text x="28" y="30" font-size="20" font-weight="700">Отрадное · реестр уличных фасадов</text>',
           '<text x="28" y="51" font-size="13">Ячейки 256 × 256 м · север сверху · цвет не означает, что проверен весь квартал</text>',
           f'<defs><clipPath id="district"><path d="{outline}" clip-rule="evenodd"/></clipPath></defs>',
           '<g clip-path="url(#district)">']
    for key,t in tiles.items():
        i,j = map(int,key.split(","))
        x,z = xy(i*CELL,j*CELL)
        color = "#3c8a79" if t["overrides"] else "#d3aa6e" if t["outlines"] else "#e3e8e4"
        label = f'{key}: контуров {t["outlines"]}; с привязкой {t["overrides"]}; только OSM {t["osm_only"]}; без привязок {t["unclassified"]}'
        out.append(f'<rect class="tile" x="{x:.2f}" y="{z:.2f}" width="{CELL*factor:.2f}" height="{CELL*factor:.2f}" fill="{color}"><title>{label}</title></rect>')
    out += ['</g>',f'<path d="{outline}" fill="none" stroke="#445953" stroke-width="1.1"/>']
    for x,c,label in [(28,"#3c8a79","Есть привязка фасада"),(278,"#d3aa6e","Контуры без привязок"),(536,"#e3e8e4","Нет учтённых контуров")]:
        out.extend([f'<rect x="{x}" y="{height-48}" width="12" height="12" fill="{c}"/>',
                    f'<text x="{x+18}" y="{height-37}" font-size="13">{label}</text>'])
    out += [f'<text x="28" y="{height-12}" font-size="11">Граница и исходная геометрия: © OpenStreetMap contributors · ODbL 1.0</text>', '</svg>']
    path.parent.mkdir(exist_ok=True, parents=True)
    path.write_text("\n".join(out)+"\n", encoding="utf-8")


def export(data, inventory, output, map_path=None):
    tiles, area = make(data, inventory)
    output.parent.mkdir(exist_ok=True, parents=True)
    with output.open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(["cell", *next(iter(tiles.values()))])
        for key, row in tiles.items():
            writer.writerow([key, *row.values()])
    totals = {k: sum(t[k] for t in tiles.values()) for k in next(iter(tiles.values()))}
    if totals["outlines"] != sum(totals[s] for s in STATUS_FIELD.values()):
        raise ValueError("inconsistent frontage evidence counts")
    if not math.isclose(totals["overlap_m2"], area.area, abs_tol=.001*len(tiles)):
        raise ValueError("district intersections do not cover its area")
    print("EW SECTORS OK", len(tiles), "cells", round(area.area/1e6, 3), "km2")
    print("EW SECTOR EVIDENCE", totals["outlines"], "outlines;", totals["overrides"],
          "frontage anchors;", totals["osm_only"], "OSM only;", totals["unclassified"],
          "without either; rows are not a count of surveyed buildings.")
    if map_path:
        draw_map(map_path, tiles, area)
    return tiles


if __name__ == "__main__":
    ap = argparse.ArgumentParser(description=__doc__)
    ap.add_argument("--data", type=Path, default=ROOT / "game/data")
    ap.add_argument("--inventory", type=Path, default=ROOT / "build/otradnoye-inventory.csv")
    ap.add_argument("--output", type=Path, default=ROOT / "build/otradnoye-sectors.csv")
    ap.add_argument("--map", type=Path, help="optional static SVG of frontage-anchor coverage")
    args = ap.parse_args()
    export(args.data, args.inventory, args.output, args.map)
