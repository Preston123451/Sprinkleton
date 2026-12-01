extends Node
## Life simulator (after beating the game) + new jobs, homes, school, Bubblegum Bay quests,
## and "Rumble Boss" mode. Autoloaded as "L".

# id: name, price, daily rent when you don't live there, interior spawn spot, tier (higher = nicer)
const HOMES := {
	"cottage": {"name": "Cozy Cottage", "price": 350, "rent": 15, "spot": Vector2i(3, 4), "tier": 1,
		"desc": "A snug little house by the river. Free bed (saves your game). Nobody can break in."},
	"bungalow": {"name": "Gumdrop Bungalow", "price": 700, "rent": 30, "spot": Vector2i(3, 4), "tier": 2,
		"desc": "A cute bungalow in Bubblegum Bay. Rent it out for 30 coins a day when you live somewhere nicer."},
	"townhouse": {"name": "Taffy Townhouse", "price": 1100, "rent": 50, "spot": Vector2i(3, 4), "tier": 3,
		"desc": "A stretchy townhouse in Bubblegum Bay. Rents for 50 coins a day."},
	"mansion": {"name": "Mint Mansion", "price": 1200, "rent": 60, "spot": Vector2i(4, 4), "tier": 4,
		"desc": "A fancy mansion across the river. While you live here, your kart is repaired and refueled every morning."},
	"loft": {"name": "Licorice Loft", "price": 1800, "rent": 80, "spot": Vector2i(3, 4), "tier": 5,
		"desc": "A cool loft with its own arcade machine. Rents for 80 coins a day."},
	"houseboat": {"name": "Lake Houseboat", "price": 2600, "rent": 110, "spot": Vector2i(4, 4), "tier": 5,
		"desc": "A cozy home floating on Lake Lollipop! Comes with a fish cooler so you can sell your catch at home."},
	"castle": {"name": "Cotton Candy Castle", "price": 4000, "rent": 180, "spot": Vector2i(4, 5), "tier": 6,
		"desc": "THE dream home. A whole castle! Kart care every morning, and it rents for 180 a day if you ever move out."},
	"gingerbread": {"name": "Gingerbread House", "price": 5000, "rent": 220, "spot": Vector2i(3, 4), "tier": 7,
		"desc": "A real gingerbread house in Gingerbread Village! Smells amazing. Do NOT eat the walls."},
	"snowglobe": {"name": "Snow Globe Cabin", "price": 9000, "rent": 320, "spot": Vector2i(3, 4), "tier": 8,
		"desc": "A cozy cabin high in Peppermint Peaks. It snows inside a little. Magic!"},
	"villa": {"name": "Coral Villa", "price": 40000, "rent": 900, "spot": Vector2i(3, 4), "tier": 9,
		"desc": "A beach villa on the Sugar Coast with its OWN POOL and an aquarium room. Ocean views!"},
	"estate": {"name": "Starlight Estate", "price": 150000, "rent": 3000, "spot": Vector2i(3, 4), "tier": 10,
		"desc": "The biggest house in Sprinkleton: 10 rooms, a pool, a theater, an observatory, a music room and a butler."},
}
const HOME_ORDER := ["cottage", "bungalow", "townhouse", "mansion", "loft", "houseboat", "castle", "gingerbread", "snowglobe", "villa", "estate"]
const SHOP_COST := [0, 1500, 800, 1600, 3000]
const SHOP_INCOME := [0, 60, 110, 180, 280]
const SPRINKLE_SPOTS := [Vector2i(18, 14), Vector2i(30, 76), Vector2i(57, 82)]
const LUNCHBOX_SPOT := Vector2i(46, 103)
const TEEN_DAY := 4
const ADULT_DAY := 9
const VILLAIN_DAY := 4


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


# ================================================================== homes
func owns(id: String) -> bool:
	return G.flag("own_" + id) or (Net.active and Net.is_home_guest(id))


func best_home() -> String:
	var best := ""
	var tier := 0
	for id in HOMES:
		if owns(id) and HOMES[id]["tier"] > tier:
			tier = HOMES[id]["tier"]
			best = id
	return best


func home_count() -> int:
	var n := 0
	for id in HOMES:
		if owns(id):
			n += 1
	return n


func home_spot(id: String) -> Vector2i:
	if Hm.spots.has(id):
		return Hm.spot(id)   # v1.2: the big houses
	return HOMES[id]["spot"] if HOMES.has(id) else Vector2i(3, 4)


func is_home(id: String) -> bool:
	return HOMES.has(id)


# ================================================================== life start / morning
func start_life() -> void:
	G.set_flag("life_mode")
	G.age = 0
	G.life_day = 0
	await G.ui.show_banner("A NEW LIFE!", "You're a real Sprinkleton citizen now.", Color("ff8fb0"), 3.0)
	await say("Mayor Mallow", "Sprinkleton's hero! Nobody's gonna make you leave now. You LIVE here! Welcome home!", "mayor")
	await say("Mayor Mallow", "I've signed you up for Sprinkleton School in Bubblegum Bay. Learn things! Grow up! Get a job! Buy a castle! Life is sweet!", "mayor")
	await narrate("LIFE MODE unlocked! You'll grow up every few days: Kid, then Teen, then Adult. Go to school, try new jobs, buy more houses, and live your best candy life.")
	await narrate("Psst... the bell at the Peppermint Plant is still there. Someday you might feel like ringing it yourself...")


func on_morning() -> void:
	var notes := []
	# rent + shop income
	var live := best_home()
	var rent := 0
	for id in HOMES:
		if G.flag("own_" + id) and id != live:   # only the real owner collects rent
			rent += int(HOMES[id]["rent"])
	if rent > 0:
		G.coins += rent
		notes.append("Your tenants paid %d coins of rent!" % rent)
	var cozy := D.morning_bonus()
	if cozy != "":
		notes.append(cozy)
	if G.shop_lv > 0:
		var inc: int = SHOP_INCOME[G.shop_lv]
		G.coins += inc
		notes.append("Your Corner Shop earned %d coins yesterday!" % inc)
	if live in ["castle", "mansion"] and G.car["owned"]:
		G.car["hp"] = G.car_max_hp()
		G.car["fuel"] = float(G.car_tank())
	G.set_flag("school_today", false)
	G.set_flag("mail_today", 0)
	if G.task.get("kind", "") == "prank":
		G.task = {}
	S.morning_notes.append_array(notes)
	if not G.life_mode():
		return
	G.life_day += 1
	if G.age == 0 and G.life_day >= TEEN_DAY:
		G.age = 1
		G.hp = G.max_hp()
		await G.ui.show_banner("YOU GREW UP!", "You're a TEEN now. New jobs unlocked: Taxi Driver, Chef.", Color("4aa8ff"), 3.0)
	elif G.age == 1 and G.life_day >= ADULT_DAY:
		G.age = 2
		await G.ui.show_banner("YOU'RE AN ADULT!", "Wow. You can buy a shop now. And pay taxes. (Kidding. No taxes.)", Color("ffe066"), 3.0)
	if G.life_day == VILLAIN_DAY and not G.flag("villain_hint"):
		G.set_flag("villain_hint")
		G.ui.toast("You feel a weird itch... Things are a little TOO quiet. (The bell at the Peppermint Plant...)", Color("ff8fb0"))
	if G.flag("villain") and G.chaos >= 6 and not G.flag("hero_done"):
		G.set_flag("hero_coming")
		G.ui.toast("Word on the street: someone's coming to stop the Rumble Boss TONIGHT...", Color("ff5fa2"))


# ================================================================== objective / HUD
func task_text() -> String:
	if G.task.is_empty():
		return ""
	var label: String = G.task.get("label", "Job")
	if G.task.has("time"):
		return "%s  (%ds left)" % [label, int(ceil(G.task["time"]))]
	return label


func life_objective() -> String:
	var bits := ["%s, Life Day %d" % [G.age_name(), G.life_day], "Smarts %d" % G.smarts]
	if G.flag("villain"):
		return "RUMBLE BOSS! Chaos %d. Prank the pink buildings at night (ring the bell to stop)" % G.chaos
	if G.age < 2 and not G.has_item("diploma"):
		bits.append("Try: School (Bubblegum Bay)")
	elif home_count() < 2:
		bits.append("Try: buy more houses")
	elif G.age == 2 and G.shop_lv == 0:
		bits.append("Try: buy the Corner Shop")
	elif E.total_biz_income() == 0:
		bits.append("Try: Gumdrop Bank (buy a business!)")
	elif not G.flag("millionaire"):
		bits.append("Million: %d%%" % int(E.cash_total() * 100.0 / E.MILLION))
	return "  -  ".join(PackedStringArray(bits))


# ================================================================== NPC hooks
func npc_has_news(id: String) -> bool:
	match id:
		"principal":
			return G.life_mode() and not G.flag("school_today") and G.age < 2 or (G.smarts >= 40 and G.age >= 1 and not G.has_item("diploma"))
		"foreman":
			return not G.flag("factory_fixed") and (not G.flag("need_gear") or G.has_item("gear"))
		"chef":
			return not G.flag("chef_quest") or (int(G.flags.get("sprinkles_found", 0)) >= 3 and not G.flag("chef_done"))
		"postmaster":
			return int(G.flags.get("mail_today", 0)) == 0
		"arcade_kid":
			return G.has_item("lunchbox")
		"classmate":
			return not G.flag("lunch_quest")
	return false


func talk(id: String) -> bool:
	match id:
		"principal": await t_principal()
		"classmate": await t_classmate()
		"postmaster": await t_postmaster()
		"foreman": await t_foreman()
		"dispatch": await t_dispatch()
		"chef": await t_chef()
		"shopkeep": await t_shop()
		"kid3": await say("Kid", ["School's out! Well, not yet. But SOON.", "Did you know the Candy Factory makes 10,000 gumdrops a day? I ate like 40 of them.", "My big sister drives a taxi. She says the fast karts get the best tips."].pick_random(), "kid3")
		"sailor": await t_sailor()
		_:
			return false
	return true


# ------------------------------------------------------------------ School
func t_principal() -> void:
	if G.smarts >= 40 and G.age >= 1 and not G.has_item("diploma"):
		await say("Principal Pop", "Well, well! Your grades are FANTASTIC. It's time... for GRADUATION!", "principal")
		Sfx.play("level")
		await narrate("The whole school cheers. Somebody throws a gumdrop hat in the air. You GRADUATED!")
		G.add_item("diploma")
		G.add_jolly(30)
		await say("Principal Pop", "With a diploma, the Gumdrop Grill and the Corner Shop will LOVE to hire you. Go get 'em!", "principal")
		return
	if not G.life_mode():
		await say("Principal Pop", "Welcome to Sprinkleton School! Oh, you're visiting? Classes are for Sprinkleton residents only. Maybe someday!", "principal")
		return
	if G.age >= 2 and G.has_item("diploma"):
		await say("Principal Pop", "Our star graduate! Come back and visit anytime. The cafeteria still serves your favorite: Mystery Fudge.", "principal")
		return
	if G.flag("school_today"):
		await say("Principal Pop", "You already went to class today! Go home and do your homework. Or play. Mostly play.", "principal")
		return
	if G.clock < 7 * 60 or G.clock > 15 * 60:
		await say("Principal Pop", "School runs from 7 AM to 3 PM. Come back then, sleepyhead!", "principal")
		return
	var c: int = await ask("Principal Pop", "Ready for class? Which subject today? (Smarts: %d, need 40 + Teen to graduate)" % G.smarts,
		["Candy Math", "Spelling Bee", "Gym Dodgeball", "Skip class"], "principal")
	if c == 3:
		await say("Principal Pop", "Skipping?! I'll pretend I didn't hear that.", "principal")
		return
	var m: String = ["math", "spell", "gym"][c]
	var score: int = await G.main.play_mini(m)
	var grade := G.grade_letter(score, 6)
	var gain := score + (2 if grade == "A" else 0)
	G.add_smarts(gain)
	G.bump("class")
	G.set_flag("school_today")
	G.clock += 180.0
	G.add_jolly(2)
	await say("Principal Pop", "Grade: %s! You gained %d Smarts. (Total Smarts: %d)" % [grade, gain, G.smarts], "principal")
	if G.smarts >= 40 and G.age >= 1 and not G.has_item("diploma"):
		await say("Principal Pop", "Oh my! Talk to me again, I think you're ready to GRADUATE!", "principal")
	elif G.smarts >= 40 and G.age == 0:
		await say("Principal Pop", "You're super smart already! Once you're a Teen, you can graduate.", "principal")


func t_classmate() -> void:
	if not G.flag("lunch_quest"):
		G.set_flag("lunch_quest")
		await say("Classmate", "Have you seen Tilt from the arcade? He left his lunchbox somewhere near the school this morning. He's gonna be SO hungry.", "kid3")
		return
	if G.flag("lunch_done"):
		await say("Classmate", "Tilt said you found his lunch! You're like a detective. A lunch detective.", "kid3")
	else:
		await say("Classmate", "Tilt's lunchbox has to be around the school somewhere. Look for something shiny!", "kid3")


# ------------------------------------------------------------------ Post office (mail route)
func t_postmaster() -> void:
	if not G.task.is_empty():
		await say("Postmaster Pat", "You're already on a job! Finish that one first.", "post")
		return
	await say("Postmaster Pat", "Postmaster Pat here! Need work? Deliver letters to 3 buildings before time runs out. Walk or drive, I don't care how!", "post")
	if G.clock > 19 * 60 or G.clock < G.DAY_START:
		await say("Postmaster Pat", "It's too late for deliveries. The Rumble's coming! Come back in the morning.", "post")
		return
	var rank := G.job_rank("mail")
	var c: int = await ask("Postmaster Pat", "Take a mail route? (Mail rank %d)" % rank, ["Let's go!", "Not now"], "post")
	if c != 0:
		return
	var ids := _random_buildings(3, ["plant", "diner", "post"])
	var targets := []
	for id in ids:
		targets.append(W().building_door(id) + Vector2i(0, 1))
	G.task = {"kind": "mail", "targets": targets, "idx": 0, "ordered": true, "time": 120.0, "label": "Deliver mail (yellow marker)",
		"names": ids}
	G.flags["mail_today"] = int(G.flags.get("mail_today", 0)) + 1
	await say("Postmaster Pat", "First stop: the %s. Follow the yellow marker, it's on your minimap too!" % _bname(ids[0]), "post")


func _bname(id: String) -> String:
	var b: Dictionary = W().bld_by_id.get(id, {})
	var n: String = b.get("name", id)
	if n == "":
		n = "little house"
	return n.capitalize()


func _random_buildings(n: int, exclude: Array, far_from: Vector2 = Vector2(-1, -1)) -> Array:
	var all := []
	for b in W().BUILDINGS:
		if not (b["id"] in exclude) and b["x"] < 96:
			all.append(b["id"])
	all.shuffle()
	if far_from.x >= 0:
		all.sort_custom(func(a, b): return Vector2(W().building_door(a)).distance_to(far_from) > Vector2(W().building_door(b)).distance_to(far_from))
		return all.slice(0, n)
	return all.slice(0, n)


# ------------------------------------------------------------------ Factory
func t_foreman() -> void:
	if not G.flag("factory_fixed"):
		if G.has_item("gear"):
			G.use_item("gear")
			G.set_flag("factory_fixed")
			Sfx.play("level")
			await say("Foreman Fudge", "THE BIG GEAR! *clunk* *whirr* The machines are running again! You're a lifesaver! (+60 coins)", "foreman")
			G.coins += 60
			G.add_jolly(10)
			await say("Foreman Fudge", "Now, wanna work a shift? Catch the candy coming off the line. NOT the Sour Lumps!", "foreman")
		else:
			G.set_flag("need_gear")
			await say("Foreman Fudge", "Ugh, the main machine broke! It needs a Big Gear. Gina at the Turbo Taffy Garage might have one.", "foreman")
			await say("Foreman Fudge", "Bring me that gear and I'll put you to work. Good pay, free samples!", "foreman")
			return
	while true:
		var c: int = await ask("Foreman Fudge", "Work a factory shift? (2 hours, Factory rank %d)" % G.job_rank("factory"), ["Work a shift", "Not now"], "foreman")
		if c != 0:
			return
		if G.clock >= 19 * 60:
			await say("Foreman Fudge", "Factory's closing for the night. Come back tomorrow!", "foreman")
			return
		var caught: int = await G.main.play_mini("catch")
		var pay := G.job_pay("factory", caught * 2 + 5)
		G.coins += pay
		G.clock += 120.0
		G.bump("shift")
		G.add_job_xp("factory")
		G.add_jolly(2)
		Sfx.play("coin")
		await say("Foreman Fudge", "You caught %d candies! Here's %d coins. And a free sample!" % [caught, pay], "foreman")
		G.add_item("gummy_worm")


# ------------------------------------------------------------------ Taxi
func t_dispatch() -> void:
	if not G.task.is_empty():
		await say("Dispatcher Dot", "Finish your current job first, hon!", "dispatch")
		return
	if G.age < 1:
		await say("Dispatcher Dot", "Taxi drivers gotta be Teens or older, sweetie. Come back when you're a bit taller!", "dispatch")
		return
	if not G.car["owned"]:
		await say("Dispatcher Dot", "You need your own kart to drive a taxi! Gina at the garage sells 'em.", "dispatch")
		return
	await say("Dispatcher Dot", "Dispatcher Dot! I'll send you a customer. Drive to them, pick 'em up IN your kart, and drop 'em off. Faster karts get bigger tips!", "dispatch")
	var c: int = await ask("Dispatcher Dot", "Take a fare? (Taxi rank %d)" % G.job_rank("taxi"), ["Send me a customer!", "Not now"], "dispatch")
	if c != 0:
		return
	var pick: String = _random_buildings(1, ["plant", "diner", "taxi"])[0]
	var pickup: Vector2i = W().building_door(pick) + Vector2i(0, 1)
	var drop: String = _random_buildings(1, ["plant", "diner", "taxi", pick], Vector2(pickup))[0]
	var dest: Vector2i = W().building_door(drop) + Vector2i(0, 1)
	G.task = {"kind": "taxi", "targets": [pickup, dest], "idx": 0, "ordered": true, "time": 150.0,
		"label": "Taxi: pick up customer at %s" % _bname(pick), "drop_name": _bname(drop), "dist": Vector2(pickup).distance_to(Vector2(dest))}
	await say("Dispatcher Dot", "Customer waiting at the %s! Hop in your kart and go!" % _bname(pick), "dispatch")


# ------------------------------------------------------------------ Grill (delivery, chef, golden sprinkles)
func t_chef() -> void:
	if not G.flag("chef_quest"):
		G.set_flag("chef_quest")
		await say("Chef Gumbo", "Bonjour! I am Chef Gumbo. My secret recipe needs GOLDEN SPRINKLES. Three of them are hidden around town!", "chef")
		await say("Chef Gumbo", "One in the park bushes... one on the beach... one on the bay boardwalk. Find them and I will make you RICH. Well, richer.", "chef")
	elif int(G.flags.get("sprinkles_found", 0)) >= 3 and not G.flag("chef_done"):
		G.set_flag("chef_done")
		Sfx.play("level")
		await say("Chef Gumbo", "MAGNIFIQUE! All three Golden Sprinkles! My Sprinkle Supreme is complete! Take 120 coins!", "chef")
		G.coins += 120
		G.add_jolly(12)
		await say("Chef Gumbo", "And from now on, my kitchen pays you 25% more. You are family now!", "chef")
	while true:
		var opts := ["Deliver food", "Cook in the kitchen", "Leave"]
		var c: int = await ask("Chef Gumbo", "What'll it be? (Delivery rank %d, Chef rank %d)" % [G.job_rank("delivery"), G.job_rank("chef")], opts, "chef")
		if c == 2 or c < 0:
			return
		if c == 0:
			if not G.task.is_empty():
				await say("Chef Gumbo", "You're already on a job!", "chef")
				return
			if G.clock > 19 * 60 or G.clock < G.DAY_START:
				await say("Chef Gumbo", "No deliveries at night! The Rumble eats the food. Literally.", "chef")
				return
			var homes := _random_buildings(2, ["plant", "diner", "grill", "school", "factory", "post", "taxi", "police", "hall", "library"])
			var tg := []
			for h in homes:
				tg.append(W().building_door(h) + Vector2i(0, 1))
			G.task = {"kind": "food", "targets": tg, "idx": 0, "ordered": true, "time": 90.0, "label": "Deliver hot food!", "names": homes}
			await say("Chef Gumbo", "Two hot Gummy Burgers! First to the %s. Vite, vite! Before it gets cold!" % _bname(homes[0]), "chef")
			return
		if G.age < 1 and not G.has_item("diploma"):
			await say("Chef Gumbo", "The kitchen is for Teens and up, mon petit. Too many hot stoves!", "chef")
			continue
		if G.clock >= 19 * 60:
			await say("Chef Gumbo", "Kitchen's closed for the night!", "chef")
			return
		var earned: int = await G.main.play_mini("chef")
		var mult := 1.25 if G.flag("chef_done") else 1.0
		if G.has_item("diploma"):
			mult += 0.15
		var pay := int(round(G.job_pay("chef", earned) * mult))
		G.coins += pay
		G.clock += 120.0
		G.bump("shift")
		G.add_job_xp("chef")
		G.add_jolly(3)
		Sfx.play("coin")
		await say("Chef Gumbo", "Ooh la la! Delicious work. Your pay: %d coins!" % pay, "chef")


# ------------------------------------------------------------------ Corner shop
func t_shop() -> void:
	if G.shop_lv == 0:
		await say("Mr. Shelf", "Welcome to the Corner Shop! Between you and me... I'm retiring. This shop is FOR SALE.", "shopkeep")
		if G.age < 2:
			await say("Mr. Shelf", "Only grown-ups can buy a business, though. Come back when you're an Adult!", "shopkeep")
			return
		var cost := G.price(SHOP_COST[1])
		var c: int = await ask("Mr. Shelf", "Buy the Corner Shop for %d coins? It earns money every single day!" % cost, ["Buy it!", "Not yet"], "shopkeep")
		if c != 0:
			return
		if G.coins < cost:
			Sfx.play("wrong")
			await say("Mr. Shelf", "Not enough coins yet. Keep saving!", "shopkeep")
			return
		G.coins -= cost
		G.shop_lv = 1
		Sfx.play("level")
		G.add_jolly(20)
		await say("Mr. Shelf", "It's all yours, boss! It'll make %d coins every morning. Upgrade it to earn more!" % SHOP_INCOME[1], "shopkeep")
		return
	while true:
		var opts := ["Work the register (2 hours)", "Upgrade shop", "Leave"]
		var right := ["", "MAX" if G.shop_lv >= 4 else "©%d" % SHOP_COST[G.shop_lv + 1], ""]
		var descs := ["Ring up customers yourself for extra coins.",
			"Shop Lv %d earns %d a day. Next level earns %d." % [G.shop_lv, SHOP_INCOME[G.shop_lv], SHOP_INCOME[mini(4, G.shop_lv + 1)]], ""]
		var i = await G.ui.menu("YOUR CORNER SHOP (Lv %d)   ©%s" % [G.shop_lv, G.fmt(G.coins)], opts, right, descs)
		if i < 0 or i == 2:
			return
		if i == 0:
			if G.clock >= 19 * 60:
				await narrate("Too late, the shop is closing for the Rumble.")
				continue
			var earned: int = await G.main.play_job()
			var pay := int(earned * G.PAY_BOOST * (1.0 + G.shop_lv * 0.25))
			G.coins += pay
			G.clock += 120.0
			G.add_jolly(2)
			await narrate("You worked the register and made %d coins!" % pay)
		else:
			if G.shop_lv >= 4:
				await narrate("Your shop is already the best shop in Sprinkleton!")
				continue
			var cost2: int = SHOP_COST[G.shop_lv + 1]
			if G.coins < cost2:
				Sfx.play("wrong")
				await narrate("You need %d coins for that upgrade." % cost2)
				continue
			G.coins -= cost2
			G.shop_lv += 1
			Sfx.play("level")
			await narrate(["", "", "New shelves! More candy, more customers.", "A big glowing sign! People can see it from SPACE.", "A second register and a soda fountain! Your shop is famous!"][G.shop_lv])


func t_sailor() -> void:
	var lines := [
		"Ahoy! Bubblegum Bay is the newest part of town. School, factory, grill... all built after the Rumble scared everyone south.",
		"They say Chef Gumbo hid golden sprinkles all over town. One's right on this boardwalk, I'd bet my boots on it.",
		"Arr. The channel water tastes like bubblegum. Don't ask me how I know.",
	]
	var opts := ["Chat", "Sell fish"]
	if not G.has_item("rod"):
		opts.append("Buy a fishing rod (60)")
	opts.append("Bye")
	var c: int = await ask("Captain Salt", "Ahoy, matey! What'll it be?", opts, "finn")
	match opts[c]:
		"Chat":
			await say("Captain Salt", lines.pick_random(), "finn")
		"Sell fish":
			await X.sell_fish("Captain Salt", "finn")
		"Buy a fishing rod (60)":
			if G.coins >= 60:
				G.coins -= 60
				G.add_item("rod")
				Sfx.play("coin")
				await say("Captain Salt", "A fine rod! Face any water and press Z. Watch the bobber, strike when it dips!", "finn")
			else:
				await say("Captain Salt", "60 coins, matey. Come back when your pockets jingle.", "finn")


# ================================================================== pickups (golden sprinkles, lunchbox)
func pickups_visible() -> Array:
	var out := []
	if G.flag("chef_quest") and not G.flag("chef_done"):
		for i in SPRINKLE_SPOTS.size():
			if not G.flag("sprinkle_%d" % i):
				out.append(SPRINKLE_SPOTS[i])
	if G.flag("lunch_quest") and not G.flag("lunch_taken"):
		out.append(LUNCHBOX_SPOT)
	return out


func pickup(tp: Vector2i) -> bool:
	for i in SPRINKLE_SPOTS.size():
		if tp == SPRINKLE_SPOTS[i] and G.flag("chef_quest") and not G.flag("sprinkle_%d" % i):
			G.set_flag("sprinkle_%d" % i)
			G.flags["sprinkles_found"] = int(G.flags.get("sprinkles_found", 0)) + 1
			Sfx.play("level")
			await narrate("You found GOLDEN SPRINKLES! (%d/3)  They sparkle like tiny suns." % G.flags["sprinkles_found"])
			return true
	if tp == LUNCHBOX_SPOT and G.flag("lunch_quest") and not G.flag("lunch_taken"):
		G.set_flag("lunch_taken")
		G.add_item("lunchbox")
		Sfx.play("coin")
		await narrate("You found a lunchbox with a name tag: 'TILT'. Tilt hangs out at the Sugarbyte Arcade.")
		return true
	return false


func lunchbox_return() -> bool:
	if not G.has_item("lunchbox"):
		return false
	G.use_item("lunchbox")
	G.set_flag("lunch_done")
	Sfx.play("friend")
	await say("Tilt", "MY LUNCH! Fudge sandwich, still squishy! You're the best. Here, take my arcade winnings. (+50 coins)", "kid2")
	G.coins += 50
	G.add_jolly(8)
	return true


# ================================================================== job routes
func task_arrive(tp: Vector2i) -> void:
	var k: String = G.task.get("kind", "")
	if await J.task_arrive(tp):
		return
	match k:
		"mail", "food":
			G.task["idx"] += 1
			var n: int = G.task["targets"].size()
			Sfx.play("coin")
			if G.task["idx"] >= n:
				var base := 14 if k == "mail" else 20
				var bonus := int(G.task["time"] / 6.0)
				var pay := G.job_pay("mail" if k == "mail" else "delivery", base * n + bonus)
				if k == "food" and G.flag("chef_done"):
					pay = int(pay * 1.25)
				G.coins += pay
				G.add_job_xp("mail" if k == "mail" else "delivery")
				G.bump("delivery")
				G.add_jolly(3)
				G.task = {}
				await narrate("All delivered! You earned %d coins (including a %d coin speed bonus)." % [pay, bonus])
			else:
				var nxt: String = G.task["names"][G.task["idx"]]
				G.ui.toast("Delivered! (%d/%d) Next: %s" % [G.task["idx"], n, _bname(nxt)], Color("ffe066"))
		"taxi":
			if G.task["idx"] == 0:
				if not W().driving:
					G.ui.toast("Customer: 'Uh, where's your TAXI?' (Come back in your kart!)", Color("ff8f6a"))
					W().pos += (W().pos - Vector2(tp.x * 16 + 8, tp.y * 16 + 8)).normalized() * 18.0
					return
				G.task["idx"] = 1
				G.task["label"] = "Taxi: drive customer to %s" % G.task["drop_name"]
				Sfx.play("door")
				G.ui.toast("Customer hops in! 'To the %s, please!'" % G.task["drop_name"], Color("ffe066"))
			else:
				if not W().driving:
					return
				var dist: float = G.task.get("dist", 30.0)
				var tip := int(G.task["time"] / 5.0)
				var pay2 := G.job_pay("taxi", 12 + int(dist * 0.9) + tip)
				G.coins += pay2
				G.add_job_xp("taxi")
				G.bump("delivery")
				G.add_jolly(3)
				G.task = {}
				Sfx.play("coin")
				await narrate("'Thanks, driver!' You earned %d coins (%d coin tip)." % [pay2, tip])
		"prank":
			var tg: Array = G.task["targets"]
			tg.erase(tp)
			G.chaos += 1
			var pay3 := 20 + G.chaos * 2
			G.coins += pay3
			Sfx.play("pop")
			var b: String = ""
			for id in W().door_at:
				if Vector2i(id) + Vector2i(0, 1) == tp:
					b = W().door_at[id]
			await narrate("You SPRINKLE-BOMB the %s! Glitter and gumdrops EVERYWHERE. (+%d coins, Chaos %d)" % [_bname(b) if b != "" else "building", pay3, G.chaos])
			if tg.is_empty():
				G.task = {}
				G.ui.toast("All of tonight's pranks done! The city is in TOTAL sprinkles.", Color("ff5fa2"))


func task_timeout() -> void:
	var k: String = G.task.get("kind", "")
	var done: int = int(G.task.get("done", G.task.get("idx", 0)))
	G.task = {}
	Sfx.play("wrong")
	if k == "mail" or k == "food":
		var pay := done * (8 if k == "mail" else 10)
		G.coins += pay
		await narrate("Time's up! You only finished %d stop%s. (+%d coins)" % [done, "" if done == 1 else "s", pay])
	elif await J.task_timeout(k, done):
		pass
	elif k == "taxi":
		await narrate("Time's up! Your customer got tired of waiting and took the bus. No pay this time.")


# ================================================================== Rumble boss mode
func bell() -> void:
	if G.flag("villain"):
		var c: int = await ask("", "The big bell. Ring it again to END your Candy Rumble?", ["Ring it (end the Rumble)", "Keep rumbling"])
		if c == 0:
			await end_villain("You ring the bell three times. BONG... BONG... BONG. The Rumble is over. The city lets out a big sigh of relief.")
		return
	if not G.life_mode():
		await narrate("The huge Peppermint Bell. Grumblecane used it to start the Candy Rumble. Better leave it alone... for now.")
		return
	if G.life_day < VILLAIN_DAY:
		await narrate("The huge Peppermint Bell. You stare at it. Nah. Not yet. You only just got settled in. (Come back in a few days.)")
		return
	await narrate("The huge Peppermint Bell. Life has been nice and calm... maybe TOO calm. Your hand itches.")
	var c2: int = await ask("", "Ring the bell and start a NEW Candy Rumble? YOU would be the boss.", ["RING IT!", "No way"])
	if c2 != 0:
		return
	await start_villain()


func start_villain() -> void:
	G.set_flag("villain")
	G.flags.erase("hero_done")
	G.flags.erase("hero_coming")
	G.chaos = 0
	Sfx.play("bell")
	await G.ui.show_banner("YOU RANG THE BELL!", "A NEW Candy Rumble begins. You're the BOSS!", Color("ff5fa2"), 3.0)
	if G.flags.get("ending", "") == "friend":
		await say("General Grumblecane", "WHOA! Kid! I mean, BOSS! Ha! I'll lend you my troops. But play nice, okay? Mostly nice.", "boss")
	await narrate("RUMBLE BOSS MODE: Every night your rumbler crew roams the streets (they're on YOUR side). Pink markers show buildings to prank for coins and Chaos.")
	await narrate("But watch out! CANDY COPS will hunt you at night. And if you cause enough chaos, someone might come to stop you...")
	await narrate("You can end it anytime by ringing this bell again.")


func villain_night() -> void:
	Sfx.play("bell")
	await G.ui.show_banner("BOSS NIGHT!", "Your crew is out. Prank the pink buildings! Dodge the Candy Cops!", Color("ff5fa2"), 2.6)
	if G.flag("hero_coming") and not G.flag("hero_done"):
		await hero_showdown()
		return
	if not G.task.is_empty() and G.task.get("kind", "") != "prank":
		G.ui.toast("Your job got cancelled. The Rumble's on!", Color("ff8f6a"))
	var ids := _random_buildings(4, ["plant", "diner", best_home()])
	var tg := []
	for id in ids:
		tg.append(W().building_door(id) + Vector2i(0, 1))
	G.task = {"kind": "prank", "targets": tg, "ordered": false, "label": "Prank the pink buildings! (Chaos %d)" % G.chaos}


func hero_showdown() -> void:
	await narrate("A figure in a towel-cape steps out of the shadows. It's... LIL GUS? All grown up!")
	if G.flag("gus_gave"):
		await say("Captain Gus", "You gave me your lollipop when I was little. You were my HERO. And now YOU'RE the Rumble Boss?!", "gus_teen")
	else:
		await say("Captain Gus", "Remember me? Lil Gus? Well now I'm CAPTAIN Gus. And I'm here to stop the Rumble Boss!", "gus_teen")
	var r: String = await G.main.fight("hero", true)
	if r == "lose":
		await say("Captain Gus", "Stay down, Boss! Sprinkleton's safe... for tonight.", "gus_teen")
		await S.lose_wake("Captain Gus bonked you with justice!")
		return
	G.set_flag("hero_done")
	G.flags.erase("hero_coming")
	if r == "friend":
		await say("Captain Gus", "A parade... together? Okay. OKAY! But I get to wear the cape!", "gus_teen")
		await end_villain("You and Captain Gus turn the Rumble into the BIGGEST Candy Parade Sprinkleton has ever seen. Everyone dances until sunrise!")
		G.add_jolly(90)
		G.set_flag("parade_with_gus")
	else:
		G.add_jolly(60)
		await say("Captain Gus", "Ugh... fine. You win, Rumble Boss. But I'll be back! Probably! After a nap!", "gus_teen")
		await narrate("You are the undisputed RUMBLE ROYALTY. Keep rumbling as long as you like. Ring the bell when you're done.")


func end_villain(text: String) -> void:
	G.set_flag("villain", false)
	G.flags.erase("hero_coming")
	if G.task.get("kind", "") == "prank":
		G.task = {}
	W().rumblers.clear()
	await narrate(text)
	await G.ui.show_banner("RUMBLE OVER", "Final Chaos: %d" % G.chaos, Color("ffe066"), 2.5)
