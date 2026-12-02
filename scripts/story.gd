extends Node
## All story scripts, dialogue, shops and quests. Autoloaded as "S".

const WALLET_TILE := Vector2i(18, 26)
const KITTEN_BUSH := Vector2i(31, 13)


# ================================================================== helpers
func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func pay(amount: int) -> bool:
	if G.coins < amount:
		Sfx.play("wrong")
		return false
	G.coins -= amount
	Sfx.play("coin")
	return true


func W() -> Node:
	return G.world


# ================================================================== visibility / markers
func npc_visible(id: String) -> bool:
	if not Story2.npc_visible(id) or not Story3.npc_visible(id):
		return false
	match id:
		"pip", "taffy", "choco", "fizz":
			return not (id in G.party)
		"boss":
			return not G.flag("boss_done") or G.flags.get("ending", "") == "friend"
		"cityguy":
			return true
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"gus":
			return not G.flag("gus_done")
		"mayor":
			return not G.flag("met_mayor") or (letter_ready() and not G.has_item("apology") and not G.flag("letter_given"))
		"barry":
			return G.nights >= 2 and not G.clues.get("bell", false)
		"gina":
			return (G.nights >= 3 and G.car["owned"] and not G.clues.get("tracks", false)) or not G.car["owned"]
		"pages":
			return G.nights >= 3 and not G.clues.get("poster", false)
		"officer":
			return G.clue_count() >= 4 and not G.has_item("gate_pass")
		"grandma":
			return int(G.flags.get("kitten", 0)) in [0, 2]
		"finn":
			return not G.flag("finn_done") and G.has_item("gummy_worm")
		"toffee":
			return G.has_item("wallet")
	return L.npc_has_news(id) or X.npc_has_news(id)


func letter_ready() -> bool:
	return G.clue_count() >= 3


func next_clue_hint() -> String:
	if not G.clues.get("bell", false):
		return "Ask Barry at the Fizzy Pop" if G.nights >= 2 else "Survive a couple of nights"
	if not G.clues.get("poster", false):
		return "Visit the Library" if G.nights >= 3 else "Survive another night"
	if not G.clues.get("tracks", false):
		if not G.car["owned"]:
			return "Buy a kart at the Garage"
		return "Talk to Gina at the Garage" if G.nights >= 3 else "Survive another night"
	if not G.clues.get("pete", false):
		return "Find Sour Patch Pete at night (!)" if G.nights >= 3 else "Survive another night"
	return ""


func objective() -> String:
	if not G.flag("intro_done"):
		return ""
	var tt: String = L.task_text()
	if tt != "":
		return tt
	if G.life_mode():
		return L.life_objective()
	if G.flag("boss_done"):
		return "Sprinkleton is saved! Explore all you want."
	if G.nights == 0 and G.house == "":
		return "Goal: find a safe bed before 9 PM (Gumdrop Inn)"
	if G.clue_count() < 4:
		var h := next_clue_hint()
		return "Clues %d/4: %s" % [G.clue_count(), h]
	if not G.has_item("gate_pass"):
		return "Bring your 4 clues to Officer Gummy (Police)"
	if not G.flag("gate_open"):
		return "Drive east to the Peppermint Plant"
	return "Enter the Peppermint Plant"


# ================================================================== pickups
func pickups_visible() -> Array:
	var out: Array = L.pickups_visible() if G.area == "out" else []
	out.append_array(X.pickups_visible())
	out.append_array(Rg.pickups_visible())
	out.append_array(Story2.pickups_visible())
	out.append_array(Zn.jungle_spots())
	if not G.flag("wallet_taken") and not G.is_night() and G.area == "out":
		out.append(WALLET_TILE)
	return out


func pickup_at(tp: Vector2i) -> bool:
	return tp in pickups_visible()


func pickup_tex(tp: Vector2i) -> String:
	var xt := X.pickup_tex(tp)
	if xt != "":
		return xt
	if tp == WALLET_TILE:
		return "wallet"
	if tp in Zn.jungle_spots():
		return "jungle_gem"
	if tp == L.LUNCHBOX_SPOT:
		return "lunchbox"
	return "golden"


func pickup(tp: Vector2i) -> void:
	if await Story2.pickup(tp):
		return
	if await Zn.take_jungle_gem(tp):
		return
	if await Rg.pickup(tp):
		return
	if await X.pickup(tp):
		return
	if await L.pickup(tp):
		return
	if tp == WALLET_TILE:
		G.set_flag("wallet_taken")
		Sfx.play("coin")
		var c: int = await ask("", "You found a fancy wallet with the initials 'T.T.' It's STUFFED with coins. What do you do?",
			["Find the owner", "Keep the coins"])
		if c == 0:
			G.add_item("wallet")
			await narrate("You tuck the wallet away to return it. Who in town has the initials T.T.?")
		else:
			G.coins += 60
			G.set_flag("wallet_kept")
			await narrate("You pocket 60 coins and toss the wallet in a bush. ...You feel a little bit sticky inside. (+60 coins)")


# ================================================================== intro
func intro() -> void:
	G.ui.fade = 1.0
	await narrate("The bus hissed to a stop. You'd fallen asleep... and missed your stop. By a LOT.")
	await say("Bus Driver", "Last stop! SPRINKLETON! Everybody off! Next bus out is in... uh... a while. Bye!")
	await narrate("The bus zooms away. You step onto the sidewalk.")
	W().set_area("out", Vector2i(42, 32), "down")
	W().driving = false
	G.mode = "world"
	W().was_night = G.is_night()
	W().update_music()
	await G.ui.fade_to(0.0, 0.8)
	await narrate("Gumdrop streetlights. Lollipop trees. A river that smells like lemonade. This whole city is made of CANDY.")
	await say("Lil Gus", "Hey! Hey you! You're new, right? I can tell. You have that 'I'm lost' face.", "gus")
	await gus_choice()
	G.set_flag("intro_done")
	G.ui.toast("Arrows/WASD: move   Z: talk/OK   X: back/run   C: menu", Color("7fd8ff"))


func gus_choice() -> void:
	await say("Lil Gus", "*sniff* Last night during the Candy Rumble, a Gummy Grumbler took ALL my candy. Every piece.", "gus")
	var c: int = await ask("Lil Gus", "Um... that's a really nice lollipop you've got. Could I... maybe have it?", ["Give it to him", "Sorry, I need it"], "gus")
	G.set_flag("gus_done")
	if c == 0:
		G.set_flag("gus_gave")
		if G.weapon == "lollipop":
			G.weapon = "fists"
		if not ("Lil Gus" in G.helpers):
			G.helpers.append("Lil Gus")
		Sfx.play("friend")
		await say("Lil Gus", "REALLY?! You're the BEST! I'll tell my mom about you. She runs the Bonk Boutique!", "gus")
		G.add_jolly(6)
		await narrate("You gave away your only weapon. Now you'll be fighting with... Pillow Punches. (Lil Gus is your friend now!)")
	else:
		G.set_flag("gus_kept")
		await say("Lil Gus", "Oh. Okay. That's fair. It IS a really good lollipop.", "gus")
	await say("Lil Gus", "Anyway! You should go see Mayor Mallow at City Hall, up north. And find somewhere to sleep before 9 PM!", "gus")
	await say("Lil Gus", "When the bell rings at night, the CANDY RUMBLE starts. Everybody gets candy-crazy and starts bonking each other! You do NOT want to be outside.", "gus")


# ================================================================== talk
func talk(id: String) -> void:
	match id:
		"gus": await t_gus()
		"grandma": await t_grandma()
		"finn": await t_finn()
		"jogger": await t_jogger()
		"bit": await t_bit()
		"kid1": await t_kid()
		"lady": await t_lady()
		"dude": await t_dude()
		"cityguy": await t_deputy()
		"mayor": await t_mayor()
		"pages": await t_pages()
		"betty": await t_betty()
		"officer": await t_officer()
		"barry": await t_barry()
		"pip", "taffy", "choco", "fizz": await t_friend(id)
		"nana": await t_nana()
		"toffee": await t_toffee()
		"chip": await t_chip()
		"gina": await t_gina()
		"arcade_kid": await t_arcade_kid()
		"mae": await t_mae()
		"boss": await boss_encounter()
		_:
			var handled: bool = await L.talk(id)
			if not handled:
				handled = await X.talk(id)
			if not handled:
				await narrate("...")


func t_gus() -> void:
	if not G.flag("gus_done"):
		await gus_choice()
		return
	if G.flag("gus_gave"):
		var lines := ["I'm saving your lollipop for a special occasion. Like Tuesday.",
			"My mom says you're the nicest kid in Sprinkleton!",
			"When I grow up I want to be lost, like you."]
		await say("Lil Gus", lines.pick_random(), "gus")
	elif G.nervous():
		await say("Lil Gus", "Um. I heard you've been bonking a LOT of people. Please don't bonk me.", "gus")
	else:
		await say("Lil Gus", "I'm gonna get new candy someday. Someday...", "gus")


func t_grandma() -> void:
	var k := int(G.flags.get("kitten", 0))
	match k:
		0:
			await say("Grandma Fudge", "Oh, dearie! Have you seen my kitty, Sprinkles? She ran off toward the park and I can't find her!", "grandma")
			await say("Grandma Fudge", "She loves hiding in bushes. The north side of the park, I think. My old knees can't take me there...", "grandma")
			G.flags["kitten"] = 1
		1:
			await say("Grandma Fudge", "Any luck finding Sprinkles? She likes the bushes in the north part of the park.", "grandma")
		2:
			Sfx.play("friend")
			await say("Grandma Fudge", "SPRINKLES! You found her! Oh, thank you, thank you!", "grandma")
			await say("Grandma Fudge", "Here, take this. And a Candy Floss. I made it myself... out of actual clouds. (+40 coins, +Candy Floss)", "grandma")
			G.coins += 40
			G.add_item("candy_floss")
			G.flags["kitten"] = 3
			G.add_jolly(10)
		_:
			if X.pet_name() == "":
				await X.offer_pet()
				if X.pet_name() != "":
					return
			await say("Grandma Fudge", "Sprinkles is napping in a fudge pan. Thank you again, sweetie.", "grandma")


func t_finn() -> void:
	if G.flag("finn_done"):
		if not G.has_item("rod"):
			await say("Fisherman Finn", "Hey, you helped me out before. Here, take my old fishing rod! Face any water and press Z. The rare ones bite FAST.", "finn")
			G.add_item("rod")
			Sfx.play("level")
			await narrate("You got a FISHING ROD!")
			return
		var c: int = await ask("Fisherman Finn", "Caught anything good? I'll buy your fish.", ["Sell my fish", "Fishing tips", "Bye"], "finn")
		if c == 0:
			await X.sell_fish("Fisherman Finn", "finn")
		elif c == 1:
			await say("Fisherman Finn", ["Wait for the bobber to DIP, then press Z. Not before!", "The Peppermint Whale is out there somewhere. I've seen it once. ONCE.", "Golden Gummy Sharks bite quick. Real quick. Be ready."].pick_random(), "finn")
		return
	await say("Fisherman Finn", "Fish here only bite Gummy Worms. Real picky. I'm all out.", "finn")
	if G.has_item("gummy_worm"):
		var c: int = await ask("Fisherman Finn", "Hey... is that a Gummy Worm in your pocket?", ["Give it", "Nope"], "finn")
		if c == 0:
			G.use_item("gummy_worm")
			Sfx.play("coin")
			await narrate("Finn casts out... and reels in a giant Swedish Fish! It flops around happily.")
			await say("Fisherman Finn", "WHOA! Look at that beauty! Here, take this for your trouble. (+70 coins)", "finn")
			G.coins += 70
			G.set_flag("finn_done")
			G.add_jolly(8)
	else:
		await say("Fisherman Finn", "Chip sells 'em at the Snack Shack, if you're feeling generous.", "finn")


func t_jogger() -> void:
	var lines := [
		"Hup hup! Jogging keeps me fast! Hold X to run, kid. Running is good at night.",
		"The rumblers are slow at first, but every night they get a little faster.",
		"A kart can outrun ANYTHING. Well, a fast kart. With armor. And gas. Lots of gas.",
	]
	await say("Jogger Jo", lines.pick_random(), "jogger")


func t_bit() -> void:
	var lines := [
		"I heard the highway east goes on FOREVER. You'd need a big gas tank to make it.",
		"There's a canyon out past the Mint Stop Diner. Only a Speed Lv 3 kart can jump it. Probably.",
		"The arcade has a game called SUGAR SMASH. I'm the high score. Obviously.",
	]
	await say("Bit", lines.pick_random(), "bit")


func t_kid() -> void:
	var lines := ["Wanna play tag? You're it! ...You're not chasing me. Okay.",
		"My mom says the Rumble didn't used to happen. It started like ten years ago.",
		"I befriended a Gummy Grumbler once! It gave me a hug. It was sticky."]
	await say("Kid", lines.pick_random(), "kid1")


func t_lady() -> void:
	if G.nervous():
		await say("Lady", "Oh! It's YOU. The bonk kid. I'll just... be over here.", "lady")
		return
	var lines := ["Welcome to Sprinkleton! Population: sweet.",
		"The Fizzy Pop is hiring. Barry pays in coins AND free refills.",
		"Have you tried CHATTING with rumblers instead of bonking them? They're usually just cranky."]
	await say("Lady", lines.pick_random(), "lady")


func t_dude() -> void:
	var lines := ["Gina at the Turbo Taffy Garage can make your kart go ZOOM.",
		"Armor on your kart is no joke. Rumblers love throwing candy at cars.",
		"If you run out of gas, you can buy a Gas Can at the Snack Shack. Or call a tow. Embarrassing, but it works."]
	await say("Dude", lines.pick_random(), "dude")


func t_deputy() -> void:
	await say("Deputy Gumbo", "This is the edge of town. That highway goes east, way out into the Sugar Flats.", "officer")
	if not G.car["owned"]:
		await say("Deputy Gumbo", "You can't walk that far, kid. You'd need a kart. And a big gas tank.", "officer")
	else:
		await say("Deputy Gumbo", "Mint Stop Diner's about halfway. They've got a gas pump. Make sure your tank can make it!", "officer")


# ------------------------------------------------------------------ City Hall
func t_mayor() -> void:
	if await Story2.mayor():
		G.set_flag("met_mayor")
		return
	if not G.flag("met_mayor"):
		G.set_flag("met_mayor")
		await say("Mayor Mallow", "Ah! A visitor! Welcome, welcome to SPRINKLETON, the sweetest city in the world!", "mayor")
		await say("Mayor Mallow", "Lost, you say? Hmm. The next bus out is in... let me check... 'eventually.' Oh dear.", "mayor")
		await say("Mayor Mallow", "Well, you'll need a place to stay. The Gumdrop Inn is cheap. Or Mr. Toffee at Doughnut Homes sells houses!", "mayor")
		await say("Mayor Mallow", "Just be inside by 9 PM. Every night the bell rings and the CANDY RUMBLE begins. Candy folk go wild and bonk everyone!", "mayor")
		await say("Mayor Mallow", "Nobody knows who started it. Ten years now. If anyone ever figured it out... why, they'd be a HERO.", "mayor")
		await say("Mayor Mallow", "Here, a little welcome gift. (+20 coins)", "mayor")
		G.coins += 20
		Sfx.play("coin")
		return
	if G.flag("boss_done"):
		await say("Mayor Mallow", "Our hero! You'll always have a home in Sprinkleton.", "mayor")
		return
	if letter_ready() and not G.flag("letter_given"):
		if G.nervous():
			await say("Mayor Mallow", "I've heard you've been bonking a LOT of candy folk. I... I was going to give you something important, but I'm too nervous.", "mayor")
			await say("Mayor Mallow", "Maybe make some friends instead of bonking everybody? Then come back.", "mayor")
			return
		await say("Mayor Mallow", "Peppermint Plant... a striped General... You've found out a lot. I have to confess something.", "mayor")
		await say("Mayor Mallow", "Ten years ago, I cancelled Peppermint Day to save money. General Grumblecane was the star of it. We just... forgot him.", "mayor")
		await say("Mayor Mallow", "If you see him... please give him this. I wrote it a long time ago. I was too scared to send it.", "mayor")
		G.add_item("apology")
		G.set_flag("letter_given")
		Sfx.play("friend")
		await narrate("You got the MAYOR'S LETTER!")
		return
	await say("Mayor Mallow", "Any luck with the Rumble? Talk to folks around town. Somebody must know SOMETHING.", "mayor")


func t_pages() -> void:
	if G.nights >= 3 and not G.clues.get("poster", false):
		await say("Ms. Pages", "Shhh! This is a library. Oh, you're asking about the Rumble? Hmm. Let me check the archives...", "pages")
		await narrate("Ms. Pages pulls out a dusty box and finds a faded poster.")
		await say("Ms. Pages", "'PEPPERMINT DAY! Starring GENERAL GRUMBLECANE!' This was the city's biggest festival. Ten years ago.", "pages")
		await say("Ms. Pages", "Then it was cancelled... and the very next year, the Candy Rumble began. Funny coincidence, hm? Take it.", "pages")
		G.clues["poster"] = true
		G.add_item("old_poster")
		Sfx.play("level")
		await narrate("CLUE FOUND: The Old Poster! (%d/4 clues)" % G.clue_count())
		return
	var books := ["'Gummy Bears: Friend or Foe?'", "'101 Uses for Licorice'", "'The Big Book of Sprinkles, Vol. 7'", "'How to Talk to Angry Candy'"]
	await say("Ms. Pages", "Shhh. Today's recommended book: %s" % books.pick_random(), "pages")
	if G.nights < 3:
		await say("Ms. Pages", "Asking about the Rumble? The old records are a mess. Come back in a day or two, I'll dig around.", "pages")


# ------------------------------------------------------------------ Bonk Boutique
func t_betty() -> void:
	if G.flag("gus_gave") and not G.flag("betty_gift"):
		G.set_flag("betty_gift")
		await say("Bonbon Betty", "YOU'RE the kid who gave my Gus your lollipop?! Oh, honey. Come here.", "betty")
		await say("Bonbon Betty", "Take this Licorice Whip. On the house. Nobody bonks my favorite customer with bare hands!", "betty")
		G.weapon = "licorice"
		Sfx.play("level")
		await narrate("You got the LICORICE WHIP! (ATK 4)")
	if G.nervous():
		await say("Bonbon Betty", "Oh... you. Prices are a bit higher for, um, frequent bonkers. Store policy. Since today.", "betty")
	else:
		await say("Bonbon Betty", "Welcome to the BONK BOUTIQUE! Finest candy weapons and armor in town!", "betty")
	while true:
		var opts := []
		var right := []
		var descs := []
		var ids := []
		for w in Data.WEAPON_ORDER:
			var d: Dictionary = Data.WEAPONS[w]
			opts.append(d["name"])
			ids.append(["w", w])
			right.append("OWNED" if G.weapon == w else "©%d" % G.price(d["price"]))
			descs.append(d["desc"])
		for a in Data.ARMOR_ORDER:
			var d2: Dictionary = Data.ARMORS[a]
			opts.append(d2["name"])
			ids.append(["a", a])
			right.append("OWNED" if G.armor == a else "©%d" % G.price(d2["price"]))
			descs.append(d2["desc"])
		for h in Data.HAT_ORDER:
			var d3: Dictionary = Data.HATS[h]
			opts.append("Hat: " + d3["name"])
			ids.append(["h", h])
			right.append("OWNED" if G.xdict("hats").has(h) else "©%d" % G.price(d3["price"]))
			descs.append(d3["desc"] + " (Cosmetic! Change hats anytime in Menu > Wardrobe.)")
		var i = await G.ui.menu("BONK BOUTIQUE   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0:
			break
		var kind: String = ids[i][0]
		var id: String = ids[i][1]
		if kind == "h":
			if G.xdict("hats").has(id):
				G.xset("hat", id)
				await say("Bonbon Betty", "Looking sharp! Wearing your %s." % Data.HATS[id]["name"], "betty")
				continue
			var hc := G.price(Data.HATS[id]["price"])
			if not pay(hc):
				await say("Bonbon Betty", "Not enough coins for that hat, hon!", "betty")
				continue
			G.xdict("hats")[id] = true
			G.xset("hat", id)
			await say("Bonbon Betty", "Oh, that %s is SO you! Wear it with pride!" % Data.HATS[id]["name"], "betty")
			continue
		var cost := G.price(Data.WEAPONS[id]["price"] if kind == "w" else Data.ARMORS[id]["price"])
		if (kind == "w" and G.weapon == id) or (kind == "a" and G.armor == id):
			await say("Bonbon Betty", "You're already using that one, sweetie!", "betty")
			continue
		if not pay(cost):
			await say("Bonbon Betty", "Not enough coins, hon. Try working a shift at the Fizzy Pop!", "betty")
			continue
		if kind == "w":
			G.weapon = id
		else:
			G.armor = id
		await say("Bonbon Betty", "Ooh, great choice! Equipped and ready to bonk!", "betty")
	await say("Bonbon Betty", "Bonk safely!", "betty")


# ------------------------------------------------------------------ Police
func t_officer() -> void:
	if G.has_item("gate_pass") or G.flag("boss_done"):
		await say("Officer Gummy", "Go get 'em, kid. The whole force is rooting for you. All two of us.", "officer")
		return
	var n := G.clue_count()
	if n >= 4:
		await say("Officer Gummy", "Let me see what you've got... The bell from the east. Peppermint tire tracks. An old poster. And Pete's confession!", "officer")
		await say("Officer Gummy", "General Grumblecane, at the old Peppermint Plant! It all makes sense now!", "officer")
		await say("Officer Gummy", "The plant gate is locked tight. Here's the official pass. Drive east, past the Mint Stop Diner, over the canyon.", "officer")
		await say("Officer Gummy", "And kid? The plant yard has peppermint cannons. You'll want a TOUGH kart. Armor Lv 3, at least.", "officer")
		G.add_item("gate_pass")
		Sfx.play("level")
		await narrate("You got the PLANT GATE PASS!")
		return
	await say("Officer Gummy", "The Candy Rumble? We've been trying to crack that case for ten years. TEN YEARS.", "officer")
	await say("Officer Gummy", "Bring me real evidence of who's behind it, and I'll help you. You've got %d of 4 clues." % n, "officer")
	if n > 0:
		await say("Officer Gummy", "Keep asking around. Check the Fizzy Pop, the Library, the Garage... and keep your eyes open at night.", "officer")


# ------------------------------------------------------------------ Fizzy Pop
func t_barry() -> void:
	if G.nights >= 2 and not G.clues.get("bell", false):
		await say("Barry Bubbles", "Hey kid, c'mere. You've survived a couple nights now. That's more than most tourists. Let me tell you something.", "barry")
		await say("Barry Bubbles", "Every night at 9, that BONG rings out... It doesn't come from town. It comes from way out EAST.", "barry")
		await say("Barry Bubbles", "Only thing out there is the old Peppermint Plant. Shut down ten years ago. Spooky, right?", "barry")
		G.clues["bell"] = true
		Sfx.play("level")
		await narrate("CLUE FOUND: The Bell from the East! (%d/4 clues)" % G.clue_count())
	elif not G.flag("barry_met"):
		G.set_flag("barry_met")
		await say("Barry Bubbles", "Welcome to the FIZZY POP! Best soda in Sprinkleton. We don't do anything stronger than extra fizz.", "barry")
		await say("Barry Bubbles", "Need coins? I'm always hiring. And the folks at the tables are looking for teammates, if you're tough enough.", "barry")
	while true:
		var c = await G.ui.menu("FIZZY POP", ["Work a shift (2 hours)", "Buy sodas", "Hear rumors", "Leave"])
		if c == 0:
			if G.shifts_today >= 3:
				await say("Barry Bubbles", "Whoa, you've worked 3 shifts today! Go rest. Come back tomorrow.", "barry")
				continue
			if G.clock >= 19 * 60:
				await say("Barry Bubbles", "Too late for a shift, kid. We close at 9. Rumble's coming!", "barry")
				continue
			await say("Barry Bubbles", "Alright! Customers want sodas. Press the ARROW for each flavor in their order. Be quick, they're thirsty!", "barry")
			var earned: int = G.job_pay("soda", await G.main.play_job())
			G.coins += earned
			G.shifts_today += 1
			G.add_job_xp("soda")
			G.bump("shift")
			G.clock += 120.0
			G.add_jolly(3)
			await say("Barry Bubbles", "Nice shift! Here's your pay: %d coins. (+3 Jolly)" % earned, "barry")
		elif c == 1:
			await soda_shop()
		elif c == 2:
			await barry_rumor()
		else:
			break
	await say("Barry Bubbles", "Stay fizzy!", "barry")


func soda_shop() -> void:
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in Data.SODA_MENU:
			var it: Dictionary = Data.ITEMS[id]
			opts.append(it["name"])
			right.append("©%d" % G.price(it["price"]))
			descs.append(it["desc"] + "  (You have %d)" % int(G.items.get(id, 0)))
		var i = await G.ui.menu("SODAS   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0:
			return
		var id2: String = Data.SODA_MENU[i]
		if pay(G.price(Data.ITEMS[id2]["price"])):
			G.add_item(id2)
			G.ui.toast("Bought %s!" % Data.ITEMS[id2]["name"], Color("8ef04a"))
		else:
			G.ui.toast("Not enough coins!", Color("ff8f6a"))


func barry_rumor() -> void:
	var r := [
		"Gina at the garage can upgrade karts. Speed, armor, gas tank... trust me, you'll want ALL of it someday.",
		"Rumblers can't get into your own house. Nobody can. The Inn works too, but it costs every night.",
		"If you CHAT with a rumbler until they're chill, you can befriend 'em. Friends come back to help you!",
		"Folks who bonk too much... people start getting nervous around 'em. Prices go up. Just saying.",
		"Pip, Taffy, Sir Choco and Fizz are tough cookies. Literally, in Sir Choco's case. Team up with 'em!",
		"Past the Mint Stop Diner there's a canyon. You'd need a REAL fast kart to jump it.",
	]
	if G.clues.get("bell", false):
		r.append("That bell... I swear the Peppermint Plant's been closed ten years. So who's ringing it?")
	if G.nights >= 3 and not G.clues.get("pete", false):
		r.append("A rumbler named Sour Patch Pete has been bragging he knows who runs the Rumble. Look for him at night. He's yellow. Can't miss him.")
	await say("Barry Bubbles", r.pick_random(), "barry")


func t_friend(id: String) -> void:
	var f: Dictionary = Data.FRIENDS[id]
	var look: String = f["sprite"]
	var intro := {
		"pip": "Yo! I'm Pip! I bounce, I toss gumballs, I'm basically a legend.",
		"taffy": "Heyyy. I'm Taffy. I can stretch like, really far. Wanna see? Too bad, I'm on break.",
		"choco": "Greetings, small adventurer. I am Sir Choco, Knight of the Cocoa Order. I protect the innocent.",
		"fizz": "BEEP. FIZZ-BOT ONLINE. I DISPENSE SODA AND PROTECTION. MOSTLY SODA.",
	}
	await say(f["name"], intro[id], look)
	if id == "taffy" and G.nervous():
		await say("Taffy", "Buuut I heard you bonk EVERYBODY. That's not my vibe. Make some friends first.", look)
		return
	await say(f["name"], f["desc"], look)
	var need_lv: int = f["need_lv"]
	var fee := G.price(f["fee"])
	if G.lv < need_lv:
		await say(f["name"], "I only team up with kids who've got at least Jolly Lv %d. You're Lv %d. Come back when you're jollier!" % [need_lv, G.lv], look)
		return
	var c: int = await ask(f["name"], "Team up? Buy me sodas for the road and I'm in. (%d coins)" % fee, ["Team up!", "Not now"], look)
	if c != 0:
		return
	if not pay(fee):
		await say(f["name"], "Hey, you don't have enough coins! No coins, no team.", look)
		return
	G.party.append(id)
	Sfx.play("friend")
	await say(f["name"], "Alright, partner! Let's go bonk some Rumble! Or, like, hug it. Whatever works.", look)
	await narrate("%s joined your team!" % f["name"])
	W().refresh_npcs()


# ------------------------------------------------------------------ Inn
func t_nana() -> void:
	var cost := G.price(15)
	await say("Nana Nougat", "Welcome to the Gumdrop Inn, sweetie. A cozy bed is %d coins a night. Rumblers can't get in here." % cost, "nana")
	var c: int = await ask("Nana Nougat", "Want to sleep until morning? (Saves your game)", ["Sleep (%d coins)" % cost, "Not now"], "nana")
	if c != 0:
		if G.is_night():
			await say("Nana Nougat", "Then I'm afraid you'll have to head out, dear. Inn rules, no loitering during the Rumble!", "nana")
			W().exit_building("inn")
		return
	if not pay(cost):
		await say("Nana Nougat", "Oh dear, you're short on coins. Barry at the Fizzy Pop is hiring, you know.", "nana")
		if G.is_night():
			await say("Nana Nougat", "...Oh, alright. Just this once. Don't tell anyone. *wink*", "nana")
			await sleep_now("inn")
		return
	await sleep_now("inn")


# ------------------------------------------------------------------ Realtor
func house_price(which: String) -> int:
	var base: int = L.HOMES[which]["price"]
	var p := float(G.price(base))
	if G.flag("wallet_returned"):
		p *= 0.85
	elif G.flag("wallet_kept"):
		p *= 1.2
	return int(round(p))


func t_toffee() -> void:
	if G.has_item("wallet"):
		await say("Mr. Toffee", "Is that... MY WALLET?! T.T., Theodore Toffee! I thought it was gone forever!", "toffee")
		G.use_item("wallet")
		G.set_flag("wallet_returned")
		G.coins += 20
		Sfx.play("friend")
		await say("Mr. Toffee", "Thank you! Here's a reward, and from now on you get my special Honest Kid discount on homes! (+20 coins, 15% off houses)", "toffee")
		G.add_jolly(8)
	elif G.flag("wallet_kept") and not G.flag("toffee_sad"):
		G.set_flag("toffee_sad")
		await say("Mr. Toffee", "*sigh* I lost my wallet in the park. Somebody must have kept it. I had to raise my prices to make up for it...", "toffee")
	else:
		await say("Mr. Toffee", "Welcome to DOUGHNUT HOMES! Every house comes with a lock no Rumbler can break. Guaranteed!", "toffee")
	if L.home_count() >= 1:
		await say("Mr. Toffee", "Own more than one house? You live in your nicest one, and I'll rent out the others for you. Coins every morning!", "toffee")
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in L.HOME_ORDER:
			var h: Dictionary = L.HOMES[id]
			opts.append(h["name"])
			var other := Net.home_owner(id) if Net.active else ""
			if L.owns(id):
				right.append("SHARED" if not G.flag("own_" + id) else "OWNED")
			elif other != "" and other != G.player_name:
				right.append(other.to_upper() + "'S")
			else:
				right.append("©%d" % house_price(id))
			descs.append(h["desc"] + "  (Rent: %d/day)" % h["rent"] + ("  Owned by %s: ask to move in!" % other if other != "" and other != G.player_name and not L.owns(id) else ""))
		opts.append("Leave")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("DOUGHNUT HOMES   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= L.HOME_ORDER.size():
			break
		var which: String = L.HOME_ORDER[i]
		var hname: String = L.HOMES[which]["name"]
		if L.owns(which):
			await say("Mr. Toffee", "You already own that one! Enjoy it!" if G.flag("own_" + which) else "You share that one with %s! Lovely." % Net.home_owner(which), "toffee")
			continue
		var owner := Net.home_owner(which) if Net.active else ""
		if owner != "" and owner != G.player_name:
			var c3: int = await ask("Mr. Toffee", "%s owns the %s. Want to ask if you can move in with them? (Free! Or pick a different house to buy your own.)" % [owner, hname], ["Ask %s" % owner, "Never mind"], "toffee")
			if c3 == 0:
				Net.ask_to_share(which)
			continue
		var cost := house_price(which)
		var c: int = await ask("Mr. Toffee", "The %s for %d coins? It's a sweet deal!" % [hname, cost], ["Buy it!", "Hmm, no"], "toffee")
		if c != 0:
			continue
		if not pay(cost):
			await say("Mr. Toffee", "Ooh, you're a little short. Keep saving! There are lots of jobs in town.", "toffee")
			continue
		G.set_flag("own_" + which)
		if Net.active:
			Net.register_home(which)
		G.house = L.best_home()
		Sfx.play("level")
		await say("Mr. Toffee", "Congratulations, homeowner! Here are your keys. Nobody gets in but you. Not even the Rumble!", "toffee")
		await narrate("You bought the %s! Check your map (M) to find it." % hname.to_upper())
		G.add_jolly(10)
	await say("Mr. Toffee", "Come back anytime!", "toffee")


## v1.2: Gina gives the hero a free car once the Candy Rumble is over.
func victory_gift() -> void:
	if not G.flag("boss_done") or G.flag("victory_gift") or "victory" in G.cars_owned():
		return
	G.set_flag("victory_gift")
	await say("Gina Gears", "HEY! It's the kid who ended the Candy Rumble! The whole garage has been waiting for you!", "gina")
	await say("Gina Gears", "I built this for the hero of Sprinkleton. The VICTORY ROADSTER. Solid gold paint, a real engine, leather seats. It's yours. FREE!", "gina")
	var owned := G.cars_owned()
	if owned.is_empty():
		owned = ["kart"] if G.car["owned"] else []
	owned.append("victory")
	G.xset("cars", owned)
	Sfx.play("level")
	G.add_jolly(20)
	await G.ui.show_banner("FREE CAR!", "The Victory Roadster is yours! (Swap cars at Gina's Dream Machines.)", Color("ffe066"), 3.5)
	if not G.car["owned"]:
		G.car["owned"] = true
		G.car["model"] = "victory"
		G.car["hp"] = G.car_max_hp()
		G.car["fuel"] = float(G.car_tank())
		var d: Vector2i = W().building_door("garage")
		W().place_car(Vector2i(d.x + 2, d.y + 1))
		await say("Gina Gears", "You didn't even have a car? Well, now you do! She's parked right outside.", "gina")
	X.check_stickers()


func car_dealer() -> void:
	if not G.flag("dealer_met"):
		G.set_flag("dealer_met")
		await say("Gina Gears", "Welcome to Gina's Dream Machines! Every car here takes your Speed, Armor and Gas Tank upgrades. The car just adds its own bonus on top!", "gina")
	while true:
		var owned := G.cars_owned()
		var opts := []
		var right := []
		var descs := []
		for m in G.CAR_ORDER:
			var cm: Dictionary = G.CAR_MODELS[m]
			opts.append(cm["name"])
			var locked: bool = cm.has("need") and not G.flag(str(cm["need"]))
			if m == G.car_model():
				right.append("DRIVING")
			elif m in owned:
				right.append("OWNED")
			elif locked:
				right.append("LOCKED")
			else:
				right.append("©%s" % G.fmt(G.price(int(cm["price"]))))
			var spd_txt: String = "Speed x%s" % str(cm["spd"])
			var extra := "  %s, %s%d HP, %s%d gas." % [spd_txt, "+" if int(cm["hp"]) >= 0 else "", int(cm["hp"]), "+" if int(cm["tank"]) >= 0 else "", int(cm["tank"])]
			descs.append(str(cm["desc"]) + extra + ("  (Unlocks after the Candy Rumble ends)" if locked else ""))
		opts.append("Back")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("GINA'S DREAM MACHINES   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= G.CAR_ORDER.size():
			return
		var model: String = G.CAR_ORDER[i]
		var cmd: Dictionary = G.CAR_MODELS[model]
		if model == G.car_model():
			await say("Gina Gears", "That's the one you're driving right now! Lookin' good.", "gina")
			continue
		if not (model in owned):
			if cmd.has("need") and not G.flag(str(cmd["need"])):
				if model == "victory":
					await say("Gina Gears", "The Victory Roadster? That one's not for sale. It's for whoever ends the Candy Rumble. ...Maybe that'll be you!", "gina")
				else:
					await say("Gina Gears", "The Sugar Saucer? It only flies once the Candy Rumble is over. Too many candy canes in the sky right now!", "gina")
				continue
			var cost := G.price(int(cmd["price"]))
			var c: int = await ask("Gina Gears", "The %s for %s coins? %s" % [cmd["name"], G.fmt(cost), cmd["desc"]], ["Buy it!", "Not yet"], "gina")
			if c != 0:
				continue
			if not pay(cost):
				await say("Gina Gears", "That one's %s coins. Keep saving, it's worth it!" % G.fmt(cost), "gina")
				continue
			owned.append(model)
			G.xset("cars", owned)
			Sfx.play("level")
			G.add_jolly(8)
			await say("Gina Gears", "SOLD! The %s is yours! %s" % [cmd["name"], ["", "Treat her nice.", "Try not to fly into the bay.", "Honk twice for good luck!"][randi() % 4]], "gina")
			X.check_stickers()
		var c2: int = await ask("Gina Gears", "Drive the %s now? I'll swap it with the one parked outside." % cmd["name"], ["Swap!", "Keep my current car"], "gina")
		if c2 == 0:
			var hp_frac := float(G.car["hp"]) / maxf(1.0, float(G.car_max_hp()))
			var fuel_frac := float(G.car["fuel"]) / maxf(1.0, float(G.car_tank()))
			G.car["model"] = model
			G.car["hp"] = int(round(hp_frac * G.car_max_hp()))
			G.car["fuel"] = fuel_frac * G.car_tank()
			Sfx.play("engine")
			await say("Gina Gears", "Done! Your %s is parked right where your old ride was. Vroom vroom!" % cmd["name"], "gina")


# ------------------------------------------------------------------ Snack Shack
func t_chip() -> void:
	await say("Chip", "Yo, welcome to the Snack Shack! Snacks heal you. Gas Cans fill your kart. Simple.", "chip")
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in Data.SNACK_SHOP:
			var it: Dictionary = Data.ITEMS[id]
			opts.append(it["name"])
			right.append("©%d" % G.price(it["price"]))
			descs.append(it["desc"] + "  (You have %d)" % int(G.items.get(id, 0)))
		var i = await G.ui.menu("SNACK SHACK   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0:
			break
		var id2: String = Data.SNACK_SHOP[i]
		if pay(G.price(Data.ITEMS[id2]["price"])):
			G.add_item(id2)
			G.ui.toast("Bought %s!" % Data.ITEMS[id2]["name"], Color("8ef04a"))
		else:
			G.ui.toast("Not enough coins!", Color("ff8f6a"))
	await say("Chip", "Snack responsibly.", "chip")


# ------------------------------------------------------------------ Garage
func t_gina() -> void:
	await victory_gift()
	if G.flag("need_gear") and not G.has_item("gear") and not G.flag("factory_fixed"):
		await say("Gina Gears", "A Big Gear for the Candy Factory? Ha! I've got a whole pile. Here, take one. Tell Fudge he owes me a gumdrop.", "gina")
		G.add_item("gear")
		Sfx.play("coin")
		await narrate("You got the BIG GEAR! Bring it to Foreman Fudge at the Candy Factory.")
	if G.car["owned"] and G.nights >= 3 and not G.clues.get("tracks", false):
		await say("Gina Gears", "Hey, kid. Weird thing. Every morning I find tire tracks all over the road. Red and white STRIPES.", "gina")
		await say("Gina Gears", "Peppermint treads. Nobody in town has those. And they all lead east, down the highway.", "gina")
		G.clues["tracks"] = true
		Sfx.play("level")
		await narrate("CLUE FOUND: Peppermint Tire Tracks! (%d/4 clues)" % G.clue_count())
	elif not G.flag("gina_met"):
		G.set_flag("gina_met")
		await say("Gina Gears", "Welcome to TURBO TAFFY GARAGE! I build the fastest go-karts in Sprinkleton.", "gina")
		await say("Gina Gears", "Kids drive here. It's a candy city, the rules are weird. Don't think about it too hard.", "gina")
	while true:
		var opts := []
		var right := []
		var descs := []
		var keys := []
		if not G.car["owned"]:
			opts.append("Buy a Go-Kart"); right.append("©%d" % G.price(100)); keys.append("buy")
			descs.append("The Jellybean Junker! It's a kart. It goes. Lets you travel way faster, and rumblers can't start fights while you're driving.")
		else:
			for st in [["speed", "Speed"], ["armor", "Armor"], ["tank", "Gas Tank"]]:
				var lv := int(G.car[st[0]])
				opts.append("Upgrade %s (Lv %d)" % [st[1], lv])
				keys.append(st[0])
				if lv >= 4:
					right.append("MAX")
				else:
					right.append("©%d" % G.price(G.UPGRADE_COST[lv + 1]))
			descs.append("SPEED: go faster. Outrun rumblers. Lv 3 is needed to jump the canyon. Now: %d" % int(G.car_speed()))
			descs.append("ARMOR: more kart HP and less damage from candy. Lv 2+ bumps rumblers away. Now: %d HP" % G.car_max_hp())
			descs.append("GAS TANK: hold more fuel so you can drive farther. The highway east is LONG. Now: %d" % G.car_tank())
			var missing := G.car_max_hp() - int(G.car["hp"])
			opts.append("Car Dealership"); keys.append("dealer")
			right.append(G.CAR_MODELS[G.car_model()]["name"].split(" ")[0])
			descs.append("Buy a brand new ride, or switch between the cars you own. Your upgrades work in every car!")
			opts.append("Repair Kart"); keys.append("repair")
			right.append("©%d" % G.price(missing) if missing > 0 else "OK")
			descs.append("Fix up your kart. 1 coin per HP. Kart HP: %d/%d" % [int(G.car["hp"]), G.car_max_hp()])
		opts.append("Leave"); right.append(""); keys.append("leave"); descs.append("")
		var i = await G.ui.menu("TURBO TAFFY GARAGE   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or keys[i] == "leave":
			break
		var k: String = keys[i]
		if k == "dealer":
			await car_dealer()
			continue
		if k == "buy":
			if not pay(G.price(100)):
				await say("Gina Gears", "You need 100 coins, kid. Go pour some sodas.", "gina")
				continue
			G.car["owned"] = true
			G.car["model"] = "kart"
			G.xset("cars", ["kart"])
			G.car["hp"] = G.car_max_hp()
			G.car["fuel"] = float(G.car_tank())
			var d: Vector2i = W().building_door("garage")
			W().place_car(Vector2i(d.x + 2, d.y + 1))
			Sfx.play("level")
			await say("Gina Gears", "She's all yours! Parked right outside. Press F next to it to hop in. Gas station's just east of here.", "gina")
			G.add_jolly(5)
		elif k == "repair":
			var miss := G.car_max_hp() - int(G.car["hp"])
			if miss <= 0:
				await say("Gina Gears", "Your kart's in perfect shape!", "gina")
				continue
			var cost := G.price(miss)
			if G.coins <= 0:
				await say("Gina Gears", "You're broke! Come back with coins.", "gina")
				continue
			if G.coins < cost:
				miss = G.coins
				cost = G.coins
			G.coins -= cost
			G.car["hp"] = int(G.car["hp"]) + miss
			Sfx.play("heal")
			await say("Gina Gears", "Patched up! Kart HP: %d/%d" % [int(G.car["hp"]), G.car_max_hp()], "gina")
		else:
			var lv2 := int(G.car[k])
			if lv2 >= 4:
				await say("Gina Gears", "That's already maxed out! Any more and it'd go to space.", "gina")
				continue
			var cost2 := G.price(G.UPGRADE_COST[lv2 + 1])
			if not pay(cost2):
				await say("Gina Gears", "That upgrade costs %d coins. Come back when you've got it!" % cost2, "gina")
				continue
			var old_max := G.car_max_hp()
			G.car[k] = lv2 + 1
			if k == "armor":
				G.car["hp"] = int(G.car["hp"]) + (G.car_max_hp() - old_max)
			Sfx.play("level")
			var msgs := {"speed": "VROOOM! Your kart is faster!", "armor": "Clank clank! Your kart is tougher!", "tank": "Glug glug! Your kart holds more gas!"}
			await say("Gina Gears", msgs[k] + " (Lv %d)" % int(G.car[k]), "gina")
	await say("Gina Gears", "Drive safe! Or fast. Ideally both.", "gina")


# ------------------------------------------------------------------ Arcade / Diner
func t_arcade_kid() -> void:
	if await L.lunchbox_return():
		return
	await say("Tilt", "Every cabinet costs 3 coins. Sugar Smash is the best one. Bit thinks he's the high score. He's NOT.", "kid2")


func t_mae() -> void:
	if not G.flag("mae_met"):
		G.set_flag("mae_met")
		await say("Minty Mae", "Well, butter my biscuits! A customer! Nobody comes out to the Mint Stop anymore.", "mae")
		await say("Minty Mae", "There's a pump out front if your kart's thirsty. Open all night, too. Rumblers don't bother my diner.", "mae")
	if G.clue_count() >= 2 and not G.flag("mae_hint"):
		G.set_flag("mae_hint")
		await say("Minty Mae", "Past here, the bridge fell into the canyon years ago. Only a SPEEDY kart can jump it. Speed Lv 3, I'd say.", "mae")
		await say("Minty Mae", "And the old Peppermint Plant past that? Its yard is full of candy cannons. Bring a tough kart. Armor Lv 3.", "mae")
	var c = await G.ui.menu("MINT STOP DINER", ["Chocolate Bar", "Candy Floss", "Rest a bit (heal, 1 hour)", "Leave"],
		["©%d" % G.price(20), "©%d" % G.price(60), "©%d" % G.price(10), ""])
	match c:
		0:
			if pay(G.price(20)):
				G.add_item("choco_bar")
				G.ui.toast("Bought Chocolate Bar!", Color("8ef04a"))
		1:
			if pay(G.price(60)):
				G.add_item("candy_floss")
				G.ui.toast("Bought Candy Floss!", Color("8ef04a"))
		2:
			if pay(G.price(10)):
				G.hp = G.max_hp()
				G.clock = fmod(G.clock + 60.0, 1440.0)
				Sfx.play("heal")
				await say("Minty Mae", "There you go, hon. Fresh as a mint.", "mae")
	await say("Minty Mae", "Y'all come back now!", "mae")


# ================================================================== enter buildings
func try_enter(id: String) -> void:
	var b: Dictionary = W().bld_by_id[id]
	match id:
		"home_a", "home_b":
			await narrate("It's locked. Someone lives here. You hear snoring. It sounds like a kazoo.")
			return
		"grandma":
			await narrate("Grandma Fudge's house. It smells like fudge. And cat.")
			return
		"rumble_museum":
			if not X.rumble_museum_open():
				await narrate("CANDY RUMBLE MUSEUM - COMING SOON! 'This museum opens when the Candy Rumble is finally over.'")
				return
		"cottage", "mansion", "bungalow", "townhouse", "loft", "castle", "villa", "estate", "gingerbread", "snowglobe", "houseboat":
			if not L.owns(id):
				await narrate("The %s, with a FOR SALE sign. 'See Doughnut Homes!' (Mr. Toffee, west side of town)" % L.HOMES[id]["name"])
				return
	if G.is_night() and not b["night"] and id != "plant":
		await narrate("CLOSED until morning. (The Candy Rumble is on! Find somewhere safe!)")
		return
	W().enter_building(id)
	await get_tree().process_frame
	match id:
		"cottage", "mansion", "bungalow", "townhouse", "loft", "castle", "villa", "estate", "gingerbread", "snowglobe", "houseboat":
			if Hm.has_butler(id) and not G.flag("butler_tip"):
				G.set_flag("butler_tip")
				await narrate("Your house is HUGE now, with a butler! Talk to your butler for snacks, your car, and limo rides anywhere in town.")
			if not G.flag("home_tip"):
				G.set_flag("home_tip")
				await narrate("Home sweet home! Nobody can break in here. Not even the Rumble. Use the bed to sleep and save.")
		"plant":
			if not G.flag("boss_done"):
				await boss_encounter()
		"inn":
			if G.is_night():
				await t_nana()


func at_gate() -> void:
	if G.flag("gate_open"):
		return
	if G.has_item("gate_pass"):
		await narrate("You hold up the Plant Gate Pass. BZZT. The gate creaks open!")
		G.set_flag("gate_open")
		Sfx.play("door")
		return
	await narrate("LOCKED. A sign says: 'PEPPERMINT PLANT - AUTHORIZED CANDY ONLY.' Officer Gummy might know about a pass...")


# ================================================================== tile interactions
func interact_tile(key: String, tp: Vector2i) -> void:
	if await D.home_interact(key, tp):
		return
	var home: bool = L.is_home(G.area) or G.area == "hometown"
	match key:
		"pump":
			await pump()
		"bed":
			if home:
				var c: int = await ask("", "Sleep until morning? (Saves your game)", ["Sleep", "Not yet"])
				if c == 0:
					await sleep_now(G.area)
			elif G.area == "inn":
				await narrate("A comfy bed. Talk to Nana Nougat to rent it.")
			else:
				await narrate("It's not your bed. You resist the urge to flop on it.")
		"tv":
			await tv_news()
		"fridge":
			if home and int(G.flags.get("fridge_day", -1)) != G.day:
				G.flags["fridge_day"] = G.day
				G.add_item("fizz_cola")
				Sfx.play("pop")
				await narrate("You grab a free Fizz Cola from your fridge! (Restocks every day)")
			elif home:
				await narrate("The fridge is empty. It restocks tomorrow. Magic fridge.")
			else:
				await narrate("A fridge full of soda. Not yours, though.")
		"arcade":
			await arcade()
		"shelf":
			var books := ["'Sprinkles Through History'", "'Gum: A Sticky Situation'", "'I Was a Teenage Jawbreaker'", "'Peppermint Day: A Forgotten Holiday'", "'Licorice: Red vs Black, The Great Debate'"]
			await narrate("A shelf of books. One is called %s." % books.pick_random())
		"candy_shelf":
			await narrate("Rows and rows of candy. Ask at the counter to buy stuff.")
		"bus_sign":
			await Lake.bus_stop()
		"cooler":
			await X.sell_fish("Fish Cooler", "")
		"bench":
			await narrate("You sit on the bench for a second. Nice. Okay, back to it.")
		"sign":
			if J.sign_text(tp) != "":
				await narrate(J.sign_text(tp))
				return
			await narrate("LEAVING SPRINKLETON  ->  Mint Stop Diner  ->  Peppermint Plant (CLOSED)")
		"gate":
			await at_gate()
		"tools":
			await narrate("Gina's tools. There's a wrench as big as you. Better not touch it.")
		"bush":
			if tp == KITTEN_BUSH and int(G.flags.get("kitten", 0)) == 1:
				Sfx.play("friend")
				await narrate("Rustle rustle... MEOW! A little orange kitten pops out. It's Sprinkles! You scoop her up.")
				G.flags["kitten"] = 2
			else:
				await narrate("Just a bush. Rustle rustle.")
		"water":
			if Lake.in_lake_region(tp):
				if await Lake.try_launch(tp):
					return
				if G.has_item("rod"):
					await Lake.fish_lake()
					return
			if not await X.try_fish():
				await narrate("The water smells like lemonade. Probably don't drink it. (With a fishing rod you could fish here!)")
		"painting", "pedestal", "plaque", "case", "aquarium":
			await X.exhibit(key, tp)
		"lolli_tree":
			await narrate("A lollipop tree! The lollipops are way too high to reach.")
		"bell":
			await L.bell()
		"board":
			if G.area == "hometown":
				await Lake.t_family("album")
				return
			if G.area == "hall":
				await J.job_board()
				return
			if G.area == "ranger":
				await narrate("TRAIL MAP: Loop trail with 6 stamp posts: Berry Patch, Mushroom Grove, Lollipop Lookout, Soda Falls, Campfire Clearing, Ancient Gumdrop Tree. North trail to the Sugar Flats.")
				return
			if G.area == "news":
				await narrate("Tomorrow's headline: 'LOCAL KID DOES EVERYTHING. Town Amazed.'")
				return
			await narrate(["The chalkboard says: 2 + 2 = 4. Below it, someone wrote: 'CANDY = LIFE'.", "Today's lesson: 'Why Sprinkles Are Important'. Very important, apparently."].pick_random())
		"desk":
			await narrate("A school desk. Someone carved 'GUS WUZ HERE' into it.")
		"conveyor":
			await narrate("Candy rolls by on the conveyor belt. You resist eating it. Barely.")
		"stove":
			await narrate("Sizzle sizzle. Chef Gumbo's stove. It smells AMAZING.")
		"mailbox":
			await narrate("A big blue mailbox. It's full of letters to Santa. In November.")
		_:
			await J.interact(key, tp)


func pump() -> void:
	if not G.car["owned"]:
		await narrate("A gas pump. You don't have a kart yet.")
		return
	if G.car["area"] != "out" or W().car_pos().distance_to(W().pos) > 48:
		await narrate("Bring your kart closer to the pump!")
		return
	var need := int(ceil(G.car_tank() - float(G.car["fuel"])))
	if need <= 0:
		await narrate("Your tank is already full!")
		return
	var cost := maxi(1, G.price(int(ceil(need * 0.5))))   # v0.7: gas costs half
	var c: int = await ask("", "Fill the tank? %d fuel for %d coins." % [need, cost], ["Fill it up", "No thanks"])
	if c != 0:
		return
	if G.coins <= 0:
		await narrate("You're out of coins!")
		return
	if G.coins < cost:
		need = int(G.coins / (cost / float(need)))
		cost = G.coins
	G.coins -= cost
	G.car["fuel"] = min(float(G.car_tank()), float(G.car["fuel"]) + need)
	Sfx.play("pour")
	await narrate("Glug glug glug... Tank: %d / %d" % [int(G.car["fuel"]), G.car_tank()])


func tv_news() -> void:
	var news := [
		"NEWS: Local gummy bear wins 'Most Squishy' for the third year in a row.",
		"NEWS: Rumble damage last night: 14 dented lollipops and one very confused duck.",
		"WEATHER: Sunny with a chance of sprinkles. Tonight: Candy Rumble, as usual.",
		"AD: Turbo Taffy Garage! Armor for your kart! Because candy hurts!",
		"NEWS: Scientists still can't decide if licorice is good. Riots expected.",
	]
	if G.clues.get("bell", false) and not G.flag("boss_done"):
		news.append("NEWS: Residents report a mysterious bell ringing from the abandoned Peppermint Plant.")
	if G.flag("boss_done"):
		news.append("NEWS: The Candy Rumble is OVER! City celebrates its new hero, %s!" % G.player_name)
		news.append("NEWS: The new Candy Rumble Museum has a GOLDEN statue of %s. Tourists can't stop taking selfies." % G.player_name)
	var sym: String = E.STOCK_ORDER.pick_random()
	news.append("STOCKS: %s is trading at %.2f coins today. Experts say: 'Yum.'" % [E.STOCKS[sym]["name"], E.stock_price(sym)])
	news.append(["NATURE: Ranger Rosie reports the bunnies of Gumdrop Woods are 'extra fluffy this season'.",
		"JOBS: Help wanted all over town! Check the Job Board in City Hall.",
		"HEALTH: Dr. Floss reminds everyone: brush twice a day, or the Sugar Bugs WIN.",
		"WEATHER: Fireflies expected in Gumdrop Woods tonight. Perfect for a night hike!"].pick_random())
	news.append("SPORTS: Sugar Speedway favorite today: %s. Place your bets!" % E.RACERS[E.racer_odds().find(E.racer_odds().min())]["name"])
	if X.pet_name() != "":
		news.append("NEWS: Local kitten %s voted 'Cutest in Sprinkleton'. %s's owner refuses to comment." % [X.pet_name(), X.pet_name()])
	await narrate(news.pick_random())


func arcade() -> void:
	var cost := G.price(3)
	var c: int = await ask("", "SUGAR SMASH! Insert %d coins?" % cost, ["Play", "Nah"])
	if c != 0:
		return
	if not pay(cost):
		await narrate("You don't have enough coins.")
		return
	var score := randi_range(100, 9999)
	await narrate("You smash candy for 30 seconds of pure joy. SCORE: %d" % score)
	if int(G.flags.get("arcade_day", -1)) != G.day:
		G.flags["arcade_day"] = G.day
		G.add_jolly(2)
		await narrate("That was fun! (+2 Jolly)")
	if score > 8000:
		await narrate("NEW HIGH SCORE! Bit is going to be SO mad.")


# ================================================================== car
func car_menu() -> void:
	var opts := []
	var keys := []
	if W().driving:
		opts.append("Hop out"); keys.append("out")
	else:
		opts.append("Get in"); keys.append("in")
	if G.has_item("gas_can"):
		opts.append("Use Gas Can (+30 fuel)"); keys.append("can")
	opts.append("Check kart"); keys.append("check")
	opts.append("Call tow truck to Garage (©30)"); keys.append("tow")
	var i = await G.ui.menu("YOUR KART", opts)
	if i < 0:
		return
	match keys[i]:
		"in", "out":
			W()._toggle_car()
		"can":
			G.use_item("gas_can")
			G.car["fuel"] = min(float(G.car_tank()), float(G.car["fuel"]) + 30.0)
			Sfx.play("pour")
			await narrate("Glug glug. Fuel: %d / %d" % [int(G.car["fuel"]), G.car_tank()])
		"check":
			await narrate("JELLYBEAN JUNKER  Speed Lv %d  Armor Lv %d  Tank Lv %d\nKart HP: %d/%d   Fuel: %d/%d" % [
				int(G.car["speed"]), int(G.car["armor"]), int(G.car["tank"]), int(G.car["hp"]), G.car_max_hp(), int(G.car["fuel"]), G.car_tank()])
		"tow":
			await tow()


func tow() -> void:
	var c: int = await ask("", "Call Gina's tow truck? She'll bring you AND your kart back to the Garage.", ["Call it", "Never mind"])
	if c != 0:
		return
	if not pay(30):
		await narrate("You can't afford it... Gina sighs over the phone. 'Fine, this one's free. Don't tell anyone.'")
	await G.ui.fade_to(1.0, 0.4)
	var d: Vector2i = W().building_door("garage")
	W().driving = false
	W().place_car(Vector2i(d.x + 2, d.y + 1))
	W().set_area("out", Vector2i(d.x, d.y + 1), "down")
	if float(G.car["fuel"]) < 10:
		G.car["fuel"] = 10.0
	await G.ui.fade_to(0.0, 0.4)
	await narrate("Gina tows you and your kart back to the Garage. 'Happens to the best of us!' (She topped off a little gas, too.)")


# ================================================================== pause menu
func pause_menu() -> void:
	while true:
		var keys := ["journal", "items", "status", "life", "money", "stickers", "map", "wardrobe", "team", "clues", "kart", "save", "controls", "settings", "quit"]
		var names := ["Journal", "Items", "Status", "My Life", "Money", "Sticker Book" if not Net.active else "Team Sticker Book", "Map", "Wardrobe", "Team & Friends", "Clues", "Kart", "Save Game", "Controls", "Settings", "Quit to Title"]
		if Touch.active:
			names[keys.find("controls")] = "Mobile Settings"
		if D.can_decorate():
			keys.insert(0, "decorate")
			names.insert(0, "Decorate Home")
		if Net.active:
			keys.insert(0, "online")
			names.insert(0, "Online (%d players)" % Net.n_players())
		var i = await G.ui.menu("MENU", names)
		if i < 0:
			return
		match keys[i]:
			"online":
				await online_info()
			"journal":
				await Jr.journal()
			"decorate":
				await D.decorate()
				return
			"items":
				await items_menu()
			"status":
				var nervous := "  The city is NERVOUS of you!" if G.nervous() else ""
				await narrate("%s   Jolly Lv %d   Jolly: %d (next: %d)\nHP %d/%d   ATK %d   DEF %d   Coins: %d" % [
					G.player_name, G.lv, G.jolly, G.next_lv_jolly(), G.hp, G.max_hp(), G.atk(), G.defense(), G.coins])
				await narrate("Weapon: %s   Armor: %s\nBefriended: %d   Bonked: %d%s" % [
					Data.WEAPONS[G.weapon]["name"], Data.ARMORS[G.armor]["name"], G.befriends, G.bonks, nervous])
			"life":
				await life_status()
			"money":
				await narrate("Wallet ©%d   Bank ©%d   Stocks ©%d\nBusinesses earn ©%d/day   NET WORTH ©%d" % [
					G.coins, E.bank(), E.stocks_value(), E.total_biz_income(), E.net_worth()])
				await narrate("Road to a million: ©%d / 1,000,000 (wallet + bank)%s" % [E.cash_total(), "  ★ MILLIONAIRE!" if G.flag("millionaire") else ""])
			"stickers":
				await X.sticker_book()
			"wardrobe":
				var owned := ["none"]
				var labels := ["No hat"]
				for h in Data.HAT_ORDER:
					if G.xdict("hats").has(h):
						owned.append(h)
						labels.append(Data.HATS[h]["name"])
				if owned.size() == 1:
					await narrate("You don't own any hats yet. Bonbon Betty sells them at the Bonk Boutique!")
				else:
					var w = await G.ui.menu("WARDROBE", labels)
					if w >= 0:
						G.xset("hat", "" if owned[w] == "none" else owned[w])
						Sfx.play("select")
			"map":
				await G.ui.show_map()
			"team":
				if G.party.is_empty() and G.helpers.is_empty():
					await narrate("No friends yet. Team up with people at the Fizzy Pop, or befriend rumblers at night!")
				else:
					var tnames := []
					for f in G.party:
						tnames.append(Data.FRIENDS[f]["name"])
					await narrate("TEAM: %s" % (", ".join(PackedStringArray(tnames)) if tnames.size() > 0 else "(nobody yet)"))
					await narrate("FRIENDS IN TOWN: %s" % (", ".join(PackedStringArray(G.helpers)) if G.helpers.size() > 0 else "(nobody yet)"))
				if X.pet_name() != "":
					await narrate("PET: %s the kitten. Pets given: %d." % [X.pet_name(), G.xint("pets_given")])
			"clues":
				var lines := []
				lines.append(("[X] " if G.clues.get("bell", false) else "[ ] ") + "The Bell from the East")
				lines.append(("[X] " if G.clues.get("tracks", false) else "[ ] ") + "Peppermint Tire Tracks")
				lines.append(("[X] " if G.clues.get("poster", false) else "[ ] ") + "The Old Poster")
				lines.append(("[X] " if G.clues.get("pete", false) else "[ ] ") + "Pete's Confession")
				await narrate("\n".join(PackedStringArray(lines.slice(0, 3))))
				var hint := next_clue_hint()
				await narrate(lines[3] + ("\nNext: " + hint if hint != "" else "\nAll clues found!"))
			"kart":
				if not G.car["owned"]:
					await narrate("You don't have a kart. Gina sells them at the Turbo Taffy Garage!")
				else:
					var k = await G.ui.menu("KART", ["Check kart", "Call tow truck to Garage (©30)"])
					if k == 1:
						if G.area != "out":
							await narrate("Step outside first, then call the tow truck.")
						else:
							await tow()
							return
					elif k == 0:
						await narrate("JELLYBEAN JUNKER  Speed Lv %d  Armor Lv %d  Tank Lv %d\nKart HP: %d/%d   Fuel: %d/%d" % [
							int(G.car["speed"]), int(G.car["armor"]), int(G.car["tank"]), int(G.car["hp"]), G.car_max_hp(), int(G.car["fuel"]), G.car_tank()])
			"save":
				save_now()
				await narrate("Game saved!")
			"controls" when Touch.active:
				await Opt.mobile_menu()
				Opt.save_settings()
			"controls":
				await narrate("Move: Arrows / WASD    Talk / OK: Z or Enter    Back / Run: X or Shift\nMenu: C or Esc    Kart in/out: F    Map: M")
				await narrate("In battle: Left/Right picks an action. On enemy turns, move your gumdrop to dodge candy! Hold X to move slowly.")
			"settings":
				await Opt.settings_menu()
			"quit":
				var c: int = await ask("", "Quit to the title screen? (Unsaved progress is lost)" if not Net.active else ("Leave the game? (The world is saved%s)" % (" and your friends will be disconnected" if Net.is_host and Net.n_players() > 1 else "")), ["Stay", "Quit"])
				if c == 1:
					G.main.call_deferred("back_to_title")
					return


func life_status() -> void:
	var homes := []
	for id in L.HOME_ORDER:
		if L.owns(id):
			homes.append(L.HOMES[id]["name"])
	if not G.life_mode():
		await narrate("Your life in Sprinkleton is just getting started. Beat the Candy Rumble to unlock Life Mode!")
	else:
		await narrate("%s  -  Life Day %d  -  Smarts %d  -  Diploma: %s\nGrow up: Teen at day %d, Adult at day %d" % [
			G.age_name(), G.life_day, G.smarts, "YES" if G.has_item("diploma") else "not yet", L.TEEN_DAY, L.ADULT_DAY])
	await narrate("JOB RANKS: " + J.job_ranks_text() + "\nShop: " + ("Lv %d" % G.shop_lv if G.shop_lv > 0 else "none"))
	await narrate("HOMES: " + (", ".join(PackedStringArray(homes)) if homes.size() > 0 else "none yet") + ("\nLiving in: %s" % L.HOMES[L.best_home()]["name"] if L.best_home() != "" else ""))


func items_menu() -> void:
	while true:
		var ids := []
		var names := []
		var right := []
		var descs := []
		for id in G.items:
			ids.append(id)
			names.append(Data.ITEMS[id]["name"])
			right.append("x%d" % int(G.items[id]))
			descs.append(Data.ITEMS[id]["desc"])
		var i = await G.ui.menu("ITEMS", names, right, descs)
		if i < 0:
			return
		var id2: String = ids[i]
		var it: Dictionary = Data.ITEMS[id2]
		match it["kind"]:
			"heal":
				if G.hp >= G.max_hp():
					await narrate("You're already at full HP!")
				else:
					G.use_item(id2)
					var h := G.heal(int(it["heal"]))
					Sfx.play("heal")
					await narrate("You eat the %s. +%d HP!" % [it["name"], h])
			"car":
				if not G.car["owned"]:
					await narrate("You don't have a kart.")
				elif W().car_pos().distance_to(W().pos) > 40 and not W().driving:
					await narrate("You need to be next to your kart.")
				else:
					G.use_item(id2)
					G.car["fuel"] = min(float(G.car_tank()), float(G.car["fuel"]) + 30.0)
					Sfx.play("pour")
					await narrate("Glug glug. Fuel: %d / %d" % [int(G.car["fuel"]), G.car_tank()])
			"battle":
				await narrate("Save this for a battle!")
			_:
				await narrate(it["desc"])


func online_info() -> void:
	var names := []
	for id in Net.roster:
		names.append(str(Net.roster[id]) + (" (host)" if id == 1 else ""))
	await narrate("PLAYERS: " + ", ".join(PackedStringArray(names)))
	if Net.is_host:
		var ips: Array = Net.local_ips()
		await narrate("Friends on your Wi-Fi join with: %s\n%s%s" % [", ".join(PackedStringArray(ips)) if ips.size() > 0 else "(no network found)",
			Net.upnp_status, ("\nOver the internet: %s" % Net.public_ip) if Net.public_ip != "" else ""])
	if Net.n_players() > 1:
		var c: int = await ask("", "Give a gift to a friend?", ["Give coins", "Give an item", "No thanks"])
		if c == 0 or c == 1:
			var ids := []
			var nms := []
			for id in Net.roster:
				if id != Net.my_id:
					ids.append(id)
					nms.append(str(Net.roster[id]))
			var who = await G.ui.menu("GIVE TO...", nms)
			if who >= 0:
				if c == 0:
					var amts := [10, 50, 100, 500, 1000, 5000]
					var labels := []
					for a in amts:
						labels.append("©%d" % a)
					var ai = await G.ui.menu("HOW MANY COINS?", labels)
					if ai >= 0 and Net.gift(ids[who], amts[ai], ""):
						G.ui.toast("Sent %d coins to %s!" % [amts[ai], nms[who]], Color("8ef04a"))
					elif ai >= 0:
						G.ui.toast("Not enough coins!", Color("ff8f6a"))
				else:
					var items := []
					var inames := []
					for k in G.items:
						if Data.ITEMS.get(k, {}).get("kind", "") != "key":
							items.append(k)
							inames.append(Data.ITEMS[k]["name"])
					if items.is_empty():
						await narrate("You don't have anything to give!")
					else:
						var ii = await G.ui.menu("GIVE WHICH ITEM?", inames)
						if ii >= 0 and Net.gift(ids[who], 0, items[ii]):
							G.ui.toast("Gave %s to %s!" % [inames[ii], nms[who]], Color("8ef04a"))
	await narrate("Chat: press T to talk, Q for emotes. Shared with everyone: story, clues, time, the Team Sticker Book. Yours alone: money, items, kart, smarts, age, jobs and homes (ask a friend to share theirs at Doughnut Homes!).")


func save_now() -> void:
	G.px = W().pos.x
	G.py = W().pos.y
	if Lake.boating:   # never save the player standing in the lake
		G.px = Lake.land_pos.x
		G.py = Lake.land_pos.y
	if W().driving:
		G.car["x"] = W().pos.x
		G.car["y"] = W().pos.y
		G.py += 14
	G.save_game()


# ================================================================== day / night
func on_night_start() -> void:
	W().refresh_npcs()
	W().update_music()
	if G.flag("villain"):
		await L.villain_night()
		return
	if G.flag("rumble_over"):
		if G.flags.get("ending", "") == "friend":
			await G.ui.show_banner("CANDY PARADE!", "Grumblecane leads the nightly parade. Everybody's dancing!", Color("ff8fb0"), 2.5)
		else:
			await G.ui.show_banner("A QUIET NIGHT", "No more Rumble. The city sleeps peacefully.", Color("9ab8ff"), 2.5)
		return
	Sfx.play("bell")
	await G.ui.show_banner("THE CANDY RUMBLE!", "Rumblers roam the streets until 6 AM!", Color("ff6a8a"), 2.8)
	if not G.flag("first_night"):
		G.set_flag("first_night")
		await narrate("BONG... BONG... The bell echoes from somewhere far away. Candy folk spill into the streets, waving candy weapons!")
		await narrate("If a rumbler touches you, it's a battle! You can BONK them... or CHAT until they chill out and befriend them.")
		await narrate("Inside your own house you're 100% safe. The Inn works too, for a price. Survive until 6 AM!")
	var b: Dictionary = W().bld_by_id.get(G.area, {})
	if G.area != "out" and not b.is_empty() and not b["night"]:
		await narrate("'We're closing up! The Rumble's starting! Out you go, kiddo!'")
		W().exit_building(G.area)
	elif G.area == "inn":
		await say("Nana Nougat", "The Rumble's started, dear. If you want to stay, you'll need to rent a bed.", "nana")
		await t_nana()


var morning_notes: Array = []


func on_morning(slept: bool) -> void:
	morning_notes.clear()
	if Net.active and not Net.is_host:
		pass   # online: the host rolls the weather for everyone
	elif randf() < 0.2:
		G.xset("weather", "sprinkles")
		morning_notes.append("WEATHER: A SPRINKLE SHOWER today! Rainbow sprinkles are falling all over town.")
	else:
		G.xset("weather", "")
	G.day += 1
	G.nights += 1
	var s2_news := Story2.on_morning()
	if s2_news != "":
		morning_notes.append(s2_news)
	var s3_news := Story3.on_morning()
	if s3_news != "":
		morning_notes.append(s3_news)
	G.shifts_today = 0
	W().rumblers.clear()
	if G.task.get("kind", "") in ["mail", "food", "taxi"]:
		G.task = {}
	if not slept and G.area == "out" and (not G.flag("rumble_over") or G.flag("villain")):
		G.add_jolly(5)
		G.ui.toast("You survived the whole night outside! Night Owl bonus: +5 Jolly", Color("ffe066"))
	W().refresh_npcs()
	W().update_music()
	await G.ui.show_banner("DAY %d" % G.day, "You survived %d night%s!" % [G.nights, "" if G.nights == 1 else "s"], Color("ffe066"), 2.2)
	if L.best_home() in ["mansion", "castle"] and G.car["owned"]:
		G.ui.toast("Your butler fixed and refueled your kart!", Color("7fd8ff"))
	await L.on_morning()
	E.on_morning()
	if morning_notes.size() > 0:
		await G.ui.say("MORNING REPORT", " ".join(PackedStringArray(morning_notes)))
	X.check_stickers()
	if not slept:
		save_now()
		G.ui.toast("Autosaved.", Color("a898c0"))
	if G.nights == 2 and not G.clues.get("bell", false):
		G.ui.toast("People are starting to trust you... Maybe ask around at the Fizzy Pop?", Color("ff8fb0"))
	elif G.nights == 3:
		G.ui.toast("Word is spreading. The Library, the Garage... and the night might have answers.", Color("ff8fb0"))


func sleep_now(place: String) -> void:
	if Net.active and Net.n_players() > 1:
		await G.ui.fade_to(1.0, 0.6)
		var morning: bool = await Net.sleep_until_morning()
		if not morning:
			await G.ui.fade_to(0.0, 0.4)
			G.ui.toast("You got out of bed. Everyone has to sleep to skip the night!", Color("ffe066"))
			return
		G.hp = G.max_hp()
		W().was_night = false
		await on_morning(true)
		save_now()
		await G.ui.fade_to(0.0, 0.6)
		G.ui.toast("Good morning, team! Game saved.", Color("8ef04a"))
		return
	await G.ui.fade_to(1.0, 0.6)
	G.hp = G.max_hp()
	G.clock = float(G.DAY_START)
	W().was_night = false
	if place == "inn":
		W().set_area("inn", Vector2i(9, 4), "down")
	else:
		W().set_area(place, L.home_spot(place), "down")
	await on_morning(true)
	save_now()
	await G.ui.fade_to(0.0, 0.6)
	G.ui.toast("Game saved. HP fully restored!", Color("8ef04a"))


func night_battle(id: String) -> void:
	var r: String = await G.main.fight(id, true)
	if id == "pete":
		if not G.clues.get("pete", false):
			G.clues["pete"] = true
			if r == "friend":
				await say("Sour Patch Pete", "Okay, okay! It's GENERAL GRUMBLECANE! He lives in the old Peppermint Plant, way out east!", "pete")
				await say("Sour Patch Pete", "Every night he rings the bell and hands out candy weapons. He says the city 'needs to remember.' Remember WHAT, though?", "pete")
			else:
				await narrate("You pick up Pete's crumpled note: 'Report to the Peppermint Plant at 9 PM. Bring your sour. -- General Grumblecane'")
			Sfx.play("level")
			await narrate("CLUE FOUND: Pete's Confession! (%d/4 clues)" % G.clue_count())
	if r == "lose":
		await lose_wake("You got a SUGAR CRASH! Everything goes wobbly...")


func lose_wake(msg: String) -> void:
	await narrate(msg)
	await G.ui.fade_to(1.0, 0.8)
	var lost := int(G.coins * 0.2)
	G.coins -= lost
	G.hp = G.max_hp()
	W().driving = false
	var place := "inn"
	if L.best_home() != "":
		place = L.best_home()
	G.clock = float(G.DAY_START)
	W().was_night = false
	if place == "inn":
		W().set_area("inn", Vector2i(9, 4), "down")
	else:
		W().set_area(place, L.home_spot(place), "down")
	await on_morning(true)
	await G.ui.fade_to(0.0, 0.8)
	if place == "inn":
		await say("Nana Nougat", "There you are, sweetie. Somebody found you snoozing on the sidewalk and carried you here. Free of charge, this once.", "nana")
	else:
		await narrate("You wake up safe in your own bed. Phew.")
	if lost > 0:
		await narrate("You dropped %d coins while you were wobbly." % lost)


# ================================================================== BOSS
func boss_encounter() -> void:
	if G.flag("boss_done"):
		if G.flags.get("ending", "") == "friend":
			if E.biz_level("park") > 0:
				await say("General Grumblecane", "WELCOME TO PEPPERMINT THEME PARK! I'm the official mascot! I get to wear a SASH. Best. Job. Ever.", "boss")
				await say("General Grumblecane", "The Peppermint Coaster is opening soon. Probably. I keep eating the tracks.", "boss")
			else:
				await say("General Grumblecane", "Ah, my best friend! Planning tonight's parade route. Want to help? ...Later, then!", "boss")
				await say("General Grumblecane", "Psst. I heard Mr. Bigsby at the bank wants to turn this place into a THEME PARK. I would be an EXCELLENT mascot.", "boss")
		return
	if not G.flag("boss_met"):
		G.set_flag("boss_met")
		await narrate("The plant is full of old festival floats, covered in dust. In the middle stands a VERY tall, VERY striped candy cane in a general's hat.")
		await say("General Grumblecane", "WHO DARES ENTER MY PEPPERMINT PLANT?!", "boss")
		await say("General Grumblecane", "A KID? Ha! I am GENERAL GRUMBLECANE! Every night I ring my bell and send my candy troops to RUMBLE!", "boss")
		await say("General Grumblecane", "Why? WHY?! Because this city FORGOT me! Ten years ago they cancelled Peppermint Day, and nobody even said goodbye!", "boss")
		await say("General Grumblecane", "If they won't celebrate me, then they'll FEAR me! GRRRRUMBLE!", "boss")
	var c: int = await ask("General Grumblecane", "So? Are you here to stop me, kid?", ["Let's do this!", "...Not yet"], "boss")
	if c != 0:
		await say("General Grumblecane", "HA! I knew it! Run along! I'll be right here. Grumbling.", "boss")
		return
	await say("General Grumblecane", "THEN EN GARDE! Prepare to be HOOKED!", "boss")
	await G.ui.fade_to(1.0, 0.3)
	var r: String = await G.main.fight("boss", false)
	if r == "lose":
		await say("General Grumblecane", "HA HA HA! Go home and eat your vegetables, kid!", "boss")
		await lose_wake("You got HOOKED! Everything spins...")
		return
	if r == "flee":
		return
	await ending(r)


func ending(kind: String) -> void:
	G.set_flag("boss_done")
	G.set_flag("rumble_over")
	G.flags["ending"] = kind
	Sfx.play_music("ending")
	var good := G.befriends > G.bonks
	if kind == "friend":
		G.add_jolly(120)
		await say("General Grumblecane", "You... you actually LIKE me? Even after all this rumbling?", "boss")
		await say("General Grumblecane", "*sniff* Nobody has said nice things to me in ten years. I'm not crying. Candy canes don't cry. It's just... sticky.", "boss")
		await say("General Grumblecane", "No more Rumble. Instead... a PARADE! Every night! With music, and floats, and STRIPES!", "boss")
		await G.main.credits([
			"THE CANDY RUMBLE IS OVER!",
			"",
			"From that night on, Sprinkleton had a parade every evening.",
			"General Grumblecane led it, waving his hat, grinning ear to hook.",
			"",
			"Mayor Mallow brought back Peppermint Day. Forever.",
			"The rumblers became dancers. Mostly. Larry still trips a lot.",
			"",
			("Everyone in town knew your name: %s, the kindest kid in Sprinkleton." % G.player_name) if good else ("Everyone in town knew your name: %s, the kid who saved Sprinkleton." % G.player_name),
			"",
			("BEST FRIEND ENDING  (Befriended %d, Bonked %d)" % [G.befriends, G.bonks]) if good else ("PARADE ENDING  (Befriended %d, Bonked %d)" % [G.befriends, G.bonks]),
		])
	else:
		G.add_jolly(80)
		await say("General Grumblecane", "Ow ow ow... Fine! FINE! You win, kid! No more Rumble!", "boss")
		await say("General Grumblecane", "I'll just... go sit in the corner. In my empty plant. Alone. As usual.", "boss")
		await G.main.credits([
			"THE CANDY RUMBLE IS OVER!",
			"",
			"The bell never rang again.",
			"Nights in Sprinkleton were quiet. Very, very quiet.",
			"",
			"General Grumblecane stayed in his empty plant.",
			"Sometimes, people swear they can hear him grumbling.",
			"",
			("The city threw you a party. But they stood a little far away from you..." if G.nervous() else "The city threw you a big party. You're a hero!"),
			"",
			("Maybe next time, try making a friend?  (Befriended %d, Bonked %d)" % [G.befriends, G.bonks]),
			"",
			"BONK ENDING",
		])
	var d: Vector2i = W().building_door("plant")
	W().set_area("out", Vector2i(d.x, d.y + 1), "down")
	W().update_music()
	await G.ui.fade_to(0.0, 0.6)
	if not G.life_mode():
		await L.start_life()
	save_now()
