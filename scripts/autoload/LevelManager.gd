extends Node
## Data-driven 8-level 2D campaign manager with obstacle definitions, star scoring, and instant retry.

signal level_loaded(level_def: Dictionary)
signal shots_updated(shots_used: int, max_shots: int)
signal level_won(result: Dictionary)
signal level_lost(reason: String)

var levels: Array[Dictionary] = []
var current_index: int = 1
var shots_used: int = 0
var max_shots: int = 3
var bounces_this_level: int = 0
var _rewarded: bool = false

func _ready() -> void:
	_build_campaign()

func _build_campaign() -> void:
	# Arena bounds: Rect2(40, 96, 1200, 510) -> X: 40..1240, Y: 96..606
	levels = [
		{
			"id": "l1", "index": 1, "name": "First Throw", "distance_m": 25, "max_shots": 3,
			"hint": "Drag backwards from your stone, then release. Hit the target in 3 shots.",
			"stone_pos": Vector2(180, 350), "target_pos": Vector2(1080, 350),
			"blocks": [],
			"boosts": [], "sand": [], "ice": [], "water": [], "moving": [],
		},
		{
			"id": "l2", "index": 2, "name": "Wall Bank", "distance_m": 60, "max_shots": 3,
			"hint": "Direct shot is blocked! Bank your stone off the top wall.",
			"stone_pos": Vector2(170, 470), "target_pos": Vector2(1080, 470),
			"blocks": [
				{"rect": Rect2(560, 280, 140, 326), "angle_deg": 0.0},
			],
			"boosts": [], "sand": [], "ice": [], "water": [], "moving": [],
		},
		{
			"id": "l3", "index": 3, "name": "Power route", "distance_m": 100, "max_shots": 3,
			"hint": "Drag backwards from your stone, then release. Hit the target in 3 shots.",
			"stone_pos": Vector2(150, 480), "target_pos": Vector2(1110, 235),
			"blocks": [
				{"rect": Rect2(470, 290, 310, 316), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(415, 225), "size": Vector2(120, 68), "dir": Vector2.RIGHT, "power": 540.0},
			],
			"sand": [], "ice": [], "water": [], "moving": [],
		},
		{
			"id": "l4", "index": 4, "name": "Angled Ricochet", "distance_m": 140, "max_shots": 3,
			"hint": "Use the 45-degree angled bumper to redirect around the pillars!",
			"stone_pos": Vector2(160, 500), "target_pos": Vector2(1080, 500),
			"blocks": [
				{"rect": Rect2(460, 260, 120, 346), "angle_deg": 0.0},
				{"rect": Rect2(760, 96, 120, 290), "angle_deg": 0.0},
				{"rect": Rect2(240, 145, 170, 28), "angle_deg": -35.0},
			],
			"boosts": [], "sand": [], "ice": [], "water": [], "moving": [],
		},
		{
			"id": "l5", "index": 5, "name": "Sand & Ice", "distance_m": 180, "max_shots": 3,
			"hint": "Sand slows your stone down—glide across the ice lane instead!",
			"stone_pos": Vector2(140, 220), "target_pos": Vector2(1120, 480),
			"blocks": [
				{"rect": Rect2(560, 250, 90, 220), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(880, 175), "size": Vector2(120, 66), "dir": Vector2.DOWN, "power": 460.0},
			],
			"sand": [
				{"rect": Rect2(260, 390, 270, 190)},
			],
			"ice": [
				{"rect": Rect2(310, 120, 480, 105)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l6", "index": 6, "name": "Moving Gate", "distance_m": 220, "max_shots": 3,
			"hint": "Time your throw past the sliding gate and avoid the water pit!",
			"stone_pos": Vector2(150, 350), "target_pos": Vector2(1110, 350),
			"blocks": [],
			"boosts": [
				{"pos": Vector2(460, 350), "size": Vector2(115, 68), "dir": Vector2.RIGHT, "power": 480.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(570, 96, 140, 180)},
				{"rect": Rect2(570, 426, 140, 180)},
			],
			"moving": [
				{"start": Vector2(820, 220), "end": Vector2(820, 480), "size": Vector2(46, 145), "duration": 2.4},
			],
		},
		{
			"id": "l7", "index": 7, "name": "Double Boost Maze", "distance_m": 260, "max_shots": 3,
			"hint": "Chain both speed boosters through the S-corridor!",
			"stone_pos": Vector2(140, 175), "target_pos": Vector2(1120, 515),
			"blocks": [
				{"rect": Rect2(330, 96, 70, 355), "angle_deg": 0.0},
				{"rect": Rect2(760, 250, 70, 356), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(560, 520), "size": Vector2(125, 64), "dir": Vector2.RIGHT, "power": 520.0},
				{"pos": Vector2(610, 175), "size": Vector2(125, 64), "dir": Vector2.RIGHT, "power": 560.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(920, 96, 120, 260)},
			],
			"moving": [],
		},
		{
			"id": "l8", "index": 8, "name": "Grand Trick Shot", "distance_m": 320, "max_shots": 3,
			"hint": "Final challenge: bank, boost, dodge the gate, and sink the target!",
			"stone_pos": Vector2(140, 515), "target_pos": Vector2(1120, 180),
			"blocks": [
				{"rect": Rect2(420, 270, 110, 336), "angle_deg": 0.0},
				{"rect": Rect2(860, 300, 100, 306), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(650, 175), "size": Vector2(130, 66), "dir": Vector2.RIGHT, "power": 580.0},
			],
			"sand": [
				{"rect": Rect2(190, 140, 180, 130)},
			],
			"ice": [
				{"rect": Rect2(560, 280, 260, 120)},
			],
			"water": [
				{"rect": Rect2(640, 460, 180, 146)},
			],
			"moving": [
				{"start": Vector2(930, 140), "end": Vector2(930, 260), "size": Vector2(36, 95), "duration": 2.2},
			],
		},
		{
			"id": "l9", "index": 9, "name": "Triple Bank Gauntlet", "distance_m": 360, "max_shots": 3,
			"hint": "HARD: Bank off the angled bumper, hit both boosts, and slip past the gate!",
			"stone_pos": Vector2(130, 520), "target_pos": Vector2(1130, 175),
			"blocks": [
				{"rect": Rect2(310, 260, 65, 346), "angle_deg": 0.0},
				{"rect": Rect2(620, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(900, 280, 65, 326), "angle_deg": 0.0},
				{"rect": Rect2(430, 130, 140, 26), "angle_deg": 35.0},
			],
			"boosts": [
				{"pos": Vector2(490, 530), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 540.0},
				{"pos": Vector2(780, 200), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 520.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(730, 440, 130, 166)},
			],
			"moving": [
				{"start": Vector2(1015, 130), "end": Vector2(1015, 250), "size": Vector2(36, 95), "duration": 2.0},
			],
		},
		{
			"id": "l10", "index": 10, "name": "Frozen Slingshot", "distance_m": 400, "max_shots": 3,
			"hint": "Glide across the bottom ice lane into the upward booster!",
			"stone_pos": Vector2(140, 180), "target_pos": Vector2(1120, 180),
			"blocks": [
				{"rect": Rect2(540, 96, 120, 260), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(960, 460), "size": Vector2(110, 64), "dir": Vector2.UP, "power": 540.0},
			],
			"sand": [
				{"rect": Rect2(260, 130, 190, 110)},
			],
			"ice": [
				{"rect": Rect2(340, 420, 520, 110)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l11", "index": 11, "name": "Twin Gate Ricochet", "distance_m": 440, "max_shots": 3,
			"hint": "Thread both sliding gates and bank around the center pillar!",
			"stone_pos": Vector2(150, 350), "target_pos": Vector2(1120, 350),
			"blocks": [
				{"rect": Rect2(570, 240, 90, 220), "angle_deg": 0.0},
			],
			"boosts": [], "sand": [], "ice": [],
			"water": [
				{"rect": Rect2(550, 96, 130, 60)},
			],
			"moving": [
				{"start": Vector2(410, 130), "end": Vector2(410, 250), "size": Vector2(36, 95), "duration": 2.3},
				{"start": Vector2(830, 430), "end": Vector2(830, 570), "size": Vector2(36, 95), "duration": 2.3},
			],
		},
		{
			"id": "l12", "index": 12, "name": "Volcanic Labyrinth", "distance_m": 480, "max_shots": 3,
			"hint": "HARD: Chain the S-maze boosts, dodge the water, and beat the fast gate!",
			"stone_pos": Vector2(130, 165), "target_pos": Vector2(1130, 515),
			"blocks": [
				{"rect": Rect2(300, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(590, 240, 65, 366), "angle_deg": 0.0},
				{"rect": Rect2(870, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(410, 540, 150, 26), "angle_deg": -30.0},
			],
			"boosts": [
				{"pos": Vector2(470, 175), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 540.0},
				{"pos": Vector2(745, 515), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 560.0},
			],
			"sand": [
				{"rect": Rect2(140, 320, 140, 140)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(955, 96, 130, 230)},
			],
			"moving": [
				{"start": Vector2(1010, 380), "end": Vector2(1010, 560), "size": Vector2(36, 95), "duration": 1.9},
			],
		},
		{
			"id": "l13", "index": 13, "name": "Master Trick Shot", "distance_m": 520, "max_shots": 3,
			"hint": "Ride the ice lane into the upward booster and sink the final target!",
			"stone_pos": Vector2(140, 515), "target_pos": Vector2(1120, 175),
			"blocks": [
				{"rect": Rect2(450, 270, 100, 336), "angle_deg": 0.0},
				{"rect": Rect2(780, 96, 100, 280), "angle_deg": 0.0},
				{"rect": Rect2(240, 140, 160, 28), "angle_deg": -35.0},
			],
			"boosts": [
				{"pos": Vector2(960, 480), "size": Vector2(115, 64), "dir": Vector2.UP, "power": 580.0},
			],
			"sand": [],
			"ice": [
				{"rect": Rect2(570, 440, 220, 130)},
			],
			"water": [
				{"rect": Rect2(580, 96, 150, 140)},
			],
			"moving": [],
		},
		{
			"id": "l14", "index": 14, "name": "Ricochet Corridor", "distance_m": 560, "max_shots": 3,
			"hint": "Use both angled bumpers to zip across the ice corridor!",
			"stone_pos": Vector2(140, 170), "target_pos": Vector2(1120, 520),
			"blocks": [
				{"rect": Rect2(550, 96, 70, 290), "angle_deg": 0.0},
				{"rect": Rect2(350, 530, 150, 26), "angle_deg": -35.0},
				{"rect": Rect2(760, 130, 150, 26), "angle_deg": 35.0},
			],
			"boosts": [],
			"sand": [],
			"ice": [
				{"rect": Rect2(640, 290, 240, 130)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l15", "index": 15, "name": "Twin Boost Inferno", "distance_m": 600, "max_shots": 3,
			"hint": "HARD: Thread the maze, chain both boosts, and beat the fast gate!",
			"stone_pos": Vector2(130, 510), "target_pos": Vector2(1130, 170),
			"blocks": [
				{"rect": Rect2(310, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(600, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(880, 260, 65, 346), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(465, 525), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 550.0},
				{"pos": Vector2(1040, 480), "size": Vector2(90, 68), "dir": Vector2.UP, "power": 580.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(710, 430, 140, 176)},
			],
			"moving": [
				{"start": Vector2(740, 130), "end": Vector2(740, 280), "size": Vector2(36, 95), "duration": 1.85},
			],
		},
		{
			"id": "l16", "index": 16, "name": "Sandtrap Alley", "distance_m": 640, "max_shots": 3,
			"hint": "Avoid the center sand traps—skim the outer ice lanes!",
			"stone_pos": Vector2(140, 350), "target_pos": Vector2(1120, 350),
			"blocks": [
				{"rect": Rect2(460, 250, 80, 200), "angle_deg": 0.0},
				{"rect": Rect2(760, 250, 80, 200), "angle_deg": 0.0},
			],
			"boosts": [],
			"sand": [
				{"rect": Rect2(260, 260, 170, 180)},
				{"rect": Rect2(565, 260, 170, 180)},
			],
			"ice": [
				{"rect": Rect2(360, 115, 520, 95)},
				{"rect": Rect2(360, 495, 520, 95)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l17", "index": 17, "name": "Pendulum Alley", "distance_m": 680, "max_shots": 3,
			"hint": "Time the twin gates and ride the angled boost!",
			"stone_pos": Vector2(140, 200), "target_pos": Vector2(1120, 500),
			"blocks": [
				{"rect": Rect2(640, 96, 80, 260), "angle_deg": 0.0},
				{"rect": Rect2(280, 520, 150, 26), "angle_deg": -28.0},
			],
			"boosts": [
				{"pos": Vector2(820, 480), "size": Vector2(115, 62), "dir": Vector2.RIGHT, "power": 540.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(440, 96, 150, 120)},
			],
			"moving": [
				{"start": Vector2(410, 270), "end": Vector2(410, 480), "size": Vector2(36, 95), "duration": 2.2},
				{"start": Vector2(960, 250), "end": Vector2(960, 520), "size": Vector2(36, 95), "duration": 2.0},
			],
		},
		{
			"id": "l18", "index": 18, "name": "Crystal Gauntlet", "distance_m": 720, "max_shots": 3,
			"hint": "HARD: Dive through the ice U-turn, boost up, and dodge the water & gate!",
			"stone_pos": Vector2(130, 175), "target_pos": Vector2(1130, 175),
			"blocks": [
				{"rect": Rect2(320, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(610, 240, 65, 366), "angle_deg": 0.0},
				{"rect": Rect2(880, 96, 65, 340), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(1040, 490), "size": Vector2(95, 68), "dir": Vector2.UP, "power": 600.0},
			],
			"sand": [],
			"ice": [
				{"rect": Rect2(395, 485, 200, 100)},
			],
			"water": [
				{"rect": Rect2(710, 96, 130, 90)},
			],
			"moving": [
				{"start": Vector2(1010, 140), "end": Vector2(1010, 310), "size": Vector2(36, 90), "duration": 1.8},
			],
		},
		{
			"id": "l19", "index": 19, "name": "Crossfire Boost", "distance_m": 760, "max_shots": 3,
			"hint": "Bank off the top bumper into the speed pad!",
			"stone_pos": Vector2(140, 515), "target_pos": Vector2(1120, 515),
			"blocks": [
				{"rect": Rect2(560, 290, 100, 316), "angle_deg": 0.0},
				{"rect": Rect2(360, 130, 150, 26), "angle_deg": 32.0},
			],
			"boosts": [
				{"pos": Vector2(760, 190), "size": Vector2(120, 64), "dir": Vector2.RIGHT, "power": 560.0},
			],
			"sand": [
				{"rect": Rect2(260, 440, 210, 130)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(920, 96, 140, 140)},
			],
			"moving": [],
		},
		{
			"id": "l20", "index": 20, "name": "Mirror Maze", "distance_m": 800, "max_shots": 3,
			"hint": "Bounce between the mirrored deflectors around the center block!",
			"stone_pos": Vector2(140, 350), "target_pos": Vector2(1120, 180),
			"blocks": [
				{"rect": Rect2(540, 230, 90, 240), "angle_deg": 0.0},
				{"rect": Rect2(310, 135, 145, 26), "angle_deg": -35.0},
				{"rect": Rect2(740, 535, 145, 26), "angle_deg": -35.0},
			],
			"boosts": [],
			"sand": [],
			"ice": [
				{"rect": Rect2(840, 130, 190, 120)},
			],
			"water": [],
			"moving": [
				{"start": Vector2(960, 280), "end": Vector2(960, 520), "size": Vector2(36, 95), "duration": 2.1},
			],
		},
		{
			"id": "l21", "index": 21, "name": "Obsidian Crucible", "distance_m": 840, "max_shots": 3,
			"hint": "HARD: Master the double S-maze, sand, water, and rapid gate!",
			"stone_pos": Vector2(130, 520), "target_pos": Vector2(1130, 520),
			"blocks": [
				{"rect": Rect2(300, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(580, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(860, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(400, 130, 140, 26), "angle_deg": 35.0},
			],
			"boosts": [
				{"pos": Vector2(460, 520), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 560.0},
				{"pos": Vector2(740, 180), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 560.0},
			],
			"sand": [
				{"rect": Rect2(950, 280, 130, 120)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(680, 440, 140, 166)},
			],
			"moving": [
				{"start": Vector2(1020, 130), "end": Vector2(1020, 260), "size": Vector2(36, 90), "duration": 1.75},
			],
		},
		{
			"id": "l22", "index": 22, "name": "Slipstream Canyon", "distance_m": 880, "max_shots": 3,
			"hint": "Ride the ice canyon, avoid both water pools, and bank to the target!",
			"stone_pos": Vector2(140, 170), "target_pos": Vector2(1120, 350),
			"blocks": [
				{"rect": Rect2(620, 96, 80, 250), "angle_deg": 0.0},
				{"rect": Rect2(920, 525, 145, 26), "angle_deg": -35.0},
			],
			"boosts": [
				{"pos": Vector2(460, 490), "size": Vector2(120, 62), "dir": Vector2.RIGHT, "power": 560.0},
			],
			"sand": [],
			"ice": [
				{"rect": Rect2(280, 430, 540, 120)},
			],
			"water": [
				{"rect": Rect2(360, 96, 150, 130)},
				{"rect": Rect2(740, 96, 140, 130)},
			],
			"moving": [],
		},
		{
			"id": "l23", "index": 23, "name": "Grandmaster Finale", "distance_m": 950, "max_shots": 3,
			"hint": "HARD: Ultimate test—bank, boost, glide, and beat both moving gates!",
			"stone_pos": Vector2(130, 515), "target_pos": Vector2(1130, 175),
			"blocks": [
				{"rect": Rect2(300, 260, 65, 346), "angle_deg": 0.0},
				{"rect": Rect2(590, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(870, 260, 65, 346), "angle_deg": 0.0},
				{"rect": Rect2(200, 135, 145, 26), "angle_deg": -35.0},
			],
			"boosts": [
				{"pos": Vector2(465, 520), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 580.0},
				{"pos": Vector2(745, 180), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 580.0},
			],
			"sand": [
				{"rect": Rect2(140, 280, 130, 120)},
			],
			"ice": [
				{"rect": Rect2(665, 290, 180, 110)},
			],
			"water": [
				{"rect": Rect2(685, 445, 145, 161)},
				{"rect": Rect2(960, 445, 145, 161)},
			],
			"moving": [
				{"start": Vector2(450, 130), "end": Vector2(450, 260), "size": Vector2(36, 88), "duration": 1.9},
				{"start": Vector2(1015, 130), "end": Vector2(1015, 265), "size": Vector2(36, 88), "duration": 1.75},
			],
		},
		{
			"id": "l24", "index": 24, "name": "Magma Ricochet", "distance_m": 1000, "max_shots": 3,
			"hint": "HARD: Bank off both deflectors, chain the boosts, and beat the fast gate!",
			"stone_pos": Vector2(130, 170), "target_pos": Vector2(1130, 515),
			"blocks": [
				{"rect": Rect2(310, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(600, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(880, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(415, 535, 145, 26), "angle_deg": -35.0},
				{"rect": Rect2(710, 135, 145, 26), "angle_deg": 35.0},
			],
			"boosts": [
				{"pos": Vector2(470, 175), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 560.0},
				{"pos": Vector2(750, 515), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 580.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(970, 96, 130, 220)},
			],
			"moving": [
				{"start": Vector2(1015, 360), "end": Vector2(1015, 550), "size": Vector2(36, 90), "duration": 1.75},
			],
		},
		{
			"id": "l25", "index": 25, "name": "Glacier Express", "distance_m": 1040, "max_shots": 3,
			"hint": "Glide across the ice highway into the upward boost!",
			"stone_pos": Vector2(140, 515), "target_pos": Vector2(1120, 180),
			"blocks": [
				{"rect": Rect2(560, 96, 90, 290), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(980, 480), "size": Vector2(110, 64), "dir": Vector2.UP, "power": 580.0},
			],
			"sand": [
				{"rect": Rect2(260, 260, 190, 130)},
			],
			"ice": [
				{"rect": Rect2(320, 445, 540, 115)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l26", "index": 26, "name": "Triple Gateways", "distance_m": 1080, "max_shots": 3,
			"hint": "Time your shot through all three sliding gates!",
			"stone_pos": Vector2(140, 350), "target_pos": Vector2(1120, 350),
			"blocks": [], "boosts": [], "sand": [], "ice": [],
			"water": [
				{"rect": Rect2(520, 96, 260, 105)},
				{"rect": Rect2(520, 501, 260, 105)},
			],
			"moving": [
				{"start": Vector2(400, 220), "end": Vector2(400, 480), "size": Vector2(36, 100), "duration": 2.3},
				{"start": Vector2(650, 470), "end": Vector2(650, 230), "size": Vector2(36, 100), "duration": 2.0},
				{"start": Vector2(900, 220), "end": Vector2(900, 480), "size": Vector2(36, 100), "duration": 1.85},
			],
		},
		{
			"id": "l27", "index": 27, "name": "Titan Fortress", "distance_m": 1120, "max_shots": 3,
			"hint": "HARD: Navigate the fortress walls, sand, water, and rapid gate!",
			"stone_pos": Vector2(130, 520), "target_pos": Vector2(1130, 175),
			"blocks": [
				{"rect": Rect2(305, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(590, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(875, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(410, 130, 140, 26), "angle_deg": 35.0},
			],
			"boosts": [
				{"pos": Vector2(465, 520), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 570.0},
				{"pos": Vector2(745, 185), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 570.0},
			],
			"sand": [
				{"rect": Rect2(955, 390, 140, 130)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(685, 440, 150, 166)},
			],
			"moving": [
				{"start": Vector2(1015, 130), "end": Vector2(1015, 290), "size": Vector2(36, 90), "duration": 1.7},
			],
		},
		{
			"id": "l28", "index": 28, "name": "Bumper Pinball", "distance_m": 1160, "max_shots": 3,
			"hint": "Ricochet across the angled bumpers around the center block!",
			"stone_pos": Vector2(140, 180), "target_pos": Vector2(1120, 180),
			"blocks": [
				{"rect": Rect2(550, 96, 100, 280), "angle_deg": 0.0},
				{"rect": Rect2(290, 520, 150, 26), "angle_deg": -35.0},
				{"rect": Rect2(780, 520, 150, 26), "angle_deg": 35.0},
			],
			"boosts": [], "sand": [],
			"ice": [
				{"rect": Rect2(460, 440, 260, 120)},
			],
			"water": [], "moving": [],
		},
		{
			"id": "l29", "index": 29, "name": "Oasis Mirage", "distance_m": 1200, "max_shots": 3,
			"hint": "Avoid the twin oasis pools and boost across the top ice lane!",
			"stone_pos": Vector2(140, 510), "target_pos": Vector2(1120, 510),
			"blocks": [
				{"rect": Rect2(550, 310, 110, 296), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(760, 180), "size": Vector2(120, 62), "dir": Vector2.RIGHT, "power": 570.0},
			],
			"sand": [
				{"rect": Rect2(270, 430, 190, 135)},
			],
			"ice": [
				{"rect": Rect2(370, 125, 310, 105)},
			],
			"water": [
				{"rect": Rect2(920, 96, 140, 180)},
			],
			"moving": [],
		},
		{
			"id": "l30", "index": 30, "name": "Abyssal Reactor", "distance_m": 1250, "max_shots": 3,
			"hint": "HARD: Deep U-turn maze with dual gates, sand, and water!",
			"stone_pos": Vector2(130, 170), "target_pos": Vector2(1130, 170),
			"blocks": [
				{"rect": Rect2(310, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(595, 245, 65, 361), "angle_deg": 0.0},
				{"rect": Rect2(880, 96, 65, 340), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(465, 515), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 580.0},
				{"pos": Vector2(1040, 485), "size": Vector2(95, 66), "dir": Vector2.UP, "power": 610.0},
			],
			"sand": [
				{"rect": Rect2(140, 320, 140, 120)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(710, 96, 130, 100)},
			],
			"moving": [
				{"start": Vector2(455, 130), "end": Vector2(455, 270), "size": Vector2(36, 90), "duration": 1.85},
				{"start": Vector2(1015, 135), "end": Vector2(1015, 295), "size": Vector2(36, 90), "duration": 1.7},
			],
		},
		{
			"id": "l31", "index": 31, "name": "Frostbite Bank", "distance_m": 1300, "max_shots": 3,
			"hint": "Slide across the ice and bank past the moving gate!",
			"stone_pos": Vector2(140, 350), "target_pos": Vector2(1120, 515),
			"blocks": [
				{"rect": Rect2(600, 260, 85, 346), "angle_deg": 0.0},
				{"rect": Rect2(830, 135, 150, 26), "angle_deg": 35.0},
			],
			"boosts": [], "sand": [],
			"ice": [
				{"rect": Rect2(290, 125, 350, 110)},
			],
			"water": [
				{"rect": Rect2(360, 430, 170, 176)},
			],
			"moving": [
				{"start": Vector2(980, 250), "end": Vector2(980, 490), "size": Vector2(36, 95), "duration": 2.0},
			],
		},
		{
			"id": "l32", "index": 32, "name": "Nitro Chicane", "distance_m": 1350, "max_shots": 3,
			"hint": "Chain the right and downward boosts through the chicane!",
			"stone_pos": Vector2(140, 175), "target_pos": Vector2(1120, 515),
			"blocks": [
				{"rect": Rect2(440, 250, 80, 356), "angle_deg": 0.0},
				{"rect": Rect2(760, 96, 80, 300), "angle_deg": 0.0},
			],
			"boosts": [
				{"pos": Vector2(580, 175), "size": Vector2(115, 62), "dir": Vector2.RIGHT, "power": 570.0},
				{"pos": Vector2(980, 230), "size": Vector2(95, 66), "dir": Vector2.DOWN, "power": 570.0},
			],
			"sand": [], "ice": [],
			"water": [
				{"rect": Rect2(560, 440, 160, 166)},
			],
			"moving": [],
		},
		{
			"id": "l33", "index": 33, "name": "Quantum Gauntlet", "distance_m": 1400, "max_shots": 3,
			"hint": "HARD: Precision bank, double boost, sand, water, and twin fast gates!",
			"stone_pos": Vector2(130, 515), "target_pos": Vector2(1130, 515),
			"blocks": [
				{"rect": Rect2(300, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(585, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(870, 250, 65, 356), "angle_deg": 0.0},
				{"rect": Rect2(400, 130, 145, 26), "angle_deg": 35.0},
			],
			"boosts": [
				{"pos": Vector2(460, 520), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 580.0},
				{"pos": Vector2(740, 180), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": 580.0},
			],
			"sand": [
				{"rect": Rect2(955, 290, 130, 115)},
			],
			"ice": [],
			"water": [
				{"rect": Rect2(680, 445, 145, 161)},
			],
			"moving": [
				{"start": Vector2(450, 130), "end": Vector2(450, 260), "size": Vector2(36, 88), "duration": 1.8},
				{"start": Vector2(1015, 130), "end": Vector2(1015, 265), "size": Vector2(36, 88), "duration": 1.65},
			],
		},
		{
			"id": "l34", "index": 34, "name": "Emerald Precision", "distance_m": 1450, "max_shots": 3,
			"hint": "Thread the center block using the ice strip and corner deflector!",
			"stone_pos": Vector2(140, 180), "target_pos": Vector2(1120, 350),
			"blocks": [
				{"rect": Rect2(540, 230, 90, 240), "angle_deg": 0.0},
				{"rect": Rect2(860, 525, 150, 26), "angle_deg": -35.0},
			],
			"boosts": [], "sand": [],
			"ice": [
				{"rect": Rect2(310, 470, 420, 100)},
			],
			"water": [
				{"rect": Rect2(520, 96, 130, 80)},
			],
			"moving": [
				{"start": Vector2(960, 140), "end": Vector2(960, 390), "size": Vector2(36, 95), "duration": 1.9},
			],
		},
		{
			"id": "l35", "index": 35, "name": "Apex Champion", "distance_m": 1500, "max_shots": 3,
			"hint": "HARD: Final 35th challenge—master every breaker in the arena!",
			"stone_pos": Vector2(130, 515), "target_pos": Vector2(1130, 175),
			"blocks": [
				{"rect": Rect2(300, 260, 65, 346), "angle_deg": 0.0},
				{"rect": Rect2(590, 96, 65, 340), "angle_deg": 0.0},
				{"rect": Rect2(870, 260, 65, 346), "angle_deg": 0.0},
				{"rect": Rect2(200, 135, 145, 26), "angle_deg": -35.0},
			],
			"boosts": [
				{"pos": Vector2(465, 520), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 600.0},
				{"pos": Vector2(745, 180), "size": Vector2(110, 58), "dir": Vector2.RIGHT, "power": 600.0},
			],
			"sand": [
				{"rect": Rect2(140, 280, 130, 120)},
			],
			"ice": [
				{"rect": Rect2(665, 290, 180, 110)},
			],
			"water": [
				{"rect": Rect2(685, 445, 145, 161)},
				{"rect": Rect2(960, 445, 145, 161)},
			],
			"moving": [
				{"start": Vector2(450, 130), "end": Vector2(450, 260), "size": Vector2(36, 88), "duration": 1.75},
				{"start": Vector2(1015, 130), "end": Vector2(1015, 265), "size": Vector2(36, 88), "duration": 1.6},
			],
		},
	]
	_append_levels_36_to_70()

func _append_levels_36_to_70() -> void:
	var names := [
		"Crystal Corridor", "Lava Switchback", "Frozen Split", "Pendulum Crossing", "Reverse Ricochet",
		"Nitro Turn", "Crossfire Vault", "Emerald S-Bend", "Magma Chute", "Glacier Rush",
		"Twin Sentinel", "Mirror Return", "Turbo Chicane", "Obsidian Cross", "Prism Gauntlet",
		"Sandstorm Alley", "Iceberg Drift", "Triple Barrier", "Vortex Bank", "Spark Highway",
		"Cavern Labyrinth", "Shattered Bridge", "Frostbite Run", "Gatekeeper Trial", "Backward Spin",
		"Jetstream Drop", "Fortress Core", "Solar Deflector", "Tidal Maze", "Apex Reactor",
		"Diamond Ricochet", "Inferno Slalom", "Quantum Shift", "Celestial Vault", "Legend of StoneShot",
	]
	for idx in range(36, 71):
		var offset := idx - 36
		var is_hard := (idx % 3 == 0) or (idx == 70)
		var arch := offset % 7
		var dist := 1540 + offset * 40
		var lname: String = names[offset]
		var spd_boost := 560.0 + float((offset % 4) * 20)
		var gate_dur := maxf(1.45, 2.05 - float(offset) * 0.014)

		var def: Dictionary = {
			"id": "l%d" % idx,
			"index": idx,
			"name": lname,
			"distance_m": dist,
			"max_shots": 3,
			"hint": "",
			"stone_pos": Vector2(140, 510),
			"target_pos": Vector2(1120, 180),
			"blocks": [],
			"boosts": [],
			"sand": [],
			"ice": [],
			"water": [],
			"moving": [],
		}

		if is_hard:
			# Hard multi-breaker S-maze / gauntlet
			var flip := (idx % 2 == 0)
			def["stone_pos"] = Vector2(130, 175 if flip else 515)
			def["target_pos"] = Vector2(1130, 515 if flip else 175)
			def["blocks"] = [
				{"rect": Rect2(300, 96 if flip else 255, 65, 345), "angle_deg": 0.0},
				{"rect": Rect2(590, 250 if flip else 96, 65, 345), "angle_deg": 0.0},
				{"rect": Rect2(875, 96 if flip else 255, 65, 345), "angle_deg": 0.0},
				{"rect": Rect2(415, 535 if flip else 135, 145, 26), "angle_deg": -35.0 if flip else 35.0},
			]
			def["boosts"] = [
				{"pos": Vector2(465, 180 if flip else 520), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": spd_boost},
				{"pos": Vector2(745, 515 if flip else 185), "size": Vector2(105, 58), "dir": Vector2.RIGHT, "power": spd_boost + 20.0},
			]
			def["sand"] = [{"rect": Rect2(960, 280, 125, 110)}]
			def["ice"] = [{"rect": Rect2(665, 290, 175, 100)}]
			def["water"] = [{"rect": Rect2(685, 96 if flip else 450, 145, 140)}]
			def["moving"] = [
				{"start": Vector2(450, 130), "end": Vector2(450, 265), "size": Vector2(36, 88), "duration": gate_dur},
				{"start": Vector2(1015, 135 if flip else 360), "end": Vector2(1015, 290 if flip else 545), "size": Vector2(36, 88), "duration": gate_dur},
			]
			def["hint"] = "HARD: Chain both boosts, skim the ice, and time the fast gates!"
		else:
			match arch:
				0:
					def["stone_pos"] = Vector2(140, 175)
					def["target_pos"] = Vector2(1120, 515)
					def["blocks"] = [
						{"rect": Rect2(540, 96, 85, 275), "angle_deg": 0.0},
						{"rect": Rect2(330, 530, 150, 26), "angle_deg": -34.0},
						{"rect": Rect2(760, 135, 150, 26), "angle_deg": 34.0},
					]
					def["ice"] = [{"rect": Rect2(640, 290, 230, 125)}]
					def["water"] = [{"rect": Rect2(920, 96, 130, 130)}]
					def["hint"] = "Bank between the angled deflectors and glide across the ice!"
				2:
					def["stone_pos"] = Vector2(140, 350)
					def["target_pos"] = Vector2(1120, 350)
					def["blocks"] = [
						{"rect": Rect2(450, 245, 80, 210), "angle_deg": 0.0},
						{"rect": Rect2(760, 245, 80, 210), "angle_deg": 0.0},
					]
					def["sand"] = [{"rect": Rect2(560, 265, 170, 170)}]
					def["ice"] = [
						{"rect": Rect2(350, 115, 520, 90)},
						{"rect": Rect2(350, 495, 520, 90)},
					]
					def["boosts"] = [{"pos": Vector2(960, 170), "size": Vector2(110, 58), "dir": Vector2.DOWN, "power": 480.0}]
					def["hint"] = "Skip the center sand—ride an outer ice lane!"
				3:
					def["stone_pos"] = Vector2(140, 350)
					def["target_pos"] = Vector2(1120, 350)
					def["water"] = [
						{"rect": Rect2(520, 96, 250, 95)},
						{"rect": Rect2(520, 511, 250, 95)},
					]
					def["moving"] = [
						{"start": Vector2(400, 215), "end": Vector2(400, 485), "size": Vector2(36, 95), "duration": gate_dur + 0.35},
						{"start": Vector2(650, 480), "end": Vector2(650, 220), "size": Vector2(36, 95), "duration": gate_dur + 0.15},
						{"start": Vector2(900, 215), "end": Vector2(900, 485), "size": Vector2(36, 95), "duration": gate_dur},
					]
					def["hint"] = "Time your shot cleanly through all three moving gates!"
				4:
					# Reverse right-to-left layout!
					def["stone_pos"] = Vector2(1110, 505)
					def["target_pos"] = Vector2(145, 180)
					def["blocks"] = [
						{"rect": Rect2(640, 255, 85, 351), "angle_deg": 0.0},
						{"rect": Rect2(350, 96, 85, 290), "angle_deg": 0.0},
					]
					def["boosts"] = [{"pos": Vector2(820, 180), "size": Vector2(115, 62), "dir": Vector2.LEFT, "power": spd_boost}]
					def["ice"] = [{"rect": Rect2(455, 125, 210, 110)}]
					def["water"] = [{"rect": Rect2(465, 440, 145, 166)}]
					def["hint"] = "Reverse course! Boost left across the ice to sink the target."
				5:
					def["stone_pos"] = Vector2(140, 180)
					def["target_pos"] = Vector2(1120, 515)
					def["blocks"] = [
						{"rect": Rect2(430, 255, 80, 351), "angle_deg": 0.0},
						{"rect": Rect2(760, 96, 80, 295), "angle_deg": 0.0},
					]
					def["boosts"] = [
						{"pos": Vector2(580, 180), "size": Vector2(115, 60), "dir": Vector2.RIGHT, "power": spd_boost},
						{"pos": Vector2(980, 225), "size": Vector2(95, 64), "dir": Vector2.DOWN, "power": spd_boost},
					]
					def["water"] = [{"rect": Rect2(560, 445, 160, 161)}]
					def["hint"] = "Chain the right and downward boosts through the chicane!"
				_:
					def["stone_pos"] = Vector2(140, 510)
					def["target_pos"] = Vector2(1120, 180)
					def["blocks"] = [
						{"rect": Rect2(470, 265, 95, 341), "angle_deg": 0.0},
						{"rect": Rect2(780, 96, 95, 275), "angle_deg": 0.0},
						{"rect": Rect2(240, 140, 155, 26), "angle_deg": -35.0},
					]
					def["sand"] = [{"rect": Rect2(190, 280, 160, 120)}]
					def["ice"] = [{"rect": Rect2(585, 430, 220, 120)}]
					def["boosts"] = [{"pos": Vector2(970, 480), "size": Vector2(110, 64), "dir": Vector2.UP, "power": spd_boost}]
					def["moving"] = [{"start": Vector2(980, 130), "end": Vector2(980, 285), "size": Vector2(36, 90), "duration": gate_dur + 0.2}]
					def["hint"] = "Bank off the top deflector, glide the ice, and boost past the gate!"

		levels.append(def)

func get_level_count() -> int:
	return levels.size()

func get_level_def(idx: int) -> Dictionary:
	return levels[clampi(idx - 1, 0, levels.size() - 1)]

func is_unlocked(idx: int) -> bool:
	if idx <= 1:
		return true
	var sm := get_node_or_null("/root/SaveManager")
	return idx <= (sm.get_highest_unlocked_level() if sm else 1)

func load_level(idx: int) -> void:
	current_index = clampi(idx, 1, levels.size())
	var def := get_level_def(current_index)
	shots_used = 0
	max_shots = int(def.get("max_shots", 3))
	bounces_this_level = 0
	_rewarded = false
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		if gm.current_state == gm.State.PAUSED:
			get_tree().paused = false
		gm.transition_to(gm.State.READY)
	shots_updated.emit(shots_used, max_shots)
	level_loaded.emit(def)

func restart_level() -> void:
	load_level(current_index)

func register_shot() -> void:
	shots_used += 1
	shots_updated.emit(shots_used, max_shots)

func get_remaining_shots() -> int:
	return maxi(0, max_shots - shots_used)

func notify_target_hit() -> void:
	if _rewarded:
		return
	_rewarded = true
	var stars := 3 if shots_used <= 1 else (2 if shots_used == 2 else 1)
	var def := get_level_def(current_index)
	var sm := get_node_or_null("/root/SaveManager")
	if sm:
		sm.record_level_win(String(def["id"]), current_index, stars, shots_used)
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx("win")
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.transition_to(gm.State.COMPLETE)
	level_won.emit({
		"stars": stars,
		"shots_used": shots_used,
		"max_shots": max_shots,
		"bounces": bounces_this_level,
		"distance_m": int(def["distance_m"]),
	})

func notify_out_of_shots() -> void:
	var audio := get_node_or_null("/root/AudioManager")
	if audio:
		audio.play_sfx("fail")
	var gm := get_node_or_null("/root/GameManager")
	if gm:
		gm.transition_to(gm.State.FAILED)
	level_lost.emit("Out of shots! Try a new angle.")
