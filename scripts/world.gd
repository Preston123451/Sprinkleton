extends Node2D
## The overworld + interiors: map, movement, driving, NPCs, rumblers, turrets.

const TS := 16
const ZOOM := 2.0
const VIEW := Vector2(320, 180)
const W := 360           # v1.2: the map grew east (Starfall Heights + Sugar Coast) and south (Gummy Jungle)
const H := 340
const OLD_W := 260       # the v1.0 map (everything before v1.2 lives inside this)
const OLD_H := 280
const CITY_EDGE := 96
const FUEL_PER_TILE := 0.28

enum { GRASS, ROAD, SIDEWALK, WATER, TREE, BUSH, FLOWER, SAND, BRIDGE, BLDG, DOOR, FENCE, CANYON, RAMP,
	GATE, LOT, PATH, FLOOR, WALL, COUNTER, EXIT, HIGHWAY, ROCK, PUMP, BENCH, LAMP, POT, BED, TABLE, RUG,
	SHELF, TURRET, BUS_SIGN, DIRT, LOLLI_TREE, MINT_FENCE, CRYSTAL, TV, FRIDGE, ARCADE, TOOLS, CANDY_SHELF,
	SODA_TABLE, FLOOR_TILE, FLOOR_METAL, WALL_DARK, SIGN, BELL, BOARD, DESK, CONVEYOR, STOVE, MAILBOX,
	PAINTING, PEDESTAL, PLAQUE, CASE, AQUARIUM,
	TRAIL, MUSHROOM, LOG, CAMPFIRE, BERRY, STAMP, TELESCOPE, FALLS, STUMP, FURNI, COOLER,
	SNOW, CROP, CACTUS, DUNE, CANE_TREE, ICE, SNOWROCK,
	# v1.2
	SEABED, CORAL, KELP, SEAROCK, WRECK, HATCH, SPACE, MOONDUST, MOONROCK, CRATER, PAD, PLANET, CRYSTAL_ORE,
	JUNGLE, VINE_TREE, RUIN, RUIN_FLOOR, PALM, LEVER, SOFA, BATH, PIANO, FIREPLACE, POOL, TOILET, CHEST, DOME,
	STARGRASS, BOARDWALK, JAWFLOOR, STARTREE }

const TILE_TEX := {
	GRASS: "grass", ROAD: "road", SIDEWALK: "sidewalk", WATER: "water", TREE: "tree", BUSH: "bush",
	FLOWER: "flower", SAND: "sand", BRIDGE: "bridge", FENCE: "fence", CANYON: "canyon", RAMP: "ramp",
	GATE: "gate", LOT: "lot", PATH: "path", FLOOR: "floor", WALL: "wall", COUNTER: "counter", EXIT: "exit",
	HIGHWAY: "highway", ROCK: "rock", PUMP: "pump", BENCH: "bench", LAMP: "lamp", POT: "pot", BED: "bed",
	TABLE: "table", RUG: "rug", SHELF: "shelf", TURRET: "turret", BUS_SIGN: "bus_sign", DIRT: "dirt",
	LOLLI_TREE: "lolli_tree", MINT_FENCE: "mint_fence", CRYSTAL: "crystal", TV: "tv", FRIDGE: "fridge",
	ARCADE: "arcade", TOOLS: "tools", CANDY_SHELF: "candy_shelf", SODA_TABLE: "soda_table",
	FLOOR_TILE: "floor_tile", FLOOR_METAL: "floor_metal", WALL_DARK: "wall_dark", SIGN: "sign",
	BELL: "bell", BOARD: "board", DESK: "desk", CONVEYOR: "conveyor", STOVE: "stove", MAILBOX: "mailbox",
	PAINTING: "painting", PEDESTAL: "pedestal", PLAQUE: "plaque", CASE: "case", AQUARIUM: "aquarium",
	TRAIL: "trail", MUSHROOM: "mushroom", LOG: "log", CAMPFIRE: "campfire", BERRY: "berry", STAMP: "stamp",
	TELESCOPE: "telescope", FALLS: "falls", STUMP: "stump", FURNI: "furni", COOLER: "cooler",
	SNOW: "snow", CROP: "crop", CACTUS: "cactus", DUNE: "dune", CANE_TREE: "cane_tree", ICE: "ice", SNOWROCK: "snowrock",
	SEABED: "seabed", CORAL: "coral", KELP: "kelp", SEAROCK: "searock", WRECK: "wreck", HATCH: "hatch", SPACE: "space",
	MOONDUST: "moondust", MOONROCK: "moonrock", CRATER: "crater", PAD: "pad", PLANET: "planet", CRYSTAL_ORE: "crystal_ore",
	JUNGLE: "jungle", VINE_TREE: "vine_tree", RUIN: "ruin", RUIN_FLOOR: "ruin_floor", PALM: "palm", LEVER: "lever",
	SOFA: "sofa", BATH: "bath", PIANO: "piano", FIREPLACE: "fireplace", POOL: "pool", TOILET: "toilet", CHEST: "chest",
	DOME: "dome", STARGRASS: "stargrass", BOARDWALK: "boardwalk", JAWFLOOR: "jawfloor", STARTREE: "startree",
}
const SOLID := [WATER, TREE, BUSH, BLDG, DOOR, FENCE, CANYON, GATE, WALL, COUNTER, ROCK, PUMP, BENCH, LAMP,
	POT, BED, TABLE, SHELF, TURRET, BUS_SIGN, LOLLI_TREE, MINT_FENCE, CRYSTAL, TV, FRIDGE, ARCADE, TOOLS,
	CANDY_SHELF, SODA_TABLE, WALL_DARK, SIGN, BELL, BOARD, DESK, CONVEYOR, STOVE, MAILBOX,
	PAINTING, PEDESTAL, PLAQUE, CASE, AQUARIUM, MUSHROOM, LOG, CAMPFIRE, BERRY, STAMP, TELESCOPE, FALLS, FURNI, COOLER, CACTUS, CANE_TREE, SNOWROCK,
	CORAL, SEAROCK, WRECK, HATCH, MOONROCK, PLANET, CRYSTAL_ORE, VINE_TREE, RUIN, PALM, LEVER, SOFA, BATH, PIANO,
	FIREPLACE, POOL, TOILET, CHEST, DOME, STARTREE]
## Furniture-ish tiles drawn on top of the room's floor (they have see-through parts).
const OVER_FLOOR := [COUNTER, BED, TABLE, TV, POT, FRIDGE, SODA_TABLE, TOOLS, ARCADE, SHELF, CANDY_SHELF, RUG, EXIT, BELL, BOARD,
	DESK, CONVEYOR, STOVE, MAILBOX, PEDESTAL, PLAQUE, CASE, BENCH, FURNI, COOLER, SOFA, BATH, PIANO, FIREPLACE, TOILET, CHEST,
	LEVER, HATCH, KELP, CORAL, CRYSTAL_ORE, PAD, CRATER, MOONROCK, SEAROCK]

# Buildings: x,y = top-left tile, door at bottom-center.
const BUILDINGS := [
	{"id": "hall", "name": "CITY HALL", "x": 41, "y": 22, "w": 9, "h": 7, "roof": "8a6ad8", "wall": "f4ecfa", "night": false},
	{"id": "library", "name": "LIBRARY", "x": 52, "y": 23, "w": 6, "h": 6, "roof": "4a8a6a", "wall": "f0e0c8", "night": false},
	{"id": "boutique", "name": "BONK BOUTIQUE", "x": 64, "y": 24, "w": 7, "h": 5, "roof": "ff5fa2", "wall": "ffe0ee", "night": false},
	{"id": "police", "name": "POLICE", "x": 74, "y": 23, "w": 8, "h": 6, "roof": "3a5aa8", "wall": "e0e8f8", "night": false},
	{"id": "bar", "name": "FIZZY POP", "x": 40, "y": 43, "w": 10, "h": 6, "roof": "e8364f", "wall": "fff0d0", "night": false},
	{"id": "inn", "name": "GUMDROP INN", "x": 52, "y": 43, "w": 7, "h": 6, "roof": "8ef04a", "wall": "fff8e8", "night": true},
	{"id": "realtor", "name": "DOUGHNUT HOMES", "x": 16, "y": 44, "w": 7, "h": 5, "roof": "c8954a", "wall": "fff0e0", "night": false},
	{"id": "snack", "name": "SNACK SHACK", "x": 26, "y": 44, "w": 8, "h": 5, "roof": "ffb030", "wall": "fff8e0", "night": false},
	{"id": "garage", "name": "TURBO TAFFY GARAGE", "x": 64, "y": 43, "w": 10, "h": 6, "roof": "5a5a6a", "wall": "d8d8e0", "night": false},
	{"id": "cottage", "name": "COZY COTTAGE", "x": 17, "y": 56, "w": 6, "h": 5, "roof": "ff8f6a", "wall": "fff4e8", "night": true},
	{"id": "grandma", "name": "FUDGE HOUSE", "x": 26, "y": 56, "w": 6, "h": 5, "roof": "b36bc2", "wall": "fff0f8", "night": false},
	{"id": "arcade", "name": "SUGARBYTE ARCADE", "x": 41, "y": 56, "w": 8, "h": 5, "roof": "3a2a6a", "wall": "c8b8f0", "night": false},
	{"id": "home_a", "name": "", "x": 64, "y": 56, "w": 6, "h": 5, "roof": "4dd9c0", "wall": "f0fff8", "night": false},
	{"id": "home_b", "name": "", "x": 73, "y": 56, "w": 6, "h": 5, "roof": "ffd34d", "wall": "fffbe8", "night": false},
	{"id": "mansion", "name": "MINT MANSION", "x": 40, "y": 67, "w": 10, "h": 4, "roof": "4dd9a0", "wall": "f0fff4", "night": true},
	{"id": "diner", "name": "MINT STOP DINER", "x": 128, "y": 24, "w": 8, "h": 5, "roof": "4dd9c0", "wall": "fff8f0", "night": true},
	# ---- Bubblegum Bay
	{"id": "school", "name": "SPRINKLETON SCHOOL", "x": 16, "y": 95, "w": 12, "h": 8, "roof": "4a8aff", "wall": "fff4e0", "night": false},
	{"id": "post", "name": "POST OFFICE", "x": 29, "y": 98, "w": 6, "h": 5, "roof": "3a5aa8", "wall": "e8f0ff", "night": false},
	{"id": "factory", "name": "CANDY FACTORY", "x": 40, "y": 94, "w": 12, "h": 9, "roof": "ff8f6a", "wall": "fff0e0", "night": false},
	{"id": "taxi", "name": "TAXI", "x": 53, "y": 99, "w": 6, "h": 4, "roof": "ffd030", "wall": "fffbe8", "night": false},
	{"id": "grill", "name": "GUMDROP GRILL", "x": 64, "y": 97, "w": 9, "h": 6, "roof": "e8364f", "wall": "fff8e8", "night": false},
	{"id": "shop", "name": "CORNER SHOP", "x": 75, "y": 98, "w": 7, "h": 5, "roof": "8ef04a", "wall": "fffbe8", "night": false},
	{"id": "bungalow", "name": "GUMDROP BUNGALOW", "x": 16, "y": 111, "w": 6, "h": 5, "roof": "ff9ad0", "wall": "fff4f8", "night": true},
	{"id": "townhouse", "name": "TAFFY TOWNHOUSE", "x": 25, "y": 111, "w": 7, "h": 5, "roof": "b36bc2", "wall": "f8f0ff", "night": true},
	{"id": "loft", "name": "LICORICE LOFT", "x": 40, "y": 110, "w": 7, "h": 6, "roof": "3a2a3a", "wall": "f0e0e8", "night": true},
	{"id": "castle", "name": "COTTON CANDY CASTLE", "x": 63, "y": 108, "w": 12, "h": 8, "roof": "ffc8ec", "wall": "fffaff", "night": true},
	# ---- v0.3: money + museums
	{"id": "bank", "name": "GUMDROP BANK", "x": 18, "y": 34, "w": 11, "h": 5, "roof": "ffd030", "wall": "fffbe8", "night": false},
	{"id": "rumble_museum", "name": "CANDY RUMBLE MUSEUM", "x": 43, "y": 34, "w": 11, "h": 6, "roof": "e8364f", "wall": "f4f0f0", "night": false},
	{"id": "history", "name": "CANDY HISTORY MUSEUM", "x": 64, "y": 12, "w": 11, "h": 6, "roof": "c8954a", "wall": "f8f0e0", "night": false},
	{"id": "art", "name": "ART MUSEUM", "x": 49, "y": 109, "w": 10, "h": 7, "roof": "8a6ad8", "wall": "fffaff", "night": false},
	{"id": "speedway", "name": "SUGAR SPEEDWAY", "x": 78, "y": 108, "w": 14, "h": 8, "roof": "ff8f6a", "wall": "fff0e0", "night": false},
	# ---- v0.5: jobs + nature
	{"id": "ranger", "name": "RANGER STATION", "x": 103, "y": 77, "w": 8, "h": 5, "roof": "4a8a4a", "wall": "f0e0c0", "night": false},
	{"id": "clinic", "name": "SMILE CLINIC", "x": 88, "y": 96, "w": 6, "h": 5, "roof": "7fd8ff", "wall": "ffffff", "night": false},
	{"id": "news", "name": "SPRINKLE TIMES", "x": 87, "y": 14, "w": 7, "h": 5, "roof": "3a3a48", "wall": "f4f0e8", "night": false},
	# ---- v0.9: pets + Lake Lollipop
	{"id": "petshop", "name": "PET PALACE", "x": 64, "y": 34, "w": 8, "h": 5, "roof": "ffb030", "wall": "fff8e8", "night": false},
	{"id": "marina", "name": "LAKE LOLLIPOP MARINA", "x": 28, "y": 121, "w": 13, "h": 5, "roof": "4aa8ff", "wall": "f0f8ff", "night": true},
	{"id": "houseboat", "name": "HOUSEBOAT", "x": 88, "y": 137, "w": 7, "h": 5, "roof": "ff8fb0", "wall": "fff0f6", "night": true},
	# ---- v1.0: Gingerbread Village, Frosting Fields, Chocolate Desert, Peppermint Peaks
	{"id": "range", "name": "CANDY RANGE", "x": 8, "y": 200, "w": 12, "h": 6, "roof": "e8364f", "wall": "f4d8a8", "night": false},
	{"id": "crazy", "name": "CANDY CRAZY", "x": 36, "y": 200, "w": 12, "h": 6, "roof": "8a3ad8", "wall": "f4d8a8", "night": false},
	{"id": "goods", "name": "GINGERBREAD GOODS", "x": 68, "y": 201, "w": 10, "h": 5, "roof": "c8954a", "wall": "f4d8a8", "night": false},
	{"id": "salon", "name": "SUGAR SALON", "x": 8, "y": 226, "w": 9, "h": 5, "roof": "ff9ad0", "wall": "fff0f6", "night": false},
	{"id": "gingerbread", "name": "GINGERBREAD HOUSE", "x": 36, "y": 224, "w": 10, "h": 7, "roof": "8a5a2a", "wall": "d8a060", "night": true},
	{"id": "embassy", "name": "SOURVILLE EMBASSY", "x": 68, "y": 224, "w": 10, "h": 6, "roof": "8ef04a", "wall": "f0fff0", "night": false},
	{"id": "farm", "name": "FROSTING FARM", "x": 104, "y": 189, "w": 12, "h": 7, "roof": "e8364f", "wall": "fff4e8", "night": false},
	{"id": "outpost", "name": "DESERT OUTPOST", "x": 118, "y": 254, "w": 10, "h": 5, "roof": "c8954a", "wall": "fff0d8", "night": false},
	{"id": "lodge", "name": "SKI LODGE", "x": 196, "y": 176, "w": 14, "h": 8, "roof": "8a3a2a", "wall": "f0e0d0", "night": true},
	{"id": "snowglobe", "name": "SNOW GLOBE CABIN", "x": 224, "y": 192, "w": 8, "h": 5, "roof": "7fd8ff", "wall": "f4f8ff", "night": true},
	{"id": "plant", "name": "PEPPERMINT PLANT", "x": 180, "y": 20, "w": 14, "h": 8, "roof": "e8364f", "wall": "f4f0f0", "night": true},
]

# Interior definitions.
const INTERIORS := {
	"hall": {"w": 14, "h": 9, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 4, 3, 6, 1], [POT, 1, 2], [POT, 12, 2], [RUG, 6, 5, 2, 2], [BOARD, 11, 2]],
		"npc": [["mayor", 7, 2, "mayor", "Mayor Mallow"], ["clerk", 2, 5, "chip", "Clerk Kandy"]]},
	"library": {"w": 14, "h": 9, "floor": FLOOR, "wall": WALL,
		"obj": [[SHELF, 1, 2, 4, 1], [SHELF, 9, 2, 4, 1], [SHELF, 1, 5, 3, 1], [SHELF, 10, 5, 3, 1], [TABLE, 6, 5]],
		"npc": [["pages", 7, 3, "pages", "Ms. Pages"], ["bo", 11, 7, "kid1", "Bookworm Bo"]]},
	"boutique": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [CANDY_SHELF, 1, 2], [CANDY_SHELF, 10, 2], [CANDY_SHELF, 1, 5], [CANDY_SHELF, 10, 5]],
		"npc": [["betty", 6, 2, "betty", "Bonbon Betty"]]},
	"police": {"w": 12, "h": 8, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[COUNTER, 3, 3, 6, 1], [SHELF, 1, 2], [POT, 10, 2]],
		"npc": [["officer", 6, 2, "officer", "Officer Gummy"]]},
	"bar": {"w": 16, "h": 10, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 8, 1], [FRIDGE, 1, 2], [FRIDGE, 9, 2], [SODA_TABLE, 12, 4], [SODA_TABLE, 13, 7],
			[SODA_TABLE, 3, 7], [SODA_TABLE, 7, 7], [RUG, 10, 5]],
		"npc": [["barry", 5, 2, "barry", "Barry Bubbles"], ["pip", 11, 4, "pip", "Pip"], ["taffy", 13, 6, "taffy", "Taffy"],
			["choco", 2, 7, "choco", "Sir Choco"], ["fizz", 8, 7, "fizz", "Fizz"]]},
	"inn": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 5, 1], [BED, 8, 2], [BED, 10, 2], [RUG, 8, 5, 2, 1], [POT, 1, 2]],
		"npc": [["nana", 4, 2, "nana", "Nana Nougat"]]},
	"realtor": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [POT, 1, 2], [POT, 10, 2], [SHELF, 10, 5]],
		"npc": [["toffee", 6, 2, "toffee", "Mr. Toffee"], ["iris", 2, 6, "iris", "Interior Iris"]]},
	"snack": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [CANDY_SHELF, 1, 2], [FRIDGE, 10, 2], [CANDY_SHELF, 1, 5], [CANDY_SHELF, 10, 5]],
		"npc": [["chip", 6, 2, "chip", "Chip"]]},
	"garage": {"w": 14, "h": 9, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[TOOLS, 1, 2], [TOOLS, 2, 2], [TOOLS, 11, 2], [TOOLS, 12, 2], [SHELF, 1, 6]],
		"npc": [["gina", 7, 3, "gina", "Gina Gears"]]},
	"cottage": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 9, 2], [RUG, 5, 4, 2, 2], [POT, 10, 5], [FRIDGE, 6, 2]],
		"npc": []},
	"mansion": {"w": 16, "h": 10, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[BED, 2, 2], [BED, 3, 2], [TV, 12, 2], [FRIDGE, 8, 2], [RUG, 6, 5, 4, 2], [POT, 1, 7], [POT, 14, 7], [TABLE, 12, 6]],
		"npc": []},
	"arcade": {"w": 12, "h": 8, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[ARCADE, 2, 2], [ARCADE, 4, 2], [ARCADE, 7, 2], [ARCADE, 9, 2]],
		"npc": [["arcade_kid", 6, 5, "kid2", "Tilt"]]},
	"diner": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 6, 1], [FRIDGE, 1, 2], [TABLE, 9, 4], [TABLE, 9, 6]],
		"npc": [["mae", 5, 2, "mae", "Minty Mae"]]},
	"plant": {"w": 18, "h": 12, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[TOOLS, 1, 2], [TOOLS, 16, 2], [TURRET, 2, 6], [TURRET, 15, 6], [BELL, 14, 3]],
		"npc": [["boss", 9, 3, "boss", "General Grumblecane"]]},
	"school": {"w": 16, "h": 10, "floor": FLOOR, "wall": WALL,
		"obj": [[BOARD, 6, 2, 4, 1], [DESK, 3, 5], [DESK, 5, 5], [DESK, 10, 5], [DESK, 12, 5], [DESK, 3, 7], [DESK, 5, 7],
			[DESK, 10, 7], [DESK, 12, 7], [SHELF, 1, 2], [POT, 14, 2]],
		"npc": [["principal", 8, 3, "principal", "Principal Pop"], ["classmate", 4, 4, "kid3", "Classmate"]]},
	"post": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [MAILBOX, 1, 2], [MAILBOX, 10, 2], [SHELF, 10, 5]],
		"npc": [["postmaster", 6, 2, "post", "Postmaster Pat"]]},
	"factory": {"w": 16, "h": 10, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[CONVEYOR, 2, 5, 5, 1], [CONVEYOR, 9, 5, 5, 1], [TOOLS, 1, 2], [TOOLS, 14, 2], [FRIDGE, 3, 2]],
		"npc": [["foreman", 8, 2, "foreman", "Foreman Fudge"]]},
	"taxi": {"w": 10, "h": 7, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 5, 1], [POT, 8, 2]],
		"npc": [["dispatch", 4, 2, "dispatch", "Dispatcher Dot"]]},
	"grill": {"w": 14, "h": 9, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 7, 1], [STOVE, 3, 2], [STOVE, 7, 2], [TABLE, 10, 5], [TABLE, 12, 5], [TABLE, 10, 7], [TABLE, 12, 7]],
		"npc": [["chef", 5, 2, "chef", "Chef Gumbo"]]},
	"shop": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [CANDY_SHELF, 1, 2], [CANDY_SHELF, 10, 2], [CANDY_SHELF, 1, 5], [CANDY_SHELF, 10, 5]],
		"npc": [["shopkeep", 6, 2, "shopkeep", "Corner Shop"]]},
	"bungalow": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 9, 2], [RUG, 5, 4, 2, 2], [POT, 10, 5], [FRIDGE, 6, 2]],
		"npc": []},
	"townhouse": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 9, 2], [RUG, 4, 4, 3, 2], [POT, 1, 5], [FRIDGE, 6, 2], [SHELF, 10, 5]],
		"npc": []},
	"loft": {"w": 14, "h": 8, "floor": FLOOR, "wall": WALL_DARK,
		"obj": [[BED, 2, 2], [TV, 11, 2], [RUG, 5, 4, 4, 2], [ARCADE, 8, 2], [FRIDGE, 6, 2], [POT, 12, 5]],
		"npc": []},
	"castle": {"w": 18, "h": 11, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[BED, 2, 2], [BED, 3, 2], [TV, 14, 2], [FRIDGE, 9, 2], [RUG, 6, 5, 6, 3], [POT, 1, 8], [POT, 16, 8],
			[ARCADE, 12, 2], [TABLE, 14, 6], [CANDY_SHELF, 5, 2]],
		"npc": []},
	"bank": {"w": 14, "h": 9, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 8, 1], [POT, 1, 2], [POT, 12, 2], [PLAQUE, 7, 2], [RUG, 6, 5, 2, 2]],
		"npc": [["banker", 5, 2, "banker", "Ms. Penny"], ["broker", 9, 2, "broker", "Mr. Bigsby"]]},
	"rumble_museum": {"w": 18, "h": 11, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[PLAQUE, 3, 2], [PLAQUE, 5, 2], [PLAQUE, 7, 2], [PLAQUE, 11, 2], [PLAQUE, 13, 2], [BELL, 15, 3],
			[PEDESTAL, 9, 5], [PEDESTAL, 4, 5], [PEDESTAL, 14, 7], [RUG, 8, 7, 3, 2], [POT, 1, 9], [POT, 16, 9]],
		"npc": [["cora", 2, 7, "pages", "Curator Cora"], ["fan", 12, 5, "kid1", "Museum Fan"]]},
	"history": {"w": 18, "h": 11, "floor": FLOOR, "wall": WALL,
		"obj": [[PEDESTAL, 4, 5, 3, 2], [CASE, 11, 3, 6, 1], [AQUARIUM, 11, 7, 3, 1], [PLAQUE, 2, 2], [POT, 16, 9], [SHELF, 1, 8]],
		"npc": [["dig", 8, 3, "doc", "Dr. Dig"]]},
	"art": {"w": 18, "h": 10, "floor": FLOOR, "wall": WALL,
		"obj": [[PAINTING, 2, 2], [PAINTING, 4, 2], [PAINTING, 6, 2], [PAINTING, 8, 2], [PAINTING, 10, 2], [PAINTING, 12, 2],
			[PAINTING, 14, 2], [PAINTING, 16, 2], [PEDESTAL, 6, 7], [PEDESTAL, 12, 7], [BENCH, 8, 6], [BENCH, 10, 6], [RUG, 8, 4, 3, 1]],
		"npc": [["mona", 9, 4, "lady", "Curator Mona"]]},
	"speedway": {"w": 16, "h": 9, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[COUNTER, 3, 3, 10, 1], [ARCADE, 2, 2], [ARCADE, 13, 2], [SODA_TABLE, 12, 6], [CASE, 2, 6, 3, 1]],
		"npc": [["bookie", 8, 2, "bookie", "Bettina Bet"], ["racefan", 11, 6, "dude", "Race Fan"], ["marshal", 5, 5, "marshal", "Marshal Checkers"]]},
	"ranger": {"w": 14, "h": 9, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 7, 1], [BOARD, 11, 2], [SHELF, 1, 2], [POT, 12, 7], [BENCH, 2, 6], [BENCH, 3, 6], [RUG, 6, 5, 2, 2]],
		"npc": [["rosie", 6, 2, "ranger", "Ranger Rosie"], ["hiker", 10, 6, "hiker", "Hiker Hank"]]},
	"clinic": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [BED, 9, 2], [POT, 1, 2], [SHELF, 1, 5]],
		"npc": [["floss", 6, 2, "doc", "Dr. Floss"]]},
	"news": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[DESK, 2, 3], [DESK, 4, 3], [DESK, 8, 3], [SHELF, 10, 2], [TABLE, 6, 5], [BOARD, 1, 2]],
		"npc": [["ned", 6, 2, "kid3", "Editor Ned"]]},
	"marina": {"w": 16, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 2, 3, 5, 1], [COUNTER, 10, 3, 4, 1], [COOLER, 1, 5], [COOLER, 14, 5], [AQUARIUM, 7, 2, 2, 1], [RUG, 7, 5, 2, 1]],
		"npc": [["coral", 4, 2, "sailor2", "Captain Coral"], ["flo", 12, 2, "lady", "Fishmonger Flo"], ["pike", 3, 6, "finn", "Old Man Pike"]]},
	"houseboat": {"w": 12, "h": 7, "floor": FLOOR, "wall": WALL_DARK,
		"obj": [[BED, 2, 2], [COOLER, 9, 2], [FRIDGE, 6, 2], [RUG, 4, 4, 3, 1], [POT, 10, 4]],
		"npc": []},
	"petshop": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [AQUARIUM, 1, 2], [SHELF, 10, 2], [RUG, 5, 5, 2, 1], [POT, 10, 5]],
		"npc": [["pam", 6, 2, "pam", "Pet Shop Pam"]]},
	"hometown": {"w": 22, "h": 12, "floor": FLOOR, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 15, 2], [FRIDGE, 19, 2], [TABLE, 9, 5, 3, 1], [RUG, 8, 7, 5, 2], [SHELF, 5, 2], [POT, 1, 9], [POT, 20, 9],
			[BENCH, 14, 6], [BENCH, 15, 6], [BOARD, 12, 2]],
		"npc": [["mom", 10, 4, "mom", "Mom"], ["dad", 13, 5, "dad", "Dad"], ["sib", 4, 7, "sib", "Little Sib"]]},
	"range": {"w": 16, "h": 9, "floor": FLOOR_METAL, "wall": WALL_DARK,
		"obj": [[COUNTER, 2, 3, 12, 1], [BOARD, 4, 2], [BOARD, 8, 2], [BOARD, 12, 2], [BENCH, 2, 6], [BENCH, 13, 6]],
		"npc": [["pop", 8, 5, "freezy", "Bubbles McPop"]]},
	"crazy": {"w": 14, "h": 9, "floor": FLOOR, "wall": WALL,
		"obj": [[CANDY_SHELF, 1, 2], [CANDY_SHELF, 12, 2], [TABLE, 3, 5], [TABLE, 10, 5], [RUG, 6, 3, 2, 3]],
		"npc": [["smashley", 7, 2, "jock", "Smashley"]]},
	"goods": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [CANDY_SHELF, 1, 2], [CANDY_SHELF, 10, 2], [SHELF, 1, 5], [SHELF, 10, 5]],
		"npc": [["greta", 6, 2, "lady", "Gingerbread Greta"]]},
	"salon": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[PAINTING, 3, 2], [PAINTING, 8, 2], [BENCH, 2, 5], [BENCH, 9, 5], [POT, 10, 2]],
		"npc": [["sasha", 6, 3, "iris", "Stylist Sasha"]]},
	"gingerbread": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 9, 2], [RUG, 5, 4, 2, 2], [FRIDGE, 6, 2], [POT, 10, 5]],
		"npc": []},
	"embassy": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [POT, 1, 2], [POT, 10, 2], [PAINTING, 5, 2]],
		"npc": [["sourpuss", 6, 2, "sour", "Ambassador Sourpuss"]]},
	"farm": {"w": 14, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[TOOLS, 1, 2], [TOOLS, 2, 2], [TABLE, 10, 3], [BENCH, 4, 5], [POT, 12, 5], [RUG, 6, 4, 2, 2]],
		"npc": [["fudgeworth", 7, 2, "gardener", "Farmer Fudgeworth"]]},
	"outpost": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[COUNTER, 3, 3, 6, 1], [SHELF, 1, 2], [POT, 10, 2], [TABLE, 9, 5]],
		"npc": [["dusty", 6, 2, "miner", "Desert Dusty"]]},
	"lodge": {"w": 16, "h": 9, "floor": FLOOR, "wall": WALL_DARK,
		"obj": [[COUNTER, 2, 3, 5, 1], [BED, 10, 2], [BED, 12, 2], [BED, 14, 2], [RUG, 6, 5, 4, 2], [TABLE, 3, 6], [POT, 1, 7]],
		"npc": [["lumi", 4, 2, "lady", "Lodge Keeper Lumi"]]},
	"snowglobe": {"w": 12, "h": 8, "floor": FLOOR_TILE, "wall": WALL,
		"obj": [[BED, 2, 2], [TV, 9, 2], [RUG, 5, 4, 2, 2], [FRIDGE, 6, 2], [POT, 10, 5]],
		"npc": []},
	"grandma": {"w": 12, "h": 8, "floor": FLOOR, "wall": WALL,
		"obj": [[BED, 9, 2], [RUG, 4, 4, 3, 2], [POT, 1, 2], [TABLE, 5, 2]],
		"npc": [["grandma_in", 3, 3, "grandma", "Grandma Fudge"]]},
}

# Outdoor NPCs: id, tile x, y, look, name, when
const OUT_NPCS := [
	["gus", 44, 32, "gus", "Lil Gus", "day"],
	["grandma", 31, 61, "grandma", "Grandma Fudge", "day"],
	["finn", 21, 78, "finn", "Fisherman Finn", "day"],
	["jogger", 22, 13, "jogger", "Jogger Jo", "day"],
	["bit", 49, 61, "bit", "Bit", "day"],
	["kid1", 54, 57, "kid1", "Kid", "day"],
	["lady", 57, 32, "lady", "Lady", "day"],
	["dude", 70, 32, "dude", "Dude", "day"],
	["cityguy", 92, 32, "officer", "Deputy Gumbo", "day"],
	["kid3", 33, 103, "kid3", "Kid", "day"],
	["sailor", 49, 82, "finn", "Captain Salt", "day"],
	["gail", 18, 19, "gardener", "Gardener Gail", "day"],
	["patty", 56, 52, "lady", "Patty Paws", "day"],
	["wave", 70, 75, "lifeguard", "Coach Wave", "day"],
	["freezy", 75, 52, "freezy", "Mr. Freezy", "day"],
	["mo", 112, 36, "miner", "Miner Mo", "day"],
	["birder", 128, 75, "hiker", "Birdwatcher Bree", "day"],
	["camper", 133, 104, "kid1", "Camper Cam", "day"],
	["villager", 50, 190, "kid1", "Gingerbread Villager", "day"],
	["skier", 214, 166, "hiker", "Skier Sky", "day"],
	["camel", 84, 262, "marsh", "Caramel Camel", "day"],
	["thief", 112, 197, "thief", "???", "any"],
	["sourking", 232, 118, "sourking", "The Sour King", "any"],
]

const TURRETS := [Vector2i(175, 26), Vector2i(178, 35), Vector2i(183, 33), Vector2i(189, 34), Vector2i(176, 22), Vector2i(195, 31)]

var map := PackedByteArray()
var variant := PackedByteArray()
var door_at := {}         # Vector2i -> building id
var bld_by_id := {}
var interiors := {}       # v1.2: INTERIORS + the big new houses + zones (reef, space...), built at startup

# current area
var interior := {}        # active interior data (tiles etc.)
var npcs: Array = []      # active NPC dicts {id,pos,look,name,dir,home,wander}
var rumblers: Array = []
var shots: Array = []
var turret_cd := {}

var pos := Vector2.ZERO   # player feet position (world px)
var dir := "down"
var moving := false
var anim_t := 0.0
var t := 0.0
var driving := false
var car_vel := Vector2.ZERO
var jump := {}            # active ramp jump
var busy := false
var was_night := false
var hit_cooldown := 0.0
var spawn_timer := 0.0
var engine_timer := 0.0
var fuel_warned := false
var ramp_warned := 0.0
var lamp_spots: Array = []
const GUMBALL_SPOTS := ["bar", "inn", "snack", "garage", "arcade", "school", "grill", "shop", "speedway", "bank"]
var pet_pos := Vector2.ZERO
var pet_flip := false
var pet_moving := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	for b in BUILDINGS + Zn.BUILDINGS:
		bld_by_id[b["id"]] = b
	interiors = INTERIORS.duplicate(true)
	Hm.add_interiors(self, interiors)
	Zn.add_interiors(self, interiors)
	_gen_map()


# ================================================================== MAP GEN
func T(x: int, y: int) -> int:
	if x < 0 or y < 0 or x >= W or y >= H:
		return TREE
	return map[y * W + x]


func setT(x: int, y: int, v: int) -> void:
	if x < 0 or y < 0 or x >= W or y >= H:
		return
	map[y * W + x] = v


func fill(x: int, y: int, w: int, h: int, v: int) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			setT(xx, yy, v)


func _gen_map() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2024
	map.resize(W * H)
	variant.resize(W * H)
	for i in W * H:
		map[i] = GRASS
		variant[i] = rng.randi() % 3
	# outskirts
	fill(CITY_EDGE, 0, W - CITY_EDGE, H, DIRT)
	# city borders
	fill(0, 0, CITY_EDGE, 3, TREE)
	fill(0, 0, 3, H, TREE)
	fill(0, H - 2, CITY_EDGE, 2, TREE)
	# sea + beach in the south
	fill(0, 75, CITY_EDGE, 2, SAND)
	fill(0, 77, CITY_EDGE, 3, WATER)
	# river
	fill(0, 62, CITY_EDGE, 4, WATER)
	fill(0, 66, CITY_EDGE, 1, SAND)
	# roads (city)
	for y in [8, 30, 50]:
		fill(12, y, 74, 2, ROAD)
	fill(12, 72, 50, 2, ROAD)
	for x in [12, 36, 60]:
		fill(x, 8, 2, 66, ROAD)
	fill(84, 8, 2, 44, ROAD)
	# ---- Bubblegum Bay roads (south of the channel)
	for x in [12, 36, 60]:
		fill(x, 74, 2, 32, ROAD)
	for y in [84, 104]:
		fill(12, y, 74, 2, ROAD)
	fill(84, 84, 2, 22, ROAD)
	# bridges over the river
	for x in [12, 36, 60]:
		fill(x, 62, 2, 4, BRIDGE)
		fill(x, 77, 2, 3, BRIDGE)
	# pier
	fill(20, 75, 3, 5, BRIDGE)
	# sidewalks around roads
	var side := []
	for y in range(0, H):
		for x in range(0, CITY_EDGE):
			if T(x, y) != GRASS and T(x, y) != SAND:
				continue
			var near := false
			for dy in [-1, 0, 1]:
				for dx in [-1, 0, 1]:
					var tt := T(x + dx, y + dy)
					if tt == ROAD:
						near = true
			if near:
				side.append(Vector2i(x, y))
	for p in side:
		setT(p.x, p.y, SIDEWALK)
	# highway east
	fill(86, 30, W - 86, 1, HIGHWAY)
	fill(86, 31, W - 86, 1, ROAD)
	# outskirts decor
	for i in 260:
		var x := rng.randi_range(CITY_EDGE + 1, W - 2)
		var y := rng.randi_range(1, H - 2)
		if abs(y - 30.5) < 4 or (x > 124 and x < 140 and y > 20 and y < 34) or x > 158:
			continue
		setT(x, y, CRYSTAL if rng.randf() < 0.5 else ROCK)
	# canyon + ramps
	fill(150, 0, 6, OLD_H, CANYON)
	fill(147, 30, 3, 2, RAMP)
	fill(156, 30, 3, 2, RAMP)
	# plant yard fence + gate
	for y in range(10, 52):
		setT(170, y, MINT_FENCE)
	setT(170, 30, GATE)
	setT(170, 31, GATE)
	for x in range(170, OLD_W):
		setT(x, 10, MINT_FENCE)
		setT(x, 51, MINT_FENCE)
	fill(171, 28, 23, 2, LOT)
	fill(185, 28, 3, 3, LOT)
	for tp in TURRETS:
		setT(tp.x, tp.y, TURRET)
	fill(W - 1, 0, 1, H, ROCK)
	# diner lot + pump
	fill(126, 29, 14, 1, LOT)
	fill(136, 25, 4, 4, LOT)
	setT(138, 26, PUMP)
	# gas station lot (city)
	fill(76, 40, 7, 9, LOT)
	setT(78, 43, PUMP)
	setT(81, 43, PUMP)
	# park
	_gen_park(rng)
	# playground
	fill(50, 53, 9, 8, SAND)
	for p in [[51, 54], [57, 54], [51, 59], [57, 59]]:
		setT(p[0], p[1], LOLLI_TREE)
	# mansion grounds
	fill(38, 67, 14, 4, GRASS)
	# bus stop
	setT(39, 33, BUS_SIGN)
	setT(40, 33, BENCH)
	setT(41, 33, BENCH)
	# signs
	setT(95, 28, SIGN)
	# v0.5: greenway + woods + trails
	J.gen_paths(self, rng)
	Lake.gen(self, rng)
	Rg.gen(self, rng)
	Zn.gen_world(self, rng)    # v1.2: the new east + south of the map
	# buildings
	for b in BUILDINGS + Zn.BUILDINGS:
		fill(b["x"], b["y"], b["w"], b["h"], BLDG)
		var d := Vector2i(b["x"] + int(b["w"] / 2), b["y"] + b["h"] - 1)
		setT(d.x, d.y, DOOR)
		door_at[d] = b["id"]
		# keep the tile below the door walkable
		var below := T(d.x, d.y + 1)
		if below in SOLID or below == GRASS:
			if below != ROAD and below != SIDEWALK and below != LOT:
				setT(d.x, d.y + 1, PATH)
	_gen_door_paths()
	# bay boardwalk + fountain plaza
	fill(39, 80, 20, 3, PATH)
	setT(48, 81, BENCH)
	setT(50, 81, BENCH)
	# decor trees & flowers in empty city grass
	for y in range(3, H - 2):
		for x in range(3, CITY_EDGE - 1):
			if T(x, y) != GRASS:
				continue
			if _near_any(x, y, [SIDEWALK, BLDG, DOOR, PATH, ROAD, LOT, BUS_SIGN, BENCH, SAND, BRIDGE], 1):
				continue
			var r := rng.randf()
			if r < 0.07:
				setT(x, y, TREE if rng.randf() < 0.75 else LOLLI_TREE)
			elif r < 0.13:
				setT(x, y, FLOWER)
	# lamps (on grass corners next to sidewalks)
	lamp_spots.clear()
	for y in range(4, H - 2, 1):
		for x in range(4, CITY_EDGE - 2, 1):
			if (x + y * 3) % 9 != 0:
				continue
			if T(x, y) == GRASS and _near_any(x, y, [SIDEWALK], 1) and not _near_any(x, y, [DOOR, PATH, BLDG, LAMP], 2):
				setT(x, y, LAMP)
				lamp_spots.append(Vector2i(x, y))
	_build_minimap()


var minimap_tex: ImageTexture

const MINI_COLORS := {
	GRASS: "5eb35e", ROAD: "3a3648", SIDEWALK: "b8b0c4", WATER: "4aa8e8", TREE: "2f8a4a", BUSH: "3a9a4f",
	FLOWER: "7ad07a", SAND: "f0dca0", BRIDGE: "b07a4a", FENCE: "fff4f0", CANYON: "1a101a", RAMP: "ffe066",
	GATE: "5a5a6a", LOT: "6a6678", PATH: "e8c890", HIGHWAY: "3a3648", ROCK: "8a7a8a", PUMP: "e8364f",
	TRAIL: "d8b078", MUSHROOM: "e8364f", LOG: "8a5a3a", CAMPFIRE: "ffb030", BERRY: "6a3aa8", STAMP: "ffe066",
	TELESCOPE: "3a3a48", FALLS: "c8f0ff", STUMP: "a07040",
	SNOW: "f4f8ff", CROP: "e8c04a", CACTUS: "3a2a3a", DUNE: "9a6a3a", CANE_TREE: "e8364f", ICE: "bfe8ff", SNOWROCK: "a8b0c0",
	DIRT: "c8a070", LOLLI_TREE: "ff5fa2", MINT_FENCE: "e8364f", CRYSTAL: "8fd8ff", TURRET: "ffffff",
	STARGRASS: "8a7ad8", JUNGLE: "2f7a3a", VINE_TREE: "1f5a2a", PALM: "4aa84a", BOARDWALK: "c8884a", PAD: "c8c8d8",
	CRATER: "6a6a7a", MOONDUST: "d8d8e8", HATCH: "ffd030", STARTREE: "b38aff",
}


func _build_minimap() -> void:
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	for y in H:
		for x in W:
			var tt := T(x, y)
			img.set_pixel(x, y, Color("#" + MINI_COLORS.get(tt, "5eb35e")))
	for b in BUILDINGS + Zn.BUILDINGS:
		for yy in range(b["y"], b["y"] + b["h"]):
			for xx in range(b["x"], b["x"] + b["w"]):
				img.set_pixel(xx, yy, Color("#" + b["roof"]))
	minimap_tex = ImageTexture.create_from_image(img)


func task_targets() -> Array:
	if G.task.is_empty():
		return []
	var tg: Array = G.task["targets"]
	if G.task.get("ordered", true):
		var i: int = G.task.get("idx", 0)
		return [tg[i]] if i < tg.size() else []
	return tg


func _update_task(delta: float) -> void:
	if G.task.is_empty():
		return
	if G.task.has("time"):
		G.task["time"] -= delta
		if G.task["time"] <= 0.0:
			run(L.task_timeout)
			return
	if G.area != "out":
		return
	for tp in task_targets():
		var c := Vector2(tp.x * TS + 8, tp.y * TS + 8)
		if pos.distance_to(c) < 22:
			run(L.task_arrive.bind(tp))
			return


func _draw_task_markers(c: Vector2) -> void:
	if G.task.is_empty() or G.area != "out":
		return
	var col := Color("ffe066") if G.task.get("kind", "") != "prank" else Color("ff5fa2")
	for tp in task_targets():
		var wp := Vector2(tp.x * TS + 8, tp.y * TS)
		var sp := to_screen(wp, c)
		var bob := sin(t * 6.0) * 4.0
		if sp.x > 10 and sp.y > 30 and sp.x < 630 and sp.y < 350:
			draw_circle(sp + Vector2(0, 20), 14, Color(col.r, col.g, col.b, 0.25 + sin(t * 5) * 0.1))
			Art.draw_text(self, sp + Vector2(-6, -18 + bob), "v", col, 2, true)
		else:
			var ctr := Vector2(320, 180)
			var d := (sp - ctr).normalized()
			var edge := ctr + d * Vector2(290, 150)
			draw_circle(edge, 9, Color("1d1424"))
			draw_circle(edge, 7, col)
			draw_line(edge, edge + d * 14, col, 3.0)


func _gen_park(rng: RandomNumberGenerator) -> void:
	# block x15..34, y11..28
	fill(15, 11, 20, 18, GRASS)
	fill(15, 19, 20, 1, PATH)
	fill(24, 11, 1, 18, PATH)
	for y in range(11, 29):
		for x in range(15, 35):
			var d := Vector2((x - 29.5) / 4.0, (y - 24.5) / 2.6).length()
			if d < 1.0:
				setT(x, y, WATER)
			elif d < 1.3 and T(x, y) == GRASS:
				setT(x, y, SAND)
	for p in [[17, 12], [21, 13], [16, 16], [19, 22], [16, 26], [21, 27], [27, 13], [33, 16], [27, 17]]:
		setT(p[0], p[1], TREE)
	for p in [[18, 14], [29, 12], [31, 13], [17, 24], [20, 25]]:
		setT(p[0], p[1], BUSH)
	for p in [[22, 18], [26, 18], [22, 20], [26, 20]]:
		setT(p[0], p[1], BENCH)
	for p in [[28, 15], [30, 16], [19, 17], [32, 20], [18, 20]]:
		setT(p[0], p[1], FLOWER)


## A little footpath from every door to the nearest road / sidewalk / path.
func _gen_door_paths() -> void:
	var goal := [ROAD, SIDEWALK, LOT, HIGHWAY, TRAIL]
	var walk_through := [GRASS, FLOWER, TREE, BUSH, LOLLI_TREE, SAND, DIRT, ROCK, CRYSTAL, PATH, STUMP, BRIDGE,
		STARGRASS, JUNGLE, VINE_TREE, PALM, SNOW, SNOWROCK, CANE_TREE, STARTREE]
	for d in door_at:
		var start: Vector2i = d + Vector2i(0, 1)
		if T(start.x, start.y) in goal:
			continue
		var prev := {start: start}
		var q := [start]
		var found := Vector2i(-1, -1)
		var steps := 0
		while q.size() > 0 and steps < 4000:
			steps += 1
			var p: Vector2i = q.pop_front()
			if p != start and T(p.x, p.y) in goal:
				found = p
				break
			for dv in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
				var n: Vector2i = p + dv
				if prev.has(n) or n.x < 1 or n.y < 1 or n.x >= W - 1 or n.y >= H - 1:
					continue
				var tt := T(n.x, n.y)
				if tt in goal or tt in walk_through:
					prev[n] = p
					q.append(n)
		if found.x < 0:
			continue
		var c: Vector2i = prev[found]
		while c != start:
			if T(c.x, c.y) != BRIDGE:
				setT(c.x, c.y, PATH)
			c = prev[c]
		if T(start.x, start.y) != BRIDGE:
			setT(start.x, start.y, PATH)


## Nearest open tile (not solid, not water) to tp, searching outward. Used so a save from an older
## version (when the map was different) never leaves you stuck inside a tree or a wall.
func safe_tile(tp: Vector2i, outdoors: bool = false) -> Vector2i:
	var ok := func(p: Vector2i) -> bool:
		if outdoors:
			var tt := T(p.x, p.y)
			return not (tt in SOLID) and tt != WATER and tt != CANYON
		return not is_solid(p.x, p.y) and tile_at(p.x, p.y) != WATER and tile_at(p.x, p.y) != CANYON
	if ok.call(tp):
		return tp
	var seen := {tp: true}
	var q := [tp]
	while q.size() > 0 and seen.size() < 6000:
		var p: Vector2i = q.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if seen.has(n) or n.x < 1 or n.y < 1 or n.x >= W - 1 or n.y >= H - 1:
				continue
			seen[n] = true
			if ok.call(n):
				return n
			q.append(n)
	return Vector2i(42, 32)


func _near_any(x: int, y: int, kinds: Array, r: int) -> bool:
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if T(x + dx, y + dy) in kinds:
				return true
	return false


# ================================================================== AREA / TILES
func in_interior() -> bool:
	return G.area != "out"


func tile_at(tx: int, ty: int) -> int:
	if in_interior():
		var w: int = interior["w"]
		var h: int = interior["h"]
		if tx < 0 or ty < 0 or tx >= w or ty >= h:
			return WALL
		return interior["tiles"][ty * w + tx]
	return T(tx, ty)


func is_solid(tx: int, ty: int) -> bool:
	var tt := tile_at(tx, ty)
	if tt == GATE and G.flag("gate_open"):
		return false
	if tt == CANYON and not jump.is_empty():
		return false
	return tt in SOLID


func build_interior(id: String) -> void:
	var d: Dictionary = interiors[id]
	var w: int = d["w"]
	var h: int = d["h"]
	var tiles := PackedByteArray()
	if d.has("tiles"):
		tiles = (d["tiles"] as PackedByteArray).duplicate()   # pre-built (big houses, zones)
	else:
		tiles.resize(w * h)
		for y in h:
			for x in w:
				var v: int = d["floor"]
				if y <= 1 or x == 0 or x == w - 1 or y == h - 1:
					v = d["wall"]
				tiles[y * w + x] = v
		tiles[(h - 1) * w + int(w / 2)] = EXIT
	for o in d.get("obj", []):
		var ow: int = o[3] if o.size() > 3 else 1
		var oh: int = o[4] if o.size() > 4 else 1
		for yy in range(o[2], o[2] + oh):
			for xx in range(o[1], o[1] + ow):
				tiles[yy * w + xx] = o[0]
	D.apply_to_interior(id, tiles, w, h)   # your furniture
	Zn.patch_tiles(id, tiles, w, h)
	interior = {"id": id, "w": w, "h": h, "tiles": tiles}


func set_area(area: String, tile: Vector2i, face: String = "down") -> void:
	G.area = area
	interior = {}
	if area != "out":
		build_interior(area)
	pos = Vector2(tile.x * TS + 8, tile.y * TS + 12)
	pet_pos = pos + Vector2(10, 4)
	dir = face
	shots.clear()
	if area != "out":
		rumblers.clear()
	refresh_npcs()
	update_music()
	Zn.on_set_area(area)


func refresh_npcs() -> void:
	npcs.clear()
	if G.area == "out":
		var night := G.is_night()
		for n in OUT_NPCS + Zn.OUT_NPCS:
			if n[5] == "day" and night:
				continue
			if not S.npc_visible(n[0]):
				continue
			npcs.append({"id": n[0], "pos": Vector2(n[1] * TS + 8, n[2] * TS + 12), "home": Vector2(n[1] * TS + 8, n[2] * TS + 12),
				"look": n[3], "name": n[4], "dir": "down", "wander": n[0] in ["jogger", "kid1", "lady", "dude"], "wt": randf() * 2.0})
	else:
		var d: Dictionary = interiors[G.area]
		for n in d["npc"]:
			if not S.npc_visible(n[0]):
				continue
			npcs.append({"id": n[0], "pos": Vector2(n[1] * TS + 8, n[2] * TS + 12), "home": Vector2(n[1] * TS + 8, n[2] * TS + 12),
				"look": n[3], "name": n[4], "dir": "down", "wander": false, "wt": 0.0})


func building_door(id: String) -> Vector2i:
	for k in door_at:
		if door_at[k] == id:
			return k
	return Vector2i(42, 32)


func exit_building(id: String) -> void:
	var d := building_door(id)
	set_area("out", Vector2i(d.x, d.y + 1), "down")
	Sfx.play("door")


func enter_building(id: String) -> void:
	var d: Dictionary = interiors[id]
	set_area(id, d.get("entry", Vector2i(int(d["w"] / 2), d["h"] - 2)), "up")
	Sfx.play("door")


func update_music() -> void:
	if G.mode != "world":
		return
	if G.area == "plant":
		Sfx.play_music("boss" if not G.flag("boss_done") else "town")
	elif G.area in ["art", "history", "rumble_museum"]:
		Sfx.play_music("museum")
	elif G.is_night() and G.area == "out":
		Sfx.play_music("night")
	else:
		Sfx.play_music("town")


# ================================================================== CAR
func car_pos() -> Vector2:
	return Vector2(G.car["x"], G.car["y"])


func place_car(tile: Vector2i) -> void:
	G.car["area"] = "out"
	G.car["x"] = tile.x * TS + 8.0
	G.car["y"] = tile.y * TS + 12.0


func car_busted() -> bool:
	return int(G.car["hp"]) <= 0


# ================================================================== PROCESS
func _process(delta: float) -> void:
	t += delta
	if G.mode != "world":
		return
	queue_redraw()
	if busy or G.ui.blocking():
		return
	# time
	G.play_time += delta
	if not Net.active:   # online, the host's clock runs the world (see net.gd)
		G.clock += delta * G.MINUTES_PER_SECOND
	if G.clock >= 1440.0:
		G.clock -= 1440.0
	var night := G.is_night()
	if night and not was_night:
		was_night = night
		run(S.on_night_start)
		return
	elif not night and was_night:
		was_night = night
		run(S.on_morning.bind(false))
		return
	was_night = night
	hit_cooldown = max(0.0, hit_cooldown - delta)
	ramp_warned = max(0.0, ramp_warned - delta)

	if G.take("menu"):
		run(S.pause_menu)
		return
	if G.take("map"):
		run(G.ui.show_map)
		return
	if Net.active and G.take("chat"):
		run(_chat_prompt)
		return
	if Net.active and G.take("emote"):
		run(_emote_menu)
		return
	if G.take("car"):
		_toggle_car()
		return
	if not jump.is_empty():
		_update_jump(delta)
		return
	_move(delta)
	if busy:
		return
	if G.take("ok"):
		_interact()
		return
	_update_npcs(delta)
	_update_pet(delta)
	X.tick(delta)
	_update_task(delta)
	if busy:
		return
	if G.area == "out":
		_update_rumblers(delta)
		_update_turrets(delta)
	elif Zn.is_zone(G.area):
		Zn.tick(delta)


func run(fn: Callable) -> void:
	if busy:
		return
	busy = true
	moving = false
	await fn.call()
	busy = false
	G.clear_input()


func _input_dir() -> Vector2:
	var v := Vector2.ZERO
	if G.held("left"): v.x -= 1
	if G.held("right"): v.x += 1
	if G.held("up"): v.y -= 1
	if G.held("down"): v.y += 1
	return v


func _move(delta: float) -> void:
	var v := _input_dir()
	moving = v != Vector2.ZERO
	if moving:
		if abs(v.x) > abs(v.y) or (v.x != 0 and v.y == 0):
			dir = "left" if v.x < 0 else "right"
		elif v.y != 0:
			dir = "up" if v.y < 0 else "down"
		anim_t += delta
	var speed := 72.0
	if Zn.is_zone(G.area):
		speed = Zn.move_speed(G.held("cancel") != Opt.auto_run)
	elif Lake.boating:
		speed = Lake.boat_speed()
	elif driving:
		speed = G.car_speed()
		if car_busted():
			speed = 35.0
		if float(G.car["fuel"]) <= 0.0:
			speed = 14.0
			if not fuel_warned and moving:
				fuel_warned = true
				G.ui.toast("Out of gas! You're pushing the kart. (Use a Gas Can, or press OK on it to call a tow.)", Color("ff8f6a"))
		else:
			fuel_warned = false
		if v.x != 0:
			G.car["flip"] = v.x < 0
	elif G.held("cancel") != Opt.auto_run:
		speed = 108.0
	if Opt.super_speed:
		speed *= 2.5
	if not moving:
		return
	var step := v.normalized() * speed * delta
	var before := pos
	_try_move(Vector2(step.x, 0))
	if busy:
		return
	_try_move(Vector2(0, step.y))
	if busy:
		return
	var moved := (pos - before).length()
	if driving:
		G.car["x"] = pos.x
		G.car["y"] = pos.y
		if float(G.car["fuel"]) > 0.0:
			G.car["fuel"] = max(0.0, float(G.car["fuel"]) - moved / TS * FUEL_PER_TILE)
		engine_timer -= delta
		if engine_timer <= 0.0:
			engine_timer = 0.28
			Sfx.play("engine", 0.8 + speed / 250.0)
		_check_ramp(v, speed)
	# exit interiors
	if in_interior():
		var ft := Vector2i(int(pos.x / TS), int(pos.y / TS))
		if tile_at(ft.x, ft.y) == EXIT:
			if G.area == "hometown":
				run(Lake.leave_hometown)
			elif Zn.is_zone(G.area):
				run(Zn.leave_zone)
			else:
				exit_building(G.area)


func _box(p: Vector2) -> Rect2:
	if Lake.boating:
		return Rect2(p.x - 6, p.y - 5, 12, 6)
	if driving:
		return Rect2(p.x - 7, p.y - 6, 14, 7)
	return Rect2(p.x - 5, p.y - 4, 10, 6)


func _try_move(d: Vector2) -> void:
	if d == Vector2.ZERO:
		return
	var np := pos + d
	var r := _box(np)
	var corners := [r.position, r.position + Vector2(r.size.x, 0), r.position + Vector2(0, r.size.y), r.end]
	if Lake.boating:
		for c in corners:
			if not Lake.boat_can_enter(tile_at(int(floor(c.x / TS)), int(floor(c.y / TS)))):
				return
		pos = np
		return
	for c in corners:
		var tx := int(floor(c.x / TS))
		var ty := int(floor(c.y / TS))
		var tt := tile_at(tx, ty)
		if tt == DOOR and not in_interior():
			if driving:
				G.ui.toast("Park your kart first! (Press F to hop out)")
				return
			if d.y < 0:
				var id: String = door_at.get(Vector2i(tx, ty), "")
				if id != "":
					run(S.try_enter.bind(id))
			return
		if tt == GATE and not G.flag("gate_open"):
			if d.x > 0 and abs(d.x) > 0:
				run(S.at_gate)
			return
		if is_solid(tx, ty):
			return
	# NPC blocking
	for n in npcs:
		if Rect2(n["pos"].x - 6, n["pos"].y - 5, 12, 7).intersects(r):
			return
	if not driving and G.area == "out" and G.car["owned"] and G.car["area"] == "out":
		var cp := car_pos()
		if Rect2(cp.x - 7, cp.y - 6, 14, 7).intersects(r) and not Rect2(cp.x - 7, cp.y - 6, 14, 7).intersects(_box(pos)):
			return
	pos = np


func _check_ramp(v: Vector2, speed: float) -> void:
	if v.x == 0:
		return
	var ft := Vector2i(int(pos.x / TS), int(pos.y / TS))
	if tile_at(ft.x, ft.y) != RAMP:
		return
	var ahead := Vector2i(ft.x + (1 if v.x > 0 else -1), ft.y)
	var ahead2 := Vector2i(ft.x + (2 if v.x > 0 else -2), ft.y)
	if tile_at(ahead.x, ahead.y) != CANYON and tile_at(ahead2.x, ahead2.y) != CANYON:
		return
	if speed >= 160.0 and not car_busted():
		var land_x := 157 if v.x > 0 else 148
		jump = {"from": pos, "to": Vector2(land_x * TS + 8, pos.y), "t": 0.0, "dur": 0.75}
		Sfx.play("jump")
	elif ramp_warned <= 0.0:
		ramp_warned = 3.0
		if car_busted():
			G.ui.toast("Your kart is too busted to jump!", Color("ff8f6a"))
		else:
			G.ui.toast("Not fast enough to jump the canyon! (Need Speed Lv 3)", Color("ff8f6a"))


func _update_jump(delta: float) -> void:
	jump["t"] += delta
	var k: float = clamp(jump["t"] / jump["dur"], 0.0, 1.0)
	pos = (jump["from"] as Vector2).lerp(jump["to"], k)
	G.car["x"] = pos.x
	G.car["y"] = pos.y
	if k >= 1.0:
		jump = {}
		Sfx.play("crash", 1.4)
		if not G.flag("jumped"):
			G.set_flag("jumped")
			G.ui.toast("WOOOO! You jumped the canyon!", Color("ffe066"))


func jump_height() -> float:
	if jump.is_empty():
		return 0.0
	var k: float = clamp(jump["t"] / jump["dur"], 0.0, 1.0)
	return sin(k * PI) * 26.0


func _toggle_car() -> void:
	if in_interior():
		return
	if Lake.boating:
		Lake.hop_off()
		return
	if driving:
		# hop out next to the car
		for off in [Vector2(0, 14), Vector2(0, -14), Vector2(16, 0), Vector2(-16, 0)]:
			var np: Vector2 = pos + off
			var r := Rect2(np.x - 5, np.y - 4, 10, 6)
			var ok := true
			for c in [r.position, r.end, r.position + Vector2(r.size.x, 0), r.position + Vector2(0, r.size.y)]:
				if is_solid(int(floor(c.x / TS)), int(floor(c.y / TS))):
					ok = false
			if ok:
				driving = false
				pos = np
				Sfx.play("door")
				return
		G.ui.toast("No room to hop out here!")
		return
	if G.car["owned"] and G.car["area"] == "out" and car_pos().distance_to(pos) < 26:
		driving = true
		pos = car_pos()
		Sfx.play("engine")
		if not G.flag("drive_tip"):
			G.set_flag("drive_tip")
			G.ui.toast("Driving! Watch your fuel (top right). F to hop out.", Color("7fd8ff"))


# ================================================================== INTERACT
func _front_tile() -> Vector2i:
	var off := {"up": Vector2(0, -12), "down": Vector2(0, 10), "left": Vector2(-12, -2), "right": Vector2(12, -2)}
	var p: Vector2 = pos + off[dir]
	return Vector2i(int(floor(p.x / TS)), int(floor(p.y / TS)))


func npc_at_tile(tp: Vector2i) -> Dictionary:
	for n in npcs:
		var nt := Vector2i(int(n["pos"].x / TS), int(n["pos"].y / TS))
		if nt == tp:
			return n
	return {}


func _interact() -> void:
	var ft := _front_tile()
	if X.pet_name() != "" and not driving:
		var fp := Vector2(ft.x * TS + 8, ft.y * TS + 8)
		if fp.distance_to(pet_pos) < 16:
			run(X.pet_pet)
			return
	if in_interior():
		var hp := D.pet_at(Vector2(ft.x * TS + 8, ft.y * TS + 8))
		if not hp.is_empty():
			run(D.pet_house_pet.bind(hp))
			return
	if G.area == "out" and not driving:
		var cr := J.critter_at(Vector2(ft.x * TS + 8, ft.y * TS + 8))
		if not cr.is_empty():
			run(J.pet_critter.bind(cr))
			return
	var n := npc_at_tile(ft)
	if n.is_empty() and tile_at(ft.x, ft.y) == COUNTER:
		var d := {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}
		n = npc_at_tile(ft + d[dir])
	if not n.is_empty():
		_face_npc(n)
		run(S.talk.bind(n["id"]))
		return
	# your car
	if G.area == "out" and G.car["owned"] and not driving and car_pos().distance_to(pos) < 26:
		run(S.car_menu)
		return
	var tt := tile_at(ft.x, ft.y)
	if Lake.boating:
		run(Lake.boat_menu)
		return
	if Zn.is_zone(G.area) and Zn.pickup_at(ft):
		run(Zn.pickup.bind(ft))
		return
	if Zn.handles_tile(tt):
		run(Zn.interact_tile.bind(tt, ft))
		return
	if Hm.handles_tile(tt):
		run(Hm.interact_tile.bind(tt, ft))
		return
	if driving:
		if tt == PUMP:
			run(S.interact_tile.bind("pump", ft))
		else:
			run(S.car_menu)
		return
	var key := ""
	match tt:
		DOOR:
			var id: String = door_at.get(ft, "")
			if id != "":
				run(S.try_enter.bind(id))
				return
		PUMP: key = "pump"
		BED: key = "bed"
		TV: key = "tv"
		FRIDGE: key = "fridge"
		ARCADE: key = "arcade"
		SHELF: key = "shelf"
		CANDY_SHELF: key = "candy_shelf"
		BUS_SIGN: key = "bus_sign"
		BENCH: key = "bench"
		SIGN: key = "sign"
		GATE: key = "gate"
		TOOLS: key = "tools"
		BUSH: key = "bush"
		WATER: key = "water"
		LOLLI_TREE: key = "lolli_tree"
		BELL: key = "bell"
		BOARD: key = "board"
		DESK: key = "desk"
		CONVEYOR: key = "conveyor"
		STOVE: key = "stove"
		MAILBOX: key = "mailbox"
		PAINTING: key = "painting"
		MUSHROOM: key = "mushroom"
		LOG: key = "log"
		CAMPFIRE: key = "campfire"
		BERRY: key = "berry"
		STAMP: key = "stamp"
		TELESCOPE: key = "telescope"
		FALLS: key = "falls"
		STUMP: key = "stump"
		FURNI: key = "furni"
		COOLER: key = "cooler"
		SODA_TABLE: key = "soda_table"
		PEDESTAL: key = "pedestal"
		PLAQUE: key = "plaque"
		CASE: key = "case"
		AQUARIUM: key = "aquarium"
	if key != "":
		run(S.interact_tile.bind(key, ft))
		return
	# pickups
	if G.area == "out" and S.pickup_at(ft):
		run(S.pickup.bind(ft))


func _update_pet(delta: float) -> void:
	if X.pet_name() == "":
		return
	if pet_pos == Vector2.ZERO or pet_pos.distance_to(pos) > 160:
		pet_pos = pos + Vector2(10, 4)
	var back := {"up": Vector2(0, 14), "down": Vector2(0, -12), "left": Vector2(14, 2), "right": Vector2(-14, 2)}
	var target: Vector2 = pos + back[dir]
	if driving:
		target = pos + Vector2(0, 10)
	var to := target - pet_pos
	pet_moving = to.length() > 6
	if pet_moving:
		var spd: float = clamp(to.length() * 4.0, 20.0, 240.0)
		pet_pos += to.normalized() * min(spd * delta, to.length())
		if absf(to.x) > 1:
			pet_flip = to.x < 0


func _face_npc(n: Dictionary) -> void:
	var d: Vector2 = pos - n["pos"]
	if abs(d.x) > abs(d.y):
		n["dir"] = "right" if d.x > 0 else "left"
	else:
		n["dir"] = "down" if d.y > 0 else "up"


func _update_npcs(delta: float) -> void:
	for n in npcs:
		if not n["wander"]:
			continue
		n["wt"] -= delta
		if n["wt"] <= 0:
			n["wt"] = randf_range(1.0, 3.0)
			var tgt: Vector2 = n["home"] + Vector2(randf_range(-40, 40), randf_range(-24, 24))
			n["target"] = tgt
		if n.has("target"):
			var to: Vector2 = n["target"] - n["pos"]
			if to.length() > 2:
				var np: Vector2 = n["pos"] + to.normalized() * 30.0 * delta
				var tt := Vector2i(int(np.x / TS), int(np.y / TS))
				if not is_solid(tt.x, tt.y) and Rect2(np.x - 6, np.y - 5, 12, 7).intersects(_box(pos)) == false:
					n["pos"] = np
					n["moving"] = true
					if abs(to.x) > abs(to.y):
						n["dir"] = "right" if to.x > 0 else "left"
					else:
						n["dir"] = "down" if to.y > 0 else "up"
				else:
					n.erase("target")
			else:
				n["moving"] = false
				n.erase("target")


# ================================================================== RUMBLERS
func _update_rumblers(delta: float) -> void:
	if not G.rumble_active():
		if not rumblers.is_empty():
			rumblers.clear()
		return
	var on_highway := pos.x > CITY_EDGE * TS
	var max_r := mini(4 + G.nights, 11)
	if on_highway:
		max_r = 5
	if pos.x > 170 * TS:
		max_r = 0
	spawn_timer -= delta
	if Net.active and max_r > 0:
		max_r = int(ceil(max_r * 1.5))   # online is harder: more rumblers
	if rumblers.size() < max_r and spawn_timer <= 0.0:
		spawn_timer = 1.2
		_spawn_rumbler(on_highway)
	# special Pete
	if G.nights >= 3 and not G.clues.get("pete", false) and not on_highway and not G.flag("rumble_over"):
		var has_pete := false
		for r in rumblers:
			if r["id"] == "pete":
				has_pete = true
		if not has_pete and randf() < 0.004:
			_spawn_rumbler(false, "pete")
	var i := rumblers.size() - 1
	while i >= 0:
		var r: Dictionary = rumblers[i]
		var to: Vector2 = pos - r["pos"]
		var dist := to.length()
		if dist > 26 * TS:
			rumblers.remove_at(i)
			i -= 1
			continue
		r["stun"] = max(0.0, r["stun"] - delta)
		r["anim"] += delta
		if r["stun"] <= 0.0:
			var vel := Vector2.ZERO
			if r["friendly"]:
				r["wt"] -= delta
				if r["wt"] <= 0:
					r["wt"] = randf_range(1, 3)
					r["wdir"] = Vector2.RIGHT.rotated(randf() * TAU)
				vel = r["wdir"] * 25.0
			elif dist < 10 * TS:
				vel = to.normalized() * r["speed"]
			else:
				r["wt"] -= delta
				if r["wt"] <= 0:
					r["wt"] = randf_range(1, 3)
					r["wdir"] = Vector2.RIGHT.rotated(randf() * TAU)
				vel = r["wdir"] * 30.0
			var np: Vector2 = r["pos"] + vel * delta
			var tt := Vector2i(int(floor(np.x / TS)), int(floor(np.y / TS)))
			if not is_solid(tt.x, tt.y) and T(tt.x, tt.y) != TURRET:
				r["pos"] = np
			else:
				r["wdir"] = -r["wdir"]
		# collide with player
		if not r["friendly"] and dist < 12 and hit_cooldown <= 0.0 and jump.is_empty():
			if driving:
				_car_hit_rumbler(r)
			else:
				rumblers.remove_at(i)
				hit_cooldown = 2.0
				run(S.night_battle.bind(r["id"]))
				return
		i -= 1


func _spawn_rumbler(highway: bool, forced: String = "") -> void:
	for attempt in 12:
		var ang := randf() * TAU
		var d := randf_range(11, 16) * TS
		var p := pos + Vector2(cos(ang), sin(ang)) * d
		var tx := int(p.x / TS)
		var ty := int(p.y / TS)
		if is_solid(tx, ty) or tx >= 170:
			continue
		if not highway and tx >= CITY_EDGE:
			continue
		var tt := T(tx, ty)
		if tt == WATER or tt == CANYON:
			continue
		var id := forced
		if id == "":
			id = Data.night_pool(G.nights + 1, highway).pick_random()
		var friendly := false
		if forced == "" and G.helpers.size() > 0 and randf() < clamp(G.helpers.size() * 0.04, 0.0, 0.4):
			friendly = true
		if G.flag("villain") and forced == "":
			# you're the Rumble boss: rumblers work for you, the cops hunt you
			if randf() < 0.45:
				id = "cop"
			else:
				friendly = true
		var spd: float = 62.0 + mini(G.nights, 8) * 2.5
		if id == "donut":
			spd = 110.0
		rumblers.append({"id": id, "pos": p, "speed": spd, "stun": 0.0, "anim": randf(), "friendly": friendly,
			"wt": 0.0, "wdir": Vector2.RIGHT})
		return


func _car_hit_rumbler(r: Dictionary) -> void:
	var push: Vector2 = (r["pos"] - pos).normalized()
	if push == Vector2.ZERO:
		push = Vector2.UP
	r["pos"] += push * 28.0
	r["stun"] = 2.0
	hit_cooldown = 0.6
	var arm := int(G.car["armor"])
	var fast := car_vel_estimate() > G.car_speed() * 0.7
	if arm >= 2 and fast:
		Sfx.play("bonk")
		G.ui.toast("BUMP! Your armored kart knocks them aside.", Color("7fd8ff"))
		return
	var dmg := maxi(1, 8 - arm * 2)
	G.car["hp"] = max(0, int(G.car["hp"]) - dmg)
	Sfx.play("crash")
	if int(G.car["hp"]) <= 0:
		G.ui.toast("Your kart got BUSTED by candy! It can only crawl now. Get it repaired!", Color("ff6a6a"))
	else:
		G.ui.toast("SPLAT! Candy hits your kart. (-%d kart HP)" % dmg, Color("ffb0b0"))


func car_vel_estimate() -> float:
	return G.car_speed() if moving else 0.0


# ================================================================== TURRETS
func _update_turrets(delta: float) -> void:
	if G.flag("boss_done") or pos.x < 165 * TS:
		shots.clear()
		return
	var door := building_door("plant")
	var door_p := Vector2(door.x * TS + 8, door.y * TS + 16)
	var safe := pos.distance_to(door_p) < 3 * TS
	for tp in TURRETS:
		var tpos := Vector2(tp.x * TS + 8, tp.y * TS + 8)
		var cd: float = turret_cd.get(tp, randf() * 1.2)
		cd -= delta
		if cd <= 0.0:
			cd = 1.5
			if tpos.distance_to(pos) < 10 * TS and not safe:
				var vel := (pos + Vector2(0, -6) - tpos).normalized() * 120.0
				shots.append({"pos": tpos, "vel": vel, "life": 3.0})
				Sfx.play("shot")
		turret_cd[tp] = cd
	var i := shots.size() - 1
	while i >= 0:
		var s: Dictionary = shots[i]
		s["pos"] += s["vel"] * delta
		s["life"] -= delta
		var hit := (s["pos"] as Vector2).distance_to(pos + Vector2(0, -6)) < 9
		if hit and jump.is_empty():
			shots.remove_at(i)
			_turret_hit()
			if busy:
				return
		elif s["life"] <= 0:
			shots.remove_at(i)
		i -= 1


func _turret_hit() -> void:
	if driving:
		var arm := int(G.car["armor"])
		var dmg := maxi(2, 12 - arm * 2)
		G.car["hp"] = max(0, int(G.car["hp"]) - dmg)
		Sfx.play("crash")
		if int(G.car["hp"]) <= 0:
			G.ui.toast("Peppermint blast! Your kart is BUSTED!", Color("ff6a6a"))
		else:
			G.ui.toast("Peppermint hit! (-%d kart HP)" % dmg, Color("ffb0b0"))
	elif not Opt.god_mode:
		G.hp -= 4
		Sfx.play("hurt")
		if G.hp <= 0:
			G.hp = 0
			run(S.lose_wake.bind("You got pelted by peppermints until you got dizzy..."))


# ================================================================== DRAW
func cam() -> Vector2:
	if in_interior():
		var w: float = interior["w"] * TS
		var h: float = interior["h"] * TS
		# small rooms sit in the middle of the screen; big ones (v1.2 houses, the reef, space) scroll
		var ci := Vector2((w - VIEW.x) / 2.0, (h - VIEW.y) / 2.0 + 4)
		if w > VIEW.x:
			ci.x = clampf(pos.x - VIEW.x / 2.0, -8.0, w - VIEW.x + 8.0)
		if h > VIEW.y + 8.0:
			ci.y = clampf(pos.y - VIEW.y / 2.0, -8.0, h - VIEW.y + 8.0)
		return ci.round()
	var c := pos - VIEW / 2.0
	c.x = clamp(c.x, 0, W * TS - VIEW.x)
	c.y = clamp(c.y, 0, H * TS - VIEW.y)
	return c.round()


func to_screen(p: Vector2, c: Vector2) -> Vector2:
	return ((p - c) * ZOOM).round()


func _draw() -> void:
	if G.mode != "world":
		return
	var c := cam()
	var x0 := int(floor(c.x / TS)) - 1
	var y0 := int(floor(c.y / TS)) - 1
	var x1 := x0 + int(VIEW.x / TS) + 3
	var y1 := y0 + int(VIEW.y / TS) + 3
	var sz := Vector2(TS, TS) * ZOOM
	if in_interior():
		draw_rect(Rect2(0, 0, 640, 360), Zn.back_color(G.area))
	for ty in range(y0, y1):
		for tx in range(x0, x1):
			var tt := tile_at(tx, ty)
			if tt == BLDG or tt == DOOR:
				continue
			var tname: String = TILE_TEX.get(tt, "grass")
			var vi := 0
			if not in_interior() and tx >= 0 and ty >= 0 and tx < W and ty < H:
				vi = variant[ty * W + tx]
			if in_interior() and (tx < 0 or ty < 0 or tx >= interior["w"] or ty >= interior["h"]):
				continue
			var sp := to_screen(Vector2(tx * TS, ty * TS), c)
			# under-layer for tiles that have transparent parts
			if tt in OVER_FLOOR and in_interior():
				draw_texture_rect(Art.tile_tex(TILE_TEX[interior_floor()]), Rect2(sp, sz), false)
			elif tt in [HATCH, CRATER, PALM, STARTREE] and not in_interior():
				var und := "water" if tt == HATCH else ("moondust" if tt == CRATER else ("stargrass" if tt == STARTREE else ("jungle" if ty >= Zn.SOUTH2 - 2 else "grass")))
				draw_texture_rect(Art.tile_tex(und, t, vi), Rect2(sp, sz), false)
			elif tt in [LAMP, BENCH, BUS_SIGN] and not in_interior():
				var under := "grass"
				if tx >= 15 and tx <= 34 and ty >= 11 and ty <= 28:
					under = "grass"
				for nb in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
					if T(tx + nb.x, ty + nb.y) == PATH:
						under = "path"
				draw_texture_rect(Art.tile_tex(under, t, vi), Rect2(sp, sz), false)
			draw_texture_rect(Art.tile_tex(tname, t, vi), Rect2(sp, sz), false)
			if tt == ROAD:
				_draw_lane(tx, ty, sp)
			elif in_interior() and tt in [PAINTING, CASE, AQUARIUM]:
				_draw_exhibit(tt, Vector2i(tx, ty), sp)
	if not in_interior():
		_draw_buildings(c)
	# entities sorted by y
	var ents := []
	# (only things near the screen: much less work on phones with the big map)
	var vr := Rect2(c - Vector2(64, 64), Vector2(640, 360) / ZOOM + Vector2(128, 144))
	for n in npcs:
		if vr.has_point(n["pos"]):
			ents.append(["npc", n["pos"].y, n])
	if G.area == "out":
		for r in rumblers:
			if vr.has_point(r["pos"]):
				ents.append(["rum", r["pos"].y, r])
		if G.car["owned"] and G.car["area"] == "out" and not driving:
			ents.append(["car", G.car["y"], null])
		for p in S.pickups_visible():
			if vr.has_point(Vector2(p.x * TS, p.y * TS)):
				ents.append(["pick", p.y * TS + 12.0, p])
		ents.append_array(Zn.out_ents())
		var gm := E.biz_level("gumball")
		for gi in mini(gm, GUMBALL_SPOTS.size()):
			var gid: String = GUMBALL_SPOTS[gi]
			if bld_by_id.has(gid):
				var gp: Vector2i = building_door(gid) + Vector2i(-2, 1)
				ents.append(["gumball", gp.y * TS + 12.0, gp])
	if in_interior():
		for d in X.decor_for(G.area):
			ents.append(["decor", d[2] * TS + 12.0, d])
	if X.pet_name() != "" and pet_pos != Vector2.ZERO:
		ents.append(["pet", pet_pos.y, null])
	for je in J.world_ents():
		ents.append(je)
	if in_interior():
		ents.append_array(D.world_pet_ents())
		ents.append_array(Zn.world_ents())
	if Net.active:
		for rid in Net.remotes:
			var rp: Dictionary = Net.remotes[rid]
			if str(rp.get("area", "")) == G.area and rp.has("pos"):
				ents.append(["remote", (rp["pos"] as Vector2).y, rp])
	ents.append(["player", pos.y, null])
	ents.sort_custom(func(a, b): return a[1] < b[1])
	for e in ents:
		match e[0]:
			"npc": _draw_npc(e[2], c)
			"rum": _draw_rumbler(e[2], c)
			"car": _draw_car(car_pos(), c, false)
			"player": _draw_player(c)
			"pick": _draw_pickup(e[2], c)
			"decor": _draw_decor(e[2], c)
			"gumball": _draw_sprite("gumball_machine", false, Vector2(e[2].x * TS + 8, e[2].y * TS + 12), c)
			"j": J.draw_ent(self, e[2], c)
			"remote": _draw_remote(e[2], c)
			"hpet": D.draw_pet(self, e[2], c)
			"zn": Zn.draw_ent(self, e[2], c)
			"pet": _draw_sprite("kitten", pet_flip, pet_pos, c, 1.0, Color.WHITE, absf(sin(t * 8.0)) * (1.5 if pet_moving else 0.0))
	for s in shots:
		var sp2 := to_screen(s["pos"], c)
		draw_circle(sp2, 7, Color("1d1424"))
		draw_circle(sp2, 6, Color("ffffff"))
		draw_arc(sp2, 4, t * 8.0, t * 8.0 + PI, 8, Color("e8364f"), 3.0)
	_draw_task_markers(c)
	if not in_interior() and str(G.xget("weather", "")) == "sprinkles":
		var cols := [Color("ff5fa2"), Color("7fd8ff"), Color("ffe066"), Color("8ef04a"), Color("ffffff")]
		for i in 70:
			var sx := fmod(i * 97.3 + t * 30.0, 660.0) - 10.0
			var sy := fmod(i * 53.7 + t * (140.0 + (i % 5) * 20.0), 380.0) - 10.0
			draw_rect(Rect2(sx, sy, 2, 6), cols[i % cols.size()])
	J.draw_overlay(self, c)
	Story2.draw_overlay(self)
	Zn.draw_overlay(self, c)
	D.draw_cursor(self, c)
	# night overlay
	if G.is_night() and not in_interior():
		draw_rect(Rect2(0, 0, 640, 360), Color(0.06, 0.04, 0.22, 0.48))
		for lp in lamp_spots:
			var lsp := to_screen(Vector2(lp.x * TS + 8, lp.y * TS + 2), c)
			if lsp.x > -80 and lsp.y > -80 and lsp.x < 720 and lsp.y < 440:
				draw_circle(lsp + Vector2(0, 20), 44, Color(1, 0.9, 0.5, 0.10))
				draw_circle(lsp, 10, Color(1, 0.95, 0.6, 0.35))
	elif G.is_night():
		draw_rect(Rect2(0, 0, 640, 360), Color(0.06, 0.04, 0.22, 0.18))
	else:
		# evening glow
		var m := G.clock
		if m > 19 * 60 and m < G.NIGHT_START:
			var k := (m - 19 * 60) / 120.0
			draw_rect(Rect2(0, 0, 640, 360), Color(1.0, 0.45, 0.3, 0.16 * k))
		elif m >= G.DAY_START and m < 7 * 60:
			var k2 := 1.0 - (m - G.DAY_START) / 60.0
			draw_rect(Rect2(0, 0, 640, 360), Color(1.0, 0.7, 0.5, 0.14 * k2))


func _draw_exhibit(tt: int, tp: Vector2i, sp: Vector2) -> void:
	if tt == PAINTING:
		var ptex: Texture2D = Art.tex.get("painting_%d" % X.painting_index(tp))
		if ptex:
			draw_texture_rect(ptex, Rect2(sp + Vector2(0, 2) * ZOOM, Vector2(16, 12) * ZOOM), false)
	elif tt == CASE:
		var ic := X.case_icon(tp)
		if ic != "":
			draw_texture_rect(Art.tex[ic], Rect2(sp + Vector2(4, 1) * ZOOM, Vector2(8, 8) * ZOOM), false)
	elif tt == AQUARIUM:
		var caught: Dictionary = G.xdict("fish_caught")
		var keys := caught.keys()
		for i in mini(3, keys.size()):
			var k := int(keys[(i + tp.x) % keys.size()])
			var fx := 3.0 + fmod(t * (6.0 + i * 2.0) + i * 5.0 + tp.x * 3.0, 9.0)
			var fy := 3.0 + i * 3.0 + sin(t * 2.0 + i) * 0.8
			var col: Color = [Color("ff8f6a"), Color("1d1424"), Color("e8364f"), Color("ff9ad0"), Color("fff0f6"), Color("8fd8ff"), Color("ffd030"), Color("ffffff")][k % 8]
			draw_rect(Rect2(sp + Vector2(fx, fy) * ZOOM, Vector2(3, 2) * ZOOM), col)


func interior_floor() -> int:
	return interiors[G.area]["floor"] if interiors.has(G.area) else FLOOR


func _draw_lane(tx: int, ty: int, sp: Vector2) -> void:
	# dashed center line between two-lane roads
	if T(tx, ty + 1) == ROAD and T(tx, ty - 1) != ROAD and T(tx - 1, ty) == ROAD and T(tx + 1, ty) == ROAD and tx % 2 == 0:
		draw_rect(Rect2(sp + Vector2(4, 30), Vector2(24, 4)), Color("e8e0f0"))
	elif T(tx + 1, ty) == ROAD and T(tx - 1, ty) != ROAD and T(tx, ty - 1) == ROAD and T(tx, ty + 1) == ROAD and ty % 2 == 0:
		draw_rect(Rect2(sp + Vector2(30, 4), Vector2(4, 24)), Color("e8e0f0"))


func _draw_buildings(c: Vector2) -> void:
	var view := Rect2(c - Vector2(TS * 2, TS * 2), VIEW + Vector2(TS * 4, TS * 4))
	for b in BUILDINGS + Zn.BUILDINGS:
		var r := Rect2(b["x"] * TS, b["y"] * TS, b["w"] * TS, b["h"] * TS)
		if not r.intersects(view):
			continue
		var sp := to_screen(r.position, c)
		var ss := r.size * ZOOM
		var roof := Color("#" + b["roof"])
		var wall := Color("#" + b["wall"])
		var roof_h: float = max(1.0, b["h"] - 3) * TS * ZOOM
		# shadow
		draw_rect(Rect2(sp + Vector2(6, 6), ss), Color(0, 0, 0, 0.18))
		# wall
		draw_rect(Rect2(sp, ss), wall)
		# roof with stripes
		draw_rect(Rect2(sp, Vector2(ss.x, roof_h)), roof)
		var i := 0
		var stripe := 16.0
		while i * stripe < roof_h:
			if i % 2 == 0:
				draw_rect(Rect2(sp + Vector2(0, i * stripe), Vector2(ss.x, stripe / 2.0)), roof.lightened(0.12))
			i += 1
		draw_rect(Rect2(sp + Vector2(0, roof_h - 6), Vector2(ss.x, 6)), roof.darkened(0.3))
		# frosting drip on the roof edge
		var dx := 0.0
		while dx < ss.x:
			var dh := 6.0 + fmod(dx * 7.3, 10.0)
			draw_rect(Rect2(sp + Vector2(dx, roof_h - 6), Vector2(10, dh)), Color(1, 1, 1, 0.85))
			dx += 18.0
		# windows
		var wy := sp.y + roof_h + 10
		var door_x: float = sp.x + (int(b["w"] / 2)) * TS * ZOOM
		var lit := G.is_night()
		var door_top := sp.y + ss.y - TS * ZOOM
		while wy + 22 < sp.y + ss.y - 6:
			var wx := sp.x + 12
			var near_door := wy + 24 > door_top
			while wx + 20 < sp.x + ss.x - 6:
				if not near_door or absf(wx + 10 - (door_x + 16)) > 26:
					draw_rect(Rect2(wx - 2, wy - 2, 24, 24), wall.darkened(0.35))
					draw_rect(Rect2(wx, wy, 20, 20), Color("ffe9a0") if lit else Color("9ad8ff"))
					draw_rect(Rect2(wx + 9, wy, 2, 20), wall.darkened(0.35))
				wx += 34
			wy += 36
		# door
		var dsp := Vector2(door_x, sp.y + ss.y - TS * ZOOM)
		draw_rect(Rect2(dsp + Vector2(4, 2), Vector2(24, 30)), Color("5a3420"))
		draw_rect(Rect2(dsp + Vector2(7, 5), Vector2(18, 27)), Color("8a5a3a") if b["id"] != "plant" else Color("3a3a48"))
		draw_rect(Rect2(dsp + Vector2(20, 18), Vector2(3, 3)), Color("ffe066"))
		# sign
		var nm: String = b["name"]
		if b["id"] == "plant" and E.biz_level("park") > 0:
			nm = "PEPPERMINT THEME PARK"
		if nm != "":
			var tw := Art.text_width(nm, 1) + 10
			var spos := Vector2(sp.x + ss.x / 2.0 - tw / 2.0, sp.y + roof_h - 22)
			draw_rect(Rect2(spos, Vector2(tw, 14)), Color("1d1424"))
			draw_rect(Rect2(spos + Vector2(1, 1), Vector2(tw - 2, 12)), Color("fffaf0"))
			Art.draw_text(self, spos + Vector2(5, 3), nm, Color("1d1424"), 1)
		if not b["night"] and G.is_night() and b["name"] != "":
			Art.draw_text(self, dsp + Vector2(-8, -12), "CLOSED", Color("ff6a6a"), 1, true)


func _sprite_key(look: String, d: String, frame: int) -> Array:
	# returns [key, flip]
	var flip := false
	var dd := d
	if d == "left" or d == "right":
		dd = "side"
		flip = d == "left"
	var k := "%s_%s_%d" % [look, dd, frame]
	if Art.tex.has(k):
		return [k, flip]
	return [look, flip if dd == "side" else false]


func _draw_sprite(key: String, flip: bool, feet: Vector2, c: Vector2, scale: float = 1.0, mod: Color = Color.WHITE, lift: float = 0.0) -> void:
	var tx: Texture2D = Art.tex.get(key)
	if tx == null:
		return
	var sz := Vector2(tx.get_width(), tx.get_height()) * ZOOM * scale
	var sp := to_screen(feet, c) - Vector2(sz.x / 2.0, sz.y - 4 + lift * ZOOM)
	# shadow
	draw_rect(Rect2(to_screen(feet, c) + Vector2(-sz.x * 0.3, -4), Vector2(sz.x * 0.6, 6)), Color(0, 0, 0, 0.22))
	if flip:
		# mirror in place (a negative-width rect flips but also shifts the sprite in Godot 4)
		draw_set_transform(sp + Vector2(sz.x, 0), 0.0, Vector2(-1, 1))
		draw_texture_rect(tx, Rect2(Vector2.ZERO, sz), false, mod)
		draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	else:
		draw_texture_rect(tx, Rect2(sp, sz), false, mod)


func _walk_frame(at: float, mov: bool) -> int:
	if not mov:
		return 0
	return [1, 0, 2, 0][int(at * 8.0) % 4]


func _draw_player(c: Vector2) -> void:
	if Net.active:
		_draw_bubble(to_screen(pos, c), Net.bubble_for(Net.my_id), -44.0)
	if Lake.boating:
		_draw_boat(pos, c, Lake.boat_model(), G.player_look(), moving)
		return
	if driving:
		_draw_car(pos, c, true)
		return
	var f := _walk_frame(anim_t, moving)
	var sk := _sprite_key(G.player_look(), dir, f)
	var mod := Color.WHITE
	if hit_cooldown > 0 and int(hit_cooldown * 10) % 2 == 0:
		mod = Color(1, 1, 1, 0.5)
	if Zn.draw_player(self, c, sk, mod):
		return   # flying your spaceship
	_draw_sprite(sk[0], sk[1], pos, c, 2.0 if Opt.giant else 1.0, mod, Zn.player_lift())
	Zn.draw_helmet(self, c)
	var hat := str(G.xget("hat", ""))
	if hat != "" and Art.tex.has("hat_" + hat):
		var ht: Texture2D = Art.tex["hat_" + hat]
		var hs := Vector2(ht.get_width(), ht.get_height()) * ZOOM
		var head := to_screen(pos, c) + Vector2(-hs.x / 2.0, -16 * ZOOM - hs.y + 6 * ZOOM)
		if hat == "propeller" and moving:
			draw_rect(Rect2(head + Vector2(-4 + sin(t * 30.0) * 6.0, 0), Vector2(hs.x + 8, 2)), Color("ffe066"))
		draw_texture_rect(ht, Rect2(head, hs), false, mod)


func _draw_boat(p: Vector2, c: Vector2, model: String, look: String, mv: bool) -> void:
	var bob := sin(t * 3.0) * 1.0
	var key := "boat_" + model
	if not Art.tex.has(key):
		key = "boat_rowboat"
	var sp := to_screen(p, c)
	# wake ripples
	if mv:
		for i in 3:
			var a := fmod(t * 2.0 + i * 0.33, 1.0)
			draw_arc(sp + Vector2(0, 6), 10 + a * 18, 0.2, PI - 0.2, 10, Color(1, 1, 1, 0.45 * (1.0 - a)), 2.0)
	var sk := _sprite_key(look, "down", 0)
	if model != "sub":
		_draw_sprite(sk[0], false, p + Vector2(0, -2 + bob), c, 0.9)
	_draw_sprite(key, dir == "left", p + Vector2(0, 10 + bob), c, 1.5)


func _chat_prompt() -> void:
	var txt: String = await G.ui.enter_name("Say something:", 40)
	Net.say_chat(txt)


func _emote_menu() -> void:
	var i = await G.ui.menu("EMOTE", Net.EMOTES)
	if i >= 0:
		Net.say_chat(Net.EMOTES[i])


func _draw_bubble(sp: Vector2, text: String, y: float) -> void:
	if text == "":
		return
	var tw := Art.text_width(text, 1)
	var r := Rect2(sp + Vector2(-tw / 2.0 - 5, y - 16), Vector2(tw + 10, 14))
	draw_rect(r.grow(1), Color("1d1424"))
	draw_rect(r, Color("fffaf0"))
	draw_colored_polygon(PackedVector2Array([sp + Vector2(-4, y - 2), sp + Vector2(4, y - 2), sp + Vector2(0, y + 4)]), Color("fffaf0"))
	Art.draw_text(self, r.position + Vector2(5, 3), text, Color("1d1424"), 1)


## Another online player (drawn with their name above them).
func _draw_remote(r: Dictionary, c: Vector2) -> void:
	var p: Vector2 = r["pos"]
	var sp := to_screen(p, c)
	if sp.x < -60 or sp.x > 700 or sp.y < -80 or sp.y > 440:
		return
	var head_y := -40.0
	if str(r.get("boat", "")) != "":
		_draw_boat(p, c, str(r["boat"]), str(r.get("look", "player")), bool(r.get("moving", false)))
		head_y = -46.0
	elif bool(r.get("driving", false)):
		_draw_sprite(G.car_tex_key(str(r.get("cm", "kart")), int(r.get("car", 1))), str(r.get("dir", "")) == "left", p + Vector2(0, 2), c, 1.0, Color.WHITE, 3.0 if str(r.get("cm", "")) == "saucer" else 0.0)
		head_y = -44.0
	else:
		var f := _walk_frame(t + float(hash(str(r.get("name", "")))) * 0.001, bool(r.get("moving", false)))
		var pre := Look.remote_prefix(int(r.get("id", 0)), r.get("lk", {}))
		var sk := _sprite_key(pre + str(r.get("look", "player")), str(r.get("dir", "down")), f)
		_draw_sprite(sk[0], sk[1], p, c)
		var hat := str(r.get("hat", ""))
		if hat != "" and Art.tex.has("hat_" + hat):
			var ht: Texture2D = Art.tex["hat_" + hat]
			var hs := Vector2(ht.get_width(), ht.get_height()) * ZOOM
			draw_texture_rect(ht, Rect2(sp + Vector2(-hs.x / 2.0, -16 * ZOOM - hs.y + 6 * ZOOM), hs), false)
			head_y = -48.0
	_draw_bubble(sp, Net.bubble_for(int(r.get("id", 0))), head_y - 8)
	var nm := str(r.get("name", "?"))
	var tw := Art.text_width(nm, 1)
	draw_rect(Rect2(sp + Vector2(-tw / 2.0 - 3, head_y - 3), Vector2(tw + 6, 12)), Color(0.11, 0.08, 0.14, 0.75))
	Art.draw_text(self, sp + Vector2(-tw / 2.0, head_y - 1), nm, Color("7fd8ff"), 1)
	if str(r.get("mode", "")) == "battle":
		Art.draw_text(self, sp + Vector2(-6, head_y - 16), "!", Color("ff5f7a"), 2, true)


func _draw_car(p: Vector2, c: Vector2, active: bool) -> void:
	var key := G.car_tex_key()
	var lift := jump_height() if active else 0.0
	if G.car_model() == "saucer":
		lift += 3.0 + sin(t * 3.0) * 1.5   # it hovers!
	var mod := Color.WHITE
	if car_busted():
		mod = Color(0.6, 0.6, 0.6)
	_draw_sprite(key, bool(G.car["flip"]), p + Vector2(0, 2), c, 1.0, mod, lift)
	var sp := to_screen(p, c)
	if active and moving and int(G.car["speed"]) >= 3:
		var back := 1.0 if bool(G.car["flip"]) else -1.0
		draw_circle(sp + Vector2(back * 18, -10 - lift * ZOOM), 3 + sin(t * 30) * 1.5, Color("ffb030"))
	if car_busted():
		draw_circle(sp + Vector2(0, -34 - sin(t * 3) * 4), 5, Color(0.5, 0.5, 0.55, 0.7))


func _draw_npc(n: Dictionary, c: Vector2) -> void:
	var f := _walk_frame(t + n["home"].x, n.get("moving", false))
	var sk := _sprite_key(n["look"], n["dir"], f)
	var bob := 0.0
	if not Art.tex.has("%s_down_0" % n["look"]):
		bob = round(abs(sin(t * 3.0 + n["home"].x)) * 1.0)
	_draw_sprite(sk[0], sk[1], n["pos"], c, 1.0, Color.WHITE, bob)
	# quest marker
	if S.npc_has_news(n["id"]):
		var sp := to_screen(n["pos"], c)
		var yy: float = -44 - absf(sin(t * 4.0)) * 4
		if n["look"] == "boss":
			yy -= 18
		Art.draw_text(self, sp + Vector2(-5, yy), "!", Color("ffe066"), 2, true)


func _draw_rumbler(r: Dictionary, c: Vector2) -> void:
	var look: String = Data.ENEMIES[r["id"]]["sprite"]
	var hop: float = abs(sin(r["anim"] * 9.0)) * 3.0
	var mod := Color.WHITE
	if r["friendly"]:
		mod = Color(0.75, 1.0, 0.75)
	elif r["stun"] > 0:
		mod = Color(0.7, 0.7, 1.0)
	_draw_sprite(look, (pos.x < r["pos"].x), r["pos"], c, 1.0, mod, hop)
	var sp := to_screen(r["pos"], c)
	if r["friendly"]:
		Art.draw_text(self, sp + Vector2(-4, -48), "♥", Color("ff8fb0"), 1)
	elif r["id"] == "pete":
		Art.draw_text(self, sp + Vector2(-5, -52), "!", Color("ffe066"), 2, true)
	elif r["stun"] > 0:
		Art.draw_text(self, sp + Vector2(-8, -48), "@@", Color("ffffff"), 1)


func _draw_decor(d: Array, c: Vector2) -> void:
	var key: String = d[0]
	var feet := Vector2(d[1] * TS + 8, d[2] * TS + 6)
	var tx: Texture2D = Art.tex.get(key)
	if tx == null:
		return
	var sz: Vector2 = Vector2(tx.get_width(), tx.get_height()) * ZOOM * float(d[3])
	var sp := to_screen(feet, c) - Vector2(sz.x / 2.0, sz.y)
	draw_texture_rect(tx, Rect2(sp, sz), false, d[4])
	# a little shine
	if int(t * 1.5) % 4 == 0:
		draw_rect(Rect2(sp + Vector2(sz.x * 0.3, sz.y * 0.2), Vector2(3, 3)), Color(1, 1, 1, 0.8))


func _draw_pickup(p: Vector2i, c: Vector2) -> void:
	var sp := to_screen(Vector2(p.x * TS + 8, p.y * TS + 10), c)
	var tx: Texture2D = Art.tex.get(S.pickup_tex(p), Art.tex["wallet"])
	draw_texture_rect(tx, Rect2(sp - Vector2(8, 8), Vector2(16, 16)), false)
	if int(t * 3) % 2 == 0:
		draw_texture_rect(Art.tex["sparkle"], Rect2(sp + Vector2(4, -14), Vector2(10, 10)), false)
