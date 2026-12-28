"""Takes the box that looks at blood off the picture of the table (art/check_table.png), so that it can stand there or not,
and makes its item pictures and the ammunition box from it. Run from the project folder. Needs Pillow."""
from PIL import Image, ImageDraw

table = Image.open("source_art/supplies/check_table_full.png").convert("RGBA")
box = table.crop((52, 12, 97, 26))
box.save("art/test_box.png")
bare = table.copy()
bare.paste((0, 0, 0, 0), (52, 0, 104, 26))
bare.save("art/check_table.png")

item = table.crop((52, 12, 77, 26))
item.save("art/clothes/floor_blood_kit.png")
item.resize((50, 28), Image.NEAREST).save("art/clothes/icon_blood_kit.png")

ammo = Image.new("RGBA", (30, 21), (0, 0, 0, 0))
d = ImageDraw.Draw(ammo)
dark, green, light, line = "#1d2116", "#4d5733", "#6b7647", "#363d25"
d.rectangle((0, 4, 29, 20), fill=dark)
d.rectangle((1, 5, 28, 19), fill=green)
d.rectangle((1, 5, 28, 6), fill=light)
d.rectangle((1, 9, 28, 9), fill=line)
d.rectangle((9, 1, 20, 1), fill=dark)
d.rectangle((9, 1, 9, 4), fill=dark)
d.rectangle((20, 1, 20, 4), fill=dark)
d.rectangle((10, 2, 19, 2), fill=light)
d.rectangle((12, 8, 17, 12), fill=dark)
d.rectangle((13, 9, 16, 11), fill="#a08a4a")
for x in range(4, 26, 3):
    d.rectangle((x, 15, x + 1, 16), fill="#b9a45c")
d.rectangle((1, 19, 28, 19), fill=line)
ammo.save("art/ammo_box.png")

# The kit that stands open on the table, for the floor once the table is gone.
bare.crop((8, 2, 42, 24)).save("art/medical_box.png")
