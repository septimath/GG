"""Bake the location picker directly from buffered, full-detail OSM geometry."""
from io import BytesIO
import json
import math

from PIL import Image, ImageDraw

SIZE = 1536
LAND = '#e4ebe4'


def parts(layer, kind):
    for feature in layer.get('features', ()):
        geometry = feature['geometry']
        if geometry['type'] == kind:
            yield feature['properties'], geometry['coordinates']
        elif geometry['type'] == 'Multi' + kind:
            for part in geometry['coordinates']:
                yield feature['properties'], part


def rasterize(layers, metres, widths):
    image = Image.new('RGB', (SIZE, SIZE), LAND)
    draw = ImageDraw.Draw(image)
    # Keep the source tile buffer for continuous road strokes across edges.
    for key, fill in [('landcover', '#b3d9b1'), ('water', '#77bfd6'), ('building', '#b4c2c3')]:
        layer = layers.get(key, {})
        scale = SIZE / layer.get('extent', 4096)
        for props, rings in parts(layer, 'Polygon'):
            for i, ring in enumerate(rings):
                if len(ring) < 3:
                    continue
                points = [(round(x * scale), round(y * scale)) for x, y in ring]
                color = '#99cba4' if props.get('class') == 'wood' else fill
                draw.polygon(points, fill=LAND if i else color,
                             outline='#91a4a6' if key == 'building' else None)

    layer = layers.get('transportation', {})
    scale = SIZE / layer.get('extent', 4096)
    roads = []
    for props, line in parts(layer, 'LineString'):
        width = widths.get(props.get('class'))
        if not width or props.get('brunnel') == 'tunnel' or len(line) < 2:
            continue
        points = [(round(x * scale), round(y * scale)) for x, y in line]
        roads.append((max(2, round(width * SIZE / metres)), points))
    roads.sort(key=lambda item: item[0])
    for width, line in roads:
        if width >= 6:
            draw.line(line, '#c5cec7', width + 3, joint='curve')
    for width, line in roads:
        draw.line(line, '#fff3ce' if width >= 12 else '#ffffff', width, joint='curve')
    return image


def street_labels(layers, origin, metres):
    layer = layers.get('transportation_name', {})
    scale = metres / layer.get('extent', 4096)
    longest = {}
    for props, line in parts(layer, 'LineString'):
        name = props.get('name:ru') or props.get('name')
        if not name or props.get('class') not in ('trunk','primary','secondary','tertiary','minor','living_street'):
            continue
        for a, b in zip(line, line[1:]):
            length = math.dist(a,b) * scale
            if length < 70 or length <= longest.get(name, [0])[0]:
                continue
            x, y = [(u + v) * .5 * scale for u,v in zip(a,b)]
            if 0 <= x < metres and 0 <= y < metres:
                angle = math.atan2(b[1] - a[1], b[0] - a[0])
                angle = (angle + math.pi/2) % math.pi - math.pi/2
                longest[name] = [round(length), name, round(origin[0]+x,1), round(origin[1]+y,1), round(angle,3)]
    return sorted(longest.values(), reverse=True)


class AtlasTiles:
    def __init__(self, out):
        self.pack = (out / 'atlas_tiles.bin').open('wb')
        self.index = out / 'atlas_tiles.json'
        self.tiles = []

    def add(self, layers, x, y, metres, widths):
        image = rasterize(layers, metres, widths)
        levels = []
        for pixels in (512, SIZE):
            level = image if pixels == SIZE else image.resize((pixels,pixels), Image.Resampling.BOX)
            # Split the closest level to decode only visible 768 px squares.
            side = min(SIZE // 2, pixels)
            entries = []
            for j in range(0,pixels,side):
                for i in range(0,pixels,side):
                    block = level.crop((i,j,i+side,j+side))
                    encoded = BytesIO()
                    block.save(encoded, format='WEBP', lossless=pixels == SIZE, quality=86, method=3)
                    entries.append([self.pack.tell(), encoded.tell()])
                    self.pack.write(encoded.getbuffer())
            levels.append(entries)
        self.tiles.append([x, y, levels, street_labels(layers, (x,y), metres)])
        self.metres = metres

    def finish(self):
        self.pack.close()
        assert self.tiles
        self.index.write_text(json.dumps({'span':self.metres,'tiles':self.tiles},separators=(',',':'),ensure_ascii=False),encoding='utf-8')
        print('Map detail:', len(self.tiles), 'tiles,', self.index.with_suffix('.bin').stat().st_size, 'bytes')
