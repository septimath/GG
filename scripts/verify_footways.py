"""Synthetic adjacent cells. No city extract or graphics hardware required."""
from collections import defaultdict
import shapely as shp

from district_layers import indices
from footways import bake


def check():
    cells = {
        (0, 0): [[], [[226., 20., 282., 20., 8.]], [], [], []],
        (1, 0): [[], [[262., 0., 262., 55., 4.]], [], [],
                 [[275., 25.65, "bus_stop", 0., ""]]],
    }
    area = shp.box(220., -10., 300., 60.)

    def cuts():
        layer = defaultdict(lambda: defaultdict(list))
        bake(layer, cells, area, [(shp.Point(244., 20.), 7.4)], indices)
        assert list(layer) == [(0, 0)]
        return layer[0, 0]["footways"]

    rows = cuts()
    assert rows == cuts()
    assert {row[1] for row in rows} == {-1, 1}
    assert any(a == 0 for _, _, a, b in rows)
    assert any(b == 56 and side < 0 for _, side, a, b in rows)
    for index, side, a, b in rows:
        assert index == 0 and b - a >= 4.8
        assert b < 18 or a > 18, "zebra"
        assert b < 33 or a > 39, "service drive from adjacent cell"
        if side > 0:
            assert b < 45 or a > 53, "bus shelter"
    print("FOOTWAYS OK")


if __name__ == "__main__":
    check()
