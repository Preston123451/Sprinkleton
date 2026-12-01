extends Node
## v1.2: MUCH bigger houses (real rooms: bedrooms, kitchens, pools, game rooms...) and a butler in every
## good house.  Autoload "Hm".
## Each house is built from a plan: a hallway up the middle from the front door, rooms on both sides.

# id: [width, height, floor, wall(dark?), rooms (left side top->bottom, then right side top->bottom)]
const PLANS := {
	"cottage": [20, 15, "floor", false, ["bedroom", "bath", "kitchen", "living"]],
	"bungalow": [22, 15, "floor", false, ["bedroom", "bath", "kitchen", "living"]],
	"townhouse": [24, 16, "tile", false, ["bedroom", "library", "kitchen", "living"]],
	"mansion": [40, 24, "tile", false, ["bedroom", "bath", "library", "kitchen", "living", "game"]],
	"loft": [30, 18, "floor", true, ["bedroom", "game", "kitchen", "theater"]],
	"houseboat": [22, 15, "floor", true, ["bedroom", "bath", "kitchen", "aquarium"]],
	"castle": [48, 30, "tile", false, ["bedroom", "bath", "library", "music", "kitchen", "living", "game", "theater"]],
	"gingerbread": [30, 18, "floor", false, ["bedroom", "bath", "kitchen", "living"]],
	"snowglobe": [32, 20, "tile", false, ["bedroom", "bath", "living", "kitchen"]],
	"villa": [36, 24, "tile", false, ["bedroom", "bath", "aquarium", "pool", "kitchen", "living"]],
	"estate": [56, 34, "tile", false, ["bedroom", "bath", "library", "music", "observatory", "pool", "kitchen", "theater", "game", "living"]],
}
const BUTLER_TIER := 4     # Mint Mansion and up have a butler
const BUTLERS := {"mansion": "Butterscotch", "loft": "Licorice Lou", "houseboat": "Captain Crumb", "castle": "Sir Fluffington",
	"gingerbread": "Ginger Snapworth", "snowglobe": "Frosty Fennimore", "villa": "Coraline Crisp", "estate": "Lord Marzipan III"}

var spots := {}      # home id -> where you wake up (next to the bed)


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func has_butler(home: String) -> bool:
	return L.HOMES.has(home) and int(L.HOMES[home]["tier"]) >= BUTLER_TIER


# ================================================================== building the houses
func add_interiors(w: Node, interiors: Dictionary) -> void:
	for id in PLANS:
		interiors[id] = _build(w, id, PLANS[id])


func _build(w: Node, id: String, plan: Array) -> Dictionary:
	var hw: int = plan[0]
	var hh: int = plan[1]
	var floor_t: int = w.FLOOR_TILE if plan[2] == "tile" else w.FLOOR
	var wall_t: int = w.WALL_DARK if plan[3] else w.WALL
	var g := PackedByteArray()
	g.resize(hw * hh)
	for y in hh:
		for x in hw:
			g[y * hw + x] = wall_t if (x == 0 or y <= 1 or x == hw - 1 or y == hh - 1) else floor_t
	var cx := int(hw / 2)
	g[(hh - 1) * hw + cx] = w.EXIT
	# hallway walls (with doorways into every room)
	var lw_x := cx - 2
	var rw_x := cx + 2
	var rooms: Array = plan[4]
	var nrows := maxi(1, int(ceil(rooms.size() / 2.0)))
	var rh := int((hh - 3) / nrows)
	for y in range(2, hh - 4):
		g[y * hw + lw_x] = wall_t
		g[y * hw + rw_x] = wall_t
	var built := []
	for i in rooms.size():
		var left := i < nrows
		var row := i if left else i - nrows
		var y0 := 2 + row * rh
		var y1 := (y0 + rh - 1) if row < nrows - 1 else hh - 5     # wall row below this room
		var rx := 1 if left else rw_x + 1
		var rwid := (lw_x - 1) if left else (hw - 2 - rw_x)
		if row < nrows - 1:
			for x in range(rx, rx + rwid):
				g[y1 * hw + x] = wall_t
		var ry := y0
		var rhh := y1 - y0
		if row == nrows - 1:
			rhh = y1 - y0 + 1
		# doorway (2 tall) into the hall
		var dy := ry + int(rhh / 2)
		var dx := lw_x if left else rw_x
		g[dy * hw + dx] = floor_t
		if dy + 1 < y1:
			g[(dy + 1) * hw + dx] = floor_t
		built.append({"type": rooms[i], "x": rx, "y": ry, "w": rwid, "h": rhh, "left": left, "door": Vector2i(dx, dy)})
	# the foyer at the bottom: open across the whole house
	for y in range(hh - 4, hh - 1):
		for x in range(1, hw - 1):
			g[y * hw + x] = floor_t
	# hall decor: a welcome mat, plants by the door, a painting at the top
	g[(hh - 3) * hw + cx] = w.RUG
	g[2 * hw + cx] = w.PAINTING
	g[(hh - 3) * hw + 2] = w.POT
	g[(hh - 3) * hw + hw - 3] = w.POT
	for rm in built:
		_furnish(w, g, hw, rm, floor_t)
	# wake-up spot: next to the first bed
	var bed: Dictionary = built[0]
	spots[id] = Vector2i(bed["x"] + 1, bed["y"] + 1) if bed["left"] else Vector2i(bed["x"] + bed["w"] - 2, bed["y"] + 1)
	var npc := []
	if int(L.HOMES.get(id, {"tier": 0})["tier"]) >= BUTLER_TIER:
		npc.append(["butler", cx + 1, hh - 4, "butler", BUTLERS.get(id, "Butler")])
	return {"w": hw, "h": hh, "floor": floor_t, "wall": wall_t, "tiles": g, "entry": Vector2i(cx, hh - 2), "obj": [], "npc": npc}


## Put furniture in a room. lx = 0 is the outside wall, the doorway is on the far side.
func _furnish(w: Node, g: PackedByteArray, hw: int, rm: Dictionary, floor_t: int) -> void:
	var rw: int = rm["w"]
	var rh: int = rm["h"]
	var put := func(t: int, lx: int, ly: int) -> void:
		if lx < 0 or ly < 0 or lx > rw - 2 or ly >= rh:
			return
		var x: int = (rm["x"] + lx) if rm["left"] else (rm["x"] + rw - 1 - lx)
		var y: int = rm["y"] + ly
		if g[y * hw + x] == floor_t:
			g[y * hw + x] = t
	var big := rw >= 14
	# big rooms: paintings along the top wall and plants in the corners
	if big:
		for px in range(rw - 4, 9, -5):
			put.call(w.PAINTING, px, 0)
		put.call(w.POT, rw - 2, rh - 1)
		put.call(w.POT, 0, rh - 1)
	match str(rm["type"]):
		"bedroom":
			put.call(w.BED, 1, 0)
			put.call(w.BED, 2, 0)
			put.call(w.SHELF, 4, 0)
			put.call(w.TV, rw - 3, 0)
			for x in range(2, mini(rw - 3, 7)):
				put.call(w.RUG, x, 2)
			put.call(w.POT, 0, rh - 1)
			if big:
				put.call(w.SOFA, 8, 3)
				put.call(w.PAINTING, 6, 0)
		"bath":
			put.call(w.BATH, 0, 0)
			put.call(w.BATH, 1, 0)
			put.call(w.TOILET, 4, 0)
			put.call(w.POT, 6, 0)
			put.call(w.RUG, 2, 2)
			if big:
				put.call(w.POOL, 8, 1)
				put.call(w.POOL, 9, 1)
		"kitchen":
			put.call(w.STOVE, 0, 0)
			put.call(w.STOVE, 1, 0)
			put.call(w.FRIDGE, 2, 0)
			put.call(w.COUNTER, 3, 0)
			put.call(w.COUNTER, 4, 0)
			put.call(w.CANDY_SHELF, 5, 0)
			put.call(w.TABLE, 2, 3)
			put.call(w.TABLE, 3, 3)
			if big:
				put.call(w.TABLE, 8, 3)
				put.call(w.TABLE, 9, 3)
				put.call(w.FRIDGE, 7, 0)
		"living":
			put.call(w.FIREPLACE, 1, 0)
			put.call(w.TV, 4, 0)
			put.call(w.SOFA, 3, 2)
			put.call(w.SOFA, 4, 2)
			put.call(w.SOFA, 5, 2)
			for x in range(2, mini(rw - 2, 8)):
				put.call(w.RUG, x, 3)
			put.call(w.POT, 0, rh - 1)
			if big:
				put.call(w.PIANO, 9, 0)
				put.call(w.SHELF, 11, 0)
		"library":
			for x in range(0, mini(rw - 2, 10)):
				put.call(w.SHELF, x, 0)
			put.call(w.TABLE, 2, 2)
			put.call(w.BENCH, 2, 3)
			put.call(w.SOFA, 5, 3)
		"game":
			for x in range(0, mini(rw - 2, 8), 2):
				put.call(w.ARCADE, x, 0)
			put.call(w.SODA_TABLE, 3, 2)
			put.call(w.SOFA, 5, 3)
			put.call(w.RUG, 2, 3)
		"theater":
			put.call(w.TV, 2, 0)
			put.call(w.TV, 3, 0)
			put.call(w.TV, 4, 0)
			for x in range(1, mini(rw - 2, 7)):
				put.call(w.SOFA, x, 2)
				put.call(w.SOFA, x, 4)
		"music":
			put.call(w.PIANO, 2, 0)
			put.call(w.PIANO, 3, 0)
			put.call(w.BENCH, 2, 1)
			put.call(w.PAINTING, 6, 0)
			put.call(w.RUG, 4, 3)
		"pool":
			for y in range(1, rh - 1):
				for x in range(1, rw - 2):
					put.call(w.POOL, x, y)
			put.call(w.BENCH, 0, 0)
			put.call(w.POT, 0, rh - 1)
		"aquarium":
			for x in range(0, mini(rw - 2, 8)):
				put.call(w.AQUARIUM, x, 0)
			put.call(w.BENCH, 2, 3)
			put.call(w.BENCH, 4, 3)
		"observatory":
			put.call(w.TELESCOPE, 3, 1)
			put.call(w.TELESCOPE, 4, 1)
			put.call(w.SHELF, 0, 0)
			put.call(w.RUG, 3, 3)


func spot(id: String) -> Vector2i:
	return spots.get(id, Vector2i(3, 4))


# ================================================================== new furniture you can use
func handles_tile(tt: int) -> bool:
	var w = G.world
	return tt in [w.SOFA, w.BATH, w.PIANO, w.FIREPLACE, w.POOL, w.TOILET]


func interact_tile(tt: int, _tp: Vector2i) -> void:
	var w = G.world
	if tt == w.SOFA:
		await narrate(["You flop onto the comfy sofa. Ahhh. (+5 HP)", "The sofa is SO squishy. Marshmallow cushions!", "You find 3 coins between the cushions! (+3 coins)"].pick_random())
		G.hp = mini(G.max_hp(), G.hp + 5)
	elif tt == w.BATH:
		await narrate("A bubble bath with REAL soda bubbles! You come out squeaky clean and fully rested. (HP restored!)")
		G.hp = G.max_hp()
		Sfx.play("heal")
	elif tt == w.PIANO:
		Sfx.play("level")
		await narrate(["You play 'Twinkle Twinkle Little Gumdrop'. Beautiful!", "You play a song you made up. It's called 'Candy Rumble Boogie'. It slaps.", "Plink plonk plunk. The piano is made of chocolate keys. They're a little sticky."].pick_random())
	elif tt == w.FIREPLACE:
		await narrate("A crackling fire. You toast a marshmallow on a stick. Perfect golden brown! (+1 Toasty Marshmallow)")
		if int(G.xget("toast_day", -1)) != G.day:
			G.xset("toast_day", G.day)
			G.add_item("toasty")
	elif tt == w.POOL:
		if int(G.xget("swim_day", -1)) != G.day:
			G.xset("swim_day", G.day)
			G.add_jolly(5)
			await narrate("CANNONBALL! You swim a few laps in your own pool. Living the dream. (+5 Jolly)")
		else:
			await narrate("You dip your toes in the pool. Lemonade-scented water. Fancy!")
	elif tt == w.TOILET:
		Sfx.play("pour")
		await narrate(["FLUSH! ...Your toilet plays a little jingle. Rich people stuff.", "It's a toilet. It's very clean. Your butler must be working hard."].pick_random())


# ================================================================== the butler
func talk_butler() -> void:
	var home := G.area
	var nm: String = BUTLERS.get(home, "Butler")
	var look := "butler"
	if not G.flag("butler_met_" + home):
		G.set_flag("butler_met_" + home)
		await say(nm, "Welcome home, %s. I am %s, your butler. Snacks, your car, a ride anywhere in town... just ring." % [G.player_name, nm], look)
	while true:
		var opts := ["A snack, please", "Bring my car around", "Limo ride (go anywhere)", "What should I do next?", "Save my game", "That's all"]
		var c: int = await ask(nm, ["How may I help, %s?" % G.player_name, "At your service.", "Shall I polish the gumdrops?"].pick_random(), opts, look)
		match c:
			0:
				G.hp = G.max_hp()
				Sfx.play("heal")
				var snack: String = ["a gumdrop sandwich", "hot cocoa with seven marshmallows", "a cherry soda float", "a tray of rainbow cookies"].pick_random()
				await say(nm, "Here you are: %s. (HP fully restored!)" % snack, look)
			1:
				await _car_service(nm, look)
			2:
				if await limo(nm, look):
					return
			3:
				var gl: Array = Jr.goals()
				await say(nm, "If I may... " + (str(gl[0]) if gl.size() > 0 else "Perhaps a nap?"), look)
				if gl.size() > 1:
					await say(nm, "Also: " + str(gl[1]), look)
			4:
				await S.save_now()
			_:
				await say(nm, "Very good.", look)
				return


func _car_service(nm: String, look: String) -> void:
	if not G.car["owned"]:
		await say(nm, "You don't own a car yet. Gina at the Turbo Taffy Garage has some lovely ones.", look)
		return
	var w = G.world
	var d: Vector2i = w.building_door(G.area)
	w.place_car(w.safe_tile(Vector2i(d.x + 2, d.y + 1), true))
	G.car["hp"] = G.car_max_hp()
	G.car["fuel"] = float(G.car_tank())
	Sfx.play("engine")
	await say(nm, "Your %s is washed, fixed, fueled up, and parked right outside the front door." % G.CAR_MODELS[G.car_model()]["name"], look)


const LIMO_STOPS := [["hall", "City Hall"], ["bar", "Fizzy Pop"], ["garage", "Turbo Taffy Garage"], ["school", "School"],
	["speedway", "Sugar Speedway"], ["marina", "Lake Lollipop Marina"], ["ranger", "Gumdrop Woods"], ["goods", "Gingerbread Village"],
	["farm", "Frosting Farm"], ["outpost", "Chocolate Desert"], ["lodge", "Peppermint Peaks"], ["spacecenter", "Space Center"],
	["diveshop", "Sugar Coast"], ["camp", "Gummy Jungle"], ["temple", "Jungle Temple"]]


## Fast travel to any of the big spots in town. Returns true if you travelled.
func limo(nm: String, look: String) -> bool:
	var opts := []
	for s in LIMO_STOPS:
		opts.append(s[1])
	var i = await G.ui.menu("LIMO RIDE: WHERE TO?", opts + ["Never mind"])
	if i < 0 or i >= LIMO_STOPS.size():
		return false
	var w = G.world
	await say(nm, "Very good. The limo is waiting outside. Do buckle up.", look)
	await G.ui.fade_to(1.0, 0.5)
	var d: Vector2i = w.building_door(LIMO_STOPS[i][0])
	w.set_area("out", w.safe_tile(Vector2i(d.x, d.y + 1), true), "down")
	G.clock = minf(G.clock + 20.0, float(G.NIGHT_START) - 1.0) if not G.is_night() else G.clock
	Sfx.play("engine")
	await G.ui.fade_to(0.0, 0.5)
	G.ui.toast("The limo drops you off at %s." % LIMO_STOPS[i][1], Color("ffe066"))
	return true
