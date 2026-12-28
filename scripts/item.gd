class_name Item
extends RefCounted
## One thing the survivor can find, carry or wear. Add new ones to ALL.

enum Size { SMALL, NORMAL, BAG }

## Where a piece of clothing is worn, in the order the inventory screen shows them.
const SLOTS := ["top", "jacket", "trousers", "shoes", "bag", "shoulder", "watch", "face", "hands", "belt", "clip"]

## Clothing has a `slot`; its picture on the survivor is art/clothes/<id>.png.
## `loud` is the noise it makes when it is thrown.
const ALL := {
	"hoodie": {name = "Grey hoodie", slot = "top", note = "Soft, and quiet."},
	"tee_white": {name = "White T-shirt", tears = true, slot = "top", note = "Clean enough."},
	"tee_red": {name = "Red T-shirt", tears = true, slot = "top", note = "From a company fun run."},
	"tee_black": {name = "Black T-shirt", tears = true, slot = "top", note = "Someone else's size, but it fits."},
	"shirt": {name = "Work shirt and tie", slot = "top", note = "Nobody is checking any more."},
	"jacket": {name = "Dark jacket", slot = "jacket", note = "Two deep pockets."},
	"suit": {name = "Suit jacket", slot = "jacket", note = "Badge on the lapel: D. Marsh."},
	"coat": {name = "Brown jacket", slot = "jacket", note = "Heavy canvas."},
	"old_hoodie": {name = "Green hoodie", slot = "top", note = "Washed thin. The hood hides a lot."},
	"red_hoodie": {name = "Red hoodie", slot = "top", note = "Easy to see from far away."},
	"black_hoodie": {name = "Black hoodie", slot = "top", note = "Something small is printed on the chest."},
	"detective_shirt": {name = "Rolled-up shirt", slot = "top", note = "Grey blue, with a red tie. The badge is on the belt."},
	"police_shirt": {name = "Police shirt", slot = "top", note = "Dark blue, with a number over the pocket."},
	"guard_shirt": {name = "Guard's shirt", slot = "top", note = "Pale blue. NIGHT DESK on the sleeve."},
	"work_shirt": {name = "Blue work shirt", slot = "top", note = "Oil on both cuffs."},
	"shirt_plain": {name = "Checked shirt", slot = "top", note = "Soft from thirty years of washing."},
	"scrubs": {name = "Blue scrubs", tears = true, slot = "top", note = "Ward 6. Four pockets, all empty."},
	"scrubs_green": {name = "Green scrubs", tears = true, slot = "top", note = "From the operating rooms."},
	"chef_jacket": {name = "Chef's jacket", slot = "top", note = "Two rows of buttons. Thick against hot fat."},
	"chef_black": {name = "Black chef's jacket", slot = "top", note = "It hides what the white one shows."},
	"game_tee": {name = "Printed T-shirt", tears = true, slot = "top", note = "A skull made of eighty squares."},
	"game_tee_blue": {name = "Blue printed T-shirt", tears = true, slot = "top", note = "From a tournament. Ninth place."},
	"army_shirt": {name = "Army shirt", slot = "top", note = "Olive green. A name tape: HOLT."},
	"navy_olive": {name = "Corpsman's uniform", slot = "top", size = Size.BAG, loud = 0.7, whole_outfit = true, holds = 8, charge = 1.0, burns = 2.0, armour = 0.2, stops = {"torso": 0.15, "arms": 0.5, "legs": 0.5, "head": 0.0}, air = [1.0, 900.0], note = "Helmet, mask, plates, boots. Red cross on the chest. All of it or nothing."},
	"navy_grey": {name = "Marine's uniform", slot = "top", size = Size.BAG, loud = 0.7, whole_outfit = true, holds = 8, charge = 1.0, burns = 2.0, armour = 0.2, stops = {"torso": 0.15, "arms": 0.5, "legs": 0.5, "head": 0.0}, air = [1.0, 900.0], note = "Helmet, mask, plates, boots. Shipboard grey. All of it or nothing."},
	"navy_flight": {name = "Pilot's uniform", slot = "top", size = Size.BAG, loud = 0.6, whole_outfit = true, holds = 7, charge = 1.0, burns = 1.5, armour = 0.35, stops = {"torso": 0.25, "arms": 0.7, "legs": 0.7}, air = [0.9, 600.0], note = "Flight suit, vest, cap and mask. Lighter than what the other two wore."},
	"body_armor": {name = "Body armor", slot = "jacket", armour = 0.45, stops = {"torso": 0.3}, note = "The same plates as the police wear. The name on it has been cut out. A holster sits across the front."},
	"police_vest": {name = "Police vest", slot = "jacket", armour = 0.45, stops = {"torso": 0.3}, note = "Plates in front and behind, pouches for magazines and a radio."},
	"guard_vest": {name = "Guard's vest", slot = "jacket", note = "SECURITY in yellow. No plates in it, but good pouches."},
	"guard_jacket": {name = "Guard's jacket", slot = "jacket", note = "SECURITY on the back, mostly peeled off."},
	"cardigan": {name = "Cardigan", slot = "jacket", note = "Hand-knitted. One button is new."},
	"flight_jacket": {name = "Flight jacket", slot = "jacket", note = "Sheepskin at the collar."},
	"courier_jacket": {name = "Courier jacket", slot = "jacket", note = "Orange, and it keeps the rain out."},
	"hi_vis": {name = "Reflective vest", slot = "jacket", note = "Made to be seen. That was before."},
	"scrub_trousers": {name = "Scrub trousers", slot = "trousers", note = "A string instead of a belt."},
	"overalls": {name = "Overalls", slot = "trousers", note = "A bib, two straps, nine pockets with holes."},
	"sweatpants": {name = "Sweatpants", slot = "trousers", note = "Worn since Thursday. Some Thursday."},
	"face_mask": {name = "Black respirator", loud = 0.2, slot = "face", size = Size.SMALL, air = [0.7, 240.0], note = "It covers everything below the eyes. Nobody can tell who is in there."},
	"master_key": {name = "Master key", loud = 0.3, size = Size.SMALL, keeps = true, note = "SECURITY, FL. 23. It opens the gates, power or not."},
	"staff_card": {name = "Staff card", loud = 0.1, size = Size.SMALL, keeps = true, note = "Building staff. For readers that still have power."},
	"kitchen_knife": {name = "Chef's knife", loud = 0.5, size = Size.SMALL, note = "Twenty centimetres, kept sharp. Good for one time."},
	"slacks": {name = "Black trousers", slot = "trousers", note = "Worn for a week now."},
	"jeans": {name = "Blue jeans", slot = "trousers", note = "Weekend jeans."},
	"cargo": {name = "Green work trousers", slot = "trousers", note = "Thick at the knees."},
	"sneakers": {name = "Sneakers", slot = "shoes", note = "Soft soles."},
	"dress": {name = "Office shoes", slot = "shoes", note = "Hard soles. They click."},
	"flight_trousers": {name = "Cargo trousers", slot = "trousers", note = "A deep pocket on each thigh."},
	"police_trousers": {name = "Police trousers", slot = "trousers", note = "Navy, with pads on the knees and a holster on the thigh."},
	"police_boots": {name = "Police boots", slot = "shoes", note = "Black, laced up high."},
	"flight_boots": {name = "Laced boots", slot = "shoes", note = "Worn soft. Laced to the ankle."},
	"boots": {name = "Work boots", slot = "shoes", note = "Solid. Not quiet."},
	"bag": {name = "Satchel", slot = "bag", size = Size.BAG, holds = 3, note = "Small and flat. Strong people get more in."},
	"flashlight": {name = "Shoulder flashlight", loud = 0.7, slot = "shoulder", size = Size.SMALL, charge = 0.6, note = "Clips on over anything."},
	"penlight": {name = "Penlight", loud = 0.3, size = Size.SMALL, charge = 0.8, note = "A doctor looks into eyes with it. Weak, but it lasts, and few notice it."},
	"hand_torch": {name = "Flashlight", loud = 0.7, size = Size.SMALL, charge = 0.6, note = "Yellow plastic, from a kitchen drawer. Held in the hand."},
	"heavy_torch": {name = "Heavy flashlight", loud = 0.9, charge = 0.7, note = "Black steel, as long as my arm. It throws light down a whole hall, and it is always hungry."},
	"candle": {name = "Candle", loud = 0.1, size = Size.SMALL, note = "Lit with a match or a lighter. It burns for a whole day."},
	"candle_stub": {name = "Candle stub", loud = 0.1, size = Size.SMALL, note = "A puddle of wax and a black wick."},
	"glow_green": {name = "Green glowstick", loud = 0.2, slot = "clip", size = Size.SMALL, note = "Bend it until it snaps. Nothing switches it off again."},
	"glow_orange": {name = "Orange glowstick", loud = 0.2, slot = "clip", size = Size.SMALL, note = "Bend it until it snaps. Nothing switches it off again."},
	"glow_blue": {name = "Blue glowstick", loud = 0.2, slot = "clip", size = Size.SMALL, note = "Bend it until it snaps. Nothing switches it off again."},
	"glow_pink": {name = "Pink glowstick", loud = 0.2, slot = "clip", size = Size.SMALL, note = "From some party. Bend it until it snaps. Nothing switches it off again."},
	"glow_uv": {name = "UV glowstick", loud = 0.2, slot = "clip", size = Size.SMALL, note = "From some party. Everything white shines beside it. Nothing switches it off again."},
	"glow_spent": {name = "Spent glowstick", loud = 0.2, size = Size.SMALL, note = "Grey, and as dark as everything else."},
	"watch": {name = "Wristwatch", slot = "watch", size = Size.SMALL, note = "Still keeping time."},
	"alarm_clock": {name = "Alarm clock", loud = 0.75, size = Size.SMALL, note = "Two bells on top. Loud enough for two floors."},
	"phone": {name = "Phone", loud = 0.6, size = Size.SMALL, note = "No signal for days."},
	"water": {name = "Bottle of water", loud = 0.6, size = Size.SMALL, verb = "Drink", gives = {"water": 0.4}, leaves = "bottle", note = "Half a litre."},
	"bottle": {name = "Empty bottle", loud = 0.95, breaks = true, size = Size.SMALL, note = "A tap would fill it."},
	"whisky": {name = "Whisky", loud = 0.95, breaks = true, size = Size.SMALL, verb = "Take a sip", sips = 6, gives = {"sanity": 0.12, "water": -0.03, "alcohol": 1.0}, leaves = "bottle", note = "Strong. It helps for a while."},
	"beans": {name = "Canned beans", loud = 0.8, size = Size.SMALL, opens = "open_beans", note = "A big can, shut tight. It takes a can opener."},
	"open_beans": {name = "Opened beans", loud = 0.8, size = Size.SMALL, verb = "Eat", gives = {"food": 0.45, "calories": 800.0}, leaves = "can", cooks = "hot_beans", note = "Better hot."},
	"can_opener": {name = "Can opener", loud = 0.4, size = Size.SMALL, sips = 10, note = "The wheel is worn. It won't last forever."},
	"mre": {name = "Field ration", loud = 0.3, size = Size.SMALL, verb = "Eat", gives = {"food": 0.5, "calories": 1200.0, "sanity": 0.04}, note = "Navy issue. Warms itself when it gets wet."},
	"noodles": {name = "Dry noodles", loud = 0.3, size = Size.SMALL, verb = "Eat", gives = {"food": 0.2, "calories": 350.0}, cooks = "hot_noodles", note = "Hard as wood until they are cooked."},
	"hot_beans": {name = "Hot beans", loud = 0.8, size = Size.SMALL, verb = "Eat", gives = {"food": 0.6, "calories": 900.0, "sanity": 0.1}, leaves = "can", note = "Steaming."},
	"hot_noodles": {name = "Hot noodles", loud = 0.5, size = Size.SMALL, verb = "Eat", gives = {"food": 0.45, "water": 0.1, "calories": 650.0, "sanity": 0.1}, note = "They smell like a normal evening."},
	"burnt_food": {name = "Burnt food", loud = 0.4, size = Size.SMALL, verb = "Eat", gives = {"food": 0.15, "calories": 250.0, "sanity": -0.04}, note = "Black at the bottom."},
	"can": {name = "Empty can", loud = 0.85, size = Size.SMALL, note = "It smells. Good for throwing."},
	"sheet": {name = "Bed sheet", loud = 0.15, tears = 3, note = "Good for three strips."},
	"trash_bag": {name = "Trash bag", loud = 0.2, size = Size.SMALL, note = "For garden waste. Big enough for a person, if I have to."},
	"curtain": {name = "Curtain", loud = 0.15, tears = 3, note = "Heavy cloth. Good for three strips."},
	"short_rope": {name = "Short rope", loud = 0.15, size = Size.SMALL, note = "Two strips, knotted. Long enough for one shaft."},
	"sheet_rope": {name = "Sheet rope", loud = 0.2, note = "Long enough for one floor. The knots will hold. Probably."},
	"book": {name = "Book", loud = 0.4, note = "Somebody folded a page."},
	"mug": {name = "Mug", loud = 0.9, breaks = true, size = Size.SMALL, note = "A dry ring at the bottom."},
	"bowl": {name = "Bowl", loud = 0.95, breaks = true, note = "China. It would not land quietly."},
	"jug": {name = "Coffee pot", loud = 0.95, breaks = true, note = "Cold for a week."},
	"photo": {name = "Framed photo", loud = 0.8, breaks = true, size = Size.SMALL, note = "People who look happy. I don't know any of them."},
	"grappling_hook": {name = "Grappling hook", loud = 0.7, note = "Bent metal on a sheet rope. Hold the left mouse button and throw it at something high."},
	"crowbar": {name = "Crowbar", loud = 0.85, note = "Opens what was never meant to open. Not quietly."},
	"flare": {name = "Signal flare", loud = 0.3, size = Size.SMALL, verb = "Light it", gives = {}, note = "Burns for a few minutes. Lit on the roof or a balcony it calls a helicopter, a day later. Everything else sees it too."},
	"flashbang": {name = "Flashbang", loud = 1.6, size = Size.SMALL, note = "It stops the thing for a while. Hold the left mouse button and throw it. Then look away."},
	"glass_shard": {name = "Glass shard", loud = 0.5, breaks = true, size = Size.SMALL, note = "Sharp on every side. It needs a grip."},
	"shiv": {name = "Shiv", loud = 0.4, size = Size.SMALL, note = "Glass and cloth. Good for one time."},
	"scrap_metal": {name = "Scrap metal", loud = 0.7, size = Size.SMALL, note = "Thin strips. Two of them make a pick."},
	"electric_scrap": {name = "Electrical scrap", loud = 0.5, size = Size.SMALL, note = "A board, some wire, a relay. It repairs an intercom."},
	"rf_module": {name = "RF power module", loud = 0.4, size = Size.SMALL, note = "Five pins on a metal plate, 60 watts, new. Without one a two-way radio still hears everybody, and nobody hears it."},
	"p12": {name = "P12 pistol", loud = 0.7, size = Size.SMALL, charge = 0.7, note = "Twelve rounds in its magazine, a light below the barrel. It won't kill what is out there, but everybody will hear it."},
	"silencer": {name = "Silencer", loud = 0.3, size = Size.SMALL, note = "It goes on the barrel of a P12. A shot is no louder than something that falls over, and hardly any fire comes out."},
	"p12_magazine": {name = "P12 magazine", loud = 0.4, size = Size.SMALL, note = "For the P12. Loose rounds go in by hand, one at a time."},
	"mp5": {name = "MP5", loud = 0.85, straps = true, note = "A soldier's. Thirty rounds, gone in under three seconds. Every floor will hear it."},
	"mp5_magazine": {name = "MP5 magazine", loud = 0.4, size = Size.SMALL, note = "For the MP5. Loose rounds go in by hand, one at a time."},
	"bullets_9mm": {name = "9mm bullets", loud = 0.3, size = Size.SMALL, note = "They fit the MP5, not the P12."},
	"shotgun": {name = "Shotgun", loud = 0.9, straps = true, charge = 0.7, note = "Police issue, eight shells, a light below the barrel. Up close one is enough for a person, not for the monster. The whole building will know."},
	"shells_12": {name = "Shotgun shells", loud = 0.3, size = Size.SMALL, note = "12 gauge, buckshot. They go in one at a time."},
	"bullets_45": {name = "Bullets", loud = 0.3, size = Size.SMALL, note = ".45, brass and lead. They fit the P12."},
	"escape_key": {name = "Key, red cap", loud = 0.3, size = Size.SMALL, keeps = true, note = "FIRE ESCAPE is scratched into the cap."},
	"batteries": {name = "Batteries", loud = 0.4, size = Size.SMALL, note = "Two of them. Not tested."},
	"bandage": {name = "Bandage", loud = 0.15, size = Size.SMALL, note = "One roll, unopened."},
	"blood_bag": {name = "Blood bag", loud = 0.2, size = Size.SMALL, note = "O negative, one unit, with a line and a needle. Still cool."},
	"cloth": {name = "Torn cloth", loud = 0.15, size = Size.SMALL, note = "Better than nothing. Not clean."},
	"disinfectant": {name = "Disinfectant", loud = 0.5, size = Size.SMALL, note = "Enough for one more time."},
	"sewing_kit": {name = "Sewing kit", size = Size.SMALL, keeps = true, note = "Needle and strong thread."},
	"slat": {name = "Wooden board", loud = 0.7, note = "Two of them across a door hold for a while."},
	"splint": {name = "Splint", loud = 0.5, note = "Two slats and some strips of sheet."},
	"lockpick": {name = "Lockpick", loud = 0.15, size = Size.SMALL, note = "Thin steel. Good for one lock, then it stays in there."},
	"screwdriver": {name = "Screwdriver", loud = 0.4, size = Size.SMALL, keeps = true, note = "For tight grilles. Quieter than a boot."},
	"power_driver": {name = "Cordless screwdriver", loud = 0.6, size = Size.SMALL, keeps = true, note = "Four screws in no time. It whines."},
	"card_breaker": {name = "Keycard breaker", loud = 0.5, size = Size.SMALL, keeps = true, charge = 0.8, note = "Built on a kitchen table. Four numbers, and any card reader opens. Once."},
	"medkit": {name = "First aid kit", loud = 0.4, sips = 3, note = "Dressings, wipes, tape. NYPD on the lid."},
	"trauma_kit": {name = "Surgeon's kit", loud = 0.4, sips = 8, note = "Needles, clean gauze, clamps. Everything for one bad night."},
	"goggles": {name = "Night goggles", loud = 0.6, size = Size.SMALL, charge = 0.6, note = "They need no light. Nothing sees them."},
	"slippers": {name = "Cashmere slippers", slot = "shoes", note = "Four hundred dollars, and not a sound."},
	"trek_pack": {name = "Hiking pack", slot = "bag", size = Size.BAG, holds = 6, note = "Side pockets, a rain cover. It was never on a mountain."},
	"duffel": {name = "Military duffel bag", slot = "bag", size = Size.BAG, holds = 8, note = "Olive canvas, one strap. The most room there is."},
	"police_pack": {name = "Police backpack", slot = "bag", size = Size.BAG, holds = 8, note = "Black nylon, POLICE on the back. Deep, with a stiff back."},
	"tool_belt": {name = "Tool belt", loud = 0.4, slot = "belt", size = Size.SMALL, loops = 2, note = "Two loops for what has to be quick. A big tool hangs there too."},
	"key_card": {name = "Black key card", loud = 0.1, size = Size.SMALL, keeps = true, note = "26 in gold letters. For the elevator."},
	"receiver": {name = "Pocket radio", loud = 0.5, size = Size.SMALL, charge = 0.7, note = "It only receives. When it is on, other things come through as well."},
	"police_radio": {name = "Police radio", loud = 0.5, size = Size.SMALL, charge = 0.8, note = "A strip of tape on it says 482.106 MHz. The police talk there. So can I."},
	"army_radio": {name = "Military radio", loud = 0.5, size = Size.SMALL, charge = 0.8, note = "138.475 MHz is written on the back. The soldiers talk there. So can I."},
	"headphones": {name = "Headphones", loud = 0.2, size = Size.SMALL, note = "They fit a small radio."},
	"sleeping_bag": {name = "Sleeping bag", loud = 0.1, note = "Rolled up. Somewhere quiet, and it is a bed."},
	"thermometer": {name = "Thermometer", loud = 0.2, size = Size.SMALL, note = "Red line, black numbers. Better than my skin."},
	"spark_plug": {name = "Spark plug", loud = 0.4, size = Size.SMALL, note = "For a generator. Good for about a week."},
	"repaired_plug": {name = "Repaired plug", loud = 0.4, size = Size.SMALL, note = "The crack is closed with solder. Good for about three days."},
	"broken_plug": {name = "Broken spark plug", loud = 0.4, size = Size.SMALL, note = "Cracked. A bit of electrical scrap would fix it."},
	"makeshift_plug": {name = "Makeshift plug", loud = 0.4, size = Size.SMALL, note = "Wire, tin and hope. Good for about three days."},
	"blood_kit": {name = "Blood test kit", size = Size.SMALL, loud = 0.5, note = "Needles, tubes, and the box that looks at blood. The soldiers have only this one."},
	"repair_kit": {name = "Repair kit", loud = 0.7, note = "Pliers, tape, wire, hose clamps. For engines and lines."},
	"toolbox": {name = "Toolbox", loud = 0.8, sips = 3, note = "A crowbar, a grinder with half a disc, parts for switches. It repairs a hall switch, or opens a door that has no key for me. Steel ones too."},
	"field_kit": {name = "Field kit", loud = 0.4, size = Size.SMALL, sips = 3, note = "Navy issue. A short pry bar, a cutter, wire. It does what a toolbox does."},
	"spotlight": {name = "Stage light", loud = 0.7, note = "A small spotlight on a stand. Bright enough for a roof."},
	"fire_axe": {name = "Fire axe", loud = 0.9, note = "Heavy. Made for doors."},
	"sleeping_pills": {name = "Sleeping pills", loud = 0.3, size = Size.SMALL, verb = "Take one", sips = 4, gives = {"drowsy": 1.0}, note = "One, and I am gone within a minute."},
	"beta_blockers": {name = "Beta blockers", loud = 0.3, size = Size.SMALL, verb = "Take one", sips = 5, gives = {"sanity": 0.18}, note = "They keep the heart quiet."},
	"painkillers": {name = "Painkillers", loud = 0.3, size = Size.SMALL, verb = "Take one", sips = 6, gives = {"numb": 6.0}, note = "It still hurts. It just matters less."},
	"rag_mask": {name = "Rag mask", loud = 0.1, slot = "face", size = Size.SMALL, air = [0.55, 60.0], note = "Two layers of cloth, tied at the back. Enough for the smell of the dead, and a minute in thick gas."},
	"balaclava": {name = "Balaclava", loud = 0.1, slot = "face", size = Size.SMALL, air = [0.4, 45.0], note = "Black wool with one slit. Nobody can tell who is in there."},
	"bandana": {name = "Red bandana", loud = 0.1, slot = "face", size = Size.SMALL, air = [0.4, 45.0], note = "Folded once and tied at the back. Better for looks than for bad air."},
	"sewn_mask": {name = "Cloth mask", loud = 0.1, slot = "face", size = Size.SMALL, air = [0.65, 90.0], note = "Cut from a shirt, stitched by hand. Enough for the smell of the dead, and a minute and a half in thick gas."},
	"n95": {name = "N95 mask", loud = 0.1, slot = "face", size = Size.SMALL, air = [0.85, 180.0], note = "From a hospital. It lasts a few minutes in thick gas, but not in the thickest."},
	"gas_mask": {name = "Gas mask", loud = 0.5, slot = "face", air = [1.0, 420.0], note = "Nothing gets through while the filter lasts, not even the thickest gas."},
	"filter": {name = "Filter", loud = 0.4, size = Size.SMALL, note = "For a gas mask. It goes in by itself when the old one is full."},
	"broom": {name = "Broom", loud = 0.6, note = "Clears a stretch of floor. Not blood."},
	"hand_broom": {name = "Hand broom", loud = 0.4, size = Size.SMALL, note = "Dust, dirt and prints. On my knees, but it fits a pocket."},
	"cleaner": {name = "Cleaning spray", loud = 0.4, size = Size.SMALL, sips = 12, note = "Takes blood off, and what hands leave. Lemon."},
	"work_gloves": {name = "Work gloves", loud = 0.15, slot = "hands", size = Size.SMALL, note = "Thick leather."},
	"police_gloves": {name = "Police gloves", loud = 0.1, slot = "hands", size = Size.SMALL, note = "Black and thin at the fingers."},
	"latex_gloves": {name = "Latex gloves", loud = 0.05, slot = "hands", size = Size.SMALL, note = "Thin. They leave next to nothing on a handle."},
	"felt_shoes": {name = "Felt shoes", slot = "shoes", note = "Grey felt, soft underneath."},
	"welder": {name = "Welder", loud = 0.95, both_hands = true, note = "It takes both hands. Bright, and not quiet."},
	"welding_mask": {name = "Welding mask", loud = 0.7, slot = "face", note = "One dark window. Nothing for bad air."},
	"dog_tag": {name = "Dog tag", loud = 0.1, size = Size.SMALL, keeps = true, note = "Name, number, blood type. Somebody wants this back."},
	"police_badge": {name = "My badge", loud = 0.15, slot = "clip", size = Size.SMALL, keeps = true, note = "NYPD. Whoever is still on the job knows what that means, if they can see it."},
	"roof_card": {name = "Roof keycard", loud = 0.1, size = Size.SMALL, keeps = true, note = "ROOF ACCESS, and below it NYPD. For the door above the construction site."},
	"nypd_keycard": {name = "NYPD keycard", loud = 0.1, size = Size.SMALL, keeps = true, note = "For the steel doors of the checkpoint on floor 20: the control room and the cells. Not the gun safe."},
	"keycard": {name = "Keycard", loud = 0.1, size = Size.SMALL, keeps = true, note = "It opens and locks one front door."},
	"id_card": {name = "My ID", loud = 0.1, size = Size.SMALL, keeps = true, note = "I looked awake back then."},
	"military_id": {name = "My military ID", loud = 0.1, size = Size.SMALL, keeps = true, note = "The number on it is mine. They can look it up."},
	"wallet": {name = "Wallet", loud = 0.15, size = Size.SMALL, keeps = true, holds = 12, note = "Cards and IDs go in by themselves. Click to open it."},
	"other_id": {name = "ID", loud = 0.1, size = Size.SMALL, note = "Not my face."},
	"passcode": {name = "Slip with a code", loud = 0.05, size = Size.SMALL, note = "40117. For the computer. I was told to learn it by heart."},
	"key_2506": {name = "Key, blue tag", loud = 0.3, size = Size.SMALL, note = "2506 on the tag. The building manager."},
	"key_2401": {name = "Key, red tag", loud = 0.3, size = Size.SMALL, note = "2401 on the tag."},
	"motion_sensor": {name = "Motion sensor", loud = 0.4, size = Size.SMALL, note = "Sticks to a wall, or stands anywhere. It tells a computer when something moves."},
	"tripod_camera": {name = "Tripod camera", loud = 0.7, note = "Three legs and a lens. Set up and connected, a computer shows what it sees."},
	"uv_stand": {name = "UV light", loud = 0.8, note = "Violet tubes on a folding stand, EVIDENCE LAB stencilled on the tin. The cable goes to the generator, nowhere else."},
	"puck_light": {name = "Puck light", loud = 0.4, size = Size.SMALL, charge = 0.8, note = "Sticks to a wall, or lies anywhere. Push it and it shines, for nearly two days."},
	"led_strip_blue": {name = "Blue LED strip", loud = 0.2, size = Size.SMALL, charge = 0.8, note = "Glue on the back and a box for batteries. Somebody had it behind their TV."},
	"led_strip_pink": {name = "Pink LED strip", loud = 0.2, size = Size.SMALL, charge = 0.8, note = "Glue on the back and a box for batteries. It makes any room look like a bar."},
	"led_strip_green": {name = "Green LED strip", loud = 0.2, size = Size.SMALL, charge = 0.8, note = "Glue on the back and a box for batteries. It makes everybody look sick."},
	"lantern": {name = "Camping lantern", loud = 0.6, size = Size.SMALL, charge = 0.8, note = "Lights a whole room, for two days. No flame, no smell."},
	"work_light": {name = "Work light", loud = 0.8, charge = 0.8, note = "Two lamps on a tripod, one to each side. As bright as a hall with power, but it eats its batteries in half a day."},
	"can_wire": {name = "Tripwire with cans", loud = 0.7, size = Size.SMALL, note = "Hang it across a hall or behind a door. It needs no batteries, and it rattles once."},
	"warning_lamp": {name = "Warning lamp", loud = 0.6, size = Size.SMALL, charge = 0.8, note = "It wails when somebody comes past. The tags that came with it are for those it should let through."},
	"usb_stick": {name = "USB stick", loud = 0.1, size = Size.SMALL, note = "Eight gigabytes. It carries programs from one computer to another."},
	"laptop": {name = "Laptop", loud = 0.7, note = "It fits into a bag. To use it I need it in my hands."},
	"cigarettes": {name = "Cigarettes", loud = 0.4, size = Size.SMALL, note = "Most of a pack."},
	"matches": {name = "Matches", loud = 0.4, size = Size.SMALL, note = "They rattle."},
	"lighter": {name = "Lighter", loud = 0.4, size = Size.SMALL, note = "Nearly empty."},
}

## Two things that become one when they are combined.
const MAKES := [["slat", "cloth", "splint"], ["slat", "bandage", "splint"],
	["cloth", "cloth", "short_rope"], ["short_rope", "short_rope", "sheet_rope"], ["cloth", "disinfectant", "bandage"],
	["glass_shard", "cloth", "shiv"], ["scrap_metal", "scrap_metal", "lockpick"], ["broken_plug", "electric_scrap", "repaired_plug"]]

## What the crafting page offers: the thing, what it takes, how many come out, the seconds it takes, and the bench it
## needs, if any.
const CRAFTS := [["cloth", {"sheet": 1}, 3, 2.0], ["cloth", {"curtain": 1}, 3, 2.0], ["sheet_rope", {"cloth": 4}, 1, 6.0],
	["bandage", {"cloth": 1, "disinfectant": 1}, 1, 3.0], ["splint", {"slat": 1, "cloth": 1}, 1, 3.0],
	["rag_mask", {"cloth": 2}, 1, 3.0], ["scrap_metal", {"can": 1}, 1, 2.0], ["lockpick", {"scrap_metal": 2}, 1, 4.0], ["grappling_hook", {"sheet_rope": 1, "scrap_metal": 2}, 1, 9.0, "workbench"], ["shiv", {"glass_shard": 1, "cloth": 1}, 1, 3.0],
	["repaired_plug", {"broken_plug": 1, "electric_scrap": 1}, 1, 5.0], ["makeshift_plug", {"scrap_metal": 2, "electric_scrap": 2}, 1, 8.0],
	["motion_sensor", {"electric_scrap": 2, "batteries": 1}, 1, 8.0, "workbench"],
	["puck_light", {"can": 1, "electric_scrap": 1, "batteries": 1}, 1, 6.0, "workbench"], ["warning_lamp", {"can": 1, "electric_scrap": 3, "batteries": 1}, 1, 10.0, "workbench"],
	["can_wire", {"can": 2, "short_rope": 1}, 1, 5.0]]

## How loud it is to make something of these, for whoever listens. The designer: that is a normal sound, so even with cloth it
## gets through one door. Less in a padded closet.
const WORKED := {"can": 0.52, "scrap_metal": 0.52, "slat": 0.5, "glass_shard": 0.48}
const WORKED_SOFT := 0.45

## Hours that a spark plug lasts while its generator runs: a week, and three days for those that somebody repaired or made.
const PLUG_LASTS := {"spark_plug": 168.0, "repaired_plug": 72.0, "makeshift_plug": 72.0}

## Behind the number of a gun without its magazine, "p12:1/bare", and of one with a silencer, "p12:12/silenced". Both: "p12:1/bare/silenced".
const BARE := "/bare"
const SILENCED := "/silenced"
## So many of these fit into one spot.
const STACKS := {"cloth": 3, "trash_bag": 3, "slat": 4, "electric_scrap": 3, "bullets_45": 12, "bullets_9mm": 15, "shells_12": 8}

## Things with an alarm: seconds it rings, how loud, and its sound.
const RINGS := {"watch": [20.0, 1.1, "beep"], "alarm_clock": [40.0, 2.4, "clock_rings"],
	"navy_olive": [20.0, 1.1, "beep"], "navy_grey": [20.0, 1.1, "beep"], "navy_flight": [20.0, 1.1, "beep"]}

## What clothes do besides looking like something. `warm` is in degrees; the others are shares of what is left behind
## without them: prints, smudges from touching, and `steps` for how loud the feet are.
const WEARS := {
	"hoodie": {warm = 4.0}, "tee_white": {warm = 1.0}, "tee_red": {warm = 1.0}, "tee_black": {warm = 1.0},
	"shirt": {warm = 1.5}, "jacket": {warm = 4.0}, "suit": {warm = 3.0}, "coat": {warm = 7.0},
	"old_hoodie": {warm = 4.0, steps = 0.95}, "red_hoodie": {warm = 4.0}, "black_hoodie": {warm = 4.0},
	"police_shirt": {warm = 2.0}, "detective_shirt": {warm = 1.5}, "guard_shirt": {warm = 2.0}, "work_shirt": {warm = 2.0}, "shirt_plain": {warm = 2.5},
	"scrubs": {warm = 1.0}, "scrubs_green": {warm = 1.0}, "chef_jacket": {warm = 2.5}, "chef_black": {warm = 2.5},
	"game_tee": {warm = 1.0}, "game_tee_blue": {warm = 1.0}, "army_shirt": {warm = 2.0},
	"police_vest": {warm = 2.5, steps = 1.05}, "body_armor": {warm = 2.5, steps = 1.05}, "guard_jacket": {warm = 5.0}, "guard_vest": {warm = 2.0},
	"cardigan": {warm = 5.0}, "flight_jacket": {warm = 7.0}, "courier_jacket": {warm = 4.0}, "hi_vis": {warm = 1.0},
	"scrub_trousers": {warm = 1.0}, "overalls": {warm = 2.5}, "sweatpants": {warm = 2.5, steps = 0.95},
	"slacks": {warm = 1.5}, "jeans": {warm = 2.0}, "cargo": {warm = 2.5}, "flight_trousers": {warm = 2.5}, "police_trousers": {warm = 2.5},
	"sneakers": {warm = 1.0, print = 1.0, steps = 1.0}, "dress": {warm = 0.5, print = 0.8, steps = 1.3}, "boots": {warm = 1.5, print = 1.5, steps = 1.2},
	"flight_boots": {warm = 1.5, print = 1.5, steps = 1.2}, "police_boots": {warm = 1.5, print = 1.5, steps = 1.2},
	"slippers": {warm = 0.5, print = 0.4, steps = 0.6}, "felt_shoes": {warm = 1.0, print = 0.3, steps = 0.7},
	"navy_olive": {warm = 18.0, print = 0.3, touch = 0.1, steps = 0.6}, "navy_grey": {warm = 18.0, print = 0.3, touch = 0.1, steps = 0.6},
	"navy_flight": {warm = 16.0, print = 0.3, touch = 0.1, steps = 0.6},
	"work_gloves": {warm = 0.5, touch = 0.25}, "latex_gloves": {touch = 0.1}, "police_gloves": {warm = 0.5, touch = 0.15},
}

## What these ids of older games became.
const NOW := {"colt45": "p12", "turnout_coat": "jacket", "turnout_trousers": "cargo", "key_2506": "keycard:apt_2506", "key_2401": "keycard:apt_2401"}
## Shown for things whose own pictures are not drawn yet.
const LOOKS_LIKE := {"other_id": "id_card", "military_id": "id_card", "police_badge": "police_shield", "nypd_keycard": "roof_card"}

## What fits into a wallet. All of it is found, shown and used from in there as if it were in a pocket.
const CARDS := ["keycard", "key_card", "staff_card", "roof_card", "nypd_keycard", "id_card", "other_id", "military_id", "passcode", "police_badge"]

const STICK := "usb_stick"
const LAPTOP := "laptop"

const BROKEN := "broken"

static var _pictures := {}

var id := ""
## For keycards: the apartment that it opens. For books: the title. For the ID of somebody else: whose it is.
var room := ""
## What is in it, for bags. A bag keeps its contents when it is taken off.
var inside: Array = []
## How full its batteries are, from 0 to 1. Below 0 for things that take none.
var charge := -1.0
## For what has plates in it: they saved somebody from one grab, and are good for nothing since. See Main.vest_holds.
var is_broken := false
## For phones: the messages that were read.
var opened: Array = []
## For phones: photos of notes, newest first. Each is title, words, place and day.
var notes: Array = []
## For lockpicks: how many mistakes it has taken.
var bent := 0
## For the pocket radio: whether it runs, and whether headphones are plugged in.
var runs := false
var quiet := false
## Lies on its side in a pocket, a bag or a drawer.
var turned := false
## In MHz, for a radio whose knob was turned, see Handsets.
var tuned := ""
## For bottles that are not emptied at once.
var sips := 0
## For masks: how much of the filter is left, from 0 to 1.
var air := 1.0
## For what is in RINGS: the hour the alarm goes off, whether it is set, and seconds it still rings.
var alarm_at := -1.0
var alarm_on := false
var ringing := 0.0


## For whole outfits: how much of it is still in one piece, from 0 to 1. Bullets and claws took the rest.
var whole := 1.0
## More than one only for what is in STACKS.
var count := 1
## For guns and their magazines: how many are in there.
var rounds := 0
## A gun without its magazine, see Guns.take_out.
var bare := false
## A gun with a silencer on its barrel, see Guns.SILENCER. That belongs to the gun until it is taken off.
var silenced := false
## For what Gadgets sets up: its number, once it stood somewhere. Computers know it by that.
var tag := 0
## For spark plugs, and for candles: hours of use until it burns out.
var lasts := 0.0
## For glowsticks: the hour since the first day at which they are dark again. Below 0 while they were never cracked. For
## candles the same while they burn, and below 0 while they don't.
var glows_until := -1.0
## For USB sticks: `programs`. For laptops: everything that makes it this one and no other, see Hauling.OF_LAPTOP.
var about := {}
## For hot food: hours since the first day until which it stays hot.
var hot_until := -1.0


## Keycards are written as "keycard:apt_2504", several of what is in STACKS as "bullets_45:4".
func _init(item_id: String) -> void:
	var parts: PackedStringArray = str(NOW.get(item_id, item_id)).split(":", true, 1)
	id = parts[0]
	room = parts[1] if parts.size() > 1 else ""
	if STACKS.has(id) and room.is_valid_int():
		count = clampi(room.to_int(), 1, STACKS[id])
		room = ""
	elif Guns.holds(id) and room.get_slice("/", 0).is_valid_int(): # "p12_magazine:6"
		bare = BARE in room
		silenced = SILENCED in room
		rounds = clampi(room.get_slice("/", 0).to_int(), 0, Guns.most(id))
		room = ""
	elif Glowstick.COLORS.has(id) and room: # "glow_green:31.5", already cracked
		glows_until = room.to_float()
		room = ""
	elif id == Candle.ID and room: # "candle:18.5", so many hours are left of it
		lasts = room.to_float()
		room = ""
	elif id in Toolbox.ITEMS and room.is_valid_int(): # "toolbox:2", for so many more jobs
		about = {left = clampi(room.to_int(), 1, Toolbox.USES)}
		room = ""
	elif has_plates() and room == BROKEN: # "police_vest:broken"
		is_broken = true
		room = ""
	elif id == STICK: # "usb_stick:cctv_26,netscan"
		about = {programs = Array(room.split(",", false))}
		room = ""
	inside.resize(maxi(ALL[id].get("holds", 0), Packing.places(Packing.shape_of(id)) if Packing.ROOM.has(id) else 0))
	charge = ALL[id].get("charge", -1.0)
	if SetLights.ALL.has(id) and room: # "lantern:0.35", so much is left in its batteries
		charge = clampf(room.to_float(), 0.0, 1.0)
		room = ""
	sips = about.get("left", ALL[id].get("sips", 0))
	about.erase("left")
	runs = id in Handsets.ITEMS.values() # nobody on duty switches it off
	lasts = PLUG_LASTS.get(id, lasts)
	if id == Candle.ID and lasts <= 0.0:
		lasts = Candle.LASTS


## What `_init` makes the same thing of again, for those who only remember ids.
func code() -> String:
	if STACKS.has(id):
		return "%s:%d" % [id, count]
	if Guns.holds(id):
		return "%s:%d%s%s" % [id, rounds, BARE if bare else "", SILENCED if silenced else ""]
	if id == Candle.ID:
		return id if lasts >= Candle.LASTS else "%s:%.1f" % [id, lasts]
	if id in Toolbox.ITEMS:
		return Toolbox.code_of(id, sips)
	if glows_until >= 0.0:
		return "%s:%.3f" % [id, glows_until]
	if SetLights.ALL.has(id):
		return "%s:%.2f" % [id, charge]
	if is_broken:
		return "%s:%s" % [id, BROKEN]
	if id == STICK and programs():
		return "%s:%s" % [id, ",".join(programs())]
	return "%s:%s" % [id, room] if room else id


## What is on a USB stick: ids of Programs. Changing the list changes the stick.
func programs() -> Array:
	return about.get_or_add("programs", [])


func title() -> String:
	if id == "book" and room:
		return "\"%s\"" % room
	if id == "other_id":
		return "ID of %s" % room if room else "Somebody's ID"
	if id == Teamwork.TAG: # "dog_tag:james/HM1 James Rynn"
		return ALL[id].name + (" of " + room.get_slice("/", 1) if room else "")
	if id == LAPTOP and about.has("owner_name"):
		return about.owner_name + "'s laptop"
	if is_broken and not is_outfit():
		return "Broken %s" % ALL[id].name.to_lower()
	if tag > 0:
		return "%s %d" % [ALL[id].name, tag]
	if silenced:
		return "Silenced " + ALL[id].name
	return "%s %s" % [ALL[id].name, Building.ROOMS[room][0]] if room else ALL[id].name


## In the middle of a sentence.
func called() -> String:
	return "silenced " + ALL[id].name if silenced else "book" if id == "book" else ("ID" if id in ["id_card", "other_id", "military_id"] else "dog tag" if id == Teamwork.TAG else title().to_lower())


func note() -> String:
	if room == "office_apartment":
		return "Mine. It locks my door from outside."
	if id == "book" and Stats.BOOKS.has(room):
		return "A handbook. It teaches %s." % Stats.BOOKS[room]
	return ALL[id].note


## What a closer look shows, line by line.
func details() -> PackedStringArray:
	var lines := PackedStringArray([note()])
	if is_outfit():
		lines.append("Worn: everything at once. Nothing else fits over or under it.")
		lines.append("Condition: %d%%" % roundi(whole * 100.0))
	elif slot() != "":
		lines.append({"shoulder": "Worn on the shoulder.", "watch": "Worn on the wrist.", "face": "Worn on the face.", "hands": "Worn on the hands.", "clip": "Clips on over anything."}.get(slot(), "Worn: %s." % slot()))
	var does := effects()
	if does:
		lines.append("\n".join(does))
	if is_broken:
		lines.append("The plates are broken. They stop nothing any more.")
	elif has_plates():
		lines.append("Saves me once from being grabbed. Then it is broken.")
	if ALL[id].has("armour") and not is_broken:
		lines.append("Blows to the body and arms: %d%%" % roundi((lets_through() - 1.0) * 100.0))
	if ALL[id].has("stops") and not is_broken:
		lines.append("Bullets to the body: %d%%" % roundi((bullet_share("torso") - 1.0) * 100.0))
	if ALL[id].has("air"):
		lines.append("Filter: %d%%" % ceili(air * 100.0) if air > 0.0 else "It is full. It keeps nothing out.")
	if charge == 0.0:
		lines.append("The batteries are dead.")
	elif charge > 0.0:
		lines.append("Batteries: %d%%" % ceili(charge * 100.0))
	if Guns.holds(id):
		lines.append("No magazine in it." + (" One round in the barrel." if rounds > 0 else "") if bare else "Loaded: %d of %d." % [mini(rounds, Guns.holds(id)), Guns.holds(id)] + (" One more in the barrel." if rounds > Guns.holds(id) else "") if rounds > 0 else "Empty.")
	if Flashlight.is_held(id):
		lines.append(Flashlight.KINDS[id].says)
	if id == Candle.ID:
		lines.append(Candle.time_words(self))
	elif glows_until >= 0.0:
		lines.append(Glowstick.time_words(glows_until))
	if lasts > 0.0:
		lines.append("%s left in it." % time_left(lasts))
	if id == STICK:
		lines.append("%s. %d of %d GB full." % [", ".join(programs().map(Programs.title_of)), Programs.filled(programs()), Programs.STICK] if programs() else "Nothing on it.")
	elif id == LAPTOP:
		lines.append("No battery in it. It only runs near an outlet." if about.get("needs_power", false) else "Battery: %d%%" % ceili(about.get("battery", 1.0) * 100.0))
	if bent > 0:
		lines.append("Bent once." if bent == 1 else "Bent twice. Once more and it snaps.")
	if alarm_on:
		lines.append("Rings at %s." % WatchPage.clock_words(alarm_at))
	if sips > 0 and verb() == "Take one":
		lines.append("%d left." % sips)
	elif id in Toolbox.ITEMS:
		lines.append("Good for one more job." if sips == 1 else "Good for %d more jobs." % sips)
	elif sips > 0:
		var words := ["One sip left.", "%d sips left."] if verb() != "" else (["One can left in it.", "%d cans left in it."] if id == "can_opener" else ["Enough for one more spot.", "Enough for %d more spots."] if id == "cleaner" else ["Enough for one more thing.", "Enough for %d more things."])
		lines.append(words[0] if sips == 1 else words[1] % sips)
	if count > 1:
		lines.append("%d of them." % count)
	if ALL[id].get("gives", {}).has("calories"):
		lines.append("%d kcal." % int(ALL[id].gives.calories))
	var room := Packing.room_in(Packing.shape_of(id, Stats.bag_room() if slot() == "bag" else 0))
	if room > 0:
		lines.append("Room in it: %d." % room)
	lines.append("Takes up %d x %d." % [Packing.size_of(self).x, Packing.size_of(self).y])
	if id == "wallet":
		var many := inside.size() - inside.count(null)
		lines.append("Empty." if many == 0 else "One card in it." if many == 1 else "%d cards in it." % many)
	elif slot() == "bag" or inside.any(func(item: Item) -> bool: return item != null):
		var names := inside.filter(func(item: Item) -> bool: return item != null).map(func(item: Item) -> String: return item.title().to_lower())
		lines.append("Inside: %s." % (", ".join(names) if names else "nothing"))
	return lines


## How long something lasts that wears out by the hour, as a guess.
static func time_left(hours: float) -> String:
	return "About %d days" % roundi(hours / 24.0) if hours >= 36.0 else ("About a day" if hours >= 12.0 else "A few hours")


## What wearing it changes, compared to going without, one line for each.
func effects() -> PackedStringArray:
	var lines := PackedStringArray()
	var does: Dictionary = WEARS.get(id, {})
	if does.get("warm", 0.0) > 0.0:
		lines.append("Warmth: +%s degrees" % String.num(does.warm, 1).trim_suffix(".0"))
	for one: Array in [["print", "Prints"], ["touch", "Smudges"], ["steps", "Step noise"]]:
		var share := roundi((does.get(one[0], 1.0) - 1.0) * 100.0)
		if share != 0:
			lines.append("%s: %+d%%" % [one[1], share])
	return lines


## One thing for the whole body: it takes every place where something can be worn. See Outfit.
func is_outfit() -> bool:
	return ALL[id].get("whole_outfit", false)


## Whether there are plates in it, whole or broken.
func has_plates() -> bool:
	return ALL[id].get("stops", {}).has("torso")


## The share of blows to the body and arms that comes through. What is torn stops less.
func lets_through() -> float:
	return 1.0 if is_broken else lerpf(1.0, ALL[id].get("armour", 1.0), whole)


## The share of a bullet's harm that is left when it hits there: "torso", "left_arm" and so on.
func bullet_share(part: String) -> float:
	if is_broken and part == "torso":
		return 1.0
	var stops: Dictionary = ALL[id].get("stops", {})
	return lerpf(1.0, stops.get("arms" if part.ends_with("arm") else ("legs" if part.ends_with("leg") else part), 1.0), whole)


## It fills both hands by itself.
func takes_both_hands() -> bool:
	return ALL[id].get("both_hands", false)


## "Eat", "Drink" or whatever else uses it up, or "".
func verb() -> String:
	return ALL[id].get("verb", "")


## How loud it is to make something out of these.
static func work_noise(of: Array) -> float:
	return of.reduce(func(most: float, id: String) -> float: return maxf(most, WORKED.get(id, WORKED_SOFT)), WORKED_SOFT)


## Food fresh from the stove, hot for an hour.
static func cooked(item_id: String, now: float) -> Item:
	var item := Item.new(item_id)
	item.hot_until = now + 1.0
	return item


## "" for things that cannot be worn.
func slot() -> String:
	return ALL[id].get("slot", "")


## The noise it makes when it lands, from 0 to 1. Cloth hardly makes any.
func loud() -> float:
	return ALL[id].get("loud", 0.15 if slot() in ["top", "jacket", "trousers"] else 0.35)


func breaks() -> bool:
	return ALL[id].get("breaks", false)


## How many columns and rows of small cells it takes, as it lies now.
func cells() -> Vector2i:
	var all := Packing.size_of(self)
	return Vector2i(all.y, all.x) if turned else all


func size() -> Size:
	return ALL[id].get("size", Size.NORMAL)


func icon() -> Texture2D:
	return _picture("icon_")


## How it looks lying in a room.
func floor_picture() -> Texture2D:
	return _picture("floor_")


## How it looks in the air. Only few things look different there than on the floor.
func flying_picture() -> Texture2D:
	return _picture("flies_") if ResourceLoader.exists("res://art/clothes/flies_%s.png" % id) else floor_picture()


## Kept in memory, because a picture that is only drawn by hand would be thrown away too early.
func _picture(kind: String) -> Texture2D:
	if is_broken:
		return _torn_picture(kind)
	if silenced:
		return _silenced_picture(kind)
	var file := "res://art/clothes/%s%s%s.png" % [kind, id, "_lit" if glows_until >= 0.0 else ""]
	if not _pictures.has(file):
		_pictures[file] = load(file if ResourceLoader.exists(file) else "res://art/clothes/%s%s.png" % [kind, LOOKS_LIKE.get(id, "cloth")])
	return _pictures[file]


## With what sits on the barrel, which ends at the right edge of the picture.
func _silenced_picture(kind: String) -> Texture2D:
	var called := kind + id + SILENCED
	if not _pictures.has(called):
		silenced = false
		var gun := _picture(kind).get_image()
		silenced = true
		gun.convert(Image.FORMAT_RGBA8)
		var tube := Guns.SILENCER_PICTURE.get_image()
		tube.convert(Image.FORMAT_RGBA8)
		var image := Image.create_empty(gun.get_width() + int(Guns.SILENCER_LONG), gun.get_height(), false, Image.FORMAT_RGBA8)
		image.blit_rect(gun, Rect2i(Vector2i.ZERO, gun.get_size()), Vector2i.ZERO)
		var kept: Dictionary = Guns.ALL[id]
		var above: int = kept.picture.get_image().get_region(Rect2i(0, 0, kept.picture.get_width() / kept.pictures, kept.picture.get_height())).get_used_rect().position.y
		image.blend_rect(tube, Rect2i(Vector2i.ZERO, tube.get_size()), Vector2i(gun.get_width() + int(Guns.SILENCER_FROM.x), int(kept.muzzle.y + Guns.SILENCER_FROM.y) - above))
		_pictures[called] = ImageTexture.create_from_image(image)
	return _pictures[called]


func _torn_picture(kind: String) -> Texture2D:
	var called := kind + id + Wardrobe.TORN
	if not _pictures.has(called):
		is_broken = false
		var image := _picture(kind).get_image()
		is_broken = true
		image.convert(Image.FORMAT_RGBA8)
		Wardrobe.tear(image, image.get_used_rect())
		_pictures[called] = ImageTexture.create_from_image(image)
	return _pictures[called]
