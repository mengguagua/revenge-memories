"""Game-native pixel edits and H25 props. Run from the repository root."""
from pathlib import Path
from PIL import Image, ImageDraw

assets = Path("actual/assets")
out = assets / "h25-20261126"


def sprite(name, rows, palette):
    image = Image.new("RGBA", (len(rows[0]), len(rows)))
    for y, row in enumerate(rows):
        assert len(row) == image.width, (name, y, len(row))
        for x, pixel in enumerate(row):
            if pixel != ".":
                image.putpixel((x, y), palette[pixel])
    image.save(out / (name + ".png"), optimize=True)


stone = {"x": (39, 37, 39, 255), "s": (91, 87, 78, 255),
         "m": (129, 126, 109, 255), "l": (177, 171, 144, 255),
         "w": (36, 112, 116, 255), "b": (71, 168, 168, 255),
         "h": (150, 217, 204, 255), "g": (209, 180, 109, 255)}
sprite("treatment-spring", [
    "................", ".......xx.......", "......xlmx......",
    "......xlmx......", "....xxxmxxx.....", "...xlmwbmlsx....",
    "...xmbhbwmsx....", "....xlwbmlx.....", ".....xhbmx......",
    "......bwm.......", "...xxxbbmxxx....", "..xlmhbhwmmmx...",
    ".xlwbwbhbwwsmx..", ".xsmllmlmlmsmx..", "..xsmsmsmsmsx...",
    "...xxxxxxxxx....", "................", "................",
], stone)
sprite("resistance-spring", [
    "................", "................", ".......x........", "......xgx.......",
    ".....xglsx......", ".....xmbsx......", "......hwx.......",
    "......wbmx......", "....xxxwxxxx....", "...xlmbbwlsx....",
    "..xlwwhbwwssx...", ".xlmwwbhwwlmsx..", ".xmlmlmlmlmsmx..",
    "..xsmslmslmsx...", "...xxxxxxxxx....", "................",
    "................", "................",
], stone | {"w": (50, 102, 137, 255), "b": (92, 159, 195, 255), "h": (182, 213, 232, 255)})
sprite("training-dot", [
    "..xxx..", ".xllmx.", "xlhlmsx", "xlmmmsx", "xmmsssx", ".xsssx.", "..xxx..",
], {"x": (79, 19, 38, 255), "l": (249, 100, 109, 255), "h": (255, 175, 154, 255),
    "m": (229, 53, 70, 255), "s": (162, 34, 55, 255)})
sprite("lighthouse-knight", [
    "................", "..........x.....", ".....xttx.p.....", "....xtttx.p.....",
    "....xliix.o.....", "...xllimx.o.....", "...xikssx.o.....", "....xkssx.o.....",
    "....xktxxxx.....", "...xllittix.....", "..xlimiitsx.....", "..ximimimxo.....",
    "..ximmmitxo.....", "...xtitmtxo.....", "...xgogogxo.....", "...xttttx.o.....",
    "...xiiix.xo.....", "...xiixmx.o.....", "...xmxxix.......", "..xxxxxxx.......",
], dict(zip("xtplimoks g".replace(" ", ""), (
    (26, 33, 49, 255), (59, 98, 133, 255), (203, 216, 221, 255),
    (183, 199, 209, 255), (129, 155, 177, 255), (81, 111, 138, 255),
    (115, 82, 59, 255), (148, 90, 66, 255), (220, 160, 104, 255),
    (208, 179, 114, 255)))))
portrait = Image.open(assets / "portraits-0.5.0/west_cavalry.png").convert("RGBA")
for y in range(19):
    for x in range(portrait.width):
        r, g, b, a = portrait.getpixel((x, y))
        if r > g * 1.35 and g < 102 and r > b * 1.32:
            portrait.putpixel((x, y), (round(r * .48), round(r * .72), round(r * .89), a))
portrait.save(out / "lighthouse-knight-portrait.png", optimize=True)

# Keep the same source grid, reactions and weapon frames. Replace only the
# visible brown hair pixels with the mercenary's ink, fringe and highlights.
atlas = Image.open(assets / "character-art-sync-20261024/professions-class-9-ally-battle.png").convert("RGBA")
draw = ImageDraw.Draw(atlas)
hair_boxes = {
    0: (44, 32, 50, 37), 1: (41, 34, 49, 40), 2: (41, 35, 48, 39),
    3: (41, 34, 47, 39), 4: (44, 33, 50, 38), 5: (43, 31, 50, 37),
    6: (44, 43, 54, 47), 7: (44, 43, 54, 47), 8: (44, 42, 52, 48),
    9: (44, 42, 51, 47), 10: (41, 42, 49, 47), 11: (41, 40, 49, 47),
    12: (44, 32, 50, 37), 23: (44, 32, 50, 37), 24: (42, 32, 51, 37),
}
for frame, (left, top, right, bottom) in hair_boxes.items():
    sx, sy = frame % 16 * 320, frame // 16 * 256
    hair = {(x, y) for y in range(top, bottom) for x in range(left, right)
            if atlas.getpixel((sx + 4*x + 2, sy + 4*y + 2))[:3] == (114, 75, 56)}
    for x, y in hair:
        # Carve a sloping hairline and bring a dark lock down beside the ear.
        if (x, y - 1) not in hair and (x + 1, y) not in hair and (x, y + 1) not in hair:
            color = (0, 0, 0, 0)
        elif (x - left + y - top * 2) % 7 in (0, 1) and y < bottom - 1:
            color = (63, 54, 61, 255)
        else:
            color = (27, 30, 42, 255) if (x+1, y) not in hair or y % 2 == 0 else (42, 35, 48, 255)
        draw.rectangle((sx + 4*x, sy + 4*y, sx + 4*x + 3, sy + 4*y + 3), fill=color)
    for x, y in [(right-2, bottom-1), (right-2, bottom)]:
        old = atlas.getpixel((sx + 4*x + 2, sy + 4*y + 2))
        if old[3] == 0 or old[:3] in [(24, 40, 55), (68, 52, 46)]:
            draw.rectangle((sx + 4*x, sy + 4*y, sx + 4*x + 3, sy + 4*y + 3), fill=(27, 30, 42, 255))
atlas.save(out / "swordsman-ally-battle.png", optimize=True)
