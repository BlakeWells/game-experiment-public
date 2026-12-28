"""Puts pieces of the map maker's palette (maps/pieces.json) into the places, and swaps old pictures for new ones.
    python3 source_art/modern/place.py          can be run again: what it put there before is replaced
Every node it adds is called Modern..., so that nothing else is touched. Rugs and whatever is on the wall go right behind
all furniture, furniture right in front of the windows. A stash gets what stands behind its piece in PUT."""
import json
import os
import re

HERE = os.path.dirname(os.path.abspath(__file__)) + "/../../"

# place: [(piece, middle x[, y[, {node property: value}]])]. Without a y, or with None, it is where the palette puts it.
PUT = {
    "apt_2404": [("smoke_detector", 1500), ("rug_bands", 1556), ("prints_three", 1572, 178), ("wall_ghost", 286)],
    "apt_2504": [("rug_round", 566), ("doormat", 1448)],
    "apt_2507": [("stain_water", 950), ("stain_wine", 840)],
    "apt_2508": [("rug_round", 1034), ("prints_three", 1022, 178), ("doormat", 1600)],
    "apt_2502": [("posters_gig", 330, 170), ("stain_wine", 560)],
    "apt_2506": [("desk_standing", 632)],
    "apt_2601": [("led_strip_warm", 470, 187), ("smoke_detector", 1520), ("rug_bands", 1340), ("prints_three", 1346, 178), ("pouf", 1452), ("doormat", 1794)],
    "apt_2601_up": [("neon_sign", 1376, 178), ("plant_snake", 1474), ("rug_round", 740)],
    "apt_2602": [("led_strip_teal", 460, 124), ("rug_round", 1270), ("lamp_arc", 1226), ("mirror_arched", 482, 292), ("stain_wine", 1420)],
    "apt_2602_up": [("prints_three", 985, 178), ("rug_bands", 560)],
    "apt_2603": [("rug_bands", 1262), ("rug_round", 512), ("bar_cart", 1394, None, {"holds": ["whisky"]}), ("neon_cocktail", 1388, 168), ("led_strip_warm", 860, 187)],
    "apt_2606": [("rug_round", 126), ("chair_round", 126), ("table_side", 176), ("mirror_arched", 64, 292)],
    "apt_2201_up": [("prints_three", 232, 176), ("rug_round", 610)],
    "apt_2203_up": [("shelves_floating", 504, 172), ("rug_bands", 950)],
    "apt_2204": [("rug_bands", 790), ("prints_three", 800, 168)],
    "apt_2204_up": [("rug_bands", 214), ("table_side", 618), ("plant_snake", 662), ("plant_hanging", 740)],
    "apt_2406": [("stain_water", 890), ("wall_crack", 366, 218)],
    "flat_students": [("rug_bands", 600), ("posters_gig", 560, 170), ("neon_sign", 688, 172), ("shelf_cubes", 298), ("wall_arch", 1655), ("notes_sticky", 1536, 172), ("plant_hanging", 224), ("stain_wine", 730), ("doormat", 81)],
    "flat_gamer": [("rug_round", 830), ("posters_gig", 330, 168), ("neon_over", 664, 158), ("led_strip_violet", 664, 264), ("led_strip_teal", 950, 269), ("stain_wine", 1690)],
    "flat_hacker": [("neon_bolt", 1720, 166), ("led_strip_red", 1600, 264), ("posters_gig", 304, 168), ("notes_sticky", 226, 196), ("pouf", 330)],
    "flat_unemployed": [("stain_water", 706), ("wall_crack", 994, 190)],
    "flat_rental": [("smoke_detector", 660), ("rug_bands", 478), ("prints_three", 446, 176), ("bar_cart", 301, None, {"holds": ["cloth"]}), ("doormat", 81)],
    "flat_nurse": [("rug_round", 1372), ("prints_three", 1384, 178)],
    "flat_courier": [("posters_gig", 492, 172), ("doormat", 81)],
    "flat_painter": [("sideboard_slats", 490, None, {"holds": ["cloth", "batteries"]}), ("rug_round", 1080)],
    "flat_pilot": [("rug_bands", 910), ("lamp_arc", 926), ("prints_three", 1024, 172), ("plant_monstera", 650), ("doormat", 81)],
    "flat_criminal": [("stain_water", 330), ("wall_ghost", 470, 168)],
    "flat_electrician": [("rug_round", 2140), ("shelves_floating", 2082, 172)],
    "flat_guard": [("smoke_detector", 950), ("rug_bands", 850), ("lamp_arc", 745), ("plant_snake", 1028), ("notes_sticky", 1900, 192)],
    "flat_gardener": [("plant_hanging", 380), ("plant_hanging", 545), ("plant_monstera", 580), ("plant_snake", 646), ("doormat", 81)],
    "flat_renovation": [("wall_crack", 648, 172)],
    "flat_holdout": [("stain_water", 330), ("wall_ghost", 452, 168)],
    "flat_family": [("neon_moon", 1340, 168), ("smoke_detector", 700), ("wall_arch", 1588), ("rug_bands", 860), ("doormat", 81)],
    "flat_seamstress": [("plant_hanging", 742), ("shelves_floating", 1078, 172), ("rug_round", 760), ("doormat", 81)],
    "flat_carer": [("rug_bands", 990), ("prints_three", 980, 176), ("doormat", 1626)],
    "flat_chef": [("neon_noodles", 810, 168)],
    "laundry_22": [("neon_laundry", 420, 160), ("exit_light", 98, 127)],
    "laundry_23": [("neon_laundry", 268, 160), ("exit_light", 888, 127)],
    "vending_22": [("neon_snacks", 224, 160), ("exit_light", 98, 127)],
    "storage_24": [("exit_light", 750, 127), ("beacon_red", 560)],
    "maintenance_22": [("exit_light", 98, 127), ("beacon_amber", 1020)],
    "maintenance_23": [("exit_light", 98, 127), ("emergency_light", 1010, 140), ("sign_voltage", 1300, 150)],
    "machine_room": [("beacon_amber", 790), ("sign_voltage", 455, 170)],
    "machine_22": [("beacon_amber", 790), ("sign_voltage", 430, 170)],
    "machine_23": [("beacon_amber", 790), ("sign_voltage", 520, 170)],
    "machine_25": [("beacon_amber", 790), ("sign_voltage", 330, 170)],
    "machine_26": [("beacon_amber", 110), ("sign_voltage", 420, 182), ("sign_voltage", 1050, 182), ("beacon_amber", 1700)],
    "security_26": [("beacon_red", 790)],
    "stairs_22": [("emergency_light", 660, 136)],
    "stairs_24": [("emergency_light", 660, 136)],
    "roof_access": [("beacon_red", 260)],
    "hall_25_south": [("led_board", 975, 146)],
    "hall_20_south": [("led_board", 1000, 146, {"text": "ALL RESIDENTS: REPORT TO THE CHECKPOINT. BRING AN ID. DO NOT RUN."})],
    "flat_pianist": [("rug_round", 826), ("table_side", 985), ("doormat", 1716)],
}
# place: {node: new picture}. It stays in the middle of where the old one was, on the same floor.
SWAP = {
    "apt_2601": {"SofaLux1": "sofa_corner"},
    "flat_rental": {"Sofa1": "sofa_corner"},
    "flat_nurse": {"Sofa1": "sofa_corner"},
    "apt_2204_up": {"Armchair1": "chair_round"},
    "flat_electrician": {"Armchair1": "chair_round"},
}
SCRIPTS = {"stash": "stash", "pixel_light": "pixel_light", "light_switch": "light_switch", "mirror": "mirror", "led_board": "led_board"}
# Old plants that stood still: how far they bend, and how much of the picture is the pot.
SWAYS = {"plant_big": (2.0, 0.34)}
BEHIND_ALL = ("rug_", "wall_", "stain_", "doormat", "posters_", "notes_", "prints_", "mirror_", "lamp_arc", "led_strip")


def number(x):
    return "%g" % x


def written(value, names, own):
    if isinstance(value, bool):
        return "true" if value else "false"
    if isinstance(value, (int, float)):
        return number(value) if isinstance(value, int) else (number(value) + (".0" if value == int(value) else ""))
    if isinstance(value, str):
        return json.dumps(value, ensure_ascii=False)
    if isinstance(value, list):
        return "PackedStringArray(%s)" % ", ".join(json.dumps(one) for one in value)
    if "xy" in value:
        return "Vector2(%s)" % ", ".join(number(x) for x in value["xy"])
    if "rgba" in value:
        return "Color(%s)" % ", ".join(number(x) for x in value["rgba"])
    if "to" in value:
        return 'NodePath("../%s")' % names[value["to"][3:]]
    if "tos" in value:
        return "Array[NodePath]([%s])" % ", ".join('NodePath("../%s")' % names[to[3:]] for to in value["tos"])
    if "art" in value:
        return 'ExtResource("%s")' % own("Texture2D", value["art"])
    raise ValueError(value)


def clean(text):
    text = re.sub(r'\[node name="Modern[^\n]*\n(?:(?!\[).*\n?)*', "", text)
    text = re.sub(r'\[sub_resource type="ShaderMaterial" id="modern_[^\n]*\n(?:(?!\[).*\n?)*', "", text)
    return re.sub(r'\[ext_resource [^\n]*id="modern_[^\n]*\n', "", text)


def dress(place, pieces):
    from PIL import Image
    file = HERE + "scenes/%s.tscn" % place
    text = clean(open(file).read())
    resources, materials = {}, []

    def own(kind, path):
        old = re.search(r'\[ext_resource type="%s"[^\n]*path="%s"[^\n]*id="([^"]+)"\]' % (kind, re.escape(path)), text)
        if old:
            return old[1]
        return resources.setdefault((kind, path), "modern_%d" % (len(resources) + 1))

    counts, behind, front = {}, "", ""
    for one in PUT.get(place, []):
        called, x, y, more = (list(one) + [None, None, {}][len(one) - 1:])[:4] if len(one) < 4 else one
        more = more or {}
        made = pieces[called]
        y = made["y"] if y is None else y
        counts[called] = counts.get(called, 0) + 1
        names = {part["n"]: "Modern%s%d" % (part["n"].rstrip("0123456789") if part["k"] == "Sprite2D" else "".join(w.title() for w in called.split("_")) + part["n"].rstrip("0123456789"), counts[called]) for part in made["nodes"]}
        nodes = ""
        for part in made["nodes"]:
            values = dict(part["p"])
            at = values.pop("position")["xy"]
            groups = ' groups=[%s]' % ", ".join('"%s"' % group for group in part["g"]) if part.get("g") else ""
            nodes += '[node name="%s" type="%s" parent="."%s]\n' % (names[part["n"]], "Sprite2D" if part["k"] == "Sprite2D" else "Node2D", groups)
            nodes += "visibility_layer = %d\n" % values.pop("visibility_layer", 1)
            if "material" in values:
                look = values.pop("material")
                materials.append('[sub_resource type="ShaderMaterial" id="modern_look_%d"]\nshader = ExtResource("%s")\n%s\n' % (len(materials) + 1, own("Shader", look["shader"]), "".join("shader_parameter/%s = %s\n" % (name, number(set_to)) for name, set_to in look["with"].items())))
                nodes += 'material = SubResource("modern_look_%d")\n' % len(materials)
            nodes += "position = Vector2(%s, %s)\n" % (number(round(x + at[0])), number(round(y + at[1])))
            if part["k"] != "Sprite2D":
                nodes += 'script = ExtResource("%s")\n' % own("Script", "res://scripts/%s.gd" % SCRIPTS[part["k"]])
                if part["k"] == "stash":
                    values.update(more)
                elif part["k"] == "pixel_light":
                    values.update({name: set_to for name, set_to in more.items() if name not in ("holds", "text")})
                elif part["k"] == "led_board":
                    values.update(more)
            for name, value in values.items():
                nodes += "%s = %s\n" % (name, written(value, names, own))
            nodes += "\n"
        if called.startswith(BEHIND_ALL):
            behind += nodes
        else:
            front += nodes
    for node, picture in SWAP.get(place, {}).items():
        block = re.search(r'\[node name="%s".*?(?=\n\[|\Z)' % node, text, re.S)[0]
        if "ModernSwap" in block or 'path="res://art/%s.png"' % picture in text and re.search(r'art/%s\.png" id="%s"' % (picture, re.search(r'texture = ExtResource\("([^"]+)"', block)[1]), text):
            continue
        old_id = re.search(r'texture = ExtResource\("([^"]+)"', block)[1]
        old = Image.open(HERE + re.search(r'path="res://([^"]+)" id="%s"' % old_id, text)[1]).size
        new = Image.open(HERE + "art/%s.png" % picture).size
        x, y = (float(part) for part in re.search(r"position = Vector2\(([^,]+), ([^)]+)\)", block).groups())
        fresh = re.sub(r'texture = ExtResource\("[^"]+"\)', 'texture = ExtResource("%s")' % ("swap_" + picture), block)
        fresh = re.sub(r"position = Vector2\([^)]+\)", "position = Vector2(%s, %s)" % (number(round(x + (old[0] - new[0]) / 2)), number(y + old[1] - new[1])), fresh)
        text = text.replace(block, fresh)
        at = text.index("[ext_resource")
        text = text[:at] + '[ext_resource type="Texture2D" path="res://art/%s.png" id="swap_%s"]\n' % (picture, picture) + text[at:]
    at = text.index("[ext_resource")
    text = text[:at] + "".join('[ext_resource type="%s" path="%s" id="%s"]\n' % (kind, path, called) for (kind, path), called in resources.items()) + text[at:]
    first = text.index("[node ")
    text = text[:first] + "".join(one + "\n" for one in materials) + text[first:]
    text = after(text, ["Wall"], behind)
    text = after(text, windows(text) or ["Wall"], front) if windows(text) else after(text, [last_of(behind)] if behind else ["Wall"], front)
    open(file, "w").write(text)


def last_of(nodes):
    return re.findall(r'\[node name="([^"]+)"', nodes)[-1]


def windows(text):
    """The pictures of windows and balcony doors."""
    ids = re.findall(r'path="res://art/(?:window|balcony)[^"]*" id="([^"]+)"', text)
    return [name for name, block in re.findall(r'\[node name="([^"]+)" type="Sprite2D"[^\n]*\n((?:(?!\[).*\n?)*)', text) if any('texture = ExtResource("%s")' % one in block for one in ids)]


def after(text, names, nodes):
    ends = [re.search(r'\[node name="%s"[^\n]*\n(?:(?!\[).*\n?)*' % re.escape(name), text).end() for name in names]
    return text[:max(ends)] + nodes + text[max(ends):]


def sway(file):
    """Gives every old plant in a scene the wind. What has it already is left alone."""
    text = open(file).read()
    changed = False
    for picture, (strength, still) in SWAYS.items():
        found = re.search(r'path="res://art/%s\.png" id="([^"]+)"' % picture, text)
        if not found:
            continue
        for block in re.findall(r'\[node [^\n]*type="Sprite2D"[^\n]*\n(?:(?!\[).*\n?)*', text):
            if 'texture = ExtResource("%s")' % found[1] not in block or "material = " in block:
                continue
            head, rest = block.split("\n", 1)
            text = text.replace(block, head[:-1] + ' groups=["plants"]]\nmaterial = SubResource("sway_%s")\n' % picture + rest)
            changed = True
        if changed and 'id="sway_%s"' % picture not in text:
            shader = re.search(r'type="Shader"[^\n]*path="res://shaders/sway\.gdshader"[^\n]*id="([^"]+)"', text)
            if not shader or shader[1].startswith("modern_"):  # those are taken out and put in again
                at = text.index("[ext_resource")
                text = text[:at] + '[ext_resource type="Shader" path="res://shaders/sway.gdshader" id="swaying"]\n' + text[at:]
            called = shader[1] if shader and not shader[1].startswith("modern_") else "swaying"
            at = text.index("[node ")
            text = text[:at] + '[sub_resource type="ShaderMaterial" id="sway_%s"]\nshader = ExtResource("%s")\nshader_parameter/strength = %s\nshader_parameter/still = %s\n\n' % (picture, called, strength, still) + text[at:]
    if changed:
        open(file, "w").write(text)
    return changed


if __name__ == "__main__":
    palette = {one["id"]: one for one in json.load(open(HERE + "maps/pieces.json"))["pieces"]}
    for place in sorted(set(PUT) | set(SWAP)):
        dress(place, palette)
    swaying = sum(sway(HERE + "scenes/" + file) for file in sorted(os.listdir(HERE + "scenes")) if file.endswith(".tscn"))
    print("%d places, %d pieces" % (len(PUT), sum(len(all_) for all_ in PUT.values())) + (", %d more with swaying plants" % swaying if swaying else ""))
