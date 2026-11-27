extends Node
## v0.5: lots more jobs, Gumdrop Woods nature trails, footpaths, critters, Trail Passport.
## Autoloaded as "J".

const WX0 := 97
const WX1 := 148
const WY0 := 58
const WY1 := 119

# Every job in town: id, name, who/where, min age (0 kid, 1 teen, 2 adult)
const JOB_LIST := [
	["soda", "Soda Server", "Barry Bubbles at the Fizzy Pop", 0],
	["mail", "Mail Carrier", "Postmaster Pat at the Post Office (Bay)", 0],
	["factory", "Factory Worker", "Foreman Fudge at the Candy Factory (Bay)", 0],
	["delivery", "Food Delivery", "Chef Gumbo at the Gumdrop Grill (Bay)", 0],
	["paper", "Paper Route", "Editor Ned at the Sprinkle Times (east side)", 0],
	["garden", "Gardener", "Gardener Gail in the park", 0],
	["dog", "Dog Walker", "Patty Paws by the playground", 0],
	["library", "Library Helper", "Bookworm Bo at the Library", 0],
	["dentist", "Dentist Helper", "Dr. Floss at the Smile Clinic (Bay)", 0],
	["ranger", "Park Ranger", "Ranger Rosie at the Ranger Station (Gumdrop Woods)", 0],
	["farm", "Farmhand", "Farmer Fudgeworth at Frosting Farm (south)", 0],
	["range", "Range Attendant", "Bubbles McPop at the Candy Range (Gingerbread Village)", 0],
	["fisher", "Fisherman", "Old Man Pike at the Marina (open day AND night)", 0],
	["chef", "Chef", "Chef Gumbo's kitchen", 1],
	["taxi", "Taxi Driver", "Dispatcher Dot at the Taxi stand (needs a kart)", 1],
	["lifeguard", "Lifeguard", "Coach Wave on the beach", 1],
	["icecream", "Ice Cream Truck", "Mr. Freezy by the garage (needs a kart)", 1],
	["miner", "Crystal Miner", "Miner Mo in the Sugar Flats", 1],
	["shop", "Shop Owner", "Mr. Shelf at the Corner Shop", 2],
]

const STAMPS := {
	"berry": {"name": "Berry Patch", "at": Vector2i(112, 66), "post": Vector2i(114, 66)},
	"mushroom": {"name": "Mushroom Grove", "at": Vector2i(128, 78), "post": Vector2i(130, 77)},
	"lookout": {"name": "Lollipop Lookout", "at": Vector2i(141, 64), "post": Vector2i(139, 63)},
	"falls": {"name": "Soda Falls", "at": Vector2i(120, 96), "post": Vector2i(116, 100)},
	"camp": {"name": "Campfire Clearing", "at": Vector2i(134, 107), "post": Vector2i(137, 109)},
	"ancient": {"name": "Ancient Gumdrop Tree", "at": Vector2i(108, 110), "post": Vector2i(111, 112)},
}
const STAMP_ORDER := ["berry", "mushroom", "lookout", "falls", "camp", "ancient"]

const TRAIL := [Vector2(100, 85), Vector2(107, 84), Vector2(109, 76), Vector2(112, 69), Vector2(120, 70),
	Vector2(127, 76), Vector2(135, 70), Vector2(140, 66), Vector2(144, 75), Vector2(142, 88), Vector2(137, 98),
	Vector2(135, 105), Vector2(124, 113), Vector2(110, 112), Vector2(104, 104), Vector2(103, 92), Vector2(100, 86)]
const SPURS := [
	[Vector2(104, 100), Vector2(112, 100), Vector2(118, 100)],                 # to Soda Falls
	[Vector2(120, 70), Vector2(124, 62), Vector2(126, 57), Vector2(126, 33)],  # north to the Sugar Flats
	[Vector2(107, 84), Vector2(107, 82)],                                      # ranger station door
]
const SIGNS := {
	Vector2i(99, 82): "GUMDROP WOODS TRAILHEAD. Loop trail 1.2 gumdrops long. Collect all 6 Trail Passport stamps! Ranger Station just ahead.",
	Vector2i(121, 68): "NORTH: Sugar Flats & highway.  EAST: Mushroom Grove, Lollipop Lookout.  WEST: Berry Patch.",
	Vector2i(141, 90): "CAMPFIRE CLEARING ahead. Please roast marshmallows responsibly.",
	Vector2i(105, 98): "SODA FALLS ->  Fizzy water from deep under the Woods. Fishing allowed!",
	Vector2i(102, 108): "The ANCIENT GUMDROP TREE is over 1,000 years old. Please don't lick it.",
}
const DOG_SPOTS := [Vector2i(24, 21), Vector2i(30, 75), Vector2i(54, 57), Vector2i(46, 81), Vector2i(30, 61), Vector2i(70, 61), Vector2i(20, 33)]
const ICE_SPOTS := [Vector2i(24, 21), Vector2i(54, 57), Vector2i(46, 81), Vector2i(22, 104), Vector2i(66, 75), Vector2i(101, 86), Vector2i(48, 72)]
const SORT_SHELVES := ["A-H", "I-P", "Q-Z"]

var critters: Array = []
var birds: Array = []
var t := 0.0
var dog_pos := Vector2.ZERO


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func in_woods(p: Vector2) -> bool:
	var tx := p.x / 16.0
	var ty := p.y / 16.0
	return tx >= WX0 and tx <= WX1 and ty >= WY0 and ty <= WY1


# ================================================================== map generation
func gen_paths(w: Node, rng: RandomNumberGenerator) -> void:
	# riverside greenway on the north bank + a beach boardwalk
	for x in range(3, 96):
		if w.T(x, 61) in [w.GRASS, w.TREE, w.FLOWER, w.LOLLI_TREE, w.BUSH]:
			w.setT(x, 61, w.PATH)
	# footpath through the big west block (between bank and realtor rows)
	for y in range(32, 37):
		if w.T(4, y) in [w.GRASS, w.TREE, w.FLOWER, w.BUSH]:
			w.setT(4, y, w.PATH)
	# road out to the woods + trailhead lot
	w.fill(86, 84, 14, 2, w.ROAD)
	# Gumdrop Woods
	for y in range(WY0, WY1 + 1):
		for x in range(WX0, WX1 + 1):
			var v: int = w.GRASS
			if x == WX0 or x == WX1 or y == WY0 or y == WY1:
				v = w.TREE
			else:
				var r := rng.randf()
				if r < 0.30:
					v = w.TREE
				elif r < 0.36:
					v = w.LOLLI_TREE
				elif r < 0.42:
					v = w.BUSH
				elif r < 0.46:
					v = w.FLOWER
				elif r < 0.47:
					v = w.STUMP
			w.setT(x, y, v)
	w.fill(97, 84, 4, 2, w.ROAD)
	w.fill(98, 82, 4, 6, w.LOT)
	# clearings
	for id in STAMPS:
		_clear(w, rng, STAMPS[id]["at"], 4.2)
	_clear(w, rng, Vector2i(107, 80), 5.0)
	# trails
	for i in TRAIL.size() - 1:
		_carve(w, rng, TRAIL[i], TRAIL[i + 1])
	for sp in SPURS:
		for i in sp.size() - 1:
			_carve(w, rng, sp[i], sp[i + 1])
	# landmarks
	for p in [Vector2i(110, 64), Vector2i(112, 63), Vector2i(115, 64), Vector2i(109, 67), Vector2i(115, 68), Vector2i(111, 70)]:
		w.setT(p.x, p.y, w.BERRY)
	for p in [Vector2i(126, 80), Vector2i(129, 81), Vector2i(131, 79), Vector2i(125, 77), Vector2i(131, 75), Vector2i(127, 74)]:
		w.setT(p.x, p.y, w.MUSHROOM)
	w.setT(141, 62, w.TELESCOPE)
	for p in [Vector2i(143, 61), Vector2i(144, 63), Vector2i(138, 61)]:
		w.setT(p.x, p.y, w.ROCK)
	# Soda Falls pond
	for y in range(90, 100):
		for x in range(114, 127):
			var d := Vector2((x - 120.0) / 4.6, (y - 95.0) / 3.3).length()
			if d < 1.0:
				w.setT(x, y, w.WATER)
			elif d < 1.35 and w.T(x, y) != w.TRAIL:
				w.setT(x, y, w.SAND if y > 95 else w.GRASS)
	for x in range(118, 123):
		w.setT(x, 91, w.FALLS)
		w.setT(x, 90, w.GRASS)   # a little ledge so you can walk up to the falls
	for p in [Vector2i(117, 91), Vector2i(123, 91), Vector2i(116, 92), Vector2i(124, 92)]:
		w.setT(p.x, p.y, w.ROCK)
	# campsite
	w.setT(134, 107, w.CAMPFIRE)
	for p in [Vector2i(132, 107), Vector2i(136, 107), Vector2i(134, 105)]:
		w.setT(p.x, p.y, w.LOG)
	# ancient tree (a 2x2 grove of giant lollipop trees) + stump bench
	for p in [Vector2i(107, 108), Vector2i(108, 108), Vector2i(107, 109), Vector2i(108, 109)]:
		w.setT(p.x, p.y, w.LOLLI_TREE)
	w.setT(105, 111, w.STUMP)
	for id in STAMPS:
		var pp: Vector2i = STAMPS[id]["post"]
		w.setT(pp.x, pp.y, w.STAMP)
	for sp2 in SIGNS:
		w.setT(sp2.x, sp2.y, w.SIGN)
	# make sure every stamp post / sign has walkable ground next to it
	for pp2 in _feature_tiles():
		for nb in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
			var q: Vector2i = pp2 + nb
			if w.T(q.x, q.y) in [w.TREE, w.BUSH, w.LOLLI_TREE, w.STUMP]:
				w.setT(q.x, q.y, w.GRASS)
	_spawn_critters(w, rng)


func _feature_tiles() -> Array:
	var out := []
	for id in STAMPS:
		out.append(STAMPS[id]["post"])
	for s in SIGNS:
		out.append(s)
	return out


func _clear(w: Node, rng: RandomNumberGenerator, c: Vector2i, r: float) -> void:
	for y in range(c.y - int(r) - 1, c.y + int(r) + 2):
		for x in range(c.x - int(r) - 1, c.x + int(r) + 2):
			if x <= WX0 or x >= WX1 or y <= WY0 or y >= WY1:
				continue
			if Vector2(x - c.x, y - c.y).length() <= r:
				w.setT(x, y, w.FLOWER if rng.randf() < 0.18 else w.GRASS)


func _carve(w: Node, rng: RandomNumberGenerator, a: Vector2, b: Vector2) -> void:
	var steps := int(a.distance_to(b) * 4.0) + 1
	for s in steps + 1:
		var p := a.lerp(b, float(s) / steps)
		for dy in range(-2, 3):
			for dx in range(-2, 3):
				var x := int(round(p.x)) + dx
				var y := int(round(p.y)) + dy
				var d := Vector2(x, y).distance_to(p)
				var tt: int = w.T(x, y)
				if tt in [w.ROAD, w.LOT, w.BLDG, w.DOOR, w.HIGHWAY, w.WATER]:
					continue
				if d <= 1.05:
					w.setT(x, y, w.TRAIL)
				elif d <= 2.2 and tt in [w.TREE, w.BUSH, w.LOLLI_TREE, w.STUMP, w.CRYSTAL, w.ROCK]:
					w.setT(x, y, w.FLOWER if rng.randf() < 0.15 else w.GRASS)


# ================================================================== critters (bunnies, birds, fireflies)
func _spawn_critters(w: Node, rng: RandomNumberGenerator) -> void:
	critters.clear()
	var tries := 0
	while critters.size() < 14 and tries < 2000:
		tries += 1
		var x := rng.randi_range(WX0 + 2, WX1 - 2)
		var y := rng.randi_range(WY0 + 2, WY1 - 2)
		if w.T(x, y) in [w.GRASS, w.FLOWER]:
			var kind := "bunny" if critters.size() % 3 != 2 else "squirrel"
			critters.append({"home": Vector2(x * 16 + 8, y * 16 + 8), "pos": Vector2(x * 16 + 8, y * 16 + 8), "vel": Vector2.ZERO,
				"hop": 0.0, "wait": rng.randf_range(0.5, 3.0), "kind": kind, "flip": false})
	birds.clear()
	for i in 5:
		birds.append({"pos": Vector2(rng.randf_range(WX0, WX1) * 16, rng.randf_range(WY0, WY1) * 16), "vel": Vector2(rng.randf_range(-40, 40), rng.randf_range(-12, 12)), "c": i})


func _process(delta: float) -> void:
	t += delta
	if G.mode != "world" or G.area != "out" or G.world == null:
		return
	var pp: Vector2 = W().pos
	var woods_now := in_woods(pp) and not G.is_night()
	if woods_now and Sfx.current_song == "town":
		Sfx.play_music("woods")
	elif not woods_now and Sfx.current_song == "woods":
		W().update_music()
	if not in_woods(pp) and pp.distance_to(Vector2(122 * 16, 88 * 16)) > 1400:
		_update_dog(delta)
		return
	for c in critters:
		c["wait"] = float(c["wait"]) - delta
		var p: Vector2 = c["pos"]
		var away := p - pp
		if away.length() < 36.0 and float(c["hop"]) <= 0.0:
			c["vel"] = away.normalized() * 70.0
			c["hop"] = 0.5
		elif float(c["wait"]) <= 0.0 and float(c["hop"]) <= 0.0:
			c["wait"] = randf_range(1.0, 3.5)
			var home: Vector2 = c["home"]
			var tgt := home + Vector2(randf_range(-40, 40), randf_range(-40, 40))
			c["vel"] = (tgt - p).normalized() * 34.0
			c["hop"] = 0.45
		if float(c["hop"]) > 0.0:
			c["hop"] = float(c["hop"]) - delta
			var np: Vector2 = p + (c["vel"] as Vector2) * delta
			var w = W()
			if not w.is_solid(int(np.x / 16), int(np.y / 16)) and (np as Vector2).distance_to(c["home"]) < 110.0:
				c["pos"] = np
			if absf((c["vel"] as Vector2).x) > 1.0:
				c["flip"] = (c["vel"] as Vector2).x < 0.0
	for b in birds:
		b["pos"] = (b["pos"] as Vector2) + (b["vel"] as Vector2) * delta
		var bp: Vector2 = b["pos"]
		if bp.x < WX0 * 16 or bp.x > WX1 * 16:
			b["vel"] = Vector2(-(b["vel"] as Vector2).x, (b["vel"] as Vector2).y)
		if bp.y < WY0 * 16 or bp.y > WY1 * 16:
			b["vel"] = Vector2((b["vel"] as Vector2).x, -(b["vel"] as Vector2).y)
	_update_dog(delta)


func _update_dog(delta: float) -> void:
	if G.task.get("kind", "") != "dog":
		dog_pos = Vector2.ZERO
		return
	var pp: Vector2 = W().pos
	if dog_pos == Vector2.ZERO or dog_pos.distance_to(pp) > 120:
		dog_pos = pp + Vector2(-14, 6)
	var tgt := pp + Vector2(-16, 6)
	dog_pos = dog_pos.lerp(tgt, clampf(delta * 5.0, 0.0, 1.0))


func world_ents() -> Array:
	var out := []
	if G.area != "out":
		return out
	var pp: Vector2 = W().pos
	for c in critters:
		if (c["pos"] as Vector2).distance_to(pp) < 420:
			out.append(["j", (c["pos"] as Vector2).y, c])
	if dog_pos != Vector2.ZERO:
		out.append(["j", dog_pos.y, {"kind": "dog", "pos": dog_pos}])
	return out


func draw_ent(w: Node2D, e: Dictionary, c: Vector2) -> void:
	var sp: Vector2 = w.to_screen(e["pos"], c)
	match str(e["kind"]):
		"bunny":
			var hop := absf(sin(float(e.get("hop", 0.0)) * 12.0)) * 5.0 if float(e.get("hop", 0.0)) > 0.0 else 0.0
			var fx := -1.0 if bool(e.get("flip", false)) else 1.0
			w.draw_rect(Rect2(sp + Vector2(-7, -2), Vector2(14, 4)), Color(0, 0, 0, 0.2))
			w.draw_circle(sp + Vector2(0, -7 - hop), 7, Color("fff8f4"))
			w.draw_circle(sp + Vector2(fx * 7, -12 - hop), 5, Color("fff8f4"))
			w.draw_rect(Rect2(sp + Vector2(fx * 5 - 2, -26 - hop), Vector2(3, 10)), Color("fff8f4"))
			w.draw_rect(Rect2(sp + Vector2(fx * 9 - 2, -25 - hop), Vector2(3, 9)), Color("fff8f4"))
			w.draw_rect(Rect2(sp + Vector2(fx * 9 - 1, -23 - hop), Vector2(1, 6)), Color("ffb0c8"))
			w.draw_rect(Rect2(sp + Vector2(fx * 9, -13 - hop), Vector2(2, 2)), Color("1d1424"))
			w.draw_circle(sp + Vector2(-fx * 7, -6 - hop), 3, Color("ffffff"))
		"squirrel":
			var hop2 := absf(sin(float(e.get("hop", 0.0)) * 12.0)) * 4.0 if float(e.get("hop", 0.0)) > 0.0 else 0.0
			var fx2 := -1.0 if bool(e.get("flip", false)) else 1.0
			w.draw_rect(Rect2(sp + Vector2(-6, -2), Vector2(12, 4)), Color(0, 0, 0, 0.2))
			w.draw_circle(sp + Vector2(-fx2 * 7, -14 - hop2), 7, Color("c87a3a"))
			w.draw_circle(sp + Vector2(0, -6 - hop2), 6, Color("e0904a"))
			w.draw_circle(sp + Vector2(fx2 * 6, -11 - hop2), 4, Color("e0904a"))
			w.draw_rect(Rect2(sp + Vector2(fx2 * 7, -13 - hop2), Vector2(2, 2)), Color("1d1424"))
		"dog":
			w._draw_sprite("kitten", W().dir == "left", e["pos"], c, 1.1, Color(0.85, 0.62, 0.4), absf(sin(t * 9.0)) * 1.5)
			w.draw_rect(Rect2(sp + Vector2(-9, -20), Vector2(4, 8)), Color("6a4020"))
			w.draw_rect(Rect2(sp + Vector2(5, -20), Vector2(4, 8)), Color("6a4020"))


func draw_overlay(w: Node2D, c: Vector2) -> void:
	if G.area != "out":
		return
	var pp: Vector2 = W().pos
	if not in_woods(pp):
		return
	for b in birds:
		var sp: Vector2 = w.to_screen(b["pos"], c)
		if sp.x < -20 or sp.x > 660 or sp.y < -20 or sp.y > 380:
			continue
		var flap := sin(t * 10.0 + float(b["c"])) * 4.0
		var col: Color = [Color("4aa8ff"), Color("e8364f"), Color("ffd030"), Color("fffaf0"), Color("ff9ad0")][int(b["c"]) % 5]
		w.draw_line(sp, sp + Vector2(-7, -3 - flap), col, 2)
		w.draw_line(sp, sp + Vector2(7, -3 - flap), col, 2)
	# campfire flicker
	var cf: Vector2 = w.to_screen(Vector2(134 * 16 + 8, 107 * 16 + 6), c)
	if cf.x > -60 and cf.x < 700 and cf.y > -60 and cf.y < 420:
		for i in 3:
			var fl := sin(t * 14.0 + i * 2.1) * 2.0
			w.draw_circle(cf + Vector2((i - 1) * 5, -6 - i % 2 * 4 + fl), 4.5 - i % 2, Color(1.0, 0.55 + i * 0.15, 0.1, 0.85))
		if G.is_night():
			w.draw_circle(cf, 60, Color(1.0, 0.6, 0.2, 0.08))
	# fireflies at night (and a few at dusk)
	if G.is_night() or G.clock > 19 * 60:
		for i in 40:
			var fx := fmod(i * 131.7 + sin(t * 0.6 + i) * 30.0, 640.0)
			var fy := fmod(i * 73.3 + cos(t * 0.5 + i * 1.3) * 24.0, 360.0)
			var a := 0.5 + 0.5 * sin(t * 3.0 + i * 1.7)
			w.draw_circle(Vector2(fx, fy), 2.0, Color(1.0, 1.0, 0.5, a * 0.9))
			w.draw_circle(Vector2(fx, fy), 5.0, Color(1.0, 1.0, 0.5, a * 0.15))


func critter_at(p: Vector2) -> Dictionary:
	for c in critters:
		if (c["pos"] as Vector2).distance_to(p) < 18.0:
			return c
	return {}


func pet_critter(c: Dictionary) -> void:
	G.bump("bunny")
	Sfx.play("friend")
	if str(c["kind"]) == "bunny":
		await narrate(["You pet the bunny. Its fur is as soft as cotton candy! It wiggles its nose at you.", "The bunny lets you pet it. It smells faintly of carrots and caramel.", "Boop! The bunny boops you back."].pick_random())
	else:
		await narrate(["The squirrel chitters at you and hides a gumdrop in its cheek.", "The squirrel lets you pat its fluffy tail. Then it runs off with your shoelace. Wait, no, it gave it back."].pick_random())


# ================================================================== tiles
func sign_text(tp: Vector2i) -> String:
	return SIGNS.get(tp, "")


func interact(key: String, tp: Vector2i) -> bool:
	match key:
		"mushroom":
			await narrate(["A spotted gumdrop mushroom. It smells like strawberries. Don't eat wild mushrooms! Even candy ones.", "This mushroom has a tiny door in it. Somebody very small lives here.", "A glowing jelly mushroom. It giggles when you poke it."].pick_random())
		"log":
			await narrate("You sit on the log and listen to the woods. Birds chirp. Somewhere, a bunny sneezes. So peaceful.")
		"stump":
			await narrate(["A tree stump. You count the rings: 1, 2, 3... 47... you lose count.", "A comfy stump. A squirrel left an acorn-shaped gumdrop here."].pick_random())
		"campfire":
			await campfire()
		"berry":
			await pick_berries(tp)
		"stamp":
			await stamp_post(tp)
		"telescope":
			await telescope()
		"falls":
			await falls()
		_:
			return false
	return true


func campfire() -> void:
	var c: int = await ask("", "A crackling campfire. Roast a marshmallow?", ["Roast one!", "Tell a campfire story", "Leave"])
	if c == 0:
		var day_key := int(G.xget("roast_day", -1))
		G.hp = G.max_hp()
		Sfx.play("heal")
		if day_key != G.day:
			G.xset("roast_day", G.day)
			G.add_item("toasty")
			G.add_jolly(1)
			await narrate("You roast a marshmallow until it's PERFECTLY golden. Mmm! (HP fully restored, and you saved one for later: Toasty Marshmallow)")
		else:
			await narrate("Another marshmallow! Golden on the outside, gooey on the inside. (HP fully restored)")
		G.bump("roast")
	elif c == 1:
		await narrate(["Once upon a time, a gummy bear got lost in these woods... and found a SECOND gummy bear. They became best friends. The end. (Spooky!)",
			"They say on foggy nights, the Ghost of Grandpa Gobstopper wanders the trail looking for his lost teeth. Brush your teeth, kids!",
			"Legend says the Ancient Gumdrop Tree grants one wish... but only if you ask it nicely. And say please. And thank you.",
			"Long ago, a peppermint wolf howled at the moon every night. Turns out he just wanted someone to share his candy with."].pick_random())


func pick_berries(tp: Vector2i) -> void:
	var picked: Dictionary = G.xdict("berries")
	var k := "%d_%d" % [tp.x, tp.y]
	if int(picked.get(k, -1)) == G.day:
		await narrate("This bush is all picked. The berries grow back overnight!")
		return
	picked[k] = G.day
	var n := randi_range(1, 3)
	for i in n:
		G.add_item("gumberry")
	Sfx.play("pop")
	G.bump("berries", n)
	await narrate("You pick %d juicy Gumberr%s! (Eat them from your Items to heal!)" % [n, "y" if n == 1 else "ies"])


func telescope() -> void:
	Sfx.play("select")
	await narrate(["You look through the telescope... You can see the whole city! There's the Gumdrop Bank, all shiny and gold.",
		"Through the telescope: Bubblegum Bay sparkles. A tiny Captain Salt is waving at the seagulls.",
		"Through the telescope: the Peppermint Plant, far to the east. Its smokestacks puff out little candy-cane clouds.",
		"You spot the Sugar Speedway! Karts zoom around the track like colorful ants.",
		"You spot a rare Rainbow Robin! It winks at you. Probably."].pick_random())
	if not G.flag("lookout_seen"):
		G.set_flag("lookout_seen")
		G.add_jolly(3)


func falls() -> void:
	if int(G.xget("wish_day", -1)) == G.day:
		await narrate("Soda Falls fizzes and bubbles. You already made a wish today. Patience!")
		return
	var c: int = await ask("", "Soda Falls! The water fizzes like ginger ale. Toss in a coin and make a wish?", ["Make a wish (1 coin)", "Just watch"])
	if c != 0:
		await narrate("You watch the fizzy waterfall for a while. It's very relaxing. Pop... pop... pop...")
		return
	if G.coins < 1:
		await narrate("You don't even have 1 coin! You make a wish for coins instead. Seems fair.")
		return
	G.coins -= 1
	G.xset("wish_day", G.day)
	Sfx.play("coin")
	var r := randf()
	if r < 0.5:
		var win := randi_range(5, 30)
		G.coins += win
		await narrate("Plink! The falls bubble up... and spit out %d coins! Wishes DO come true!" % win)
	elif r < 0.8:
		G.add_item("candy_floss")
		await narrate("Plink! A fluffy Candy Floss floats down the waterfall and lands right in your hands!")
	else:
		G.add_jolly(5)
		await narrate("Plink! Nothing happens... but you feel REALLY happy all of a sudden. (+5 Jolly)")


func stamp_post(tp: Vector2i) -> void:
	var id := ""
	for k in STAMPS:
		if STAMPS[k]["post"] == tp:
			id = k
	if id == "":
		return
	var st: Dictionary = G.xdict("stamps")
	var today: Dictionary = G.xdict("stamp_today")
	if int(today.get(id, -1)) != G.day:
		today[id] = G.day
		G.bump("hike")
	if st.has(id):
		await narrate("TRAIL PASSPORT: %s. You already have this stamp! (%d/%d)" % [STAMPS[id]["name"], st.size(), STAMPS.size()])
		return
	st[id] = G.day
	Sfx.play("level")
	G.add_jolly(2)
	await narrate("*KA-CHUNK!* You stamp your Trail Passport: %s! (%d/%d stamps)" % [STAMPS[id]["name"], st.size(), STAMPS.size()])
	if st.size() >= STAMPS.size():
		await narrate("Your Trail Passport is FULL! Show it to Ranger Rosie at the Ranger Station!")


# ================================================================== boards
func job_board() -> void:
	var lines := []
	for j in JOB_LIST:
		var age_txt: String = ["", " (Teen+)", " (Adult)"][int(j[3])]
		lines.append("%s%s - %s" % [j[1], age_txt, j[2]])
	await narrate("SPRINKLETON JOB BOARD. Help wanted all over town!")
	var page := []
	for i in lines.size():
		page.append(lines[i])
		if page.size() == 4 or i == lines.size() - 1:
			await narrate("\n".join(PackedStringArray(page)))
			page = []
	var tried := 0
	for j in JOB_LIST:
		if int(G.jobs.get(j[0], 0)) > 0:
			tried += 1
	await narrate("You've worked %d of %d jobs. Every job gets promotions: the more you work, the more you earn!" % [tried, JOB_LIST.size()])


func job_ranks_text() -> String:
	var jl := []
	for j in JOB_LIST:
		if j[0] == "shop":
			continue
		var xp := int(G.jobs.get(j[0], 0))
		if xp > 0:
			jl.append("%s %d" % [j[1], G.job_rank(j[0])])
	if jl.is_empty():
		return "none yet (check the Job Board in City Hall!)"
	return ", ".join(PackedStringArray(jl))


# ================================================================== NPCs
func npc_has_news(id: String) -> bool:
	match id:
		"rosie":
			return not G.flag("rosie_met") or (G.xdict("stamps").size() >= STAMPS.size() and not G.flag("passport_done"))
		"gail", "patty", "ned", "bo", "floss":
			return not G.flag(id + "_met")
		"wave", "freezy", "mo":
			return not G.flag(id + "_met") and G.age >= 1
	return false


func talk(id: String) -> bool:
	match id:
		"rosie": await t_rosie()
		"hiker": await say("Hiker Hank", ["I've hiked every trail in Sprinkleton. Twice. Backwards once. Don't ask.", "Pro tip: the Berry Patch regrows every morning. Free snacks!", "Bunnies get scared if you run at them. Walk slowly, then press Z to pet one!", "The north trail goes all the way up to the Sugar Flats. Great for a long walk!"].pick_random(), "hiker")
		"birder": await say("Birdwatcher Bree", ["Shh! I'm watching a Toffee Finch. It's... it's eating a toffee. Amazing.", "There are 5 kinds of birds in these woods. The blue ones are Blueberry Jays!", "Did you know birds don't have teeth? So they never get cavities. Lucky."].pick_random(), "hiker")
		"camper": await say("Camper Cam", ["I'm camping out here all week! The campfire is perfect for marshmallows.", "Try telling a story at the campfire. I've heard them all. The gummy bear one is the scariest.", "Last night I saw fireflies EVERYWHERE. Come back at night!"].pick_random(), "kid1")
		"gail": await t_gail()
		"patty": await t_patty()
		"wave": await t_wave()
		"freezy": await t_freezy()
		"mo": await t_mo()
		"floss": await t_floss()
		"ned": await t_ned()
		"bo": await t_bo()
		_:
			return false
	return true


func _busy_check(who: String, look: String) -> bool:
	if not G.task.is_empty():
		await say(who, "You're already on a job! Finish that one first.", look)
		return true
	if G.clock > 19 * 60 or G.clock < G.DAY_START:
		await say(who, "It's getting late! The Rumble's coming. Come back tomorrow morning.", look)
		return true
	return false


func _rank_line(id: String) -> String:
	return "(%s rank %d)" % [_job_name(id), G.job_rank(id)]


func _job_name(id: String) -> String:
	for j in JOB_LIST:
		if j[0] == id:
			return j[1]
	return id.capitalize()


# ------------------------------------------------------------------ Ranger Rosie
func t_rosie() -> void:
	var look := "ranger"
	if not G.flag("rosie_met"):
		G.set_flag("rosie_met")
		await say("Ranger Rosie", "Howdy, hiker! Welcome to Gumdrop Woods! I'm Ranger Rosie. I keep these trails clean and the bunnies happy.", look)
		await say("Ranger Rosie", "Here's your TRAIL PASSPORT. There are 6 stamp posts around the woods. Collect them all and I'll give you something special!", look)
	var st: Dictionary = G.xdict("stamps")
	if st.size() >= STAMPS.size() and not G.flag("passport_done"):
		G.set_flag("passport_done")
		G.coins += 400
		G.add_jolly(15)
		Sfx.play("level")
		await say("Ranger Rosie", "A FULL PASSPORT! You've seen every corner of Gumdrop Woods! You're an official TRAIL BLAZER! Here's 400 coins!", look)
	while true:
		var c: int = await ask("Ranger Rosie", "What can I do for you? %s" % _rank_line("ranger"), ["Trail Patrol job", "My Trail Passport", "Woods tips", "Bye"], look)
		match c:
			0:
				if await _busy_check("Ranger Rosie", look):
					return
				var ids := STAMP_ORDER.duplicate()
				ids.shuffle()
				ids = ids.slice(0, 4)
				var tg := []
				var names := []
				for id in ids:
					tg.append(STAMPS[id]["at"])
					names.append(STAMPS[id]["name"])
				G.task = {"kind": "patrol", "targets": tg, "ordered": false, "time": 170.0, "label": "Trail Patrol: check 4 spots", "names": names, "done": 0}
				await say("Ranger Rosie", "Check on these spots and pick up any litter: %s. Any order you like. Go go go!" % ", ".join(PackedStringArray(names)), look)
				return
			1:
				var have := []
				var need := []
				for id in STAMP_ORDER:
					(have if st.has(id) else need).append(STAMPS[id]["name"])
				await say("Ranger Rosie", "Stamps: %d/%d. %s%s" % [st.size(), STAMPS.size(), ("Got: " + ", ".join(PackedStringArray(have)) + ". ") if have.size() > 0 else "", ("Still need: " + ", ".join(PackedStringArray(need)) + ".") if need.size() > 0 else "ALL DONE!"], look)
			2:
				await say("Ranger Rosie", ["The campfire heals you right up. Roasted marshmallows are basically medicine.", "Berry bushes regrow every morning. Gumberries make a great trail snack!", "Toss a coin into Soda Falls once a day for a wish. Sometimes they come true!", "At night the woods fill with fireflies. It's the prettiest thing in Sprinkleton.", "You can fish in the Soda Falls pond. I hear there are some rare ones in there."].pick_random(), look)
			_:
				return


# ------------------------------------------------------------------ Gardener Gail (water flowers)
func t_gail() -> void:
	var look := "gardener"
	if not G.flag("gail_met"):
		G.set_flag("gail_met")
		await say("Gardener Gail", "Oh, hello dear! I'm Gardener Gail. I keep Sprinkleton's flowers blooming. But my knees aren't what they used to be...", look)
	var c: int = await ask("Gardener Gail", "Would you water some flowers for me? %s" % _rank_line("garden"), ["Sure!", "Not now"], look)
	if c != 0 or await _busy_check("Gardener Gail", look):
		return
	var w = W()
	var cands := []
	for y in range(4, 75):
		for x in range(4, 94):
			if w.T(x, y) == w.FLOWER and Vector2(x, y).distance_to(Vector2(18, 19)) < 32:
				cands.append(Vector2i(x, y))
	cands.shuffle()
	var tg := cands.slice(0, 5)
	if tg.size() < 3:
		await say("Gardener Gail", "Hmm, all the flowers look fine today. Come back tomorrow!", look)
		return
	G.task = {"kind": "garden", "targets": tg, "ordered": false, "time": 130.0, "label": "Water %d flowers (markers)" % tg.size(), "done": 0}
	await say("Gardener Gail", "Thank you, sweetie! Water the thirsty flowers with the yellow markers. They're all close by.", look)


# ------------------------------------------------------------------ Patty Paws (dog walking)
func t_patty() -> void:
	var look := "lady"
	if not G.flag("patty_met"):
		G.set_flag("patty_met")
		await say("Patty Paws", "Hi! I'm Patty Paws, Sprinkleton's #1 dog walker! But I have WAY too many dogs today.", look)
	var c: int = await ask("Patty Paws", "Can you walk Biscuit for me? He loves the park, the beach and the playground! %s" % _rank_line("dog"), ["Walk Biscuit!", "Not now"], look)
	if c != 0 or await _busy_check("Patty Paws", look):
		return
	var spots := DOG_SPOTS.duplicate()
	spots.shuffle()
	var tg := spots.slice(0, 3)
	G.task = {"kind": "dog", "targets": tg, "idx": 0, "ordered": true, "time": 150.0, "label": "Walk Biscuit the puppy", "done": 0}
	await say("Patty Paws", "Here's his leash! Biscuit wants to visit 3 spots, follow the yellow marker. Woof! (That was me, not Biscuit.)", look)


# ------------------------------------------------------------------ Coach Wave (lifeguard)
func t_wave() -> void:
	var look := "lifeguard"
	if not G.flag("wave_met"):
		G.set_flag("wave_met")
		await say("Coach Wave", "Yo! Coach Wave, head lifeguard of Bubblegum Beach! Swimmers get tired out there. Somebody's gotta toss 'em a ring!", look)
	if G.age < 1:
		await say("Coach Wave", "Lifeguards gotta be Teens or older, little buddy. Come back when you're older! You can still swim. Sort of.", look)
		return
	var c: int = await ask("Coach Wave", "Take a lifeguard shift? (2 hours) %s" % _rank_line("lifeguard"), ["Let's save some swimmers!", "Not now"], look)
	if c != 0:
		return
	if G.clock >= 19 * 60:
		await say("Coach Wave", "Beach is closed for the night!", look)
		return
	var saved: int = await G.main.play_mini("lifeguard")
	var pay := G.job_pay("lifeguard", saved * 7 + 8)
	_pay_shift("lifeguard", pay)
	await say("Coach Wave", "You saved %d swimmers! Totally radical! Here's %d coins." % [saved, pay], look)


# ------------------------------------------------------------------ Mr. Freezy (ice cream truck)
func t_freezy() -> void:
	var look := "freezy"
	if not G.flag("freezy_met"):
		G.set_flag("freezy_met")
		await say("Mr. Freezy", "Ding-a-ling-a-ling! I'm Mr. Freezy! I sell ice cream all over town. Well, I DID. My truck's engine went BRRR. Literally. It froze.", look)
	if G.age < 1:
		await say("Mr. Freezy", "Driving the ice cream route is for Teens and up. Here, have a free sprinkle cone for being cute!", look)
		return
	if not G.car["owned"]:
		await say("Mr. Freezy", "You'll need your own kart to do the route. I'll strap a freezer to the back! Get one at the garage.", look)
		return
	var c: int = await ask("Mr. Freezy", "Drive my ice cream route? Park, beach, playground... customers everywhere! %s" % _rank_line("icecream"), ["Ding-a-ling, let's go!", "Not now"], look)
	if c != 0 or await _busy_check("Mr. Freezy", look):
		return
	var spots := ICE_SPOTS.duplicate()
	spots.shuffle()
	var tg := spots.slice(0, 4)
	G.task = {"kind": "icecream", "targets": tg, "ordered": false, "time": 140.0, "label": "Ice cream route: drive to 4 stops", "done": 0}
	await say("Mr. Freezy", "Drive your kart to the 4 yellow markers. The faster you go, the less it melts! Ding-a-ling!", look)


# ------------------------------------------------------------------ Miner Mo (crystals)
func t_mo() -> void:
	var look := "miner"
	if not G.flag("mo_met"):
		G.set_flag("mo_met")
		await say("Miner Mo", "Well howdy! Miner Mo's the name, rock candy's the game! These Sugar Flats are FULL of sugar crystals.", look)
	if G.age < 1:
		await say("Miner Mo", "Mining's a job for Teens and up. Too many pointy crystals. Come back when you're bigger!", look)
		return
	var c: int = await ask("Miner Mo", "Mine 3 crystals for me? %s" % _rank_line("miner"), ["Grab my pickaxe!", "Not now"], look)
	if c != 0 or await _busy_check("Miner Mo", look):
		return
	var w = W()
	var cands := []
	for y in range(3, 56):
		for x in range(98, 148):
			if w.T(x, y) == w.CRYSTAL:
				var open := false
				for nb in [Vector2i(0, 1), Vector2i(0, -1), Vector2i(1, 0), Vector2i(-1, 0)]:
					if not w.is_solid(x + nb.x, y + nb.y):
						open = true
				if open and Vector2(x, y).distance_to(Vector2(112, 36)) < 30:
					cands.append(Vector2i(x, y))
	cands.shuffle()
	var tg := cands.slice(0, 3)
	if tg.is_empty():
		await say("Miner Mo", "Huh, looks like we mined 'em all! They'll grow back. Crystals are funny like that.", look)
		return
	G.task = {"kind": "crystal", "targets": tg, "ordered": false, "time": 140.0, "label": "Mine %d sugar crystals" % tg.size(), "done": 0}
	await say("Miner Mo", "Walk up to the marked crystals and I'll pay you for every one. Yee-haw!", look)


# ------------------------------------------------------------------ Dr. Floss (brush sugar bugs)
func t_floss() -> void:
	var look := "doc"
	if not G.flag("floss_met"):
		G.set_flag("floss_met")
		await say("Dr. Floss", "Welcome to the Smile Clinic! I'm Dr. Floss. In a town made of candy, I am VERY busy. Sugar Bugs are everywhere!", look)
	var c: int = await ask("Dr. Floss", "Help me brush away Sugar Bugs? (2 hours) %s" % _rank_line("dentist"), ["Brush brush brush!", "Free checkup", "Not now"], look)
	if c == 1:
		G.hp = G.max_hp()
		Sfx.play("heal")
		await say("Dr. Floss", "Open wide... Ahh. Lovely! Your teeth are fine, but I'll patch you up anyway. (HP restored) Remember: brush twice a day!", look)
		return
	if c != 0:
		return
	if G.clock >= 19 * 60:
		await say("Dr. Floss", "The clinic's closing for the night!", look)
		return
	var n: int = await G.main.play_mini("brush")
	var pay := G.job_pay("dentist", n * 3 + 8)
	_pay_shift("dentist", pay)
	await say("Dr. Floss", "You brushed away %d Sugar Bugs! Sparkly clean! Here's %d coins." % [n, pay], look)


# ------------------------------------------------------------------ Editor Ned (paper route)
func t_ned() -> void:
	var look := "kid3"
	if not G.flag("ned_met"):
		G.set_flag("ned_met")
		await say("Editor Ned", "STOP THE PRESSES! Oh, hi. I'm Ned, editor of the Sprinkle Times. Biggest newspaper in town! Only newspaper in town.", look)
	var c: int = await ask("Editor Ned", "Wanna do a paper route? 5 stops. Before 10 AM pays extra! %s" % _rank_line("paper"), ["Hot off the press!", "Read today's paper", "Not now"], look)
	if c == 1:
		await S.tv_news()
		return
	if c != 0 or await _busy_check("Editor Ned", look):
		return
	var ids: Array = L._random_buildings(5, ["plant", "diner", "news", "ranger"])
	var tg := []
	for id in ids:
		tg.append(W().building_door(id) + Vector2i(0, 1))
	G.task = {"kind": "paper", "targets": tg, "ordered": false, "time": 120.0, "label": "Paper route: 5 stops (any order)", "done": 0,
		"early": G.clock < 10 * 60}
	await say("Editor Ned", "Toss a paper at every yellow marker. Any order you want. Extra! Extra!", look)


# ------------------------------------------------------------------ Bookworm Bo (sort books)
func t_bo() -> void:
	var look := "kid1"
	if not G.flag("bo_met"):
		G.set_flag("bo_met")
		await say("Bookworm Bo", "Shhh! ...Oh, it's okay, you can talk. I'm Bo, the library helper. The returned books are a MESS.", look)
	var c: int = await ask("Bookworm Bo", "Help me shelve books? (1 hour, you'll get smarter!) %s" % _rank_line("library"), ["Let's sort!", "Not now"], look)
	if c != 0:
		return
	if G.clock >= 19 * 60:
		await say("Bookworm Bo", "The library's closing. Even books need sleep.", look)
		return
	var n: int = await G.main.play_mini("sort")
	var pay := G.job_pay("library", n * 4 + 4)
	_pay_shift("library", pay, 60.0)
	G.add_smarts(1 + int(n / 5))
	await say("Bookworm Bo", "You shelved %d books right! Here's %d coins. And you feel a little smarter. (Smarts +%d)" % [n, pay, 1 + int(n / 5)], look)


func _pay_shift(id: String, pay: int, minutes: float = 120.0) -> void:
	G.coins += pay
	G.clock += minutes
	G.bump("shift")
	G.add_job_xp(id)
	G.add_jolly(2)
	Sfx.play("coin")
	X.check_stickers()


# ================================================================== task arrival / timeout
func task_arrive(tp: Vector2i) -> bool:
	var k: String = G.task.get("kind", "")
	if not k in ["patrol", "garden", "dog", "icecream", "crystal", "paper", "harvest"]:
		return false
	if k == "icecream" and not W().driving:
		G.ui.toast("The customers want the ICE CREAM TRUCK! Come back in your kart.", Color("ff8f6a"))
		return true
	var tg: Array = G.task["targets"]
	if G.task.get("ordered", false):
		G.task["idx"] = int(G.task.get("idx", 0)) + 1
	else:
		tg.erase(tp)
	G.task["done"] = int(G.task.get("done", 0)) + 1
	var done: int = G.task["done"]
	var finished: bool = (G.task.get("ordered", false) and int(G.task["idx"]) >= tg.size()) or (not G.task.get("ordered", false) and tg.is_empty())
	Sfx.play("coin")
	match k:
		"patrol":
			G.ui.toast(["You pick up a candy wrapper. Litter-bug no more!", "You fix a wobbly trail sign.", "You help a lost bunny find its burrow.", "All clear here! The birds sing for you."].pick_random(), Color("8ef04a"))
		"garden":
			G.ui.toast("Splish splash! The flower perks right up. (%d watered)" % done, Color("8fd8ff"))
		"dog":
			G.ui.toast(["Biscuit sniffs EVERYTHING. Good boy!", "Biscuit rolls in the sand. Oops.", "Biscuit barks at a pigeon. The pigeon is not impressed."].pick_random(), Color("ffe066"))
		"icecream":
			G.ui.toast("Ding-a-ling! Kids line up for sprinkle cones! (%d stops)" % done, Color("ff9ad0"))
		"crystal":
			var w = W()
			w.setT(tp.x, tp.y, w.DIRT)
			Sfx.play("hit")
			G.ui.toast("CLINK! You chip off a big sugar crystal! (%d mined)" % done, Color("8fd8ff"))
		"paper":
			G.ui.toast("THWAP! Paper delivered. (%d/5)" % done, Color("fffaf0"))
		"harvest":
			G.ui.toast(["You pull up a giant candy-corn!", "A bundle of gumdrop beans!", "Sugar-snap peas, crunchy!"].pick_random() + " (%d/6)" % done, Color("ffe066"))
	if not finished:
		return true
	var bonus := int(float(G.task.get("time", 0.0)) / 5.0)
	var per: int = {"patrol": 16, "garden": 9, "dog": 16, "icecream": 20, "crystal": 30, "paper": 9, "harvest": 12}[k]
	var job: String = {"patrol": "ranger", "garden": "garden", "dog": "dog", "icecream": "icecream", "crystal": "miner", "paper": "paper", "harvest": "farm"}[k]
	var pay := G.job_pay(job, per * done + bonus)
	var early: bool = k == "paper" and bool(G.task.get("early", false))
	if early:
		pay = int(pay * 1.5)
	if k == "icecream":
		pay += 5 * int(G.car.get("speed", 1))
	G.coins += pay
	G.add_job_xp(job)
	G.bump("delivery" if k in ["paper", "icecream", "dog"] else "shift")
	G.add_jolly(3)
	G.task = {}
	X.check_stickers()
	var end_line: String = {"patrol": "Patrol complete! The woods are spotless.", "garden": "Every flower is watered and happy!",
		"dog": "Biscuit is happy and tired! Patty takes him home.", "icecream": "Route complete! Not a single cone melted.",
		"crystal": "Miner Mo is thrilled with your crystals!", "paper": "Every paper delivered!", "harvest": "Farmer Fudgeworth hoots: 'Best harvest all year!'"}[k]
	await narrate("%s You earned %d coins (including a %d coin speed bonus)%s." % [end_line, pay, bonus, " and an early-bird bonus" if early else ""])
	return true


func task_timeout(k: String, done: int) -> bool:
	if not k in ["patrol", "garden", "dog", "icecream", "crystal", "paper", "harvest"]:
		return false
	var per: int = {"patrol": 8, "garden": 5, "dog": 8, "icecream": 10, "crystal": 15, "paper": 5, "harvest": 6}[k]
	var pay := done * per
	G.coins += pay
	await narrate("Time's up! You finished %d stop%s. (+%d coins) Try again tomorrow!" % [done, "" if done == 1 else "s", pay])
	return true
