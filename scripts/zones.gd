extends Node
## v1.2 "The Biggest Update": new land + whole new places to explore.  Autoload "Zn".
##   New land on the map (generated in gen_world):
##     Starfall Heights (north-east): Space Center + launch pad, Space Academy, Cosmo's Rockets, Observatory,
##                                    Starlight Estate (mega home), Nova's crash site.
##     Sugar Coast (east):            Dive Shop + pier, Lighthouse, Saltwater Taffy, Soda Sea Aquarium,
##                                    Coral Villa (home), the Soda Sea (sail it, dive in it).
##     Gummy Jungle (south):          Jungle Temple, Explorer Camp, Banana Hut, a river, jungle gems.
##   Zones (big areas you travel to, built like interiors but they scroll):
##     reef (the Sugar Deep, underwater), wreck (a sunken ship), temple (lever puzzle),
##     orbit (fly your spaceship), moon (the Candy Moon), jawbreaker (Planet Jawbreaker, crystal mining).

const EAST := 263        # first column of the new east land
const OCEAN := 338       # Soda Sea starts here
const SOUTH2 := 282      # Gummy Jungle starts here
const COAST_ROAD_X := 296
const JUNGLE_ROAD_Y := 300
const RIVER_Y := 318
const PIER_Y := 170
const DIVE_SPOT := Vector2i(347, PIER_Y)
const LAUNCH_PAD := Rect2i(316, 10, 11, 12)
const CRASH := Vector2i(340, 92)
const ZONES := ["reef", "wreck", "temple", "orbit", "moon", "jawbreaker"]
const ZONE_NAMES := {"reef": "THE SUGAR DEEP", "wreck": "THE SUNKEN GALLEON", "temple": "THE JUNGLE TEMPLE",
	"orbit": "SPACE!", "moon": "THE CANDY MOON", "jawbreaker": "PLANET JAWBREAKER"}
const NEW_PUMPS := [Vector2i(302, 178), Vector2i(306, 178), Vector2i(72, 296), Vector2i(76, 296)]

const BUILDINGS := [
	# ---- Starfall Heights
	{"id": "spacecenter", "name": "SPACE CENTER", "x": 300, "y": 12, "w": 14, "h": 8, "roof": "3a4a8a", "wall": "e8ecff", "night": true},
	{"id": "academy", "name": "SPACE ACADEMY", "x": 278, "y": 14, "w": 12, "h": 7, "roof": "6a4ab8", "wall": "f0ecff", "night": false},
	{"id": "rockets", "name": "COSMO'S ROCKETS", "x": 278, "y": 38, "w": 12, "h": 7, "roof": "e8364f", "wall": "f8f0f0", "night": false},
	{"id": "observatory", "name": "OBSERVATORY", "x": 302, "y": 38, "w": 10, "h": 8, "roof": "2a2a4a", "wall": "d8d8f0", "night": true},
	{"id": "estate", "name": "STARLIGHT ESTATE", "x": 312, "y": 66, "w": 16, "h": 9, "roof": "b38aff", "wall": "fffaff", "night": true},
	# ---- Sugar Coast
	{"id": "lighthouse", "name": "LIGHTHOUSE", "x": 322, "y": 110, "w": 6, "h": 8, "roof": "e8364f", "wall": "fffaf0", "night": true},
	{"id": "diveshop", "name": "DIVE SHOP", "x": 308, "y": 140, "w": 10, "h": 6, "roof": "4aa8ff", "wall": "f0faff", "night": false},
	{"id": "taffyshop", "name": "SALTWATER TAFFY", "x": 278, "y": 140, "w": 11, "h": 6, "roof": "ff9ad0", "wall": "fff4fa", "night": false},
	{"id": "aquarium", "name": "SODA SEA AQUARIUM", "x": 276, "y": 206, "w": 14, "h": 8, "roof": "2a8ab8", "wall": "e8f8ff", "night": false},
	{"id": "villa", "name": "CORAL VILLA", "x": 304, "y": 200, "w": 14, "h": 8, "roof": "ff8f6a", "wall": "fff8f0", "night": true},
	# ---- Gummy Jungle
	{"id": "temple", "name": "JUNGLE TEMPLE", "x": 140, "y": 284, "w": 16, "h": 10, "roof": "6a8a5a", "wall": "b8b090", "night": true},
	{"id": "camp", "name": "EXPLORER CAMP", "x": 88, "y": 286, "w": 9, "h": 6, "roof": "c8a060", "wall": "f4e8c8", "night": true},
	{"id": "hut", "name": "BANANA HUT", "x": 238, "y": 286, "w": 9, "h": 6, "roof": "ffd030", "wall": "f8ecc0", "night": false},
]

# Outdoor NPCs in the new land: id, x, y, look, name, when
const OUT_NPCS := [
	["nova", 338, 95, "nova", "Nova", "any"],
	["stargazer", 318, 50, "hiker", "Stargazer Stella", "day"],
	["surfer", 334, 182, "surfer", "Surfer Sandy", "day"],
	["beachkid", 320, 166, "kid2", "Beach Kid", "day"],
	["pith", 158, 297, "explorer", "Professor Pith", "day"],
	["monkey", 118, 297, "monkey", "Gummy Monkey", "day"],
]

# Critters that wander in zones (touch one = battle): zone -> [[enemy id, how many]]
const CRITTERS := {"reef": [["seajelly", 5], ["eel", 2]], "moon": [["pirate", 3]], "jawbreaker": [["rockbit", 3]]}

var critters: Array = []      # {id, pos, home, t, dir, cd}
var oxygen := 0.0
var oxygen_max := 0.0
var in_sub := false           # went down in your submarine (unlimited air, you drive the sub)
var surface_to := {}          # where to come back up: {"kind": "dive"|"sub"|"pier", "pos": Vector2}
var touch_cd := 0.0
var fx_t := 0.0


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func is_zone(area: String) -> bool:
	return area in ZONES


func underwater() -> bool:
	return G.area in ["reef", "wreck"]


func in_space() -> bool:
	return G.area in ["orbit", "moon", "jawbreaker"]


# ================================================================== the new land
func gen_world(w: Node, rng: RandomNumberGenerator) -> void:
	var Wd: int = w.W
	var Hd: int = w.H
	# ---- a mountain ridge between the Peaks and the new east (with passes for the roads)
	for y in range(0, w.OLD_H):
		for x in range(w.OLD_W - 1, EAST):
			w.setT(x, y, w.SNOWROCK)
	# ---- Starfall Heights (north) + Sugar Coast (middle) ground
	for y in range(1, SOUTH2 - 2):
		for x in range(EAST, Wd - 1):
			var r := rng.randf()
			if y < 118:
				w.setT(x, y, w.STARTREE if r < 0.035 else w.STARGRASS)
			else:
				w.setT(x, y, w.PALM if r < 0.03 else (w.FLOWER if r < 0.06 else w.GRASS))
	w.fill(EAST, 0, Wd - EAST, 1, w.SNOWROCK)
	# the Soda Sea + beach
	for y in range(100, Hd - 1):
		for x in range(OCEAN - 8, Wd - 1):
			var wob := int(sin(y * 0.15) * 2.0)
			if x >= OCEAN + wob:
				w.setT(x, y, w.WATER)
			elif x >= OCEAN - 7 + wob:
				w.setT(x, y, w.SAND)
	# crash crater (Nova's star pod)
	for y in range(CRASH.y - 4, CRASH.y + 5):
		for x in range(CRASH.x - 6, CRASH.x + 7):
			var d := Vector2((x - CRASH.x) / 6.0, (y - CRASH.y) / 4.0).length()
			if d < 1.0:
				w.setT(x, y, w.CRATER if d > 0.45 else w.MOONDUST)
	# launch pad
	w.fill(LAUNCH_PAD.position.x, LAUNCH_PAD.position.y, LAUNCH_PAD.size.x, LAUNCH_PAD.size.y, w.PAD)
	# ---- Gummy Jungle (the whole new south)
	for y in range(SOUTH2 - 2, Hd - 1):
		for x in range(1, Wd - 1):
			if w.T(x, y) == w.WATER and x >= OCEAN - 10:
				continue
			var r2 := rng.randf()
			var v: int = w.JUNGLE
			if r2 < 0.08:
				v = w.VINE_TREE
			elif r2 < 0.12:
				v = w.PALM
			w.setT(x, y, v)
	w.fill(0, SOUTH2 - 2, Wd, 1, w.VINE_TREE)       # thick jungle edge (the roads cut through it)
	w.fill(0, Hd - 1, Wd, 1, w.VINE_TREE)
	# the river
	for x in range(1, OCEAN):
		var ry := RIVER_Y + int(sin(x * 0.07) * 3.0)
		w.fill(x, ry, 1, 3, w.WATER)
		w.setT(x, ry - 1, w.SAND if rng.randf() < 0.5 else w.JUNGLE)
	# ---- roads
	w.fill(w.OLD_W - 12, 186, EAST - (w.OLD_W - 12) + 40, 2, w.ROAD)        # Peaks main street -> coast
	w.fill(206, 120, COAST_ROAD_X - 206, 2, w.ROAD)                          # Peaks -> Starfall/coast (north pass)
	w.fill(COAST_ROAD_X, 6, 2, JUNGLE_ROAD_Y + 2 - 6, w.ROAD)                # the coast road, north to south
	w.fill(EAST, 58, OCEAN - 4 - EAST, 2, w.ROAD)                            # Starfall street
	w.fill(EAST, 28, COAST_ROAD_X - EAST, 2, w.ROAD)                         # academy street
	w.fill(EAST, 160, OCEAN - 8 - EAST, 2, w.ROAD)                           # coast street
	w.fill(EAST, 222, OCEAN - 8 - EAST, 2, w.ROAD)
	w.fill(4, JUNGLE_ROAD_Y, COAST_ROAD_X - 2, 2, w.ROAD)                    # jungle road
	w.fill(62, 250, 2, JUNGLE_ROAD_Y - 250, w.ROAD)                          # desert -> jungle
	w.fill(206, 186, 2, RIVER_Y + 12 - 186, w.ROAD)                          # Peaks -> jungle, over the river
	for x in [62, 206, COAST_ROAD_X]:
		for y in range(RIVER_Y - 5, RIVER_Y + 6):
			if w.T(x, y) == w.WATER:
				w.fill(x, y, 2, 1, w.BRIDGE)
	# boardwalk + pier with the dive spot at the end
	for y in range(150, 236):
		var bx := OCEAN - 9 + int(sin(y * 0.15) * 2.0)
		w.fill(bx, y, 2, 1, w.BOARDWALK)
	w.fill(OCEAN - 9, PIER_Y, DIVE_SPOT.x - (OCEAN - 9) + 1, 2, w.BOARDWALK)
	w.setT(DIVE_SPOT.x, DIVE_SPOT.y, w.HATCH)
	# gas stations
	for lot in [[300, 174, 10, 6], [70, 294, 9, 5]]:
		w.fill(lot[0], lot[1], lot[2], lot[3], w.LOT)
	for p in NEW_PUMPS:
		w.setT(p.x, p.y, w.PUMP)
	# keep story spots / sidewalks tidy: a little sidewalk along the town streets
	for y in [57, 60, 159, 162]:
		for x in range(EAST, OCEAN - 10):
			if w.T(x, y) in [w.STARGRASS, w.GRASS, w.FLOWER, w.PALM, w.STARTREE]:
				w.setT(x, y, w.SIDEWALK)
	for sp in jungle_spots_all():
		if w.T(sp.x, sp.y) in w.SOLID:
			w.setT(sp.x, sp.y, w.JUNGLE)


# ================================================================== zone layouts
func add_interiors(w: Node, interiors: Dictionary) -> void:
	# regular little buildings in the new land
	interiors["spacecenter"] = {"w": 18, "h": 11, "floor": w.FLOOR_METAL, "wall": w.WALL_DARK,
		"obj": [[w.DESK, 2, 3], [w.DESK, 4, 3], [w.DESK, 13, 3], [w.DESK, 15, 3], [w.TV, 6, 2], [w.TV, 11, 2], [w.BOARD, 8, 2, 2, 1],
			[w.RUG, 7, 6, 4, 2], [w.POT, 1, 9], [w.POT, 16, 9]],
		"npc": [["vega", 9, 4, "astro", "Director Vega"], ["tech", 3, 6, "kid3", "Mission Tech"]]}
	interiors["academy"] = {"w": 16, "h": 10, "floor": w.FLOOR_TILE, "wall": w.WALL,
		"obj": [[w.BOARD, 6, 2, 4, 1], [w.DESK, 3, 5], [w.DESK, 5, 5], [w.DESK, 10, 5], [w.DESK, 12, 5], [w.SHELF, 1, 2], [w.TELESCOPE, 14, 2]],
		"npc": [["orbit", 8, 3, "doc", "Professor Orbit"], ["cadet", 4, 7, "kid1", "Cadet Pip"]]}
	interiors["rockets"] = {"w": 18, "h": 10, "floor": w.FLOOR_METAL, "wall": w.WALL_DARK,
		"obj": [[w.COUNTER, 3, 3, 8, 1], [w.TOOLS, 1, 2], [w.TOOLS, 16, 2], [w.CASE, 13, 5, 3, 1], [w.RUG, 7, 6, 4, 2]],
		"npc": [["cosmo", 7, 2, "astro", "Cosmo Sparks"]]}
	interiors["observatory"] = {"w": 14, "h": 10, "floor": w.FLOOR, "wall": w.WALL_DARK,
		"obj": [[w.TELESCOPE, 6, 3], [w.TELESCOPE, 7, 3], [w.SHELF, 1, 2], [w.SHELF, 12, 2], [w.RUG, 5, 6, 4, 2]],
		"npc": [["ada", 4, 4, "pages", "Astronomer Ada"]]}
	interiors["lighthouse"] = {"w": 10, "h": 8, "floor": w.FLOOR, "wall": w.WALL,
		"obj": [[w.LAMP, 4, 2], [w.BED, 1, 2], [w.TABLE, 7, 4], [w.RUG, 3, 4, 2, 2]],
		"npc": [["keeper", 6, 3, "finn", "Keeper Barnaby"]]}
	interiors["diveshop"] = {"w": 14, "h": 9, "floor": w.FLOOR, "wall": w.WALL,
		"obj": [[w.COUNTER, 3, 3, 6, 1], [w.AQUARIUM, 10, 2, 3, 1], [w.COOLER, 1, 5], [w.SHELF, 12, 5], [w.RUG, 5, 5, 3, 2]],
		"npc": [["dee", 6, 2, "lifeguard", "Diver Dee"]]}
	interiors["taffyshop"] = {"w": 14, "h": 9, "floor": w.FLOOR_TILE, "wall": w.WALL,
		"obj": [[w.COUNTER, 3, 3, 7, 1], [w.CANDY_SHELF, 1, 2], [w.CANDY_SHELF, 12, 2], [w.CANDY_SHELF, 1, 6], [w.CANDY_SHELF, 12, 6]],
		"npc": [["salty", 6, 2, "chef", "Salty Sal"]]}
	interiors["aquarium"] = {"w": 20, "h": 11, "floor": w.FLOOR_TILE, "wall": w.WALL,
		"obj": [[w.AQUARIUM, 2, 2, 4, 1], [w.AQUARIUM, 8, 2, 4, 1], [w.AQUARIUM, 14, 2, 4, 1], [w.AQUARIUM, 2, 6, 3, 1],
			[w.AQUARIUM, 15, 6, 3, 1], [w.BENCH, 8, 6], [w.BENCH, 11, 6], [w.RUG, 8, 8, 4, 1]],
		"npc": [["marlin", 10, 4, "doc", "Curator Marlin"]]}
	interiors["camp"] = {"w": 14, "h": 9, "floor": w.FLOOR, "wall": w.WALL,
		"obj": [[w.BED, 1, 2], [w.BED, 2, 2], [w.TABLE, 9, 4], [w.SHELF, 12, 2], [w.CAMPFIRE, 6, 5], [w.RUG, 3, 6, 2, 1]],
		"npc": [["kiki", 9, 2, "chef", "Camp Cook Kiki"]]}
	interiors["hut"] = {"w": 12, "h": 8, "floor": w.FLOOR, "wall": w.WALL,
		"obj": [[w.COUNTER, 3, 3, 6, 1], [w.CANDY_SHELF, 1, 2], [w.CANDY_SHELF, 10, 2], [w.POT, 10, 5]],
		"npc": [["bongo", 6, 2, "dude", "Bongo"]]}
	# the big zones
	interiors["reef"] = _gen_reef(w)
	interiors["wreck"] = _gen_wreck(w)
	interiors["temple"] = _gen_temple(w)
	interiors["orbit"] = _gen_orbit(w)
	interiors["moon"] = _gen_moon(w)
	interiors["jawbreaker"] = _gen_jawbreaker(w)


func _grid(zw: int, zh: int, floor_t: int, wall_t: int) -> PackedByteArray:
	var g := PackedByteArray()
	g.resize(zw * zh)
	for y in zh:
		for x in zw:
			g[y * zw + x] = wall_t if (x == 0 or y <= 1 or x == zw - 1 or y == zh - 1) else floor_t
	return g


func _put(g: PackedByteArray, zw: int, x: int, y: int, v: int) -> void:
	if x >= 0 and y >= 0 and x < zw and y * zw + x < g.size():
		g[y * zw + x] = v


func _rect(g: PackedByteArray, zw: int, x: int, y: int, rw: int, rh: int, v: int) -> void:
	for yy in range(y, y + rh):
		for xx in range(x, x + rw):
			_put(g, zw, xx, yy, v)


const REEF_W := 84
const REEF_H := 52
const REEF_HATCH := Vector2i(63, 37)


func _gen_reef(w: Node) -> Dictionary:
	var zw := REEF_W
	var zh := REEF_H
	var g := _grid(zw, zh, w.SEABED, w.SEAROCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7701
	for i in 420:
		var x := rng.randi_range(1, zw - 2)
		var y := rng.randi_range(2, zh - 2)
		if Vector2(x - 42, y - 4).length() < 6 or (x >= 6 and x <= 30 and y >= 5 and y <= 19) or (x >= 50 and x <= 74 and y >= 26 and y <= 41):
			continue
		var r := rng.randf()
		_put(g, zw, x, y, w.CORAL if r < 0.42 else (w.KELP if r < 0.8 else w.SEAROCK))
	# Merville: the mer-folk plaza (a ring of coral with a gap)
	for x in range(6, 31):
		_put(g, zw, x, 5, w.CORAL)
		if x < 17 or x > 19:
			_put(g, zw, x, 19, w.CORAL)
	for y in range(5, 20):
		_put(g, zw, 6, y, w.CORAL)
		_put(g, zw, 30, y, w.CORAL)
	_rect(g, zw, 8, 6, 3, 1, w.KELP)
	_rect(g, zw, 26, 6, 3, 1, w.KELP)
	# the sunken galleon (a big wooden hull with a hatch)
	_rect(g, zw, 54, 29, 18, 8, w.WRECK)
	_rect(g, zw, 58, 26, 3, 3, w.WRECK)   # the broken mast
	_put(g, zw, REEF_HATCH.x, REEF_HATCH.y - 1, w.HATCH)
	# treasure chests on the sea floor
	for cp in REEF_CHESTS:
		_put(g, zw, cp.x, cp.y, w.CHEST)
	# the way back up: a bubble column at the top
	_put(g, zw, 42, 1, w.EXIT)
	_rect(g, zw, 40, 2, 5, 3, w.SEABED)
	return {"w": zw, "h": zh, "floor": w.SEABED, "wall": w.SEAROCK, "tiles": g, "entry": Vector2i(42, 3), "obj": [],
		"npc": [["queen", 18, 9, "mer_queen", "Queen Coralia"], ["pearl", 11, 13, "mer", "Pearl"], ["shelly", 25, 14, "pet_turtle", "Old Shelly"],
			["diver", 44, 22, "lifeguard", "Diver Dan"]]}
const REEF_CHESTS := [Vector2i(4, 44), Vector2i(78, 8), Vector2i(36, 46), Vector2i(76, 46)]


const WRECK_W := 34
const WRECK_H := 14


func _gen_wreck(w: Node) -> Dictionary:
	var g := _grid(WRECK_W, WRECK_H, w.FLOOR, w.WALL_DARK)
	# cabins
	for x in [10, 22]:
		_rect(g, WRECK_W, x, 2, 1, 7, w.WALL_DARK)
		_put(g, WRECK_W, x, 5, w.FLOOR)
	_rect(g, WRECK_W, 2, 3, 2, 1, w.TABLE)
	_put(g, WRECK_W, 6, 2, w.SHELF)
	_put(g, WRECK_W, 14, 2, w.COOLER)
	_put(g, WRECK_W, 30, 3, w.CHEST)        # the captain's chest (story)
	_put(g, WRECK_W, 3, 9, w.CHEST)
	_put(g, WRECK_W, 17, 10, w.CHEST)
	_put(g, WRECK_W, 17, WRECK_H - 1, w.EXIT)
	return {"w": WRECK_W, "h": WRECK_H, "floor": w.FLOOR, "wall": w.WALL_DARK, "tiles": g, "entry": Vector2i(17, WRECK_H - 2), "obj": [],
		"npc": [["kraken", 27, 6, "kraken", "Kraken Jr."]]}


const TEMPLE_W := 32
const TEMPLE_H := 20
const LEVERS := [Vector2i(4, 12), Vector2i(16, 12), Vector2i(27, 12)]   # sun, star, moon
const LEVER_NAMES := ["SUN", "STAR", "MOON"]
const TEMPLE_ORDER := [2, 0, 1]     # moon, sun, star ("First the moon, then the sun, the star is last...")


func _gen_temple(w: Node) -> Dictionary:
	var g := _grid(TEMPLE_W, TEMPLE_H, w.RUIN_FLOOR, w.RUIN)
	# the sealed inner wall (the gate opens when the levers are right)
	_rect(g, TEMPLE_W, 1, 8, TEMPLE_W - 2, 1, w.RUIN)
	for x in [3, 9, 22, 28]:
		_rect(g, TEMPLE_W, x, 14, 1, 3, w.RUIN)     # pillars
	for i in LEVERS.size():
		_put(g, TEMPLE_W, LEVERS[i].x, LEVERS[i].y, w.LEVER)
		_put(g, TEMPLE_W, LEVERS[i].x, LEVERS[i].y - 1, w.PLAQUE)
	_put(g, TEMPLE_W, 16, 3, w.CHEST)                   # the Comet Fin
	_put(g, TEMPLE_W, 4, 3, w.PEDESTAL)
	_put(g, TEMPLE_W, 27, 3, w.PEDESTAL)
	_put(g, TEMPLE_W, 16, TEMPLE_H - 1, w.EXIT)
	return {"w": TEMPLE_W, "h": TEMPLE_H, "floor": w.RUIN_FLOOR, "wall": w.RUIN, "tiles": g, "entry": Vector2i(16, TEMPLE_H - 2), "obj": [],
		"npc": [["golem", 16, 5, "golem", "Gumdrop Golem"]]}


const ORBIT_W := 120
const ORBIT_H := 76
# planet: center, radius (tiles), landing pad, name, colours
const PLANETS := {
	"moon": {"c": Vector2i(96, 16), "r": 7, "pad": Vector2i(96, 24), "name": "CANDY MOON", "col": "f4e8ff", "col2": "c8b8e8"},
	"jawbreaker": {"c": Vector2i(22, 20), "r": 9, "pad": Vector2i(22, 30), "name": "PLANET JAWBREAKER", "col": "ff5fa2", "col2": "4aa8ff"},
	"home": {"c": Vector2i(60, 104), "r": 34, "pad": Vector2i(60, 69), "name": "SPRINKLETON", "col": "5eb35e", "col2": "4aa8e8"},
}


func _gen_orbit(w: Node) -> Dictionary:
	var g := PackedByteArray()
	g.resize(ORBIT_W * ORBIT_H)
	g.fill(w.SPACE)
	var rng := RandomNumberGenerator.new()
	rng.seed = 4242
	for k in PLANETS:
		var p: Dictionary = PLANETS[k]
		var c: Vector2i = p["c"]
		var r: int = p["r"]
		for y in range(maxi(0, c.y - r), mini(ORBIT_H, c.y + r + 1)):
			for x in range(maxi(0, c.x - r), mini(ORBIT_W, c.x + r + 1)):
				if Vector2(x - c.x, y - c.y).length() <= r:
					_put(g, ORBIT_W, x, y, w.PLANET)
		_put(g, ORBIT_W, (p["pad"] as Vector2i).x, (p["pad"] as Vector2i).y, w.PAD)
	# an asteroid belt across the middle (with clear lanes)
	for i in 70:
		var x := rng.randi_range(4, ORBIT_W - 5)
		var y := 40 + int(sin(x * 0.1) * 5.0) + rng.randi_range(-3, 3)
		if absi(x - 60) < 5 or absi(x - 96) < 4 or absi(x - 22) < 4:
			continue
		_put(g, ORBIT_W, x, y, w.MOONROCK)
	return {"w": ORBIT_W, "h": ORBIT_H, "floor": w.SPACE, "wall": w.SPACE, "tiles": g, "entry": Vector2i(60, 66), "obj": [], "npc": []}


const MOON_W := 64
const MOON_H := 40
const REACTOR := Vector2i(54, 10)


func _gen_moon(w: Node) -> Dictionary:
	var g := _grid(MOON_W, MOON_H, w.MOONDUST, w.MOONROCK)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1969
	for i in 34:
		var cx := rng.randi_range(4, MOON_W - 5)
		var cy := rng.randi_range(4, MOON_H - 5)
		if Vector2(cx - 32, cy - 34).length() < 7 or (cx > 20 and cx < 44 and cy < 22) or (cx > 46 and cy < 16):
			continue
		var cr := rng.randi_range(1, 2)
		for y in range(cy - cr, cy + cr + 1):
			for x in range(cx - cr, cx + cr + 1):
				if Vector2(x - cx, y - cy).length() <= cr + 0.3:
					_put(g, MOON_W, x, y, w.CRATER)
		if rng.randf() < 0.5:
			_put(g, MOON_W, cx + cr + 1, cy, w.MOONROCK)
	# Moon Base: three domes
	for d in [[22, 7, 6, 5], [29, 5, 7, 7], [37, 7, 6, 5]]:
		_rect(g, MOON_W, d[0], d[1], d[2], d[3], w.DOME)
	# the Sugar Reactor (top right)
	_rect(g, MOON_W, REACTOR.x - 4, REACTOR.y - 6, 9, 5, w.DOME)
	_put(g, MOON_W, 32, 36, w.PAD)
	return {"w": MOON_W, "h": MOON_H, "floor": w.MOONDUST, "wall": w.MOONROCK, "tiles": g, "entry": Vector2i(32, 34), "obj": [],
		"npc": [["comet", 25, 13, "astro", "Commander Comet"], ["lulu", 39, 13, "lulu", "Luna Lou"], ["nova_moon", 32, 13, "nova", "Nova"],
			["cavity", REACTOR.x, REACTOR.y, "cavity", "Captain Cavity"]]}


const JAW_W := 58
const JAW_H := 38


func _gen_jawbreaker(w: Node) -> Dictionary:
	var g := _grid(JAW_W, JAW_H, w.JAWFLOOR, w.PLANET)
	var rng := RandomNumberGenerator.new()
	rng.seed = 8008
	for i in 40:
		var x := rng.randi_range(2, JAW_W - 3)
		var y := rng.randi_range(3, JAW_H - 3)
		if Vector2(x - 29, y - 33).length() < 5:
			continue
		_put(g, JAW_W, x, y, w.MOONROCK if rng.randf() < 0.4 else w.CRATER)
	for op in ORE_SPOTS:
		_put(g, JAW_W, op.x, op.y, w.CRYSTAL_ORE)
	_put(g, JAW_W, 29, 35, w.PAD)
	return {"w": JAW_W, "h": JAW_H, "floor": w.JAWFLOOR, "wall": w.PLANET, "tiles": g, "entry": Vector2i(29, 33), "obj": [],
		"npc": [["gem", 33, 31, "alien", "Gem the Miner"]]}
const ORE_SPOTS := [Vector2i(6, 6), Vector2i(14, 9), Vector2i(24, 5), Vector2i(40, 7), Vector2i(50, 5), Vector2i(53, 16),
	Vector2i(44, 20), Vector2i(33, 15), Vector2i(19, 18), Vector2i(8, 24), Vector2i(12, 32), Vector2i(48, 30), Vector2i(38, 26), Vector2i(26, 24)]


## Tiles that change with the story (called after an area's tiles are built).
func patch_tiles(id: String, tiles: PackedByteArray, zw: int, _zh: int) -> void:
	var w = W()
	if id == "temple" and G.flag("temple_open"):
		for x in range(15, 18):
			tiles[8 * zw + x] = w.RUIN_FLOOR
	if id == "jawbreaker":
		var mined: Dictionary = G.xdict("ore_mined")
		for op in ORE_SPOTS:
			if int(mined.get("%d_%d" % [op.x, op.y], -1)) == G.day:
				tiles[op.y * zw + op.x] = w.CRATER


# ================================================================== going places
## Swim, fly or walk into a zone.
func enter_zone(id: String, tile: Vector2i = Vector2i(-1, -1), back: Dictionary = {}) -> void:
	var w = W()
	w.driving = false
	Lake.boating = false
	if not back.is_empty():
		surface_to = back
	await G.ui.fade_to(1.0, 0.35)
	var d: Dictionary = w.interiors[id]
	w.set_area(id, tile if tile.x >= 0 else d["entry"], "up" if id != "orbit" else "up")
	_spawn_critters()
	touch_cd = 2.0
	if underwater() and not in_sub:
		if oxygen <= 0.0 or id == "reef" and back.size() > 0:
			oxygen_max = 360.0 if G.has_item("big_tank") else 180.0
			oxygen = oxygen_max
	await G.ui.fade_to(0.0, 0.35)
	G.ui.show_banner(ZONE_NAMES.get(id, id.to_upper()), _zone_sub(id), Color("7fd8ff"), 2.2)
	if not G.flag("zone_" + id):
		G.set_flag("zone_" + id)
		G.bump("zones")
		X.check_stickers()


## Called every time the area changes (also when a save is loaded inside a zone).
func on_set_area(area: String) -> void:
	if not is_zone(area):
		critters.clear()
		return
	_spawn_critters()
	if area in ["reef", "wreck"] and not in_sub and oxygen <= 0.0:
		oxygen_max = 360.0 if G.has_item("big_tank") else 180.0
		oxygen = oxygen_max


func _zone_sub(id: String) -> String:
	match id:
		"reef":
			return "Your submarine can stay down forever!" if in_sub else "Watch your air (top of the screen)!"
		"orbit":
			return "Fly to a planet's landing pad and press A to land."
		"moon":
			return "Low gravity! Boing!"
		"jawbreaker":
			return "Mine the glowing crystals!"
		"temple":
			return "Something ancient is waiting..."
	return ""


## Walked into an EXIT tile.
func leave_zone() -> void:
	var w = W()
	match G.area:
		"wreck":
			await G.ui.fade_to(1.0, 0.3)
			w.set_area("reef", REEF_HATCH + Vector2i(0, 1), "down")
			_spawn_critters()
			await G.ui.fade_to(0.0, 0.3)
		"temple":
			w.exit_building("temple")
		"reef":
			await surface()
		_:
			w.exit_building(G.area)


## Come back up from the Sugar Deep.
func surface() -> void:
	var w = W()
	await G.ui.fade_to(1.0, 0.4)
	var kind := str(surface_to.get("kind", "pier"))
	if kind == "sub" and surface_to.has("pos"):
		w.set_area("out", Vector2i(0, 0))
		w.pos = surface_to["pos"]
		Lake.boating = true
	else:
		w.set_area("out", DIVE_SPOT + Vector2i(-1, 0), "left")
	in_sub = false
	oxygen = 0.0
	critters.clear()
	await G.ui.fade_to(0.0, 0.4)
	Sfx.play("pour")


## The dive spot at the end of the pier, or the Dive Shop's boat.
func dive_from_pier() -> void:
	if not G.has_item("scuba"):
		await narrate("A DIVE SPOT buoy bobs in the waves. 'Divers only! Scuba gear at the DIVE SHOP.' (Diver Dee, just up the beach.)")
		return
	var c: int = await ask("", "Dive into the Soda Sea? (You've got %d seconds of air.)" % (360 if G.has_item("big_tank") else 180), ["Dive!", "Not now"])
	if c != 0:
		return
	in_sub = false
	Sfx.play("pour")
	await enter_zone("reef", Vector2i(-1, -1), {"kind": "pier"})


## Lake.boat_menu option: take the submarine down.
func dive_sub() -> void:
	in_sub = true
	oxygen = 0.0
	var back := {"kind": "sub", "pos": W().pos}
	Sfx.play("pour")
	await narrate("Glub glub... Your sub sinks down, down, down... Every lake and sea in Sprinkleton connects to the Sugar Deep!")
	await enter_zone("reef", Vector2i(-1, -1), back)


func move_speed(run: bool) -> float:
	match G.area:
		"reef":
			return 105.0 if in_sub else (78.0 if run else 58.0)
		"wreck":
			return 78.0 if run else 58.0
		"orbit":
			return Story3.ship_speed() * (1.4 if run else 1.0)
		"moon", "jawbreaker":
			return 120.0 if run else 84.0
	return 108.0 if run else 72.0


func player_lift() -> float:
	var w = W()
	if G.area in ["moon", "jawbreaker"] and w.moving:
		return absf(sin(w.anim_t * 5.0)) * 7.0
	if underwater():
		return 2.0 + sin(w.t * 2.2) * 1.5
	return 0.0


func back_color(area: String) -> Color:
	match area:
		"reef":
			return Color("0a2a4a")
		"wreck":
			return Color("0a1824")
		"orbit", "moon":
			return Color("05030f")
		"jawbreaker":
			return Color("1a0a24")
		"temple":
			return Color("140e08")
	return Color("1a1020")


# ================================================================== every frame in a zone
func tick(delta: float) -> void:
	var w = W()
	fx_t += delta
	touch_cd = maxf(0.0, touch_cd - delta)
	if underwater() and not in_sub and oxygen_max > 0.0:
		oxygen -= delta
		if oxygen <= 0.0:
			oxygen = 0.0
			w.run(_out_of_air)
			return
		if oxygen < 30.0 and int(oxygen * 2) != int((oxygen + delta) * 2) and int(oxygen) % 10 == 0:
			Sfx.play("blip")
	for cr in critters:
		cr["t"] += delta
		cr["cd"] = maxf(0.0, float(cr["cd"]) - delta)
		if float(cr["cd"]) <= 0.0:
			cr["cd"] = randf_range(1.0, 3.0)
			cr["vel"] = Vector2.from_angle(randf() * TAU) * randf_range(10.0, 26.0)
		var np: Vector2 = cr["pos"] + (cr["vel"] as Vector2) * delta
		if np.distance_to(cr["home"]) < 70.0 and not w.is_solid(int(np.x / 16), int(np.y / 16)):
			cr["pos"] = np
		if touch_cd <= 0.0 and (cr["pos"] as Vector2).distance_to(w.pos) < 14.0:
			touch_cd = 3.0
			w.run(_critter_fight.bind(cr))
			return


func _out_of_air() -> void:
	Sfx.play("wrong")
	await narrate("Your air tank is EMPTY! You kick hard and shoot up to the surface. GASP! (Buy a Big Tank at the Dive Shop for twice the air.)")
	await surface()


func _spawn_critters() -> void:
	critters.clear()
	var w = W()
	if not CRITTERS.has(G.area):
		return
	if G.area == "moon" and Story3.step() >= 7:
		return     # the space pirates went home
	var rng := RandomNumberGenerator.new()
	rng.seed = G.day * 31 + G.area.hash()
	for kind in CRITTERS[G.area]:
		for i in int(kind[1]):
			for tries in 60:
				var tp := Vector2i(rng.randi_range(3, w.interior["w"] - 4), rng.randi_range(4, w.interior["h"] - 4))
				if w.is_solid(tp.x, tp.y) or Vector2(tp).distance_to(w.pos / 16.0) < 10.0:
					continue
				var p := Vector2(tp.x * 16 + 8, tp.y * 16 + 12)
				critters.append({"id": kind[0], "pos": p, "home": p, "t": rng.randf() * 5.0, "cd": 0.0, "vel": Vector2.ZERO})
				break


func _critter_fight(cr: Dictionary) -> void:
	var r: String = await G.main.fight(str(cr["id"]), false)
	if r == "lose":
		in_sub = false
		oxygen = 0.0
		await S.lose_wake("You got knocked out! A friendly dolphin... no, a friendly DOCTOR... carries you home." if underwater() else "You got knocked out! A rescue rocket flies you home.")
		return
	if r == "flee":
		W().pos += (W().pos - (cr["pos"] as Vector2)).normalized() * 18.0
		return
	critters.erase(cr)


# ================================================================== drawing
func world_ents() -> Array:
	var out := []
	if not is_zone(G.area):
		return out
	for cr in critters:
		out.append(["zn", (cr["pos"] as Vector2).y, {"k": "crit", "c": cr}])
	for p in zone_pickups():
		out.append(["zn", p.y * 16 + 12.0, {"k": "pick", "p": p}])
	return out


## Outdoors: your rocket on the launch pad, and Nova's star pod in the crater.
func out_ents() -> Array:
	var out := []
	if G.area != "out":
		return out
	if Story3.ship_model() != "":
		var c := Vector2(LAUNCH_PAD.position.x + LAUNCH_PAD.size.x / 2.0, LAUNCH_PAD.position.y + LAUNCH_PAD.size.y / 2.0)
		out.append(["zn", c.y * 16, {"k": "rocket", "pos": Vector2(c.x * 16, c.y * 16 + 20)}])
	if Story3.step() >= 1 and Story3.step() <= 3:
		out.append(["zn", CRASH.y * 16 + 4.0, {"k": "pod", "pos": Vector2(CRASH.x * 16 + 8, CRASH.y * 16 + 10)}])
	return out


func draw_ent(w: Node2D, e: Dictionary, c: Vector2) -> void:
	match str(e["k"]):
		"crit":
			var cr: Dictionary = e["c"]
			var look: String = Data.ENEMIES[cr["id"]]["sprite"]
			var hop := absf(sin(float(cr["t"]) * 4.0)) * 2.0
			w._draw_sprite(look, (cr["vel"] as Vector2).x < 0, cr["pos"], c, 1.0, Color.WHITE, hop)
		"pick":
			var p: Vector2i = e["p"]
			var sp: Vector2 = w.to_screen(Vector2(p.x * 16 + 8, p.y * 16 + 10), c)
			var key := "pearl" if underwater() else ("moonrock_item" if G.area == "moon" else "golden")
			var tx: Texture2D = Art.tex.get(key, Art.tex["golden"])
			w.draw_texture_rect(tx, Rect2(sp - Vector2(8, 8), Vector2(16, 16)), false)
			if int(fx_t * 3) % 2 == 0:
				w.draw_texture_rect(Art.tex["sparkle"], Rect2(sp + Vector2(4, -14), Vector2(10, 10)), false)
		"rocket":
			w._draw_sprite("ship_" + Story3.ship_model(), false, e["pos"], c, 3.0)
		"pod":
			var sp2: Vector2 = w.to_screen(e["pos"], c)
			w.draw_circle(sp2 + Vector2(0, -14), 26 + sin(fx_t * 3.0) * 3.0, Color(1, 0.95, 0.6, 0.18))
			w._draw_sprite("pod", false, e["pos"], c, 1.5)
			if int(fx_t * 2) % 2 == 0:
				w.draw_texture_rect(Art.tex["sparkle"], Rect2(sp2 + Vector2(10, -36), Vector2(10, 10)), false)


func draw_player(w: Node2D, c: Vector2, _sk: Array, mod: Color) -> bool:
	if G.area == "orbit":
		var key := "ship_" + Story3.ship_model()
		if not Art.tex.has(key):
			key = "ship_skipper"
		var sp: Vector2 = w.to_screen(w.pos, c)
		if w.moving:
			for i in 3:
				var back := {"left": Vector2(1, 0), "right": Vector2(-1, 0), "up": Vector2(0, 1), "down": Vector2(0, -1)}[w.dir] as Vector2
				w.draw_circle(sp + back * (18 + i * 7) + Vector2(0, -12), 5 - i, Color(1, 0.7 - i * 0.2, 0.2, 0.8 - i * 0.2))
		w._draw_sprite(key, w.dir == "left", w.pos + Vector2(0, 4), c, 1.5, mod, sin(w.t * 3.0) * 1.0)
		return true
	if G.area == "reef" and in_sub:
		w._draw_sprite("boat_sub", w.dir == "left", w.pos + Vector2(0, 6), c, 1.5, mod, 2.0 + sin(w.t * 2.0))
		return true
	return false


## A glass bubble helmet underwater and in space.
func draw_helmet(w: Node2D, c: Vector2) -> void:
	if not (underwater() or G.area in ["moon", "jawbreaker"]):
		return
	var sp: Vector2 = w.to_screen(w.pos, c) + Vector2(0, -22 - player_lift() * 2.0)
	w.draw_circle(sp, 13, Color(0.75, 0.9, 1.0, 0.16))
	w.draw_arc(sp, 13, 0, TAU, 24, Color(1, 1, 1, 0.75), 2.0)
	w.draw_rect(Rect2(sp + Vector2(-7, -8), Vector2(3, 3)), Color(1, 1, 1, 0.8))


func draw_overlay(w: Node2D, c: Vector2) -> void:
	if not is_zone(G.area):
		return
	match G.area:
		"reef", "wreck":
			w.draw_rect(Rect2(0, 0, 640, 360), Color(0.1, 0.35, 0.75, 0.18 if G.area == "reef" else 0.28))
			# light rays + bubbles
			if G.area == "reef":
				for i in 5:
					var rx := fmod(i * 157.0 - c.x * 0.3 + sin(fx_t * 0.4 + i) * 20.0, 760.0) - 60.0
					w.draw_colored_polygon(PackedVector2Array([Vector2(rx, 0), Vector2(rx + 40, 0), Vector2(rx + 90, 360), Vector2(rx + 30, 360)]), Color(0.8, 0.95, 1.0, 0.05))
			for i in 24:
				var bx := fmod(i * 83.0 + sin(fx_t + i) * 8.0, 640.0)
				var by := 360.0 - fmod(fx_t * (30.0 + (i % 4) * 12.0) + i * 41.0, 380.0)
				w.draw_arc(Vector2(bx, by), 2 + i % 3, 0, TAU, 8, Color(1, 1, 1, 0.45), 1.0)
			# little fish
			if G.area == "reef":
				for i in 10:
					var fx := fmod(fx_t * (20.0 + i * 3.0) + i * 97.0, 760.0) - 60.0
					var fy := 60.0 + fmod(i * 61.0, 260.0) + sin(fx_t * 2.0 + i) * 6.0
					var col: Color = [Color("ff8f6a"), Color("ffe066"), Color("7fd8ff"), Color("ff5fa2")][i % 4]
					w.draw_rect(Rect2(fx, fy, 8, 4), col)
					w.draw_colored_polygon(PackedVector2Array([Vector2(fx, fy + 2), Vector2(fx - 4, fy - 1), Vector2(fx - 4, fy + 5)]), col)
			if not in_sub and oxygen_max > 0.0:
				var frac := oxygen / oxygen_max
				var col2 := Color("7fd8ff") if frac > 0.25 else Color("ff5f7a")
				w.draw_rect(Rect2(220, 44, 200, 22), Color("1d1424"))
				w.draw_rect(Rect2(222, 46, 196, 18), Color(0.11, 0.08, 0.14, 0.9))
				Art.draw_text(w, Vector2(228, 50), "AIR", Color("fffaf0"), 1)
				w.draw_rect(Rect2(254, 50, 158, 10), Color("1a3a5a"))
				w.draw_rect(Rect2(254, 50, 158.0 * clampf(frac, 0.0, 1.0), 10), col2)
		"orbit":
			for k in PLANETS:
				var p: Dictionary = PLANETS[k]
				var ctr: Vector2 = w.to_screen(Vector2((p["c"] as Vector2i).x * 16 + 8, (p["c"] as Vector2i).y * 16 + 8), c)
				var rad: float = (float(p["r"]) + 0.5) * 16.0 * 2.0
				if ctr.x + rad < -10 or ctr.x - rad > 650 or ctr.y + rad < -10 or ctr.y - rad > 370:
					continue
				w.draw_circle(ctr, rad + 6, Color(Color(p["col"]), 0.18))
				w.draw_circle(ctr, rad, Color(p["col"]))
				for s in 6:
					var a := s * 1.1 + fx_t * 0.05
					w.draw_circle(ctr + Vector2.from_angle(a) * rad * 0.55, rad * 0.16, Color(p["col2"]))
				w.draw_arc(ctr, rad, 0, TAU, 64, Color(1, 1, 1, 0.35), 3.0)
				var nm: String = p["name"]
				Art.draw_text_centered(w, ctr.x, ctr.y - rad - 22, nm, Color("fffaf0"), 1, true)
			# twinkly stars that move a bit slower (parallax)
			for i in 40:
				var sx := fmod(i * 131.0 - c.x * 0.5, 640.0)
				var sy := fmod(i * 71.0 - c.y * 0.5, 360.0)
				if sx < 0: sx += 640.0
				if sy < 0: sy += 360.0
				var tw := 0.4 + 0.4 * sin(fx_t * 3.0 + i)
				w.draw_rect(Rect2(sx, sy, 2, 2), Color(1, 1, 1, tw))
		"temple":
			w.draw_rect(Rect2(0, 0, 640, 360), Color(0.1, 0.05, 0.0, 0.25))


# ================================================================== pickups (daily) + tiles
func zone_pickups() -> Array:
	var w = W()
	if not (G.area in ["reef", "moon"]):
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = G.day * 911 + G.area.hash()
	var got: Dictionary = G.xdict("zone_got")
	var out := []
	var tries := 0
	while out.size() < 6 and tries < 300:
		tries += 1
		var tp := Vector2i(rng.randi_range(2, w.interior["w"] - 3), rng.randi_range(3, w.interior["h"] - 3))
		if w.tile_at(tp.x, tp.y) != (w.SEABED if G.area == "reef" else w.MOONDUST):
			continue
		if got.has("%s_%d_%d_%d" % [G.area, G.day, tp.x, tp.y]) or tp in out:
			continue
		out.append(tp)
	return out


func pickup_at(tp: Vector2i) -> bool:
	return tp in zone_pickups()


func pickup(tp: Vector2i) -> void:
	G.xdict("zone_got")["%s_%d_%d_%d" % [G.area, G.day, tp.x, tp.y]] = true
	Sfx.play("coin")
	if G.area == "reef":
		G.add_item("pearl")
		G.ui.toast("Found a Soda Pearl! (Pearl the merchant buys them.)", Color("ffe066"))
	else:
		G.add_item("moon_rock")
		G.ui.toast("Found a Moon Rock! (Luna Lou buys them.)", Color("ffe066"))
	G.bump("treasure")


## Jungle gems on the map (outdoors), new ones every day.
func jungle_spots_all() -> Array:
	return [Vector2i(30, 290), Vector2i(48, 312), Vector2i(110, 330), Vector2i(176, 310), Vector2i(230, 330), Vector2i(270, 292),
		Vector2i(312, 312), Vector2i(130, 312), Vector2i(20, 330), Vector2i(250, 312)]


func jungle_spots() -> Array:
	if G.area != "out":
		return []
	var all := jungle_spots_all()
	var out := []
	var got: Dictionary = G.xdict("zone_got")
	for i in 4:
		var tp: Vector2i = all[(G.day * 3 + i * 7) % all.size()]
		if not got.has("jungle_%d_%d_%d" % [G.day, tp.x, tp.y]) and not (tp in out):
			out.append(tp)
	return out


func take_jungle_gem(tp: Vector2i) -> bool:
	if not (tp in jungle_spots()):
		return false
	G.xdict("zone_got")["jungle_%d_%d_%d" % [G.day, tp.x, tp.y]] = true
	G.add_item("jungle_gem")
	Sfx.play("coin")
	await narrate("A sparkly JUNGLE GEM, tangled in the vines! (Bongo at the Banana Hut buys these.)")
	G.bump("treasure")
	return true


func handles_tile(tt: int) -> bool:
	var w = W()
	return tt in [w.HATCH, w.CHEST, w.LEVER, w.PAD, w.CRYSTAL_ORE, w.PLANET, w.DOME, w.WRECK, w.CORAL, w.KELP] and (is_zone(G.area) or tt == w.HATCH or tt == w.PAD)


func interact_tile(tt: int, tp: Vector2i) -> void:
	var w = W()
	if tt == w.HATCH:
		if G.area == "out":
			await dive_from_pier()
		elif G.area == "reef":
			if in_sub and not G.has_item("scuba"):
				await narrate("The galleon's hatch is too small for your sub. (Come back with scuba gear to swim inside!)")
			else:
				await _enter_wreck()
	elif tt == w.CHEST:
		await _open_chest(tp)
	elif tt == w.LEVER:
		await _pull_lever(tp)
	elif tt == w.PAD:
		await _pad(tp)
	elif tt == w.CRYSTAL_ORE:
		await _mine(tp)
	elif tt == w.PLANET and G.area == "orbit":
		await narrate("You can't land just anywhere! Fly to the planet's landing pad (the glowing square) and press A.")
	elif tt == w.DOME:
		await narrate(["A shiny moon dome. Inside, somebody is playing space-polka music.", "MOON BASE ONE. 'Please wipe your moon boots.'"].pick_random() if G.area == "moon" else "Solid candy rock.")
	elif tt == w.WRECK:
		await narrate("The hull of an old sunken galleon. The hatch is on the bottom side.")
	elif tt == w.CORAL:
		await narrate(["Bright candy coral. A tiny fish waves at you. Probably.", "Gummy coral! It wiggles when you poke it.", "Rock-candy coral, sparkling in the light."].pick_random())
	elif tt == w.KELP:
		await narrate("Licorice kelp, swaying in the current.")


func _enter_wreck() -> void:
	await G.ui.fade_to(1.0, 0.3)
	W().set_area("wreck", Vector2i(17, WRECK_H - 2), "up")
	critters.clear()
	await G.ui.fade_to(0.0, 0.3)
	if not G.flag("zone_wreck"):
		G.set_flag("zone_wreck")
		G.ui.show_banner("THE SUNKEN GALLEON", "Something big is sleeping in here...", Color("7fd8ff"), 2.2)


func _open_chest(tp: Vector2i) -> void:
	# story chests first
	if await Story3.chest(G.area, tp):
		return
	var key := "%s_%d_%d" % [G.area, tp.x, tp.y]
	var opened: Dictionary = G.xdict("chests")
	if int(opened.get(key, -1)) == G.day:
		await narrate("Empty. (Treasure chests refill every morning... it's a Sprinkleton thing.)")
		return
	opened[key] = G.day
	Sfx.play("coin")
	var r := randf()
	if r < 0.55:
		var c := randi_range(300, 1200)
		G.coins += c
		await narrate("You open the chest: CHOCOLATE GOLD COINS! +%d coins!" % c)
	elif r < 0.85:
		G.add_item("pearl", 2)
		await narrate("Two Soda Pearls, shining like little moons! (Pearl the merchant buys them.)")
	else:
		var c2 := randi_range(2500, 6000)
		G.coins += c2
		Sfx.play("level")
		await narrate("JACKPOT! A pirate's treasure! +%d coins!" % c2)
	G.bump("treasure")
	X.check_stickers()


func _pull_lever(tp: Vector2i) -> void:
	var i := LEVERS.find(tp)
	if i < 0:
		return
	if G.flag("temple_open"):
		await narrate("The %s lever is stuck down. The gate is already open." % LEVER_NAMES[i])
		return
	var seq: Array = G.xget("temple_seq", [])
	seq.append(i)
	Sfx.play("door")
	var ok := true
	for k in seq.size():
		if seq[k] != TEMPLE_ORDER[k]:
			ok = false
	if not ok:
		G.xset("temple_seq", [])
		Sfx.play("wrong")
		await narrate("CLUNK. You pull the %s lever... the floor rumbles and all the levers spring back up. Wrong order! (Professor Pith knows an old rhyme...)" % LEVER_NAMES[i])
		return
	G.xset("temple_seq", seq)
	if seq.size() < TEMPLE_ORDER.size():
		await narrate("CLICK. The %s lever locks into place. Something deep in the walls goes 'grrrnk'." % LEVER_NAMES[i])
		return
	G.set_flag("temple_open")
	Sfx.play("level")
	var w = W()
	w.build_interior("temple")
	await G.ui.show_banner("THE GATE OPENS!", "Moon, sun, star... the old rhyme was right!", Color("ffe066"), 3.0)


func _pad(tp: Vector2i) -> void:
	match G.area:
		"out":
			await Story3.launch()
		"orbit":
			for k in PLANETS:
				if PLANETS[k]["pad"] == tp:
					await land(k)
					return
		"moon", "jawbreaker":
			var c: int = await ask("", "Your ship is parked here. Take off?", ["Blast off!", "Stay"])
			if c == 0:
				await take_off()


func land(planet: String) -> void:
	Sfx.play("jump")
	if planet == "home":
		await G.ui.fade_to(1.0, 0.5)
		W().set_area("out", Vector2i(LAUNCH_PAD.position.x - 2, LAUNCH_PAD.end.y + 1), "down")
		await G.ui.fade_to(0.0, 0.5)
		G.ui.show_banner("WELCOME HOME!", "Back in Sprinkleton.", Color("8ef04a"), 2.0)
		return
	await enter_zone(planet)
	await Story3.on_land(planet)


func take_off() -> void:
	var from := G.area
	Sfx.play("jump")
	var pad: Vector2i = PLANETS[from]["pad"] if PLANETS.has(from) else PLANETS["home"]["pad"]
	await enter_zone("orbit", pad + Vector2i(0, 2))


func _mine(tp: Vector2i) -> void:
	var key := "%d_%d" % [tp.x, tp.y]
	var mined: Dictionary = G.xdict("ore_mined")
	if int(mined.get(key, -1)) == G.day:
		return
	if not G.has_item("space_pick"):
		await narrate("A glowing JAWBREAKER CRYSTAL. It's way too hard to break by hand. (Gem the Miner sells Space Picks.)")
		return
	mined[key] = G.day
	var w = W()
	w.interior["tiles"][tp.y * w.interior["w"] + tp.x] = w.CRATER
	Sfx.play("crash", 1.6)
	var c := randi_range(900, 2600)
	G.coins += c
	G.bump("mined")
	G.ui.toast("CLINK! A jawbreaker crystal! +%s coins" % G.fmt(c), Color("ffe066"))
	X.check_stickers()
