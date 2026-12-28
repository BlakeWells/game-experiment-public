extends Node
## Development only: makes maps/pieces.json, the palette of the map maker, out of the places of the game and the tables
## below. A thing is taken from the place where most of its parts are, without what was in it or what it said there. Run it again after new
## art: whatever stands in no table is called out by dev/catalogue.

const CATEGORIES := {
	doors = "Doors and ways", windows = "Windows and balcony", living = "Living room", bedroom = "Bedroom", kitchen = "Kitchen", bathroom = "Bathroom",
	office = "Office and computers", storage = "Storage and closets", hallway = "Hallway", roof = "Roof and outdoors", site = "Construction site", army = "Army", lights = "Lights and power",
	vents = "Vents and ducts", plants = "Plants", pictures = "Pictures and signs", notes = "Notes", clutter = "Clutter and trash", traces = "Blood and traces",
	bodies = "Bodies", dangers = "Dangers", items = "Items", markers = "Markers",
}

## Pictures by category. What can be used on them comes along by itself.
const ART := {
	living = "sofa sofa_lux armchair lounge_chair rocking_chair bean_bag pallet_sofa pool_bench coffee_table table_lux dining dining_small dining_lux chair bookcase shelf shelf_lux books display_case china_cabinet bar figure_shelf record_player tv_wall tv_stand tv_lux piano grand_piano guitar fireplace aquarium globe sculpture trophy tall_clock console vase treadmill weights weight_bench bike bike_stand heater portable_ac model_planes easel toy_corner spy_desk radio",
	bedroom = "bed bed_metal bed_red double_bed king_bed bunk_bed field_bed mattress crib nightstand nightstand_lux dresser child_desk sleeping_bag",
	kitchen = "kitchen kitchen_wood kitchen_white kitchen_green kitchen_lux kitchen_small island steel_counter fridge fridge_lux wine_fridge stove microwave pot_rack knife_wall spice_shelf",
	bathroom = "toilet shower bathtub tub_curtain tub_free sink vanity vanity_lux mirror bath_cabinet medicine_cabinet washer laundry_basket laundry_rack",
	office = "desk office_chair desk_student desk_lux gaming_desk battle_desk hacker_desk screen_wall guard_desk server_rack open_rack file_cabinet radio_desk radio_table sewing_desk test_bench",
	storage = "wardrobe wardrobe_old wardrobe_lux clothes_rack clothes_rack_fine coat_hooks coat_rack shoe_rack jacket ironing_board tool_shelf parts_shelf tool_wall workbench work_table wire_rack med_shelf med_trolley scrubs_rack police_rack fire_rack trap_shelf lockers gun_safe key_cabinet key_board crate_parts pipe_stack step_ladder sprayer can_hoard boiler pipes_wall",
	hallway = "vending fire_hose axe_case cleaning_cart pushchair wheelchair iv_stand wet_floor parcel parcel_stack suitcase barrier check_desk check_table cooler supply_crates barricade boards",
	roof = "air_unit water_tank mast helicopter fire_barrel",
	site = "site_scaffold site_toilet site_panes site_mixer site_barrow site_cement site_bricks site_skip site_plan_table site_table_saw site_drywall site_rebar site_insulation site_buckets site_gas_bottles site_hooks site_compressor site_cones site_rubble_pile site_plastic site_tarp_blue site_tarp_grey",
	army = "sandbags sandbags_low sandbags_short mg_nest ammo field_radio floodlight work_lamp mre_box footlocker kit_rack razor_wire",
	lights = "floor_lamp breaker fuse_wall house_battery cable_reel cable_nest loose_cables candles lamp",
	plants = "plant_big plant_stems fig_leaves dead_plant",
	pictures = "paintings art_big art_tall map_wall world_map route_map photo_line photo_wall fire_photos case_board notices_wall specimen_board lift_notice exit_sign",
	clutter = "boxes burst_case rubbish_bag rubbish trash bin pizza_stack can_tower empty_bottles papers glass_shards lost_shoe rubble rubble_few ceiling_sag ceiling_slab plastic_sheet chair_wedge",
	traces = "hand_marks blood_pool hand_slide hand_prints_many hand_low blood_spray blood_burst blood_cast_off blood_slump blood_runs blood_claws blood_pool_small blood_pools_joined blood_pool_dragged blood_heels blood_drops blood_soles blood_pool_old blood_hit_1 blood_hit_2 blood_hit_3 blood_blown_1 blood_blown_2 blood_blown_3 blood_fan_1 blood_fan_2 nest its_ooze its_spikes its_wire ceiling_hole",
	doors = "escape_gate",
}
## Names that say more than those in Things, or stand in no table there.
const CALLED := {
	"site_scaffold": "Scaffold", "site_toilet": "Portable toilet", "site_panes": "New windows on a frame", "site_mixer": "Cement mixer", "site_barrow": "Wheelbarrow", "site_cement": "Bags of cement", "site_bricks": "Pallet of bricks", "site_skip": "Rubble skip",
	"site_plan_table": "Table with building plans", "site_table_saw": "Table saw", "site_drywall": "Stack of plasterboard", "site_rebar": "Bundle of steel bars", "site_insulation": "Rolls of insulation", "site_buckets": "Paint buckets", "site_gas_bottles": "Gas bottles", "site_hooks": "Helmets and vests on hooks",
	"site_compressor": "Air compressor", "site_cones": "Traffic cones with a bar", "site_rubble_pile": "Pile of rubble with steel", "site_plastic": "Hanging plastic sheet", "site_tarp_blue": "Hanging tarp, blue", "site_tarp_grey": "Hanging tarp, torn",
	"sofa": "Sofa, green", "desk": "Desk with a computer", "dining_lux": "Long table with chairs", "dining_small": "Small table with chairs", "dining": "Dining table with a chair", "table_lux": "Low stone table", "chair": "Camping chair", "shelf_lux": "Large shelf",
	"tv_wall": "Television, white stand", "tv_stand": "Television, wooden stand", "tv_lux": "Television, large", "bed": "Bed, dark blanket", "bed_metal": "Bed, metal", "bed_red": "Bed, red blanket", "king_bed": "Huge bed",
	"nightstand_lux": "Nightstand, light wood", "nightstand": "Nightstand with a drawer", "kitchen": "Kitchen, dark", "kitchen_wood": "Kitchen, wood", "kitchen_white": "Kitchen, white", "kitchen_green": "Kitchen, green", "kitchen_lux": "Kitchen, black and gold",
	"fridge_lux": "Fridge, large", "stove": "Stove", "sink": "Washbasin", "vanity": "Washbasin with a mirror", "vanity_lux": "Double washbasin with a mirror", "bathtub": "Bathtub with a shower", "tub_curtain": "Bathtub with a curtain", "tub_free": "Bathtub on its own",
	"desk_student": "Desk with a shelf", "desk_lux": "Desk, walnut", "gaming_desk": "Desk with a screen", "battle_desk": "Desk with two screens", "hacker_desk": "Desk with three small screens", "guard_desk": "Guard's desk with monitors", "screen_wall": "Wall of screens", "server_rack": "Server rack, closed", "open_rack": "Server rack, open",
	"wardrobe": "Wardrobe, plain", "wardrobe_lux": "Wardrobe, open", "clothes_rack_fine": "Clothes rack, fine", "coat_rack": "Hooks with bags and tools", "jacket": "Suit jacket on a hook", "laundry_rack": "Drying rack", "test_bench": "Electrician's bench", "bike_stand": "Bicycle", "bike": "Exercise bike",
	"check_table": "Table with a blood test", "barricade": "Heap of furniture", "boards": "Boards nailed up", "helicopter": "Helicopter, only a picture", "fire_barrel": "Fire barrel", "sandbags": "Sandbags, high", "sandbags_low": "Sandbags, low", "sandbags_short": "Sandbags, short", "mre_box": "Box of rations", "chair_wedge": "Chair to push under a handle",
	"plant_big": "Large plant", "plant_stems": "Dry plant in a pot", "fig_leaves": "Fig tree", "paintings": "Family pictures", "art_big": "Painting, landscape", "art_tall": "Painting, tall", "map_wall": "Board with a map", "photo_line": "Photos on a string", "lift_notice": "Notice, out of order", "exit_sign": "Exit sign",
	"boxes": "Moving boxes", "burst_case": "Open suitcase", "rubbish": "Heap of rubbish bags", "trash": "Overflowing bin", "empty_bottles": "Empty bottles", "papers": "Papers on the floor", "glass_shards": "Broken glass, only a picture", "rubble": "Rubble", "rubble_few": "A little rubble", "ceiling_sag": "Sagging ceiling", "ceiling_slab": "Piece of ceiling", "ceiling_hole": "Hole in the ceiling",
	"its_ooze": "Black slime", "its_spikes": "Bone spikes, only a picture", "its_wire": "Wire of sinew, only a picture", "blood_pool": "Pool of blood", "hand_slide": "Hand dragged along a wall", "hand_prints_many": "Many hand prints", "hand_low": "Hand that slid to the floor", "blood_spray": "Arc of blood on a wall", "blood_burst": "Burst of blood on a wall", "blood_cast_off": "Flung drops on a wall", "blood_slump": "Smear down a wall", "blood_runs": "Blood running from the ceiling", "blood_claws": "Long fingers through blood", "blood_pool_small": "Small pool of blood", "blood_pools_joined": "Pools that ran together", "blood_pool_dragged": "Pool, somebody was dragged off", "blood_heels": "Tracks of dragged heels", "blood_drops": "Trail of drops", "blood_soles": "Bloody footprints", "blood_pool_old": "Old, dried pool", "blood_hit_1": "Spatter from a bullet, one", "blood_hit_2": "Spatter from a bullet, two", "blood_hit_3": "Spatter from a bullet, three", "blood_blown_1": "Blown against a wall, one", "blood_blown_2": "Blown against a wall, two", "blood_blown_3": "Blown against a wall, three", "blood_fan_1": "Fan of blood on the floor, one", "blood_fan_2": "Fan of blood on the floor, two", "radio": "Radio", "mast": "Radio mast", "lamp": "Ceiling tube without light", "escape_gate": "Steel gate, only a picture", "door_straps": "Door to the roof, sealed with straps", "field_bed": "Field bed", "work_lamp": "Work lamp on a stand", "mg_nest": "Machine gun", "spy_desk": "Tracking device", "suitcase": "Suitcase", "step_ladder": "Step ladder", "bin": "Bin", "glass": "Glass",
}
## More words to find a thing by.
const TAGS := {
	"sofa": "couch seat", "sofa_lux": "couch white", "armchair": "seat", "fridge": "refrigerator food", "stove": "oven cook", "microwave": "cook heat", "toilet": "wc", "sink": "tap water", "washer": "laundry", "tv_wall": "tv screen", "tv_stand": "tv screen", "tv_lux": "tv screen", "heater": "warm radiator", "portable_ac": "cold cooler",
	"radio_table": "handset", "bin": "trash garbage", "rubbish_bag": "trash garbage", "rubbish": "trash garbage", "trash": "garbage", "boxes": "cardboard", "sandbags": "wall cover", "hand_marks": "blood", "nest": "mimic lair", "its_ooze": "mimic father", "wardrobe": "closet clothes", "wardrobe_old": "closet clothes", "wardrobe_lux": "closet clothes", "lockers": "metal cabinet",
	"iv_stand": "hospital", "wheelchair": "hospital", "med_trolley": "hospital medicine", "med_shelf": "hospital medicine", "medicine_cabinet": "hospital", "fire_rack": "firefighter", "police_rack": "police", "gun_safe": "weapon police", "exit_sign": "stairs green", "bookcase": "books library", "weights": "gym", "weight_bench": "gym", "treadmill": "gym", "bike": "gym",
}
## Where a thing is taken from when not the place with most of its parts is right.
const FROM := {
	"lounge_chair": "flat_guard LoungeChair1", "armchair": "apt_2508 Armchair1", "sofa_lux": "apt_2602 SofaLux1", "air_unit": "roof Unit1", "dining": "apt_2404 Dining1", "fridge": "apt_2401 Fridge", "exit_sign": "hallway ExitSign1", "blood_pool": "hallway BloodPool", "kitchen_white": "apt_2403 Kitchen1", "mast": "roof Mast", "microwave": "apt_2408 MicrowaveBox1", "lamp": "",
	"parcel_stack": "flat_courier ParcelStack1", "suitcase": "flat_pilot Suitcase1", "desk": "office_apartment Desk", "shelf": "apt_2406 Shelf1", "nightstand": "apt_2504 Nightstand1", "ceiling_sag": "", "ceiling_slab": "", "rubble_few": "flat_firefighter RubbleFew1", "rubble": "apt_2406 Rubble1", "chair_wedge": "", "barricade": "",
}
## Working things that are not told apart by their picture: [id, name, category, more words, place, one of its nodes].
const MORE := [
	["door_inside", "Front door, from inside", "doors", "exit leave flat", "apt_2401", "FrontDoor"],
	["door_inside_broken", "Broken front door, from inside", "doors", "exit leave flat", "apt_2406", "FrontDoor"],
	["door_wedged", "Front door with a chair under the handle, from inside", "doors", "exit leave blocked", "apt_2507", "FrontDoor"],
	["door_hall", "Door to a flat, open to all", "doors", "room apartment", "hall_23_east", "DoorWash"],
	["door_hall_locked", "Door to a flat, locked", "doors", "room apartment lock pick key", "hall_23_east", "Door2306"],
	["door_hall_broken", "Door to a flat, broken", "doors", "room apartment", "hall_24_east", "Door2406"],
	["door_stairs", "Fire door to the stairs", "doors", "stairwell way exit", "hall_23_south", "Stairs1"],
	["door_stairs_out", "Fire door out of the stairs", "doors", "stairwell way exit", "stairs_23", "Door"],
	["door_electric", "Fire door with an electric lock", "doors", "stairwell way power", "hall_24_south", "Exit"],
	["door_roof", "Door to the roof", "doors", "way outside", "roof", "Door"],
	["door_room", "Door between rooms, swings left", "doors", "inner wall", "office_apartment", "BathroomDoor"],
	["door_room_slides", "Door between rooms, slides", "doors", "inner wall", "apt_2401", "InnerDoor1"],
	["closet_door_inside", "Closet door, from inside", "doors", "exit way", "apt_2401_closet", "ExitDoor"],
	["closet", "Closet to hide in", "storage", "hide clothes wardrobe small room", "apt_2401", "Closet1"],
	["niche", "Niche to hide in", "hallway", "hide dark wall", "hall_23_east", "Niche1"],
	["stairs_up", "Stairs up inside a flat", "doors", "storey floor way", "apt_2601", "Stairs"],
	["stairs_down", "Stairs down inside a flat", "doors", "storey floor way", "apt_2601_up", "Stairs"],
	["lift", "Elevator", "doors", "lift way", "hallway", "LookLift"],
	["gate", "Steel gate across a hall", "doors", "bars lock", "hallway", "Gate"],
	["security_gate", "Security gate across a hall", "doors", "bars lock key card", "hall_23_south", "SecurityGate1"],
	["shutter", "Fire shutter across a hall", "doors", "steel power", "hall_25_south", "Shutter"],
	["stairs_heap", "Furniture that blocks the stairs down", "doors", "barricade pile two days", "stairs_21", "stair_heap"],
	["stairs_chain", "Chain across the stairs up", "doors", "lock padlock", "stairs_25", "stair_gate"],
	["escape_gate_works", "Gate of the fire escape", "doors", "lock steel", "escape_25", "EscapeGate"],
	["blockade", "Piled up furniture across a hall", "doors", "axe blocked barricade", "hallway", "Blockade"],
	["hoarding", "Plywood partition to break down", "site", "wall wood crowbar kick", "site_west", "Hoarding"],
	["floor_gap", "Gap in the floor with a beam", "site", "hole boards crouch", "site_north", "Gap"],
	["door_card", "Door to the roof, with a card lock", "doors", "keycard reader police", "roof_access", "RoofDoor"],
	["low_gap", "Fallen ceiling to crawl under", "doors", "crouch rubble hall", "hall_23_west", "LowGap"],
	["weak_wall", "Thin wall that an axe breaks", "doors", "hole secret", "apt_2502", "WallHole"],
	["army_rope", "Rope of the soldiers", "army", "way roof window", "hall_26_north", "WindowRope"],
	["window", "Window with blinds", "windows", "glass daylight", "apt_2403", "Blinds1"],
	["window_bare", "Window without blinds", "windows", "glass daylight", "apt_2406", "Window1"],
	["window_slit", "Small high window", "windows", "glass slit bathroom", "apt_2404", "Slit"],
	["window_hall", "Large hall window", "windows", "glass daylight", "hall_26_north", "DayWindow"],
	["balcony", "Balcony door with blinds", "windows", "glass outside railing", "apt_2401", "BalconyRail"],
	["escape_window", "Window to the fire escape", "windows", "way outside climb", "apt_2406", "EscapeRail"],
	["escape_in", "Way in from the fire escape", "windows", "outside climb", "escape_23", "ClimbIn"],
	["vent", "Vent with a grille", "vents", "duct crawl", "apt_2401", "VentGrille1"],
	["vent_duct", "Grille inside a duct", "vents", "duct crawl way out", "duct_23", "Grille_apt_2304"],
	["shaft", "Shaft in the ceiling", "vents", "duct rope drop", "apt_2403", "Shaft"],
	["duct_drop", "Shaft down inside a duct", "vents", "drop hole", "duct_24", "Drop_apt_2304"],
	["duct_riser", "Shaft up inside a duct", "vents", "rope floor", "duct_23_south", "Riser"],
	["duct_riser_top", "Shaft down to the duct below", "vents", "rope floor", "duct_24_south", "Riser"],
	["high_vent", "Grille too high to reach", "vents", "hook rope stairs", "stairs_26", "HighGrille"],
	["high_vent_top", "Hole in the floor with a rope", "vents", "hook rope stairs", "site_west", "DownVent"],
	["junction_box", "Junction box for a spark plug", "lights", "power electricity", "hall_23_east", "JunctionBox"],
	["generator", "Generator", "lights", "power electricity machine", "machine_room", "Generator"],
	["switch", "Light switch on the wall", "lights", "lamp", "apt_2401", "Switch1"],
	["outlet", "Outlet", "lights", "socket power plug", "apt_2401", "Outlet1"],
	["alarm_lamp", "Alarm lamp", "lights", "red", "hall_23_east", "AlarmLamp1"],
	["bulkhead", "Small wall lamp", "lights", "stairs", "stairs_23", "BulkheadUp"],
	["hall_lamp", "Ceiling tube", "lights", "hall lamp white", "hall_23_east", "Lamp1"],
	["ceiling_lamp", "Ceiling lamp, warm", "lights", "flat room", "apt_2401", "Lamp3"],
	["intercom", "Intercom", "hallway", "talk door", "apt_2401", "Intercom"],
	["safe", "Safe with a code", "storage", "lock money", "apt_2508", "Safe1"],
	["laptop", "Laptop", "office", "computer mail", "apt_2401", "Laptop1"],
	["padded_wall", "Closet walls to line with sheets", "storage", "quiet sound", "apt_2401_closet", "Walls"],
	["camera", "Security camera", "office", "watch wall", "hall_23_east", "Camera1"],
	["note", "Note on the wall", "notes", "paper read letter", "apt_2401", "Note1"],
	["look", "Something to look at", "markers", "words text describe", "apt_2406", "Look2"],
	["tripwire", "Tripwire with cans", "dangers", "trap noise", "hallway", "Tripwire"],
	["loose_ceiling", "Ceiling that comes down", "dangers", "trap rubble", "hallway", "LooseCeiling"],
	["live_water", "Water with a live cable", "dangers", "shock electric", "hall_23_east", "Water1"],
	["broken_glass", "Broken glass that cuts", "dangers", "shards noise", "hall_23_north", "Glass1"],
	["body", "Body in a white shirt", "bodies", "corpse dead search", "hallway", "Body"],
	["landing_place", "Helicopter of the soldiers", "roof", "landing rescue", "roof", "Helicopter"],
	["sign_text", "Small words on a wall", "pictures", "sign number letters", "duct_23", "SignRight"],
	["sofa_table_tv", "Shelf with a small television and books", "living", "tv screen", "office_apartment", "Shelf"],
	["nightstand_lamp", "Nightstand with a lamp", "bedroom", "light drawer", "office_apartment", "Nightstand"],
	["fridge_opens", "Fridge that opens", "kitchen", "refrigerator food light", "office_apartment", "Fridge"],
]
## Bodies by their picture, all with pockets to search.
const BODIES := {
	"corpse_ellen": "Body of an old woman", "dead_conner": "Body of a soldier, black gear", "dead_james": "Body of a soldier, medic", "dead_pilot": "Body of the pilot", "dead_james_bare": "Body of a soldier, undressed, brown hair", "dead_conner_bare": "Body of a soldier, undressed, fair hair", "dead_pilot_bare": "Body of the pilot, undressed", "down_pilot": "Pilot, lying down",
	"dead_convert_chef": "Dead convert, chef", "dead_convert_courier": "Dead convert, courier", "dead_convert_electrician": "Dead convert, electrician", "dead_convert_firefighter": "Dead convert, firefighter", "dead_convert_gamer": "Dead convert, gamer", "dead_convert_guard": "Dead convert, night guard",
	"dead_convert_hacker": "Dead convert, hacker", "dead_convert_maintenance": "Dead convert, maintenance", "dead_convert_nurse": "Dead convert, nurse", "dead_convert_office": "Dead convert, office worker", "dead_convert_pest": "Dead convert, pest control", "dead_convert_pilot": "Dead convert, pilot",
	"dead_convert_police": "Dead convert, police officer", "dead_convert_retired": "Dead convert, retired", "dead_convert_soldier": "Dead convert, soldier", "dead_convert_unemployed": "Dead convert, unemployed",
}
## Lamps in other colors: [id, name, made from, color of the light, energy, flicker].
const LAMPS := [
	["ceiling_lamp_white", "Ceiling lamp, white", "ceiling_lamp", "f2f7ff", 1.0, 0.0], ["ceiling_lamp_cold", "Ceiling lamp, cold", "ceiling_lamp", "dbf7ff", 1.0, 0.2], ["ceiling_lamp_dim", "Ceiling lamp, dim", "ceiling_lamp", "ffb870", 0.55, 0.0],
	["ceiling_lamp_flickers", "Ceiling lamp, flickers", "ceiling_lamp", "ffdba8", 0.85, 0.7], ["ceiling_lamp_red", "Ceiling lamp, red", "ceiling_lamp", "ff4d38", 0.7, 0.0], ["ceiling_lamp_green", "Ceiling lamp, green", "ceiling_lamp", "8dffb0", 0.7, 0.0], ["ceiling_lamp_blue", "Ceiling lamp, blue", "ceiling_lamp", "6fa8ff", 0.75, 0.0],
	["hall_lamp_warm", "Ceiling tube, warm", "hall_lamp", "ffcc8c", 0.8, 0.0], ["hall_lamp_flickers", "Ceiling tube, flickers", "hall_lamp", "fffff2", 0.8, 0.6], ["hall_lamp_red", "Ceiling tube, red", "hall_lamp", "ff4d38", 0.7, 0.2],
]
## Light without anything that it comes from: [id, name, kind of light, color, reach].
const LIGHTS := [
	["light", "Light from above, no lamp", 0, "fffff2", 330.0], ["glow", "Soft glow, white", 1, "d9efff", 40.0], ["glow_warm", "Soft glow, warm", 1, "ff9e4d", 40.0], ["glow_red", "Soft glow, red", 1, "ff4030", 40.0], ["glow_green", "Soft glow, green", 1, "33d98c", 40.0], ["glow_blue", "Soft glow, blue", 1, "4d99ff", 40.0],
	["door_gap", "Light under a door", 2, "ffad5c", 265.0],
]
## Lamps that stand on something and can be carried off.
const TABLE_LAMPS := {"lamp_night": "Bedside lamp", "lamp_globe": "Bedside lamp, glass", "lamp_desk": "Desk lamp", "lamp_child": "Small red lamp", "lamp_radio": "Desk lamp with tape"}
const SPOTS := [["start", "Where the game begins", "StartHere", "player bed"], ["arrive", "Spot to arrive at", "Arrive", "way door"], ["way_in", "Spot behind the front door", "WayIn", "way door"], ["from_left", "Spot when coming from the left", "FromLeft", "way hall"], ["from_right", "Spot when coming from the right", "FromRight", "way hall"]]

## No place of the game has this one any more, but maps may.
const STRAPS := '{"id":"door_straps","label":"Door to the roof, sealed with straps","category":"doors","tags":"","rests":"floor","y":294.0,"size":[84.0,182.0],"nodes":[{"n":"DoorPic","k":"Sprite2D","p":{"position":{"xy":[-38.0,-162.0]},"texture":{"art":"res://art/stair_door.png"},"centered":false}},{"n":"Straps","k":"Sprite2D","p":{"position":{"xy":[-42.0,-164.0]},"texture":{"art":"res://art/door_straps.png"},"centered":false}},{"n":"RoofDoor","k":"roof_door","p":{"position":{"xy":[0.0,-94.0]},"straps":{"to":"../Straps"},"where":"Go out onto the roof","label_at":{"xy":[0.0,-50.0]},"mark_at":{"xy":[0.0,10.0]},"grab":{"xy":[42.0,84.0]}}},{"n":"FromRoof","k":"Marker2D","p":{"position":{"xy":[0.0,22.0]}}},{"n":"ExitSign","k":"Sprite2D","p":{"position":{"xy":[-9.0,-182.0]},"texture":{"art":"res://art/exit_sign.png"},"centered":false}},{"n":"Glow","k":"pixel_light","p":{"position":{"xy":[0.0,-175.0]},"kind":1,"color":{"rgba":[0.85,0.2,0.14,1.0]},"energy":0.6,"reach":40.0,"needs_power":false}}]}'

## Pictures that are no things to put down, and why.
const LEFT_OUT := {
	"drawn by the door or the partition itself": "card_reader site_ply_down",
	"painted by the wall tool": "wall_* apartment_wall hallway_wall", "front of a stairwell, comes with it": "front_*", "city outside the windows": "city_*", "sheet with movements": "mimic soldier_* refugee_*",
	"screen of a computer": "desk_icons wallpaper wallpaper_wide", "letters": "pixel_font", "seen while flying": "helicopter_big", "held in the hand": "p12", "close view": "mimic_face", "how a bed looks without sheets, see its sheets": "*_bare1 *_bare2",
	"how something looks after it was changed in the game": "door_cracked vent_blocked fridge_open tripwire_down intercom_broken junction_box_empty chain flare_lit vending_shine", "side of a building, only for the balcony": "balcony", "the same picture as dead_plant": "dead_convert_plant",
}

## Kinds of things by themselves: what they are called, where they are listed, their sign, or the picture they draw.
const KINDS := {
	pixel_light = ["Light", "lights", "lamp", ""], litter = ["Litter", "clutter", "", ""], Marker2D = ["Spot", "markers", "spot", ""], stash = ["Hidden place with things", "storage", "box", ""], outlet = ["Outlet", "lights", "plate", ""], light_switch = ["Light switch", "lights", "plate", ""],
	pixel_text = ["Words on a wall", "pictures", "text", ""], side_door = ["Door between rooms", "doors", "door", ""], window_light = ["Window", "windows", "window", ""], window_blinds = ["Blinds", "windows", "window", ""], vent = ["Vent", "vents", "way", "vent"], faucet = ["Tap", "bathroom", "water", ""],
	look_at = ["Something to look at", "markers", "eye", ""], room_door = ["Way to another place", "doors", "way", ""], locked_door = ["Locked way to another place", "doors", "way", ""], bed = ["Place to sleep", "bedroom", "box", ""], intercom = ["Intercom", "hallway", "plate", "intercom"], shower = ["Shower", "bathroom", "water", ""],
	toilet = ["Toilet", "bathroom", "water", ""], closet = ["Place to hide", "storage", "door", ""], note = ["Note", "notes", "text", ""], balcony_door = ["Balcony door", "windows", "door", ""], mirror = ["Mirror", "bathroom", "window", ""], barricade = ["Boards", "doors", "box", "boards"], laptop = ["Laptop", "office", "text", "laptop"], stove = ["Stove", "kitchen", "box", ""],
	weak_wall = ["Thin wall that an axe breaks", "doors", "danger", ""], closet_exit = ["Closet door, from inside", "doors", "door", "closet_door"], padded_wall = ["Walls to line with sheets", "storage", "box", ""], junction_box = ["Junction box", "lights", "plate", "junction_box"], wall_camera = ["Security camera", "office", "eye", "wall_camera"], television = ["Television", "living", "window", ""], microwave = ["Microwave", "kitchen", "box", "microwave"],
	slit_window = ["Small high window", "windows", "window", ""], escape_window = ["Window to climb through", "windows", "window", ""], bin = ["Bin", "clutter", "box", "bin"], duct_riser = ["Shaft between two ducts", "vents", "way", ""], inner_stairs = ["Stairs inside a flat", "doors", "way", ""], lift = ["Elevator", "doors", "door", ""], broken_glass = ["Broken glass that cuts", "dangers", "danger", "glass_shards"],
	books = ["Books", "living", "text", "books"], washing_machine = ["Washing machine", "bathroom", "water", ""], card_door = ["Steel door with a card reader", "doors", "way", ""], camera_wall = ["Wall of screens, shows cameras", "office", "box", ""], hoarding = ["Plywood partition to break down", "site", "door", ""], floor_gap = ["Gap in the floor with a beam", "site", "danger", ""], low_gap = ["Fallen ceiling to crawl under", "doors", "danger", ""], shaft = ["Shaft in the ceiling", "vents", "way", "shaft"], live_water = ["Water with a live cable", "dangers", "danger", ""], safe = ["Safe", "storage", "box", "safe"], generator = ["Generator", "lights", "box", "generator"], corpse = ["Pockets of a body", "bodies", "box", ""],
	army_rope = ["Rope of the soldiers", "army", "way", ""], security_gate = ["Security gate", "doors", "door", ""], roof_door = ["Door to the roof", "doors", "door", ""], high_vent = ["Grille too high to reach", "vents", "way", "vent"], stair_heap = ["Furniture on the stairs, two days of work", "doors", "box", "barricade"], stair_gate = ["Gate before the stairs", "doors", "door", ""], wedged_door = ["Door with something against it", "doors", "door", ""], door_gap_shine = ["Light under a door", "lights", "strip", ""],
	broken_machine = ["Broken machine", "hallway", "box", ""], tripwire = ["Tripwire", "dangers", "danger", "tripwire"], loose_ceiling = ["Ceiling that comes down", "dangers", "danger", "ceiling_sag"], gate = ["Steel gate", "doors", "door", ""], drying_pool = ["Pool of blood", "traces", "", "blood_pool"], blockade = ["Piled up furniture", "doors", "box", "barricade"], shutter = ["Fire shutter", "doors", "door", ""], exit_door = ["Door with an electric lock", "doors", "door", ""],
	helicopter = ["Helicopter", "roof", "box", "helicopter"], computer_desk = ["Computer", "office", "text", ""], swap_prop = ["Door that opens", "kitchen", "door", ""], hook = ["Something hanging", "storage", "box", ""], radio = ["Radio", "living", "box", "radio"], ColorRect = ["Colored bar", "pictures", "", ""], Sprite2D = ["Picture", "pictures", "", ""], Node2D = ["Group", "markers", "", ""], alarm_panel = ["Alarm panel", "hallway", "plate", "alarm_panel"],
}

## What can be changed on each kind: its name, how it is shown, and the choices. `any` holds for all of them.
const PROPERTIES := {
	any = {
		text = ["Words", "long"], what = ["What it is called", "text"], holds = ["What is in it", "items", "items"], leads_to = ["Leads to", "place"], arrive_at = ["Arrives at", "spot"], where = ["What it says", "text"], pins = ["Pins in the lock, 0 cannot be picked", "number"], sturdy = ["Kicks it takes, 0 cannot be kicked in", "number"], locked = ["Locked", "yes"],
		minutes = ["Minutes of chopping", "number"], half = ["Half its width", "number"], notice = ["Said when it is seen", "text"], lines = ["What is said, one after the other", "list"], verb = ["What it says", "text"],
	},
	pixel_light = {kind = ["Kind of light", "choice", [[0, "Lamp, shines down"], [1, "Soft glow"], [2, "Gap under a door"], [3, "Work lamp, shines to both sides"]]], color = ["Color", "color"], energy = ["How bright", "number"], reach = ["How far it reaches", "number"], spread = ["How wide it shines", "number"], tilt = ["Work lamp: how far to the side it points", "number"], sides = ["Work lamp: how bright to the left and right", "size"], halo = ["Haze around it", "number"], width = ["Width of the gap", "number"], switched_on = ["On", "yes"], needs_power = ["Needs power", "yes"], flicker = ["Flickers, 0 is steady", "number"], someone_outside = ["Somebody stands behind it", "yes"]},
	ColorRect = {color = ["Color", "color"]},
	Sprite2D = {modulate = ["Tint", "color"], flip_h = ["Mirrored", "yes"], rotation = ["Turned", "number"], scale = ["Size", "size"], z_index = ["In front of others", "number"], visible = ["Visible", "yes"]},
	drying_pool = {modulate = ["Tint", "color"]},
	litter = {kind = ["What it is", "choice", "litter"]},
	stash = {on_floor = ["Lies there in the open", "yes"]},
	corpse = {fresh = ["Not eaten from yet", "yes"]},
	light_switch = {lights = ["Lamps it switches", "lights"], on_wall = ["Shows a switch on the wall", "yes"]},
	pixel_text = {text = ["Words", "text"], color = ["Color", "color"], pixel_size = ["Size of the letters", "number"]},
	side_door = {is_open = ["Open", "yes"], side = ["Opens", "choice", [[-1, "To the left"], [1, "To the right"], [0, "Slides into the wall"]]]},
	window_light = {open = ["Light let in, 0 to 1", "number"]},
	window_blinds = {raised = ["Blinds up", "yes"]},
	slit_window = {is_open = ["Open", "yes"]},
	vent = {kind = ["How it is closed", "choice", [["open", "Open"], ["loose", "Loose, can be kicked in"], ["tight", "Screwed on"], ["blocked", "Welded shut"], ["drop", "Shaft down"]]]},
	faucet = {own_water = ["Runs without the mains", "yes"]},
	intercom = {broken = ["Broken", "yes"]},
	note = {title = ["Title", "text"], kind = ["Paper", "choice", [[0, "Sticky note"], [1, "Letter"], [2, "Receipt"]]], pinned = ["On a wall or table", "yes"]},
	bed = {sheets = ["Sheets on it, 0 to 2", "number"], quality = ["How well one sleeps, 0 to 1", "number"]},
	closet = {bare = ["Only a niche, without doors", "yes"]},
	locked_door = {key = ["Item that opens it", "choice", "items or none"], locked_line = ["Said when it is locked", "text"]},
	card_door = {card = ["Card that opens it", "choice", "items or none"], shuts_itself = ["Falls shut again", "yes"], locked_line = ["Said when it is locked", "text"]},
	camera_wall = {net = ["Which cameras", "choice", [["cctv_26", "Floors 25 and 26"], ["cctv_20", "Floor 20"]]]},
	laptop = {owner_name = ["Whose it is", "text"], password = ["Password, empty opens at once", "text"], hint = ["Hint for the password", "text"], mails = ["Mails: from, subject and text, with | between", "list"], files = ["Files: title and text, with | between", "list"], cameras = ["Shows the cameras", "yes"], camera_places = ["Places of its cameras", "list"], needs_power = ["Needs power", "yes"]},
	junction_box = {plug = ["Works and is on", "yes"]},
	wall_camera = {camera_name = ["Name of the camera", "text"], broken = ["Broken", "yes"]},
	safe = {code = ["Code of four numbers", "text"]},
	books = {titles = ["Titles", "list"], own_look = ["Draws three books", "yes"]},
	broken_machine = {holds = ["What is still in it", "choice", "items or none"]},
	swap_prop = {line = ["Said when it is opened", "text"]},
	hook = {item = ["What hangs there", "choice", "items"]},
	stair_gate = {look = ["Looks like", "choice", [["chain", "A chain"], ["gate", "A steel gate"]]], clears = ["What it closes", "choice", [["chained", "Stairs to floor 26"], ["escape_shut", "Fire escape"]]], key = ["Item that opens it", "choice", "items or none"]},
	roof_door = {kept_by = ["What holds it shut", "choice", [["straps", "Steel straps, for a crowbar"], ["card", "A card lock"]]]},
	weak_wall = {twin_place = ["Place behind the wall", "place"]},
	padded_wall = {most = ["Sheets it takes", "number"], wide = ["Width", "number"]},
	barricade = {holds = ["Minutes it holds", "number"]},
	television = {has_case = ["Draws a small set", "yes"]},
	shower = {is_bath = ["A bath", "yes"]},
	inner_stairs = {rise = ["How high it goes", "number"]},
}

var _places := {}
var _found := {}
var _out := {categories = [], pieces = [], left_out = {}, kinds = {}, properties = {}}


func _ready() -> void:
	for file in DirAccess.get_files_at("res://scenes"):
		var level := (load("res://scenes/" + file) as PackedScene).instantiate()
		if level is Level:
			var data := MapCodec.take(level)
			MapCatalogue.group(data)
			_places[file.get_basename()] = data
			_note_down(file.get_basename(), data)
		level.free()
	for id: String in CATEGORIES:
		_out.categories.append({id = id, label = CATEGORIES[id]})
	for category: String in ART:
		for art: String in (ART[category] as String).split(" "):
			_add_art(art, category)
	for one: Array in MORE:
		var parts := _parts(one[4], one[5])
		if parts.is_empty():
			print("WRONG no ", one)
			continue
		_add(one[0], one[1], one[2], one[3], parts)
	_add_bodies()
	_add_lights()
	_add_things()
	for reason: String in LEFT_OUT:
		for name: String in (LEFT_OUT[reason] as String).split(" "):
			_out.left_out[name] = reason
	for kind: String in KINDS:
		_out.kinds[kind] = {label = KINDS[kind][0], category = KINDS[kind][1], symbol = KINDS[kind][2], art = KINDS[kind][3]}
	for kind: String in PROPERTIES:
		_out.properties[kind] = {}
		for called: String in PROPERTIES[kind]:
			var one: Array = PROPERTIES[kind][called]
			var about := {label = one[0], shown = one[1]}
			if one.size() > 2:
				about.choices = one[2].map(func(two: Array) -> Dictionary: return {value = two[0], label = two[1]}) if one[2] is Array else one[2]
			_out.properties[kind][called] = about
	_out.pieces.append(JSON.parse_string(STRAPS))
	var order := CATEGORIES.keys()
	_out.pieces.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.label < b.label if a.category == b.category else order.find(a.category) < order.find(b.category))
	var file := FileAccess.open("res://maps/pieces.json", FileAccess.WRITE)
	var lines := PackedStringArray()
	for one: Dictionary in _out.pieces: # one line each, so that a change is easy to see
		lines.append(JSON.stringify(one, "", false))
	var pieces := ",\n".join(lines)
	_out.erase("pieces")
	file.store_string(JSON.stringify(_out, "", false).trim_suffix("}") + ",\"pieces\":[\n" + pieces + "\n]}\n")
	print("%d pieces" % lines.size())
	get_tree().quit()


## Remembers where each picture has the most parts around it.
func _note_down(place: String, data: Dictionary) -> void:
	for one: Dictionary in data.nodes:
		var art := MapCatalogue.art_of(one)
		if art and one.of == one.n and not one.has("in"):
			var much := _useful(MapCatalogue.parts_of(data, one.of)).size()
			if not _found.has(art) or much > _found[art][2]:
				_found[art] = [place, one.n, much]


## What was only said about this one stays behind, and so does what stands on it for itself.
func _useful(parts: Array) -> Array:
	return parts.filter(func(one: Dictionary) -> bool: return not one.k in ["look_at", "laptop", "safe"] or parts.size() == 1)


func _parts(place: String, called: String) -> Array:
	for one: Dictionary in _places[place].nodes:
		if one.n == called or one.k == called:
			return _useful(MapCatalogue.parts_of(_places[place], one.of)) if not one.k in ["laptop", "safe"] else [one]
	return []


func _add_art(art: String, category: String) -> void:
	var from: Array = _found.get(art, []) if not FROM.has(art) else Array((FROM[art] as String).split(" ", false))
	var parts := _parts(from[0], from[1]) if from else []
	if parts.is_empty(): # stands nowhere yet
		var size := (load("res://art/%s.png" % art) as Texture2D).get_size()
		parts = [_sprite(art, Vector2(0, _top_of(art, size)))]
		if art == "radio":
			parts.append({n = "RadioWorks", k = "radio", p = {own_look = false, reach = 22.0, position = {"xy": [size.x / 2.0, _top_of(art, size) + size.y / 2.0]}, grab = {"xy": [18.0, 15.0]}, label_at = {"xy": [0.0, -30.0]}}})
		elif art == "stove":
			parts[0].n = "StovePic"
			parts.append({n = "StoveGlow", k = "pixel_light", p = {kind = 1, color = {"rgba": [1.0, 0.5, 0.2, 1.0]}, energy = 0.6, reach = 26.0, switched_on = false, position = {"xy": [30.0, 222.0]}}})
			parts.append({n = "Stove", k = "stove", p = {own_look = false, reach = 24.0, light = {"to": "../StoveGlow"}, position = {"xy": [30.0, 232.0]}, grab = {"xy": [26.0, 22.0]}, label_at = {"xy": [0.0, -50.0]}}})
		elif art in ["wardrobe", "shelf_lux", "coat_rack", "mre_box", "trash", "rubbish"]:
			parts.append(_drawer({"wardrobe": "wardrobe", "shelf_lux": "shelf", "coat_rack": "coat hooks", "mre_box": "ration box"}.get(art, "rubbish"), Vector2(size.x / 2.0, _top_of(art, size) + size.y / 2.0), size))
	_add(art, CALLED.get(art, Things.called(art)), category, TAGS.get(art, ""), parts)


## The upper edge of a picture that stands or hangs where such things do.
func _top_of(art: String, size: Vector2) -> float:
	if art in ["lift_notice", "coat_rack"]:
		return 160.0
	if art in ["ceiling_sag", "ceiling_hole", "lamp"]:
		return 85.0
	if art in ["boards", "door_straps"]:
		return 180.0
	if art in ["radio", "vase"]:
		return 250.0 - size.y
	return (312.0 if art in ["papers", "empty_bottles", "its_ooze", "its_spikes", "its_wire", "ceiling_slab"] else 301.0) - size.y


func _sprite(art: String, at: Vector2) -> Dictionary:
	return {n = art.to_pascal_case(), k = "Sprite2D", p = {centered = false, position = {"xy": [at.x, at.y]}, texture = {"art": "res://art/%s.png" % art}, visibility_layer = 3 if at.y > 240.0 else 1}}


func _drawer(what: String, at: Vector2, size: Vector2) -> Dictionary:
	return {n = "Stash", k = "stash", p = {what = what, reach = 30.0, position = {"xy": [at.x, at.y]}, grab = {"xy": [size.x / 2.0, minf(size.y / 2.0, 40.0)]}, label_at = {"xy": [0.0, -30.0]}}}


func _add(id: String, label: String, category: String, tags: String, from: Array, rests := "") -> void:
	var parts := from.duplicate(true)
	var names := {}
	for one: Dictionary in parts:
		one.erase("of")
		_empty(one)
		if not one.has("in"):
			names[one.n] = _plain_name(one.n, names.values())
	for one: Dictionary in parts:
		if one.has("in"):
			one["in"] = names[(one["in"] as String).get_slice("/", 0)] + (one["in"] as String).trim_prefix((one["in"] as String).get_slice("/", 0))
			continue
		one.n = names[one.n]
		for property: String in one.p.keys():
			var kept: Variant = one.p[property]
			if kept is Dictionary and kept.has("to"):
				var other: String = kept.to.trim_prefix("../")
				if names.has(other):
					kept.to = "../" + names[other]
				else:
					one.p.erase(property)
			elif kept is Dictionary and kept.has("tos"):
				kept.tos = kept.tos.filter(func(path: String) -> bool: return names.has(path.trim_prefix("../"))).map(func(path: String) -> String: return "../" + names[path.trim_prefix("../")])
				if kept.tos.is_empty():
					one.p.erase(property)
	var solid := parts.filter(func(one: Dictionary) -> bool: return MapCatalogue.art_of(one) and not one.has("in"))
	var box := MapCatalogue.box_of_all(solid if solid else parts)
	var main: Dictionary = MapCatalogue.main_of(parts)
	if rests == "":
		rests = _rests(category, main, box)
	var y := {ceiling = box.position.y, wall = box.get_center().y}.get(rests, box.end.y) as float
	if main.k in ["side_door", "gate", "security_gate", "shutter", "stair_gate", "stair_heap", "low_gap", "hoarding", "floor_gap", "blockade"]:
		y = 292.0
	if main.k == "closet":
		y = 298.0
	if main.k == "Marker2D" or main.k in ["live_water", "broken_glass"]:
		y = MapCodec.place_of(main).y
	var middle := MapCatalogue.box_of(main).get_center().x if solid else MapCodec.place_of(main).x
	if main.k == "window_light" or main.k == "window_blinds" or main.k == "slit_window":
		middle = box.get_center().x
	for one: Dictionary in parts:
		if not one.has("in"):
			MapCatalogue._shift(one, -Vector2(roundf(middle), roundf(y)))
	_out.pieces.append({id = id, label = label, category = category, tags = tags, rests = rests, y = roundf(y), size = [ceilf(box.size.x), ceilf(box.size.y)], nodes = parts})


func _rests(category: String, main: Dictionary, box: Rect2) -> String:
	if category == "roof":
		return "outside"
	if main.k == "laptop" or MapCatalogue.art_of(main) in ["microwave", "vase", "radio", "spy_desk"] + TABLE_LAMPS.keys():
		return "table"
	if main.k == "closet":
		return "floor"
	if box.position.y < 122.0 and box.end.y < 200.0 and not main.k in ["window_light", "slit_window"]:
		return "ceiling"
	if box.end.y > 280.0 or main.k in ["low_gap", "hoarding", "floor_gap", "gate"]:
		return "floor"
	return "wall"


## No flat numbers in the names: the map maker puts its own there where they matter.
func _plain_name(called: String, taken: Array) -> String:
	called = called.replace("_apt_", "")
	for door: String in ["Door", "To", "From"]:
		for word: String in ["Wash", "Store", "Tech"]:
			called = called.replace(door + word, door)
	var plain := ""
	for i in called.length():
		if not called[i].is_valid_int():
			plain += called[i]
	if called.right(1).is_valid_int() and not RegEx.create_from_string("\\d{3,}$").search(called):
		plain += "1"
	while plain in taken:
		plain += "B"
	return plain


func _empty(one: Dictionary) -> void:
	for property: String in ["holds", "leads_to", "arrive_at", "twin_place", "twin_name", "room", "shaft", "mails", "files", "camera_places", "hint", "password", "titles", "line"]:
		if one.k == "tripwire" or one.k == "broken_machine" and property == "holds" or one.k == "barricade":
			continue
		one.p.erase(property)
	match one.k:
		"note":
			one.p.title = "Note"
			one.p.text = "Something is written here."
		"laptop": one.p.erase("owner_name")
		"look_at":
			one.p.lines = {"list": ["Nothing special."]}
			one.p.erase("verb")
		"hook": one.p.lines = {"list": ["Somebody left it here."]}
		"safe": one.p.erase("code")
		"wall_camera": one.p.erase("camera_name")
		"junction_box", "intercom":
			for property: String in ["plug", "broken"]:
				one.p.erase(property)
		"corpse":
			one.p.erase("fresh")
			one.p.what = "the pockets"
		"pixel_text":
			if one.n.begins_with("Sign"):
				one.p.text = "WORDS"
			elif "Number" in one.n and one.n != "CallPanelNumber":
				one.p.text = "0000"
		"locked_door":
			one.p.erase("key")
			one.p.erase("locked_line")


func _add_bodies() -> void:
	for art: String in BODIES:
		var size := (load("res://art/%s.png" % art) as Texture2D).get_size()
		var lies := _sprite(art, Vector2(0, 316.0 + clampf(size.y - Corpse.COVERS, Corpse.NEARER.x, Corpse.NEARER.y) - size.y))
		lies.n = "Body"
		lies.p.visibility_layer = 1
		_add(art, BODIES[art], "bodies", "corpse dead search", [lies, {n = "Corpse", k = "corpse", p = {what = "the pockets", reach = 44.0, label_at = {"xy": [0.0, -40.0]}, position = {"xy": [size.x / 2.0, 308.0]}}}], "floor")


func _add_lights() -> void:
	for one: Array in LAMPS:
		var from: Dictionary = _out.pieces.filter(func(other: Dictionary) -> bool: return other.id == one[2])[0].duplicate(true)
		from.id = one[0]
		from.label = one[1]
		var ink := Color(one[3])
		for part: Dictionary in from.nodes:
			if part.k == "pixel_light":
				part.p.color = MapCodec.to_plain(ink)
				part.p.energy = one[4]
				part.p.flicker = one[5]
				part.p.erase("switched_on")
			elif part.k == "ColorRect" and not part.n.ends_with("Case"):
				part.p.color = MapCodec.to_plain(ink)
		_out.pieces.append(from)
	for one: Array in LIGHTS:
		_add(one[0], one[1], "lights", "lamp shine", [{n = "Light", k = "pixel_light", p = {kind = one[2], color = MapCodec.to_plain(Color(one[3])), reach = one[4], needs_power = false, position = {"xy": [0.0, [117.0, 230.0, 291.0][one[2]]]}}}], ["ceiling", "wall", "floor"][one[2]])
	for art: String in TABLE_LAMPS:
		var size := (load("res://art/%s.png" % art) as Texture2D).get_size()
		var lamp: Array = Hauling.LAMPS[art]
		var top := Vector2(0, 250.0 - size.y)
		var bulb: Vector2 = top + lamp[0]
		var stands := _sprite(art, top)
		stands.p.visibility_layer = 1
		_add(art, TABLE_LAMPS[art], "lights", "table lamp light carry", [stands,
			{n = "LampBulb", k = "pixel_light", p = {kind = 1, color = MapCodec.to_plain(lamp[1]), energy = lamp[2], reach = lamp[3], switched_on = false, position = {"xy": [bulb.x, bulb.y]}}},
			{n = "LampSwitch", k = "light_switch", p = {what = "lamp", on_wall = false, reach = 24.0, lights = {"tos": ["../LampBulb"]}, position = {"xy": [bulb.x, bulb.y + 4.0]}, grab = {"xy": [size.x / 2.0, size.y / 2.0]}, label_at = {"xy": [0.0, -30.0]}}}], "table")


## Litter, papers, spots, hidden places, and everything that can be picked up. An item is a heap with one thing in it: it lies on a table as well as on
## the floor, is taken with one click, and the save knows whether it is still there.
func _add_things() -> void:
	for kind: String in Litter.KINDS:
		_add("litter_" + kind, MapCatalogue.sentence(Litter.KINDS[kind][0]), "clutter", "litter rubbish trash floor", [{n = "Litter1", k = "litter", p = {kind = kind, position = {"xy": [0.0, 312.0]}}}], "floor")
	for paper: Array in [["note_letter", "Letter", 1, true], ["note_receipt", "Receipt", 2, true], ["note_floor", "Letter on the floor", 1, false]]:
		_add(paper[0], paper[1], "notes", "paper read", [{n = "Note1", k = "note", p = {kind = paper[2], title = "Note", text = "Something is written here.", pinned = paper[3], position = {"xy": [0.0, 200.0 if paper[3] else 312.0]}}}], "wall" if paper[3] else "floor")
	_add("hidden_place", "Hidden place with things", "storage", "search stash drawer box", [_drawer("box", Vector2(0, 260), Vector2(48, 48))], "wall")
	_add("tap", "Tap, only the water", "bathroom", "water drink faucet", [{n = "Tap1", k = "faucet", p = {reach = 22.0, position = {"xy": [0.0, 245.0]}, counter_y = 250.0, falls = 5.0, falls_from = {"xy": [6.0, 0.0]}}}], "wall")
	_add("alarm_panel", "Alarm panel", "hallway", "siren", [{n = "AlarmPanel", k = "alarm_panel", p = {position = {"xy": [0.0, 200.0]}}}], "wall")
	_add("vent_low", "Open vent near the floor", "vents", "duct crawl hide hall", [
		{n = "VentGrille1", k = "Sprite2D", p = {centered = false, position = {"xy": [-30.0, 246.0]}, texture = {"art": "res://art/vent_open.png"}, visibility_layer = 1}},
		{n = "Vent1", k = "vent", p = {kind = "open", grille = {"to": "../VentGrille1"}, position = {"xy": [0.0, 264.0]}, label_at = {"xy": [0.0, -30.0]}}},
		{n = "VentHere", k = "Marker2D", p = {position = {"xy": [0.0, 316.0]}}}], "wall")
	for spot: Array in SPOTS:
		_add("spot_" + spot[0], spot[1], "markers", "marker spot " + spot[3], [{n = spot[2], k = "Marker2D", p = {position = {"xy": [0.0, 316.0]}}}], "floor")
	for id: String in Item.ALL:
		var item := Item.new(id)
		if item.floor_picture() == null:
			continue
		_add("item_" + id, item.title(), "items", "item thing pick up " + id.replace("_", " "), [{n = "Lies1", k = "stash", p = {on_floor = true, what = "floor", reach = 26.0, holds = {"list": [id]}, position = {"xy": [0.0, 322.0]}, visibility_layer = 1}}], "floor")
		_out.pieces[-1].nodes[0].p.holds = {"list": [id]}
