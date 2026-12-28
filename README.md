# Floor 25 (working title)

A 2D pixel-art horror immersive sim, seen from the side: a building on lockdown, floors 20 to 27, 28 days, and something that hunts by what it sees, hears and smells.

Made with Godot 4.8. Open `project.godot` in Godot and press F5.

## Seeing edits live

Run the project from its folder (not an exported build) and leave the window open. `scripts/live_edit.gd` (it looks at the files on another thread) restarts the game about a second after a script, scene, shader or imported picture changes, at the same spot, day and time. What is carried or worn starts over. New pictures show up once the editor has imported them. It does nothing in exported games.

## Where things are

| File | What it is |
| --- | --- |
| `scenes/main.tscn` | The game itself: the survivor, the clock, the picture and the computer screen |
| `scenes/office_apartment.tscn` | The Office Worker's apartment and bathroom |
| `scenes/balcony.tscn` | The balcony |
| `scripts/smoking.gd` | Leaning on the railing with a cigarette |
| `scenes/hallway.tscn` | The hallway outside |
| `scripts/city_story.gd` | What happens to the city, day by day |
| `scripts/desktop_screen.gd` | The computer. All its texts and the password are at the top |

## Patch notes

Every version that is pushed gets its notes, which `Patch notes` in the main menu shows. One command names the version and writes them:

`python3 dev/add_note.py "26 Dec, 15:33" "Redrawn masks" "The N95 and the respirator follow the face."`

First the version (Pacific time), then a short title, then one text for each note, in plain words for somebody who plays. They stand in `texts/patch_notes.json`, the newest first. `dev/notes.tscn` fails when the newest notes are not about `version.txt`, or when something does not fit on the page.

A version that goes out before all its checks are done gets `--rough` in front of its name. The main menu and the list of patch notes then say "rough" beside it, and its title has to be shorter. `python3 dev/add_note.py --checked` takes that off again. The least that a rough version has to pass is `dev/new_game.tscn`: a new game runs for some minutes, every place is entered once and the game is saved and loaded, all without an error.

## Adding things to a place

Open a place's scene and add nodes to it.

| To add | Do this |
| --- | --- |
| Furniture or props | Add a Sprite2D. It is lit automatically. |
| Something that casts a shadow and gets a bright edge | Also tick visibility layer 2. |
| A screen or glowing sign | Also tick visibility layer 3. A `ColorRect` with layers 1 and 3 right in the place, like the lamp of a card reader, is covered by whoever stands before it (`PixelRenderer.SOLID`, check: `dev/stains`). |
| A lamp, a glow, or light under a door | Add a Node2D with `scripts/pixel_light.gd`. |
| A window | Leave its glass transparent in the wall picture, then add a Node2D with `scripts/window_light.gd` and list the edges of its panes. |
| Blinds | `scripts/window_blinds.gd` |
| A light switch | `scripts/light_switch.gd`, and pick the lights it controls. |
| A door between two rooms | `scripts/side_door.gd`. Closed, it stops light and people. |
| A door to another place | `scripts/room_door.gd` |
| How that door looks while people go through it | `scripts/door_pass.gd`, for every picture of a door in `_is_door`. `Person.enter` starts it by itself, only where somebody looks on. Check: `dev/door_passes`, with a folder after `--` for pictures. |
| Something to look at | `scripts/look_at.gd`, with the lines the survivor says. |
| Something to search | `scripts/stash.gd`, with a list of item ids. By itself it is used with E. To search something else with R, set reach to 0 and pick it as that thing's `stash`. |
| Something to take off the wall | `scripts/hook.gd` |
| A closet to hide in | `scripts/closet.gd` |
| Something that opens | `scripts/swap_prop.gd`, with a closed and an open picture. |
| A swaying plant | Put `shaders/sway.gdshader` on it and add it to the group `plants`. |

Anything new that can be used with E should extend `scripts/interactable.gd`.

## Stats

Intelligence, agility, strength and perception go from 1 to 5. All that a level does stands at the top of `scripts/stats.gd`. The survivor's levels come from `stats` of the career in `scripts/careers.gd`. The Father, the soldiers and added people have only intelligence, which decides how well they read tracks (`Stats.read`); it can be changed on the page People of the map maker. The test console has all four of the survivor under Careers.

Every mark in `Traces` knows whose it is: `who` is an id, and for the `drag` and `smear` marks that the Mimic leaves it is whoever bled. The Mimic can always tell them apart, whatever its level. It goes after one person at a time (`_trail_of`, chosen in `_picks_trail`: the one it is following already, then fresh marks, wet blood sooner, nobody it knows to be dead), keeps count of what it has read of each (`read_to`), and guesses on from what the trail of that person told it. A mark never says where somebody is now, that still takes its eyes, ears or nose. Only the survivor's own trail shows it where the survivor lives. When it is recent, or with perception at `Stats.KNOWS_WHO` (5), the survivor reads the name as well (`Traces.left_by`). New marks should say who left them.

The Mimic does not go through all those marks one by one. `Trails` (`scripts/trails.gd`, `game.traces.trails`) turns them into one line for each person and place: from where they came in to where they went on, with a direction and an age. A new visit replaces the old line. Lines of others smell for `Trails.LASTS` hours, longer than the prints can be seen, and it notices one wherever it crosses it, or from a corner or the stairs next to it (`AT_WAY`). `Trails.next` leads from line to line. A line tells where the newest mark was, never where they are. Where a trail stops short of a door it suspects that room (`Mimic._suspects_door`). The survivor's line is read from the marks that really lie there, so what is wiped away, faded or never left is no trail, and it still follows the survivor from mark to mark. Being done with the survivor (`_followed`) does not make it forget the trails of others. `Traces._tidy` runs twice a game hour and drops what others left once nobody can read it. Checks: `dev/trail_lines` (quick, `--headless`); `dev/trail_days.tscn -- 2 1` runs building 2 for a day and prints how many trails it took up and where they led.

Everybody else leaves marks as well (`scripts/other_tracks.gd`, called from `Person.walk_to`, `Person.enter` and `Soldier.be_struck`): prints when they walk, scuffs, sweat and skid marks when they run, blood while a wound is open (`Needs.bleeds`), and a print or a smudge at doors. Careful residents and soldiers leave less, whoever sneaks about half as many, and fainter ones (`OtherTracks.SNEAKING`, `FAINT`). All of them together have room for `Traces.MOST_OTHERS` marks in a place, so they never push out the survivor's. What the Mimic reads on such a trail goes to its senses as `track`, with the hour at which the mark was made, also for the room behind a locked door at which the trail ends. Other residents make nothing of a neighbour's old prints, only of blood.

A trace is recent for `Stats.RECENT` hours (half an hour in the game, a minute and a half at the desk). Until then it tells everything to everybody who looks at it, the survivor, the Mimic, soldiers and residents, whatever their levels: who, when and which way. After that the levels above decide. Residents keep whose recent traces they saw (`mind.tracks`, `scripts/whose_tracks.gd`). They know whoever they have met or live next to by name, anybody else by the shoes, and tell the survivor so when they meet. If their food is gone or their door is broken when they look, the one whose recent traces they find there gets the blame (`Living.wronged`), and that opinion is passed on. Without a trace they never find out. What converts leave is only somebody's. But most residents make nothing of any tracks except the monster's, which they notice and fear (`WhoseTracks.cares`): no word, no thought, they go nowhere for them, and blood only frightens them. Those as curious as `WhoseTracks.CURIOUS` (one in six) do look, and whoever was robbed or had their door broken for the next two days. These follow the traces of people they like, the curious ones of anybody but an enemy. `dev/civilians.tscn -- recent` checks it.

Nobody checks what is no news to them (`WhoseTracks.passes_over`). They remember when and where they had somebody before their eyes (`mind.tracks.watched`), and marks from those moments are nothing to them unless that one is an enemy. Tracks of a friend (`is_friend`: the same group, a friendly group, or somebody they like) are nothing to them either, seen or not. Only fresh blood of a friend they have not seen since makes them look, for a few minutes and then not again for an hour. The soldiers leave alone what they watched the survivor leave, once they have met. All of this is in the head of each of them: the marks stay on the floor, and the Mimic, its converts and strangers read them as before.

The same goes for the noise of work (`mind.work`, `scripts/known_work.gd`). Whoever saw somebody at it, or at that spot a moment before, knows whose noise that is and does not go and look, as long as it goes on in the same spot. They tell those beside them. After `KnownWork.PAUSE` seconds of silence, from another spot, from somebody they never saw there, or from an enemy it is a noise like any other, and so are screams, voices and shots. The soldiers have to have talked to the survivor first. Work that takes hours at once goes through `Game.work_for`, which keeps it known.

`Person.spoken_name()` is what people call somebody: the first name, or rank and last name for whoever has a rank ("Officer Boyd"). Do not cut a name at the first space.

Levels rise with practice and with books. `PRACTICE` lists what teaches (call `Stats.practise(game, "pin")` where it happens), `BOOKS` which titles are handbooks, `NEEDS` the points for each level. A day of practice gives at most 60 points. Taking something apart asks for the strength in `Hauling.HEAVY`, by picture, and a crowbar or fire axe counts as one level. Every rope asks for strength (`RopeStrength`): 4 to get up, 3 to get down, with 2 the way down ends in an injury, with 1 it is refused. The steel ladder of the fire escape does not. Up the rope to the roof the soldiers only let somebody with a clean blood test (`Squad.stops_at_rope`), whoever they are; with strength below 4 that somebody has to be brought up by them in handcuffs. A new rope calls `RopeStrength.tries`, `note` and `land`, and needs a way home without a rope from both its ends, which `dev/rope_strength.tscn` checks. The round spot that the right mouse button searches is `Attention.RADIUS`, 5 percent wider per level of perception (`Attention.radius_now()`). A lock asks for perception by its pins (`Stats.for_lock`); one that cannot be kicked in never asks for more than 2, so that nobody gets stuck.

## The minimap

`scripts/minimap.gd` (`game.minimap`) draws the floor in the upper left corner from the tables of `Building`, so new halls and rooms appear by themselves. A room is dark until the survivor was in it (`game.visited`), red while a `Stash` in it, its upper storey or its closets was not looked through, and blue after that. Heaps on the floor and bodies do not count. A door is red once it was tried and is locked (`game.tried`, kept in saved games). It must never show anything that the survivor has not found out, nor anybody else. The list of sounds and the Console button make room for it (`bottom()`, `Minimap.is_on()`), and the key M or `Minimap` in the settings turns it off. It is faint until the survivor arrives somewhere or a colour changes. Check: `dev/minimap`.

## Name and health of everybody who comes along

`scripts/roll_call.gd` (`game.roll_call`) shows in the lower left corner, in the manner of `StatusIcons`, how somebody in `alife.partners` is doing: heart, bar, health out of 100 and name (`Names.shown`). A line only comes up when there is news of somebody within sight, and fades after `STAYS` seconds: they have come along, their health has changed by more than `NEWS`, or they died. What happened out of sight is news once they are back. Within sight means in the same place, in the picture and with no closed door between, whichever way the survivor looks. In talks, in the bag and while looking closely it waits (`is_put_away`). Check: `dev/roll_call`, with a folder for pictures.

## The FPS counter

`scripts/fps_counter.gd` (`game.fps`) writes the pictures per second of the engine into the lower left corner, above the line of keys and over every screen of the game. F3 adds where the time of a picture goes, in milliseconds (`FpsCounter.Times`): `game` is all scripts, with the `worst` picture of the last second, `drawing` is handing it over, `graphics card` is what that one needs. F3 again, or `FPS counter` in the settings, turns it off (`Settings.fps`). A large `game` means somebody or a panel thinks too much, a large `graphics card` means light, shaders or a large window. Panels ask what somebody is up to several times a second, so an answer for them must never search ways through the building (`Turning.words`). It only shows when the game itself was started (`Game.saves`), so checks and films do not have it. Check: `dev/fps`.

## Arrows between halls
`scripts/way_arrows.gd` (`game.way_arrows`) writes the name of the next hall with a small arrow at each end of a hall that goes on round the corner (`left_to` and `right_to` of the `Level`), so new halls have them by themselves. They are faint, only show near that end, and hide with the bag, the computer and while watching somebody. Check: `dev/way_arrows`.

## The teleport map

Debug mode adds `Teleport` to the menu behind Esc: `scripts/teleport_page.gd` draws each floor from the tables of `Building`, so new halls, rooms, stairs, closets and maps of one's own appear without further work. A click on a room leads to its door, one in a hall or on the roof to that spot (`Game.teleport(path, x)`). Places called `site_...` get a row of their own, floor 27. What no table connects to a hall is listed in the middle of its floor. `dev/menus.tscn` fails when a place is missing on the plans or covered by another.

## Careers

`Careers.PLAYED` in `scripts/careers.gd` lists who can be picked in the menu. Everybody else in `Careers.ALL` is a neighbour with a name, clothes and a flat of their own, who can be met, turned or found on the lists; `Careers.ORDER` has all of them. To make a neighbour playable, put them in `PLAYED` and give them `story`, `stats`, `much`, `good`, `bad`, `special`, `pockets`, `hands` and `bag`, a picture `art/menu/flat_<id>.png` (`dev/menu_flats`) and a place in it (`CareerPage.STANDS`). A saved game that began as one of the careers that were cut goes on, with ordinary skills.

A new game begins behind `Flats.starts_at`, 2503, unless the career has a `door` of its own (one of `Flats.SLOTS`) or a place where it `begins`: the detective's flat is on floor 25, but the detective starts at the checkpoint on floor 20. The hacker has 2301, between the two security gates of floor 23, with the stairs. The door up to floor 24 opens from the stairs side without power or tools, so there is a way on. `Flats.home_door` says which door is home in this game; never compare with a fixed one.

`at_home` in a career is what waits in their flat for them alone (the gamer's stores, a lockpick for the hacker), and `papers = false` means that there is no ID anywhere (gamer, hacker and criminal). The hacker's keycard breaker is `scripts/card_breaker.gd`, its close-up `card_work.gd`. A new kind of reader offers `CardBreaker.PROMPT` when `CardBreaker.can(game)` and calls `CardBreaker.start(game, at, on_open)`. Check: `dev/breaker`.

The criminal and the hacker are on the soldiers' wanted list (`Careers.is_wanted()`). The criminal is in `PLAYED`, but not in `ORDER`, because no resident has that career. The robber Curtis Vane is somebody else, see "The two robbers: the criminal and the hacker" (`scripts/outlaw.gd`). Their flat only stands in their own games, instead of `flat_rental`. Its last room is a bunker behind `scripts/bunker_door.gd`. While its wheel is turned (`locked`) nothing gets through; from inside it turns by hand, from outside it takes the numbers or a keycard breaker. Never give it a bolt: an angry Father breaks bolts. The clothes, the shelf and the poster come from `source_art/criminal.py`. Check: `dev/criminal`.

Whoever wears something in `Wardrobe.HIDES_HAIR` together with a mask or balaclava gets the head `head_covered` and the neck `neck_covered`, which are cloth instead of skin, so no ear or nape shows beside it. `source_art/criminal.py` makes both, and takes remains of an old face out of the sheets of the tops: run it again after new poses or tops. Check: `dev/headgear`.

The soldiers value their own and whoever can fly (`Careers.is_valued()`): spare gear and a better name from the start. A pilot can start a helicopter that nobody guards any more; while Rynn or Wells live and Reyes is dead they ask for it themselves (`Squad.needs_pilot()`), without handcuffs.

Anybody can offer Rynn or Wells to help, see `scripts/volunteer.gd`: one errand at a time, those they value right away, everybody else after a clean sample. Check: `dev/volunteer` with `errands`, `flies` or `abandoned`.

Rynn, Wells and Reyes like cigarettes most (`Trading.SMOKERS`, `Soldier._smokes_them`): given in a trade they calm him down by `SMOKES`, and he has words of his own for it. A bad name with them is no reason to refuse it.

## The wallet

Everybody starts with a `wallet`, their keycard in it (`Careers.dress`, `Inventory.gather_cards`). It has room for twelve of what is in `Item.CARDS`: a new card or ID only needs its id in that list, and goes in by itself when it is taken. Ask `Inventory` for what somebody carries (`has`, `find`, `carried`, `count`, `remove`, `at_hand`), or go through `Inventory.places()`, never only through the hands, pockets and bag: then what is in the wallet counts as well. Something in it is not worn, a badge neither. A click opens it in the place of the needs (`BagScreen.open_wallet`). It never falls out of a pocket and is not traded. A game saved before there was one gets it when it is loaded. `source_art/wallet.py` draws it. Check: `dev/wallet`.

## Uniforms

Bodies are searched like a drawer: E or a click on any part of a `Corpse` opens the pockets, R looks at it, and once nothing is left in there E goes on to the next thing. Whoever dies hands over what they had with `Corpse.carry()`; what is too much for the pockets lies past the feet (`lay_beside`), so that nothing gets lost. A body lies on top of blood and glass, for the mouse as well (`Pointing._is_under_bodies`). What a convert had stays where it got up, so its own pockets are empty, but a turned soldier still has his gun. The check is `dev/looting`.

A body in a bag gives off no gas. `scripts/undertaking.gd` (`game.undertaking`) has all of it: `Put it in a bag` takes 20 minutes of the clock for everybody, needs a trash bag (every bin gives two, `Loot` has more) or a bed sheet, and can be left and taken up again (`Corpse.wrapped`, 0 to 1, `wraps_in`). Then `Corpse.bagged` names the kind: `plastic`, `sheet` or `army`, drawn by code in `scripts/body_bag.gd` over any body, whole or not. E drags it (`take_hold`, slower than walking, right click lets go), R opens it to search the pockets. It can't turn before the Mimic tears it open (`Corpse.tear`), and what is left after a meal gives off gas again. Residents, police and soldiers bag bodies they know of, `scripts/deeds_of_dead.gd` and `soldier_works()`, and drag them to the landing of the stairs on their floor (`away_from`). Careful ones wait until it smells, a cloth is not enough for thick gas, and two are faster. Check: `dev/bags`, by parts.

A dead soldier wears his uniform (`Corpse.outfit`, put there by `Fallen.dress`). `Take the uniform off` gives it as one item, and the body gets the picture `art/dead_<who>_bare.png`. An item with `whole_outfit` in `scripts/item.gd` takes every place where something is worn: `Inventory.outfit()`, and `wearing()` returns it for each place, so it is the boots, the mask, the lamp, the watch and the bag at once. `whole` says how much of it is good; bullets and claws take some. How it looks is in `Wardrobe.OUTFITS`. Rynn's and Wells's are whole figures drawn in their own style, `source_art/navy_uniform` (new poses have to be drawn, see its head: 10 generations for 3), and have a picture without arms for guns; the pilot's is put together by `source_art/navy_kit.py`, which uses no generations. For both, add a new clip to `source_art/heads.py`. `game.looks_like_soldier()` is for people who go by what they see. In a quarter of all games a grey one also hangs in the closet of the soldier on leave, `Loot.UNIFORM`. Checks: `dev/uniform`, `dev/uniform_loot`.

## People of one side

`scripts/teamwork.gd` (`game.alife.teams`) watches everybody and speaks for those on the same side; it gives no orders, so a new group needs nothing but a faction. All words are in `scripts/teamwork_talk.gd`, by side: `VOICES` (calls), `SHARES`, `SURVIVED`, `TO_ME` and `TALK`. A side without words of its own talks like `PLAIN`.

- **Sharing**: in a fight a magazine flies to whoever has none left, at peace they even out magazines, flashbangs, food and water. It is taken from one `kit` (or `pack`) and put into the other. Only the same gun, and nobody gives away the last one.
- **Calls**: from what changes about somebody (`does`, `kit`), so whoever throws with `start(Does.THROWS)` calls the flashbang by itself. What the Mimic does is only called by somebody who sees it.
- **Afterwards**: they count ammunition with the real numbers and talk about it. `memory.fight` holds what happened, for greetings and for "What happened in that fight?". Having been in it together is the opinion `survived`, for the survivor too.
- **Tags**: a dead soldier or officer has `dog_tag:<id>/<name>` in the pockets. Only sides in `TALK` wear one. What each comrade does is up to `tag_duty.gd` (`teams.duty`), always one of three things: whoever was in the same room or hall, or one next to it, gets the tag as soon as it is safe (`goes`; officers with the deed `take_tag`, soldiers with `soldiers_work`); whoever had to run from there asks the survivor for it (`asks`, then `accept` and `give_back`, and the phone notes it); everybody else only tells of the death. If the body was carried off, or two hours pass, `goes` turns into `asks`.
- **News of a death**: each person tells the survivor of the same death once (`duty.may_tell`, `duty.told`), residents too. Whoever asks for the tag says it with that. Anything new that tells the survivor who died has to ask `may_tell` first.
- `talk_of(person, tree)` adds what there is to say right now to a tree of Dialogue, as a copy.

Check: `dev/teams`, one part after `--`, or a folder for pictures. `source_art/tags/tags.py` draws the tags.

## The map maker

Start menu, `Map maker` (also in the test console under Building, and `maps/map_editor.tscn` runs by itself with F6). It changes the building of the game or makes a new one. Everything is saved at once as `<name>.map.json` in `user://maps` (the button `Open the folder` leads there); the scenes in `scenes/` are never touched. Drop a `.map.json` or a picture onto the window to bring it in.

- **Building**: floors, halls and flats. Click one to see what can be done with it, click again to go in. The rules of a map (the Father, soldiers, day and hour) are on the right.
- **Things** (1): everything that can stand in a place, by kind and by search. Click it, then click where it goes. Shift puts down several, Alt frees the height. On the right is all that can be changed about what is chosen.
- **Rooms** (2): walls and floors, wider and narrower, new walls with a door. Pull the handle between two rooms.
- **Place** (3): name, door number, light, smoke, bad air.
- **People**: groups, who is whose enemy, and everybody who lives in the building, one by one: clothes, home, company, what they do all day, gun, food, character, what they know and say. Those whom the game brings (Reyes, Rynn, Wells, the Father, its converts) are there too, with every value that can be changed and a way back to the original; the list of those values is `scripts/cast.gd`.
- **Check** lists what would not work. **Play** (F5) starts right there with a game of its own, F5 again comes back.
- Keys: Ctrl Z, Y, C, X, V, D, A; Delete; arrows (Shift for ten); M mirrors; G joins; Page up and down for front and back; mouse wheel zooms; right button looks around.

`Map:` in the start menu says where the next new game is played. A saved game keeps its map in it.

| File | What it is |
| --- | --- |
| `maps/pieces.json` | The palette: label, kind, height and parts of everything. New art shows up by itself under "New, without a label" until it has an entry; `dev/catalogue` names what is missing. |
| `scripts/game_map.gd` | The map that is played, and reading and writing them |
| `scripts/map_codec.gd` | A place as data, and back into nodes |
| `scripts/map_links.gd` | Reads doors, vents and stairs of a map into the tables of `Building` |
| `scripts/map_builder.gd` | Floors, halls, flats, stairs and lifts from code |
| `scripts/map_editor.gd` | The map maker itself; `map_canvas`, `map_things`, `map_details`, `map_walls`, `map_plan`, `map_settings`, `map_shelf`, `map_people` are its parts |
| `scripts/wall_painter.gd` | Paints the walls and floors of a place from its rooms |

A new kind of thing (a script in `scripts/` that a scene uses) works in maps by itself as long as what makes it different is an `@export`. A place, a door or a property that is renamed breaks saved maps as it breaks saved games.

## Items and clothes

All items are listed in `scripts/item.gd`. A new small item needs one line there and two pictures: `art/clothes/icon_<id>.png` and `art/clothes/floor_<id>.png`.

Clothes also need a sheet, `art/clothes/<id>.png`: 12 pictures wide, 100x140 each, in the order listed in `scripts/wardrobe.gd`. Every piece uses the same poses in the same places, so anything can be combined. A new colour of an existing piece is only a recoloured copy of its sheet.

A jacket can have a collar that stands in front of the neck (`Wardrobe.COLLARS`) and an opening of its own (`Wardrobe.UNDER`). The pilot's jacket, trousers and boots have both and come from `source_art/flight_outfit`, which draws them again from `drawn.png` in other colours without any generations.

`scripts/lamp_spots.gd` says where the shoulder flashlight sits in every picture of the survivor. New survivor pictures need a line there and a place on `art/clothes/flashlight.png`. `scripts/watch_face.gd` draws the time while a watch is worn.

`scripts/inventory.gd` has the rules for what fits where. `scripts/bag_screen.gd` draws the screen.

A duffel bag takes a while to dig through (`Inventory.digs_for`), a tool belt adds two loops, which come last in `Inventory.pockets` (from `Inventory.LOOPS` on). Somebody who is very tired drops what is in their hands (`scripts/fumbling.gd`). `source_art/belt_and_duffel.py` draws the belt on every pose. The duffel bag and the police backpack hang on the back (`Wardrobe.ON_BACK`): each has a second sheet, `<id>_behind`, for what sticks out behind the body, and `source_art/police_pack.py` draws both. Officers played by the player start with the backpack.

Nobody is ever past the edge of a place: `Person.walk_to` and `Person.enter` keep everybody within `Level.within` (`walk_from` to `walk_to`). Where somebody stays, hides or begins to talk use `Level.to_stand`, which also keeps them out of the last pixels of a hall, where half of them would be outside of the picture. The check is `dev/edges`, in every place there is.

### How much room things take

`scripts/packing.gd` has every size and every bag: `SIZES` in small cells (columns, rows), `ROOM` for what is worn. What is not in `SIZES` gets a size by its picture. A `Size.SMALL` thing never takes more than two cells, because that is a pocket, and nothing else may be that small.

- A place is still a plain list, one entry for each cell. A thing stands in the cell of its upper left corner, and the cells it covers beside that stay null. So `place[i] = null` takes something away as ever, but a null is not a free cell. To put something in use `inventory.take(from, i)`, `inventory.move`, `inventory.room_for` or `Stash.add`; they turn it if it only fits that way (`Item.turned`).
- Code that writes wherever there is a null does no harm: `Inventory.settle` and `Packing.lay_out` give everything its own place as soon as the screen opens. What has no room falls to the floor.
- A drawer or a body is a plain list of eight until the player looks into it, so residents and officers need not care. How many rows it has then goes by its name, `Stash.ROWS`.
- Pockets are four times 1 x 2. After them comes the sling for a gun with a strap (`Inventory.SLING`), then the loops of a belt. The number keys mean the pockets, the loops and the sling, see `Inventory.quick`.
- Vests, jackets, trousers and some tops have pouches (`Inventory.pouches`), which are as quick as a pocket. A backpack has far more room, but digging in it takes time. Bags get a row more at strength 2 and another at 4.
- What changes its size, as a pistol does with a silencer, is moved by `inventory.refit(item)`.
- The picture moves aside while the screen is open, so that the panels fit beside the body (`BagScreen._hang`).

Check: `dev/grid`, with a folder for pictures (then under xvfb and with `--fixed-fps 60`).

## Bad air

It has three levels. In level 1 people cough and get weak, but do not die, and any cloth over the mouth is enough. In level 2 a mask is as good as its `air` in `Item.ALL`. In level 3 only a gas mask helps (a uniform with a mask counts). The numbers are at the top of `scripts/toxic_air.gd`, which adds up where it comes from: the map, one cloud of gas each on floors 21, 23 and 24 (`scripts/gas_cloud.gd`, where depends on the seed), and bodies. Residents, soldiers and police notice only the gas of bodies, the survivor all three.

`scripts/corpse_gas.gd` is the gas of the bodies. It comes out a day after the death and reaches one place more with every further day, through shut doors, round corners, up and down stairs and through open grilles, not into the open air or through the elevator shaft. Bodies in the same place add up to level 3 (piles in different places do not), and every two places away it is a level thinner, but never less than 1. A body under a sheet takes twice as long, a moved one starts anew where it is, bones give off nothing, and after a week a body is dry. `game.toxic_air.gas.thick` has how thick it is by place, `GasHaze` shows it.

`scripts/breathing.gd` is what it does to everybody else. They know only what they have breathed or were told (`mind.keep_out.gas`), tie a cloth over their mouth, leave what is worse than their mask takes, and find a new home if it was theirs. Soldiers and officers wear gas masks. The Mimic and converts do not breathe, so a convert in human shape never covers its mouth. Check: `dev/corpse_gas`; Alt+5 (next day, with the debug keys on) makes it come sooner.

## Cameras

The cameras of the building are programs, one for each network in `Cctv.NETS`; which computer has one is in its `installed` (see below). For maps that somebody made there is also `cameras = true` on a laptop, which shows every camera, or those of `camera_places`. `CameraPicture` draws the people in front of it in their own pose; `Game.filmed` is set for that moment, because a person only takes on a pose where they are shown.

### Networks, and the rooms with walls of screens

- The cameras belong to floors. `Cctv.NETS` (`scripts/cctv.gd`) says which floors one network shows: `cctv_26` floors 26 and 25, `cctv_20` floor 20. A network is a program on a computer (`Laptop.installed`, see Programs), and `Cctv.ROOMS` names the rooms with a camera, besides the halls. A camera needs power where it hangs (`Cctv.is_live`), or its picture says that there is no signal.
- `security_26`, beside the elevator of floor 26, has the network of 25 and 26. The hacker's program is the same one, so a USB stick gets it to any computer. `cctv_20`, behind the office of the police, has the one of floor 20. `CameraWall` (`scripts/camera_wall.gd`) shows real pictures of up to six cameras, a new one every `EVERY` seconds, as long as the room has power. It is only a view: nobody notices it, and nothing is learned from it; for that one uses the computer below.
- Beside the picture is a plan of the floor (`CameraMap`, `scripts/camera_map.gd`), laid out like the minimap, with a sign for every camera the computer can show: those of its network and the tripods connected to it. A click on a sign switches to that camera, the tabs above change the floor, and with `<` and `>` the plan follows the picture. Filled is live, hollow is without power, a cross is broken, a diamond stands on a tripod; the bright strip is the part of the hall in the picture. It shows nobody, only cameras.
- `CardDoor` (`scripts/card_door.gd`) is steel with a card reader. The security room takes a staff card and has a keyhole. The cells and the control room of the police take `nypd_keycard`, which each officer has, and so does a survivor from the police. Those two fall shut again (`Building.CARD_DOORS`); from inside they open by hand. Residents find no way into the control room, and the Mimic only goes at such a door while it is after somebody in there: `CARD_DOOR_HOLDS` blows that everybody hears, then it is open for all (`Building.forced`).
- Officers who hold the post sit down at the screens now and then (`scripts/deeds_of_screens.gd`). They look at one camera after the other and know nothing but what is in that picture and light enough. The monster they report over the radio (`game.sightings`); strangers they go and meet as if somebody had told them.
- `source_art/cctv/cctv.py` writes the security room, its door and the cameras that were missing, `source_art/nypd/nypd.py` the control room. Run the first one last. Check: `dev/cctv`, one part after `--`, or `pictures` and a folder.

## Programs and USB sticks

`scripts/programs.gd` lists the programs that only some computers have: NETSCAN (`desk_scan.gd`) and the cameras of a network. A computer names its own by id in `installed`, and `DesktopScreen.install(id)` adds one. A `usb_stick` keeps its programs in `Item.about` (8 GB; NETSCAN takes 3, cameras 5), written `usb_stick:cctv_26,netscan` where a scene or list hides one with something on it. The program USB (`desk_drive.gd`) is on every computer and copies both ways while somebody looks. A copy stays on both sides.

Where sticks lie: `Loot.STICK_SURE` (one of these places on floor 24, in every game), `Loot.STICK_MAYBE` with `STICK_LUCK`, and the `gear` of the hacker's, gamer's and criminal's flats in `flat_table.gd`.

A `Laptop` can be taken along: it becomes the item `laptop`, with everything on it in `Item.about`, fits into a bag and opens only from a hand (`Hauling.use_laptop`). `DesktopPc` is a computer that stays where it is and needs the power of its floor. Its node is the middle of the screen; `own_look = false` and `screen_size` fit it to a monitor that a desk's picture already has. The pictures come from `source_art/usb.py`. Check: `dev/usb`, with `start` or `stick` after the folder for one half.

## Motion sensors and tripods

`scripts/gadgets.gd` holds both: how they are set up (`Place it` in the bag leads to `Gadgets.set_up`), who sets a sensor off, and which computers beep. What stands is a row in `Hauling.stands`, so it is saved with the rest. A sensor (`motion_sensor.gd`) goes on a wall, a table or the floor and feels everybody who moves within `FEELS`, not through closed doors. A tripod (`tripod_camera.gd`) is a `WallCamera` that looks to one side. Each has a number (`Item.tag`) which it keeps when it is moved. A computer knows its own by that number (`DesktopScreen.links`, also inside a carried laptop); the program Devices (`desk_devices.gd`) connects them, and Cameras shows the tripods. The Mimic may smash a tripod that it notices (`Mimic._notice_camera`) and takes no notice of sensors; the beep of a computer is only played, never told to `noise`. A sensor needs new batteries every `LASTS` hours, a tripod does not.

## The mimic

`scripts/mimic.gd` holds everything about it, with its numbers at the top. Anything that makes a sound calls `noise.emit(at, loudness)`, which also shows rings, or `game.be_heard(at, loudness)`, which does not. With the debug keys on, Alt+8 calls it or sends it away, and Alt+9 shows what it heard and believes. `shaders/mimic.gdshader` disturbs its picture; `amount` sets how much.

`scripts/screech.gd` is what it does on seeing somebody for certain: it stands and screeches, once for everybody it has not seen for `LOST_AFTER` seconds, and whoever is within `STUNS_FROM` is stunned (`Survivor.cringe`). The rings and the dazed picture are `cry` and `dazed` in `shaders/upscale.gdshader`. The survivor's pictures for it are made from others by `source_art/cringe.py`; run it again after adding or redrawing a sheet in `art/clothes`. Checks: `dev/screech`; `dev/screech_movie` films one.

`scripts/grab.gd` is how it takes somebody by the throat, lifts them, breaks their neck and lets them fall, whoever wears no plates (`is_armoured`). It only shows that: `Alife.seize` starts it for people and `Mimic._grab` for the survivor, and those two decide how it ends. Where nobody looks, the same happens without pictures. `CAN_BREAK_FREE` says whether an item still helps the survivor. The Mimic is drawn in `source_art/mimic_grab` (run `pack.py` there), and `scripts/grabbed_look.gd` makes the pictures of the others from what they wear. Checks: `dev/grab`; `dev/grab_movie` films it.

`scripts/lash.gd` is the tentacle that it throws out of its arm once it has learned that (`ABILITIES`, "lash"). It is only used on somebody whom it sees and goes for anyway (`State.HUNT` and `State.PURSUE`), from `FROM.x` to `FROM.y` away, then not for `AGAIN` seconds. It goes over everybody who `is_low`. The first one who is not is caught, plates or not, lifted and thrown back as a `Ragdoll` (`toss`), and it screams (`Screech.cry`), charges to where they are then, and attacks whoever is still there (`gets_them`): it lifts the survivor and people without plates, and throws the others down and finishes them. Whoever gets up and runs while it screams is out of the way of the charge. The Mimic and the tentacle are drawn in `source_art/mimic_lash` (run `pack.py` there), the other one is a `KillFigure`. Checks: `dev/lash`; `dev/lash_movie` films it.

At night it climbs over to the balcony of the player's flat now and then (`_climbs_in`, `_climb`), and gets in when the blinds are up. Whether they are it only sees once it hangs at the glass; finding them down keeps it from trying again for `TRIES_GLASS_AGAIN` hours. `scripts/balcony_climber.gd` shows it behind the glass for the last four seconds; whoever lowers the blinds in time keeps it out. Whoever talks to it through the door and sends it away has told it that somebody is in there, and sometimes it breaks in then (`PleaEvent.BREAKS_IN`). People whom it let be after a meal learn what that looks like (`"fed"` in `Mind.LESSONS`) and no longer run from it.


## Giving up, lying on the ground and handcuffs

`scripts/surrender.gd` lets anybody put up their hands, kneel and lie down, in whatever they wear and with every body. Everybody has one: `folk.yields`, `convert.yields` and `survivor.yields`.

- `go(Surrender.Pose.HANDS_UP)`, `KNEELS`, `LIES` and `STANDS`: they pass through everything in between by themselves, down and up again. `is_there()` says when they have arrived, `is_down()` whether they are on their knees or lower. Where nobody looks they are there at once.
- `cuff()` and `uncuff()`: steel on both hands behind the back, in every pose. Whoever is cuffed gets up more slowly and walks slower (`PACE`), through doors and down stairs too. `cuffed` and the pose are saved with the person.
- `HANDLES` is for whoever puts the cuffs on or searches somebody: down on one knee, both hands on them. For people it comes with the work `"cuffs"`.
- Whoever is down does not walk and does not turn round, until somebody calls `go(STANDS)`. Nobody gets up by themselves.
- For the player `cuff()` also turns on `Cuffs`, with all that hands in cuffs cannot do and the picking of the lock, which works once they stand and no officer watches. The player's pose is not saved: after loading they stand, still cuffed.
- A convert whose face opens bursts the cuffs. Whoever is shot on the ground stays there, face down.

The pictures are made by `scripts/doll.gd`. It cuts the standing picture of an outfit into head, trunk and both legs once, and turns them on their joints. So new clothes need no drawing. A new pose is a line in the tables at the top of `surrender.gd` (angles of trunk, head and legs, and where both hands are); the lowest part always touches the ground.

Checks: `dev/surrender` (with a folder for pictures, parts by name, or `film`) and `dev/surrender_poses` (every step for several outfits).


## Being shot, and what lies there

`scripts/shot_look.gd` makes the pictures of being hit, falling and lying there for whatever somebody wears and for every body, like `grabbed_look.gd`: one line in `PEOPLE` or `CONVERTS` for each (legs, how far they lean, head, both hands, wound). Nothing has to be drawn for new clothes. `scripts/shot_fall.gd` plays them: each way to fall is a list of moments. It is only what one sees. The body is in `Carrion` from the first moment and stays hidden until they lie where it is.

What `Carrion` keeps as the look of a body is `ShotLook.key_of(who, pose, convert)`. Dead converts lie there with the face open, grey, claws and knees drawn up. Turned soldiers have their own pictures. `art/dead_convert_*.png` are only for older saves.

Checks: `dev/shot_deaths.tscn -- <folder>`, all pictures at once: `dev/shot_poses.tscn -- <folder>`, film: `--write-movie film.avi --fixed-fps 30 dev/shot_deaths.tscn -- <folder> film`.

### How converts kill

Four ways, each over in 3 to 6 seconds: `guts` (a hand in the belly, everything is pulled out), `mauls` (it sits on them and digs), `bites` (the face opens around the head and takes it off) and `halves` (lifted and pulled in two).

Guts are pieces of `KillGore.rope`. As soon as nobody holds them they slide into loops over each other (`KillGore.coil`) in front of the body, and stay there as `GoreMarks` draws them. To see them in good light: `dev/convert_kills -- film guts woman after`.

| File | What it does |
|---|---|
| `scripts/kill_moves.gd` | The timetables: poses, places and glitch of both people as keys over seconds, when it is fatal, how much room it needs. |
| `scripts/kill_figure.gd` | Draws both out of the pieces of `Arms`, so every body and all clothes work without new pictures. Also the bodies left behind (`left_of`), made in small steps before the kill is over. |
| `scripts/kill_gore.gd` | Blood in the air, drops, runs down the wall, pools, guts as ropes, the head. |
| `scripts/gore_marks.gd` | What of it stays, per room in `Scars.gore` (the last `MOST_GORE` of a room), and is saved. |
| `scripts/convert_kill.gd` | The stage of one kill: chooses, hides the two real people, runs the timetable, and hands over the body. |

`ConvertKill.pick` goes by `ODDS`, never the same way twice in a row; whoever lies or sleeps is always mauled. It needs a wall behind it and room on both sides; without room, unseen, or when a convert let in by the police kills several, they fall as before. Until `KillMoves.FATAL` (1.5 to 2.2 s) a hit on the convert saves the victim, with a wound and a trauma. The player dies the same way, and it gets dark `DARK_AFTER` seconds later. Turned soldiers have drawings of their own and only bite. Soldiers as victims fall as before.

Bodies without a head or legs never get up again (`FOR_GOOD`, asked by `Turning`); the Mimic only eats them. The convert glitches all the time, most when it grabs and at the fatal moment, never more than 3 jerks a second. Randomness of the blood comes from a generator of its own, so seeded runs stay the same.

Console, Converts: "How they kill" picks the way, "It kills somebody here now" shows it. Checks and films: `dev/convert_kills` (`-- film guts woman`, see its first lines).

### Ragdolls, and the loose charge of converts

Everybody who dies in the picture falls as a ragdoll: residents, police, SWAT, robbers, soldiers, turned soldiers and converts, whether shot, stabbed, starved or let go by the Mimic. Only the special kills of converts have pictures of their own.

A convert keeps the speed of its charge, every hit of the last quarter of a second pushes it (`Convert.be_pushed`, a shotgun much more and mostly from close by), and it can come to lie on stairs, sofas, beds and tables.

A shotgun shell stops converts far more often than bullets do: each of its eight pellets has a chance of its own (`Convert.PELLET_STAGGERS`, on the console page of the convert), and the convert reels back. A shell that finishes one off throws it (`Tumble.THROWN`, less from afar) and leaves one of the big pictures `blood_blown` on the wall behind it and a `blood_fan` on the floor (`Scars.died_of`). Checks: `dev/ragdolls thrown` and `staggers`.

| File | What it does |
|---|---|
| `scripts/ragdoll.gd` | Thirteen spots on sticks with joints that only bend as far as real ones. Works out the whole fall ahead, a part in each picture, and turns the last shape into a name for `ShotLook.key_of` ("fell" and twelve angles), so a save knows it. |
| `scripts/tumble.gd` | What one sees of it, drawn with `KillFigure`. The body is in `Carrion` at once and hidden; its picture is made meanwhile, one piece at a time, and takes over exactly where the last shape is. |
| `scripts/stance.gd` | How a person was right before: standing, staggering, kneeling, crouched, lying, in bed or held up by the neck, and how fast. |
| `scripts/blows.gd` | The hits of the last moments, which push whoever falls. |
| `scripts/dropped_gun.gd` | The gun flies out of the hands and lies on the floor until somebody takes it from the body. |
| `scripts/turned_pieces.gd` | Turned soldiers, cut into pieces from their own drawings. |
| `scripts/blown_away.gd` | The cloud of blood when a shell from a shotgun finishes off a convert, and the smear where the body slides. |
| `scripts/loose_body.gd` | The convert while its face is open and it charges, pants or reels: in pieces on springs, with stumbles, and jerked by bullets. `Ragdoll` goes on from that very shape. |

On its back a convert draws in arms and legs in the end, people do not. Whoever wears handcuffs falls with the hands together behind them, and whoever is killed in bed stays in it. `Corpse.raised` is how far above the floor a body lies; dragged off it lies on the floor again. Whoever dies unseen or in a duct, or is only wounded, has the fixed pictures (`ShotFall`). Console, the numbers of the convert, Body: `loose` and `ragdoll` at 0 bring back the fixed pictures. Checks, films and a sheet of falls without a screen: `dev/ragdolls` (`-- film charge`, `-- look FILE.png`), and for everybody but converts `dev/everybody_falls` (`-- film robber`, `-- look FOLDER 0 4`).

### How a convert drags a body

Where somebody can see it, a convert walks round to the side it wants to go to, bends down, takes hold of both ankles (or of both wrists, if the head is on that side) and walks backwards, pulling in jerks. `scripts/lugged.gd` (`ConvertHunt.lug`) is the body meanwhile: what is held is pinned to the claws, and the rest of it slides behind as a live `Ragdoll` (`live`). `LooseBody._lugs` draws the convert, turned soldiers too, with feet that stay where they step. It puts the body down where it wants it, and drops it at once when it goes for somebody. The body keeps lying the way it was dragged, also when a convert has torn it apart (`Tumble.kind_of`). Bodies in a bag, or with a drawing of their own, are held at one end. Where nobody looks only the places change, as before. While it drags the picture tears a third as much (`Distortion.WITH_A_BODY`). Checks and films: `dev/convert_drags` (`-- film feet`, add `left`, or `clean` to see it without the glitch).

### What converts do to the picture, and how they melt

| File | What it does |
|---|---|
| `scripts/distortion.gd` | Collects, in every frame, where the picture tears (`spots`, at most eight), which lamps falter (`PixelLight.spots`) and where light itself comes apart (`PixelLight.torn`). An open face is the worst. A dead convert stays torn, but leaves the lamps alone. One that passes for a person looks clean, and only lamps near it are a little uneasy: a clue. |
| `shaders/flesh.gdshader` | The look of a convert in pieces and of its body: torn strips, a face that is pulled long, blocks in the wrong place, and the sinking body with the puddle below. |
| `shaders/upscale.gdshader`, `shaders/light.gdshader` | The same for the whole picture around it, and for the cones of light. |
| `scripts/melting.gd` | 24 hours after its death a convert is a puddle, by the clock, so also for whoever slept. It sinks in from the 12th hour on and runs apart in the last six minutes. A puddle can be searched, but not eaten, bagged or dragged, gives off no gas, and leaks out of a bag. |

All of it changes at the same moments, 2.6 times a second, and a lamp gets darker about once a second at most. "Less flicker and glitch" in the menu halves it. Checks and films: `dev/distortion`.

## People who live on their own

Groups are in `maps/factions.json` and in a map (`factions` and `people`, made on the page People of the map maker; the map wins). The game itself only adds residents who are still alive, see below. `Folk.DATA` lists everything that can be said about a person.

| File | What it is |
| --- | --- |
| `scripts/alife.gd` | `game.alife`: everybody together, on screen and off. Who sees and hears whom, who holds which home, hours that pass. Groups with nobody in the picture or beside the survivor live ten times a second instead of on every frame, each on a frame of its own (`_share_out`, check `dev/far_people`), so whatever counts frames in there must use `delta`. Compare people only with those in the same place, never all with all: with 120 people that alone took 40 ms a frame |
| `scripts/senses.gd` | Eyes, ears and nose of the Mimic, converts, soldiers and people. Nobody goes by a real position, only by what they last sensed (`last_known`, `since`). In the dark people see somebody who moves from 3 m (`IN_DARK`), the Mimic the same (the survivor from 1.5 m), converts from 6 m; whoever keeps still or crouches only from much nearer |
| `scripts/convert.gd` | A convert: calls for help, leaps at whoever comes near, hunts whoever sees through it, and loses those who get away. It charges (`CHARGE`, `CHARGES_FOR`) and then stands there and pants (`PANTS`), so that whoever keeps running gets away. When it goes for somebody it screams (`screams`): heard across floors (`SCREAM_CARRIES`), and the Mimic and others of its kind come (`Converts.rally`). It takes `BEARS` bullets or `SHELLS` to kill it, and `GROWS` more after each kill, up to `MOST_BEARS`; one in the head counts `HEADSHOT` times (`Bullets.is_head`). While it rests in the lair it keeps its face open |
| `scripts/lure.gd` | What a convert does with the survivor (`convert.lure`): walks up, begins to talk, keeps at it (`TALKS` times, each time about something else), comes along, and calls the Mimic over in the meantime (`Mimic.is_called_over`). The face opens when the Mimic is near, when the survivor runs or hides, after a second no, or when its patience is over. `memory.talks_from` is its pause face to face, `asks_from` the one at doors |
| `scripts/lure_talk.gd` | What it talks about then. Every subject has one mistake in it (`slips`: a time, a place, somebody, a story) that whoever listened or knows the building can catch with "That doesn't sound right." Real people can be asked the same and have an honest answer, so the question gives nobody away. A right guess makes it let the survivor go for `OUTWITTED` hours |
| `scripts/guilt.gd` | What sticks to a convert after a kill (`convert.guilt`): blood on its clothes for everybody to see, and `PER_KILL` more suspicion. Once an hour that is rolled, and when it hits, residents and police who see it in the light within that hour know what it is. A kill wears off after `WEARS_OFF` hours |
| `scripts/turning.gd` | How the Father turns bodies: from day 1 on, whenever it is full (`Hunger.is_fed`) and has a body to spare. It works on it for `TAKES` hours, then the body changes by itself for `CHANGES` hours (`changing`) and gets up. Until then it can be stopped (`stop`): by hand (`Corpse._end_it`), or by anybody with a gun who sees it move (`works`). At most `Converts.MOST` with those that change, half of them above the hive and half below. `Converts.STARTS_WITH` of them are there when a new game begins: none, unless somebody tests |
| `scripts/convert_hunt.gd` | How a convert gets at residents: sees them, best of all in the dark, walks after them and calls out, opens up close to them, drags the body to the nest (through the vents where nobody looks; what it cannot get home the Mimic fetches), and looks into rooms that are under suspicion. `share` tells the Mimic at once what it senses, and both go by the list in `ItsHunt`: the one exception from the rule that nobody knows what they have not sensed. After a kill it hides in the lair until the next morning (`hide`, `has_had_one`), one kill a day for each. The Mimic can call it out after the survivor, and then it only scares them (`only_scares`), unless they hurt it. With fewer than `Converts.OUT` of them about, the one that hid first comes out again (`lets_out`) and spares residents. When the Mimic is beaten or scared off, everybody of them who is idle comes to that floor and goes about there (`Converts.come_to`, `called_to`), at most every `CALLS_AGAIN` hours. Converts learn nothing about the Mimic and fear nothing (`Mind.is_its_own`). `_errand` is what it is on its way to: a scream, shots it heard (`Converts.hear_shots`, the nearest one goes), or somebody the Mimic sent it after (`Converts.send`), which the survivor stops by talking to it |
| `scripts/turned_soldier.gd` | A dead soldier or Reyes, turned: orders people out and into handcuffs, drops the gun and opens up, goes from door to door with that face, and becomes a soldier again. `scripts/turned_talk.gd` has its words and what gives it away; `torments()`, `scripts/distortion.gd` and `PixelRenderer.tear` tear the picture around it. It takes `BULLETS` shots of a rifle or pistol, or `SHELLS` of a shotgun, drawn for each |
| `scripts/mind.gd` | What one person knows, how they know it and how old it is; what they fear, tell others and learn |
| `scripts/band.gd` | What a few people who go about together decide: rest, search, hunt, look, fight, flee, hide. Whoever runs from the Mimic with a gun shoots when it stands between them and the way out (`is_cornered`), and points gun and light at it when they hide and hear it come. `dev/matches` measures how such meetings end |
| `scripts/folk.gd` | One person: body, clothes, gun, wounds, words |
| `scripts/its_sight.gd` | Sanity that seeing the Mimic takes, from the survivor and from everybody else. `mind.nerve()` is what that leaves of somebody's courage |
| `scripts/walking.gd` | The way from one place to another through doors they can open |
| `scripts/crawl.gd` | Down, slowly through and up again below a fallen ceiling (`LowGap`), the same for people, converts, soldiers and the Mimic |
| `scripts/bullets.gd`, `scripts/scars.gd` | Every shot flies; what it hits stays broken |

### Civilians

Who everybody in the building is stands in `texts/residents.txt`: name, flat, work, and for each tenant `age`, `since` (the year they moved in) and `about` (one to three sentences, as the manager would tell it). The program Residents on computers shows it, and so do the page NPCs and the panel Now of whoever is being watched (`Behavior._tenant`), together with whether they have an ID. A name that changes goes into `Residents.RENAMED`, so that saved games follow. `dev/residents.tscn` fails when somebody has no name, age, year or story.

**Stress test, on since 27 Dec:** everybody the building has is alive when a game begins and nobody lies dead, about 33 residents (`Civilians.EVERYBODY`, also the first switch on the page People under "Residents still alive"). Those with `with_all` in `texts/residents.txt` only live in such games. Set it to false and all of the following counts again.

Every dealt game brings a few residents who are still alive: one on each floor, everybody who lives on 26 and the Vance family, drawn from its seed (`scripts/civilians.gd`), out of `texts/residents.txt` (whoever has a line `wears`) and the careers nobody plays. How many, how loud and how much they eat stands on the page People under "Residents still alive" (`cast.gd`, "civilian"). Nobody lives in the survivor's flat or the one next door, nor moves in there (`Civilians.stays_empty`). On every floor nobody or one of the other residents lies dead, in their flat or a hall (`Civilians.dead`), with their ID and what they carried, never with anything that somebody needs. Residents need 1.5 meals and 1.5 bottles a day (`Person.A_DAY`; `Cast`, "eats"), soldiers 1.5 meals and 2.5 bottles (`Person.wears_of`). A map of one's own has no residents unless it adds somebody with one of the ways of living under "does".

| File | What it is |
| --- | --- |
| `scripts/deed.gd` | One interaction with the world or with somebody: when it is worth doing, where, what happens there, and the same at once off screen |
| `scripts/deeds.gd` | The list of all of them. `deeds_of_food.gd` (search, pick up, strip a body, drink at a tap), `deeds_of_home.gd` (put food by, fetch it, board up, look at another flat, move, take over a flat), `deeds_of_light.gd` (blinds and lamps at home, the switch of their hall), `deeds_of_people.gd` (call out, beg at a door, ask face to face, rob, go to the soldiers, mourn, trade, visit somebody to talk) |
| `scripts/living.gd` | `Living.WAYS`: settles, moves, wanders, expands, robs, begs, hoards for residents, `holds_up` for the two robbers, `shelters`, `volunteers` and `stands_guard` with the police or the soldiers, `heads_family`, `guards_family` and `runs_off` for the Vances, `patrols` and `guards` for whoever is in service. How much each puts by and which deeds they do. Carries out the current one |
| `scripts/civilian.gd`, `scripts/civilian_talk.gd` | Somebody with real things in their pockets, and what they say |
| `scripts/company.gd`, `scripts/company_talk.gd` | `game.alife.company`: loneliness, friends who move in together, and who leaves again. All lines about it |
| `scripts/greetings.gd` | `game.alife.greetings`: whoever sees me comes over if they have something to say, others stop to look, and people ask each other |
| `scripts/quarrels.gd` | `game.alife.quarrels`: arguments over a place with food, and who gives way |

A new interaction is a class that extends `Deed`, one line in `Deeds.ALL`, and its name in the ways of living that shall do it. A new way of living is one line in `Living.WAYS`; it then shows up in the map maker by itself. Food and water are real items out of real drawers.

Everybody but the player eats a meal and a half in a day and drinks as many bottles, the soldiers 2.5 (`Person.A_DAY` and `SOLDIERS_DRINK`). What each faction begins with is counted in days of that: the police have three (`Police.SUPPLIES`), the soldiers more than two weeks (`Supplies.STOCK`). A resident with nothing left asks neighbors at their doors, whoever they see (`Plead`) and the soldiers. The console can change the number for residents ("Meals and bottles a day").

How cautious somebody is (`Living.caution`, from their `careful` and `brave`) decides how much is enough for them, one meal at home for the boldest and four for the most timid, how often they go out only to look around (`DeedsOfPeople.LookAround`), how long they stay in and how long a fright lasts. Below their number they go out for more. Half to three quarters of them should be dead after three days without a player; `Alife.DIES_UNARMED` is how rarely somebody without a weapon gets out of the Mimic's grip. Boards come only after a fright of their own (`Mind.is_afraid`: they met the Mimic, or know of something frightening), and come down when it is over. At night they lie in a real bed, also upstairs, and two share a wide one (`Band.rests_at`; `scripts/in_bed.gd` has the height of every mattress; a new bed needs a line there). Whoever sleeps at the hour the game starts begins it in bed. By day they open the blinds at home, in the dark or when afraid they close them. Whoever has the courage goes to the hall switch when it is dark at home. They need a plug like the player (one that lies there, one they carry, or one made of scrap), may get a shock, and leave it off when they see a cable in the water.

Nobody moves house without having seen the new flat: they go there, look round in three spots and turn it down if somebody died in there, somebody lives there or it frightens them (deed `scout`). Then they go back, pack and leave (`move`, to `Living.next_home`). Whoever met the Mimic at home wants out at once (`must_go`) but does the same. Those who have talked with the survivor and like them (`LeftNotes.knows_player`) hang a note beside the old door with the day, the hour and the exact room; whoever had to run from home comes back to do it later (`leave_word`). `game.left_notes` (`scripts/left_notes.gd`) is for everybody: `leave(by, place, x, title, text)` puts a note anywhere, `signed`, `room_words` and `hall_words` write it, saves keep it.

**Alone or together.** `Civilian.anxiety` begins at one half and grows for as long as nobody talks to somebody (`Company.LONELY_IN`); every talk, also one with the survivor, takes something off it. The lonely call out more, talk to themselves, lose sanity, and go to a friend's door, to where they last saw somebody, or to any door of their floor (deed `visit`), mine too. Two who like each other (`Opinions.LIKES`) may decide to stay together: `Company.join` makes them one `Band` with one home, up to `Company.MOST`. They fetch what was left in the other flat (deed `bring`), share food and water when they stand together (`Living.share_out`), search different drawers at once (`Deed.help`), and each of them makes their own noise. The Mimic goes for a group sooner (`Alife.GROUP_TEMPTS`). Whoever goes along walks beside the leader while they see them, otherwise to where all of them agreed to go (`Living.with_leader`). Whoever has had enough of the others leaves, and soldiers take people along one by one.

**They come to me, with a reason.** Nobody interrupts the survivor without something to say (`scripts/openers.gd`, the list is at its top). Urgent, at any time: the Mimic, a convert or bad air they know of, a death within three hours, the survivor's own blood, and thirst, hunger or a wound that kills. Everything else waits until the survivor is free, and each person does it about once a day (`Greetings.DAILY`): needs, a job of the police, what the survivor asked them to look for, something they overheard, news (`mind.untold`, the same that goes on the message board), a question that is a soldier's or an officer's duty, and meeting for the first time. Their first words say what it is. A reason that was said is used up for the survivor (`Greetings.told`), so nobody else brings the same news. Whoever has no time to stop, or is further off, calls a warning out (`_warns`). Whoever called and never got to say it (the survivor walked on, a noise came between) has not used the reason up. An officer tries it again with the detective after 1, 3 and 6 hours, and says it at once if the detective talks to them before that (`Greetings.never_said`, `unsaid`). A talk they began ends when the player does nothing for `Conversation.PATIENCE` real seconds, whatever the speed (`_mind_silence`): they say `Openers.leaves` and go on with their day, what they came for stays unsaid (`Greetings.gets_no_answer`), and until a key or the mouse is touched nobody else begins a talk or says hi. Warnings are still called out. Talks the survivor began, and those that demand an answer (ID, handcuffs, a drawn gun), wait on.

Whether they come at all for something that can wait depends on `scripts/regard.gd`: opinion, loneliness, curiosity, temper, caution, fear, sanity, what they are at, and what kind of day it is. The four results are: glad to see me, says hi, only looks up, ignores me. The console page NPCs shows it with the reason under "You", and what they have to say under "For you". On the way past they say hi at most once an hour and stop for two seconds (`Welcomes`, `HI_AGAIN`); when several see me at once one says it.

Residents and officers walk up for at most `Greetings.COMES_FOR` seconds and let go of whoever walks on. Called with "Hey" they come for longer (`Person.comes_over`). A soldier who knows the survivor calls them over from his camp and takes the last steps (`walks_over`). Others who see a talk stop for one or two seconds (`LOOKS_FOR`). Whoever is in the middle of a job keeps at it unless it is urgent (`is_at_work`). Nobody comes who fights, flees, hides, sleeps, dislikes the survivor, has a gun before them, or is doing what the survivor asked for. Conner comes along only after he was asked to. Other checks set `greetings._me_next = INF` so that nobody interrupts them. Check: `dev/company.tscn`, parts asks_me, passes, called, crowd, at_post, calls_over, reasons, regards, says_hi, warns, told_once, officer.

**Others listen.** Every line of a talk with the survivor goes by the ears of whoever is near (`scripts/overhearing.gd`). They remember what it was about, one of them may say something to it, they may ask about it later, and where the Mimic was is news to all who hear it. Part overhears.

More than half of those who live at most three floors apart knew each other before (`Company.acquaint`): they know each other's door and like each other a little. After days alone a talk counts for more (`relief`).

**Asking to talk.** Whoever sees me or somebody else, and has time, stops and calls out (`Greetings`). Two of them walk up to each other and talk, or the other one says no and walks on. To me they walk over themselves (`COMES_FOR` seconds, longer when I called them) and speak first; the same one does that about once a day (`DAILY`), and `scripts/openers.gd` has the first words by reason. Using them opens the usual conversation with the answers of `CivilianTalk.ASKS`. Residents don't ask each other again for a game hour (`AGAIN`). Nobody asks who runs, hides, fights or works, or whom they dislike, and where a soldier or an officer stands the talking is left to them. A convert with a closed face is asked like anybody else. `Hail` is my side of the same thing.

**Getting in, begging, staying in.** Some can pick locks (`picks` in their data): it is slow and quiet, takes a lockpick each time, and leaves the door unlocked. A deed that may do that sets `gets_in`. `begs` never gets through a locked door and asks at doors and face to face (deed `plead`), me too. `hoards` has a stockpile in one drawer at home and does not go out before it is gone. `Living.desperation()` goes from 0 on the first day to 1 after five days: doors are kicked in more often, people beg and shout sooner and turn to robbing more easily.

**Yelling.** Q is the loudest thing a voice can do (`scripts/yelling.gd`, `game.yelling`, all lines and numbers at its top). Officers and soldiers who really hear it call back after a second or so, and `COMES` of them go to look. A second yell while they still listen is the survivor's answer, with the floor in it, and then `COMES_TO_ANSWER` of them come: officers with `Band.Wants.LOOK`, soldiers along `Leads` or from their camp with `Sweep.goes_to_voice`. They go to where the voice was, with an error, and only as far as the door of a flat. Whoever cannot leave says so. `Loudness.YELL` gets it through `YELL_WAYS` corners and stairs, so the Mimic comes from the next floor at once and from further off after a few of them; residents and converts hear a noise like any other. Check: `dev/yells`.

**Arguments.** Two who are no friends and see each other at the same cupboards, or one in the other's home, or a stranger who looks for things on the floor where the other one lives, share it or shout at each other, by temper, hunger and desperation. The weaker one usually leaves and does not come back for a while. `Quarrels.boils_over` is called when neither gives way: now and then one of them attacks (`Civilian.would_turn_on`, `turn_on`), see "Fights with a knife". Check for all of this: `dev/company`.

Soldiers stop for every resident they see, or who comes up to them (`scripts/rescue.gd`, `game.squad.rescue`): hands up, and they shout for an ID. Three in four residents have one (`Residents.has_id`, "papers" in `scripts/cast.gd`), alive or dead. Whoever has it gives blood, and an hour later is brought to the helicopter. Without one, half run for it (`Rescue.wanted`) and are hunted and shot, also in the flat they run into; the others are held, tested with a strip and sent home (`Rescue.sent`). Whoever is seen outside again after that is shot. From the first word on `Rescue.live` moves that person instead of their own band: along with the soldiers through doors, stairs and ropes, near the camp while it stands, down behind the nearest soldier in a fight, and into the helicopter. Whoever wanders off is called, then fetched, and given up after a while. Robbers are never taken along; whoever was in the Mimic's arms is found out and becomes their enemy. Code that moves people has to ask `rescue.keeps(one)` first. Check: `dev/residents_saved`.

**One floor at a time.** `Sweep.evacuates()` is the floor they are clearing. A resident they meet from another floor that is still to come shows the ID, says where they live and is sent home: the soldiers write down name and flat (`Rescue.listed`), and the person stays in (`must_stay_in`) until they knock. Whoever stands in a hall again is only sent back in, not shot. When that floor's turn comes `Squad._next_door` takes the flats on the list first. A knock (`Rescue.knocks`) can bring somebody to the door: those on the list always, others only with an ID and if they believe in the evacuation or are brave enough. Two knocks without an answer take a flat off the list. Taken along at once are people without a home, people from the floor being cleared or from one already done, and everybody once a single soldier is left. Halls are kept clear except for the line at the blood test. Check: `dev/residents_saved listed`.

**In the camp.** Once it stands, whoever is with them waits there (`Rescue.waits`), and goes there by themselves when they were found elsewhere and know a way on foot. Only these follow a soldier: whoever is walked up, clean people when the team leaves, and people who cannot get to the camp alone. Whoever leaves the camp for doors, a look round or a trail says so first (`_tells_to_stay`). One who is alone with residents does not leave them: `LastMan.may` keeps only the power, `Leads._may` asks `objectives.guards`. While somebody draws blood, `rescue.uses(man)` keeps every other order away from him. Nobody gets to the helicopter without a clean result (`may_go_up`): police and people who come up by themselves give a drop of blood for a strip at its door (`proves`). Check: `dev/still`.

**Leaving.** Everybody with a clean test leaves with the soldiers, wherever they wait. `Rescue.all_in` waits for them (BOARDS_IN_PEACE, or BOARDS_WITHIN when something is after the team), and for a survivor who has passed and stands on the roof there is a last call. With more clean people than seats `SeatList.flies_first` keeps the team here until the helicopter has flown some of them out. Whoever has passed keeps that (`Rescue.proven`), and belongs to the soldiers again as soon as one of them sees them on the roof (`_minds_tested`). When hours pass at once, `Squad._left_unseen` takes everybody along. Check: `dev/departure`.

**Where they wait.** `WaitingPlaces` (`rescue.places`) gives everybody a place of their own in the camp and at the fire, as wide as what they do there, and only the first three stand in line at the table. `WaitLook` moves them there by code, for all clothes and bodies: on a crate or a cot, hugging their knees, against a pack, on their feet, or with their hands at the fire. For another motion add a line in its MOTIONS, for another kind of place one in `WaitingPlaces.HOW`. Whoever has a cot or a blanket lies down to sleep, everybody else dozes seated. `WaitingThings` draws what they sit on (pictures from `source_art/waiting.py`), as long as the camp or the helicopter is there. Checks: `dev/waiting`, pictures: `dev/wait_poses` and `dev/waiting_film`.

**How people sit.** Whoever is at rest at home, with the police or in a cell sits by code too, with the same `WaitLook`. `Seats` (`alife.seats`) finds them a spot by day: the edge of a bed or a steel chair, else a wall or something heavy to lean on, sitting or on their feet, else the floor, never further from the front door than the middle of the flat, so that they hear a knock. Nobody sits on wooden chairs, armchairs and sofas, that looked awkward from the side; a new steel chair needs a line in `Seats.ON`. They get up before they walk (`Civilian.walk_to`), except when they run. Whoever a medic looks after, the survivor too, does "tended". The pictures `sit` on the sheets of clothes are only left for the legs of a knife fight. Checks: `dev/seats`, pictures: `dev/seat_poses`.

**When one of them calls for help** the other comes at a run, into a flat as well (`Squad._through_flat`). Whoever cannot get back (`_can_get_back`) stands and shoots instead of falling back to a camp he cannot reach. `Soldier._mind_stuck` stops the running picture when he does not move. Check: `dev/residents_saved helps`.

### Groups and their goals

`scripts/band.gd` is who lives and walks together, at most three. A group (`scripts/groups.gd`, `game.alife.groups`) is one band or more, at most six people. It forms by itself: two who stay together are one, families are one from the start, and friends who don't want to share a flat may still agree to stand by each other (`Company._allies`). It has a name, and nobody in it is an enemy of the others. When only one is left it is gone.

- **One goal for all.** `Groups.GOALS`: food for everybody, a safe home, power on their floor, and the ways out of `Escape.PLANS`. They choose together, each by needs, character and what they know, and the leader counts twice. They choose again when it is reached, when somebody joins or is missing, when they hear of a way out, and every `THINKS_AGAIN` hours. With hungry people and nothing to eat, food comes first.
- **What it does.** Every deed that serves the goal is worth `LIFT` more (`Groups.lifts`, asked by `Deeds.best`), up to what somebody dies without. `ADDS` are deeds that they would not do on their own. A way out becomes the plan of each of their homes. Reaching it makes them like each other more.
- **Who knows it.** Those who live elsewhere hear of a new goal when they meet, or over the intercom while both homes have power (`can_tell`). Until then they work for the old one.
- **Factions** have a goal as well, read from what they are doing right now, in `GroupViews`. Nothing in the game may read that.

A new goal needs a line in `GOALS`, in `_wish`, in `progress` and in `GroupTalk`. `dev/groups.tscn` checks all of this.

### Whose place it is

- **Bases** (`scripts/bases.gd`): whoever has read or heard of the police, or stood in the hall before their door, does not go in there for food, and whoever ends up inside sees whose it is and leaves. Robbers who are short of something, and people who starve and have the nerve and the temper for it, do it all the same. An officer who sees them at a drawer is their enemy from then on (`looted_base`), and shoots.
- **Their own flat** (`Living.knows_home`): residents know every drawer of the flat they had at the start, and what hangs there to read. They take what they need without searching (`take_own`), and notice when something is gone from any drawer. Any other flat they move into they have to look through.
- **A pistol that lies somewhere** (`Civilian.wants_gun`): every grown resident without a gun takes one from a body, a drawer or the floor, with the rounds that fit, also when they have enough to eat. They only have the rounds they found. The police shoot whoever shows a gun, as before. `Folk.GUNS` has the numbers.

### The way out

Residents want to get out (`living.escape`, `scripts/escape.gd`), and at the start none of them knows of a way.

- What there is to know is `Escape.FACTS`: the police, the evacuation, what a flare does, that one lies in the red locker on the roof, in which room another one is hidden (`flare_left`, see `FlareClue`), that the roof needs a card. Somebody knows one only from a paper they stood in front of (`Note.tells`, and `Note.leads_to` for the room), from a talk, from the board on the computers, from soldiers or officers, or because they saw a flare burn, a locked roof door or somebody in uniform. `one.mind.ways` keeps each with how sure they are and who said so; `hears_of(way, sure, how, who, room)` is the one way in. A new notice needs nothing but its `tells`.
- `Escape.PLANS` are `seeks` (looks for a way), `stays` (boards up and waits), `down` (to the police), `up` (to the roof) and `flare`. `worths()` weighs them by character and by what is known. They think again when they learn something new, or after 8 hours, and say so. About a third stays in. Robbers, guests of the police and whoever lives with the survivor have no plan.
- Whoever goes gets ready first: one or two meals, five hours of rest, and a look at the next floor. Then the home moves there, floor by floor. The deeds are in `scripts/deeds_of_escape.gd`.
- `scripts/escape_way.gd` finds what blocks the way and how many hours of loud work it takes to open it (`TAKES`). It stays open for everybody. What is done of it is kept in `Building.worked`.
- An hour of a resident at the furniture on the stairs counts as much as anybody's. The steel door to the roof can be broken open too, which makes it easier for whoever comes later.
- Whom the police have taken in is a guest there (`Living.is_guest`), it is not their home: they send nobody away, put up with everybody who has not attacked them, and only go out when they starve or have promised something.
- At the end of the way: with the police `Custody.receives` decides. On the roof they light a flare by daylight (`LightFlare`, `Evacuation.HOURS`), as long as no soldiers are in the building and a team would come (`Flight.would_come`): their own, or one out of the red locker up there. Nothing else brings a helicopter. Without a flare they wait, or go looking for one.
- Their flare counts like any other: the soldiers land after `Flight.FLARE_TAKES` hours, test them and fly them out. When the soldiers' own helicopter lifts off, residents who wait on the roof get in as well (`Rescue.boards_all`). It is "X is flown out" in the event log.
- Whoever finds nobody loses trust in that way and makes another plan; so does whoever searches flats for a flare in vain (`Escape.GIVES_UP`).
- The lines are in `scripts/escape_talk.gd`. Check: `dev/escape.tscn`, parts in `ESCAPES`.

### The message board on the computers

Every computer has a program Board. Residents write there, and the player reads it. It runs over the building's own wifi, which works while floor 26 (`Board.ROUTER`) has power; `game.board.is_online()` says so. Without it nobody can write, and what was written before can still be read. Nobody gets out of the building with it: there is no internet.

| File | What it is |
| --- | --- |
| `scripts/board.gd` | `game.board`: the messages, who has read which, what somebody writes when they sit down, and what they learn from others |
| `scripts/board_talk.gd` | All words |
| `scripts/deeds_of_board.gd` | The deed `board`: when they go to a computer and which one. At home, or in an empty flat where they have been; a password stops everybody who does not live there; a laptop without power runs on its battery |
| `scripts/desk_board.gd` | The program |

Nobody writes what they do not know. `Mind.keep_for_others` is called where somebody notices something themselves (they see the Mimic, a death, a face that opens, hear shots, find a body or tracks, understand a lesson) and keeps it in `mind.untold`. Whom they saw alive comes from their senses. What they were only told never goes in there. Robbers read it but write nothing. A new kind of news is a name in `Board.TELLS`, a call of `keep_for_others`, and words in `TITLES` and `TEXTS`.

Reading is the same as being told: a sighting is as old as it was, a lesson is hearsay (`Findings.HEARSAY`) and counts as one of the two new facts somebody takes in on one day; the rest they read the next day. Whoever wrote it gets a better opinion for that, and whoever is disliked is not believed. The player gets lessons as hearsay in Info, Facts. Check: `dev/board`, with a part from the top of the file or a folder for pictures.

### Soldiers and the ID

An ID gets the player out, and a signal flare brings the soldiers when they are not here. A mask is not asked for. `scripts/detention.gd` (`game.squad.detention`) is what happens to a player without an ID, step by step: stand still (`HOLD`), handcuffs and a strip (`TEST`), the answer (`RESULT`), go home (`SENT`). Moving gets a warning, running gets shot. Infected: shot. Clean: the cuffs come off, and there is an hour and a half to get home. `is_banned` is set once the soldiers' senses last knew the player at home or that time is over; being seen outside then makes them open fire. Showing an ID at the door ends it. An ID of somebody else does not count. The numbers stand at the top of the file.

Who is on the wanted list (`Careers.is_wanted()`: the Criminal and the Hacker) gets no questions: with a bare face they are recognized from close up, with a mask on once the handcuffs are on. A clean strip means arrest and ends the game, an infected one means the same as for everybody.

What makes them come to the player is in `scripts/callers.gd` (`game.squad.callers`). It keeps one call: the `room`, and `how`:

- `FLARE`: a flare on a balcony, a fire escape or behind the window of a flat (`room_of`). They set out as soon as their camp stands, at any hour, both of them unless somebody waits in the line. While they are away the call is kept, and it comes first when they are back. If they are not here, it calls them like one on the roof (`Flight.call_in`), and that flat comes first.
- `INTERCOM`: they come at once when `covers(floor)`, that is, with a checkpoint there. Else they ask for time and go on floor by floor, and that door is the first one once their sandbags stand on that floor.
- `MILITARY`: the soldier and the pilot have a military ID at home (`Careers.has_military_id()`, item `military_id`). `scripts/service_check.gd` asks for its number over the intercom, and then both run there. From the roof and floor 26 they rope down outside and come in through the balcony door (`ropes_down`), from further down they take the elevator shaft. The rope is also the way round when the halls are blocked.

At the door they want to see the ID as always. Then `scripts/pickup.gd` (`game.squad.pickup`, inside `Task.ESCORT`) walks the player to their checkpoint without handcuffs, one in front and one behind, for the same test as everybody. After a military ID they run. Nobody is shot for walking off, they wait, call and give up. Something else that comes between only delays it. Check: `dev/callers`, a part from the top of the file after `--`.

`scripts/gun_law.gd` (`game.squad.gun_law`): the soldiers shoot everybody whom they see with a gun in their hands, survivor and residents alike, except the police (faction "police", or the police officer in police clothes). `Folk.shows_gun()` says who has one in their hands. Allies, people they are taking along, and a volunteer on watch may have one. After a fight nobody minds for a few seconds. When the survivor puts it away they hold their fire and ask for the ID, unless one of them was hit.

The blood test (`scripts/screening.gd`) takes `TAKES` hours (one) for everybody, and the box does one sample at a time. Everybody else waits in the line of `scripts/test_line.gd` (`game.squad.test_line`), survivor and residents alike, in the order in which the soldiers first saw them (`SeatList.seen`). Residents stand beside the table. While somebody is in line or the box works, the checkpoint stays on that floor (`holds_camp`) and the helicopter waits (`holds_craft`). The medic stays and guards them (`guards`, `needs`), and Wells goes on with doors, rounds and scouting; he is called back to walk each clean person up, so the team splits every time. The survivor may leave the line: Wells knocks at their door when it is their turn, the box waits `PATIENCE` (one hour), then the next one goes and they are last. With enough standing (`FAVOUR`) the medic lets them go first, which the others in line resent.

A convert that meets the soldiers may show an ID and join the line (`takes_in`). Its intelligence (`wits_of`, around the value in `Cast`) decides: a dull one attacks when it is called, a clever one slips away before its turn, the cleverest attacks when only the medic is left. A survivor who has caught it in a lie or in the light can warn the medic, which raises the standing. That is only so with "seen_through" of the convert switched off in `Cast`. As it is, soldiers know every convert at the first good look (`Squad.recognizes`) and shoot. The police have to learn it (`Officer.BELIEVES`).

The Mimic is not sent to a test. `_mind_line` in `scripts/mimic.gd` runs on what it senses: once it knows of two or more people at that table it attacks at once when it is angry, else it may watch from a grille, holds back, and decides each time there are fewer guns, or somebody is alone.  `scripts/phone_alert.gd` (`game.phone_alert`) puts a card on the screen when it starts, an hour before it is ready and when it is ready; the phone shows the time left on its first page and in the clock. Check: `dev/detention`, `dev/checkup`.

Whoever walks behind somebody uses `game.alife.following` (`scripts/following.gd`): `keeps_up(one, whom)` while they have them in sight, else `search(one, whom, delta)` for where to go: through the door or into the elevator they saw them take, after their steps, then a look round, then nothing. `Band.travel` lets them through that door even if it is locked for everybody else. Never walk somebody to the real position of the one they follow.

Checks: `dev/civilians.tscn` and `dev/residents_saved.tscn`, with a part from the top of the file after `--`. `dev/residents_saved.tscn` with a folder saves pictures.

The page Log of the test console (`scripts/log_page.gd`) is for testing only: every death with its cause, and the big events, the newest first, saved with the game. `game.event_log` (`scripts/event_log.gd`) keeps it. Every death goes through `Alife.lose`, `Squad.bury`, `Convert.die` or `Game._die`, and those report it, so a new way to die is in the log by itself. The cause comes from who did it, from the last harm (bullets report themselves, `Alife.was_hurt` is a blade) or from what the body lacked. Only what none of that explains needs a call of `game.event_log.hurt(who, "cause", by)` right before it, and a line in `EventLog.CAUSES`. "Unknown" in the log means that such a call is missing. Big events: `game.event_log.note(kind, words, place)`. Nobody in the game may read the log. Check: `dev/event_log.tscn`.

The page Factions of the test console (`scripts/faction_page.gd`) shows what residents, soldiers, police and robbers have: food, water, medical, rounds, power and gear, each with a curve, how many days food and water last, and for one faction every single thing and where it lies. `game.records.stocks` (`scripts/stocks.gd`) counts the real things in drawers at home, camp boxes, the helicopter, the gun safe and pockets, at every point of `Records.times`, and is saved with the records. A new item that should be counted goes into `Stocks.KINDS`, a new store of a faction into `Stocks.of`. Counting only reads, and nobody in the game may use it. Check: `dev/stocks.tscn` (with `--fixed-fps 60`).

The test console finds items by part of their name: open Items and type, Enter takes the first (`dev/console.tscn`, part `search`). It has a page People with trial fights that are not saved. NPCs there is no page: it closes the console and opens the screen for watching people, see below. All words come from `Behavior.of` in `scripts/behavior.gd`, which only reads: whoever adds a `State`, `Does`, `Wants`, `Task` or `Deed` gives it a line in the tables there, and `dev/npcs.tscn` says when one is missing. Checks: `dev/alife`, `dev/map_people`, `dev/bullets`, `dev/factions`.

Work that takes a while says how much of it is done, "Repairing the radio, 34%": a deed answers with `Deed.done`, from 0 to 1 out of what is really counted, or -1 when it has no end. Soldiers and medics have their own lines in `Behavior`, all of them through `_so_far`.

#### Watching somebody

`scripts/spectator.gd` shows whoever is picked, with everything there is to know about them. It is for testing only, and **nobody in the game may read any of it**: `dev/watching` and `dev/event_log` look for that. While nobody is watched nothing is drawn, and the records cost about 0.04 ms a frame.

- Keys: 1 to 9 open a page, L, S and R put the list, the left panel or the right one away and bring it back, as does the arrow in its corner and what is left of it at the edge (`turn_away`). Tab puts all of them away, left and right go to the next person. Space or `Stop time` stops time, and everybody can still be read and picked. N is the night vision, Esc goes back. A click on somebody in the picture watches them.
- The column at the very left (`scripts/watch_list.gd`) lists everybody who lives and is in the building, and where, below their groups, factions too (`scripts/group_views.gd`). A click watches them, up and down go through it. A click on the name of a group folds it up or opens it, one on its goal opens the page Group.
- Left: Now (state, plan and why, senses, stats, what they carry), Memory (where they think others are, and where those really are; fears, sounds, findings), Diary, Group (goal, progress, members, homes, what they did). Right: Dialog, Events, Ties (the circle, coloured by opinion; a click gives the reasons in both directions), Graphs, House (who is alive, deaths by cause, kills and fights won by side).
- `scripts/records.gd` (`game.records`) keeps every line in full, however far away the player was, what everybody did, and a curve of each need, one point every 0.1 hours. At 480 points every second one goes, so a long game keeps its first day. Lines arrive by `heard_from`, which `Speech`, `Conversation` and the radios call: whatever speaks through `game.speech` is in it by itself. All of it is in the saved game, about 26 KB.
- `scripts/watch_pages.gd` makes each page as a list of blocks (`head`, `text`, `row`, `bar`, `line`, `buttons`, `chart`, `circle` and so on), `scripts/watch_dock.gd` draws them, scrolls and takes the clicks. A new page is one more name in `spectator.gd` and one more function in `watch_pages.gd`.
- Fights are counted by side in `EventLog.fights`.

Check: `dev/watching`, a folder after `--` for pictures.

#### Twice the speed

`scripts/game_speed.gd` (`game.speed`) makes everything twice as fast, for testing: U, the button right of `Console`, the one left of `Stop time` while watching somebody, or the page Time of the console. The button says how fast the game really goes, such as `1.6x` when the computer cannot keep up. `Fast clock` and T are something else: they only move the clock, and nobody does more in that time.

- The game takes twice as many steps, never longer ones: 120 frames a second of 1/60 s each. No step is longer than 1/30 s, whatever happens; a slow computer gets less speed instead. Do not set `Engine.time_scale` alone, that makes the steps longer.
- **Whatever people do, know or wait for goes by `delta`, the clock or `GameSpeed.seconds()`, never by `Time.get_ticks_msec()`**, or it runs at another speed than everything else. Only what draws or listens to the fingers may use that; the check has the list.
- Sounds keep their pitch and length.

Check: `dev/twice`, without `--fixed-fps` and with nothing else running. With the same dice, a game at twice the speed is the same as one at the normal speed, step for step.

### Fights with a knife

One resident goes for another: `one.turn_on(other)`, and `one.would_turn_on(other, anger)` holds all the odds (both in `civilian.gd`). `Band._fight` runs after them, `KnifeArms.MOTIONS` is the timetable of every motion (body, both hands, by the second), and `KnifeLook.POSES` makes the bodies out of legs that exist and the upper body from the side, for all clothes and builds. For another pose add a line in each; nothing is drawn. Whoever sees the knife may freeze, run, draw their own or push the other one away. It is good for one victim, then it lies on the floor.

It begins after an argument (`RARELY`), or because somebody hungry and hot tempered runs into a stranger with food (`TEMPTED`, `would_rob`). Measured with 6 to 12 residents: about 1.5 attacks in three days, and a bit more than a third of them bring somebody down.

Whoever goes down does not get up again: `BleedingOut` (`folk.dying`, `scripts/bleeding_out.gd`) lets their blood run out over 6 hours, makes them yell in pain so that the whole floor and the Mimic hear it, and weaker towards the end. A bandage from the player saves them until the last minute ("Saved my life", +85), and so do a medic or a friend with a bandage. `source_art/yell.py` makes the yells out of the groans.

- `dev/knife_poses.tscn -- <folder>` shows every step for four bodies, `dev/knife_fight.tscn` checks it (`-- often` counts how 60 fights end), `dev/knife_film.tscn -- kills 4` with `--write-movie` films it (`shoves 6`, `fights 4`; with a third word, as in `kills 4 saved`, the player helps).

### Trading

`scripts/trading.gd` (`game.trading`) puts "Let's trade." into every conversation with at least three answers (`talk_of`) and opens the bag with what they can spare beside my own things. Converts can be asked too and refuse, so that a missing question gives nobody away.

- `WORTH` is what one of a thing is worth. Need, how many of it they have already and `MARKUP` for their own things change that. The number on each thing is what it changes right now.
- Nothing is settled before the screen closes (`finish`). What I gave beyond what I took is a present (`gave` in `Opinions.KINDS`, each one worth less); what I took beyond that is paid with `Opinions.spend`, and with a group also from my name there. Nobody falls below nothing by that.
- What somebody can spare and where a gift goes is theirs to say: `to_trade`, `parts_with`, `is_given`, `owns` and `is_fit_to_trade` in `Person`, `Soldier` (through `Supplies`) and `Civilian` (`pack`). Everybody else keeps gifts in `things()`, and they are found on the body.
- `MINE` never changes hands, `ASKED_FOR` is what a group has an answer of its own for.

Words are in `scripts/trade_talk.gd`. Check: `dev/trade`, a part after `--` or a folder for pictures.

People also trade with each other: `scripts/barter.gd` (`game.alife.barter`), with the same worths.

- `meet` is asked whenever two of them have time for a talk (`Social.meet`), and by the deed "swap" (`deeds_of_people.gd`): whoever runs short, or has only food or only water, goes up to somebody they see. They say what they offer and want, and after `TAKES` seconds it changes hands. Whoever is disturbed keeps their things. `at_once` is the same while time is skipped.
- Whoever asks for food or water at a door (the deed "beg") offers something for it first: `through_door`. Whoever lives there takes what they can spare out of their drawer and puts it down outside.
- `deal` finds the best trade of one or two things for one or two others. Both must have more of what they need afterwards. Whoever has nothing to offer but needs food, water or a bandage gets it only from somebody whose opinion of them covers the price, and it is paid with that opinion.
- `Civilian.has_use_for` says what somebody would use: food, water, `USEFUL`, `GLAD_OF`, and cigarettes for those who smoke. Nobody takes a lot without anything of use in it.
- Not with people they dislike, not with robbers, not within one group of residents, and not between two soldiers: those share anyway.

Check: `dev/barter`, a part after `--` or a folder for pictures.

### Police

Two SWAT officers and Lt. Kowalski, who runs it, hold the base on floor 20 (`scripts/police.gd`, roster and lore in `maps/factions.json`, group `police`). They are civilians with a duty: `Officer` is a `Civilian`, `Duty` is a `Living`, so everything that residents can do works for them too.

- The Navy's leaflets: `scripts/pamphlet_event.gd` drops them on days 1 and 2 at 11:00, `scripts/pamphlets.gd` (`game.pamphlets`) knows where each one lies. They come down on the roof, the fire escape and balconies; residents who are at home bring theirs in later, and half of those hang another one up in the hall beside their door. The words are `Pamphlet.TEXT` in `scripts/pamphlet.gd`. They must agree with the Navy's article in `texts/news.txt` and never say where the flares lie. `Note.tells` names what a reader learns. Check: `dev/pamphlets`. The helicopter flies on while somebody else is watched (`pass_by`), and it does not pass while the soldiers' own one is there. That one is heard on the roof and through it further down only while its blades turn (`Sounds._hear_helicopter`).
- Signal flares: one lies in the red locker on the roof in every game (`FlareLocker` in `roof.tscn`), and `Loot.flare` hides exactly one more on `Loot.FLARE_FLOORS` (21 to 24). `scripts/flare_clue.gd` puts one clue on every floor that names the room, in a file on an open computer or on a sheet of paper, all from the seed. Residents who read one know `flare_left` and may go there (`SeekFlare`); the clue stays for others. `dev/flares.tscn` searches the whole building. The officers learn of the one on the roof only by reading it (`Duty.reads_in`, `ascent.knows_locker`).
- The night after a flare the Mimic goes to where it burned and looks round (`scripts/flare_watch_event.gd`): the roof, or the flat with the balcony. It knows the spot and nothing else. Whoever sleeps there wakes up when it comes. Check: `dev/flare_watch`.
- `scripts/recording_event.gd` plays `Evacuation.INTERCOM` over all working intercoms at `HOURS`, from day 1.
- What they do is in `scripts/deeds_of_police.gd`: they search up to `Duty.SEARCHES` floors away for a flare, spark plugs and scrap metal, put it in the evidence locker, make kits, repair dark halls, weld vents, go to people they see, and bring them in.
- The stairs from floor 20 to floor 21 are blocked by furniture (`Building.post_shut`). As long as `Duty.is_cut_off()`, nothing on another floor is their business: they search, look after and call into their own floor only, plan no way up, and take the heap apart (`DeedsOfPolice.ClearPost`). That is `Building.POST_TAKES` hours of work for one of them; everybody who is at it counts, and all of it is loud. They light no flares: what brings the soldiers to them is their radio.
- `game.alife.ascent` (`scripts/ascent.gd`, the deeds in `scripts/deeds_of_ascent.gd`) is a way up to the roof, and it is **switched off** (`Ascent.leaves_base = false`): floor 20 stays their base, and they leave it for good only together with the soldiers whom they reached by radio (`scripts/withdrawal.gd`). Only `dev/police` still turns it on. What it would do: it begins on day `GIVES_UP` if they have no flare by then and nothing to hope for from their radio (`PoliceRadio.keeps_them`): `STEP` floors at a time, `DAYS` days on each stop. `RoutePlan` says which halls somebody still has to look into before they move; it knows nothing about the police. Who thinks well of the player leaves a note with the room and the date. They open the shut stairs on the way for everybody, the officer with the `roof_card` opens the roof (Kowalski has it, and whoever of them finds her body takes it), and that door stays open. On the roof they fire their flare, and the soldiers come as after any other (`Factions.flare_by`). Without one they look through what lies there, note that there is none (`found_none`) and wait for a helicopter. Once they have met, the two from SWAT go with the soldiers, the patrol officer guards the helicopter, and all of them fly out with it.
- What the player teaches them (see `Mind.LESSONS`) decides how long they live. `Officer.insight()` makes them aim better and be found less often at night. From `Officer.KNOWS_ENOUGH` on they go about as one group, sleep at the same hours with one awake, load up when nothing is about, look into eyes from afar, do not let it corner them, and stay with whoever has fallen. Each has two flashbangs.
- Power comes first on every floor they live on: as long as they know the generator there stands still (`Duty.engine`, seen or told over the radio), a plug is what they look for before anything else. They come with one in Delgado's pack, and Boyd and Kowalski have a toolbox each for the switches of the four halls, all of which are broken on 20. Whoever has used theirs up takes that of somebody else at the post (`Duty._shares_tools`). For the next generator they look for more plugs, also in rooms that are no flats, and `DeedsOfPolice.StartEngine` puts it in or makes one of scrap metal and electric scrap. Only when every room they can get into was searched for nothing do they go on with the stairs.
- Notes on walls say where they live and that anybody can come. `Police.FIRST_NOTES` hang there from the start, from before the furniture went onto the stairs. Later whoever is on patrol hangs more (`DeedsOfPolice.HangNote`): in halls up to `Duty.SEARCHES` floors away, beside the door to the stairs if there is one, at most `Police.NOTES_EACH` on a floor, never while they are cut off. They are `LeftNotes` with `tells = ["police"]` and `leads_to` the room, so residents can learn from them.
- Whoever comes to the checkpoint by themselves is handed to `Custody.receives`: an officer looks at them, gives them a meal and a bottle out of the locker if there is one, and they stay as `shelters`. If nobody is in, they sit down and wait. Robbers and enemies are sent away.
- A survivor with the career of a police officer can ask each of them to come along and send them back (`Officer.may_come`, asked in `PoliceTalk.ASKS`). `game.alife.partners` (`scripts/partners.gd`) keeps who walks along, each in a band of their own, for anybody who should ever do that. They keep up by what they see and hear (`Following.keeps_up_with`), wait `WAITS` seconds where they lost the survivor, and then go back to work.
- `scripts/gun_orders.gd` (`game.alife.gun_orders`): whoever of them sees a gun in my hands orders me to put it away, and wants to know why I carry it once they are near enough. Without an answer I end up on the ground. When it points at one of them, all who see it aim back and warn twice, then they fire.
- The door from the stairs into floor 22 (`floor_door.gd`, `Building.floor_22_shut`) has a keyhole below the keypad. Curious residents nearby try to pick it (`DeedsOfLocks.PickFloorDoor`), and so can I. A pick is used up either way and works in `DOES_IT` of the tries; then the door is open for everybody.
- Their shotgun, and mine, beats the monster after `beats_it` full hits (`Bullets.GUNS`): 8 on the first day, 10 once it is grown up, in any light. Every pellet counts for an eighth of that.
- **The night guard of the building** (`scripts/night_guard.gd`, words in `scripts/night_guard_talk.gd`): the resident with the career `guard`, Samuel Whitlock, lives behind one of the doors of floor 20 in every game (`Flats._brings_home`) and is always alive, also with few residents. He is no officer: he belongs to no group, eats what he finds, and has a pistol with `NightGuard.ROUNDS` rounds and no more. His way of living is `stands_guard`: he never moves away (`stays_put`), stands at the scanner and outside the NYPD by turns, walks the four halls, and goes in to the officers to tell them what he saw and to ask for a job (`scripts/deeds_of_night_guard.gd`): food and water for their locker, or a while at the stairs. They have known him since they came, so they do not stop him, and share a meal and some rounds with him when he has none. The soldiers want his ID and his blood like anybody's, but do not shoot at him for the pistol. The criminal does not hold him up, and he goes for the criminal when he sees him with the gun out. `obeys = "police"` in his entry: a survivor from the police can give him orders like a trooper. `ArmedResident` is what he and the criminal have in common. Check: `dev/night_guard`.
- Kowalski wears the police uniform (`police_shirt`, `police_vest`, `police_trousers`, `police_boots`, `police_gloves`, head `lieutenant`) and shows her face, so everybody can tell who runs the base. The other two wear the outfit `swat`: `source_art/police_kit.py` makes it from Rynn's uniform, in navy, so they have the soldiers' body and gear. While the arms are drawn by code (with a gun, at work, wounded) POLICE is on the pack, because the arms would hide it on the chest.
- The police and the detective are dressed in the style of SWAT. `source_art/detective.py` makes `police_vest`, `detective_shirt` (rolled up, red tie), `police_shirt`, `police_trousers`, `police_boots` and `police_gloves` for man and woman out of the `swat` sheets, in every picture and without generations. Run it again after `cringe.py`, `knock_and_sit.py`, `kick_foot.py` or `police_kit.py`; `outline.py` and `shading.py` leave its sheets alone. A career can have a face of its own while it is played: `faces` in `Careers.ALL` (man, woman), heads out of `Wardrobe.LOOKS`. The detective has `inspector` and `veteran`; the heads are made by `source_art/looks.py`.
- Whoever comes along is in the hands of `game.alife.custody` (`scripts/custody.gd`): ask, walk, settle. A convert that is asked comes along. They believe it (`Officer.BELIEVES`), and in the checkpoint it waits `Custody.WAITS` seconds and opens.
- A survivor with the career of a police officer is one of them (`Officer.trusts_colleague`): what residents did to them does not count, the guns go down once they see who it is, and nobody fires through that survivor. It ends with what is in `TURNS_ON_US`.
- Ammunition is counted once for the whole game: `game.alife.armory` (`scripts/armory.gd`, `STOCK`) has 60 shells and 100 pistol rounds in the safe, on top of what is in their guns. They fill up there (`KitUp`), and nobody finds more. With no shell left they draw their pistol (`Officer.SIDEARM`). `Police.SUPPLIES` is the food, the water and the first aid kits that lie there from the start; they use a kit on themselves below `Officer.TREATS_BELOW`.
- Once the power is on, the furniture on the stairs comes before everything on their floor that can wait (`ClearPost.WORTH`), from the first day on, and before they look for food only as long as there is a meal and a bottle for each of them. After each `STINT` they sit down for a moment (`Living.choose`) and go on. `dev/workday` measures what everybody does with their hours, how much the officers talk and how much of the time they have their hands on the heap: `CALM=1 godot --headless --path . dev/workday.tscn -- 1 1 9` is seed 1, one game, nine hours without the monster, about a minute and a half.
- For the first `Duty.STAYS_TOGETHER` days they stay around their post. After that nobody goes out alone (`Duty.can_go`) unless they starve, and whoever is left over joins the others (`_closes_ranks`). What one of them carries for a job of the leader is handed over (`_hands_over`).
- They ask everybody for an ID once: `game.alife.holding` (`scripts/holding.gd`, the lines in `scripts/holding_talk.gd`). Residents have one or not (`Residents.has_id`), and converts say the same with the same luck. Whoever has none is led to a cell of `cells_20` (`Custody.is_held`, `CellDoor`), is fed out of the storage every `MEALS` hours and let out after `HOURS`; then they may stay. The survivor is asked in a conversation (`HoldingTalk.NODES`), may fetch the ID from home once, and else sits there for `HOURS_ME`, with guns and tools in the evidence locker until then. The bench there is a `CellBunk`: sleep, or wait. A cell is no dead end: the lock can be picked, anybody can open it from outside, and with no officer alive for `LEFT_ALONE` hours everybody gets out.
- **A survivor from the police is an experienced detective** (`Holding.is_colleague`): the career begins in the office of the base (`Careers.ALL.police.begins`), everybody there knows that face, with the badge or without, and never stops, searches or locks up their own detective. Frank Delgado and Marcus Boyd are troopers, young and new: they say Detective, are not sure of much (`PoliceTalk.TO_DETECTIVE`, `ORDERED`, `TROOPER_MUMBLES`) and do what the detective says without coming along first (`Orders.takes_orders`; V, or the talk). Afterwards they stay until they are sent back. Lt. Nina Kowalski (`head` in her entry, `CopTalk.is_boss`, `Officer.is_my_superior`) stands above the detective: she takes no orders, does not come along (`BOSS_STAYS`), and hears requests instead of orders (`CopTalk.TO_BOSS`, `boss` beside `police` in an answer). What she says in place of a trooper is in the lists that begin with `BOSS_`, see `PoliceTalk.by_rank`. If she dies, a trooper runs the storage and stays a trooper. The flat on 25 is still the survivor's home, behind the blocked stairs. Whoever is killed comes to in the base as long as officers live. Check: `dev/captain`.
- The super left them the keys of floor 20 (`Duty.lock_of`), so they open doors there without a sound, and on the first `STAYS_TOGETHER` days they kick none in: a kick is heard in the whole building.
- When the Mimic works on a welded grille it calls `Alife.noise(..., "weld")` again and again. Officers on that floor who hear it run there, stand `STANDS_OFF` back and aim at the grille until it comes out or was quiet for `QUIET` seconds: `scripts/grille_watch.gd` (`game.alife.grille_watch`).
- Whoever they run into goes down on the ground first, in handcuffs, and is questioned: `game.alife.stops` (`scripts/stops.gd`, a scene in `Stops.Step`; all lines in `scripts/stop_talk.gd`; the bodies are `Surrender`). After that it is a cell, an invitation, or the way home. Some they shoot on the spot (`KILLS`), never the survivor. The same person is stopped again after `AGAIN` hours. A survivor on their knees answers in a conversation, without an answer it is a cell. The badge and a uniform spare one all of that.
- Out of food or water (`Stops.is_desperate`) they take up to `TAKES` things from whoever they stop, the survivor too, and leave some in handcuffs (`LEAVES_CUFFED`). Those get out after `WORKS_OUT` hours, or somebody helps: residents who come by, or the survivor with a right click.
- Weapons: whoever they see with a gun in the hands is an enemy (`Stops.is_armed`), and whoever has a gun on them when they are searched is shot. A knife in a pocket is taken away. Somebody with a knife in the hand is told to drop it, twice (`Stops._minds_blades`, how likely they do is `DROPS`), and is only shot when they go for somebody with it. Those who live with them, soldiers, and whoever walks with a survivor from the police may carry one. The survivor can talk their way out of both (nodes `gun` and `weapon`), which holds for `LET_BE` hours. For one of their own there is only a comment, and aiming at them is a bad joke (`GunOrders`).
- They take in `Custody.GUESTS` people. After that they send people home with advice. Guests who say yes go out for food and water (`AskHelp`, the way `volunteers`), at most `AskHelp.MOST` at a time, and put it into the lockers. When something gets into the base, officers do not leave their guests alone with it (`Duty.stands_by`).
- The spare one, on the way `guards`, stands at the stairs now and then and walks the floor, with a while at the generator (`scripts/deeds_of_guard.gd`), not on the first day and not while the power is out.
- Two of them never go through the same drawer, body, lamp or grille (`Search._taken`, `Duty._is_taken`), and they tell each other what is empty.
- What they say, and the conversations with the player, are in `scripts/police_talk.gd`. A flare for them gives `Police.THANKS`, once. A warning about people who are none helps a little, and more if they like the player.
- Nothing of this knows where somebody is: they act on what they saw, heard, or were told.
- `dev/police.tscn` checks each of these alone (a part's name after `--`), `dev/police_days.tscn` lets the whole building live for days and says when each officer died and of what: `godot --headless --path . dev/police_days.tscn -- 1 1 5` is seed 1, one game, five days, and takes about two minutes for a day. `TAUGHT=1` in the environment has them know everything and own a flare, `TRACE=1` prints what led to each death. The designer wants them dead in most games; whoever lives is met late.

#### Their base, and who runs it

- Eleven rooms on two floors. Below: `checkpoint_20` (waiting room, office, stairs), `ready_20` (storage, safe and armory: `Police.storage()`), the cold room `morgue_20`, and behind doors that take their keycard `cells_20` and the control room `cctv_20` (see Cameras). The cells have a second steel door onto the hall (`Building.BACK_DOORS`): only `Walking` with their card and those they lead go through it, the monsters do not plan with it. Above, `checkpoint_20_up` (kitchen, landing) with `barracks_20`, `guests_20` and `wash_20`. `source_art/nypd/nypd.py` draws the furniture and writes all of these scenes; import afterwards. `Building.NYPD` says where the cells, the beds, the desk, the map and the radio (`TwoWayRadio`) are. A place behind another one is an entry in `Building.UPSTAIRS`, which may be nested; the minimap draws one bar for each storey.
- The washroom has three showers with a curtain (`Shower.curtained`) and two toilets. Officers wash there about once a day ("wash" in `scripts/deeds_of_washing.gd`), one at a time, as long as there is pressure in the pipes and nothing is urgent. `DeedsOfWashing.stall_of(one)` says who is behind which curtain. Check: `dev/nypd`, part `showers`.
- Whoever lives there and drags a body away on that floor takes it into the cold room, one place after the other in `NYPD.morgue.at`, and to the landing once that is full (`Undertaking.away_from`). An officer takes the tag of a dead colleague before the bag shuts.
- A dog tag that lies anywhere in the base is the officers' own business (`TagDuty._minds_at_home`): one of them gets it as soon as they know of it, however old it is, and nobody asks the survivor for it. Checks: `dev/nypd`, parts `tag_at_home`, `tag_on_shelf`, `cold`.
- Prisoners get food and water every `Holding.MEALS` hours, and a bandage when they are hurt. The Lieutenant carries it over from the storage herself while she is up, else a trooper does. Check: part `feeds`.
- The night guard sleeps in the crew's room once the Lieutenant or a detective asked him (`NightGuard.joins_crew`, `leaves_crew`). His work stays the same, and he does not count as a guest. Check: `dev/night_guard`, part `crew`.
- `CellDoor` (`scripts/cell_door.gd`) is a `Gate`: people see, talk and shoot through it. `lock_up()`, `open_up()`, `holds(x)`. Whoever is in there can pick it or kick it open, and it does not stop the Mimic.
- `game.alife.quartermaster` (`scripts/quartermaster.gd`, words in `quartermaster_talk.gd`): the officer with `head` in `maps/factions.json`, and after her death the next one on the roster. At home that one trades out of all `Duty.drawers()`. `HOLDS_BACK` is never for sale, nor is what they need for the generator, a flare, a gun or ammunition. Only the survivor buys out of the storage, residents do not.
- To the detective she reports instead of asking for a favor (`Quartermaster._to_detective`, check `dev/nypd` parts `supplies` and `sent_out`): how much is left, for how many people, and how many days that lasts. The detective looks for it, proposes an officer who is free (`Orders.send_for`, up to `REACH` floors away; what is found goes into the drawers, and she says who is back), proposes to ration food or water (`rations`: `SHORT` as fast, but they tire faster, for two days or until there is enough), or puts it off for four hours.
- Who may live there: the officers take in people until there are `Custody.GUESTS` (5), and the survivor may bring them, as a detective, until there are `ROOM_FOR` (10); officers and prisoners do not count. Whatever sends somebody there on the detective's word asks `custody.has_room(true)` and calls `custody.moves_in(one)`: they walk there by themselves, without a cell or a question for an ID. A steel bunk has two beds (`InBed.STACKED`), so there are 14. By day people sit in `Building.NYPD.by_day` and change places every three hours, whoever is hungry eats in the kitchen (`meals`), and everybody showers and uses the toilets (`scripts/deeds_of_washing.gd`; `Toilet.has_door`). Check: `dev/nypd` parts `ten_live` (with `HOURS=14` a night and a morning) and `lives_look` for pictures.
- Lt. Kowalski is a medic ("medic" in `maps/factions.json`), by the rules of `game.medics`: up to 70, no fight, nothing heard of the Mimic just now. `Medics.knows_of` is who she knows to be hurt on her floor: seen, heard screaming, or told by an officer beside her or on the radio. She goes there ("tend" in `scripts/deeds_of_police.gd`), and whoever sits in a cell comes up to the bars. Each treatment takes the first of `Medics.FIRST_AID` out of her pack or the storage. The survivor can ask, or stands still near her for `STANDS_STILL` seconds; walking off ends it and gives peace for `LEFT_ALONE` hours. With nothing left she says so, and "medicine" is the errand, due or not. Check: `dev/nypd`, parts `heals` and `heals_me`.
- Errands (`Quartermaster.ERRANDS`): one at a time, the first that is needed: the radio part, a spark plug, food, water, medicine, scrap metal, sending somebody to them, looking around a floor. What is brought lies in a drawer afterwards, what is paid comes out of one. The same is asked for again after `AGAIN` hours. Whoever takes the radio part from the survivor elsewhere calls `was_brought("rf_module")` (`Officer.take_radio_part` does).
- The lamps on the ceiling of the base are off when the game begins. Once there is power, an officer who is at home goes to the switches ("base_light" in `scripts/deeds_of_lamps.gd`). The base hangs on the box of `hall_20_north`, so that box comes first among the dark halls (`Duty.is_our_hall`).
- Three violet lights on stands: `game.uv_lamps` (`scripts/uv_lamps.gd`) keeps where each one is and how far it is set up, `UvStand` is what one sees of it and `UvLamp` are its tubes. They burn on the generator of the floor where they stand (`building.is_engine_on`), never on the mains. `of(place)`, `burn_in(place)`, `at(place, x)` say what burns where. Folded up and carried, one is the item `uv_stand` in a pack or a bag.
- They lie in the gamer's flat at first, which is always on floor 20 (`Flats.GAMERS`) unless the gamer is the survivor. Once the officers know that the generator runs, one of them at a time ("set_uv") carries one to where it matters most and works on it for `UvLamps.TAKES` game hours; whoever is called away goes on later. `UvLamps.SPOTS` are the places that make sense, each with what it counts by itself; what they are afraid of and where they last knew the Mimic adds to that. Every `MOVES` hours they may carry one elsewhere, when that is better by `WORTH_MOVING`. A new spot is one line there.
- "Put one here" is an order (`Orders`, "uv"): one officer fetches a violet light, or the one that the survivor picked when all are in use (`UvLamps.to_choose`), and sets it up exactly where the survivor stood; there it stays (`pinned`). `UvLamps.trouble_here` says why none can stand or burn there. Check: `dev/nypd`, part `here`.
- A survivor whom they know as a colleague can suggest a spot, take over all three, or give them back ("About the UV lights.", `PoliceTalk.lights`), and can fold, carry and set them up (`Placing`, an hour with `game.work_for`). What the survivor has put somewhere stays there (`pinned`). Nobody else may touch them as long as an officer is alive.
- To the Mimic they are what a violet glowstick is, only that no courage helps: after `ItsLamps.BEARS` seconds in their light it turns back, which is less than it needs from the edge of `BURNS_TO` to the door. What it makes of that (`mimic.hunt.lamps`, `scripts/its_lamps.gd`) goes by the times that it met one (`met`): first it is only held back for `HELD` hours, then it knows the spot, runs and leaves the people alone for `LEAVES` hours, and from the third time on it sends an idle convert (`Converts.sabotages`). That one goes with its human face, waits a while for nobody to look, and folds the lamp up (`UvLamps.undo`); once a folded one has come back they break them (`Converts.shatters`, `UvLamps.shatter`). Without a convert to send it goes for the generator, unless somebody is near it. Check: `dev/luring` part `lamps`. Converts feel nothing in UV light, open or not. Keep what the lamps do out of patch notes and help, like with the glowstick.
- `UvLamps.STARTS` says in which rooms they lie when the game begins. Nobody thinks them worth anything at first: officers only fetch and set them up once one of them knows the lesson "uv", and only those that one of them has seen (`Light.known`).
- `game.alife.watch_gear` (`scripts/watch_gear.gd`) is their equipment: three tripod cameras and three motion sensors in the case in the control room. `SPOTS` are the places that make sense, each with what it counts by itself; what they know of the Mimic adds to that. An officer puts one up every 8 hours once there is power ("set_gear" in `scripts/deeds_of_gear.gd`) and moves one at most every 24. They ask the survivor (errand "gear") and about once a day somebody they have taken in ("ask_gear", "gear_for_police").
- Whoever runs the base watches the screens most (`scripts/deeds_of_screens.gd`). What the cameras show and the sensors report is all the computer knows (`seen`, `moves`, `people`, `read`). She pins that and what she knows herself on the map in the office ("pin_map"), and `SightingMap` lets anybody read it. The map shows pins only, never where something really is.
- Sensors run `Gadgets.LASTS` hours on one set of batteries (`runs_out` in their row, `left` in the item). They change them out of the storage. With none left the errand "batteries" asks for two, and the survivor picks what to get for it (`Quartermaster._favors`).
- The Mimic may notice a tripod that it walks towards (`Mimic._notice_camera`, `NOTICES`) and smashes it. Whoever watches sees the black picture (`misses()`), then the errand "smashed" asks for another camera or scrap to build one. A new one put up at that spot replaces the wreck.
- `dev/nypd.tscn` checks all of it, or one part whose name stands after `--`.

### The two robbers: the criminal and the hacker

Two people are the faction `bandits` ("Robbers") in every dealt game, and nobody else ever joins it. They share one flat on `Flats.ROBBERS_FLOOR`, right above the police, so that they meet early (`Flats._brings_home`), and are one band. Whoever plays one of the two only meets the other. Officers stop them like anybody, and after their time in a cell they are sent home (`Custody.sends_home`).

- **Both** are an `Outlaw` with a silenced P12 and a bandage. The criminal has thirty rounds, the hacker (`Outlaw.PARTNER`, `Outlaw.joins`) eighteen and a knife. When the criminal is caught or down the hacker leads (`Band.leader`).
- **Together** one goes through the pockets and the other one covers from the far side (`Stops._covers`, `HoldUp.help`). The motions are `robs_alone`, `robs_both`, `covers`, `looks_out` and `winds` in `WorkArms`.
- **Wounds.** They bandage each other (`Medics.can_dress`), and alone themselves (`dresses_own_wounds`). Nobody is robbed before that (`HoldUp.has_wound_to_dress`).
- **Enemies.** Soldiers and officers are shot at sight. Once they know that faces lie (the lesson `faces`), so is everybody else but each other and children (`Outlaw.trusts_nobody`). Officers win nearly always: `dev/outlaw.tscn -- fights`.
- **Ransom** (`scripts/ransom.gd`, `scripts/deeds_of_ransom.gd`). Both of them make a daughter of the Vances come along when they meet her alone outside of 2202. She waits in their flat, and nobody hurts her. They ask Garret over the intercom or at his door for `PRICE`. He pays, and one of his men puts it on the stairs of 21, or he sends them there. She is free when it is paid, when somebody gets her out, when nobody is left to hold her, or after `KEEPS` hours. The survivor frees her by paying or talking (`OutlawTalk.FACE`).
- **Others who starve** still turn to robbing (`Living.turn_to_robbing`), but stay residents. Nobody else begins with it.

**The criminal** is one man with a balaclava (`Outlaw` in `scripts/outlaw.gd`, way of living `holds_up`). He has nothing to do with the career, and the group on floor 27 is not built.

- `Outlaw.for_this_game` puts him into the hacker's flat, without one into the flat that is rented by the week, else into an empty one or a room of `SERVICE` on `FLOORS`. After that he lives like any resident, only that he walks the halls of three floors up and down instead of resting (`prowls` and `floors` in `Living.WAYS`), and knows only what he sees and hears.
- **Rounds.** Twelve in the gun and the rest loose (`kit.loose`), counted one by one. What he takes that fits goes to them. When they are gone he cannot shoot, and nobody has to notice.
- **Hold-ups** are the deed `hold_up` (`scripts/deeds_of_outlaw.gd`): up to somebody with the gun out, then a scene of `Stops` with `only_robs`, so handcuffs, pockets and poses are those of the police. He asks nothing and shoots nobody who lies there. `takes_from` takes all `WEAPONS` and up to `TAKES` other things out of `LOOT`; flares, cards and tools stay. As with the police some stay in handcuffs (`Stops.LEAVES_CUFFED`). Residents with a knife and the nerve for it say no. A convert with a shut face opens when he searches it.
- **The survivor** hears it in a conversation (`OutlawTalk.HOLD_UP`) and is put on the ground only after a yes. Two things to eat or drink buy him off, words work now and then and more with intelligence (`LISTENS`). A no, or no answer, and he shoots, until the survivor is away from him (`lets_go_of`). Handcuffs he leaves on the survivor come off like any others, see `Cuffs`, once he is gone.
- **Others.** Anybody in a Navy uniform he shoots at sight, the survivor and a turned soldier too (`is_soldier`, `stands_against`), until he is badly hurt. Officers he does not rob: he shoots them at sight, too. The Mimic frightens him like anybody.
- Dead he has the pistol, what is left of the rounds and all he took.
- Check: `dev/outlaw`, one part after `--`, or a folder for pictures (needs a screen and `--fixed-fps 60`).

### The two-way radio of the police

`game.alife.police_radio` (`scripts/police_radio.gd`) is broken at the start: it receives, but nobody hears them, because the RF power module of its transmitter is burnt out. The repeater of the building has the same one, and the spare (`rf_module`) lies in the main maintenance room on floor 23.

- What the officers do is in `scripts/deeds_of_radio.gd`, one deed after the other: free the stairs to floor 23 (`ClearWay`), force the steel door (`ForceDoor`: `PoliceRadio.PRIES` hours of loud work for one, half of that for two, on the floor of the monster, so about a day and a half with the nights at home), find it (`FetchPart`), carry it home before anything else (`FitPart`), then `PoliceRadio.TAKES` hours at the desk, one of them at a time (`Repair`). They only set out once their own stairs are free and their generator runs, never on day 1 and never alone. Whoever dies with the part leaves it with the body, and a colleague who knows of that body fetches it. If the shelf is empty when they come they know that somebody has it (`is_gone`) and stop.
- **First they check every door around them** (`game.alife.door_rounds`, `scripts/door_rounds.gd`; the deed "check_doors" is in `scripts/deeds_of_rounds.gd`): all doors on floor 20 before the furniture on the stairs, all on floor 21 before they go up to 23. They knock and listen, unlock what they have a key for, and look into whatever is open and nobody's home. A lock they only shoot out when nobody answers, within the limits of `scripts/deeds_of_breach.gd`. What they found stands in `checked` for each door ("empty", "lives", "locked", "no way"), the console shows "Checking floor 21, 5 of 7 doors", and `door_rounds.again(20)` sends them through a floor once more. Doors they can't get to hold them up for `PUTS_OFF` hours at the most. Check: `dev/police_radio.tscn -- doors`.
- The survivor needs no steel door: an open vent low in the south hall of floor 23 leads into the duct, and a grille there (plate "M") into the maintenance room. It is screwed tight from the room and gives way to a kick from the duct. `dev/journey.tscn -- <folder> 9` plays that way with real keys.
- At the steel door there is only room for one: they pry, hammer and wipe their forehead (`ForceDoor.MOVES`), the others stand guard with their backs to it, and every `ForceDoor.TURN` seconds the next one takes the crowbar. Whoever is there still counts for the hours. Check: `dev/police_radio.tscn -- apart`, film: `door_film`.
- **Two at one job never stand face to face.** `Deed.guards` puts whoever has nothing to do 72 px away, `Deed.rank` and `Civilian.strap` put those who pull behind the first one, `Deed.moves_on` goes through a list of motions. Use one of these in every `help`.
- The survivor can bring them the part ("I have the part for your radio.") or put it in and work on it alone, in shifts of `RadioDesk.SHIFT` hours, and call.
- A radio that works calls at once (`CallThem`). Soldiers in the building answer (`has_contact`). If there are none the ship sends a team within `ARRIVES` hours, whatever happened to the last one (`Flight.call_by_radio`).
- From then on both sides tell each other every `TALKS_EVERY` hours what they know of the Mimic and of people, over the air, so whoever stands beside a radio hears it. The soldiers have a new objective, "link": as soon as floor 26 is secured they go down to the police (`Squad.visit_police`), wait outside of the door for `WAITS_FOR_POLICE` seconds, and try `TRIES` times. Behind their furniture the police say so, and nobody sets out. Once they have met it goes on as on the roof: see `Ascent.joins`.
- **A team of four splits up as it lands** (`scripts/vanguard.gd`, `game.squad.vanguard`): Rynn and Wells search for survivors as always, everybody else, so Hayes and Cole, runs straight down to the police and calls in every floor. Meanwhile those two are not in `Squad.men`, so nothing that counts or orders the squad includes them: ask `vanguard.has(man)` or go through `Squad._all`. At the police they stand guard until everybody is ready to go up (below). If one of the two dies, the other goes on from floor `NEARER_FROM` down, else he comes back. While floor 20 is cut off, or with fewer than four men, they stay together and go down later, as above. Check: `dev/vanguard`, one part after `--`.
- **Until they are found the officers hold their floor** (`Duty.holds_floor`): from the call on they go through all of its doors again and again (`DoorRounds.again`), walk it and guard its stairs, and nobody goes to another floor unless they starve. They wait at the door only once the soldiers are one floor away (`PoliceRadio.are_near`).
- **Nobody stands inside somebody else** (`scripts/elbow_room.gd`, `game.alife.elbow_room`): of two who stand closer than `GAP` one takes a few steps aside, whoever has the least to do first. Whoever is led, tended or held stays put.
- **The Vances of floor 22** (`scripts/vance_family.gd`, `game.alife.family`): Garret Vance, CFO of Vanguard Security, his daughters Alice and Kathrine and two armed guards of the company live in 2202 (`family:` in `texts/residents.txt`), in every game. `VanceMan` is Garret or a guard, `Runaway` a daughter. What they do is in `scripts/deeds_of_family.gd` (search, mend the intercom, call for help, board up, guard), what they say in `scripts/family_talk.gd`.
	- The daughters are the first to run off (`RunawayLife`, way `runs_off`): Alice up, Kathrine down, loud (`FUSS`) and clumsy. They ask behind doors for shelter and are mostly turned away. They get through the shut door of 22 and the furniture on the stairs, nobody else does.
	- When one is missing Garret stays at home, mostly, and sends one of his guards or both (`VanceFamily._sends_them`, `memory.sent_for`), who look for her with `guard_search`, report to him now and then, and walk home once they have her. He only knows what he sees or what they tell him. He goes himself in `GOES_HIMSELF` of the cases, or when he has nobody left.
	- Of the guards who are not out searching one stands at the door (`GuardDoor`, `GuardHalls`, food) and one stays a few steps from Garret or a daughter (`GuardNear`); they change every `CHANGES` hours (`VanceFamily.is_inside`). None of the three men hides (`Folk.stands_tall`): no kneeling in a corner, lamps on even when something is about. Two violet lamps of their own (`UvLamps.Light.flat`) go up when they are uneasy; they do not know what those do.
	- A daughter who was let in stays in that flat until her time is up (`Folk.stays_inside`), whatever she hears outside, and goes back in when something chased her out. Whoever saw or heard it can say so (`is_seen_going_in`, `tells_of`): to the survivor once Garret has told them, and to the guards, who ask people on the way and knock at that door.
	- `Runaway.can_be_led_away`, `is_led_away(by, room)` and `goes_free(why)` are for whoever kidnaps one: she walks along, sits in their flat, and walks home when free or when they leave her alone. `family.is_told_held(id, room)` tells Garret, and his men go there.
	- They are children: never searched, cuffed or stripped, no bullet hits them, and there is no body. Whoever the Mimic or a convert takes goes out like a bad picture (`Vanishing`) and comes back hours later as a `TurnedDaughter`, a convert that looks like her until it opens up (once it opens up, six legs out of its back carry her: sheets by `source_art/school/spider.py`, made from those of `turned.py`). She goes home first, and gives herself away by speaking of her mother, who is dead.
	- Bringing one home: Garret gives a civilian a pistol, 40 rounds and two magazines. A detective gets the family down to the police base, as soon as `custody.moves_in` is there.
	- Check: `dev/family`, with a folder it films. Test games: `dev/weeks`.
- **Then the police leave** (`scripts/withdrawal.gd`, `game.alife.withdrawal`): as soon as the soldiers have a checkpoint they call each other to the base and walk up together, one soldier ahead, who waits for them at every corner, and one behind. From then on they are in `Rescue.with`, marked `escorted` until they arrive, so the blood test, the fire on the roof, the seats and the flight are the same as for residents. They still shoot at what they see. While one of them is down they wait for `HURT_FOR` hours, then one stays with them and both follow. Residents at the base, the night guard and people out of the cells come along; a convert stays behind its bars. Whoever is with the survivor stays until sent back. A captain is called over the radio, and a survivor in a cell is let out. When the soldiers leave without them they are back to normal and may call again. After a flare alone nothing of this happens. Check: `dev/withdrawal`, one part after `--`; `dev/exodus` plays whole games in which the radio works early.
- Whoever works on it sits on the chair in front of it, the survivor too. How they move there is in `scripts/desk_work.gd` (`DeskWork.MOTIONS`: "solders", "fits", "calls", and "rests" while somebody talks to them): the back, the head and both hands by the second. It is drawn by `scripts/doll.gd`, so it fits all clothes and bodies, and nothing is drawn for a new motion. For people the name of the motion is their `pose`, for the survivor it is `game.sit_down(x, motion, seconds)` and `survivor.get_up()`. The chair is in the scene and stands `DeskWork.BACK` behind the spot they walk to.
- Whoever sits there can be asked "How is the radio coming along?". The answer goes by how far they are and how tired they are (`RadioTalk.how_it_goes`). "Let me take over for a while." makes them stand aside, and the survivor sits down for one shift (`PoliceRadio.is_lent`, `is_mine`). While an officer sits there nobody else can use the radio. `dev/desk_poses` shows every step for several outfits, `dev/police_radio -- film` plays it.
- What they say is in `scripts/radio_talk.gd`. The big steps are in the log as "radio".
- `dev/police_radio.tscn` checks each step alone. `dev/radio_days.tscn` plays whole games without the survivor and says how far they came and what stopped them: `godot --headless --path . dev/radio_days.tscn -- 1 8` is game 1 to 8. Measure again after every change to the Mimic, the converts or the officers: it should be 10 to 20 percent. `PRIES=999` shows how many hours at that door they live to do, and with that how many it has to take.

### The family that soldiers and police look for

Garret Vance in 2202 is the CFO of Vanguard Security Inc., and soldiers and police have his name on a list (`scripts/important.gd`, `game.alife.important`). Everybody with `important = "vance"` in their entry belongs to him. Both sides call his apartment over the intercom and ask whether the family is alive (soldiers once their camp stands, an officer from the intercom of the base). It really rings there, so the Mimic hears it too, and whoever is in there picks up: he does, or a convert who lies, or the Mimic, or the survivor. Nobody picks up or the line is dead: they call again up to four times, and later knock at that door first.

When somebody of the family answers, or calls by themselves (`family_calls`, soldiers answer before the police), somebody comes: the soldiers bring all of them up for the blood test and the flight, two officers take them down to the base. He goes with the soldiers, but not with the police while a daughter is missing. Soldiers and officers who meet a missing daughter know her name, ask for no ID and put her into no cell, and tell her father over the intercom, or go there when his line is dead. Whoever of the family is first at the door shouts for the others, who come from their round or the other end of the apartment when they hear it; without Garret somebody comes back after an hour, twice at most. With the police radio both sides share what they know. Check: `dev/important`.

### What they think of each other, and of the player

Nobody has a hidden number: an opinion is the sum of things somebody remembers, and each of them fades. It runs from -100 to 100. From 20 on they like somebody, below -20 they do not, below -60 they hate them.

| File | What it is |
| --- | --- |
| `scripts/opinions.gd` | `mind.opinions`: what one person remembers of others. `Opinions.KINDS` has every kind of event with what it is worth, how long it lasts and its words |
| `scripts/social.gd` | `game.alife.social`: finds out who saw something, lets soldiers call it in, keeps the player's name with each group, and starts conversations |
| `scripts/social_talk.gd` | All lines of those conversations, each with when it fits |
| `scripts/contacts_page.gd` | The tabs Contacts (people) and Factions (groups) of the app Info on the phone. A new tab is a name in `PhonePage.TABS` and its list in `_texts` |

- Work comes before talk: whoever is at a job (`Social.is_at_work`) says small talk and news on the way or over the work and does not stop for it, and less often (`AT_WORK_AGAIN` instead of `AGAIN`). Only what somebody came for (`at_once`), a trade and a quarrel make them stop.
- Something happens: `game.alife.social.did(who, "fed", to_whom)`. Whoever sees or hears it remembers it. A new kind of event is one line in `Opinions.KINDS`, and one in `Social.WORTH` if groups care.
- The player's name with a group is `Faction.standing` times 100. It changes only once a witness of that group is alive to pass it on: soldiers after a few seconds by radio, others after most of an hour. At -75 soldiers shoot on sight, below -20 they do no favors, from 25 on they give more. Rynn treats everybody whose name is not that bad, see Medics. It fades by 2 a day. Residents are no group.
- Two people who stand together and have time talk now and then: small talk, a deep talk, kind words, a slight or an insult, by temper and by what they think of each other. It changes their opinions, passes on what they know of others, and can be overheard.

Whoever clears `squad.outlaw` in a check or in the console also has to reset `standing`, or the bad name sets them on the player again. Check: `dev/social.tscn`, with a part from the top of the file after `--`, or a folder for pictures.

### What they cannot shake off

`mind.trauma` (`scripts/trauma.gd`) is what somebody went through: whom they saw die, found dead or were told about, that they were in its hands, that they killed somebody. How much a death hurts, from 0 to 1, comes from what they thought of the dead at that moment. A stranger is with them for some days, a close friend for about four weeks, which is the whole game.

- Officers and soldiers like their own people from the start (`Social.know_their_own`, the event `comrade`, which never fades): partners who go everywhere together more than the others, each pair a little differently. Residents and robbers are no group.
- It takes sanity at once and more over the days, down to a limit. They sleep badly and start up from nightmares. Where it happened scares them for good, and it comes back when they get there again or see the monster: they stop dead for a moment.
- What it makes of them is always the same for the same person (`way`), by courage, temper and how quiet they are: `fears` loses the most courage, `rages` gets reckless and quarrels, `withdraws` hardly talks to anybody, `carries_on` shows little. Wells rages, Rynn withdraws, Reyes carries on, see `Trauma.THEIRS`.
- A deep talk helps a little, up to a quarter, and two who miss the same person like each other more afterwards.
- For other code: `pain_of(id)`, `weight()` for all of it, `way()`, and `courage()`, which is in `Mind.nerve` already. Something new that leaves a mark is an entry in `Trauma.KINDS`.
- Whoever was not there knows nothing. A soldier floors away learns it when nobody answers the radio, Reyes when somebody reports to her.

`dev/trauma.tscn` checks it. `GRIEF=1` with `dev/duels.tscn` and `CALM=1` with `dev/weeks.tscn` measure what it does to fights and to the building.

### What was said before stays in view

The talk box keeps the line before and what the survivor just asked above the newest line, small and faint (`Conversation._before`). When somebody called the survivor over, that call is the line before. A question or answer still names its subject, because it can stand in the list long after the line that it belongs to: "Is that thing gone?", not "Is it gone?".

Escape (or E) says goodbye from every page of a talk (`Conversation.leave`), and the box shows it at the bottom left. The same press never opens the menu. It is only said, so nothing on offer is taken or turned down. Whoever demands an answer, with a gun, in handcuffs or at an ID check, gets silence instead, and the box says so (`demands_answer`); that counts as it always did.

### A yes for whoever asks, and coming back to what somebody said

The talk box opens at the topic "Answer" when there is something to answer: everything that belongs to what they just said. It stands above "Ask", so nobody has to look for a yes among the questions.

- Whoever asks for help gets a plain yes among the first four answers and a plain no. A new plea needs both. For food, water and a bandage the yes is `FollowUpTalk.yes`, a promise (`game.favors.promise(one, what)`) that is noted on the phone and has to be kept within a day. In the talks of converts (`lure_talk.gd`) the yes means going along or waiting with them.
- `Openers` puts its own answers under "Answer" and everything else that can be said below. `Topic.to_that` marks answers like that.
- `Speech` hands every line that the survivor understood from somebody they could make out to `FollowUp.heard` (`scripts/follow_up.gd`). It sorts it by its words into "face" (somebody is no human), "death", "it", "sound" or a need, and keeps it for three hours in `memory.said_aloud`. The next talk with that person begins with questions about it. A voice at a door or on a radio is nobody.
- They answer only what they know: `how_known` tells apart what they saw, were told, heard yelled, or only believe. "I'll warn the others" makes it something to tell (`Findings.is_told_of`, `how = "told"`). It can be wrong, and nothing shows that: others only suspect somebody whom no one has seen without the face.

`dev/follow_up.tscn` checks it: `pleas`, `said`, `false`, and `police` for an officer.

### The detective's first morning

The detective is the first in `Careers.PLAYED`, so a new game begins with that one unless the player picks somebody else (`Careers.DEFAULT` is still Marsh: old saves and most checks go by it). It begins at `Careers.ALL.police.begins`. `scripts/briefing.gd` (`game.alife.briefing`) lets the officers form up there, beside that spot and to the side with more room. The Lieutenant comes over through Greetings and Openers and asks what to do next. Each answer gives a real order: `Orders.send_for`, `Orders.take_plan`, `Orders.take` or `DoorRounds.again`; a new one is a line in `_answers`. Whoever walks off is asked again later, for half a day. "Let's plan what we do next." opens the same list with her at any time. What she says about what they know is what they know. Checks that need the officers for something else set `Briefing.happens = false`. Words: `scripts/briefing_talk.gd`. Check: `dev/briefing`, with `start` or `leaves` after `--`.

### Asking for an ID, and the list of residents

`scripts/papers.gd`: the detective can ask every resident, and whatever looks like one, for the ID. `holds_up` in a node of a Dialogue is the name on it, and Conversation shows the card (`IdCard`) until the talk is over. It tells the name (`Names.learn`). Who has none is `Holding.has_papers`. T opens `scripts/register.gd` beside the talk box, the tablet with a picture, the name and the apartment of everybody on the list. It turns to somebody only when their name is known, and it never says that something does not match: a convert has the papers of whoever it was, but names another apartment. Pictures come from `Wardrobe.photo_of`. Check: `dev/briefing` with `papers`.

### The police officer has their own words

Every talk is written once, for a resident. When the survivor is the police officer, `scripts/cop_talk.gd` swaps the words at the last moment, in `Dialogue`, `Conversation` and wherever something is called out. Everything that counts, sorts or looks for answers goes on by the original words.

- A new answer needs the officer's words as well: either `police = "..."` right beside `say`, or a line in `CopTalk.MINE` under the original words (`TO_COPS` and `TO_ARMY` for what sounds different to officers and soldiers). `dev/cop_talk.tscn` fails for an answer without them.
- `CopTalk.THEIRS` is what people say to a uniform that they can see (`CopTalk.shows`), `REPLIES` what fits an officer's answer in any clothes, `FROM_COPS` what troopers say to the detective and `FROM_BOSS` the same from the Lieutenant. Whoever was told that the survivor is a detective says that instead of officer (`CopTalk.by_rank`). A line that is reworded elsewhere has to be reworded there too, and the check says so.
- Nobody asks an officer which floor they are from: see `CopTalk.meeting`.

### Nobody carries their name on their forehead

The survivor knows a name only after asking for it or reading it on an ID (`scripts/names.gd`, kept in `game.known_names` by the name itself). Until then every label has what can be seen: "Officer", "Soldier", "Pilot" or "Woman in a grey hoodie", made from the clothes.

- Whatever shows who somebody is asks `Names.shown(one)`, never `one.called`. Only the console and the spectating screens show real names.
- `Dialogue` adds "What's your name?" to every face to face talk while the name is unknown. Whoever dislikes the survivor refuses.
- When somebody answers the survivor and their own name is in the answer, it is known from then on. So nobody should introduce themselves in their first line.
- Names of others can be said in talk. They label nobody. News of a death or an errand with a name also needs a floor or room.
- Converts, turned soldiers and the Mimic as a neighbour use the same words and answers. A detective knows the officers.

`dev/names.tscn` checks it.

### What goes through their head

Every 0.4 to 1 hours a thought comes up in everybody who is awake (`alife.thoughts`, `scripts/thoughts.gd`, words in `thoughts_talk.gd`). It is kept in `mind.thought`, the screen for watching people shows it under Memory, and sometimes they say it: to somebody beside them, to the survivor, or quietly to themselves. Lonely, shaken and noisy people talk to themselves more often.

- `mind.losses` has everybody whom they saw die, found dead or were told about: how close they were (`close`, `known`, `foe`, `stranger`), and who did it, if they saw that. The dead weigh most, and a close friend comes back for weeks. Whoever was not there knows nothing until somebody tells them.
- How they put it depends on what they are like: sad, angry, scared or calm. `mind.trauma` decides how much a death hurts and how they take it.
- "How are you holding up?" gets the same answer while a death is on their mind.
- Everything else has a condition in `Thoughts.fits`: hunger, thirst, wounds, the dark, a noise, what they learned about the monster, whom they are grateful to or angry with.
- Nobody says a thought in a fight, in hiding, or while they know that it is near. In one place it is quiet for `PLACE_RESTS` hours after each one.
- Soldiers do not talk about their own dead here, see `LossTalk`.

`dev/thoughts.tscn` checks it.

### Whoever is around while the survivor takes a shower

They remark on it (`scripts/bystanders.gd`, `game.alife.bystanders`, words in `scripts/shower_talk.gd`). It is only a joke: no opinion and no reputation changes. Everybody says one thing for each shower at most, two of them in all, and somebody may say another afterwards while the survivor still drips. The water drowns words, so whoever stands too far away says it once the water stops. Nobody jokes in danger or right after somebody close to them died. Which list it is depends on who they are: strangers, friends, people who dislike the survivor, whoever owns the bathroom, police, soldiers, those who lost their mind, and converts, who get it slightly wrong. Whoever only hears the water does not know who it is. Check: `dev/shower`.

### "What are you doing?"

Everybody can be asked that, face to face and through a door (`game.doings`, `scripts/doings.gd`, words in `doings_talk.gd`). The answer is what they are really at, taken from the same places as `Behavior`: their deed, what their group wants, or the soldiers' task.

- A new `Deed` needs a line in `DoingsTalk.DEEDS`: on the way, at it, and what they say to somebody they don't quite trust. `dev/doings.tscn` fails for one without.
- With an opinion below 0 they leave out where they go, and whoever dislikes the survivor refuses or lies. Nobody admits that they are out to rob somebody.
- People stop what they do when they are called, so `Doings.notes` keeps what it was, for `JUST_NOW` seconds.
- What only looks like a person answers with its story, in whole sentences like anybody else.

### People in uniform and people who live here

When a soldier or an officer and somebody who lives here have time for each other, they talk, and whoever is near hears it. The lines are in `scripts/service_talk.gd` (`ServiceTalk`): `MILITARY`, `POLICE` and `COLLEAGUES` (an officer and a soldier). `Social.meet` starts the talks, like all others.

- An entry is `[kind, "conditions", ["c ...", "s ..."]]`: "c" lives here, "s" wears the uniform. All conditions have to be true (`holds`), so nobody mentions handcuffs, a test or a dead friend that was not there. Entries with more conditions come up more often.
- Nothing is repeated while there is something else to say (`REMEMBERS`). In one place such a talk begins every 0.12 to 0.3 hours at most (`Social.SERVED_AGAIN`), so a full camp does not chatter all the time.
- People who wait with the soldiers may talk, except during the test itself. Officers do not while they work, stop somebody or listen at a grille.
- What officers say while they stop, cuff, question, rob or ask for volunteers belongs to the police (`PoliceTalk` and the deeds), not here. They leave behind `memory.was_cuffed`, `memory.helps_police` and the deed "robbed", and the talks pick that up.
- `HEARS` has their answers to news, by side. Officers are called by their last name (`Person.spoken_name`).

`dev/service.tscn` checks it.

### What the survivor finds out, and telling others

The survivor learns the same things about the monster as everybody else, the keys of `Mind.LESSONS`: by watching it, in person or on a camera, by coming to harm near it, and from people who say them.

| File | What it is |
| --- | --- |
| `scripts/findings.gd` | `game.findings`: what the survivor knows and how they know it, whom they have seen get up from the dead (`cases`), and telling it (`tell`) |
| `scripts/findings_talk.gd` | All words: thoughts, what the survivor says, and what residents, soldiers and converts answer |
| `scripts/findings_page.gd` | The tab Facts of the app Info on the phone |

- `talk_of(person, tree)` puts "There's something you should know." into any conversation face to face. It is called where a talk opens, and also for converts, or its absence would give them away. Doors have no such answer.
- What was seen counts in full, what was only heard counts `HEARSAY`. A person and a group take in `TAKES_IN` new things a day, and a group is thankful only once for each (`paid`), so hardly anybody ever knows everything.
- `mind.insight()` says how much of it all somebody knows, from 0 to 1. Use it where knowing should help as a whole (`Alife.KNOWING_HELPS`), and `mind.knows_that("light")` where one lesson changes what somebody does.
- Light is learned in three steps (`scripts/light_lore.gd`): "light" (it hurts it), "sun" (more so), "uv" (keeps it away). Each needs several separate times of watching, at least `AGAIN` hours apart, and the later ones only count once the first is known. Whoever finds one out writes it down at home (`LightLore.writes_down`), tells others and puts it on the message board; a note with "learned:" in `tells` teaches whoever reads it. "sun" keeps blinds open by day even when people are afraid, "uv" makes the police set up their UV lights. Both do not count for `Mind.insight`. Check: `dev/findings` part `light`.
- A new lesson is a line in `Mind.LESSONS`, one in `Mind._watch_it`, one in `Findings._study` with its pace in `LEARNS`, its words in every table of `FindingsTalk`, and something that it changes.

Check: `dev/findings.tscn`, with a part from the top of the file after `--`, or a folder for pictures.

### Who killed whom

`mind.deaths` (`scripts/known_deaths.gd`) holds what one person knows of each death: who died, who did it, how and why, and how they know that (`RANKS`: did it, saw it, stood near, found the body, was told). `Alife.lose` and `soldier_dies` fill it from the event log and from what each of those who were there noticed. A body only shows its wounds (`SIGNS`), so whoever finds one guesses and says so. The record goes along with the news in `mind.untold`, to the message board, over radio and intercom (`Sightings`), and to whoever they talk to.

All words are in `scripts/death_talk.gd`, with a line for every cause. Nothing there may blame the Mimic for what a person did. A new reason to shoot somebody is one call of `Alife.shoots_for(who, why, by)` and a pair of lines in `DeathTalk.WHY`. Residents do not admit what they did themselves. Whose death the survivor saw (`Alife.seen_dying`) nobody brings them as news, but they can ask what happened. Checks: `dev/police.tscn -- causes` and `-- blades`.

### Threats

R on somebody (or the right click list) is "Threaten": the survivor tells them to get off the floor, or out of the hall or flat, with words alone or with a knife, an axe or a gun in view. In the survivor's own flat R is "Yell: get out" instead. That works on everybody in there, is also in the list on oneself, and the whole floor hears it.

| File | What it is |
| --- | --- |
| `scripts/threat.gd` | `Threat`: what counts as a weapon, how likely somebody does as they are told, and the yell. All numbers are at the top |
| `scripts/keep_out.gd` | `mind.keep_out`: where somebody was told to stay away from, by whom and until when. Anybody can say it: `stay_off_floor(24, who, hours)` or `stay_out_of(place, who, hours)`, then `living.is_sent_away()` makes them go at once |
| `scripts/deeds_of_leaving.gd` | The deeds "leave" and "pack" |

The words are in `CivilianTalk.THREAT` and `ConvertTalk.THREAT`: whatever looks like a person has to offer the same choice, or the missing line would give it away. Whoever goes loses their home there. If they may pack, they empty their drawer first, otherwise the food stays. Nobody wants anything in a place that is barred to them, see `Band._can_reach`; they only pass through when there is no other way, and come back early if they starve. Check: `dev/threats.tscn`.

### A gun in the hands

`scripts/gunpoint.gd` (`game.alife.gunpoint`) is what people make of a gun that the survivor holds, as soon as they see it. Nothing in it needs a menu.

- A gun in the hands is worth a remark once in `REMARKS_EVERY` hours. Timid people step back, and nobody without a gun robs somebody who has one.
- A gun that points at somebody is a threat without words. They stop and do one thing (`Way`, picked in `choose`). With little nerve they put their hands up or beg, or run when they are far away. The brave run and yell for help (`CALLS`: whoever hears it decides whether to come, and the Mimic hears it too) or shout at the gun. With a knife the brave attack from nearby, and robbers with a weapon always do. Whoever backs off or yells leaves the place for `KEEPS_AWAY` hours after `GOES_AFTER` seconds, but never their own home.
- Whoever has their hands up stays like that while the gun is on them, and `GIVES_UP_FOR` seconds longer while I stand before them with it. "Search them" (`scripts/frisk.gd`, `game.frisk`) then shows what they carry, like a drawer. They hate me for that ("frisked", and "robbed" if I took something) and get away. A convert offers the same and opens its face when it is touched.
- It costs as much opinion as any threat with a weapon ("held_up"), once for each time.
- A convert does the same in the same words, and the Mimic as a neighbour at least turns round, or a gun would tell them apart. Soldiers have `GunLaw`. Whoever belongs to the faction "police" is left out: they have rules of their own.
- Whatever moves people by its own code asks `gunpoint.works(one, delta)` before a step, as `Band.run` and `Convert.live` do.
- Raised and begging hands are `scripts/hands_up.gd`, arms bent by code that fit every body and all clothes.

Check: `dev/gunpoint`, one part after `--`, or a folder for pictures (needs `--fixed-fps 60`).

### The first gun, and rounds

- Everybody finds a P12 early, full, with a box of 12 beside it (`Loot.sidearm`, `SIDEARM`): next door in 2504, whose keycard lies in the hall of floor 25. The hacker has it in the laundry basket on floor 23 (`SIDEARM_AT`), and whoever begins with a gun gets no other: the criminal, and the detective, who has a full P12 and a flashbang on the belt. The empty one in the old nest, 2406, is still there. Residents without a gun take a P12 out of drawers and from bodies, and then rounds and magazines for it (`Civilian.wants_gun`), all but children.
- `Loot.ROUNDS` lays boxes behind other doors on floors 25 to 23, dealt anew in every game. With what was there before that makes about 64 pistol rounds on these floors (58 to 73, the first gun included) and 8 to 12 shells. Before, there were about 6 rounds and 2 shells.
- `Loot.everything` puts what matters first, because the store rooms overflow with things that found no other place.

Check: `dev/ammo` deals 40 games and counts.

### Who a shot goes past

`scripts/line_of_fire.gd` (`game.bullets.line`) decides which people a bullet passes. It is asked for every bullet, whoever fired it.

- **Nobody hits their own side**, at any distance: officers and soldiers among themselves and each other, groups that like each other, people of one band, and whoever goes along with the player. The player is on that side as an officer (as long as the others trust them) and, for the soldiers, as an officer, as somebody from the military or in their uniform. It ends when one of the two is the other's enemy, so robbers, outlaws and whoever attacked somebody can be hit.
- **A shot at a monster is only for the monster.** `meant` in the bullet is who it is for. When that is the Mimic or a convert with an open face, the bullet goes past everybody in front of it, strangers too. For the player `aimed_at` finds the monster along the barrel or under the mouse, only when it can be made out. The exception is somebody who attacks the player and has the mouse on them.
- Whoever a shot is `meant` for is never passed. That is why officers can still shoot somebody they arrested.
- A convert with a shut face, a turned soldier with his face shut and the Mimic as a neighbour count as whoever they play, for bullets, the mark and the aim. Nothing may tell them apart here.
- `draw_mark` puts four faint corners around whoever a shot would hit. No corners: nobody would be hit, for example a colleague.
- Nobody waits for a free line any more: officers and soldiers fire past their own people and past the player.

**Locks of gates.** With the mouse on the lock of a barred gate the bullets are meant for that (`_lock_aimed_at`), and otherwise they fly through the bars as before. `Gate.be_shot` counts what each kind of gun takes from it (`LOCK_LOSES`): three bullets of the pistol, five of the MP5, one shell from near by. The gate then stays broken open, for the Mimic too. "Shoot the lock" in the list of the gate does the same without the mouse (`Pistol.shoot_open`), for whoever carries a loaded gun. It holds for the plain gate, the security gates, the cells and the padlock on the chain. The gate of the fire escape has a lock without a gap and takes no harm, nor do doors and shutters. Check: `dev/shot_locks`.

Check: `dev/friendly_fire`, one part after `--`, or a folder for pictures (needs a screen).

### Yelling at somebody

Q while the right mouse button is down on somebody is meant for them (`scripts/shouts.gd`, `game.alife.shouts`, words in `scripts/shout_talk.gd`), and only the player does it. With nothing in the hands it is "stop", with a gun it is "get down", and whoever is on the ground is told to run home, with or without a gun. Each is as loud as any yell (see "Yelling"), so the Mimic hears it from the next floor.

- `target()` is whoever the mouse is on, else the first one before the barrel. Without anybody there Q is the usual yell.
- Whether a resident stops goes by nerve, temper, opinion of me, strength and uniform (`chance_to_stop`). They stand for `STANDS_FOR` seconds. It costs a little opinion ("yelled_at"), nothing with friends.
- Whether they get down goes by what `Gunpoint.choose` says they would do for a gun (`LIES_DOWN`). Each further time helps. Whoever would draw never does. It counts as "held_up", once.
- They lie there while I am near with a gun in my hands, and `LIES_FOR` seconds longer. They can be searched like somebody with their hands up. From a fight or the Mimic they get up without asking.
- Told to go home they run there with the deed "go_home" and stay in for `Requests.INSIDE_FOR` hours. Without a home, or a way there, they leave the place like after a gun. A follower stops following. A gun behind them does not stop them again for `RUNS_FOR` seconds.
- Talking to somebody on the ground, or with their hands up for a gun, opens a talk of its own instead of the usual one (`scripts/surrender_talk.gd`, for whoever `shouts.has_given_up`): get back up, stay down until I am gone (`STAYS_FOR`), show your hands, throw your weapons away, search, you can go, go home, who they are, where they live, what they were doing, whether they are armed, and sorry. They really do it (`stands_up`, `goes_down`, `stays_down`, `lets_go`). They stay as they are while we talk. Who has the nerve lies about a weapon; with a gun in my hands they throw it away all the same (`Civilian.throws_weapons`). E talks, R searches. A convert has the same answers and words, and names the wrong apartment.
- Officers and soldiers answer and do not obey; officers stop for one of their own. Whoever is with them, in cuffs or being bandaged stays where they are.
- A convert has the same odds and the same words, lies down and runs off. The Mimic as a neighbour turns round, as for "Hey".
- Whatever moves people by its own code asks `shouts.works(one, delta)` before `gunpoint.works`.

Check: `dev/shouts`, one part after `--`, or a folder for pictures with the real mouse and key (needs a screen).

### ORDERS on the middle mouse button, and arrests

The middle mouse button held down opens ORDERS (`scripts/orders_menu.gd`, `game.orders_menu`), with or without a gun. The wheel, the mouse, arrows or numbers mark a line, and letting go says it; nothing marked is nothing said. A click shorter than `CLICK` leaves it open for the next one. Time goes on. A line that cannot be done now is grey, with the reason below it once it is marked. Q is only the yell again, and acts at once.

What is in it depends on what is under the mouse (`scripts/order_targets.gd`: `at_mouse`, `rows`, `do_it`):

- A person: FOLLOW ME (friends only, others say no), and what is yelled at them, see below. Somebody who follows me, or a trooper: only they are meant with what follows.
- A door: breach, search the room for hostiles, knock and tell who is in there, search the room for supplies, board up, guard. A door or a thing under the mouse wins over one of my own people who stands before it, and a door counts in the dark too.
- A cabinet, a heap or a body: search it and bring me everything, take it to the base or to my apartment, take the body away.
- Dark lamps, a generator, furniture on the stairs: the order for that.
- Anything else: guard this spot, search this floor for food or supplies, clear its bodies, scout the floor above or below, back to your post, and the big screen of V for any other floor.

One of those who are here does it, whoever is free and nearest. With two or more of them, a search of a room asks "Who goes in?" first (`asks_who`, `GO_IN`): all, two, or one by name. A second click or a number says it, Escape calls it off.

Next to the title is a tab ALL with its key X (`toggle_all`, only with two or more people). Lit up, the order is for the whole squad (`OrderTargets.squad`: those who come along and hear me, or while nobody does, whoever takes orders here), and nobody is asked who goes. A hall or a floor is shared out: each scouts other halls and searches other rooms. Where there is work for one (breach, knock, board up, loot, a switch, one room for supplies), one does it and the others stand guard around it until that is done (`Orders._covers`, a guard order with `covers`), then they walk behind me again without a report.

Searching a room for hostiles is the order "clear" (`Orders._clears_room`). All who go in share one list of spots, closets as well (`order.shared.stops`). At a locked door one of them shoots the lock out while the others stand beside it (deeds "breach", "order_stack"), then each takes the nearest spot that is left, gun up (`order_sweep`). A spot that a fight kept them from goes back on the list. The first one back tells what they saw there: people as they looked, a fight and how it ended, and when there was a part they did not get to (`OrdersTalk.cleared`). Nobody goes in without a way: the line is grey when it is locked and nobody has a shotgun with enough shells.

All of it ends in `Orders.give_plan`, so it is work like any other and can go wrong like any other. At a person:


- Everybody has GO AWAY and ON THE GROUND. Whoever stands there and is told to go away does so with the odds of stopping. Without a gun people get down less often (`NO_GUN`), more often with an officer near (`NO_GUN_POLICE`), and that officer keeps them down as well.
- The detective also has DETAIN, SEARCH, UNCUFF, TAKE TO A CELL and GO TO THE POLICE HQ (`scripts/arrests.gd`, `game.alife.arrests`, words in `scripts/arrest_talk.gd`). The first four need somebody who has given up and an officer in the same place (`helper_for`): those who follow me first, never the Lieutenant.
- What happens at the body is a scene of `Stops` with `order` in it, so the officer has to be there and do it. `Arrests.is_done` says what comes after. Handcuffs from an order stay on, the person stays on their knees while one of us is near (`LEFT_AFTER`), and later it goes on like with anybody left in handcuffs.
- A search tells what is in the pockets, puts weapons on the floor and reads the ID, which teaches me the name. A convert is handcuffed like anybody and opens up when it is searched, like it does for me.
- The way to a cell is an order like any other ("cell", deed "order_cell"). Then he asks over the radio whether to regroup or to go back to his own work (`asks`). ORDERS has the two answers on top then, and so does the radio panel. Without an answer he comes back to where I sent him off. An officer who did not follow me does not ask.
- GO TO THE POLICE HQ, and the same in the talk box, asks them; a stranger may say no. Whoever agrees lives there from then on (`Custody.moves_in`), as long as there is a bed. A convert walks there as well (`is_sent`).
- Aiming at somebody with an officer over them means that somebody (`Shouts.target`).

Check: `dev/arrests` and `dev/orders_menu`, one part after `--`, or a folder for pictures (needs a screen and `--fixed-fps 60`).

### Dangerous ground

Ground that hurts whoever steps on it is a `DangerousGround` (`scripts/dangerous_ground.gd`); so far only `LiveWater`. For another kind, extend it and say when it `is_dangerous` (never while `planked`), when it `is_gone` and how much it `bites`, and draw its plank. The place does the rest for the survivor, `scripts/dangers.gd` (`game.dangers`) for everybody else, also in places that are not on screen.

- Nobody knows of it before seeing it, feeling it or being told. Whoever looks that way sees it from about 230 pixels: live it glows, dead it takes some light. Nobody sees it in a fight. The Mimic has to feel it first. Soldiers share what they know by radio, others when they talk.
- Soldiers and police who know of it throw a plank across, whether the power is on or not (`cover`). Whoever walks over the plank is safe, the survivor too. The power stays on.
- Everybody else goes round, however far that is, and where there is no way round they stay on their side: `Band.is_way_to` and `Band.travel` ask `game.dangers.refuses`. Only whoever starves or has their home over there takes the power off first, or runs through and is hurt less.
- The Mimic breaks a plank by walking on it (`break_plank`) and then stands in the live water. Soldiers and police lay a new one when they see that. Everybody else believes in the plank until they have seen it broken.
- Nobody stands in front of it for ever: after `STANDS_FOR` seconds they go through.
- Soldiers repair a broken hall switch with their tools, once for each hall, and turn on wall switches where there is power.
- The survivor mops it up with E while the power is off, twice as fast with something that soaks. After that the power may come back.
- Whoever walks by their own code asks `game.dangers.stops(who, to)` before a step and `works(who, delta)` before anything but a fight.

`dev/puddle` checks all of it. After `--` comes one part: `mops people careful convert monster soldiers police led plug lamps keeps`.

## Bodies

`Wardrobe.compose()` and `Wardrobe.person()` take a `build`: `"old"` (`Wardrobe.BUILDS`), or nothing for the ordinary man or woman. In `Folk.DATA` it is `body`. They are dressed like everybody and then reshaped as a whole, so new clothes fit by themselves. After new poses on the sheets of clothes run, in this order, `source_art/cringe.py`, `source_art/knock_and_sit.py`, `source_art/builds.py`, `source_art/outline.py`, and last `source_art/shading.py`. Check: `dev/builds`.

Faces and skin: a line `looks` in `texts/residents.txt` gives a resident or a career another head (`Wardrobe.LOOKS`), a darker skin (`brown` or `dark`, `Wardrobe.SKINS`), or both. It travels in the dictionary `wears` as `looks`, so every pose, gun, knife, wound and convert follows. The survivor keeps the usual face. `source_art/looks.py` makes the sheets `look_...` from `source_art/people/looks`; run it after `builds.py` when there are new poses. Give long hair no top with a hood, it lies over the hair from behind. Check: `dev/faces`, and with a folder after `--` it draws everybody in all poses.

The night guard has a head and a vest of his own (`watchman`, `guard_vest`, made by `source_art/guard_vest.py` out of the police vest). **The schoolgirl** of the first try is only a model, nobody in the game is her (Alice and Kathrine Vance have the heads `red_bob` and `black_bob` and the uniform further down): head `freckles`, body `teen` (`Wardrobe.HER_BUILDS`), and `school_skirt` with `school_shoes`, all from `source_art/school/school.py`. Her skirt is drawn for standing, walking, running, turning, crouching, knocking and sitting; other pictures still show trousers, and guns, kneeling, falling and lying have no skirt. Draw those before she walks around in the game, and leave her out of showers, undressing, looted clothes and the kill animations. Her short hair is the head `red_bob`. **A second schoolgirl** has the head `black_bob` and `short_skirt` with `short_shoes`: just above the knee, always over dark leggings, never shorter, and the same limits hold for her. **Two men in suits**, also only models: head `silver` with `charcoal_suit` and `charcoal_trousers`, and head `shades` with `black_suit` and `slacks`, both with `dress` shoes (`source_art/suit/suit.py`). The second man with sunglasses is `fade dark` in the same black suit. The suits are drawn in every picture and work with guns, hands up and lying down (`dev/armed_poses` with `suits`, `dev/surrender_poses`, `dev/shot_poses`). **Both girls now wear** `school_blazer`, `short_skirt` and `school_boots` (`source_art/school/blazer.py`, run it after `school.py`). Pictures of all of them: `dev/models.tscn` with a folder after `--`. With `guns` before the folder: the men in the dark with the lights on their guns. Who has `gun_light = true` draws a pistol for its light, as all officers do.

The black line around every piece of clothing is in the sheets themselves, so it costs nothing while playing and every pose, outfit and body has it. `source_art/outline.py` draws it, without generations, and remembers in `outlined.json` which pictures have theirs: run it after any new or redrawn sheet or lying body, as often as you like. Uniforms (`navy_...`, `swat`) and the soldiers' own sheets come with lines inside and only get the black one around the whole figure. `source_art/shading.py` then gives everything the four tones of the soldiers' cloth, also without generations, and remembers in `shaded.json` what it has done; it keeps `outlined.json` in step, so both can run again at any time. `source_art/navy_uniform/holster.py` comes after both when the trousers of a drawn uniform (`navy_olive`, `navy_grey`, `swat`) are new: it gives every upright picture the same hips and thigh holster, which twitched before, and a darker far leg. `source_art/navy_uniform/armed_chest.py` comes last and makes `*_armed.png`, the chest and arms of whoever holds a gun: the chest of the standing picture, with the vest towards us, and the drawn arm with its folds. The near shoulder of such a chest is further back (`ArmedLook.STARTS`, `Arms.starts`), and the far arm hangs behind it. After a merge conflict in a sheet take the sheet of the other branch and run all four. Where `ArmedLook` cuts an arm away, it draws the line again itself.

"eat_can" in `Wardrobe.CLIPS` is eating out of a can with a spoon. Its pictures are on no sheet: `scripts/eating_look.gd` makes them when somebody is dressed, out of the body without arms and the bent arms, so they fit every body and all clothes, and masks are off in them. What `Wardrobe.compose()` returns therefore has one row more than the sheets. One spoonful is `Survivor.SPOONS`, in `Survivor.SPOONFUL` seconds. Check: `dev/eats`.

## Where the soldiers live and what they live on

- `scripts/sweep.gd` is the order in which they take the building: one floor after the other, and how each thing is done: walking the halls, knocking, moving. What comes next is not decided there, see the next point. `camp_floor` is where they live, `Squad.rests_on()` is that floor after everything else is considered, `Squad.camp()` has its spots.
- **What they do next** (`scripts/objectives.gd`, `game.squad.objectives`) works like the deeds of the residents: `all()` lists everything there is to do right now with what it is worth (`WORTH`): power, the police who called over the radio, doors, a generator, moving on, a second knock after `KNOCKS_AGAIN` hours where nobody answered, scouting the next floors, a round. Hours of the day, people in the camp, fear of a floor and where they knew the Mimic to be a short while ago (`danger`) change that. `Sweep.plan` does the best one, and `run()` lets them turn round on the way when something else has become more important. They evacuate one floor at a time (`Sweep.evacuates`): while somebody waits in the camp nobody knocks on the next floor, Wells only scouts it. Only the last one alive goes ahead (`ahead`). They try to get through the whole building before the helicopter leaves and set their own pace: `spare()` is the daylight left minus the floors left times `takes`, the hours a floor took them so far. With time to spare they knock a second time where nobody answered, up to `KNOCKS_AGAIN` hours later (`waits`). In a hurry (`is_hasty`) they knock once, scout one floor ahead, walk no rounds and wait only a short while for a spark plug. For residents they saw or heard on a floor (`known_on`) they always stay for the second knock. They do not move before the next floor is scouted. Nobody stands guard for its own sake: `guards()` is true only while `protects()` is, so with residents or the player's blood test in the camp. Then the medic stays with them and Wells goes on alone, otherwise both go. For a new objective add it to `WORTH`, `NAMES`, `all()` and `Sweep.plan`. Check: `dev/objectives pace`, and `dev/objectives days 1` prints how many hours each of them spent on what (about 10 minutes), `dev/residents_saved guards`.
- **What blocks their way** (`scripts/breach.gd`, `game.squad.breach`): they only know of a gate, a shutter or furniture across a hall once one of them stood in front of it (`known`). They go round it while there is another way. If there is none, they force up shutters, tear furniture apart and break security gates, all of it loud. With tools (`Toolbox`) that goes faster and is quieter, and takes one use each time. A plain gate and the chain on the stairs need tools: without any they ask Reyes over the radio, do something else, and take a toolbox from the checkpoint when she has brought it (`needs_tools`). They also break into locked flats where nobody answers, at most `FLATS_EACH` on a floor, as long as more than `KEEPS_BACK` uses are left. What they opened stays open. Furniture that takes more than `TOO_MUCH` game minutes is not for them. Check: `dev/objectives blocked`. Below floor 23 they climb down the elevator shaft, past the furniture on the stairs. Floor 20 is out of reach while `Building.is_cut_off(20)`.
- **Back and forth.** When two parts of the code move the same person in turn, they end up in a door for good. `dev/pacing <seed> <hours>` lets the whole building live and reports everybody who goes through one door six times without doing anything else. Whoever sends somebody to a spot has to remember that they were there, as `Rescue._was_there` does.
- `scripts/checkpoint.gd` is what stands in front of an elevator, the same on every floor of `Building.SHAFT_AT`: sandbags and a lamp on each floor that is theirs (`Building.posts`), the table only where they rest. On 26 only the table, because the camp at the window has its own sandbags. When they move and one of them thinks well of the player, a dated note stays at the old one (`Sweep._leave_note`, `scripts/left_notes.gd`).
- `scripts/supplies.gd` (`game.squad.supplies`) is the stock of the helicopter (`STOCK`), and it runs out: 6 flashbangs, 10 magazines, 80 rations, 130 bottles of water, 3 spark plugs, 2 toolboxes and the medical supplies below, full again only when it comes from the ship. At 8:00 and 20:00 Reyes packs a bag (`TRIP`), goes down to wherever they rest, stays for an hour and goes back up. She does not go while anything is about, and runs for the roof when they do. While she is below nobody guards the helicopter, but it is locked.
- Whoever stays with the soldiers (`Supplies.guests`) eats and drinks out of the camp's boxes, or up at the fire (`_serve`), and the men leave that much in there. What the usual bag does not cover they ask for by themselves: `wanted()` counts who has nothing, what lies in the boxes and who is hurt, somebody at the camp calls Reyes (`_call`), and it becomes the `order` for her next trip, up to `EXTRA`. When somebody goes hungry with an empty box, or the medic has a wounded one and no bandage (`is_urgent`), she comes at once, at most every `RUSH_AGAIN` hours. It is only ever as much as the helicopter still has.
- Medical supplies are in the open kit on the table (`SupplyMedical`): the helicopter has 16 bandages, 4 disinfectant and 6 blood bags. Every treatment by the soldiers' medic uses a bandage (`Medics._uses_dressings`), and without one he treats nobody. For a new use of something they count, ask `supplies.has_one(id, man)` and take it with `supplies.pays(id, man)`.
- What she brings lies in the boxes beside the table (`scripts/supply_box.gd`), as real items. Soldiers fill up from there (`Supplies.top_up`), whatever they hand out comes from there (`Squad.give`), and the player can take it too, but not in front of them. When they move they take it along.
- `scripts/test_kit.gd` (`game.squad.test_kit`) is their only kit for blood tests. The medic carries it. After he has drawn blood it stands on the table until every sample in it is done, and they rest beside it that long. When he dies with it, it is the item `blood_kit` on his body, and nobody is tested until somebody hands it to Wells or Reyes.
- **When they are here.** Only when somebody calls (`scripts/flight.gd`). A flare on the roof or a balcony brings `FOR_FLARE` (2) men after `FLARE_TAKES` (24 h), the police's radio `FOR_CALL` (4). If two are here already, the radio asks how it is; when it is bad they fly off at once (`Squad.fetches_men`) and are back after three hours with two more. They stay for `STAYS` (72 h) and start from floor 26; the rope down the elevator shaft takes 30 minutes a floor. A flight to the ship takes `ONE_WAY` (1.5 h). Teams are filled from Rynn, Wells and the two privates (`Squad._musters`), so later ones can be smaller. After a team has left for good the ship has nobody for `NEXT_TEAM` hours. Floors pass while the player sleeps, too (`Sweep.skip`).
- **Seats.** `scripts/seat_list.gd` (`game.squad.seats`): `ALL` (8) with the soldiers' own. When the clean people on the roof fill the rest, the pilot flies them out and comes back (`Flight.shuttle`). Otherwise she waits until the team leaves. The player may get in after a clean test and end the game.
- **After a loss.** `scripts/last_man.gd` (`game.squad.last_man`) begins an evacuation as soon as half of those who landed are dead (`CALLED_OFF`, `count()`, called by `Squad.bury`). They have `HOURS` (24) to bring as many residents to the helicopter as they can, then they take off with whoever is clean and leave the rest. Another death does not make that longer. Wells goes on, floor after floor, without scouting, repairs or sleep unless he is close to dropping. Rynn on his own backs out: he only does doors on floors that were already secured (`knows`), looks after people and flies. `may()` says which objectives are left. After that only a flare or the radio brings somebody back. The two privates in `Squad.PRIVATES` wear Wells's uniform. Code about the team goes through `squad.men`, never through "the other one": there can be three. With nobody left a flare brings the pilot alone.
- **What they tell the building.** Three times in that day whoever is left speaks into the line of the intercoms (`calls_everybody`, once their generator feeds it), and shouts in every hall they come through during the search. Residents who hear it go home and stay in until the soldiers are back or `WAITS_ON` hours after they left (`army_told` in their memory, read by `Requests.is_told_inside`). Hunger is worse than that, and robbers do not care. Nobody learns of it in any other way.
- **What they say about it** is in `scripts/loss_talk.gd`, by who is left and who died: to each other (`LINES`, face to face through `SmallTalk`, by radio through `SquadRadio`, about twice as often as other talk), to residents (`WITH_PEOPLE`, a part of `ServiceTalk`) and to the player ("What happens now?" and others, `SoldierTalk.LOSS`). After they are back the "back" lines are about the one who is missing. Check: `dev/last_man`. `TEAM=conner` or `TEAM=james` before `dev/duels` measures fights of three.
- **Generators.** `Building.GENERATORS` says where the one of each floor is. While Conner scouts the next floors he looks into their machine rooms (`Sweep.visits_engine`) and remembers what he saw in `Sweep.engines`: "runs", "no plug" or "no way". They know nothing about a generator before that. Before they move, `Sweep.plan` sends him down to start it, alone, while the other one stays in the camp: that is `ENGINE_TAKES` (2) hours of work with quiet clanks and then three pulls at the cord. The hours stay in it (`Sweep.engine_work`, saved) when he has to stop, and while he only scouts he does not begin. `Objectives.spare` counts them for every floor that is left. Whoever is too tired after such a night (`Squad.TOO_TIRED`) sleeps by day until `RESTED`. Without a plug they ask Reyes for one (3 in `STOCK`, `Sweep.plugs_needed`), and she comes at once; after `WAITS_FOR_PLUG` hours they move without power. On this trip he does not look for a way round a steel shutter and forces it up by hand (`Squad.forces_shutters`), which is loud and stays that way.
- They give food away: a ration and a bottle to a resident who asks and has none, after the blood sample, and to whoever they send home (`Supplies.feeds`), and to the player twice a day, three times with a good name (`Soldier.give_food`). They stop once less than `KEEPS_DAYS` (3) days of their own are left (`can_spare`).
- **Out of something.** `Supplies.out_of()` is the first item of which nothing is left in the helicopter, in the boxes or in a pocket. Then all of them pack up and fly to the ship (`Squad.must_restock`, `_leaves_to_restock`, `Flight.fetch`), and are back with a full load after `FETCHES_FOR` (6 h). Their three days go on after that, on the floor where they were. Nobody gives blood any more (`takes_samples`), a sample in the box is finished first, whoever is clean flies along and everybody else is sent home until they are back. They stay if fewer than `LEAST` hours of their stay are left.

`dev/supply_runs` checks all of it (`runs`, `moves`, `kit`, `asks`, `engines`, `fetch`, `tours`), or saves pictures of the checkpoints with a folder.

## What people say

`game.say` is only for the survivor's own thoughts. Everything said aloud goes through `game.speech` (`scripts/speech.gd`), which works out from distance, corners, stairs and closed doors whether all of it, some words or nothing arrives, shows it, and keeps it for the app Heard on the phone (`scripts/heard_page.gd`). Check of the app: `dev/heard_app`, with everything that can stand in it.

- `say(line, person)`: somebody who stands somewhere. In the soldiers' files `_say(line, man)` and `_shout(line, man)`.
- `say_from(line, place, x, loud, how, called)`: a voice without a body. `Intercom.speak` and `DoorVoice.speak` use it.
- `say_as(line, body, alias)`: something that only looks like a person.
- `exchange([[person, line], ...])`: several people in turn. It breaks off when one of them has something else to do.

A voice behind a door or in an intercom never shows a name, because the Mimic talks there too. A real person and a false one have to look exactly the same; `dev/voices` checks that. What people of a map answer is in `scripts/folk_talk.gd`, what the soldiers tell each other in `scripts/small_talk.gd`.

L puts the talk box away, together with the boxes of what is said (`Conversation.is_away`), and brings it back. Nothing can be answered meanwhile, and Escape still says goodbye. Without a talk L opens the list of what was heard, a second L hides all of it but the handle (`Speech.is_off`), and a third one brings the boxes back.

How the soldiers talk is at the top of `scripts/soldier_talk.gd`: professionals who give an order, ask or state a fact in one to three short sentences. `called` has the rank in it ("HM1 James Rynn"), `surname()` is what others call them. At doors and intercoms they say `SoldierTalk.hails()` and the hour ("HM1 Rynn, Navy. Time is 0900."), and `scripts/false_knock_event.gd` copies exactly that with one mistake, so change both together. A line in `Squad` may be said by either of them, or by the pilot: no names of the speaker in it.

**Boxes and the whole list.** What was just said is always there in full. A line stays whole for 3 seconds plus 0.07 for each letter
(`READS`, `READS_LETTER`), and several at once are read one after the other. Only then it becomes one line that fades out at its end.
The boxes get wider with the window (196 to 250) and take at most 40% of its height; what has no space waits, and the small handle
below says how many ("2 more"). A click on a box or the handle, or L, opens everything heard lately in full (`scripts/said_list.gd`):
wheel, arrows or the bar scroll, and the cross, the same key, Esc or a click closes it. Words lost through distance or doors are three
faint square dots (`write_words`), so they never look like text without space.

Only who is near, in sight, at the door or on the radio gets a box. A voice from further off or out of another place (`is_far`) is one small line
below the boxes, without a name: an arrow, where it comes from, the words. The next words from the same direction take its place, and
there are at most two (`MOST_FAR`). The survivor's own words go after about 2 seconds, and a box that was read after 8 (`LINGERS`). All of it stays
in the list. Check: `dev/said`, from 640x360 to 2560x1440.

**How loud.** `scripts/voice.gd` gives every line one of the kinds of `Loudness`, from low to as loud as it gets: by the line ("!"
is a shout), by who says it (`Person.voice()`, 0 quiet to 1 loud), by their sanity (below half they begin to yell, quiet people
much less) and by `keeps_voice_down()`. `speech.say` does this alone and makes the noise of it for people and the mimic, so
a line never needs its own `alife.noise`. The small bars in the box show it. A voice at a door always shows as loud, whoever it
is, and one out of a radio shows none. Check: `dev/loud.tscn`.

**"Hey".** Choosing Talk makes the survivor say it first (`game.hail`, `scripts/hail.gd`), as a low noise of 0.3 that everybody
near hears, the mimic included. Whoever it was for finishes the step, stands, turns and answers; if they are a few steps off
the survivor walks up. What single people do with it are small functions in `Person`: `turns_away` (no time, one short
line), `is_past_calling` (they are talking to the survivor already), `stops_short`, `answers_in` and `answer`. While
somebody is held, `is_talking()` is true. `use(game)` called by code still opens the conversation at once. The mimic as a
neighbour has a `Neighbour` to talk to. Check: `dev/hey.tscn` (people, army, false).

**"Did you hear anything nearby?"** Everybody with a mind can be asked that, face to face, through a door and on the intercom
(`game.hearsay`, `scripts/hearsay.gd`, words in `scripts/hearsay_talk.gd`). The answer comes only from `mind.heard`, which
`Alife.noise` fills for whoever's ears picked the noise up: what it sounded like, where, and how long ago, forgotten after ten
hours. Whoever makes a new noise can name it with the last argument of `alife.noise` ("steps", "door", "knock"... see
`Hearsay.WORTH`). Only those who know the monster can tell its steps from others. Who dislikes the survivor does not tell, some
residents say the opposite, and converts say what suits them. `Findings.talk_of` puts the question into every list, so no tree
has to. Check: `dev/hearsay.tscn` (people, army, false).

**About where they stay** More answers in the talk with residents and converts (`game.requests`,
`scripts/requests.gd`, words in `scripts/requests_talk.gd`): which apartment they stay in, stay inside, come to my apartment,
and leave, politely or not. They decide by what they think of the survivor and how they are, and a no holds for a while.
The number of a door is only for friends (opinion 20), strangers get the floor. Who agrees to stay in does for eight hours
unless they starve. A guest is the deed `Guest` in `deeds_of_people.gd`: they walk to my door, knock, come in once let in, stay
for about an hour and go home. Leaving is `KeepOut`, as after a threat, and "Get lost" opens `Threat` itself. A convert that
is invited knows my door, and so does the Mimic. Check: `dev/requests.tscn`.

**What one can ask of people** (`game.favors`, `scripts/favors.gd`, all odds at the top, words in
`scripts/favors_talk.gd`). With anybody: say sorry, calm somebody down, promise food, say where the monster is or that it is
gone (true or not), and accuse them in front of others. With friends (opinion 20): keep watch, look for something, a night at
their place, who they were, and live with me. What somebody said yes to is in their `memory`, so it is saved, and they do it
themselves: `scripts/deeds_of_favor.gd` (`watch`, `look_for`) and `Favors.run`, which ends a watch with a shout, breaks promises
that are overdue, and lets somebody find out that I lied. Whoever lives with me has `Flats.HOME` as their home
(`Living.lives_with_player`): they share every drawer, never board my door up, never send me out, and sleep beside my bed.
Three at most. A convert is asked the same things and says yes to nearly all. Check: `dev/favors.tscn`.

**Coming along, and orders** (`game.alife.orders`, `scripts/orders.gd`, words in `scripts/orders_talk.gd`). A friend (opinion 20)
can be asked to come along (`Favors.come`); from then on Partners has them, as it has officers who follow a colleague. V opens `OrderScreen` (`scripts/order_screen.gd`), and "I have a job for you." in
the talk box does so for one of them. An order has parts (`OrderPlan`, `scripts/order_plan.gd`): what, on which floor, in which hall or room, for how many hours of the
game, and what comes after: back to me, to the base (for the detective) or my apartment, or stay there. The plan shows only halls the survivor was in or somebody scouted for them (`Orders.scouted`), and the doors along them, coloured like
the minimap. The sentence at the bottom is what is said aloud, so only who hears it obeys (`give_plan`). `Orders.sent` is what the survivor knows of those who are out: where they were
sent and until when, never where they are. Whoever does not come back is late, and stays on the list until the survivor stands before them, dead or alive.

What somebody is told is kept in `Partners.with[id].order`, and `Orders._job` picks the next step as a job for Living, with deeds that are there already or
their children in `scripts/deeds_of_orders.gd`. A search with a place goes through the rooms there and brings up to `CARRIES` things. A guard is "stay" with a place; a patrol walks the halls from end to end.
Somebody who scouts goes through the halls of any floor, known or not, and tells whether the lamps burn, how many bodies lie there, whom they saw and which halls are shut
(`OrdersTalk.scouted`); a convert whose face is shut is somebody like all others. Whoever clears bodies takes those in the halls to the landing, one after the other, and those in flats only if they know of them.
When the time is up they turn round. They also do so when they are hurt, bleeding or have seen that thing, and where no way leads they go as far as they get and look (`_goes_to_see`). A friend
refuses what is too far or too long for their courage (`_dares`); officers go wherever they are sent unless they are hurt. Then they wait up to `WAITS_FOR_ME` hours where they said they would, say how it went and hand over what
they found. Whoever has a post of their own (officers, and anybody whose entry says `obeys = "police"`) goes back to it.
For the power they go from the dark lamps back to the cause (`Orders._power`): the hall, its switch, the generator,
the cabinets on 26, and in the room where they were asked the switch. Only what they saw there themselves counts (`_looks`), and
after everything they put right they look at the lamps again. They search up to `ROOMS_FOR_PLUG` rooms for a plug, for the scrap to
make one, or for what repairs the switch, and otherwise say what is missing, or that nothing is wrong. Who starves, cannot stand
or has had enough of me goes home. While I sleep `Orders.at_once` does one step each time. For a new order: a line in `ALL`, `LIST`
and `SAYS`, its place in `OrderPlan`, and what it does in `_job`. Check: `dev/orders.tscn` (parts with p_ are those with a place), `dev/order_screen.tscn` for pictures.

**The talk box sorts by topic.** With more than `Dialogue.FEW` answers `Conversation` shows topics down the left (`Topic.ALL`:
Ask, Tell, Suggest, Favor, Orders, Trade, Demand, Goodbye) and beside them what belongs to the chosen one, on more pages if there are
more than eight. Click, wheel, Tab or the arrows go through the topics, 1 to 8 pick an answer. A new answer needs nothing: a
question lands under Ask and anything else under Tell. For another place give it `topic`, or put its words into `Topic.WORDS`.
The words alone decide, never what is behind them, or the box would give a convert away. The box opens at the topic of an answer
with `keeps`. A question with one
fixed answer gets `once = true` and is gone when that person has answered it, for good. `once` can also be what the answer goes by, a
String or a Callable (`DeathTalk.key`: who died and how they know; `Requests._trust`), and then the question is back when that is
another one, or `Dialogue.NOW` for the rest of this talk. A question whose answer changes by itself ("What are you doing?", "Have you
seen that thing anywhere?") stays, because its coming back would tell that they know something new. "Who are you?" is gone as soon as
the name of a resident is known. Check: `dev/questions`. To add answers to everybody's talk use `Topic.new(tree, name, back, answers)`, and `Topic.reply` for a deed that
decides what they say.

**Seeing the survivor again** (`game.welcomes`, `scripts/welcomes.gd`, words in `scripts/welcome_talk.gd`). Whoever sees the
survivor after six hours without says "Hey" with the name if they know it (`memory.knows_name`, or the soldiers' check), else
"You again". Three tones, by opinion, for residents, soldiers and officers, and converts say what residents say. The name is told
with "I'm ..." under Tell. Not in a fight, in hiding, robbing, or with a gun in front of them. Somebody who also wants to talk
(`Greetings`) begins with the same words. Check: `dev/welcomes.tscn`.

### Radios in the rooms, and calls

- A radio stands in most rooms (`scripts/room_radios.gd`: `WITHOUT` is the share that has none, `BEST` where it stands). Its picture and the field radio's come from `source_art/radio/sets.py`. One that is on warns of the Mimic, one that is off stays off (`scripts/radio.gd`).
- **What warns of the Mimic** (`scripts/interference.gd`, `game.sounds.interference`): static, somebody who searches the dial, and a broken voice with letters of the alphabet, now and then and one at a time (the voice at most once in `WORDS_REST` seconds). It comes out of a radio that the survivor carries and that is on, out of one in the room that is on, and out of an intercom that works while the Mimic is one way (`Building.ways`) from that room. Without those there are only its steps, until it is in the same place: there it is heard with bare ears, static first. The voice alone gets further (`words` in `sources`): a carried radio brings it from up to two floors away, a radio in the room or an intercom from two doors, bare ears from next door. Converts do none of this. Check: `dev/interference.tscn`; with `film` after `--` and `--write-movie` it shows some of it.
- **What it does to voices** (`Interference.over_the_air`): with the Mimic on the floor of the survivor, or near whoever speaks, words on a radio are lost or stutter, the static jumps, and more static cuts in. What the survivor says into a hand radio may get lost too (`RadioPanel.GETS_LOST`) and can be said again. New voices from a radio have to go through `over_the_air`. Its own faked calls are left clear. What others hear from each other over the air is not touched.
- A radio that is on is quiet. Its static (`Sounds.air`) is only there while somebody talks on it, or turns it on or its knob. New voices from a set go through `speech.say_from` with `How.RADIO` and a name, and get it by themselves. What comes out of one is a little noise for everybody, as loud as somebody who walks (`Game.radio_sounds`): the Mimic and converts hear it in the same place and through one door, so it is better off while hiding. Headphones keep it private. The hand radios of the police and soldier careers are on at the start.
- The intercom (`scripts/intercom.gd`) is for the soldiers and for calls from room to room. It works where its floor has electricity (`Building.has_line`), unless it is broken (`RoomCalls.BROKEN`; the one at home always is at first) or turned off. E opens the keys (`scripts/call_panel.gd`).
- `scripts/room_calls.gd` (`game.room_calls`) runs every call: `start(by, from, to)` for one, `call_round` for one room after the other. Residents call around about once a day, whoever is at home may pick up, and so may a convert or the Mimic, if that is who is in there. What is said is in `scripts/call_talk.gd`. A ring is a sound in the room that is called.
- `"calls"` is an ability of the Mimic (`scripts/its_calls.gd`). It learns it from hearing intercoms, at the latest on day 5, and then tries a few rooms every some hours. It knows nothing about who is where: a room that picks up is what it gets. Its rings come unevenly and the small light is red.
- Whoever picks up gets a visit (`scripts/its_visit.gd`): it breaks the door in, looks at everything one can hide under or behind, leaves out the closets and goes out through the vent. From the second call that the survivor answers on it opens the closets too.

**Whoever sees the Mimic tells the others** (`scripts/sightings.gd`, `game.sightings`).

- What counts is what somebody saw with their own eyes: the Mimic when it does not look human, somebody it kills, or a face that comes open. `Mind` calls `noted` for that. `remember_face(id, false)` is for faces they were only told about.
- Soldiers and officers say it at once over the radios they carry, to their own people wherever they are. Both hear each other once `police_radio.has_contact`. Whoever dies or is held before they could speak has told nobody.
- Residents go home and say it into the intercom (deed `warn`). Every room whose intercom works hears it, and so do the soldiers while they are on that line. Robbers keep it to themselves.
- Radios in rooms pick up what soldiers and officers say, if they are on or if a resident is at home and awake beside one. The survivor hears it only from a radio that is on, their own or that of the room, or over the intercom, and never with a name.
- Who hears it knows the place and the hour of the sighting and nothing newer. Residents further than `NEAR` floors away do not mind it. The same about one floor is no news for `AGAIN` hours, over the intercoms for `AGAIN_IN_ROOMS`.
- Check: `dev/sightings`.

**Hand radios of the police and of the soldiers** (`scripts/handsets.gd`, `game.handsets`; the words in `handset_talk.gd` and `handset_words.gd`).
- `police_radio` and `army_radio` are items, each on the frequency of its side (`TUNED_TO`) until somebody turns it (`Item.tuned`). Who is heard goes by the frequency (`Handsets.channel_on`), never by the kind of radio. The pocket radio (`receiver`) can be tuned as well, but only receives. Every officer and soldier has one, so it lies on them when they are dead, and the Police Officer and the Soldier start with one. It runs `LASTS` hours on its batteries and can be switched off in the bag. Headphones plugged in keep it silent for others.
- **Range**: up to `CLEAR` floors apart a line is clear. Further away the survivor gets less and less of it (`GETS`, `through`), and nobody else understands a word (`reaches`), the Mimic included. They don't know why, so they go on asking: officers for updates (`UPDATE`), soldiers twice, whoever reports the Mimic asks who heard it. What soldiers know of each other (`SoldierSenses.last_known`) and what they order from Reyes stops at the same distance. When Reyes is attacked they come up only once one of them is near enough to hear her call or to notice that she does not answer (`CraftGuard.is_in_reach`); until then she defends herself alone. The two-way radio on the desk of the police and the intercoms are not affected.
- The survivor hears what is said there only with a radio that is on, and what comes out is heard by people near by, not by the Mimic. Headsets of others are silent for them. Reports about the Mimic, what soldiers call to each other and the short checks among officers who are apart (`checks`, all true as far as they know) go over it. Both channels hear each other only while the desk radio of the police has the military. A voice never has a name.
- O or the button beside the minimap (`scripts/radio_button.gd`, only there while a carried radio is on) shows the radio (`scripts/radio_panel.gd`): turn each digit, jump to a frequency that is known (`stations`), or scan, which stops at the next voice near enough. It lists what was said there (`log`) and what can be said to everybody who hears it. All of them can be asked to report in, and whoever gave their name then can be asked alone. Answers go over the air like any other line (`reply`).
- What is said (`HandsetTalk`): they ask who it is first, and only have a voice to go by (`known`): one of them, a resident, somebody who found it, or a false name, which the police notice in `CAUGHT` of all cases and the soldiers always. Whoever is caught gets no answer for `DISTRUSTS` hours. Then one can ask where they are and whether they have seen it, say where one saw it (all of them learn that), and call for help: they come if they can get there and dare to.
- **The Mimic** (`scripts/its_radio.gd`, `mimic.calls.radio`) must find one, on a body or lying about right where it stands. With it, it hears that channel, and says what it heard, or lines of its own, while it walks on. About every second time it calls for help out of a room. It goes there and waits (`State.WAITS_IN`) only when somebody answers: the survivor, or an officer or soldier who believes it. It learns where the survivor is only if they say so on that channel. Nothing on the screen tells its voice from a real one, only its words come twice.
- **Who falls for it** (`scripts/fooled.gd`, `game.handsets.fooled`): everybody believes the first such call, and after each time that they went for nothing or worse only half as often (100, 50, 25, 12.5 percent). It counts for each person, as long as they live. The nearest who believes it and can go says so on the radio and goes into that room, an officer with those who are with him, a soldier out of the camp alone and on a search both. Only those who went know better. A last soldier with civilians stays with them. `dev/police_days` measures it: `ON=1 RADIOS=1`, with and without `DOUBTS=1`.
- Check: `dev/handsets`.

**Ringing.** Every ring goes through `Intercom.ring_out`: the sound, its line on the left, the noise for the mimic, and sleepers
nearby who wake up (`RoomCalls.wake_people`, `Soldier.wake`) and stay up for a quarter of an hour. The soldiers' call rings twice before they speak. While the
survivor sleeps, `RoomCalls.next_that_wakes` finds the first call that would ring there and the night ends with it; the soldiers do that once
in 8 hours. An intercom that is off wakes nobody. Check: `dev/rings`.

### Nobody knows what they did not notice

One exception, on purpose: for `ItsRevenge.KNOWS` seconds after a convert was killed the Mimic knows where the people around the body are.

Every decision asks the senses, never the real place of somebody (`senses.last_known`, `since`, `has`). The same goes for things:

- Bodies: the Mimic remembers where each one lay (`mimic.lies_at`), not where it is. It notices that one was moved in the same room, by the smell of fresh blood within a floor, or when it comes to the spot and finds nothing (`_mind_bodies`). Its converts share that. People go back to where they saw a body (`mind.bodies`).
- Homes: `Band.lived_in(path)` is what somebody believes about who lives where. Neighbours on one floor know each other, friends say where they live, everything else is found out by standing in the flat or by listening at its door before kicking it in. Two who picked the same flat: whoever was there first keeps it. Do not use `Alife.holder_of` to plan something.
- Searched flats: `mind.searched` (`Searched`) holds the flats somebody knows to be searched to the end, and nobody searches one of those or a drawer they have opened a second time. It is never shared in silence: when two meet, one names the flats ("I've been through 2304 and 2306"), and `Overhearing.places` reads the numbers out of the spoken line for everybody who can make it out. The same line said to the survivor counts too. Officers tell each other over the radio. Plan a search with `Band._unsearched_around`; `_flats_around` is for everything else, such as a new home.
- Deaths: only who saw or heard it knows (`Alife._notices_death`), and a group only blames somebody when one of its own saw who did it. A soldier in another place who gets no answer over the radio says so (`Squad._calls_in_vain`).
- Shots: soldiers hit by nobody they saw blame nobody at once. After `ASKS_IN` seconds they go to where it happened (`Squad._mind_shot`).
- Nobody is moved to where they are needed, and nobody is faster where the player does not look. The Mimic is faster towards people who shoot at it (`FASTER_AT_MEN`), seen or not. The night raid on the pilot (`night_raid_event.gd`) starts from the landing, which the whole building heard, and the way up takes as long as it takes. A convert without a way to its own floor takes another one that it gets to on foot (`Converts.takes_other_floor`).

What is meant to be so: the Mimic and its converts share what they notice, gunshots and the helicopter are heard everywhere, fresh blood is smelled one floor away, and while the player sleeps whole hours are worked out at once.

### Machines that hum

Whatever runs and hums (`Generator.Hum`, `Appliance._sound`) calls `mimic.hums(place, x, loud)` before each hum. The Mimic goes and looks once. From then on that hum is nothing to it, until the machine was silent for `HUM_IS_NEWS` hours. Anything louder at the same spot it hears as ever. Without this it stood beside the generator for days, because every hum roused it again. Check: `dev/engines.tscn`.

### How the Mimic hunts people in their rooms

- `scripts/its_hunt.gd` (`mimic.hunt`) keeps the list of rooms in which it takes somebody to be: who it saw go in there, what it heard or smelled, light under a door, a door that held. Half of that is forgotten after `FADES` hours. It never asks who lives where; rooms near its nest that it knows nothing about have a small value of their own, and it smells from the next floor when many people live there.
- It goes out hunting while it is short of bodies (`is_short`): one to eat, which is two meals (`Hunger.MEALS_IN_BODY`). Converts come from what is left over. After a resident was killed, by it or by one of its converts, all of them let unarmed residents be for `ItsHunt.EVERY` hours, the converts only for `EVERY_OF_THEIRS` (`spares`), unless it is hungry with nothing to eat. Whom it bumps into it goes for at any time, however low or still they are (`Alife._mind_touch`, `bumps_into`). That is the knob for how long a building lasts. Armed people who drove it off it does not look for again within `RESPECTS` hours, and when they shoot at it in that time it runs for the next grille. It keeps off the floor where that was (`keeps_off`). Flashbangs do less each time and nothing after `Mimic.USED_TO_BANGS`; violet light it never gets used to. The player is never spared. It fetches a body from below only when it found nobody for `LAST_RESORT` hours, or where nobody lives.
- It gets in by the grille (state `SLIPS`): it crawls there, scrapes at it, which people hear, and tears it off. Angry, or where there is no grille, it takes the door. Then it looks through the room as on a visit (`scripts/its_visit.gd`).
- People: `Alife._mind_it` (whom it goes for), `_mind_touch` (whoever it touches without armor it has), and `FROM_RUNNER` in `scripts/mimic.gd` (it leaps after unarmed people who run). It takes people in their beds as well.
- How passive it is depends on its converts and its stores (`ItsHunt.eagerness`). With a converted person alive (`is_passive`) it holds back: it still goes about, investigates and uses them, but it hunts only when it is hungry with nothing to eat. With neither a convert nor a body (`is_desperate`) it never has enough: it does not wait `EVERY` hours, hunts by day too, breaks doors, goes one floor farther, and comes back sooner to where it was driven off (`RESPECTS_DESPERATE`) and to rooms it has searched (`LEAVES_ALONE_DESPERATE`). In between it is as it always was. None of that changes how strong it is. Checks that want it sated must leave it a body.
- It sees residents, officers and soldiers farther through a grille than elsewhere (`SEES_THROUGH_GRILLE` in `scripts/mimic.gd`), also those who keep still. The survivor it sees no better than before.
- Guns and light buy minutes, not a safe day. Driven off, it lies in its nest and heals `HEALS_IN_NEST` percent of its health a game minute, `HEALS_FED` when it is fed or eats there (`scripts/mimic.gd`), so it is whole after 10 to 20 minutes of the game; a noise wakes it once half of its wounds are gone (`UP_WITH`). It is out on a new hunt as soon as it is whole, for up to `OUT_FOR` hours, also at a time when it would sleep (`was_driven_off`, `comes_back`). It goes back first to where it last knew somebody, by its own senses: into the room if that is a flat, except the survivor's home.
- Welded grilles (`scripts/its_welds.gd`) stop it until it has seen somebody through one and has slept half an hour since. It goes there to look when it suspects somebody behind one. From then on it breaks them: `TAKES` 60 seconds of blows that are heard on several floors (`Alife.noise` with "weld", `Squad.hears_weld`), and then the grille is off. That goes for what the player has welded as well.
- A closet fools it once: if it searched a room in vain and then finds the survivor in there, it opens closets from then on.
- A new game has no bodies in the hall of floor 25 and in 2408 any more. What they carried lies there in the blood (`Extras.TAKEN`). Older saved games keep them, and checks that need them set `Extras.for_checks`.
- Check: `dev/hiders.tscn`, one part at a time.

### How the Mimic finds out where people sleep

`scripts/its_sleepers.gd` (`mimic.hunt.sleepers`) is what it has worked out about beds, room by room. It never asks who lives where.

- Signs: somebody asleep, a bed that smells of somebody, somebody there at night or by day, a door that was held, light under it, tracks that end there (`add_sign(where, kind, who, at)`). Each kind has its own weight and is half forgotten after its own hours. Where the sign has a name, it counts for that person, so somebody seen in two flats is more likely in the one with the better signs (`bed_of`).
- It goes from room to room on a floor and crosses off what it has searched in vain for a day and a half (`is_ruled_out`). When somebody is about on a floor and only one flat is left, it is sure of that one (`left_on`).
- Stairs, halls, ducts and its own nest never count. A trail that ends on the stairs only tells it which floor to search.
- Beds keep the smell of whoever slept there (`traces.sleeps`, `traces.beds`). To mislead it: sleep somewhere else, take the sheets off the bed, which airs it, keep the light off, or leave signs in another flat.
- Converts look in the same rooms (`ConvertHunt.room_to_try`). The debug page "Where it thinks people sleep" (`scripts/watch_pages.gd`) says which rooms it has in mind and why.
- Flats with an upper storey: a visit goes on until both storeys are searched (`FOR_EACH` in `scripts/its_visit.gd`), also when it came in upstairs.
- Check: `dev/sleepers.tscn`, one part at a time.

### The Mimic never gets stuck

`scripts/its_progress.gd` (`mimic.progress`) looks at where it gets to while it is in a state that should lead somewhere (`GOES_ON`). After `STANDS` seconds in one spot, or `LOOP` places in a row that are only two, it drops what it was after, leaves that be for a while and goes to another hall. A new state in which it moves belongs in `GOES_ON`, one in which it stands for a reason does not. `mimic.progress.times` and `last` say how often and out of what. That is a way out, not an excuse: when it is needed often, something is wrong. A room it could not get into for a body is left alone for `SHUT_OUT` hours (`finds_shut`, `is_shut_out`), so whatever sends it to a body has to ask that first. A trail that it had to be got out of rests for `LETS_TRAIL_BE`. While it fetches its dead (`_takes_home`) it takes up no trail. Check: `dev/unstuck.tscn`.

### The Mimic avenges its converts

`scripts/its_revenge.gd` (`mimic.revenge`). When anybody kills a convert, turned soldiers included (`feels`), it screams through the building, drops what it does and comes for everybody within `AROUND` pixels on foot of the body, the player as well. For `KNOWS` seconds it knows where they are, after that it has last known places, trails and its senses. While that lasts (`LASTS`) it is as fast as in its fury, spares nobody of them, does not shy away from light, goes round locked doors if there is a way, and does not stop to put out lights. Light slows and hurts it as always and violet light turns it back. It only screams, and does not come, while it is hurt or flees, when the body lies outdoors by day, and for `RESTS` hours after it was driven off from its last revenge. If it was hurt it goes to look once it has healed. Check: `dev/avenges.tscn`.

### The Mimic looks into noises and leaves

`scripts/its_curiosity.gd` (`mimic.nosy`). A noise of the survivor alone never makes it hunt: it stands and listens, goes there, walks about for `LOOKS` seconds, and leaves them alone for up to `LEAVES_ALONE` seconds. Whom it touches or finds within `FINDS_WITHIN` pixels, or in plain sight while it looks around, it attacks as ever, and so it does by noise in its rage or when it is after them already. From behind a locked door a noise brings it to that door, and only another loud one while it stands there makes it break in. A shot within `SHOT_FLOORS` floors it runs to at once, out of sleep and away from any work, unless it is hurt, scared or fighting. Other noises take it from its work only when enough of them gets through (`AT_WORK`).

What it was at goes on afterwards from where it stopped: a body it turns (`Turning.done`), one it drags home, a meal in its nest, a welded grille, a generator or the main cabinets, doors and boards. Check: `dev/curiosity.tscn` with `--fixed-fps 30`, one part at a time.

### Plates save the survivor from one grab

Whoever plays and wears something with plates (`Item.has_plates`: police vest, body armor, uniforms) gets out of one grab by the Mimic or a convert without doing anything. It pulls at the plates for `Mimic.PLATES_HOLD` seconds, then they break (`Main.vest_holds`), and it needs a moment before it comes again: `Mimic.SMARTS`, `Convert.DAZED`. From then on the item `is_broken` ("police_vest:broken"): it stops neither blows nor bullets to the body, is called broken and is drawn with rips (`Wardrobe.tear`, sheets that end in `TORN`), and the next grab works as if there was no vest. Only another vest saves again. Everybody else keeps the older rule: in plates they can't be lifted. Checks: `dev/grab.tscn -- /tmp armour`, `dev/convert_kills.tscn -- vest`.

### The parasites, their cocoons and their webs

`scripts/parasites.gd` (`game.parasites`) keeps count of the small leaping creatures, `parasite.gd` is one of them, `parasite_body.gd` its
body: a chain of points that is solved each frame, so that it bends, hangs from heads and falls like a ragdoll. It is drawn into a small
SubViewport first, and the glitch of the Mimic (`shaders/mimic.gdshader`) goes over that.

- **Hunting.** It knows only what its own `Senses` tell it. It leaps from 48 to 158 pixels away after half a second of rattling. Doors, bars and grilles are no obstacle:
  `Parasites.route` ignores locks, and it breaks nothing. Violet light keeps it out, and so does floor 20 on days 1 and 2 (`POLICE_FROM`).
- **On somebody's head** (`head_struggle.gd`). They fight it for 15 seconds, fall as a Ragdoll and lie there unconscious with it for a game
  hour, then it wraps them up. It is a KillFigure in shapes of Ragdoll: `TIMES` and `MASKED` are the timetables of poses, `_arms` puts
  both hands on it. A knife through it kills both. Any other hurt to one of the two calls `Parasites.crushes`: the head is gone (`headless` in
  Tumble, one more number in the name of the picture), and such a body never turns. On a mask, also that of a uniform (`mask_of`), it finds no
  hold: the mask breaks, they fall and get up unharmed. The survivor presses E and Q in turns during the 15 seconds
  (`Parasites.wriggle`, shown by `grip_bar.gd`), a knife in the hand helps. Whoever is too slow loses that hour. NPCs do not fire at one that sits on a head.
- **Shots.** `Bullets.fire_at` asks `Parasite.is_shot_at` once for each pull of the trigger: half of what others fire misses. The survivor's
  own bullets go by aim. Two shots kill it, it flinches at each. Each death brings two back 12 hours later, never more than four.
- **From the start.** `begin` puts the first one into the home of the Mimic in the first minute of a new game. While watching people (`Spectator`) they come last in the list, as "Parasite 1" and so on, with pages of their own in `watch_pages.gd`.
- **Whoever is with them** (`head_help.gd`) can pull at it, which only makes them bleed more (`HeadStruggle.tears`), or stab it, which kills both. NPCs who
  see it and are brave enough do that by themselves (`Parasites.works`, asked by Band): first they pull, and some with a knife then end it. The survivor
  can choose. The one who kneels there is a KillFigure as well, with the hands put on the thing by `KillFigure.reach`.
- **Cocoons** (`cocoon.gd`, painted by `source_art/cocoon.py`). Everybody who had one on the head for an hour ends up in one, with nobody to be seen in there. It
  opens after 6 to 12 hours, and a convert as strong and tough as they get comes out (`Convert.is_hatched`). While there are as many converts as there may be it waits.
  Each day the parasites rest less between two victims (`rests_for`), so there are more and more. The survivor comes to in there and has `LASTS` seconds to tear free
  with E and Q. The Mimic and the converts leave those alone whom one of these has (`Parasites.has`), and nobody sees who is in a cocoon.
- **Shooting a cocoon.** It is a pendulum with a soft hull: `be_shot` pushes it according to where it is hit, turns and dents it, and it sinks when it is badly hurt. One shell or
  `BEARS` pistol bullets blow it up (`blows_up`), then `cocoon_burst.gd` throws the pieces about. Cutting it open does the same without the bang. Nobody outlives that.
- **Who guards them, and who learns** (`cocoon_watch.gd`). One idle convert walks up and down near each (`ConvertHunt.guards`). When one is hurt the nearest three and the Mimic
  come, awake or asleep. People with a gun shoot at cocoons they see, until they see the Mimic or an open face within `AFTER` hours of that: the lesson "cocoons" of Mind,
  which gets around by talk and boards like all others.
- **Never the daughters.** `is_prey` leaves out every Runaway.
- **Webs** (`webs.gd`, `dark_web.gd`, painted by `web_art.gd`): at most three across the ways of a floor. People need more than twice as long
  through one, and shake it, which the parasites on that floor feel. `DarkWeb.LOOK` picks one of four looks (torn veils). Another thread paints them, `take_picture` hangs them up.

Numbers are in the cast editor under the Father, "The small ones". The console page Converts makes them. Checks: `dev/parasites`, films with `-- film leap`, `-- film struggle`, `-- film struggle mask`, `crush` or `stab`, `-- film pull` (or `pull stands`), `me_pull`, `blow` (or `blow guard`), `me`, `down`.

**Sounds of the parasite.** They are silent for whoever plays until they get sounds of their own: put a file into `audio/` under one of these names, as `name.wav`, or `name_0.wav`, `name_1.wav` and so on for several that take turns. Nothing else has to change. Where and when they sound, the line on screen and what others in the building hear work already.

| Name | When |
| --- | --- |
| `parasite_legs` | every few steps while it runs, short |
| `parasite_click` | while it looks for somebody or circles them |
| `parasite_slips` | it slips under a door or into a vent |
| `parasite_winds` | just before it leaps |
| `parasite_leaps` | it leaps |
| `parasite_lands` | it lands on the floor |
| `parasite_holds` | it is on somebody's face, again and again |
| `parasite_twitch` | whoever has it on the head twitches |
| `parasite_hurt` | it is shot or dies |
| `parasite_static` | static every few seconds near it |
| `cocoon_wraps`, `cocoon_rises` | it wraps somebody up, and pulls them to the ceiling |
| `cocoon_twitches`, `cocoon_shakes`, `cocoon_bursts` | the cocoon hangs there, is about to hatch, and tears open or blows up |
| `cocoon_is_hit` | a bullet hits it |

### Lights of whoever is grabbed

`scripts/fallen_light.gd`. A light on the shoulder goes with the body as long as a grab or a kill draws it (`Grab.light_at`, `ConvertKill.light_at`). What is in a hand, a flashlight or a gun with a light, falls down, rolls and shines along the floor, for the survivor (`mine`) and for everybody else (`slips`). Whoever gets free has it back. Beside a dead person it burns on until somebody takes it, for `BURNS` seconds at the most. Check: `dev/fallen_lights.tscn`.

### Nothing kills the Mimic

There is no way for it to die. Wounds only send it home, where `HEALS_IN_NEST` percent of its health come back each minute of the clock, and `HEALS_FED` while it is fed or eats there (`heals_now`). Elsewhere it heals far slower. Healing costs food (`Hunger.HEALING_COSTS`), and the less health it has the faster it gets hungry, so after a beating it has to eat. Asleep or healing, noise on its own floor adds up until it wakes (`_stirs`); hurt it gets up once half of its wounds are gone, and goes after whoever it was. The player's bullets scare it off sooner: after `SHOTS_ENOUGH` points within about a minute it runs for `SHOT_AWAY` seconds, in its rage after `SHOTS_ENOUGH_IN_RAGE` for `SHOT_AWAY_IN_RAGE`. A pistol bullet is one point, others say so in `Bullets.GUNS` (`scares`). While it is scared (`is_scared`) it neither listens to the player nor touches them.

### The hive: who knows where the Mimic sleeps

- What it knows itself: `mimic.nest`, `mimic.lives_on`, and `mimic.dens` with all old ones, which stay behind cold. Shot at in its nest and beaten within `HIVE_FIGHT` hours, by whomever, it gives the place up (`Mimic.leaves_hive`): at once to a room one floor up or down, the one where it knows of fewer guns. When neither floor has a room for it, it takes another one on the same floor. Beaten anywhere else it goes home as always.
- People: every mind has a `HiveNews` (`scripts/hive_news.gd`, `mind.hive`), empty at first. They find the hive by standing in front of it (`Alife.signs_in`, kind `hive`), by seeing it sleep, or by following the trail of a dragged body to the door where it ends (`follows`; a vent or the stairs just as near tell them nothing). Where they were wrong they drop it once they look at the spot (`misses`). They tell others face to face (`FolkTalk`, `Mind.talk_with`), on the message board, over the radio and the intercom (`Sightings`, kind `hive`), and the survivor (`Findings.hive`, key `hive:<place>`). When it moves nobody is told: they believe the old place until somebody sees it cold, hears something newer, or `KEEPS` hours are over. Never ask `mimic.nest` for what somebody plans.
- Most residents keep off its floor (`HiveNews.shuns`, asked by `KeepOut.bars` and `avoids`). Whoever has more nerve than `DARES`, about one in ten, goes all the same, and so do the starving. Whoever lives there looks for another flat. A deed with `dares = true` may pass through, as the way out of the building does.
- Soldiers: `HiveRaid` (`scripts/hive_raid.gd`, `squad.raid`), offered by `Objectives` as "hive". Only when one of them knows of it on the floor of their outpost, by day, both together and with nobody to protect. When it is out they wait beside the warm nest for `WAITS` hours, and try again after `AGAIN`.
- Check: `dev/hive_people`, `dev/objectives raid`.

### Radios of the soldiers

Reyes has three ways to work with her hands, all of them the state `Does.WORKS`; `Pilot.work_clip()` picks the pictures by where she is: `load` (boxes at the height of a table: the helicopter's door, the checkpoint's table, wood into the fire), `fix` (a wrench above her head: the tail) and `work` (a wrench on one knee: everything else, like a wheel or a generator). By day, while nothing is near, every third turn of her beat goes to the helicopter (`TENDS_EVERY`). `source_art/work/work_sheets.py` puts the pictures into her sheet (run it after `source_art/crawl/crawl_sheets.py`), `dev/pilot_works` checks and films it.

`scripts/squad_radio.gd` is how Rynn, Wells and Reyes reach each other. Name who is meant, `_shout(line, man, "james")` or `"all"`: whoever of them is out of earshot gets it over the air. The speaker lifts the radio, the other one puts a hand on the ear if he is near enough to get it. The survivor needs a radio for it. While nothing happens and they are apart they check on each other (`LINES`). It is only a pose on top of what somebody does (`Soldier.use_radio`), so it holds nothing up and is gone at once in a fight. `source_art/radio/radio_sheets.py` puts the pictures at the end of the sheets (run `source_art/crawl/crawl_sheets.py` after it, which adds the crawling behind them), `dev/radio` checks all of it.

## Furniture on the stairs, and floor 20

Two heaps of furniture lie on the stairs (`scripts/stair_heap.gd`). Between `stairs_21` and `stairs_20` it is a whole storey of it, `Building.POST_TAKES` (10) hours of work for one person. Between `stairs_23` and `stairs_22` lies a small one, `BARRICADE_TAKES` (8) hours. Whoever works on them calls `building.clear_post(hours)` or `building.clear_barricade(hours)`, and the hours of everybody add up. The survivor does it two hours at a time from either side, an axe counts double. Residents of the floors nearby take the small one apart (`DeedsOfHome.ClearWay`), the police both (`DeedsOfPolice.ClearPost`, `DeedsOfRadio.ClearWay`). Once one is clear, `post_shut` or `barricade_shut` is false for good.

How they work there is in `scripts/work_arms.gd`: `WORKS` is the timetable of each motion (how they stand, how far the back leans, where both hands are, by the second) and `STANCES` has the legs. The body is one picture that leans over feet that stay put, so vests and pouches keep every pixel; the crowbar and the strap are drawn by code. A deed names a motion as the `pose` of whoever works (`"pries"`, `"strikes"`, `"hauls"`, `"digs"`, `"breathes"`), for all clothes and builds, and `WorkArms.hits` says when it is heard. Officers also use it for pounding on doors and to walk and run without a gun in their hands (`Officer.swings_arms`). Check: `dev/works`; with a folder it makes pictures, with `FILM=<seconds>` a film.

The fire escape goes from 26 to 23 and from 22 to 21. Its flights between 23 and 22 and below 21 are gone.

The stairs are the only way to floor 20, also once the heap is gone. No sheets or ropes lead down to it, there are spikes round the building, and neither the elevator nor the soldiers' rope ever goes there (`Building.has_no_shaft`); soldiers take the stairs (`Escort.WAY`). `building.is_cut_off` says whether the heap still lies there, so whether anybody can reach the floor at all.

What one sees of that is `scripts/broken_lift.gd`, which `lift.gd` puts in front of any elevator with `Building.has_no_shaft`: bent doors, police tape, a sign, a dead display, swinging cables and a burst of sparks every 2.5 to 7 seconds. The pictures come from `source_art/broken_lift.py`, the sound from `source_art/sparks_sound.py`. In the cabin the button for 20 is taped over, and both maps mark the elevator of 20 in red. `dev/broken_lift` checks it.

**The Mimic in the shaft.** `scripts/its_shaft.gd` (`mimic.hunt.shaft`) lets it climb between 21 and 20 through that shaft, and nobody else: `Building.shaft_is_way` is only true while `Mimic._route` looks for a way. It thinks of it from day 4 on, once it has taken somebody to be on 20 for 12 hours, goes down at most once in three days, and back up whenever it likes. Not while the soldiers' rope hangs in there or the cabin stands on 21. It scrapes in the shaft for 14 seconds first; officers in earshot get ready as for a grille. `broken_lift.gd` shows how it comes out (nine seconds: head down, a drop, both hands on the doors, two heaves), and leaves the doors open and the tape torn. On 21 `lift.gd` opens its doors onto the dark for it. `shaft_body.gd` is what one sees of it behind the doors. `dev/shaft` checks it, and films it with `-- folder film` (or `film up`) and `--fixed-fps 15`.

Every vent on floor 20 is welded shut: its rows in `Building.VENTS` are "blocked", also those of halls and stairs, and there is no hole in the ceiling of `hall_20_west` any more. A new room there needs a "blocked" row and a place in `Building.WELDED_BY_POLICE`, or its door turns into steel (`is_fortified`). The Father fits through the bars into the tin of the floor (`duct_riser.gd`, `narrow`), but not out of it. When a grille is torn off, `vents_open` has the room, and that wins over "blocked"; welding it again erases that. The stairs and the fire escape come from `source_art/floors_20_22/floors_20_22.py`; edit that, not the scenes. Check: `dev/seal20`, which needs a window for the keys.

New games begin behind `Flats.starts_at`, the door 2503 (the hacker: 2301, see Careers). It can also be `Flats.HOME_DOOR`, 2103 on floor 21, which is switched off (check: `dev/start21`).

## The way to the roof

Floor 27 is a construction site: `site_west` and `site_north`, generated by `source_art/construction/site.py` (edit that, not the scenes). One gets there with the grappling hook at the grille of `stairs_26`, or by the last ladder of the fire escape. A plywood partition (`hoarding.gd`: crowbar or kicks) and a gap in the slab (`floor_gap.gd`: crouched over the beam, or two slats laid across) are in the way. Its generator lights the site only. Behind it is `roof_access` with the door to the roof.

That door (`roof_door.gd`, `kept_by = "card"`) wants the item `roof_card`, which the police carry, or the Hacker's `card_breaker`. A crowbar does nothing. `building.roof_open` is saved and holds for everybody and for good; whoever else gets it open calls `RoofDoor.open_up()` or sets that. Maps of one's own can still have the door with straps and a crowbar.

`Building.floor_of()` counts the site as floor 26, because nobody lives there and it has no mains. For words use `Building.called_floor()`, which says 27. `dev/roofway` plays the whole way.

## What sounds show

Every sound but words shows as a small line at the left edge: an arrow, what it was, from where, how long ago
(`scripts/heard_sounds.gd`, `game.heard`). A mark sits over the spot it came from, or at the edge of the picture on that side.
Nobody has to ask for it: `game.sounds` does it for all it plays, and it shows exactly what gets through to the survivor.

- A new file in `audio/` needs a line in `HeardSounds.KINDS`: what it is called, and its sort, which sets color, how long it stays and what
  is dropped first. Without one it is not shown; `dev/sound_lines` names the missing ones.
- `sounds.play` is for the survivor's own hands and feet and gives no line within arm's reach. Everybody else uses `play_from`,
  `play_shot` or `play_across`. A flashbang has `play_flashbang`: `flashbang.wav` on the same floor, quieter with the way there,
  and `flashbang_far.wav` from one to five floors away, quieter with each. Both come from `source_art/flashbang/make.py`.
- The same sound from about the same spot goes on in its line. Steps of somebody in plain sight have none.
- Doors: `door_opens.wav` when an ordinary door opens. `building.door_sound(from, to)` picks it for whoever goes from place to
  place, `SideDoor.opening_sound()` for doors between rooms. Closing, metal, stair doors and closets have `door.wav`.
  `door_bang_0` to `_2` are the Mimic's blows against wood, one for each (`Mimic._sound_blow`). `source_art/doors_sound/cut.py` makes these.
- Very loud sounds from other floors tell how many floors away, the further the vaguer (`guess`). Perception 4 makes it narrower.
- A line names the sound, never who made it: the mimic's steps are "Footsteps" too.
- Shots, screams and knocks also go into the app Heard.

Check: `dev/sound_lines.tscn`, after `--` a folder for pictures.

### Screams of the Mimic and of converts

`source_art/screams/cut.py` cuts them from one recording. The Mimic has `screech` (it has seen somebody, its rage, the first and the last wound), `mimic_hunts` (it goes for somebody) and `mimic_hurt` (every other wound). Converts have `convert_screams` and `convert_hurt`; residents keep `scream`. From two to five floors away all of them are `far_scream`, louder than a shot from there and not dulled, with the line "A distant scream", so nobody can tell from there which it was (`Sounds.SCREAMS`). On the next floor it is still their own, only dull. The Mimic never screams over itself (`Sounds.THROAT_RESTS`). How far people hear all this has not changed. Check: `dev/screams`.

### When somebody is hit

A bullet that goes into somebody is heard where that happens (`Bullets._land`), a blade and the claws of a convert's kill as well. `scripts/impacts.gd` (`game.sounds.impacts`) gives these sounds the echo of the place: short in a flat, long in a hall, longest on the stairs, tinny in a vent, none outside (`ECHOES`). The further away, the quieter, duller and more echo; through a wall only the dull part is left. They come from exactly their side. Nobody calls it: `sounds.play_from` hands over whatever is in `Impacts.KINDS`.

| Sound | When |
| --- | --- |
| `flesh_hit` | a bullet in a resident, a convert or the survivor |
| `flesh_breaks` | the bullet that brings them down, a load of shot, the worst moment of a kill |
| `it_is_hit` | a bullet in the Mimic |
| `vest_hit` | a bullet stopped by a vest: soldiers, police, whoever wears one |
| `blade_in` | a knife |

`source_art/gore_sound/cut.py` makes them, with where they come from in `TERMS.txt`. Those of bullets begin 45 milliseconds late, or the shot would drown them. People and the Mimic hear none of this, only the shot, as before. Check: `dev/impacts.tscn`; `-- film near` and the other `FILMS` with `--write-movie` to listen to it.

## Breaching front doors with a shotgun

Every front door of a flat can be shot open: `DoorBreach` (`scripts/door_breach.gd`) holds the shells it takes (`SHELLS`: 2 for wood, 4 for metal), where to stand and what the door looks like after it. Such a door never locks again until somebody puts in a new lock (`Building.shot_out`, saved). The motion is `BreachLook`, drawn by code for all clothes: raise, one shot per second at the lock, a kick. No sound of its own, only recordings that were there.

- **The survivor** (`scripts/my_breach.gd`): R at a locked door with the shotgun in hand, or the line in the right-click list. Walking off before the kick stops it.
- **Whoever comes along**: "Breach that door" under Orders. From code `alife.orders.take(one, "breach")`; `DeedsOfBreach.trouble(one, room)` says why not.
- **The police** knock, wait, call out and only then breach (`Knock` in `scripts/deeds_of_police.gd`, `CheckDoors` in `scripts/deeds_of_rounds.gd`, limits in `scripts/deeds_of_breach.gd`): not on the first day, once in `AGAIN` hours, with `KEEPS` shells left over, and never again once one of them knows that noise brings the Mimic (`knows_better`).
- Check: `dev/breach`, film: `dev/breach_film`.

## On guard

Whoever stands guard or walks a round keeps their small habits (`scripts/at_post.gd`): arms crossed by turns, a word to themselves, a chat with whoever comes by, a meal when they need one. Officers keep their gun in their hands. A new kind of guard duty needs its deed in `AtPost.POSTS`. Two who are sent to guard one spot stand `APART`, and two on one patrol walk to different ends. Check: `dev/orders p_habits`.

## Knocking and doors of metal

Everybody who knocks calls `DoorVoice.knock(game, room, loud, times, panicked)`: residents, soldiers, converts and the mimic. It picks the recording by what the door is made of, plays it at the door, on the hall side, and gives back how long it lasts. There is no text for it: the line and the mark come from "What sounds show", and they never tell who it is. One call is one round, so never call it once per knock.

The survivor hears a knock only at the door of the flat they are in, upstairs in it too, whoever lives there, and in a hall only those in that same hall (`DoorVoice.is_heard`). Everywhere else there is neither a sound nor a line. People and the Mimic hear knocks by `Alife.noise`, `Mimic.hear` and `hear_people`, as far as they always did. Doors that are kicked or broken in are no knocks.

| | calm | panicked |
|---|---|---|
| wood | `knock_wood` | `knock_fast` |
| metal | `knock_metal` | `knock_fast_metal` |

`BEGINS` in `scripts/door_voice.gd` has the second at which each knock begins, so that three knocks are the last three of the recording. The recordings are in `source_art/knocks`, with where they come from in `TERMS.txt`; `cut.py` makes the files in `audio/` and prints the seconds. It also makes `knock_fast_metal`, the metal knocks in the panicked rhythm, and `bang_metal`, the mimic's blow.

**Doors of metal** are listed in `Building.METAL`: most of the flats with the best things and the machine rooms. Ask `Building.is_metal(room)`. No kick or lockpick gets them open: only the card, a keycard breaker (the hacker and the criminal begin with one), one use of a toolbox or field kit, or four shells of a shotgun (`DoorBreach.SHELLS`). The Mimic needs `METAL_HOLDS` times as long. Behind each of the flats `Loot.BEHIND_METAL` of the best things (`Loot.BEST`) are hidden, `RICH` on `RICH_FLOORS`.

To make another one: add it to `METAL`, put its card somewhere in `Extras.CARDS`, and see to it that there is one more way in (a vent, a balcony, a thin wall). A vent that somebody welded shut counts: a crowbar gets the bars off, from both sides and loudly (`scripts/vent_pry_work.gd`). What the survivor welded stays. In maps of one's own a door has the switch "Made of metal". `source_art/metal_door/make.py` draws the three pictures.

Check: `dev/metal.tscn`, after `--` a folder for pictures or `-`, and one part: `ways doors pry loot holds knocks`.

## The city and its days

Every window and the balcony show the same city, so an event is written once. `scripts/city_story.gd` holds a list called `CHANGES`. Each row has a day, an hour and only what is different from then on: how many windows are lit, traffic jams, haze, a dark district, which buildings burn, have burnt out or have fallen, crows, sheets at windows, campfires and the fighting. Helicopters are not in it: they follow `FLYING` and `Evacuation`. `takes` spreads a change over some game hours. `BLASTS` lists explosions.

After the last row the buildings stay as they are, so later days are added by adding rows. Rain (`RAINY`), fog (`FOGGY`), search flights (`Evacuation.DAYS`) and one landing across the city (`Evacuation.ELSEWHERE`) still follow.

`city_x` on a place's top node decides which part of the city it looks at. `outdoors` turns off window glass and indoor dust.

## Darkness

The top node of each place has `gloom`: the light left far away from any window. 0 is pitch black. `power` decides whether its lamps work.

Lights only show in the running game, not in the editor.

### Battery lights to set up

`scripts/set_lights.gd` (`game.set_lights`) holds puck light, LED strips, lantern, work light and warning lamp: `ALL` says how long each lasts, how far one sees by it, what it does to the Mimic, and where it holds. One that stands is a row in `Hauling.stands`, so it is saved with everything else that was put down; `SetLight` is what one sees and uses of it, `SetLamp` its light. `Place it` in the bag leads there through `Gadgets.set_up`.

- `Brightness`, being seen, and reading go by `SetLamp.lights_up`, the Mimic by `SetLights.on_it`. How bright it looks (`energy`) changes none of that.
- To add one: a line in `ALL`, one in `Item.ALL`, pictures from `source_art/set_lights.py` (`art/gadgets/<id>.png`, `_lit.png`, icon and floor), a worth in `Trading`, a place in `Stocks` and `Loot`.
- The warning lamp swells slowly while it waits. Whatever moves past (the same rule as for motion sensors) makes it wail for 14 seconds, and everybody hears it, the Mimic too. `wears_tag` says whom it lets pass.
- Residents: `scripts/deeds_of_set_lights.gd`. They set theirs up in the dark, change batteries, save it when there is power or they sleep, put the alarm behind the door, and take it all along.
- **Light to work by**: `scripts/work_lights.gd` (`game.work_lights`). A deed with `by_light = true` gets it from `Living.work` without anything else: in the dark whoever does it first switches on a light that stands near, gives it new batteries or sets up one of their own, and packs it up once `work` has said that it is done. `Deed.wants_light` says from when on. Soldiers have no deeds, so their long jobs call `goes_on`, `lights` and `packs_up` themselves (`Breach`, `Sweep`). James and Conner carry one in `kit.work_light`, Boyd and Kowalski and some residents in their pack. Without one they work in the dark or by a glowstick, as before.
- **Wires with cans**: `scripts/can_wires.gd` (`game.can_wires`), rows of their own in `Hauling.stands`. `CanWire` extends the `Tripwire` of the halls, so for the survivor both work the same. Everybody else trips over it in `Gadgets.update`, unless it is theirs or they walk and see it. It goes off once. Residents hang theirs behind their door and hang it up again (`SetUp._alarm`).
- **The Mimic** learns that such lights break (`scripts/its_smashing.gd`, `mimic.hunt.smashing`): after three of them have hurt it for a while it smashes one that shines on it, at most every 45 minutes. Violet lamps are not part of this.
- Checks: `dev/set_lights` (rules, headless), `dev/set_lights_look` and `dev/work_lights_look` (mouse and pictures, with xvfb and `--fixed-fps 60`).

### Glowsticks and flashlights for the hand

- `Flashlight.KINDS` has every flashlight: how far it reaches, how bright it is, how long its batteries last, what it does to the Mimic (`power`) and how well it gives its owner away (`shows`). Only one shines at a time: one in a hand comes before the one on the shoulder (`Game.light_at_hand`), and F takes one out of a pocket or the bag when there is no other. Whatever has a distance of its own for the survivor's beam multiplies it by `flashlight.far()`.
- `scripts/held_light.gd` holds it with the survivor's own arms, or beside a gun. `scripts/folk_torch.gd` does that for residents and officers whose light is on and whose hands are free. Which one a resident has is always the same (`FolkTorch.of`), and it lies with them when they die.
- A glowstick is an item with `glows_until`. `scripts/glowsticks.gd` (`game.glowsticks`) knows who wears one and burns them down, `scripts/glowstick.gd` is its light: on clothes, in the air, on the floor and on tables. Lying ones count as lamps of their place, worn ones through `glowsticks.at`. It lasts `LASTS` hours, fades over `FADES` more, and nothing switches it off. It hangs in its own place (`Inventory.CLIP`), also over a whole outfit.
- Soldiers (`ARMY`, green) and officers (`POLICE`, blue) have as many as they like. `glowsticks.marks(one, room)` leaves one beside the door of a flat they are done with, right away or on the way out: soldiers after a look inside, after the last knock, and when whoever lived there has gone along; officers after a search and after a knock without an answer. `marks_unseen` does it for skipped hours. `lights_work(one)` is called while somebody works (generator, elevator, furniture, security shutters, grilles) and puts one down when it is dark there. Where one still shines well nobody leaves another, and spent ones are taken away. Check: `dev/marks`.
- Others keep theirs in `memory.glow`. Residents without a flashlight have one by chance (`OWNS`), and tuck it away when they hide or rest. Soldiers and officers wear one only while their own light is on in the dark, so it never gives them away.
- The Mimic: `Glowsticks.ON_IT` is the light of one beside it, where a beam is 1. It turns to one that is cracked or lands near it, like to any light that comes on.
- The violet one (`glow_uv`) is rare and the survivor has to find out what it does: from close by it is to the Mimic what the sun is (`UV_ON_IT`), and it flinches. `Loot.PARTY` and `Loot.STAINS` say where they lie. Whoever watches it burn several times understands, see `LightLore`. Keep it out of patch notes and help.
- How fast light lets it be: `Mimic._slowed`, set in `_suffer`. In the dark it is `DARK_FASTER`, a tenth above its usual pace, whatever it does. Light takes that and up to `light_slows` more. While it drags a body (`DRAG_SPEED`) light weighs only `DRAG_LIGHT` of that, but violet light all of it. Check: `dev/pace.tscn`.
- The sun: `Level.sun_at` is how much of it falls on a spot, through windows and past blinds. `Mimic.SUN` is what that weighs, where a beam is 1. It slows the Mimic more, leaves it less health, and it never gets used to it.
- The pictures come from `python3 source_art/hand_lights.py`. A new colour needs a line there, in `Glowstick.COLORS` and in `Item.ALL`.

- In halls the ceiling lamps' light comes back faintly from floor and walls (`PixelRenderer.HALLS_BOUNCE`, `lamp_bounce` in shaders/light.gdshader). It is only for the eye: `Brightness` knows nothing of it. `dev/hall_bounce` makes pictures with different amounts and measures the time.
- `HeldLight.swing` says what both hands do in each picture of a walk, a run or at rest, for the survivor and for `FolkTorch`. The far arm lies behind the body (`Arms.put_far_behind`); with a gun it comes back to the front, because both hands are on it. `ArmedLook._heal` closes the holes that a hanging hand left in the trousers. `dev/torch_film` makes the pictures for a film of all that.
- The Mimic never gets used to violet light. `Mimic._suffer` takes `Glowsticks.violet_on_it` as it is, and whatever it has learned, can do or dares only counts for other light. Anything new that burns violet belongs into `Glowsticks._near_it`, then the rule holds for it as well. `dev/glow` checks it.
- `ArmedLook` has bodies without arms only for the pictures in `FITS`. Whoever gets another picture after the torch was drawn, like sitting down, must call `Folk._puts_down()` first, or only the arms are left. The torch then lies on the floor and burns on (`FolkTorch.lie`).
- `Following.is_on(one)` says whether somebody follows anybody. `Band._light` keeps their flashlight and glowstick on in the dark then, unless the band hides.

Check: `dev/glow`, with `--fixed-fps 60`, and a folder after `--` for pictures.

### Brightness, candles and losing one's mind

- `scripts/brightness.gd` (`game.brightness`) is the one value for how bright a spot is, 0 to 1: `at(place, x)` with everything, `still(place, x)` without what people carry, `around(person)` with what they carry themselves. Below `Brightness.DIM` it counts as dark. Lamps, windows (`WindowBlinds.lets_in`, the time of day) and candles add up per cell of 40 pixels and are kept for a moment, so asking is cheap. Whatever turns a light on or off, or moves blinds, calls `Brightness.stir()`. A new kind of light says how far it shines with `PixelLight.lights_up`.
- The dark costs sanity, the survivor's too: `Needs.darkness()`. It begins after `DARK_FROM.x` hours, is worst after `DARK_FROM.y`, and light takes the hours back four times as fast. Whoever sleeps does not mind. A flashlight or goggles in one's own hands count.
- `scripts/candle.gd`: a candle is an item with `glows_until`, like a glowstick. It burns `LASTS` hours in all, can be blown out and lit again, and lights about 180 pixels to each side. The Mimic asks with `for_it` and never notices one. `Loot._lay_candles` and `Civilians.CANDLES` say where they are. Pictures: `python3 source_art/candles.py`.
- `scripts/deeds_of_candles.gd`: residents light one where they stay, the timid sit down beside it, and lamps and candles go out before sleep (`Living.puts_lights_out`).
- `scripts/madness.gd` (`game.alife.madness`): below `BREAKS_BELOW` it is rolled every hour whether a resident loses their mind, and `KINDS` says how often each kind comes up. `one.mind.madness` is the kind, or "". Then `decide` replaces everything else they would do. Light with company, `Listen to me` in a conversation, or time brings them back. Officers and soldiers never lose theirs.
- **At a wall** (kind `bangs`): `DeedsOfMadness.Bangs` sends them to a real wall at the end of a room (`WallArms.walls`; halls, stairs and closets have none) and says when they beat, rest and mumble. `scripts/wall_arms.gd` moves them by code, for all clothes and builds: `bangs_head`, `bangs_fists` (the hot-tempered), and `leans` or `clutches` in between. A new motion is a line in `MOTIONS_AT`. Each blow is the sound `thud` (`python3 source_art/thud.py` makes it out of `bang`). Blood comes after `BLOODY` blows, on the forehead (`scripts/brow.gd`, `one.brow`, gone after a day) and on the wall (`Scars.beaten`). All of it together costs at most `MOST_HURT` of their health. They stop when somebody talks to them, turn round when they hear the Mimic or shots in the room, and are the only ones without their mind who run from it.
- A new kind: a line in `Madness.KINDS` and `IN_WORDS`, a Deed `mad_<kind>` in `scripts/deeds_of_madness.gd` and `Deeds.ALL`, words in `scripts/madness_talk.gd`, `Behavior` and `DoingsTalk.DEEDS`.

Check: `dev/darkness` (parts: see `DARK_PARTS`; `pictures,<folder>` with xvfb-run and `--fixed-fps 60`, `wall_film,<folder>` with `--fixed-fps 20`).


## Modern furniture, glowing signs, cockroaches and webs

- `source_art/modern/set.py` draws the furniture, `source_art/modern/signs.py` everything that glows, each as `art/<name>.png` and `art/<name>_lit.png` (the light alone, on the SCREEN layer, named in the light's `shine`; nothing may stand in front of it, for screens are drawn over all furniture).
- `maps/pieces.json` says how each piece is built. `source_art/modern/place.py` puts pieces into the scenes from its table `PUT`, and can be run again: it only replaces nodes called `Modern...`.
- `PixelLight.long` makes one glow as wide as a strip or a sign, `pulse` lets a warning lamp swell softly, never faster than `SWELLS_IN`. What people see by a lamp is its average. Neon wavers in `shaders/neon.gdshader`, `LedBoard` runs words.
- `Roaches` come out where it is dusty (`SmallLife.PLACES`), more around food and bodies. Light stuns them for a moment, then they run under the nearest furniture. They make no noise for anybody else. `Cobweb` is a web that can be torn down. Insects have no sound, on purpose. No new sound goes into the game without asking its developer first.
- `Soaked` puts blood on furniture, doors and all else it hits. Each thing keeps its own stains, and a `Coat` above its picture draws them with `shaders/soaked.gdshader`, cut to its shape. New blood on a wall or floor calls `splash`, `hit_by` or `pool`. New pictures get blood by themselves: only what they are made of (`MADE`), what lies flat (`FLAT`) and what is part of the building (`NEVER`) is told by words in their names. Blood laid over a thing in the map maker soaks in too, but a pool only into what lies flat. Check: `dev/soaked`.
- `Seeping` lets blood come through the ceiling below somebody who bled to death. `Seeping.below` says where: an apartment has the one whose number is 100 less below it, a hall the one on the same side, an upper storey its own rooms. It begins half an hour after the death and ends when the body is moved, bagged or gone, or has been dead for a day. All of it follows from the hours in `scars.seeping.all`, so rooms nobody sees cost nothing. `CeilingDrip` is the falling drop alone, for any liquid. What stands below soaks it up (`Soaked.fills`), people find it as the sign "drips". Check, pictures and film: `dev/drips`.
- Sun on the floor has the shape of its window by itself: shaders/light.gdshader looks up where the picture `Wall` is see-through (`through_glass`), so frame, bars and sill always match. A new window needs a hole in the wall picture and a `WindowLight` with its panes, see `dev/windows`. The minimap marks the way out to the fire escape with an orange ladder (`Minimap.fire_escape`, from `Building.WINDOWS`), dim until somebody was there.
- Checks: `dev/modern` (pictures, switches), `dev/roaches` (`-- folder film` films how they scatter).

## Generators and the elevator

Every floor has one machine room with a generator: `Building.GENERATORS` says which place and where in it. Only the one on 25 runs when a game begins (`Blackout.LIT`, and the one of the home floor for careers that live elsewhere); all others stand still without a plug, and nothing comes from the city (`Blackout.MAINS` is empty, it is for maps of one's own). One needs a plug and three pulls (`scripts/generator.gd`), can be heard, and feeds only its own floor (`Blackout.feed`), as long as the cabinet of that floor in the main electrical room is whole. R takes the plug out again while it stands still.

- **Plugs** (`scripts/plugs.gd`) are for generators only. A `spark_plug` works for seven days of use, a `repaired_plug` (a `broken_plug` and one electric scrap) and a `makeshift_plug` (two of each scrap) for three (`Item.PLUG_LASTS`). A burnt-out `spark_plug` leaves a `broken_plug`, the others leave nothing. Broken ones lie in 8 of 10 service rooms, a third of the flats and half of the halls (`Loot.BROKEN_IN`), two pieces of electric scrap in slightly fewer (`SCRAP_IN`).
- **Hall switches** (`scripts/junction_box.gd`; the class keeps its old name and `plug` means that it is on): every one is broken when a game begins, also on 25. Two electric scrap or one use of a toolbox repair it, for good unless something strikes it, as the Mimic does. After that anybody can switch it. Only the home of the player hangs right on the generator (`Building.has_power`), so that nobody begins in the dark.
- **Tools** (`scripts/toolbox.gd`): `toolbox` and `field_kit` have three uses each. One use repairs a hall switch or opens something that is locked: doors, also steel ones and those with a card reader, gates and shutters. The roof door is the exception. Soldiers count them in their kit (a field kit each and two toolboxes for the team), residents and officers carry them as "toolbox:2". Check: `dev/makeshift` for the player.
- **Residents** (`scripts/deeds_of_engine.gd`): six in ten care (`Civilians.CARES`), and only the brave of them go. Whoever lives alone first knocks at the doors of the floor and asks for company (`Gather`): a neighbor with a nerve of `Gather.NERVE` or more who doesn't dislike them joins them, and they go together. They pocket plugs and parts that they come by while their floor is dark, look at the generator, search rooms for what is missing, repair or make a plug, and start it. They have a key for the machine room of their own floor. Whoever finds none for ten hours and is not too even-tempered takes one out of the generator of another floor that they have heard, or whose lamps they have seen, and works on gates and furniture in the way (deed `open_to_engine`). That takes half an hour of the game, and whoever sees it stops them.
- **On the floor of their base** the officers stop, search and bring in everybody they meet, on day 1 and in the middle of other work too, and nobody there is asked whether they want to (`Custody.brings_in`, `Duty.JUST_SEEN`), as long as there is room. Elsewhere people may say no. Check: `dev/police`, part `nurse`.
- **Nobody puts the survivor on the ground or into a cell without a yes** (`Stops.does_not_get_down`, `Holding.wants_me_in`). A no, or no answer, costs their opinion, and they try again hours later. Soldiers and officers say how much ammunition they have only when asked. Checks: `dev/police`, parts `cells`, `grounded`, `guns`.
- **One person repairs** a generator or the two-way radio; whoever came along stands apart with their back to the work and keeps watch (`Deed.guards`). Two groups never work on the same generator at once. People who walk the same way keep `Band.TOO_CLOSE` pixels apart. Check: `dev/nypd`, part `one_works`.
- **The Mimic** (`scripts/its_generators.gd`, `mimic.generators`): it knows of those that it has heard itself, gets angrier the longer they run, and after 60 to 96 hours goes there and wrecks one (`Generator.wreck`), the same one at most every three days. Where it hears nothing for twelve hours it forgets, and one that is off when it comes is left alone. Two beams or a wound drive it off. The repair takes an hour of the game, two electric scrap and another plug.

The elevator hangs on the generators and on nothing else: it runs between two floors when both generators run (`building.moves_lift`). Whether the lamps have power or the hall switches are on makes no difference to it. Anybody else starts one with `building.generator_of(floor).start_for(game, place)`; `building.is_engine_on(floor)` asks without loading the room. A map of its own that has no machine rooms needs power in the hall instead.

The rooms of 26, 25, 23, 22, 21 and 20 and their doors in the halls are generated by `source_art/machine_rooms/machine_rooms.py`. Run it again after `source_art/floors_20_22/floors_20_22.py`, which writes the halls of 21 and 20 without the doors. The room of 24 is older (`scenes/machine_room.tscn`). Checks: `dev/generators`, `dev/plugs`, and `dev/power_days` for who has power when in the whole building.

### From the generator to the lamp

A lamp burns when four things are right: the generator of its floor runs, the cabinet on 26 is whole, the switch of the hall is repaired and on, and the switch on the wall is on. `Game._mind_power` tells every place that was made, also one nobody is in and the one that is watched. `LightSwitch.leaves_dark()` is what anybody asks who wants light: in many halls only some lamps are on, and pressing it turns on the rest.

Who presses it: officers in their base, the cells, the camera room and the halls of their floor (`base_light`, `Duty.unlit`), soldiers wherever they work (`Dangers._dark_lamps`), residents at home after dark or where there is no window, and in the hall in front of their door (`light`). The frightened leave it dark. By day residents, officers and soldiers pull up the blinds, at home and in flats they search (`let_light_in`), and residents let them down at night. Checks: `dev/lights`, `dev/police` part `lights`, `dev/puddle` part `lamps`.

### The main electrical room

`machine_26` is a hallway of its own behind a door in the west hall of floor 26. What the generators make goes through three cabinets to the lamps of the floors: 26 and 25, 24 to 22, 21 and 20 (`MainPower.CABINETS`). A broken cabinet takes the light from its floors, whatever runs there, and `MainPower` (`game.mains`) keeps which are broken. Ask `building.live` or `has_power` as before; `Blackout.refresh` works it out from the cabinets and the generators.

- The generator of 26 stands in the room itself.
- The board beside the generator (`MainBoard`) has a lamp for each floor whose generator runs. Up close it is `scripts/generator_panel.gd`: generator, how long it has run (`mains.since`), cabinet and power of every floor.
- `scripts/board_remarks.gd` (`mains.remarks`): whoever comes near the board knows then which generators run, officers and people short of a plug act on it, and one of them says it aloud, again when a lamp on it changes.
- Repairs cost one electrical scrap and are done by hand (`scripts/cabinet_work.gd`). Soldiers mend it when their generator runs and floor 26 is still dark (`Sweep.mends_mains`), brave residents of floors 24 and up when their flat went dark (deed "mains").
- The Mimic goes for it every 5 to 7 days, or sooner after two days without a kill or when light hurt it often, never before day 4 and never twice within three days. All of that is in `scripts/its_sabotage.gd` (`mimic.sabotage`), with the numbers at its top. It has to find the room: by being in it, by hearing it hum, or by following the cables on floor 26. Two beams of light drive it off.
- The pictures are drawn by `source_art/machine_rooms/main_electrical.py`, which `machine_rooms.py` runs. Check: `dev/main_power`.

## The night the water ends

Between day 5 and 10, at night, a gas main blows up in the street and tears the water main open (`scripts/blackout.gd`). The flash wakes whoever sleeps. The power stays on. No generator brings the water back: every home still gives `Blackout.HOLDS` half-litres of brown water out of its pipes (`left_in`, `draws`), then its taps are dry. The tank on the roof keeps running. Showers, toilets and washing machines need pressure (`game.has_water()`). The radio speaks of it for a day and a half, residents who find their tap brown write it on the message board. Check: `dev/blackout`.

## The balcony

It is small, seen from the side and empty. It is a view, not a place to walk in: `go_out` in `scripts/main.gd` takes the survivor straight to the railing and E brings them back. Smoking needs cigarettes, and matches or a lighter (`Smoking.FIRE`). The camera comes closer by enlarging the finished picture, so any place can use it: set `_zoom_to` and `_zoom_at`.

## Flashing

The game is saved on quitting and at each new day, see `scripts/save_game.gd`. Things in a place are kept by their name in the scene, so renaming one makes old saves forget it. For a new kind of thing, add what changes about it to `KEEPS` there.

Nothing may flash more than 3 times in a second, because of epilepsy. Big or bright things change slowly. Unsteady lamps only dip softly, see the top of `scripts/pixel_light.gd`.

## Movement

Drinking from a tap is `survivor.drink_at(tap_x, counter_y)`; it emits `drank`. Turning round plants a foot first: `cut` while walking, `skid` in a sprint, `step` when standing still. `_turn_round()` in `scripts/survivor.gd` picks which.

The numbers at the top of `scripts/survivor.gd` set the speeds and how heavy walking feels. Higher forces are snappier.

Walking and running share one stride (`_stride`, from 0 to 1 over two steps), so the same leg stays in front when one becomes the other. Steps grow longer with speed, and each picture is slanted a little so the body leans smoothly from upright to a sprint and back. Letting go of the keys at a sprint slows down through a few walking steps. `CAMERA_LAG` in `scripts/pixel_renderer.gd` is how softly the camera follows.

## Blood

`source_art/blood/draw_blood.py` draws the 24 blood decals next to `hand_marks` and `blood_pool`. A new one is a function there, a line in `maps/pieces.json` for the map maker and one in `Things` for what the survivor thinks of it.

What fights leave is in `Scars`: `bleed` for a hit and `died` for a death put some of these on the wall and the floor for good, a limited number in each place. They dry, are saved with the bullet holes, and nobody but the player reads them.

Whoever walks past a body steps in its blood and leaves bloody footprints for up to 16 steps, each fainter: `BloodySoles` (`scripts/bloody_soles.gd`) watches everybody in one place and adds marks of the kind "bloody" to `Traces`, so they are read, followed and wiped like all others. Numbers are at its top. The mimic's are its own feet in red (`blood` of a "foot"). Check: `dev/bloody_prints`, pictures with `--fixed-fps 60` and a folder after `--`.

### Blood on people

Whoever has less than 90 percent health (`Needs.BLOODY_BELOW`) has blood on body and clothes, more the worse off they are, and none from 90 on. `Blood.keep_up` in `scripts/blood.gd` keeps the stains in step with the health of the survivor, the soldiers and everybody else. The stains are drawn into the finished picture, so they fit every body, outfit and pose, new ones too. Hunger, bad air and electric shocks take health without blood: `needs.bloodless` counts that part.

### Rubbish, tidying up and mopping
People leave cans, cups, wrappers and bottles behind, and everybody steps on them. All of it is in `scripts/trash.gd` (`game.trash`), what people do about it in `scripts/deeds_of_cleaning.gd`, the words in `scripts/cleaning_talk.gd`.
- Whoever eats or drinks keeps what is left for 5 to 20 game minutes (`Trash.HOLDS`, in `memory.trash`) and then drops it where they are. An empty bottle is only rubbish once no tap runs or they have two already. At home it goes into the bin if there is a `Bin` in any of its rooms. The kitchen of the police gets one from `Trash.BINS`, as long as the room has none of its own. Careful people do not litter their own floor and drop it outside.
- A dropped piece is a `Litter` like the authored ones, but kept in `game.trash.all` and not with the place, so it can fall where nobody looks. At most 14 in one place and 160 in the building (`MOST_HERE`, `MOST`). The oldest goes first, and never one in the picture if it can be helped.
- Litter, broken glass, shards and tripwires are set off by everybody who does not sneak: residents, police, soldiers, converts and the Mimic. In the light careful people watch their step. Those who live on the floor know the wire. The feet of the survivor are in the scripts of the things themselves. `Level.pieces()` is the list of all of it in a place.
- `tidy`: residents and officers pick up what lies about at home, the careful ones sooner. `mop`: blood on floors, walls and furniture, gore and bloody prints (`Scars.blood_at`, `Scars.mop`), with the motion `mops` of `WorkArms`. It is heard as loud as `LOUD_MOP`. Nobody mops where a body still lies.
- The Lieutenant looks at her base every ten hours. When it is dirty she asks somebody from the guest room (`assign_cleaning`), who then goes through all rooms (`clean_duty`). The survivor can tell her that somebody should clean up. Officers only do it themselves when no guest can.
- Soldiers drop rubbish too, but have no deeds, so nobody cleans their camp.

## Blood as a stat

`needs.levels.blood` is how much blood somebody has, for the survivor and for everybody else: 1 is 5 litres. All numbers are at the top of `scripts/needs.gd`.

- A wound takes blood, not health. The survivor bleeds from each open injury until it is dressed (`Body.KINDS`, times `BLEEDS`): a deep wound 13.5 percent an hour, a shot 18, a cut 2. Others have no limbs to dress: `needs.wound(takes)` spills 30 percent of the hit at once and lets them bleed on, half as fast every hour. A medic, a comrade who presses on it, or a bandage that a resident carries stops it (`stop_bleeding`). Shocks and hunger spill none.
- Below 80 percent they get weaker (`faint()`): slower, shorter of breath, clumsier, sooner tired. At 35 nobody runs. Below 60 health does not come back, not even asleep, and is lost slowly instead. The survivor does not die of it, others can (`Folk.BLEEDS_TO_DEATH`).
- Fed and not bleeding, a quarter of it comes back each day.
- A `blood_bag` gives back 30 percent and no health. The survivor uses it from the body screen or the bag (`scripts/transfusion_work.gd`): find the vein, then hold the bag up. A medic hangs one for whoever has less than 70 percent, out of the stock of the soldiers, or out of the survivor's own pocket when they have none.

`dev/bloodstream` checks it, with a part from the top of the file after `--`, or a folder for pictures.

## Medics

Awake, nobody gets above 70 percent health (`Needs.HEALS_AWAKE`). Only sleep heals the rest. A medic brings people up to those 70: "medic" is a value of a person (`Folk.DATA`, `Cast`, "Medic" on the map maker's page People). Rynn has it. `scripts/medics.gd` does the rest (`game.medics`): a medic sees who near them is hurt, waits until nothing has been seen or heard of the Mimic for a while, walks up, kneels down and works on them for 4 to 25 seconds. The survivor asks in a talk. Whoever wants to know if somebody is busy with it asks `game.medics.uses(who)`.

A nurse among the residents (`Medics.is_nurse`: the career, or work that begins with "Nurse") becomes a medic for the soldiers once her blood is clean (`Rescue.nurse()`). She stays in their camp, uses their bandages, draws blood for tests when Rynn is gone, and boards last. A player with that career can dress a soldier's wound in a talk (`begin_on`) and spoils no blood sample.

Some residents are medics as well, others in every game. `medic:` in `texts/residents.txt` stands with those whose work or story fits: how likely it is, what they say to a stranger when they begin, and where they learned it. `Civilians._may_be_medic` rolls it with dice of its own and gives them one or two bandages. Nobody is added for it, and robbers never are. The console's page People shows the trait.

- They help anybody they see hurt, strangers too, but nobody they dislike, unless that one bleeds to death. Enemies and the insane they leave alone.
- They only have what is in their own pack and drawers (`Medics._first_aid_of`), and look for more (`Civilian.FOR_MEDICS`). For the survivor they can use the survivor's bandage.
- They only see to wounds (`Needs.wounds`). What hunger, thirst or bad air took does not come back by a bandage.
- Whoever lies there bleeding is heard by them (`hear_a_cry`), and they drop what they are at (`Living.goes_to_the_hurt`, the deed `tend`), on their own floor, with enough nerve, and only when they have not noticed the Mimic there for an hour (`dares`). Without anything at hand they fetch it from their drawers first.
- The survivor can ask "I'm hurt. Can you look at my wound?", and anybody "Do you know how to treat a wound?". Whoever was treated by somebody says who that was. A medic who sees the survivor hurt offers it, see Openers.

`dev/medics` checks it (residents: parts `residents`, `cries`, `asks`), with a part from the top of the file after `--`. With a folder instead it takes pictures.

## Sizes

A person is 132 pixels from the floor to the top of the head when standing, whatever they do: about 105 sitting on a crate or on one knee, about 85 bent over work. The picture generator likes to fill its canvas, so a sitting pose comes back as tall as a standing one. `dev/sizes` measures every clip of the soldiers and the pilot against that and fails on a clip it doesn't know; add new ones to `POSTURES` there. Too big: take out whole rows and columns instead of resampling, which smears the pixels (`source_art/true_size.py`, run once on the raw pictures). Soles end on row 137, also those of somebody who sits, and what they sit on ends a row above, see `source_art/floor_line.py`.

## Bodies on the floor

Nobody walks on a body. `Corpse.lie_down()` puts each one, wherever it comes from, nearer to the viewer than the line of the feet and draws it over the boots, so people pass behind it. Soldiers and others who are down but alive do the same in `Soldier.come_nearer()`. `dev/underfoot` checks all of them. The two shaders `lit` and `final` only treat a pixel as the survivor where nothing covers them.

## Checks

Holding the right mouse button is `scripts/attention.gd`: the gaze travels to the mouse, `shaders/upscale.gdshader` lets the rest of the picture fall away, and things are made out one by one, slower in the dark. A thing decides what its note says with `seen_as()`. Dangers extend `scripts/hazard.gd`: they go off for anybody who has not noticed them, or who runs. See `tripwire.gd` and `loose_ceiling.gd`. `grab` is the area in which the mouse finds a thing.

Looking never wipes anything away. The button at the lower left of that view (`Attention.clean_button`) switches cleaning on, and `Attention.cleans` is off again at the start of every look; `Wiping.can_wipe()` and sweeping with a broom ask for it. Litter that was stepped flat is evidence too: E looks at it, R clears it away, and a quick right click leaves it alone. Check: `dev/trails` with `-- marks`, `dev/litter`.

The head follows the mouse (`_look_to_mouse` in `scripts/main.gd` sets `survivor.looks_to`), also while running the other way, and `scripts/sight.gd` opens the view on that side. `look_side()` is where the eyes go, `body_side()` where the body faces: use the second for whatever hands or feet do. `Wardrobe.GLANCES` lists the clips whose heads can be turned: the head is mirrored above the jaw, the neck and the hood stay as they are. **A door comes before a word.** With the survivor at a door, elevator, gate or balcony door (`Interactable.is_way_through`), E is for that, whoever stands around; talking is the last line of the same list. Only the mouse right on somebody who `is_open_to_talk()` puts them first there. Away from doors whoever stands closer than `Person.WORD_FROM` comes first, and anybody further off who is within `reach` has to be pointed at. See `Game.comes_first`, `way_at_hand` and `Pointing._survey`; the wheel, X and a right click lead to the rest. The label of a person hangs right above their head (`ThingLabel.hang_over`). Not in a fight, and not while the monster hunts.

The guns that the survivor can carry are lines in `Guns.ALL` (`scripts/guns.gd`): what fits in, how they shoot, and every spot where hands and gun go. `Pistol` shoots and loads whichever is held. The MP5 is made by `source_art/guns_v1/mp5/make.py`, its check is `dev/mp5`, and `dev/armed_poses -- <folder> mp5` draws it on every outfit.

A magazine is a thing of its own and keeps its rounds (`"p12_magazine:7"`). `Item.rounds` of a gun counts all that is in it: one of them is in the barrel and stays there when the magazine comes out (`Guns.in_magazine`, `change`, `take_out`; `Item.bare` is a gun without one, `"p12:1/bare"`). So a full magazine on top of a loaded gun makes 13. Loose rounds go into a magazine only by hand: `MagazineWork` (`scripts/magazine_work.gd`), started by R when there is no fuller magazine, or in the bag. What is seen close up comes from `source_art/magazines.py`. Check: `dev/magazines`, film: `dev/magazine_film`.

**Silencer.** The item `silencer` goes on a P12 in the bag and then belongs to that gun: `Item.silenced`, `"p12:12/silenced"`. A gun takes one when its line in `Guns.ALL` has `silenced`, its sound then. Anybody else has one with `silenced = true` in their entry (`Folk.is_silenced`), and leaves it on the gun when they die. Such a shot is `Guns.SILENCED_LOUD` for whoever listens, no `shot` for the minds, and has nearly no flash. Its picture comes from `source_art/silencer.py`. **What bullets leave:** the survivor's single shots end in the back wall right where the mouse is, unless somebody is in the way (`Bullets.lands_behind`), in furniture (`Soaked.hole`), floor, ceiling and the wall at the end. A flat one can glance off floor and steel once, with less than half its force, and one bullet goes through a wooden door with `WOOD_LEAVES` of it. Pellets do neither. The survivor's cases bounce and stay where they stop (`Pistol._is_flying`). Check: `dev/silencer`, film: `dev/pistol_film`.

While a gun is aimed the view moves towards the mouse as it does when looking closely, by `GUN_LOOK` of that way (`Game._look_closely`), so whoever shoots stays in the picture. The aim is worked out anew from the mouse each frame, so shots go to the cursor meanwhile. Check: `dev/gun_look.tscn`.

With a gun out the survivor's arms are not on the sheets. `ArmedLook` (`scripts/armed_look.gd`) takes them off whatever is worn, `Arms` (`scripts/arms.gd`) bends both of them to two points, `near` and `far`, and `GunHands` (`scripts/gun_hands.gd`) moves the gun and those points with springs. New clothes work by themselves. For anything else that hands should reach, set `survivor.armed` and give `survivor.arms` its two points every frame. The test console has the old way under Items (`Pistol.old_way`). The pilot's pistol is put into her pictures by `source_art/pilot_pistol.py`. Checks: `dev/pistol`, `dev/armed_outfits`; film: `dev/arms_film`. `dev/armed_poses` (needs a screen) draws every outfit in every pose as sheets to look at: do that after any change to the arms, because the check only counts pixels. Crouched heads, and the one used while armed, are the standing one (`Wardrobe.HEAD_MOVES`).

`Wardrobe._cover_nape` fills the bit of shirt behind the neck that a jacket shows in this pose. `dev/torch_poses` draws every body in every outfit with a flashlight; give it a folder and, if wanted, one body.

The shotgun (`source_art/shotgun/make.py`, check `dev/shotgun`) has a `cycle` instead of a magazine: it is pumped after every shot, fires eight pellets and takes one shell at a time. R while aiming keeps loading until the left button. Other people hold every gun of `Guns.ALL` with both arms too: `FolkArms` (`scripts/folk_arms.gd`), chosen by `gun` in their data (`"shotgun"`, `"p12"`), check `dev/armed_folk`.

A gun with a `lamp` in `Guns.ALL` has a light below its barrel (`scripts/gun_lamp.gd`), drawn as a `PixelLight` of the kind `BEAM`: narrow, along the barrel, with shadows, at most four in the picture. F switches it while that gun is in the hands, and it runs on the gun's own batteries (`charge`); otherwise F is the light on the shoulder. `Game.light_source()` says which one shines, and `Flashlight` stands for either, so everything that asks for `flashlight.on` sees both. Officers carry the shotgun level at the waist (`FolkArms.CARRIED`), so on the way their light already falls down the hall and weakens the Mimic (`Folk.light_on`); a gun carried with the barrel up would only light the ceiling. Checks: `dev/gun_lights`, and `dev/holds` for pictures.

The walls throw some of a beam back (`PixelLight.halo` of a `BEAM`, `GunLamp.BOUNCES` for the survivor, `THEIRS` for everybody else, the sizes in `shaders/light.gdshader`). It is only for the eye: nobody sees or is seen by it. `dev/gun_bounce` makes pictures without and with it.

Injuries and treatments are listed at the top of `scripts/body.gd`, and `scripts/body_screen.gd` shows them.

`dev/` holds scenes that test the game: `keys` plays through the apartment with real key presses, `stops` measures how quickly the controls answer, `gaits` measures how evenly the body moves between sprinting, walking and standing, `outside` saves pictures of the balcony and smoking, `camp_light` of the lamps of the soldiers and the elevator below the roof, `outfits` saves pictures of clothes, inventory and hiding, `lamps` finds lights that switch on or off with distance, `bodies` checks injuries and treatments, `looks` checks looking closely, the dangers and the mouse, `comforts` checks the TV, whisky and visions, `depth` checks the shapes near the camera, `hunted` checks the mimic, `dread` measures that nothing around the mimic flickers fast enough to be dangerous, `throws` checks throwing things, `flats` plays notes, safes, laptops and cameras, `axe` plays barricades and breaking through walls, `locks` plays locked doors, the gate, the hall switch and the generator, `glances` checks looking over the shoulder and that talking comes first, `sight` checks what the survivor sees, how visible they are and the noise meter, `speed` measures frames a second, `blood_marks` saves pictures of the places with blood by flashlight. They are left out of the Windows build.
- `dev/corners.tscn`: soldiers and other people run after whoever they see go round a corner, along the skid marks that running leaves, and how one gets rid of them.
- `dev/stats.tscn`: the four stats level by level. `parts`, `trail` or `who` (whose a mark is) after `--` for one part. What other people leave is in `dev/civilians.tscn -- tracks`, a folder for pictures.
- `dev/friends.tscn`: who leaves whose tracks alone, and that names with a rank are said right. `count` after `--` counts how often the officers look at each other's tracks in two hours.
- `dev/no_cheats.tscn`: nobody goes by what they have not seen, heard, smelled or been told. The hunted one is moved away without a sound, and everybody has to go to where they last knew them. The rules are in "Nobody knows what they did not notice".
- `dev/litter.tscn`: rubbish goes flat and silent after a step or two, others read it as evidence, clearing it away removes both. Its pictures come from `source_art/litter/trodden.py`.
- `dev/trash.tscn`: people step on litter and glass, leave cans behind, use the bin, tidy up, mop, and the Lieutenant hands out cleaning duty. After `--` one part: `steps eats bins tidies mops blood_goes assigned i_ask limits kept cost`, a folder ending in "/" for pictures (needs a window), `weeks` or `hours` for how much piles up.
- `dev/trails.tscn`: the traces the survivor leaves, wiping them away, the mimic that follows them, looking far and back. `dev/marks.tscn` takes pictures of every kind of trace.
- `dev/crawls.tscn`: everybody gets below a fallen ceiling, seen or not, with a folder it saves pictures of them.
- `dev/handsets.tscn`: the hand radios. After `--` a folder for pictures or `-`, then any of `have hear far tune panel button reyes talk army it bait fooled_cops fooled_army`.
- `dev/sightings.tscn`: who tells whom about the Mimic, and that nobody learns more than was said. After `--` a part: `soldiers police rooms residents`.
- `dev/calls.tscn`: radios in the rooms, the keys of the intercom, residents and the Mimic on the line, how it learns to call and its two kinds of visit. After `--` a folder or `-`, and a part: `radios panel people learns visit voice often`.
- `dev/home.tscn`: stove, microwave, radio, washing machine, books, mirror, sheets, rope and the watch.
- `dev/hive.tscn`: the home of the Father on floor 23 (`Mimic.HOME`, `scripts/den.gd`), its move to 22, 23 or 25 after a week (`Mimic._migrates`), how far it goes by itself (`Mimic.JUMPS`), and its converts: six at most (`MOST`), and the two daughters of Garret Vance on top of that (`Converts.counted`), no fixed floors, but each keeps to its side, above or below the hive, and usually one to a floor (`Converts.moves_on`). After `--` a folder or `-`, and one part: `home moves reach limit faces top pace`.
- `dev/hive_people.tscn`: who knows where the Mimic sleeps, who keeps away, and that it leaves a nest in which it was beaten. After `--` parts with commas: `beaten finds follows told airs avoids moves player keeps`. `dev/objectives.tscn -- raid <seed>`: the soldiers go for the nest (`TRACE=1` prints every step).
- `dev/convert_hunts.tscn`: how converts hunt residents, and what they share with the Mimic. After `--` a folder or `-`, and one part: `dark follows sleeps enough drags shares room mind passes keeps charges escapes scream`.
- `dev/luring.tscn`: how converts keep the survivor talking, their mistakes, and what sends them somewhere. After `--` a folder or `-`, and one part: `comes trails again doubts words calls shots sent floors soldiers takes body blood hides hurt`.
- `dev/no_way.tscn`: a convert that can't walk to its floor leaves the hall where the survivor is once, without stepping to and fro through a door or looking for the way in every frame. Both once took the game down to 12 pictures a second.
- `dev/turning.tscn`: the Father makes one of its own out of a body from day 1 on (`scripts/turning.gd`), the body changes for hours and is stopped by the survivor (`stops`) or somebody with a gun (`found`), awake, seen and while the survivor sleeps, and the console page about it. `watched` follows converts and switches night vision.
- `dev/turned.tscn`: a dead soldier whom the Father has turned. After `--` a folder or `-`, and one part: `body door orders called prowls taken comrades shots keeps asleep reyes`. `dev/turned_movie.tscn` films it with `--write-movie`, for `james`, `conner` or `pilot`. Its pictures are made by `source_art/turned/turned_sheets.py`.
- `dev/guise.tscn`: the Father is itself unless it has a plan (`Mimic.ruse`): it walks up to somebody as a neighbour, or knocks at home and asks for help (`scripts/plea_event.gd`). How it turns, and how a convert's face opens.
- `route`: plays the first way through the building with real keys: `1` for lockpicks, gate, 2502 and its cameras, `2` for the stairs to floor 24 and back
- `saves`: changes a lot, saves, opens it again and compares; then quits, sleeps and dies for real, with a save file of its own
- `masks`: saves pictures of every mask by day, by flashlight and at home; a sheet called `m_<name>.png` in the folder is tried on too
- `menus`: goes through the menu at the start and the one behind Esc with real keys and clicks, with a save and settings of its own
- `journey`: plays the rest of the building, room by room, up to the exit; 6 takes a picture of every place
- `meet`: meets the living mimic over and over, playing in one manner, and says how each meeting ends
- `map_maker`: goes through the map maker with real mouse and keys, plays a map and comes back; `-- shots` takes pictures, `-- all` opens every place and puts down everything
- `maps`: every place turned into map data and back is the same, and the tables read from it are those of `Building`. `own_map`: built maps are played. `catalogue` and `painter`: the palette and the walls
- `leftovers`: duffel bag, belt, Patience, tired hands, bathroom windows, cameras, gas and foul air, the Mimic on the balcony and at the door, calls for help; a folder behind it takes pictures
- `gadgets`: sets up sensors and a tripod, connects them on a laptop and on the computer at home, lets somebody walk by, saves; a folder behind it takes pictures
- The diary of a watched person (`Records.spent`) does not count hours in which the clock was only set. What people do in hours that pass at once is written down by `Records.lived`. "Next day" and "One hour on" in the console let everybody live through those hours, "Go to day" and the fast clock only move the clock.

## About this copy

Some guns and sounds are missing here. See [CREDITS.md](CREDITS.md).
