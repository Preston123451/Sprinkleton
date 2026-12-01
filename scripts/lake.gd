extends Node
## v0.9: Lake Lollipop (south of Bubblegum Bay), boats, the Marina, lake fishing, the houseboat,
## and the trip back to your hometown. Autoload "Lake".

const TOP := 118          # first row of the lake region
const CX := 70.0
const CY := 151.0
const RX := 58.0
const RY := 18.5
const PIER_X := 34        # marina pier
const HB_PIER_X := 96     # houseboat pier

const BOATS := {
	"rowboat": {"name": "Gumdrop Rowboat", "price": 300, "speed": 62.0, "luck": 1.0, "col": "ff9a2a",
		"desc": "Paddle paddle. Slow, but it floats!"},
	"canoe": {"name": "Licorice Canoe", "price": 900, "speed": 85.0, "luck": 1.1, "col": "d8283c",
		"desc": "Long, sleek and quiet. Fish don't hear you coming."},
	"speedboat": {"name": "Sugar Speedboat", "price": 3500, "speed": 150.0, "luck": 1.1, "col": "4aa8ff",
		"desc": "ZOOOOM! The fastest thing on the lake."},
	"pontoon": {"name": "Party Pontoon", "price": 8000, "speed": 92.0, "luck": 1.5, "col": "8ef04a",
		"desc": "A floating party! Big and steady, great for fishing."},
	"yacht": {"name": "Cotton Candy Yacht", "price": 30000, "speed": 125.0, "luck": 1.8, "col": "fff0fa",
		"desc": "Pure luxury on the water. Fancy fish LOVE it."},
	"sub": {"name": "Gummy Submarine", "price": 75000, "speed": 115.0, "luck": 3.0, "col": "ffd030",
		"desc": "Goes under the water where the RARE fish live!"},
}
const BOAT_ORDER := ["rowboat", "canoe", "speedboat", "pontoon", "yacht", "sub"]
# lake fish pool: index into X.FISH -> weight (lake fish are 8..11)
const LAKE_POOL := {0: 18, 1: 14, 2: 10, 8: 26, 9: 16, 10: 9, 11: 2}

var boating := false
var land_pos := Vector2.ZERO     # where we launched from (safe spot to save/return to)
var wake_t := 0.0


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func in_lake_region(tp: Vector2i) -> bool:
	return tp.y >= TOP


func boats_owned() -> Array:
	return G.xget("boats", [])


func boat_model() -> String:
	var m := str(G.xget("boat", ""))
	return m if BOATS.has(m) else (boats_owned()[0] if boats_owned().size() > 0 else "")


# ================================================================== map generation
func gen(w: Node, rng: RandomNumberGenerator) -> void:
	var H: int = w.H
	# meadow
	H = Rg.SOUTH - 2   # the lake region ends at the tree belt above Gingerbread Village
	for y in range(TOP, H):
		for x in range(3, 149):
			var r := rng.randf()
			var v: int = w.GRASS
			if r < 0.05:
				v = w.FLOWER
			w.setT(x, y, v)
	# the lake (with a sandy shore)
	for y in range(TOP, H):
		for x in range(3, 149):
			var d := Vector2((x - CX) / RX, (y - CY) / RY).length()
			if d < 1.0:
				w.setT(x, y, w.WATER)
			elif d < 1.07:
				w.setT(x, y, w.SAND)
	# islands
	for isl in [[48, 152, 4.5], [96, 147, 3.2], [72, 160, 2.6]]:
		for y in range(int(isl[1] - isl[2] - 2), int(isl[1] + isl[2] + 3)):
			for x in range(int(isl[0] - isl[2] * 1.6 - 2), int(isl[0] + isl[2] * 1.6 + 3)):
				var di := Vector2((x - isl[0]) / (isl[2] * 1.6), (y - isl[1]) / isl[2]).length()
				if di < 0.6:
					w.setT(x, y, w.LOLLI_TREE if rng.randf() < 0.4 else w.TREE)
				elif di < 1.0:
					w.setT(x, y, w.SAND)
	# lakeshore road (joins the bay roads and the woods)
	w.fill(12, TOP, 136, 2, w.ROAD)
	for rx in [12, 36, 60]:
		w.fill(rx, 104, 2, TOP - 104, w.ROAD)
	# marina pier + houseboat pier (bridges over the water)
	w.fill(PIER_X, 127, 1, 14, w.BRIDGE)
	w.fill(PIER_X - 3, 140, 7, 1, w.BRIDGE)
	w.fill(HB_PIER_X, 121, 1, 22, w.BRIDGE)
	w.fill(HB_PIER_X - 6, 142, 7, 1, w.BRIDGE)   # the houseboat's door opens onto this
	# fishing docks around the shore
	for dk in [[20, 147, 5, 1], [118, 150, 6, 1], [70, 167, 1, 5]]:
		w.fill(dk[0], dk[1], dk[2], dk[3], w.BRIDGE)
	# trees / benches / lamps on the shore
	for i in 260:
		var x := rng.randi_range(4, 147)
		var y := rng.randi_range(TOP + 3, H - 3)
		if w.T(x, y) == w.GRASS and not w._near_any(x, y, [w.ROAD, w.BRIDGE, w.SAND, w.PATH, w.BLDG, w.DOOR], 1):
			w.setT(x, y, w.TREE if rng.randf() < 0.7 else w.LOLLI_TREE)
	for b in [[30, 128], [46, 128], [108, 126]]:
		w.setT(b[0], b[1], w.BENCH)
	# (the tree belt below the lake is made by Rg.gen, with road gaps)


# ================================================================== boats
func boat_speed() -> float:
	return float(BOATS[boat_model()]["speed"]) if boat_model() != "" else 60.0


## Called when the player presses Z facing water.
func try_launch(ft: Vector2i) -> bool:
	if not in_lake_region(ft) or boat_model() == "":
		return false
	var c: int = await ask("", "Take out your %s?" % BOATS[boat_model()]["name"], ["Set sail!", "Fish from the shore", "Not now"])
	if c == 1:
		return false
	if c != 0:
		return true
	var w = W()
	land_pos = w.pos
	boating = true
	w.pos = Vector2(ft.x * 16 + 8, ft.y * 16 + 10)
	Sfx.play("pour")
	if not G.flag("boat_tip"):
		G.set_flag("boat_tip")
		G.ui.toast("Sailing! Z = boat menu (fish, sleep, sell). F next to land = hop off.", Color("7fd8ff"))
	return true


func hop_off() -> bool:
	var w = W()
	for off in [Vector2(0, 16), Vector2(0, -16), Vector2(16, 0), Vector2(-16, 0)]:
		var np: Vector2 = w.pos + off
		var tx := int(np.x / 16)
		var ty := int(np.y / 16)
		if not w.is_solid(tx, ty) and w.T(tx, ty) != w.WATER:
			boating = false
			w.pos = Vector2(tx * 16 + 8, ty * 16 + 10)
			Sfx.play("door")
			return true
	G.ui.toast("Sail next to the shore or a dock to hop off!", Color("ffe066"))
	return false


## Movement rule while boating: only water (and under bridges).
func boat_can_enter(tt: int) -> bool:
	var w = W()
	return tt == w.WATER or tt == w.FALLS


func boat_menu() -> void:
	var m: Dictionary = BOATS[boat_model()]
	var opts := ["Fish here", "Sleep in the cabin", "Sell fish (cooler)", "Stay aboard"]
	if boat_model() == "sub":
		opts.insert(3, "DIVE! (the Sugar Deep)")
	var c: int = await ask("", "Your %s. What now?" % m["name"], opts)
	if boat_model() == "sub" and c == 3:
		await Zn.dive_sub()
		return
	match c:
		0:
			await fish_lake()
		1:
			await boat_sleep()
		2:
			await X.sell_fish("Fish Cooler", "")


func fish_lake() -> void:
	if not G.has_item("rod"):
		if not boating:
			await narrate("You need a fishing rod! Captain Coral at the Marina sells them.")
			return
		G.add_item("rod")
		await narrate("You find a fishing rod tucked under the seat. Every boat comes with one!")
	var luck := float(BOATS[boat_model()]["luck"]) if boating and boat_model() != "" else 1.0
	var total := 0.0
	var weights := {}
	for k in LAKE_POOL:
		var wgt := float(LAKE_POOL[k])
		if int(X.FISH[k]["pay"]) >= 50:
			wgt *= luck
		weights[k] = wgt
		total += wgt
	var r := randf() * total
	var pick := 0
	for k in weights:
		r -= weights[k]
		if r <= 0.0:
			pick = int(k)
			break
	var got: int = await G.main.play_fish(pick, float(X.FISH[pick]["window"]))
	if got < 0:
		await narrate("It got away! A big lake fish splashes off with your bait.")
		return
	X.record_catch(got)


func boat_sleep() -> void:
	await G.ui.fade_to(1.0, 0.6)
	if Net.active and Net.n_players() > 1:
		var morning: bool = await Net.sleep_until_morning()
		if not morning:
			await G.ui.fade_to(0.0, 0.4)
			return
	G.hp = G.max_hp()
	G.clock = float(G.DAY_START)
	W().was_night = false
	await S.on_morning(true)
	S.save_now()
	await G.ui.fade_to(0.0, 0.6)
	G.ui.toast("You slept in your cabin, rocked by the waves. Game saved!", Color("8ef04a"))


# ================================================================== the Marina
func t_coral() -> void:
	var look := "sailor2"
	if not G.flag("coral_met"):
		G.set_flag("coral_met")
		await say("Captain Coral", "Ahoy and welcome to the LAKE LOLLIPOP MARINA! I sell boats. Every boat has a comfy bed AND a fish cooler, so you can sleep and sell your catch right on the water!", look)
	while true:
		var owned := boats_owned()
		var opts := []
		var right := []
		var descs := []
		for b in BOAT_ORDER:
			var bd: Dictionary = BOATS[b]
			opts.append(bd["name"])
			right.append("SAILING" if b == boat_model() and owned.size() > 0 else ("OWNED" if b in owned else "©%s" % G.fmt(G.price(int(bd["price"])))))
			descs.append("%s  Speed %d, fishing luck x%s." % [bd["desc"], int(bd["speed"]), str(bd["luck"])])
		opts.append_array(["Fishing rod", "Leave"])
		right.append_array(["OWNED" if G.has_item("rod") else "©60", ""])
		descs.append_array(["You need one to fish from the shore. (Boats come with their own.)", ""])
		var i = await G.ui.menu("CORAL'S BOATS   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i == BOAT_ORDER.size() + 1:
			break
		if i == BOAT_ORDER.size():
			if G.has_item("rod"):
				await say("Captain Coral", "You've already got a rod, sailor!", look)
			elif S.pay(60):
				G.add_item("rod")
				Sfx.play("coin")
				await say("Captain Coral", "One fishing rod! Face the water and press Z.", look)
			else:
				await say("Captain Coral", "60 coins for a rod, matey.", look)
			continue
		var b2: String = BOAT_ORDER[i]
		if b2 in owned:
			G.xset("boat", b2)
			Sfx.play("select")
			await say("Captain Coral", "Your %s is ready! Walk to any lake shore or dock, face the water and press Z." % BOATS[b2]["name"], look)
			continue
		var cost := G.price(int(BOATS[b2]["price"]))
		var c: int = await ask("Captain Coral", "The %s for %s coins?" % [BOATS[b2]["name"], G.fmt(cost)], ["Buy it!", "Not yet"], look)
		if c != 0:
			continue
		if not S.pay(cost):
			await say("Captain Coral", "That boat costs %s coins. Catch some fish and come back!" % G.fmt(cost), look)
			continue
		owned.append(b2)
		G.xset("boats", owned)
		G.xset("boat", b2)
		Sfx.play("level")
		G.add_jolly(8)
		await say("Captain Coral", "She's yours! The %s. Face the lake from any shore or dock and press Z to set sail!" % BOATS[b2]["name"], look)
		X.check_stickers()
	await say("Captain Coral", "Fair winds, sailor!", look)


func t_flo() -> void:
	await say("Fishmonger Flo", ["Fresh fish! I buy ANY fish. Lake fish, bay fish, I don't judge.", "The Golden Lollipop Carp? If you ever catch one, I'll faint. Then I'll pay you."].pick_random(), "lady")
	await X.sell_fish("Fishmonger Flo", "lady")


## Fisherman job. The lake never sleeps, so this job never closes.
func t_pike() -> void:
	var look := "finn"
	if not G.flag("pike_met"):
		G.set_flag("pike_met")
		await say("Old Man Pike", "Heh heh. Name's Pike. I've fished this lake for sixty years, day AND night. The fish never sleep, so neither does this job!", look)
		await say("Old Man Pike", "Bring me 3 fish, any time, and I'll pay you better than the market. The better the fish, the better the pay!", look)
	var have := []
	for i in X.FISH.size():
		for n in int(G.items.get("fish_%d" % i, 0)):
			have.append(i)
	if have.size() < 3:
		await say("Old Man Pike", "You've got %d fish. Bring me at least 3! (Fish from any shore, or from a boat. Lake fish pay the most.) %s" % [have.size(), "Fisherman rank: %d." % G.job_rank("fisher")], look)
		if not G.has_item("rod") and boats_owned().is_empty():
			G.add_item("rod")
			await say("Old Man Pike", "No rod? Take my old spare. Don't tell Coral.", look)
		return
	have.sort()
	have.reverse()
	var sold := have.slice(0, mini(have.size(), 6))
	var base := 0
	for i in sold:
		base += int(X.FISH[i]["pay"])
		G.use_item("fish_%d" % i)
	var pay := G.job_pay("fisher", int(base * 1.25))
	G.coins += pay
	G.add_job_xp("fisher")
	G.bump("shift")
	G.add_jolly(3)
	Sfx.play("coin")
	await say("Old Man Pike", "Heh! %d fine fish. Here's %d coins. Come back any time, even at midnight. Especially at midnight. That's when the catfish bite." % [sold.size(), pay], look)
	X.check_stickers()


# ================================================================== hometown
func bus_stop() -> void:
	if not G.flag("millionaire"):
		await narrate("BUS STOP. The schedule says: 'HOMETOWN EXPRESS: Tickets cost a MILLION coins.' Wow. That's... a lot. (Reach 1,000,000 coins to ride home!)")
		return
	var first := not G.flag("went_home")
	var c: int = await ask("", "The HOMETOWN EXPRESS is here! It goes all the way back to where you came from. Ride home?" if first else "The Hometown Express is here. Visit your family?", ["Ride home!", "Not now"])
	if c != 0:
		return
	if first and not G.flag("ticket_paid"):
		await narrate("The driver squints at you. 'You're a millionaire? Then this ride is FREE. Millionaires never pay for the bus. That's the rule.'")
		G.set_flag("ticket_paid")
	await G.ui.fade_to(1.0, 0.8)
	Sfx.play("engine")
	await narrate("The bus rumbles out of Sprinkleton... past the candy fields... past the Peppermint Plant... over the hills...")
	W().set_area("hometown", Vector2i(11, 9), "up")
	G.mode = "world"
	await G.ui.fade_to(0.0, 0.8)
	if first:
		G.set_flag("went_home")
		await homecoming()
	else:
		G.ui.toast("Home sweet home!", Color("ffe066"))


func homecoming() -> void:
	await say("Mom", "...Is that... SWEETIE?! YOU'RE HOME!!", "mom")
	await say("Dad", "We looked EVERYWHERE for you! You got on the wrong bus and just... vanished!", "dad")
	await say("Mom", "Where have you BEEN all this time? You've been gone %d days!" % G.day, "mom")
	await narrate("You tell them EVERYTHING. The candy city. The Candy Rumble. General Grumblecane. Your friends. Your houses. Your MILLION coins.")
	await say("Little Sib", "A city made of CANDY?! No fair! Take me next time!!", "sib")
	await say("Dad", "A millionaire, huh? ...Can you help us pay for the new roof?", "dad")
	await say("Mom", "We're so proud of you. Your room is just how you left it. And don't worry: the bus goes back to Sprinkleton every day, so you can visit your candy friends whenever you want.", "mom")
	Sfx.play("level")
	G.add_jolly(100)
	X.check_stickers()
	await narrate("You made it home! (+100 Jolly) Your old bed saves the game. Walk out the front door to catch the bus back to Sprinkleton any time.")


func t_family(id: String) -> void:
	match id:
		"mom":
			await say("Mom", ["Did you eat a vegetable in Sprinkleton? ...A candy carrot doesn't count, sweetie.", "Your friends from the candy city can visit anytime! Well, maybe not the giant candy cane. He wouldn't fit through the door.", "I'm so proud of you. Now go clean your room. Millionaires clean their rooms too."].pick_random(), "mom")
		"dad":
			await say("Dad", ["So THAT's where all the candy went. A whole city of it!", "I tried to drive to Sprinkleton once. Got lost. Ended up at a broccoli farm.", "You know, with a million coins you could buy... a LOT of gumballs."].pick_random(), "dad")
		"sib":
			await say("Little Sib", ["Bring me back a lollipop next time! A BIG one!", "Is it true the houses are made of gingerbread? Do you EAT them?", "When I grow up I'm gonna be a candy millionaire too!"].pick_random(), "sib")
		"album":
			await narrate("THE FAMILY PHOTO ALBUM. The newest page says: '%s: Days in Sprinkleton %d. Friends made %d. Rumblers bonked %d. Coins: a MILLION!'" % [G.player_name, G.day, G.befriends, G.bonks])


func leave_hometown() -> void:
	var c: int = await ask("", "Catch the bus back to Sprinkleton?", ["Back to Sprinkleton!", "Stay home a bit"])
	var w = W()
	if c != 0:
		w.pos.y -= 16
		return
	await G.ui.fade_to(1.0, 0.6)
	await narrate("Mom waves from the porch. 'Come back soon! Bring candy!' The bus rumbles back over the hills...")
	w.set_area("out", Vector2i(40, 34), "down")
	await G.ui.fade_to(0.0, 0.6)
	G.ui.toast("Welcome back to Sprinkleton!", Color("ffe066"))
