class_name WaitLook
extends DollArms
## How people sit and wait. Those whom the soldiers look after have one way for every kind of place in WaitingPlaces.HOW: on a crate
## or a cot, on a blanket, on the floor with the knees drawn up or against their pack, on their feet, or with the hands at the fire.
## Everybody at rest at home, with the police or in a cell sits as Seats says, and whoever is looked after by a medic is "tended".
## Moved by code like DeskWork, so it fits all clothes and bodies. For another motion add a line in MOTIONS.

const DOWN := 0.9
const UP := 0.6
const UP_AT_ONCE := 0.2
## Half way down to the floor, or to a seat.
const HALF_FLOOR := [-6, 38, -8, -70, 62, 14, -100, 20, 0]
const HALF_SEAT := [-2, 34, -10, -44, 14, 0, -40, 20, 0]
## Hanging down, from the shoulder of somebody upright.
const HANGING := [Vector2(3, 31), Vector2(7, 30), 90.0]
## Poses of Doll, without how far the back leans.
const BODIES := {
	"crate": [0, 0, 0, -84, 2, 0, -78, 14, 0],
	"cot": [0, 0, 0, -68, 6, 0, -62, -4, 0],
	"hugs": [0, 0, 0, -150, -12, 0, -142, -18, 0],
	"legs_out": [0, 0, 0, -84, -88, -72, -150, -14, 0],
	"knees": [0, 0, 0, -141, -44, 0, -131, -52, 0],
	"one_knee": [0, 0, 0, -84, -88, -72, -140, -40, 0],
	"knee_sways": [0, 0, 0, -84, -88, -60, -133, -31, 0],
	"knees_sway": [0, 0, 0, -137, -41, 0, -135, -55, 0],
	"ankles": [0, 0, 0, -82, -87, -78, -93, -84, -58],
	"propped": [0, 0, 0, -58, 62, 62, -13, -9, 0],
	"feet_ahead": [0, 0, 0, -15, -11, 0, -9, -3, 0],
	"stands": [0, 0, 0, 0, 0, 0, 0, 0, 0],
	"leg_ahead": [0, 0, 0, -11, 3, 0, 3, 6, 0],
}
## Seconds, one of BODIES, how far the back and the head lean ahead in degrees, the palm of the near hand and how that points, the
## same of the far hand, and what the near hand holds. Palms are counted from the floor below the hips, ahead and up. At the end it
## begins again. Each kind has several, and everybody keeps one of them.
const MOTIONS := {
	"crate": [
		[ # elbows on the knees, rubs the hands, looks up
			[0.0, "crate", 30, 8, Vector2(33, 41), 40, Vector2(35, 40), 40, ""],
			[3.0, "crate", 31, 10, Vector2(33, 41), 40, Vector2(35, 40), 40, ""],
			[3.5, "crate", 30, 8, Vector2(36, 43), 20, Vector2(33, 41), 50, ""],
			[4.0, "crate", 30, 8, Vector2(32, 41), 50, Vector2(36, 43), 20, ""],
			[4.5, "crate", 30, 8, Vector2(36, 43), 20, Vector2(33, 41), 50, ""],
			[5.2, "crate", 30, 8, Vector2(33, 41), 40, Vector2(35, 40), 40, ""],
			[6.4, "crate", 24, -22, Vector2(33, 42), 40, Vector2(35, 41), 40, ""],
			[8.6, "crate", 24, -24, Vector2(33, 42), 40, Vector2(35, 41), 40, ""],
			[10.0, "crate", 30, 8, Vector2(33, 41), 40, Vector2(35, 40), 40, ""],
		],
		[ # a mug of something hot
			[0.0, "crate", 10, 8, Vector2(24, 51), 0, Vector2(27, 49), 0, "mug"],
			[3.4, "crate", 11, 10, Vector2(24, 51), 0, Vector2(27, 49), 0, "mug"],
			[4.6, "crate", 4, -4, Vector2(17, 81), -20, Vector2(20, 78), -20, "mug"],
			[5.8, "crate", 2, -10, Vector2(17, 83), -35, Vector2(20, 80), -35, "mug"],
			[7.0, "crate", 10, 6, Vector2(24, 51), 0, Vector2(27, 49), 0, "mug"],
			[11.0, "crate", 10, 8, Vector2(24, 51), 0, Vector2(27, 49), 0, "mug"],
		],
		[ # the face in the hands
			[0.0, "crate", 36, 14, Vector2(30, 68), -80, Vector2(33, 66), -80, ""],
			[4.0, "crate", 38, 16, Vector2(31, 67), -80, Vector2(34, 65), -80, ""],
			[7.0, "crate", 36, 14, Vector2(30, 68), -80, Vector2(33, 66), -80, ""],
			[8.4, "crate", 22, -8, Vector2(30, 43), 20, Vector2(33, 42), 20, ""],
			[11.4, "crate", 22, -10, Vector2(30, 43), 20, Vector2(33, 42), 20, ""],
			[13.0, "crate", 36, 14, Vector2(30, 68), -80, Vector2(33, 66), -80, ""],
		],
	],
	"cot": [
		[ # hands on the knees, looks round
			[0.0, "cot", 8, 6, Vector2(22, 48), 25, Vector2(25, 48), 25, ""],
			[3.0, "cot", 9, 8, Vector2(22, 48), 25, Vector2(25, 48), 25, ""],
			[4.0, "cot", 5, -12, Vector2(21, 49), 25, Vector2(25, 48), 25, ""],
			[6.6, "cot", 5, -13, Vector2(21, 49), 25, Vector2(25, 48), 25, ""],
			[8.0, "cot", 26, 14, Vector2(27, 45), 45, Vector2(31, 44), 45, ""],
			[11.6, "cot", 27, 16, Vector2(27, 45), 45, Vector2(31, 44), 45, ""],
			[13.0, "cot", 8, 6, Vector2(22, 48), 25, Vector2(25, 48), 25, ""],
		],
	],
	"hugs": [
		[ # rocks a little
			[0.0, "hugs", 14, 14, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[1.5, "hugs", 20, 17, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[3.0, "hugs", 14, 14, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[4.5, "hugs", 20, 17, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[6.0, "hugs", 14, 14, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[7.4, "hugs", 12, -14, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[10.2, "hugs", 12, -16, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
			[11.6, "hugs", 14, 14, Vector2(24, 24), 40, Vector2(26, 21), 60, ""],
		],
		[ # the forehead on the knees
			[0.0, "hugs", 27, 30, Vector2(25, 22), 50, Vector2(27, 19), 60, ""],
			[2.4, "hugs", 29, 32, Vector2(25, 22), 50, Vector2(27, 19), 60, ""],
			[4.8, "hugs", 27, 30, Vector2(25, 22), 50, Vector2(27, 19), 60, ""],
		],
	],
	"wall": [
		[ # leans on the pack, one arm over the knee
			[0.0, "legs_out", -16, 12, Vector2(12, 11), 20, Vector2(20, 36), 50, ""],
			[3.2, "legs_out", -15, 14, Vector2(12, 11), 20, Vector2(20, 36), 50, ""],
			[6.4, "legs_out", -16, 12, Vector2(12, 11), 20, Vector2(20, 36), 50, ""],
			[7.6, "legs_out", -18, -6, Vector2(12, 11), 20, Vector2(20, 37), 30, ""],
			[10.6, "legs_out", -18, -8, Vector2(12, 11), 20, Vector2(20, 37), 60, ""],
			[12.0, "legs_out", -16, 12, Vector2(12, 11), 20, Vector2(20, 36), 50, ""],
		],
	],
	"stands": [
		[ # arms crossed, from one foot to the other
			[0.0, "stands", 0, 4, Vector2(13, 90), -20, Vector2(14, 86), 165, ""],
			[3.6, "stands", 1, 6, Vector2(13, 90), -20, Vector2(14, 86), 165, ""],
			[4.6, "leg_ahead", -2, 0, Vector2(12, 90), -20, Vector2(13, 86), 165, ""],
			[8.6, "leg_ahead", -1, -4, Vector2(12, 90), -20, Vector2(13, 86), 165, ""],
			[9.6, "stands", 0, 4, Vector2(13, 90), -20, Vector2(14, 86), 165, ""],
		],
		[ # rubs the arms, it is cold
			[0.0, "stands", 5, 10, Vector2(13, 88), -40, Vector2(9, 84), 150, ""],
			[0.7, "stands", 5, 10, Vector2(13, 82), -40, Vector2(9, 90), 150, ""],
			[1.4, "stands", 5, 10, Vector2(13, 88), -40, Vector2(9, 84), 150, ""],
			[2.1, "stands", 5, 10, Vector2(13, 82), -40, Vector2(9, 90), 150, ""],
			[2.8, "stands", 5, 10, Vector2(13, 88), -40, Vector2(9, 84), 150, ""],
			[6.8, "leg_ahead", 2, 2, Vector2(13, 86), -40, Vector2(10, 86), 150, ""],
			[8.0, "stands", 5, 10, Vector2(13, 88), -40, Vector2(9, 84), 150, ""],
		],
	],
	"warms": [
		[ # palms to the fire
			[0.0, "stands", 7, 8, Vector2(27, 78), -15, Vector2(30, 76), -15, ""],
			[2.6, "stands", 8, 8, Vector2(28, 77), -25, Vector2(31, 75), -5, ""],
			[5.2, "stands", 7, 8, Vector2(27, 78), -15, Vector2(30, 76), -15, ""],
			[5.8, "stands", 5, 10, Vector2(21, 80), 10, Vector2(20, 78), -20, ""],
			[6.3, "stands", 5, 10, Vector2(19, 78), -20, Vector2(22, 80), 10, ""],
			[6.8, "stands", 5, 10, Vector2(21, 80), 10, Vector2(20, 78), -20, ""],
			[7.8, "stands", 7, 8, Vector2(27, 78), -15, Vector2(30, 76), -15, ""],
		],
	],
	"seat": [ # on the edge of a bed, a steel chair or a bench, see `high`: the hands are where they would be on a crate
		[ # props up on both hands behind, then leans ahead and rubs the hands
			[0.0, "crate", -9, 8, Vector2(-9, 31), 60, Vector2(-5, 32), 70, ""],
			[3.6, "crate", -11, -8, Vector2(-9, 31), 60, Vector2(-5, 32), 70, ""],
			[6.4, "crate", -8, 6, Vector2(-9, 31), 60, Vector2(-5, 32), 70, ""],
			[7.8, "crate", 24, 8, Vector2(31, 42), 40, Vector2(33, 41), 40, ""],
			[8.4, "crate", 24, 10, Vector2(35, 44), 20, Vector2(31, 42), 50, ""],
			[9.0, "crate", 25, 10, Vector2(30, 42), 50, Vector2(35, 44), 20, ""],
			[9.6, "crate", 24, 10, Vector2(35, 44), 20, Vector2(31, 42), 50, ""],
			[10.2, "crate", 25, 10, Vector2(30, 42), 50, Vector2(35, 44), 20, ""],
			[11.2, "crate", 22, 4, Vector2(31, 42), 40, Vector2(33, 41), 40, ""],
			[14.0, "crate", 20, -12, Vector2(31, 42), 40, Vector2(33, 41), 40, ""],
			[16.0, "crate", -9, 8, Vector2(-9, 31), 60, Vector2(-5, 32), 70, ""],
		],
		[ # an arm across the lap, wipes the face, looks round
			[0.0, "crate", 9, 10, Vector2(20, 47), 10, Vector2(25, 46), 20, ""],
			[3.2, "crate", 12, 16, Vector2(22, 46), 15, Vector2(25, 46), 20, ""],
			[4.4, "crate", 17, 20, Vector2(22, 80), -80, Vector2(29, 42), 40, ""],
			[5.0, "crate", 17, 24, Vector2(24, 75), -70, Vector2(29, 42), 40, ""],
			[5.6, "crate", 17, 20, Vector2(22, 81), -85, Vector2(29, 42), 40, ""],
			[6.8, "crate", 9, 2, Vector2(26, 46), 25, Vector2(20, 46), 5, ""],
			[9.6, "crate", 4, -14, Vector2(26, 46), 25, Vector2(18, 47), 5, ""],
			[12.0, "crate", 9, 10, Vector2(20, 47), 10, Vector2(25, 46), 20, ""],
		],
		[ # hands between the knees, sits up, one hand goes over the other forearm
			[0.0, "crate", 18, 12, Vector2(28, 43), 40, Vector2(31, 42), 40, ""],
			[3.6, "crate", 21, 16, Vector2(28, 43), 45, Vector2(31, 42), 45, ""],
			[5.4, "crate", 6, -8, Vector2(16, 47), 5, Vector2(24, 46), 20, ""],
			[8.0, "crate", 3, -12, Vector2(15, 47), 5, Vector2(23, 46), 20, ""],
			[9.6, "crate", 12, 14, Vector2(24, 50), -10, Vector2(26, 46), 25, ""],
			[10.6, "crate", 12, 16, Vector2(18, 54), -15, Vector2(26, 46), 25, ""],
			[11.6, "crate", 12, 14, Vector2(25, 49), -10, Vector2(26, 46), 25, ""],
			[13.4, "crate", 18, 12, Vector2(28, 43), 40, Vector2(31, 42), 40, ""],
		],
	],
	"floor": [
		[ # leans back, one leg out, an arm over the other knee, which sways; wipes the brow
			[0.0, "one_knee", -13, 12, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
			[2.8, "knee_sways", -11, 15, Vector2(13, 12), 20, Vector2(26, 31), 70, ""],
			[5.0, "one_knee", -14, -2, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
			[7.6, "one_knee", -16, -9, Vector2(12, 12), 20, Vector2(24, 34), 50, ""],
			[9.4, "one_knee", -10, 14, Vector2(3, 61), -75, Vector2(24, 33), 60, ""],
			[10.2, "one_knee", -9, 18, Vector2(5, 56), -65, Vector2(24, 33), 60, ""],
			[11.8, "knee_sways", -13, 10, Vector2(15, 13), 15, Vector2(26, 31), 65, ""],
			[15.0, "one_knee", -13, 12, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
		],
		[ # leans back, knees up and both arms on them, the head goes back
			[0.0, "knees", -11, 14, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
			[3.0, "knees_sway", -9, 18, Vector2(23, 33), 45, Vector2(27, 34), 30, ""],
			[5.0, "knees", -14, -8, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
			[8.0, "knees", -15, -13, Vector2(22, 33), 30, Vector2(26, 34), 40, ""],
			[9.8, "knees_sway", -8, 16, Vector2(24, 33), 65, Vector2(22, 35), 20, ""],
			[13.0, "knees_sway", -10, 12, Vector2(24, 33), 70, Vector2(22, 35), 25, ""],
			[14.6, "knees", -11, 14, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
		],
		[ # leans back, both legs out and the hands in the lap, the feet tilt, then a knee comes up
			[0.0, "ankles", -15, 14, Vector2(13, 13), 20, Vector2(16, 14), 20, ""],
			[3.4, "ankles", -12, 20, Vector2(15, 13), 15, Vector2(17, 14), 15, ""],
			[5.2, "ankles", -17, -4, Vector2(12, 13), 20, Vector2(16, 14), 20, ""],
			[8.6, "ankles", -18, -9, Vector2(12, 13), 20, Vector2(16, 14), 20, ""],
			[10.4, "one_knee", -13, 12, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
			[14.4, "knee_sways", -12, 16, Vector2(14, 12), 20, Vector2(26, 31), 65, ""],
			[16.4, "ankles", -15, 14, Vector2(13, 13), 20, Vector2(16, 14), 20, ""],
		],
	],
	"leans": [ # against something behind them
		[ # leans back, one leg out, an arm over the other knee, which sways; wipes the brow
			[0.0, "one_knee", -13, 12, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
			[2.8, "knee_sways", -11, 15, Vector2(13, 12), 20, Vector2(26, 31), 70, ""],
			[5.0, "one_knee", -14, -2, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
			[7.6, "one_knee", -16, -9, Vector2(12, 12), 20, Vector2(24, 34), 50, ""],
			[9.4, "one_knee", -10, 14, Vector2(3, 61), -75, Vector2(24, 33), 60, ""],
			[10.2, "one_knee", -9, 18, Vector2(5, 56), -65, Vector2(24, 33), 60, ""],
			[11.8, "knee_sways", -13, 10, Vector2(15, 13), 15, Vector2(26, 31), 65, ""],
			[15.0, "one_knee", -13, 12, Vector2(12, 12), 20, Vector2(24, 33), 60, ""],
		],
		[ # leans back, knees up and both arms on them, the head goes back
			[0.0, "knees", -11, 14, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
			[3.0, "knees_sway", -9, 18, Vector2(23, 33), 45, Vector2(27, 34), 30, ""],
			[5.0, "knees", -14, -8, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
			[8.0, "knees", -15, -13, Vector2(22, 33), 30, Vector2(26, 34), 40, ""],
			[9.8, "knees_sway", -8, 16, Vector2(24, 33), 65, Vector2(22, 35), 20, ""],
			[13.0, "knees_sway", -10, 12, Vector2(24, 33), 70, Vector2(22, 35), 25, ""],
			[14.6, "knees", -11, 14, Vector2(22, 33), 35, Vector2(26, 34), 35, ""],
		],
	],
	"props": [ # on their feet, the back against a wall
		[ # arms crossed, a sole on the wall
			[0.0, "propped", -7, 12, Vector2(9, 87), -20, Vector2(10, 83), 165, ""],
			[3.8, "propped", -6, 16, Vector2(9, 87), -20, Vector2(10, 83), 165, ""],
			[5.0, "propped", -8, -4, Vector2(8, 88), -20, Vector2(9, 84), 165, ""],
			[8.4, "propped", -8, -8, Vector2(8, 88), -20, Vector2(9, 84), 165, ""],
			[9.8, "feet_ahead", -9, 6, Vector2(8, 87), -20, Vector2(9, 83), 165, ""],
			[14.0, "feet_ahead", -8, 14, Vector2(8, 87), -20, Vector2(9, 83), 165, ""],
			[15.6, "propped", -7, 12, Vector2(9, 87), -20, Vector2(10, 83), 165, ""],
		],
		[ # feet ahead, the arms hang, wipes the face, the head goes back
			[0.0, "feet_ahead", -10, 16, Vector2(3, 62), 80, Vector2(6, 62), 75, ""],
			[4.0, "feet_ahead", -9, 20, Vector2(3, 62), 80, Vector2(6, 62), 75, ""],
			[5.4, "feet_ahead", -7, 18, Vector2(7, 106), -85, Vector2(6, 62), 75, ""],
			[6.2, "feet_ahead", -7, 22, Vector2(9, 100), -75, Vector2(6, 62), 75, ""],
			[7.8, "propped", -10, -10, Vector2(4, 62), 80, Vector2(7, 63), 70, ""],
			[12.0, "propped", -10, -14, Vector2(4, 62), 80, Vector2(7, 63), 70, ""],
			[13.6, "feet_ahead", -10, 16, Vector2(3, 62), 80, Vector2(6, 62), 75, ""],
		],
	],
	"sad_seat": [[[0.0, "crate", 20, 26, Vector2(28, 42), 50, Vector2(31, 41), 50, ""], [4.0, "crate", 24, 31, Vector2(29, 41), 60, Vector2(31, 41), 50, ""], [8.0, "crate", 20, 26, Vector2(28, 42), 50, Vector2(31, 41), 50, ""]]],
	"sad_props": [[[0.0, "feet_ahead", -8, 32, Vector2(3, 62), 80, Vector2(6, 62), 75, ""], [3.0, "feet_ahead", -6, 37, Vector2(3, 61), 80, Vector2(6, 61), 75, ""], [6.4, "feet_ahead", -8, 32, Vector2(3, 62), 80, Vector2(6, 62), 75, ""]]],
	"sad_floor": [[[0.0, "knees", -9, 30, Vector2(20, 32), 50, Vector2(14, 13), 20, ""], [3.0, "knees_sway", -7, 35, Vector2(21, 31), 55, Vector2(14, 13), 20, ""], [6.4, "knees", -11, 26, Vector2(20, 32), 50, Vector2(14, 13), 20, ""], [9.6, "knees", -9, 30, Vector2(20, 32), 50, Vector2(14, 13), 20, ""]]],
	"sad_leans": [[[0.0, "knees", -9, 30, Vector2(20, 32), 50, Vector2(14, 13), 20, ""], [3.0, "knees_sway", -7, 35, Vector2(21, 31), 55, Vector2(14, 13), 20, ""], [6.4, "knees", -11, 26, Vector2(20, 32), 50, Vector2(14, 13), 20, ""], [9.6, "knees", -9, 30, Vector2(20, 32), 50, Vector2(14, 13), 20, ""]]],
	"tended": [ # leans back and holds still, looks at what is done, and away
		[
			[0.0, "one_knee", -12, 20, Vector2(12, 12), 20, Vector2(20, 30), 50, ""],
			[2.4, "one_knee", -10, 24, Vector2(12, 12), 20, Vector2(20, 30), 50, ""],
			[3.4, "knee_sways", -16, -4, Vector2(12, 12), 20, Vector2(22, 29), 60, ""],
			[5.2, "knee_sways", -17, -8, Vector2(12, 12), 20, Vector2(22, 29), 60, ""],
			[6.6, "one_knee", -12, 20, Vector2(12, 12), 20, Vector2(20, 30), 50, ""],
		],
	],
	"dozes_crate": [[[0.0, "crate", 32, 34, Vector2(27, 42), 40, Vector2(30, 41), 40, ""], [3.0, "crate", 34, 37, Vector2(27, 42), 40, Vector2(30, 41), 40, ""], [6.0, "crate", 32, 34, Vector2(27, 42), 40, Vector2(30, 41), 40, ""]]],
	"dozes_hugs": [[[0.0, "hugs", 27, 34, Vector2(25, 22), 50, Vector2(27, 19), 60, ""], [3.0, "hugs", 29, 36, Vector2(25, 22), 50, Vector2(27, 19), 60, ""], [6.0, "hugs", 27, 34, Vector2(25, 22), 50, Vector2(27, 19), 60, ""]]],
	"dozes_wall": [[[0.0, "legs_out", -18, 28, Vector2(12, 12), 20, Vector2(12, 14), 20, ""], [3.0, "legs_out", -16, 31, Vector2(12, 12), 20, Vector2(12, 14), 20, ""], [6.0, "legs_out", -18, 28, Vector2(12, 12), 20, Vector2(12, 14), 20, ""]]],
}
## Who sits on a blanket does it like those on the floor, and whoever has to stand sits down on the floor to doze.
const LIKE := {"blanket": "hugs", "dozes_stands": "dozes_hugs", "dozes_warms": "dozes_hugs"}
const ON_FEET := ["stands", "warms", "props", "sad_props"]
const ON_SEAT := ["crate", "cot", "dozes_crate", "seat", "sad_seat"]
## A seat of another height than a crate: the length of a thigh, and how high the hips are when it lies level.
const CRATE := 30.0
const THIGH := 25.0
const LEVEL := 27.4
## From one kind of motion to another in the same seat.
const CHANGES := 1.0
const MUG := [["kkkkkk..", "ksSsskk.", "ksSssk.k", "ksSssk.k", "ksSsskk.", "kkkkkk.."], Vector2(-1, 3)]
const INKS := {"k": Color("1a1d20"), "s": Color("7f888e"), "S": Color("b5bdc2")}

static var _mug: Texture2D

var _tool := Sprite2D.new()
## 0 as ever, 1 in the pose.
var _there := 0.0
var _kind := ""
var _wants := false
var _side := 1.0
var _time := 0.0
var _which := 0
## How high the seat below them is, for "seat".
var high := CRATE
var _was := {}
var _change := 1.0


## `who` decides which of several motions is theirs, and when they begin.
func _init(body: Sprite2D, who: int) -> void:
	super(body)
	if _mug == null:
		_mug = FolkArms._picture_from(MUG[0], INKS)
	_which = absi(who)
	_time = _which % 97 * 0.13
	_tool.texture = _mug
	_tool.centered = false
	_tool.offset = -MUG[1]
	_tool.visibility_layer = PixelRenderer.ART
	_tool.add_to_group("alive")
	holds.add_child(_tool)


## Settles down for one of MOTIONS or LIKE, or gets up for "".
func go(kind: String) -> void:
	kind = LIKE.get(kind, kind)
	_wants = kind != "" and (_kind in ["", kind] or _is_same_seat(kind))
	if _wants and _kind != kind:
		if _kind != "":
			_was = _moment_now()
			_change = 0.0
		_kind = kind


## Nobody gets up in between to go on in the same spot.
func _is_same_seat(kind: String) -> bool:
	return _seat_of(kind) == _seat_of(_kind)


static func _seat_of(kind: String) -> String:
	return kind.trim_prefix("dozes_").trim_prefix("sad_")


## Still down there, so nobody can walk yet.
func is_down() -> bool:
	return _there > 0.12 and not _kind in ON_FEET


func is_on() -> bool:
	return _wants or _there > 0.0


## Whoever sits stays turned to the same side until they are up again.
func keeps_to(side: float) -> float:
	if side != 0.0 and (_there <= 0.0 or _kind in ON_FEET and not _kind.ends_with("props")):
		_side = side
	return _side


## The chest, in the node that this is in.
func chest() -> Vector2:
	return position + _doll.chest * scale


func live(delta: float, seen := true, walks := false) -> void:
	_there = move_toward(_there, float(_wants), delta / (DOWN if _wants else (UP_AT_ONCE if walks else UP))) if seen else float(_wants)
	_change = minf(1.0, _change + delta / CHANGES)
	if _there > 0.0:
		_time += delta
	else:
		_kind = ""


## Draws them, see Surrender.show_on. False if there is nothing to draw.
func show_on(look: ArmedLook, about: Dictionary, key: String, side: float, ground: float, stains: Array[Vector3]) -> bool:
	if not is_on() or _kind == "":
		put_away()
		return false
	_dress(look)
	_doll.dress(about, key)
	var now := _moment_now()
	var down := smoothstep(0.0, 1.0, _there)
	_doll.bend(_on_the_way(down, now.pose))
	_bleed(stains)
	var shoulder := _doll.shoulder
	tilts = _doll.trunk_turn
	near = (HANGING[0] as Vector2).lerp(Vector2(now.near.x, -now.near.y) - shoulder, down)
	far = (HANGING[1] as Vector2).lerp(Vector2(now.far.x, -now.far.y) - shoulder, down)
	near_turn = lerp_angle(deg_to_rad(HANGING[2]), now.near_turn, down)
	far_turn = lerp_angle(deg_to_rad(HANGING[2]), now.far_turn, down)
	_put(shoulder, side, ground)
	_tool.visible = now.holds == "mug" and down > 0.9
	_tool.position = near.round()
	_tool.rotation = snappedf(near_turn, STEP)
	return true


## With the seat as high as it is, and on the way from another motion.
func _moment_now() -> Dictionary:
	var now := moment(_kind, _which, _time)
	if _kind.ends_with("seat"):
		var up := high - CRATE
		var bends := rad_to_deg(asin(clampf((high - LEVEL) / THIGH, -0.9, 0.95)))
		now.pose[Doll.THIGH] = bends - 90.0
		now.pose[Doll.FAR_THIGH] = bends - 84.0
		for hand: String in ["near", "far"]: # on the knees they stay, up at the head or beside the hips they move as those do
			now[hand].y += up * maxf(clampf((now[hand].y - 40.0) / 20.0, 0.0, 1.0), clampf(1.0 - now[hand].x / 10.0, 0.0, 1.0))
	if _change >= 1.0 or _was.is_empty():
		return now
	var part := smoothstep(0.0, 1.0, _change)
	for k in now.pose.size():
		now.pose[k] = lerpf(_was.pose[k], now.pose[k], part)
	for hand: String in ["near", "far"]:
		now[hand] = _was[hand].lerp(now[hand], part)
		now[hand + "_turn"] = lerp_angle(_was[hand + "_turn"], now[hand + "_turn"], part)
	return now


func _on_the_way(down: float, pose: Array) -> Array:
	if down >= 1.0:
		return pose
	var half: Array = BODIES.stands
	if not _kind in ON_FEET:
		half = HALF_SEAT if _kind in ON_SEAT else HALF_FLOOR
	var steps := [BODIES.stands, half, pose]
	if not _kind in ON_SEAT and not _kind in ON_FEET and maxf(pose[Doll.THIGH], pose[Doll.FAR_THIGH]) > -120.0: # first down, then the leg goes out
		steps.insert(2, BODIES.hugs)
	var at := down * (steps.size() - 1)
	var i := mini(int(at), steps.size() - 2)
	var bent := []
	for k in pose.size():
		bent.append(lerpf(steps[i][k], steps[i + 1][k], at - i))
	return bent


## {pose, near, near_turn, far, far_turn, holds} at a second of a motion.
static func moment(kind: String, which: int, time: float) -> Dictionary:
	var steps: Array = MOTIONS[kind][which % MOTIONS[kind].size()]
	time = fposmod(time, steps[-1][0])
	var i := 0
	while i < steps.size() - 2 and time >= steps[i + 1][0]:
		i += 1
	var one: Array = steps[i]
	var next: Array = steps[i + 1]
	var part := smoothstep(0.0, 1.0, inverse_lerp(one[0], next[0], time))
	var pose := []
	for k in BODIES.stands.size():
		pose.append(lerpf(BODIES[one[1]][k], BODIES[next[1]][k], part))
	var breath := sin(time * TAU / 3.2) * 1.2
	var trunk := lerpf(one[2], next[2], part) + breath
	pose[Doll.TRUNK] += trunk
	pose[Doll.HEAD] += trunk + lerpf(one[3], next[3], part) + sin(time * TAU / 5.3) * 1.5
	return {pose = pose, near = one[4].lerp(next[4], part), near_turn = deg_to_rad(lerpf(one[5], next[5], part)),
		far = one[6].lerp(next[6], part), far_turn = deg_to_rad(lerpf(one[7], next[7], part)), holds = one[8]}
