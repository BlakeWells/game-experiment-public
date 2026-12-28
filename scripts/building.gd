class_name Building
extends RefCounted
## The floors as a map: which places there are, how they are joined, what has power, and which doors
## still stand. The mimic finds its way with it, and sounds spread through it, whether anyone sees them or not.
## The halls of a floor form a ring. Going right leads from north to east, south, west and back. Floor 26 only has two
## of them, from west to north, and ends at both sides.
## Which flat stands behind which door is decided for every game: Flats changes the static tables below to fit. As written
## here they are those of the usual building.

enum Way { CORNER, DOOR, STAIRS, VENT, INSIDE, RISER }

const SCENE := "res://scenes/%s.tscn"
static var HALLS := {
	26: ["hall_26_west", "hall_26_north"],
	23: ["hall_23_north", "hall_23_east", "hall_23_south", "hall_23_west"],
	25: ["hallway", "hall_25_east", "hall_25_south", "hall_25_west"],
	24: ["hall_24_north", "hall_24_east", "hall_24_south", "hall_24_west"],
	22: ["hall_22_north", "hall_22_east", "hall_22_south", "hall_22_west"],
	21: ["hall_21_north", "hall_21_east", "hall_21_south", "hall_21_west"],
	20: ["hall_20_north", "hall_20_east", "hall_20_south", "hall_20_west"],
}
static var WIDTHS := {
	"hallway": 1680.0, "hall_25_east": 1300.0, "hall_25_south": 1500.0, "hall_25_west": 1300.0,
	"hall_24_north": 1700.0, "hall_24_east": 1100.0, "hall_24_south": 1500.0, "hall_24_west": 1400.0,
	"hall_26_west": 1300.0, "hall_26_north": 1760.0, "stairs_26": 900.0, "roof": 2700.0, "roof_access": 900.0, "site_west": 1700.0, "site_north": 2100.0, "duct_26": 900.0, "duct_26_west": 720.0,
	"apt_2601": 1900.0, "apt_2601_up": 1560.0, "apt_2602": 1900.0, "apt_2602_up": 1420.0, "apt_2603": 2160.0, "apt_2606": 1500.0,
	"stairs_25": 900.0, "stairs_24": 900.0, "escape_26": 900.0, "escape_25": 900.0, "escape_24": 900.0,
	"duct_25": 720.0, "duct_25_east": 720.0, "duct_25_south": 720.0, "duct_25_west": 720.0,
	"duct_24": 720.0, "duct_24_east": 720.0, "duct_24_south": 720.0, "duct_24_west": 720.0,
	"duct_23": 860.0, "duct_23_east": 720.0, "duct_23_south": 720.0, "duct_23_west": 720.0,
	"office_apartment": 1750.0, "apt_2504": 1540.0, "apt_2502": 1660.0, "apt_2508": 1700.0,
	"apt_2403": 1960.0, "apt_2406": 1480.0, "machine_room": 900.0, "storage_24": 860.0,
	"hall_23_north": 1800.0, "hall_23_east": 1400.0, "hall_23_south": 1600.0, "hall_23_west": 1500.0,
	"stairs_low": 900.0, "stairs_23": 900.0, "escape_23": 900.0, "laundry_23": 1000.0, "maintenance_23": 1420.0,
	"hall_22_north": 1700.0, "hall_22_east": 1300.0, "hall_22_south": 1500.0, "hall_22_west": 1400.0,
	"stairs_22": 900.0, "escape_22": 900.0, "duct_22": 860.0, "duct_22_east": 720.0, "duct_22_south": 720.0, "duct_22_west": 720.0,
	"hall_21_north": 1700.0, "hall_21_east": 1200.0, "hall_21_south": 1500.0, "hall_21_west": 1400.0,
	"stairs_21": 900.0, "escape_21": 900.0, "duct_21": 860.0, "duct_21_east": 720.0, "duct_21_south": 720.0, "duct_21_west": 720.0,
	"hall_20_north": 2100.0, "hall_20_east": 1300.0, "hall_20_south": 1500.0, "hall_20_west": 1300.0,
	"stairs_20": 900.0, "duct_20": 860.0, "duct_20_east": 720.0, "duct_20_south": 720.0, "duct_20_west": 720.0,
	"machine_26": 1900.0, "machine_25": 900.0, "machine_23": 900.0, "machine_22": 900.0, "machine_21": 900.0, "machine_20": 900.0, "security_26": 900.0, "cctv_20": 900.0,
	"mailroom_20": 1200.0, "checkpoint_20": 2060.0, "checkpoint_20_up": 1120.0, "ready_20": 1460.0, "morgue_20": 1060.0, "barracks_20": 960.0, "guests_20": 1240.0, "wash_20": 940.0, "cells_20": 1500.0,
	"apt_2501": 1840.0, "apt_2507": 1580.0, "apt_2506": 1700.0, "apt_2404": 1880.0, "apt_2408": 1600.0, "apt_2401": 1720.0,
	"apt_2201": 2451.0,
	"apt_2201_up": 1369.0,
	"apt_2202": 2457.0,
	"apt_2202_up": 1617.0,
	"apt_2203": 2681.0,
	"apt_2203_up": 1713.0,
	"apt_2204": 2437.0,
	"apt_2204_up": 1787.0,
	"storage_22_north": 720.0,
	"storage_22_east": 680.0,
	"laundry_22": 960.0,
	"maintenance_22": 1080.0,
	"vending_22": 720.0,
}
## Each room: its number, the hall it opens to, where the door is there and inside, and the blows it takes.
static var ROOMS := {
	"office_apartment": ["2503", "hallway", 288.0, 1650.0, 9],
	"apt_2504": ["2504", "hallway", 1098.0, 1449.0, 5],
	"apt_2502": ["2502", "hall_25_west", 289.0, 91.0, 7],
	"apt_2508": ["2508", "hall_25_south", 789.0, 1609.0, 6],
	"apt_2403": ["2403", "hall_24_north", 288.0, 1875.0, 5],
	"apt_2406": ["2406", "hall_24_east", 229.0, 1359.0, 0],
	"machine_room": ["Tech", "hall_24_east", 829.0, 789.0, 14],
	"storage_24": ["Store", "hall_24_south", 899.0, 749.0, 8],
	"apt_2501": ["2501", "hall_25_west", 889.0, 1761.0, 6],
	"apt_2507": ["2507", "hall_25_south", 409.0, 1489.0, 12],
	"apt_2506": ["2506", "hall_25_east", 749.0, 1621.0, 9],
	"apt_2404": ["2404", "hall_24_north", 1429.0, 1801.0, 7],
	"apt_2408": ["2408", "hall_24_south", 1249.0, 1517.0, 0],
	"apt_2401": ["2401", "hall_24_west", 1209.0, 1639.0, 12],
	"laundry_23": ["Wash", "hall_23_east", 729.0, 889.0, 6],
	"maintenance_23": ["Main", "hall_23_south", 1109.0, 99.0, 14],
	"apt_2301": ["2301", "hall_23_west", 279.0, 0.0, 6],
	"apt_2303": ["2303", "hall_23_north", 269.0, 0.0, 7],
	"apt_2304": ["2304", "hall_23_north", 1029.0, 0.0, 9],
	"apt_2306": ["2306", "hall_23_east", 279.0, 0.0, 7],
	"apt_2308": ["2308", "hall_23_south", 279.0, 0.0, 7],
	"apt_2201": ["2201", "hall_22_west", 949.0, 81.0, 16],
	"apt_2202": ["2202", "hall_22_north", 1249.0, 2326.0, 16],
	"apt_2203": ["2203", "hall_22_east", 239.0, 81.0, 16],
	"apt_2204": ["2204", "hall_22_south", 189.0, 2306.0, 16],
	"storage_22_north": ["StoreA", "hall_22_north", 1469.0, 99.0, 6],
	"storage_22_east": ["StoreB", "hall_22_east", 1169.0, 99.0, 6],
	"laundry_22": ["Linen", "hall_22_south", 1059.0, 99.0, 6],
	"maintenance_22": ["Work", "hall_22_west", 149.0, 99.0, 8],
	"vending_22": ["Snack", "hall_22_west", 619.0, 99.0, 6],
	"machine_22": ["Tech", "hall_22_east", 929.0, 789.0, 14],
	"apt_2101": ["2101", "hall_21_west", 309.0, 0.0, 6],
	"apt_2102": ["2102", "hall_21_west", 1009.0, 0.0, 8],
	"apt_2103": ["2103", "hall_21_north", 289.0, 0.0, 5],
	"apt_2104": ["2104", "hall_21_north", 1209.0, 0.0, 0],
	"apt_2106": ["2106", "hall_21_east", 329.0, 0.0, 6],
	"apt_2107": ["2107", "hall_21_south", 1189.0, 0.0, 9],
	"checkpoint_20": ["NYPD", "hall_20_north", 929.0, 99.0, 16],
	"mailroom_20": ["Mail", "hall_20_south", 1189.0, 99.0, 8],
	"apt_2001": ["2001", "hall_20_west", 309.0, 0.0, 7],
	"apt_2002": ["2002", "hall_20_west", 889.0, 0.0, 6],
	"apt_2005": ["2005", "hall_20_east", 889.0, 0.0, 9],
	"apt_2006": ["2006", "hall_20_east", 329.0, 0.0, 7],
	# the machine rooms, see GENERATORS
	"machine_26": ["Power", "hall_26_west", 934.0, 109.0, 14],
	"machine_25": ["Tech", "hall_25_east", 1109.0, 789.0, 14],
	"machine_23": ["Tech", "hall_23_east", 959.0, 789.0, 14],
	"machine_21": ["Tech", "hall_21_east", 629.0, 789.0, 14],
	"machine_20": ["Tech", "hall_20_south", 564.0, 789.0, 14],
	"security_26": ["Guard", "hall_26_north", 669.0, 789.0, 14],
	"apt_2601": ["2601", "hall_26_west", 789.0, 1809.0, 14],
	"apt_2602": ["2602", "hall_26_north", 429.0, 1809.0, 18],
	"apt_2603": ["2603", "hall_26_north", 1229.0, 2069.0, 12],
	"apt_2606": ["2606", "hall_26_north", 1529.0, 1409.0, 12],
}
## Rooms with a door of metal. It sounds like metal, no kick opens it, and it holds the mimic off for a long time. That of an
## apartment has a card reader and no keyhole: only its card opens it, or a keycard breaker. So every one of those needs
## another way in, such as a vent, a thin wall or a balcony, which dev/metal checks. The best things lie behind them, see Loot.
static var METAL := {
	"apt_2201": true, "apt_2202": true, "apt_2203": true, "apt_2204": true, "apt_2601": true, "apt_2602": true, "apt_2606": true,
	"apt_2508": true, "apt_2401": true, "apt_2304": true, "apt_2107": true, "apt_2005": true,
	"machine_room": true, "machine_26": true, "machine_25": true, "machine_23": true, "machine_22": true, "machine_21": true, "machine_20": true,
	"maintenance_23": true, "checkpoint_20": true, "security_26": true,
}
## The upper storey of an apartment: whose it is, and where the stairs are below and above.
## Closets one can walk into, in the same way. Both tables are written by the generator.
static var CLOSETS := {
	"apt_2401_closet": ["apt_2401", 1532.0, 76.0],
	"apt_2403_closet": ["apt_2403", 104.0, 76.0],
	"apt_2404_closet": ["apt_2404", 928.0, 76.0],
	"apt_2501_closet": ["apt_2501", 104.0, 76.0],
	"apt_2504_closet": ["apt_2504", 436.0, 76.0],
	"apt_2507_closet": ["apt_2507", 1372.0, 76.0],
	"apt_2601_up_closet": ["apt_2601_up", 112.0, 76.0],
	"apt_2602_up_closet": ["apt_2602_up", 112.0, 76.0],
	"apt_2603_closet": ["apt_2603", 672.0, 76.0],
	"office_apartment_closet": ["office_apartment", 1486.0, 76.0],
	"apt_2201_up_closet": ["apt_2201_up", 100.0, 76.0],
	"apt_2202_up_closet": ["apt_2202_up", 831.0, 76.0],
	"apt_2203_up_closet": ["apt_2203_up", 700.0, 76.0],
	"apt_2204_up_closet": ["apt_2204_up", 454.0, 76.0],
}
static var CLOSET_WIDTHS := {
	"apt_2401_closet": 432.0,
	"apt_2403_closet": 362.0,
	"apt_2404_closet": 432.0,
	"apt_2501_closet": 362.0,
	"apt_2504_closet": 362.0,
	"apt_2507_closet": 432.0,
	"apt_2601_up_closet": 522.0,
	"apt_2602_up_closet": 522.0,
	"apt_2603_closet": 522.0,
	"office_apartment_closet": 362.0,
	"apt_2201_up_closet": 432.0,
	"apt_2202_up_closet": 432.0,
	"apt_2203_up_closet": 432.0,
	"apt_2204_up_closet": 432.0,
}
## What gets out of a closet with bare walls, and in.
const CLOSET_LETS := 0.5
static var UPSTAIRS := {"apt_2601_up": ["apt_2601", 862.0, 232.0], "apt_2602_up": ["apt_2602", 862.0, 232.0],
	"apt_2201_up": ["apt_2201", 996.0, 178.0], "apt_2202_up": ["apt_2202", 1129.0, 1049.0], "apt_2203_up": ["apt_2203", 1390.0, 426.0], "apt_2204_up": ["apt_2204", 1845.0, 718.0],
	"checkpoint_20_up": ["checkpoint_20", 1732.0, 104.0], "cells_20": ["checkpoint_20", 993.0, 749.0], "cctv_20": ["checkpoint_20", 879.0, 129.0], "ready_20": ["checkpoint_20", 1465.0, 129.0], "morgue_20": ["checkpoint_20", 1979.0, 129.0],
	"barracks_20": ["checkpoint_20_up", 729.0, 129.0], "guests_20": ["checkpoint_20_up", 859.0, 129.0], "wash_20": ["checkpoint_20_up", 989.0, 129.0]}
## Rooms behind another one whose door of steel only opens to a card, from outside: which card, and whether that keeps people
## out who have none. The cells are for people whom an officer brings. See CardDoor.
const CARD_DOORS := {"cells_20": ["nypd_keycard", false], "cctv_20": ["nypd_keycard", true]}
## A second door of such a room, of steel as well, straight out to a hall: the hall, where it is there, and where in the room. Only
## whoever has the card goes that way, so it is none of the ways that everything else in the building knows, see Walking.
const BACK_DOORS := {"cells_20": ["hall_20_north", 1789.0, 985.0]}
## Blows until the mimic is through one of them.
const CARD_DOOR_HOLDS := 16
## These run on their own battery, whatever the building does.
static var OWN_POWER := ["apt_2602", "apt_2602_up"]
## Every apartment has a grille to the ventilation duct of its floor: how it is closed, where it is in the room,
## and where in the duct. A loose one can be kicked in, a tight one needs a screwdriver. From inside the duct one kick opens
## either. Most halls have an open one near the floor, to get out of sight (made by Flats.make). A few flats with something to protect are welded shut ("blocked"), and so is every room and hall of floor 20, where the police did it. They stay so from both sides until somebody pries the plate off with a crowbar, or something tears it off: then `vents_open` has the room.
static var VENTS := {
	"office_apartment": ["tight", -87.0, 123.0], "apt_2504": ["tight", 1190.0, 470.0], "apt_2506": ["tight", 850.0, 415.0],
	"apt_2508": ["blocked", 1478.0, 379.0], "apt_2507": ["open", 1258.0, 196.0], "apt_2501": ["loose", 1682.0, 492.0], "apt_2502": ["tight", 434.0, 160.0],
	"apt_2403": ["tight", 1660.0, 122.0], "apt_2404": ["loose", 800.0, 605.0], "apt_2406": ["open", 946.0, 150.0], "machine_room": ["loose", 110.0, 543.0],
	"apt_2408": ["tight", 1210.0, 600.0], "apt_2401": ["blocked", 1440.0, 620.0],
	"laundry_23": ["loose", 110.0, 375.0], "maintenance_23": ["tight", 444.0, 560.0],
	"apt_2303": ["tight", 0.0, 128.0], "apt_2304": ["loose", 0.0, 492.0], "apt_2306": ["tight", 0.0, 143.0],
	"apt_2308": ["tight", 0.0, 126.0], "apt_2301": ["tight", 0.0, 134.0],
	"apt_2201": ["tight", 1254.0, 480.0], "apt_2202": ["tight", 1609.0, 520.0], "apt_2203": ["tight", 618.0, 150.0], "apt_2204": ["tight", 1529.0, 130.0],
	"storage_22_north": ["loose", 560.0, 640.0], "storage_22_east": ["loose", 520.0, 590.0], "laundry_22": ["tight", 760.0, 500.0], "maintenance_22": ["tight", 900.0, 130.0],
	"apt_2103": ["loose", 0.0, 128.0], "apt_2104": ["tight", 0.0, 492.0], "apt_2106": ["open", 0.0, 143.0], "apt_2107": ["tight", 0.0, 130.0], "apt_2101": ["tight", 0.0, 134.0], "apt_2102": ["loose", 0.0, 470.0],
	"checkpoint_20": ["blocked", 1540.0, 150.0], "mailroom_20": ["blocked", 1080.0, 130.0],
	"apt_2005": ["blocked", 0.0, 500.0], "apt_2006": ["blocked", 0.0, 143.0], "apt_2001": ["blocked", 0.0, 134.0], "apt_2002": ["blocked", 0.0, 446.0],
	"hall_22_north": ["open", 540.0, 260.0], "hall_22_south": ["open", 360.0, 380.0], "hall_22_west": ["open", 430.0, 300.0],
	"hall_21_north": ["open", 840.0, 260.0], "hall_21_east": ["open", 480.0, 400.0], "hall_21_south": ["open", 580.0, 570.0], "hall_21_west": ["open", 540.0, 250.0],
	"hall_20_north": ["blocked", 1640.0, 330.0], "hall_20_east": ["blocked", 470.0, 600.0], "hall_20_south": ["blocked", 905.0, 580.0], "hall_20_west": ["blocked", 460.0, 280.0],
	"stairs_21": ["open", 330.0, 450.0], "stairs_20": ["blocked", 330.0, 450.0],
	"apt_2601": ["loose", 1700.0, 437.0], "apt_2602": ["blocked", 1700.0, 219.0], "apt_2603": ["tight", 1700.0, 610.0], "apt_2606": ["blocked", 1240.0, 800.0],
	"hall_23_north": ["open", 912.0, 310.0], "hall_23_south": ["open", 442.0, 232.0], "hall_23_west": ["open", 1092.0, 550.0],
	"hall_24_north": ["open", 1112.0, 480.0], "hall_24_east": ["open", 652.0, 440.0], "hall_24_south": ["open", 272.0, 130.0], "hall_24_west": ["open", 672.0, 346.0],
	"hall_25_east": ["open", 592.0, 312.0], "hall_25_south": ["open", 982.0, 470.0], "hall_25_west": ["open", 742.0, 412.0], "hall_26_north": ["open", 1678.0, 705.0], "hall_26_west": ["open", 610.0, 128.0],
	"stairs_26": ["open", 330.0, 344.0], "stairs_25": ["open", 330.0, 590.0], "stairs_24": ["open", 330.0, 500.0], "stairs_23": ["open", 330.0, 450.0],
}
## Shafts from a duct into a room of the floor below. Nobody gets back up: the room, where in the duct, where it lands, and which duct.
static var DROPS := [["apt_2403", 300.0, 1410.0, "duct_25"], ["apt_2408", 560.0, 1110.0, "duct_25_south"], ["apt_2502", 250.0, 520.0, "duct_26_west"], ["apt_2304", 360.0, 0.0, "duct_24"], ["apt_2104", 360.0, 0.0, "duct_22"]]
static var STAIRS := [
	["hall_26_west", 1188.0, "stairs_26", 440.0], ["hall_25_west", 1188.0, "stairs_25", 440.0], ["hall_24_west", 808.0, "stairs_24", 440.0],
	["stairs_26", 826.0, "stairs_25", 74.0], ["stairs_25", 826.0, "stairs_24", 74.0], ["stairs_26", 178.0, "site_west", 150.0], ["site_west", 1626.0, "site_north", 74.0], ["site_north", 1624.0, "roof_access", 102.0], ["roof_access", 788.0, "roof", 188.0], ["hall_26_north", 1013.0, "roof", 960.0],
	["hall_26_north", 805.0, "hallway", 571.0], ["hallway", 571.0, "hall_24_north", 605.0], ["hall_24_north", 605.0, "hall_23_north", 665.0],
	["escape_26", 270.0, "site_north", 1850.0],
	["escape_26", 826.0, "escape_25", 74.0], ["escape_25", 826.0, "escape_24", 74.0], ["escape_24", 826.0, "escape_23", 74.0],
	["hall_24_south", 718.0, "stairs_low", 440.0], ["stairs_low", 826.0, "stairs_23", 74.0], ["hall_23_south", 838.0, "stairs_23", 440.0],
	["stairs_23", 826.0, "stairs_22", 74.0], ["stairs_22", 826.0, "stairs_21", 74.0], ["stairs_21", 826.0, "stairs_20", 74.0],
	["hall_22_south", 818.0, "stairs_22", 440.0], ["hall_21_south", 798.0, "stairs_21", 440.0], ["hall_20_south", 798.0, "stairs_20", 440.0],
	["hall_23_north", 665.0, "hall_22_north", 645.0], ["hall_22_north", 645.0, "hall_21_north", 665.0], ["hall_21_north", 665.0, "hall_20_north", 385.0],
	["escape_22", 826.0, "escape_21", 74.0],
]
## Where the doors of the elevator shaft are, by floor.
static var SHAFT_AT := {26: ["hall_26_north", 805.0], 25: ["hallway", 571.0], 24: ["hall_24_north", 605.0], 23: ["hall_23_north", 665.0],
	22: ["hall_22_north", 645.0], 21: ["hall_21_north", 665.0], 20: ["hall_20_north", 385.0]}
## Upright tin between the ducts of two floors, the lower one first, which people only climb with a rope (see DuctRiser), and
## holes in the ceiling of one hall on each floor but 20, too high for them. The mimic goes up and down there like a spider, but only when something draws it to another floor.
static var RISERS := [
	["duct_24_east", 340.0, "duct_25_east", 230.0], ["duct_25_west", 330.0, "duct_26_west", 590.0],
	["duct_23_south", 340.0, "duct_24_south", 330.0], ["hall_23_west", 1300.0, "duct_23_west", 590.0],
	["hall_24_east", 520.0, "duct_24_east", 650.0], ["hall_25_south", 1285.0, "duct_25_south", 650.0], ["hall_26_north", 690.0, "duct_26", 360.0],
	["site_west", 1180.0, "duct_26", 200.0], ["stairs_low", 560.0, "duct_24_south", 620.0],
	["duct_22_east", 340.0, "duct_23_east", 260.0], ["duct_21_south", 340.0, "duct_22_south", 250.0], ["duct_20_east", 340.0, "duct_21_east", 270.0],
	["hall_22_west", 1250.0, "duct_22_west", 590.0], ["hall_21_west", 1250.0, "duct_21_west", 590.0],
]
const RISER_TAKES := 700.0
## The openings near the floor of a hall are made for people. The mimic would rather drop from the ceiling.
const LOW_VENT_TAKES := 1200.0
const STAIRS_BESIDE_TIN := 1500.0
## The base of the police on floor 20: the place, and from where to where somebody can stand in it.
const POLICE_POST := ["checkpoint_20", 80.0, 1980.0]
## What is where in it: the middle of each cell (behind the doors in the group "cell_doors"), of each bunk, and the desk with
## the radio. Made by source_art/nypd/nypd.py.
const NYPD := {
	cells = {room = "cells_20", at = [250.0, 1250.0]},
	beds = {room = "barracks_20", at = [303.0, 479.0, 655.0]},
	radio = {room = "checkpoint_20", at = 1336.0},
	map = {room = "checkpoint_20", at = 336.0},
	desk = {room = "checkpoint_20", at = 1212.0},
	screens = {room = "cctv_20", at = 430.0},
	guest_beds = "guests_20",
	storage = "ready_20",
	morgue = {room = "morgue_20", at = [920.0, 800.0, 680.0, 560.0, 440.0, 320.0]},
	meals = {home = "checkpoint_20", room = "checkpoint_20_up", at = [440.0, 624.0, 262.0, 392.0, 596.0]},
	by_day = [["checkpoint_20", 185.0], ["checkpoint_20_up", 624.0], ["ready_20", 925.0], ["checkpoint_20", 297.0], ["ready_20", 1039.0], ["checkpoint_20_up", 440.0], ["checkpoint_20", 245.0], ["ready_20", 985.0], ["guests_20", 1040.0], ["checkpoint_20", 357.0], ["ready_20", 1099.0]],
}
## Windows onto the fire escape, which joins the apartments at the east end of the building.
static var WINDOWS := [["apt_2106", 0.0, "escape_21", 484.0], ["apt_2306", 0.0, "escape_23", 484.0], ["apt_2606", 150.0, "escape_26", 484.0], ["apt_2506", 1304.0, "escape_25", 484.0], ["apt_2406", 1260.0, "escape_24", 484.0]]
## The balconies are one above the other. The one below can only be reached where somebody lives there. Nothing leads from
## floor 21 to floor 20: spikes stand on every ledge there, and the fire escape is gone for three storeys.
static var BELOW := {"apt_2301": "apt_2201", "apt_2304": "apt_2202", "apt_2306": "apt_2203", "apt_2308": "apt_2204",
	"apt_2201": "apt_2101", "apt_2202": "apt_2104", "apt_2203": "apt_2106", "apt_2204": "apt_2107",
	"apt_2403": "apt_2303", "apt_2404": "apt_2304", "apt_2401": "apt_2301", "apt_2406": "apt_2306", "apt_2408": "apt_2308", "apt_2601": "apt_2502", "apt_2602": "office_apartment", "apt_2603": "apt_2504", "office_apartment": "apt_2403", "apt_2504": "apt_2404", "apt_2501": "apt_2401", "apt_2506": "apt_2406", "apt_2508": "apt_2408"}
## Which floors have electricity in the beginning, and which front doors the survivor has locked already.
static var LIVE := {26: false, 25: true, 24: false, 23: false, 22: false, 21: false, 20: false}
## The machine room of each floor and where its generator stands. All but those of Blackout.LIT start without a spark plug, and each
## feeds only its own floor. The elevator hangs on nothing else: it stops where they run.
static var GENERATORS := {26: ["machine_26", 1500.0], 25: ["machine_25", 300.0], 24: ["machine_room", 520.0], 23: ["machine_23", 520.0], 22: ["machine_22", 420.0], 21: ["machine_21", 560.0], 20: ["machine_20", 360.0]}
static var BOLTED := {"office_apartment": true}
const CORNER_AT := 16.0

## How far a sound of loudness 1 carries, and what is lost on the way.
const CARRIES := 900.0
const ROUND_CORNER := 0.05
## So much further between bare walls, up and down the stairwell.
const ECHOES := 3.0
const THROUGH_DOOR := 0.5
## How many times longer than wood a door of metal holds.
const METAL_HOLDS := 6.0
## Between the two storeys of an apartment.
const UP_INSIDE := 0.08
const DOWN_STAIRS := 0.12
const THROUGH_VENT := 0.6
const THROUGH_FURNITURE := 0.1
## A bright hall is worth a long way round.
const SHUNS_LIGHT := 2600.0

## Which halls have their spark plug, and which floors have electricity at all.
var plugs := {}
var live := LIVE.duplicate()
## The stairs up to floor 26 are chained shut. Nothing gets through before somebody opens them.
var chained := true
## So is the gate on the fire escape.
var escape_shut := true
## And the electric lock of the way down to floor 23, until it was opened once.
var exit_shut := true
## And the electric lock between the stairs and the hall of floor 22, see FloorDoor.
var floor_22_shut := true
## Which of CARD_DOORS something broke in. They stay open for everybody.
var forced := {}
## Furniture is piled up on the stairs in two places, see StairHeap: between floor 21 and floor 20, where it is the only way, and a
## smaller heap between floor 23 and floor 22. They go piece by piece. `_work` is how many hours somebody has worked on it.
var post_shut := true
var post_work := 0.0
var barricade_shut := true
var barricade_work := 0.0
## Hours that residents have put into other things in their way so far, see EscapeWay.
var worked := {}
const POST_TAKES := 10.0
const BARRICADE_TAKES := 8.0
## Where one stands to do it, on both sides.
const POST_AT := {"stairs_20": 236.0, "stairs_21": 650.0}
const BARRICADE_AT := {"stairs_22": 236.0, "stairs_23": 650.0}
## The grille above the stairs of floor 26 has a hook and a rope in it: from then on anything can get up and down there.
var hook_up := false
## The door with the card lock between the room below the roof and the roof has been opened, from either side.
var roof_open := false
## The soldiers have a rope hanging from the roof to the window of floor 26. It goes when they do.
var army_rope := false
## And one through the elevator shaft, from floor 26 down to `shaft_low`, with the doors forced open on all of them.
var shaft_rope := false
var shaft_low := 25
## Floors where the soldiers have their sandbags in front of the elevator, see Checkpoint.
var posts := {}
## Hours that the soldiers have put into their rope system. It begins at the edge of the roof and goes on down the elevator shaft,
## one floor after the other, see is_rigged. People who cannot climb are pulled up on it.
var rope_work := 0.0
const ROPE_TAKES := 0.5
const TOP_ROPE := 26
## Hours of work in the elevator itself. Nobody does that work now, only the console: then it goes up to the roof as well.
var lift_work := 0.0
const LIFT_TAKES := 5.0
## The lamps and sandbags of the soldiers stand on floor 26.
var camp := false
## Their table with the sandbags and the box for blood stands in front of the elevator on floor 25.
var checkpoint := false
## The last piece of the fire escape hangs down from the construction site. It never goes up again.
var ladder_down := false
## Halls whose grille in the ceiling the mimic has pushed open.
var hatches := {}
## Blows that each door still takes. 0 is broken.
var doors := {}
## Front doors that the survivor has locked. Their own was from the start.
var bolted := BOLTED.duplicate()
## Rooms whose lock was shot out, for how the door looks, see DoorBreach.
var shot_out := {}
## Ropes that were tied, by the apartment whose railing they hang from.
var ropes := {}
## The floor that the elevator stands at.
var lift_at := 24
## True only while the Mimic looks for a way and gets through the elevator shaft to floor 20, see ItsShaft.
var shaft_is_way := false
## Grilles that are off, by room. The mimic breaks them for good.
var vents_open := {}
## Rooms whose vent the survivor has welded shut. Nothing gets through any more, not by force either.
var vents_sealed := {}
## Rooms below a shaft with a rope in it: a way up as well as down.
var shafts := {}
## Upright tin between two ducts with a rope in it, by the lower duct.
var duct_ropes := {}
## Sheets on the walls of each closet.
var padded := {}
## How far out the screws of a grille are that somebody began with.
var screws := {}
## Rooms whose grille the mimic has learned about.
var known_vents := {}
## Rooms that it found shut from the hall while it was inside. It takes any other way out that it knows.
var known_shut := {}
const SHUT_IN := 3000.0
var _ways := {}
var _game: Game


static func place(short: String) -> String:
	return SCENE % short


## Somebody lives there, so its front door has a card of its own.
static func is_apartment(name: String) -> bool:
	return ROOMS.has(name) and (name.begins_with("apt_") or name == "office_apartment")


## Rooms whose vents the police welded shut. Nothing else about them is of steel.
const WELDED_BY_POLICE := ["checkpoint_20", "mailroom_20", "apt_2001", "apt_2002", "apt_2005", "apt_2006"]


## Whoever lived there had something to protect and had the vent welded shut.
static func is_fortified(name: String) -> bool:
	return VENTS.get(name, [""])[0] == "blocked" and not name in WELDED_BY_POLICE


## A flat whose vent was welded shut had its door made of steel as well, also on a map of somebody's own.
static func is_metal(name: String) -> bool:
	return METAL.has(name) or is_apartment(name) and is_fortified(name)


static func short(path: String) -> String:
	return path.get_file().get_basename()


func _init(game: Game) -> void:
	_game = game
	join_all()


## Once more after Flats has laid the building out differently. Only before anything else has happened.
func join_all() -> void:
	_ways.clear()
	doors.clear()
	plugs.clear()
	vents_open.clear()
	live = LIVE.duplicate()
	bolted = BOLTED.duplicate()
	shot_out = {}
	if GameMap.is_own(): # only what stands there can be shut
		chained = GameMap.has_kind("stair_gate", "clears", "chained")
		escape_shut = GameMap.has_kind("stair_gate", "clears", "escape_shut")
		exit_shut = GameMap.has_kind("exit_door")
		floor_22_shut = GameMap.has_kind("floor_door")
		post_shut = GameMap.has_kind("stair_heap")
		barricade_shut = post_shut
		hook_up = not GameMap.has_kind("high_vent")
		roof_open = not GameMap.has_kind("roof_door")
		ladder_down = true
		lift_at = (SHAFT_AT.keys().min() if SHAFT_AT else 24)
	for floor_number: int in HALLS:
		var ring: Array = HALLS[floor_number]
		for i in ring.size():
			plugs[place(ring[i])] = GameMap.is_own() # the switches of this building are broken
			if ring.size() < 4 and i == ring.size() - 1:
				break
			var next: String = ring[(i + 1) % ring.size()]
			_join(ring[i], WIDTHS[ring[i]] - CORNER_AT, next, CORNER_AT, Way.CORNER)
			_join(duct_by(ring[i]), WIDTHS[duct_by(ring[i])] - CORNER_AT, duct_by(next), CORNER_AT, Way.CORNER)
	for room: String in ROOMS:
		var door: Array = ROOMS[room]
		doors[place(room)] = door[4]
		_join(door[1], door[2], room, door[3], Way.DOOR)
	for storey: String in UPSTAIRS.keys() + CLOSETS.keys():
		var up := behind(storey)
		_join(up[0], up[1], storey, up[2], Way.INSIDE)
	for room: String in VENTS:
		if VENTS[room][0] == "open":
			vents_open[room] = true
		_join(room, VENTS[room][1], duct_of(room), VENTS[room][2], Way.VENT)
	for drop: Array in DROPS:
		_join(drop[3], drop[1], drop[0], drop[2], Way.VENT)
	for flight: Array in STAIRS:
		_join(flight[0], flight[1], flight[2], flight[3], Way.STAIRS)
	for riser: Array in RISERS:
		_join(riser[0], riser[1], riser[2], riser[3], Way.RISER)
	for window: Array in WINDOWS:
		_join(window[0], window[1], window[2], window[3], Way.INSIDE)


## Each way is [where it leads, x here, x there, kind].
func _join(a: String, ax: float, b: String, bx: float, kind: Way) -> void:
	_ways.get_or_add(place(a), []).append([place(b), ax, bx, kind])
	_ways.get_or_add(place(b), []).append([place(a), bx, ax, kind])


## The stretch of tin that runs behind the rooms along a hall. The four of a floor form a ring like the halls.
static func duct_by(hall: String) -> String:
	if hall == "hallway":
		return "duct_25"
	var side := hall.get_slice("_", 2)
	return "duct_" + hall.get_slice("_", 1) + ("" if side == "north" else "_" + side)


static func duct_of(room: String) -> String:
	var home := home_of(room)
	return duct_by(ROOMS[home][1] if ROOMS.has(home) else landing_of(home))


## The hall at the door of a stairwell, or the place itself when it is none.
static func landing_of(name: String) -> String:
	for flight: Array in STAIRS:
		if flight[2] == name and name.begins_with("stairs") and flight[0].begins_with("hall"):
			return flight[0]
	return name


## Grilles near the floor, which stand open: in the halls and on the landings of the stairs.
static func has_low_vent(name: String) -> bool:
	return VENTS.has(name) and (name.begins_with("hall_") or name.begins_with("stairs"))


## Under the open sky.
static func is_outside(path: String) -> bool:
	var name := short(path)
	return name == "roof" or name == "balcony" or name.begins_with("escape")


## The duct with the shaft that comes down into a room, or "".
static func duct_above(room: String) -> String:
	for drop: Array in DROPS:
		if drop[0] == room:
			return drop[3]
	return ""


## The construction site between floor 26 and the roof.
static func is_site(name: String) -> bool:
	return name.begins_with("site_")


## Its lamps hang on a generator of its own.
func _site_runs() -> bool:
	var generator := _game.place_called(place("site_north")).get_node_or_null("Generator") as Generator
	return generator != null and generator.running


static func is_duct(path: String) -> bool:
	return short(path).begins_with("duct")


## The ways into and out of the ventilation at a place: [room, how it is closed ("open", "loose", "tight", "blocked"
## or "drop"), where it leads, x here, x there].
func vents_from(path: String) -> Array:
	var found := []
	for way: Array in ways(path):
		if way[3] == Way.VENT:
			var room := short(way[0]) if is_duct(path) else short(path)
			found.append([room, _vent_state(room, way), way[0], way[1], way[2]])
	return found


## All of those along the tin of a floor, however many corners away. Each has how far that is at the end.
func vents_along(duct: String, at_x: float) -> Array:
	var nearest := {}
	var spots := [[duct, at_x, 0.0, []]] # duct, x, how far, the ones before
	while not spots.is_empty():
		var spot: Array = spots.pop_back()
		for vent: Array in vents_from(spot[0]):
			var far: float = spot[2] + absf(vent[3] - spot[1])
			var key := [vent[0], vent[1] == "drop"]
			if not nearest.has(key) or far < nearest[key][5]:
				nearest[key] = vent + [far]
		for way: Array in ways(spot[0]):
			if way[3] == Way.CORNER and not way[0] in spot[3]:
				spots.append([way[0], way[2], spot[2] + absf(way[1] - spot[1]), spot[3] + [spot[0]]])
	return nearest.values()


func _vent_state(room: String, way: Array) -> String:
	for drop: Array in DROPS:
		if drop[0] == room and (way[1] == drop[1] or way[2] == drop[1]):
			return "drop"
	if vents_sealed.has(room):
		return "blocked"
	return "open" if vents_open.has(room) else VENTS[room][0]


## Nothing gets through there but the Mimic, once it knows how, see ItsWelds.
func is_welded(room: String) -> bool:
	return vents_sealed.has(room) or VENTS.has(room) and VENTS[room][0] == "blocked" and not vents_open.has(room)


## The welds are broken: the grille is off, from then on for everybody.
func break_weld(room: String) -> void:
	vents_sealed.erase(room)
	vents_open.erase(room)
	burst_vent(room)


## Blows that a front door takes, as it looks from outside: metal counts many times.
func _holds(path: String) -> float:
	var left: float = doors.get(path, 0)
	return left * METAL_HOLDS if left > 0.0 and is_metal(short(path)) else left


## Something tears the grille off, from either side. Everyone hears that.
func burst_vent(room: String) -> void:
	if vents_open.has(room) or vents_sealed.has(room):
		return
	vents_open[room] = true
	for path: String in [place(room), place(duct_of(room))]:
		if _game.is_loaded(path):
			for node: Node in _game.place_called(path).get_children():
				if node is Vent and node.room == room and node.kind != "drop":
					node.fly_off()


## A hole in the wall between two rooms.
func open_wall(a: String, ax: float, b: String, bx: float) -> void:
	if way_to(a, b):
		return
	_join(short(a), ax, short(b), bx, Way.CORNER)


func ways(from: String) -> Array:
	return _ways.get(from, [])


func way_to(from: String, to: String) -> Array:
	for way: Array in ways(from):
		if way[0] == to:
			return way
	return []


## What it sounds like when somebody goes through the door between two places. Metal, and whatever is no door, keeps the old sound.
func door_sound(from: String, to: String) -> String:
	var way := way_to(from, to)
	return "door" if way.is_empty() or way[3] != Way.DOOR or is_metal(short(from)) or is_metal(short(to)) else "door_opens"


## Whether a card is needed to get in there now.
func is_card_shut(path: String) -> bool:
	return CARD_DOORS.has(short(path)) and not forced.has(short(path))


## The same for people on foot, with what they carry among their `keys`.
func keeps_out(path: String, keys: Array) -> bool:
	return is_card_shut(path) and CARD_DOORS[short(path)][1] and not CARD_DOORS[short(path)][0] in keys


## The BACK_DOORS there for somebody with these `keys`, like the rest of `ways`. A broken one lets everybody through.
func back_ways(path: String, keys: Array) -> Array:
	var all := []
	for room: String in BACK_DOORS:
		var door: Array = BACK_DOORS[room]
		if WIDTHS.has(room) and (CARD_DOORS[room][0] in keys or forced.has(room)):
			if short(path) == room:
				all.append([place(door[0]), door[2], door[1], Way.INSIDE])
			elif short(path) == door[0]:
				all.append([place(room), door[1], door[2], Way.INSIDE])
	return all


## What somebody can put against the front door of an apartment from the hall, or null.
func boards_outside(path: String) -> Barricade:
	var room := short(path)
	if not is_apartment(room) or not ROOMS.has(room) or not _game.is_loaded(place(ROOMS[room][1])):
		return null
	for node in _game.place_called(place(ROOMS[room][1])).get_children():
		if node is RoomDoor and node.leads_to == path and not node is Vent:
			return node.barricade()
	return null


func is_shut_in(path: String) -> bool:
	var boards := boards_outside(path)
	return boards != null and boards.is_up()


func knows(path: String) -> bool:
	return _ways.has(path)


## The apartment that an upper storey belongs to, or the place itself.
static func home_of(name: String) -> String:
	while behind(name):
		name = behind(name)[0]
	return name


## An apartment and what is upstairs in it, or behind a door in there.
static func storeys(room: String) -> Array:
	return [room] + UPSTAIRS.keys().filter(func(up: String) -> bool: return home_of(up) == room)


## For another storey or a closet: the place it belongs to, where its way in is there, and where here. Or [].
static func behind(name: String) -> Array:
	return CLOSETS[name] if CLOSETS.has(name) else UPSTAIRS.get(name, [])


static func gets_out_of(sheets: int, most: int) -> float:
	return CLOSET_LETS * (1.0 - float(sheets) / maxf(most, 1.0))


## How much of a sound gets through the door of a closet. 1 everywhere else.
func _muffled(a: String, b: String) -> float:
	for path: String in [a, b]:
		var name := short(path)
		if CLOSETS.has(name):
			return gets_out_of(padded.get(name, 0), 5 if CLOSET_WIDTHS[name] > 500.0 else (4 if CLOSET_WIDTHS[name] > 400.0 else 3))
	return 1.0


func floor_of(path: String) -> int:
	var name := home_of(short(path))
	if ROOMS.has(name):
		name = ROOMS[name][1]
	if name != "stairs_low" and name.begins_with("stairs") or name.begins_with("duct") or name.begins_with("escape"):
		return name.get_slice("_", 1).to_int()
	if name == "stairs_low":
		return 24
	if name.begins_with("roof") or is_site(name): # see called_floor
		return 26 if not GameMap.is_own() else HALLS.keys().max()
	for floor_number: int in HALLS:
		if name in HALLS[floor_number]:
			return floor_number
	return 24


## The number people say, and that is on the wall. Up on 27 there are no homes and no mains, so everything that counts
## floors takes it for a part of 26.
func called_floor(path: String) -> int:
	return 27 if not GameMap.is_own() and (is_site(short(path)) or short(path) == "roof_access") else floor_of(path)


func width(path: String) -> float:
	return WIDTHS.get(short(path), CLOSET_WIDTHS.get(short(path), 1000.0))


func is_hall(path: String) -> bool:
	return HALLS.values().any(func(ring: Array) -> bool: return short(path) in ring)


## The hall of a floor where the stairs come out, and where in it.
static func at_stairs(floor_number: int) -> Array:
	for flight: Array in STAIRS:
		for i in [0, 2]:
			if flight[i].begins_with("hall_%d_" % floor_number) and flight[2] != "stairs_low":
				return [flight[i], flight[i + 1]]
	return []


## The elevator shaft between two floors.
static func is_shaft(a: String, b: String) -> bool:
	return _is_at_shaft(short(a)) and _is_at_shaft(short(b))


static func _is_at_shaft(name: String) -> bool:
	for number: int in SHAFT_AT:
		if SHAFT_AT[number][0] == name:
			return true
	return false


## Whether their rope hangs between these two.
func _is_roped(a: String, b: String) -> bool:
	return shaft_rope and mini(floor_of(a), floor_of(b)) >= shaft_low


## Hours of rope work that are missing before people can be pulled up from that floor.
func rope_left(number: int) -> float:
	return maxf(0.0, (TOP_ROPE - number + 1) * ROPE_TAKES - rope_work)


func is_rigged(number: int) -> bool:
	return rope_left(number) < 0.001


## How far down their rope system goes, or one floor above all of them.
func rigged_to() -> int:
	return TOP_ROPE + 1 - floori(rope_work / ROPE_TAKES + 0.001)


func is_lift_done() -> bool:
	return lift_work >= LIFT_TAKES


func _is_chained(way: Array, here: String) -> bool:
	var both := [short(here), short(way[0])]
	both.sort()
	return way[3] == Way.STAIRS and (chained and both == ["stairs_25", "stairs_26"] or escape_shut and both == ["escape_25", "escape_26"] or exit_shut and both == ["hall_24_south", "stairs_low"] or post_shut and both == ["stairs_20", "stairs_21"] or barricade_shut and both == ["stairs_22", "stairs_23"] or _is_locked_out(short(here), short(way[0])) or not hook_up and both == ["site_west", "stairs_26"] or not roof_open and both == ["roof", "roof_access"] or not ladder_down and both == ["escape_26", "site_north"] or not army_rope and both == ["hall_26_north", "roof"] or is_shaft(here, way[0]) and not _is_roped(here, way[0]) and not (shaft_is_way and floor_of(here) + floor_of(way[0]) == ItsShaft.TOP + ItsShaft.BOTTOM))


## The door between the stairs and floor 22, as long as nobody has opened it and the floor has no power. Its residents could get
## out, but they would not get back in, so they stay.
func _is_locked_out(here: String, there: String) -> bool:
	return floor_22_shut and not live.get(22, false) and here in ["stairs_22", "hall_22_south"] and there in ["stairs_22", "hall_22_south"]


## Somebody has opened the door from the stairs to floor 22, with a key, with cutters or from the hall. It stays open.
func open_floor_22() -> void:
	if not floor_22_shut:
		return
	floor_22_shut = false
	_game.sounds.play_from(place("stairs_22"), "locked", _game, 440.0, 0.7)


## Somebody has worked on the furniture on the stairs to floor 20 for so many hours. True once it is out of the way.
func clear_post(hours: float) -> bool:
	if post_shut:
		post_work = minf(POST_TAKES, post_work + hours)
		if post_work >= POST_TAKES:
			post_shut = false
			_falls_apart(POST_AT)
	return not post_shut


## The same for the heap between floor 23 and floor 22.
func clear_barricade(hours: float) -> bool:
	if barricade_shut:
		barricade_work = minf(BARRICADE_TAKES, barricade_work + hours)
		if barricade_work >= BARRICADE_TAKES:
			barricade_shut = false
			_falls_apart(BARRICADE_AT)
	return not barricade_shut


func _falls_apart(sides: Dictionary) -> void:
	for side: String in sides:
		_game.sounds.play_from(place(side), "wall_falls", _game, sides[side], 0.6)
		_game.mimic.hear_people(place(side), sides[side], 0.8)
		if _game.is_loaded(place(side)): # nobody is there to see it, but people come through
			for node: Node in _game.place_called(place(side)).get_children():
				if node is StairHeap and (node as StairHeap).is_small == (sides == BARRICADE_AT):
					node.is_open = true
					node.amount = node.amount if node.is_inside_tree() else 1.0


## Floor 20 is only reached by the stairs. Whoever blocked those took it off the elevator and shut the shaft there, for good.
static func has_no_shaft(number: int) -> bool:
	return number == 20 and not GameMap.is_own()


## Nobody gets to floor 20 or away from it as long as its stairs are blocked.
func is_cut_off(number: int) -> bool:
	return post_shut and number == 20 and not GameMap.is_own()


## The hall whose switch feeds a place.
func section_of(path: String) -> String:
	var name := home_of(short(path))
	return place(ROOMS[name][1]) if ROOMS.has(name) else path


func has_power(path: String) -> bool:
	if is_site(short(path)) and knows(path):
		return _site_runs()
	if not knows(path) or short(path).begins_with("stairs") or short(path).begins_with("escape") or short(path).begins_with("roof") or is_duct(path):
		return true
	if short(path) == MainPower.ROOM: # it does not hang on the box of its hall, but on its own cabinet
		return live.get(MainPower.FLOOR, false)
	var home := home_of(short(path))
	if home == Flats.HOME: # it hangs right on the generator, so that nobody begins in the dark
		return live[floor_of(path)]
	return home in OWN_POWER or live[floor_of(path)] and plugs[section_of(path)]


## The generator of a floor, or null where a map has none.
func generator_of(number: int) -> Generator:
	if not GENERATORS.has(number) or not GameMap.has(GENERATORS[number][0]):
		return null
	return _game.place_called(place(GENERATORS[number][0])).get_node_or_null("Generator") as Generator


func is_engine_on(number: int) -> bool:
	if not GENERATORS.has(number):
		return false
	var room := place(GENERATORS[number][0])
	if not _game.is_loaded(room) and not _game.kept_places.has(room): # nobody has been in there, so it stands still
		return false
	var engine := generator_of(number)
	return engine != null and engine.running


## Whether the elevator can stop there. On floor 26 the cabinet beside the generator has to be whole too. A floor without a machine room, on a map somebody made, only needs power in its hall.
func moves_lift(number: int) -> bool:
	var engine := generator_of(number)
	return engine.running and (number != MainPower.FLOOR or _game.mains.carries(number)) if engine else SHAFT_AT.has(number) and has_power(place(SHAFT_AT[number][0]))


## The intercoms hang on the supply of the whole floor, whichever of its halls have a spark plug.
func has_line(path: String) -> bool:
	return has_power(path) or live.get(floor_of(path), false)


## Ceiling lamps burn there, seen or not.
func is_bright(path: String) -> bool:
	if is_hall(path) and _game.clock.night() < 0.5 and _game.place_called(path).has_node("DayWindow"):
		return true
	if not is_hall(path) or not has_power(path):
		return false
	return _game.place_called(path).get_children().any(func(node: Node) -> bool:
		return node is PixelLight and node.kind == PixelLight.Kind.LAMP and node.switched_on)


## Whether a gate or a heap of furniture stands between two spots of a place.
func is_barred(path: String, from: float, to: float) -> bool:
	return _bars(path, from, to).size() > 0


func _bars(path: String, from: float, to: float) -> Array:
	if not _game.is_loaded(path):
		return []
	var found := []
	for door in _game.place_called(path).side_doors():
		if (door.position.x - from) * (door.position.x - to) < 0.0 and door.bars_mimics():
			found.append(door)
	return found


## How many pixels it is from one spot to another on the same floor, whatever is shut on the way. INF when there is no way.
func walk(from: String, from_x: float, to: String, to_x: float) -> float:
	var spots := [[0.0, from, from_x]]
	var done := {}
	var best := INF
	while not spots.is_empty():
		var nearest := 0
		for i in spots.size():
			if spots[i][0] < spots[nearest][0]:
				nearest = i
		var spot: Array = spots.pop_at(nearest)
		if spot[0] >= best:
			break
		var key := "%s %d" % [spot[1], spot[2]]
		if done.has(key):
			continue
		done[key] = true
		if spot[1] == to:
			best = minf(best, spot[0] + absf(spot[2] - to_x))
		for way: Array in ways(spot[1]):
			if not way[3] in [Way.VENT, Way.RISER] and floor_of(way[0]) == floor_of(from):
				spots.append([spot[0] + absf(spot[2] - way[1]), way[0], way[2]])
	return best


## The next way to take from one spot to another place, or [] when there is none.
## With `shuns_light` it goes round bright halls when it can, with `by_tin` it takes the ducts before the stairs, and with
## `stays_in` it never goes out under the sky, and with `no_locks` not through any door that would have to be broken in.
func route(from: String, from_x: float, to: String, to_x: float, shuns_light := false, only_on := -1, by_tin := false, stays_in := false, no_locks := false) -> Array:
	# A place counts once for each end one can come in from: a gate may stand between the two.
	var spots := [[0.0, from, from_x, []]] # cost, place, x, the first way taken
	var done := {}
	while not spots.is_empty():
		var nearest := 0
		for i in spots.size():
			if spots[i][0] < spots[nearest][0]:
				nearest = i
		var spot: Array = spots.pop_at(nearest)
		var here: String = spot[1]
		var key := "%s %d" % [here, spot[2]]
		if done.has(key):
			continue
		done[key] = true
		if here == to and not is_barred(here, spot[2], to_x):
			return spot[3]
		for way: Array in ways(here):
			if is_barred(here, spot[2], way[1]) or _is_chained(way, here):
				continue
			if stays_in and is_outside(way[0]) and not is_outside(here):
				continue
			if no_locks and way[3] == Way.DOOR and (_is_shut(way[0]) or here != from and _is_shut(here)):
				continue
			if only_on >= 0 and floor_of(way[0]) != only_on: # not round over another floor
				continue
			if way[3] == Way.VENT and not is_duct(here) and _vent_state(short(here), way) == "drop" and not shafts.has(short(here)): # only down
				continue
			if way[3] == Way.VENT and _vent_state(short(here) if is_duct(way[0]) else short(way[0]), way) == "blocked":
				continue
			if way[3] == Way.VENT and (not by_tin or has_low_vent(short(way[0])) or has_low_vent(short(here))) and not known_vents.has(short(here) if is_duct(way[0]) else short(way[0])):
				continue
			var cost: float = spot[0] + absf(spot[2] - way[1]) + 40.0 + LowGap.costs(_game, here, spot[2], way[1])
			if way[3] == Way.RISER:
				cost += 0.0 if by_tin else RISER_TAKES * (1.0 if not shuns_light else 6.0) # not on its rounds
			if by_tin and way[3] == Way.STAIRS:
				cost += STAIRS_BESIDE_TIN
			if way[3] == Way.DOOR:
				cost += 60.0 * maxf(_holds(way[0]), _holds(here))
				if known_shut.has(here):
					cost += SHUT_IN
			if way[3] == Way.VENT:
				cost += 300.0 + (LOW_VENT_TAKES if has_low_vent(short(way[0])) or has_low_vent(short(here)) else 0.0)
			if shuns_light and way[3] == Way.DOOR and way[0] != to and doors.get(way[0], 0) > 0 and _game.is_locked(short(way[0])): # nobody chases anybody
				cost += SHUNS_LIGHT * 2.0
			if shuns_light and is_bright(way[0]):
				cost += SHUNS_LIGHT
			if not done.has("%s %d" % [way[0], way[2]]): # it would only be passed over
				spots.append([cost, way[0], way[2], spot[3] if spot[3] else way])
	return []


func _is_shut(room: String) -> bool:
	return doors.get(room, 0) > 0 and _game.is_locked(short(room))


## Whether one gets from one place to the other through no more than so many doors, corners and stairs.
func is_within(from: String, to: String, most: int) -> bool:
	var seen := {from: true}
	var edge := [from]
	for i in mini(most, 12):
		var next := []
		for here: String in edge:
			for way: Array in ways(here):
				if way[0] == to:
					return true
				if not seen.has(way[0]):
					seen[way[0]] = true
					next.append(way[0])
		edge = next
	return from == to or most > 12


## Sounds of this moment: how loud each is in every place it has got to, where it comes from there, and which places are still
## open and which are done.
var _heard := {}
var _heard_at := []


## What is left of a sound somewhere else, and where it seems to come from there: [loudness, x].
## Good `ears` hear that many times further. Everybody around asks about the same sound one after the other, so how far it has
## been followed is kept until time goes on.
func carry(from: String, from_x: float, loudness: float, to: String, to_x: float, ears := 1.0) -> Array:
	var carries := CARRIES * ears
	if from == to:
		return [loudness - absf(from_x - to_x) / carries, from_x]
	var moment := [Engine.get_process_frames(), _game.clock.day, _game.clock.hour]
	if moment != _heard_at:
		_heard_at = moment
		_heard.clear()
	var sound := [from, from_x, loudness, ears]
	if not _heard.has(sound):
		_heard[sound] = [{from: loudness}, {from: from_x}, [from], {}]
	var loud: Dictionary = _heard[sound][0]
	var at: Dictionary = _heard[sound][1]
	var open: Array = _heard[sound][2]
	var done: Dictionary = _heard[sound][3]
	while not done.has(to) and not open.is_empty():
		var nearest := 0
		for i in range(1, open.size()):
			if loud[open[i]] > loud[open[nearest]]:
				nearest = i
		var here: String = open.pop_at(nearest)
		done[here] = true
		for way: Array in ways(here):
			if done.has(way[0]) or way[3] == Way.RISER or is_shaft(here, way[0]) and not _is_roped(here, way[0]): # those carry no sound to speak of
				continue
			var left: float = loud[here] - absf(at[here] - way[1]) / (carries * (ECHOES if short(here).begins_with("stairs") else 1.0)) - THROUGH_FURNITURE * _bars(here, at[here], way[1]).filter(func(bar: SideDoor) -> bool: return bar.hides()).size()
			match way[3]:
				Way.CORNER: left -= ROUND_CORNER
				Way.STAIRS: left -= DOWN_STAIRS * (2.0 if _is_chained(way, here) else 1.0)
				Way.INSIDE: left = (left - UP_INSIDE) * _muffled(here, way[0])
				Way.VENT: left *= THROUGH_VENT # tin carries it further than any door lets through
				Way.DOOR: left = left - ROUND_CORNER if doors.get(way[0], 0) + doors.get(here, 0) == 0 else left * THROUGH_DOOR
			if left > 0.0 and left > loud.get(way[0], 0.0):
				loud[way[0]] = left
				at[way[0]] = way[2]
				if not way[0] in open:
					open.append(way[0])
	return [loud[to] - absf(at[to] - to_x) / carries, at[to]] if done.has(to) else [0.0, to_x]
