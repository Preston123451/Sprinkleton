extends Node
## v1.0: the big new south + east of the map. Autoload "Rg".
##   Gingerbread Village (x 3-95, y 178-243)   Frosting Fields farm (x 98-148, y 178-243)
##   Chocolate Desert (x 3-148, y 244-277)     Peppermint Peaks (east of the canyon, x 156-258)
## plus more gas stations all over the map.

const SOUTH := 178
const DESERT := 244
const PEAKS_X := 156
const OASIS := Vector2i(70, 262)
const ICE_POND := Vector2i(226, 150)
const BRIDGE_Y := 186

# gas pumps (tile positions) - interacted with like the city's pumps
const NEW_PUMPS := [Vector2i(88, 88), Vector2i(91, 88), Vector2i(108, 122), Vector2i(86, 192), Vector2i(90, 192),
	Vector2i(134, 254), Vector2i(168, 192)]

var treasure_cache: Array = []


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


# ================================================================== generation
func gen(w: Node, rng: RandomNumberGenerator) -> void:
	var H: int = w.OLD_H    # v1.2: the map is bigger now; these regions keep their v1.0 size
	var Wd: int = w.OLD_W
	# ---- tree belt between the lake and the south (with two road gaps)
	w.fill(3, SOUTH - 2, 146, 2, w.TREE)
	# ---- village + fields meadow
	for y in range(SOUTH, DESERT):
		for x in range(3, 149):
			w.setT(x, y, w.FLOWER if rng.randf() < 0.05 else w.GRASS)
	# ---- desert
	for y in range(DESERT, H - 2):
		for x in range(3, 149):
			var r := rng.randf()
			w.setT(x, y, w.CACTUS if r < 0.035 else (w.ROCK if r < 0.045 else w.DUNE))
	w.fill(0, H - 2, 150, 2, w.TREE)
	for y in range(OASIS.y - 8, OASIS.y + 9):
		for x in range(OASIS.x - 12, OASIS.x + 13):
			var d := Vector2((x - OASIS.x) / 9.0, (y - OASIS.y) / 5.5).length()
			if d < 1.0:
				w.setT(x, y, w.WATER)
			elif d < 1.35:
				w.setT(x, y, w.GRASS if rng.randf() < 0.7 else w.LOLLI_TREE)
	# ---- Peppermint Peaks: everything east of the canyon that isn't the plant yard
	for y in range(0, H):
		for x in range(PEAKS_X, Wd - 1):
			var in_yard: bool = x >= 170 and x < 200 and y >= 10 and y <= 51
			if in_yard or (y < 52 and x < 200):
				continue
			var r2 := rng.randf()
			var v: int = w.SNOW
			if r2 < 0.06:
				v = w.CANE_TREE
			elif r2 < 0.09:
				v = w.SNOWROCK
			w.setT(x, y, v)
	# mountains: rocky ridges (with passes)
	for ridge in [[160, 70, 40, 3], [180, 105, 60, 3], [215, 60, 3, 40], [170, 230, 70, 3], [240, 160, 3, 50]]:
		for y in range(ridge[1], ridge[1] + ridge[3]):
			for x in range(ridge[0], ridge[0] + ridge[2]):
				if (x + y) % 11 != 0:
					w.setT(x, y, w.SNOWROCK)
	# north-east mountains (scenery beyond the plant)
	for y in range(0, 52):
		for x in range(200, Wd - 1):
			w.setT(x, y, w.SNOWROCK if rng.randf() < 0.55 else w.SNOW)
	# frozen pond
	for y in range(ICE_POND.y - 9, ICE_POND.y + 10):
		for x in range(ICE_POND.x - 14, ICE_POND.x + 15):
			if Vector2((x - ICE_POND.x) / 12.0, (y - ICE_POND.y) / 7.5).length() < 1.0:
				w.setT(x, y, w.ICE)
	# ---- roads
	w.fill(4, 118, 2, BRIDGE_Y + 2 - 118, w.ROAD)           # west connector (lake -> village)
	w.fill(140, 118, 2, BRIDGE_Y + 2 - 118, w.ROAD)         # east connector
	w.fill(4, BRIDGE_Y, 246, 2, w.ROAD)                     # main street, all the way into the Peaks
	w.fill(150, BRIDGE_Y, 6, 2, w.BRIDGE)                   # the big canyon bridge
	w.fill(4, 212, 92, 2, w.ROAD)
	w.fill(4, 238, 92, 2, w.ROAD)
	for vx in [4, 30, 62, 94]:
		w.fill(vx, BRIDGE_Y, 2, 54, w.ROAD)
	w.fill(30, 238, 2, 14, w.ROAD)                           # down to the desert
	w.fill(4, 250, 146, 2, w.ROAD)                           # desert highway
	w.fill(206, 60, 2, BRIDGE_Y - 60, w.ROAD)                # up into the Peaks
	w.fill(206, 120, 30, 2, w.ROAD)
	# ---- farm fields (crop rows between little paths)
	for fld in [[100, 202, 20, 14], [124, 202, 20, 14], [100, 222, 20, 14], [124, 222, 20, 14]]:
		for y in range(fld[1], fld[1] + fld[3]):
			for x in range(fld[0], fld[0] + fld[2]):
				w.setT(x, y, w.CROP if y % 2 == 0 else w.PATH)
	w.fill(98, 200, 1, 38, w.FENCE)
	w.fill(146, 200, 1, 38, w.FENCE)
	# ---- gas station lots
	for lot in [[85, 86, 9, 5], [104, 120, 9, 5], [82, 190, 12, 6], [130, 252, 10, 5], [164, 190, 10, 6]]:
		w.fill(lot[0], lot[1], lot[2], lot[3], w.LOT)
	for p in NEW_PUMPS:
		w.setT(p.x, p.y, w.PUMP)
	# ---- story spots must stay walkable (Story2 footprints + frost crystals)
	for sp in Story2.FOOTPRINTS + Story2.CRYSTALS:
		var base: int = w.SNOW if sp.x >= PEAKS_X else (w.DUNE if sp.y >= DESERT else w.GRASS)
		if w.T(sp.x, sp.y) in w.SOLID or w.T(sp.x, sp.y) == w.CROP:
			if not (sp == Story2.CRYSTALS[1]):
				w.setT(sp.x, sp.y, base)
	# ---- village trees / flowers
	for i in 220:
		var x := rng.randi_range(4, 95)
		var y := rng.randi_range(SOUTH + 1, DESERT - 1)
		if w.T(x, y) == w.GRASS and not w._near_any(x, y, [w.ROAD, w.LOT, w.PATH, w.PUMP], 1) and not (Vector2i(x, y) in Story2.FOOTPRINTS):
			w.setT(x, y, w.LOLLI_TREE if rng.randf() < 0.5 else w.TREE)


# ================================================================== treasure in the Chocolate Desert
func treasure_spots() -> Array:
	# 5 sparkly spots in the desert, new ones every day
	var w = W()
	var rng := RandomNumberGenerator.new()
	rng.seed = G.day * 7717 + 31
	var out := []
	var dug: Dictionary = G.xdict("treasure_dug")
	var tries := 0
	while out.size() < 5 and tries < 400:
		tries += 1
		var tp := Vector2i(rng.randi_range(6, 146), rng.randi_range(DESERT + 1, w.OLD_H - 4))
		if w.T(tp.x, tp.y) == w.DUNE and not dug.has("%d_%d_%d" % [G.day, tp.x, tp.y]):
			out.append(tp)
	return out


func pickups_visible() -> Array:
	return treasure_spots() if G.area == "out" else []


func pickup(tp: Vector2i) -> bool:
	if not (tp in treasure_spots()):
		return false
	if not G.has_item("shovel"):
		await narrate("Something sparkles under the cocoa sand! You need a shovel to dig it up. (Dr. Dig or Desert Dusty sell them.)")
		return true
	G.xdict("treasure_dug")["%d_%d_%d" % [G.day, tp.x, tp.y]] = true
	Sfx.play("pop")
	var r := randf()
	if r < 0.45:
		var c := randi_range(40, 160)
		G.coins += c
		await narrate("You dig up an old chocolate coin chest! +%d coins!" % c)
	elif r < 0.7:
		G.add_item("candy_floss")
		await narrate("You dig up a perfectly preserved Candy Floss. It's ancient. It's delicious.")
	elif r < 0.9:
		G.add_item("gas_can")
		await narrate("You dig up a Gas Can. Somebody's kart must have run dry out here...")
	else:
		var c2 := randi_range(500, 1500)
		G.coins += c2
		Sfx.play("level")
		await narrate("JACKPOT! A golden fudge idol! Desert Dusty would pay %d coins for that... and she does!" % c2)
	G.bump("treasure")
	X.check_stickers()
	return true


# ================================================================== NPCs in the new areas
func talk(id: String) -> bool:
	match id:
		"greta": await t_greta()
		"dusty": await t_dusty()
		"lumi": await t_lumi()
		"fudgeworth": await t_farmer()
		"skier": await say("Skier Sky", ["Peppermint powder is the BEST powder. It's minty AND fresh!", "Don't lick the candy-cane trees. Trust me.", "The ice pond is great for skating. Or falling. Mostly falling."].pick_random(), "hiker")
		"camel": await say("Caramel Camel", ["*chews thoughtfully* ...Hmph.", "*spits a gumdrop* (It seems to like you.)"].pick_random(), "marsh")
		"villager": await say("Gingerbread Villager", ["Welcome to Gingerbread Village! Mind the frosting, it's still wet.", "The Candy Range is SO fun. I popped 40 targets once. Okay, 4.", "Candy Crazy is where I go when my gumdrops get me grumpy. SMASH!"].pick_random(), "kid1")
		_:
			return false
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"greta", "dusty", "lumi", "fudgeworth":
			return not G.flag(id + "_met")
	return false


func t_greta() -> void:
	if not G.flag("greta_met"):
		G.set_flag("greta_met")
		await say("Gingerbread Greta", "Welcome to Gingerbread Goods! Snacks, gas, tools. If it's sweet and useful, I sell it.", "lady")
	while true:
		var stock := ["gummy_worm", "choco_bar", "candy_floss", "gas_can", "shovel"]
		var opts := []
		var right := []
		for id in stock:
			opts.append(Data.ITEMS[id]["name"])
			right.append("©%d" % G.price(int(Data.ITEMS[id]["price"]) if Data.ITEMS[id]["price"] > 0 else 80))
		opts.append("Leave")
		right.append("")
		var i = await G.ui.menu("GINGERBREAD GOODS   (©%s)" % G.fmt(G.coins), opts, right)
		if i < 0 or i >= stock.size():
			break
		var id2: String = stock[i]
		var cost := G.price(int(Data.ITEMS[id2]["price"]) if Data.ITEMS[id2]["price"] > 0 else 80)
		if id2 == "shovel" and G.has_item("shovel"):
			G.ui.toast("You already have a shovel!", Color("ffe066"))
			continue
		if S.pay(cost):
			G.add_item(id2)
			G.ui.toast("Bought %s!" % Data.ITEMS[id2]["name"], Color("8ef04a"))
		else:
			G.ui.toast("Not enough coins!", Color("ff8f6a"))


func t_dusty() -> void:
	if not G.flag("dusty_met"):
		G.set_flag("dusty_met")
		await say("Desert Dusty", "Howdy, stranger! Welcome to the Chocolate Desert. Every day, new treasure sparkles out in the dunes. Grab a shovel and DIG!", "miner")
	var c: int = await ask("Desert Dusty", "What can I do ya for?", ["Buy a shovel (80)", "Cactus juice (heal, 20)", "Desert tips", "Bye"], "miner")
	match c:
		0:
			if G.has_item("shovel"):
				await say("Desert Dusty", "You've already got one! Now go dig!", "miner")
			elif S.pay(G.price(80)):
				G.add_item("shovel")
				await say("Desert Dusty", "One shovel! Look for sparkles in the cocoa sand.", "miner")
			else:
				await say("Desert Dusty", "80 coins, partner.", "miner")
		1:
			if S.pay(G.price(20)):
				G.hp = G.max_hp()
				Sfx.play("heal")
				await say("Desert Dusty", "Licorice cactus juice! Tastes like... licorice. And cactus. HP fully restored!", "miner")
		2:
			await say("Desert Dusty", ["The sparkles move every day. Five of 'em, somewhere out in the dunes.", "Rare finds are worth a LOT. Golden fudge idols! I'll buy 'em right off ya.", "The oasis has fish, they say. Sandy ones."].pick_random(), "miner")


func t_lumi() -> void:
	if await Story2.lumi():
		G.set_flag("lumi_met")
		return
	if not G.flag("lumi_met"):
		G.set_flag("lumi_met")
		await say("Lodge Keeper Lumi", "Brrr! Welcome to the Peppermint Peaks Ski Lodge! Warm up by the fire. Hot cocoa's on the house for new friends!", "lady")
		G.hp = G.max_hp()
	var c: int = await ask("Lodge Keeper Lumi", "Need anything, snowflake?", ["Hot cocoa (heal, 15)", "Rent a cabin bed (60, saves)", "Mountain tips", "Bye"], "lady")
	match c:
		0:
			if S.pay(G.price(15)):
				G.hp = G.max_hp()
				Sfx.play("heal")
				await say("Lodge Keeper Lumi", "Extra marshmallows! HP fully restored.", "lady")
		1:
			if G.clock < 18 * 60 and G.clock > G.DAY_START:
				await say("Lodge Keeper Lumi", "Check-in starts at 6 PM, sweetie.", "lady")
			elif S.pay(G.price(60)):
				await S.sleep_now("lodge")
		2:
			await say("Lodge Keeper Lumi", ["The frozen pond is perfect for skating. Just don't skate into a candy-cane tree.", "Folks say the mountains get warmer every year... Strange, isn't it?", "There's a gas station by the big bridge. Fill up before you head up the mountain!"].pick_random(), "lady")


# ---- farmer job: harvest ripe crops (marked) and bring them in
func t_farmer() -> void:
	var look := "gardener"
	if not G.flag("fudgeworth_met"):
		G.set_flag("fudgeworth_met")
		await say("Farmer Fudgeworth", "Well hey there! Frosting Fields grows the sweetest candy-corn, gumdrop beans and sugar-snap peas in the land.", look)
	if not G.task.is_empty():
		await say("Farmer Fudgeworth", "Finish your other job first, partner.", look)
		return
	var c: int = await ask("Farmer Fudgeworth", "Wanna help with the harvest? Pick 6 ripe crops. %s" % J._rank_line("farm"), ["Let's harvest!", "Not now"], look)
	if c != 0:
		return
	if G.is_night():
		await say("Farmer Fudgeworth", "Too dark to see the ripe ones. Come back in the morning!", look)
		return
	var w = W()
	var cands := []
	for y in range(202, 236):
		for x in range(100, 144):
			if w.T(x, y) == w.CROP:
				cands.append(Vector2i(x, y))
	cands.shuffle()
	G.task = {"kind": "harvest", "targets": cands.slice(0, 6), "ordered": false, "time": 150.0, "label": "Harvest 6 ripe crops", "done": 0}
	await say("Farmer Fudgeworth", "The ripe ones have yellow markers. Walk up to 'em and they're yours!", look)
