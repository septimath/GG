"""Produce a tile register from the same snapshot and boundary as the game."""
import csv
import json
import math
from pathlib import Path
import zlib

from shapely.geometry import box
from district_layers import boundary
from otradnoye_audit import nearby

ROOT = Path(__file__).resolve().parents[1]


def main():
    data = ROOT / "game/data"
    dest = ROOT / "build"
    index = json.loads((data / "index.json").read_bytes())
    area = boundary(lambda x, y: nearby(x, y, index["scale"]))
    lo, top, hi, bottom = area.bounds
    tiles = {}
    for i in range(math.floor(lo/256), math.ceil(hi/256)):
        for j in range(math.floor(top/256), math.ceil(bottom/256)):
            tile = box(i*256, j*256, (i+1)*256, (j+1)*256)
            if not area.intersects(tile):
                continue
            key = f"{i},{j}"
            assert key in index["cells"], key
            tiles[key] = dict(outlines=0, linked=0, overrides=0, canopy_sites=0,
                              hedge_segments=0, kerb_runs=0, kerb_m=0)
    with (dest/"otradnoye-inventory.csv").open(encoding="utf-8-sig", newline="") as source:
        for row in csv.DictReader(source):
            # Some large or fragmented footprints can have an owner outside
            # the boundary even when their outline centroid lies inside it.
            if row["cell"] not in tiles:
                tiles[row["cell"]] = dict.fromkeys(next(iter(tiles.values())), 0)
            t = tiles[row["cell"]]
            t["outlines"] += 1
            t["linked"] += int(bool(row["osm_ways"]))
            t["overrides"] += int(bool(row["tour"]))
    for stream, ids in [("city", "cells"), ("district", "district")]:
        with (data/(stream+".bin")).open("rb") as f:
            for key, row in tiles.items():
                if key not in index[ids]:
                    continue
                start, size, unpacked = index[ids][key]
                f.seek(start)
                raw = zlib.decompress(f.read(size))
                assert len(raw) == unpacked, key
                block = json.loads(raw)
                if stream == "city":
                    row["canopy_sites"] += len(block[2])
                else:
                    row["canopy_sites"] += len(block.get("plants", []))
                    row["hedge_segments"] = len(block.get("hedges", []))
                    paths = block.get("footways", [])
                    row["kerb_runs"] = len(paths)
                    row["kerb_m"] = round(sum(end-start for _, _, start, end in paths), 1)
    with (dest/"otradnoye-sectors.csv").open("w", encoding="utf-8", newline="") as out:
        writer = csv.writer(out)
        writer.writerow(["cell", *next(iter(tiles.values()))])
        for key, row in tiles.items():
            writer.writerow([key, *row.values()])
            print("EW SECTOR", key, *row.values())
    print("EW SECTORS OK", len(tiles), "cells", round(area.area/1e6, 3), "km2")


if __name__ == "__main__":
    main()
