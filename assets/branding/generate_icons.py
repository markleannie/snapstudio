from __future__ import annotations

import json
from pathlib import Path

from PIL import Image, ImageDraw

ROOT = Path(__file__).resolve().parents[2]
SOURCE = ROOT / 'assets/branding/source'
ICONS = ROOT / 'assets/branding/icons'
SCALE = 3
SIZE = 1024
CREAM = '#FFF8F1'
BABY_PINK = '#F6C6D5'
BLUSH = '#F3A8BF'
ROSE = '#E995AD'
LAVENDER = '#DCCFF5'
PEACH = '#FFDCCB'
YELLOW = '#F9E7AE'
MINT = '#D6E9DA'
COCOA = '#6B5556'


def hi_res() -> Image.Image:
    return Image.new('RGBA', (SIZE * SCALE, SIZE * SCALE), (0, 0, 0, 0))


def xy(box: tuple[float, ...]) -> tuple[int, ...]:
    return tuple(round(v * SCALE) for v in box)


def ellipse(draw: ImageDraw.ImageDraw, box, fill, outline=None, width=0):
    draw.ellipse(xy(box), fill=fill, outline=outline, width=round(width * SCALE))


def rounded(draw: ImageDraw.ImageDraw, box, radius, fill, outline=None, width=0):
    draw.rounded_rectangle(
        xy(box), radius=round(radius * SCALE), fill=fill,
        outline=outline, width=round(width * SCALE),
    )


def polygon(draw: ImageDraw.ImageDraw, points, fill, outline=None, width=0):
    points = [(round(x * SCALE), round(y * SCALE)) for x, y in points]
    draw.polygon(points, fill=fill)
    if outline:
        draw.line(points + [points[0]], fill=outline, width=round(width * SCALE), joint='curve')


def star(draw: ImageDraw.ImageDraw, cx, cy, outer, inner, fill):
    points = []
    for i in range(8):
        from math import cos, pi, sin
        radius = outer if i % 2 == 0 else inner
        angle = -pi / 2 + i * pi / 4
        points.append((cx + cos(angle) * radius, cy + sin(angle) * radius))
    polygon(draw, points, fill)


def camera(draw: ImageDraw.ImageDraw, simple=False, mono=False):
    ink = COCOA if not mono else '#453B41'
    body = BLUSH if not mono else ink
    highlight = CREAM if not mono else ink
    lens_bg = LAVENDER if not mono else ink
    rounded(draw, (160, 344, 864, 740), 92, body, ink, 15)
    rounded(draw, (278, 278, 474, 382), 34, body, ink, 15)
    if not simple:
        rounded(draw, (292, 293, 446, 340), 17, ROSE if not mono else ink)
    ellipse(draw, (224, 417, 310, 503), highlight, ink, 12)
    if not mono:
        ellipse(draw, (242, 435, 292, 485), YELLOW)
    ellipse(draw, (712, 386, 796, 470), LAVENDER if not mono else ink, ink, 12)
    ellipse(draw, (731, 405, 777, 451), CREAM if not mono else ink)
    ellipse(draw, (365, 392, 659, 686), ink)
    ellipse(draw, (382, 409, 642, 669), CREAM if not mono else ink)
    if mono:
        ellipse(draw, (432, 459, 592, 619), (0, 0, 0, 0))
        return
    ellipse(draw, (406, 433, 618, 645), LAVENDER)
    ellipse(draw, (435, 462, 589, 616), COCOA)
    ellipse(draw, (455, 482, 569, 596), ROSE)
    if not simple:
        tiles = [CREAM, PEACH, MINT, YELLOW]
        tile_boxes = [(474, 501, 507, 534), (514, 501, 547, 534),
                      (474, 541, 507, 574), (514, 541, 547, 574)]
        for color, box in zip(tiles, tile_boxes):
            rounded(draw, box, 6, color)
        ellipse(draw, (465, 490, 484, 509), CREAM)
    else:
        ellipse(draw, (477, 504, 547, 574), PEACH)
        ellipse(draw, (493, 520, 531, 558), CREAM)
    # An original soft ribbon bow sits over the top-right edge of the camera.
    polygon(draw, [(717, 345), (666, 312), (664, 267), (708, 282), (750, 320)],
            LAVENDER, ink, 11)
    polygon(draw, [(746, 323), (780, 279), (829, 271), (815, 317), (759, 354)],
            BABY_PINK, ink, 11)
    ellipse(draw, (713, 300, 769, 354), YELLOW if not mono else ink, ink, 10)


def make_icon(simple=False) -> Image.Image:
    image = hi_res()
    draw = ImageDraw.Draw(image)
    draw.rectangle((0, 0, SIZE * SCALE, SIZE * SCALE), fill=CREAM)
    if not simple:
        ellipse(draw, (93, 72, 930, 914), '#FBF5FF')
        ellipse(draw, (-132, 668, 1155, 1188), '#FBE7EC')
        star(draw, 204, 246, 31, 11, YELLOW)
        star(draw, 850, 577, 23, 8, PEACH)
        ellipse(draw, (835, 282, 855, 302), MINT)
        ellipse(draw, (153, 573, 171, 591), ROSE)
    else:
        ellipse(draw, (75, 75, 949, 949), '#FBE7EC')
    camera(draw, simple=simple)
    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def make_camera_art() -> Image.Image:
    image = hi_res()
    draw = ImageDraw.Draw(image)
    camera(draw)
    star(draw, 184, 270, 28, 10, YELLOW)
    star(draw, 856, 579, 24, 8, PEACH)
    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def make_monochrome() -> Image.Image:
    image = hi_res()
    camera(ImageDraw.Draw(image), mono=True)
    star(ImageDraw.Draw(image), 184, 270, 28, 10, '#453B41')
    return image.resize((SIZE, SIZE), Image.Resampling.LANCZOS)


def save_svg_files():
    svg = '''<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">
<rect width="1024" height="1024" fill="#FFF8F1"/>
<circle cx="511" cy="493" r="418" fill="#FBF5FF"/>
<ellipse cx="511" cy="928" rx="644" ry="260" fill="#FBE7EC"/>
<path d="m204 215 9 22 22 9-22 9-9 22-9-22-22-9 22-9z" fill="#F9E7AE"/>
<path d="m850 560 7 17 17 7-17 7-7 17-7-17-17-7 17-7z" fill="#FFDCCB"/>
<g stroke="#6B5556" stroke-width="15" stroke-linejoin="round" stroke-linecap="round">
<rect x="160" y="344" width="704" height="396" rx="92" fill="#F3A8BF"/>
<path d="M278 382v-70q0-34 34-34h128q34 0 34 34v70" fill="#F3A8BF"/>
<rect x="292" y="293" width="154" height="47" rx="17" fill="#E995AD" stroke="none"/>
<circle cx="267" cy="460" r="43" fill="#FFF8F1"/>
<circle cx="267" cy="460" r="25" fill="#F9E7AE" stroke="none"/>
<circle cx="754" cy="428" r="42" fill="#DCCFF5"/>
<circle cx="754" cy="428" r="23" fill="#FFF8F1" stroke="none"/>
<circle cx="512" cy="539" r="147" fill="#6B5556" stroke="none"/>
<circle cx="512" cy="539" r="130" fill="#FFF8F1" stroke="none"/>
<circle cx="512" cy="539" r="106" fill="#DCCFF5" stroke="none"/>
<circle cx="512" cy="539" r="77" fill="#6B5556" stroke="none"/>
<circle cx="512" cy="539" r="57" fill="#E995AD" stroke="none"/>
<path d="M474 501h33v33h-33zM514 501h33v33h-33zM474 541h33v33h-33zM514 541h33v33h-33z" fill="#FFF8F1" stroke="none"/>
<path d="m717 345-51-33-2-45 44 15 42 38z" fill="#DCCFF5"/>
<path d="m746 323 34-44 49-8-14 46-56 37z" fill="#F6C6D5"/>
<ellipse cx="741" cy="327" rx="28" ry="27" fill="#F9E7AE"/>
</g></svg>'''
    transparent = svg[svg.index('<g stroke='):svg.index('</svg>')]
    camera_svg = '<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 1024 1024">' + transparent + '</svg>'
    (SOURCE / 'snapstudio_icon_master.svg').write_text(svg)
    (SOURCE / 'snapstudio_camera_transparent.svg').write_text(camera_svg)


def main():
    SOURCE.mkdir(parents=True, exist_ok=True)
    ICONS.mkdir(parents=True, exist_ok=True)
    master = make_icon()
    camera_art = make_camera_art()
    simple = make_icon(simple=True)
    mono = make_monochrome()
    master.save(SOURCE / 'snapstudio_icon_master.png')
    camera_art.save(SOURCE / 'snapstudio_icon_transparent.png')
    simple.save(ICONS / 'snapstudio_icon_simplified.png')
    master.save(ICONS / 'snapstudio_icon.png')
    mono.save(ICONS / 'snapstudio_icon_monochrome.png')
    save_svg_files()

    app_icon = ROOT / 'ios/Runner/Assets.xcassets/AppIcon.appiconset'
    catalog = json.loads((app_icon / 'Contents.json').read_text())
    for entry in catalog['images']:
        filename = entry.get('filename')
        if not filename:
            continue
        logical = float(entry['size'].split('x')[0])
        scale = float(entry.get('scale', '1x').replace('x', ''))
        px = max(1, round(logical * scale))
        master.resize((px, px), Image.Resampling.LANCZOS).save(app_icon / filename)

    android = ROOT / 'android/app/src/main/res'
    for density, pixels in [('mdpi', 48), ('hdpi', 72), ('xhdpi', 96),
                            ('xxhdpi', 144), ('xxxhdpi', 192)]:
        folder = android / f'mipmap-{density}'
        folder.mkdir(parents=True, exist_ok=True)
        master.resize((pixels, pixels), Image.Resampling.LANCZOS).save(folder / 'ic_launcher.png')
    foreground = camera_art.resize((432, 432), Image.Resampling.LANCZOS)
    foreground = foreground.resize((344, 344), Image.Resampling.LANCZOS)
    fg = Image.new('RGBA', (432, 432), (0, 0, 0, 0))
    fg.alpha_composite(foreground, (44, 44))
    fg.save(android / 'drawable-nodpi/ic_launcher_foreground.png')
    mono.resize((432, 432), Image.Resampling.LANCZOS).save(android / 'drawable-nodpi/ic_launcher_monochrome.png')
    master.resize((384, 384), Image.Resampling.LANCZOS).save(android / 'drawable-nodpi/snapstudio_splash.png')

    launch = ROOT / 'ios/Runner/Assets.xcassets/LaunchImage.imageset'
    for scale in (1, 2, 3):
        px = 168 * scale
        splash = Image.new('RGBA', (px, 185 * scale), (255, 248, 241, 255))
        mark = master.resize((px, px), Image.Resampling.LANCZOS)
        splash.alpha_composite(mark, (0, round((185 - 168) * scale / 2)))
        filename = 'LaunchImage.png' if scale == 1 else f'LaunchImage@{scale}x.png'
        splash.save(launch / filename)


if __name__ == '__main__':
    main()
