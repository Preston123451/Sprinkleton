extends Node
## v1.2 story, ACT 4 "THE STAR KID" + the space program + everyone in the new land.  Autoload "Story3".
##   After the Candy Rumble ends, a shooting star crashes in Starfall Heights. Inside: Nova, a kid from the
##   Candy Moon. Fix her star pod (Star Core from the sunken galleon, Comet Fin from the Jungle Temple,
##   Nav Chip from Professor Orbit), and she flies home... then Captain Cavity's space pirates attack the moon.
##   To follow her you need a Space License (25,000), a spaceship (250,000) and a Launch Pass (500,000).
## Progress is the flag "s3".

const SHIPS := {
	"skipper": {"name": "Star Skipper", "price": 250000, "speed": 170.0, "desc": "A zippy little rocket. Room for one kid and a lot of snacks."},
	"gumball": {"name": "Galaxy Gumball", "price": 600000, "speed": 240.0, "desc": "A giant gumball-machine rocket. The FASTEST thing in the galaxy."},
}
const SHIP_ORDER := ["skipper", "gumball"]
const LICENSE_PRICE := 25000
const PASS_PRICE := 500000
const PEARL_PRICE := 250
const MOON_ROCK_PRICE := 600
const GEM_PRICE := 400


func step() -> int:
	return int(G.flags.get("s3", 0))


func set_step(n: int) -> void:
	G.flags["s3"] = n


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func parts() -> int:
	var n := 0
	for it in ["star_core", "comet_fin", "nav_chip"]:
		if G.has_item(it) or G.flag("s3_gave_" + it):
			n += 1
	return n


func objective() -> String:
	match step():
		1:
			return "A shooting star crashed in Starfall Heights (the far north-east)! Go take a look."
		2:
			if parts() >= 3:
				return "You have all 3 parts! Bring them to Nova at the crash site in Starfall Heights."
			return "Fix Nova's star pod (%d/3): Star Core %s (sunken galleon, Sugar Deep), Comet Fin %s (Jungle Temple), Nav Chip %s (Professor Orbit, Space Academy)." % [
				parts(), _tick("star_core"), _tick("comet_fin"), _tick("nav_chip")]
		4:
			return "Follow Nova to the Candy Moon! Space License %s (Space Academy), a spaceship %s (Cosmo's Rockets), Launch Pass %s (Space Center)." % [
				"✓" if has_license() else "✗", "✓" if ship_model() != "" else "✗", "✓" if G.flag("space_pass") else "✗"]
		5:
			return "Stop Captain Cavity at the Sugar Reactor (top right of the Candy Moon)!"
	return ""


func _tick(it: String) -> String:
	return "✓" if (G.has_item(it) or G.flag("s3_gave_" + it)) else "✗"


func has_license() -> bool:
	return G.flag("space_license")


func ship_model() -> String:
	var s := str(G.xget("ship", ""))
	return s if SHIPS.has(s) else ""


func ships_owned() -> Array:
	return G.xget("ships", [])


func ship_speed() -> float:
	var s := ship_model()
	return float(SHIPS[s]["speed"]) if s != "" else 150.0


func can_launch() -> bool:
	return has_license() and ship_model() != "" and G.flag("space_pass")


## Morning news (called from S.on_morning). Returns a line for the news, or "".
func on_morning() -> String:
	if step() == 0 and G.flag("boss_done") and G.day >= 2:
		set_step(1)
		return "BREAKING NEWS: A shooting star CRASHED in Starfall Heights last night! Folks say it's still glowing..."
	if step() >= 7 and not G.flag("star_news"):
		G.set_flag("star_news")
		return "SPRINKLE TIMES: 'LOCAL KID SAVES THE MOON!' Sprinkleton throws a parade. Nova waves from the Candy Moon every night."
	if G.flag("boss_done") and not G.flag("victory_gift") and not G.flag("victory_news"):
		G.set_flag("victory_news")
		return "Gina Gears says: 'HERO! Come to the Turbo Taffy Garage. I've got a FREE car with your name on it!'"
	if not G.flag("bigmap_news"):
		G.set_flag("bigmap_news")
		return "BIG NEWS: Sprinkleton got BIGGER! New roads lead to Starfall Heights and the Sugar Coast (east) and the Gummy Jungle (south)."
	return ""


func npc_visible(id: String) -> bool:
	match id:
		"nova":
			return step() >= 1 and step() <= 3
		"nova_moon":
			return step() >= 4
		"kraken":
			return not G.flag("kraken_done")
		"golem":
			return not G.flag("golem_done")
		"cavity":
			return step() < 7 or G.flag("cavity_friend")
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"nova":
			return step() == 1 or (step() == 2 and parts() >= 3)
		"orbit":
			return (step() == 2 and not G.has_item("nav_chip") and not G.flag("s3_gave_nav_chip")) or not has_license() and not G.flag("orbit_met")
		"vega":
			return not G.flag("vega_met")
		"cosmo":
			return not G.flag("cosmo_met")
		"dee":
			return not G.has_item("scuba")
		"pith":
			return not G.flag("pith_met")
		"queen":
			return not G.flag("queen_done") and int(G.items.get("pearl", 0)) >= 5
		"nova_moon":
			return step() == 5 and not G.flag("nova_moon_met")
		"cavity":
			return step() == 5
	return false


# ================================================================== talk
func talk(id: String) -> bool:
	match id:
		"nova": await t_nova()
		"nova_moon": await t_nova_moon()
		"vega": await t_vega()
		"tech": await say("Mission Tech", ["T-minus... uh, whenever you're ready!", "I check the rockets. They're all rocket-shaped. Good sign.", "Space is big. Like, REALLY big. Bring snacks."].pick_random(), "kid3")
		"orbit": await t_orbit()
		"cadet": await say("Cadet Pip", ["I'm going to be an astronaut! Or a dentist. Space dentist!", "Professor Orbit's exam is HARD. I studied the Candy Moon for a WEEK.", "Did you know the Candy Moon is made of nougat? It's on the test!"].pick_random(), "kid1")
		"cosmo": await t_cosmo()
		"ada": await t_ada()
		"stargazer": await say("Stargazer Stella", ["See that bright dot? That's the Candy Moon. Somebody LIVES up there, I swear.", "Starfall Heights has the best sky in Sprinkleton. Shooting stars every night!", "I made a wish on a shooting star once. I wished for MORE shooting stars."].pick_random(), "hiker")
		"dee": await t_dee()
		"keeper": await t_keeper()
		"salty": await t_salty()
		"marlin": await t_marlin()
		"surfer": await say("Surfer Sandy", ["Duuude. The soda waves are GNARLY today. Fizzy AND tubular.", "Watch out for jellies when you dive. Unless you're a jelly. Then, like, you're home.", "The Dive Shop rents scuba gear! The Sugar Deep is, like, totally deep."].pick_random(), "surfer")
		"beachkid": await say("Beach Kid", ["I built a sandcastle! It's made of brown sugar. The seagulls ate it.", "There's a SHIPWRECK down there! My big brother saw a tentacle!", "Taffy from Salty Sal's is the BEST. It's stretchy AND salty!"].pick_random(), "kid2")
		"pith": await t_pith()
		"monkey": await t_monkey()
		"kiki": await t_kiki()
		"bongo": await t_bongo()
		"queen": await t_queen()
		"pearl": await t_pearl()
		"shelly": await say("Old Shelly", ["*slowly* Ohhh... hello, young one. I've lived in the Sugar Deep for 300 years...", "*slowly* The galleon sank when I was just a baby turtle. The captain loved shiny things...", "*slowly* Kraken Jr. isn't mean... he just REALLY likes treasure... and hugs..."].pick_random(), "pet_turtle")
		"diver": await say("Diver Dan", ["Bubble tip: chests down here refill EVERY morning. Don't ask me how.", "Licorice Eels hide in the kelp. Soda Jellies just float around fizzing.", "If your air gets low, swim back up the bubble column at the top!"].pick_random(), "lifeguard")
		"kraken": await t_kraken()
		"golem": await t_golem()
		"comet": await t_comet()
		"lulu": await t_lulu()
		"gem": await t_gem()
		"cavity": await t_cavity()
		"butler": await Hm.talk_butler()
		_:
			return false
	return true


# ---------------------------------------------------------------- Nova + the main story
func t_nova() -> void:
	var look := "nova"
	if step() == 1:
		await narrate("In the middle of the glowing crater sits a little silver star pod... and a kid with sparkly silver hair, rubbing her head.")
		await say("Nova", "Ow ow ow... Oh! Hi! I'm Nova. I'm from the CANDY MOON. I was racing comets and... I kind of crashed.", look)
		await say("Nova", "My star pod is broken. The Star Core fell out when I zoomed over the ocean... the Comet Fin flew off over a jungle... and my Nav Chip got fried.", look)
		await say("Nova", "Without them I can't get home! Mom is going to be SO worried. Can you help me? Please?", look)
		var c: int = await ask("Nova", "Will you help me find the parts?", ["Of course!", "Do I get to see the pod?"], look)
		if c == 1:
			await say("Nova", "Sure! It's a little dented. Okay, a LOT dented. But it's the fastest pod on the moon!", look)
		set_step(2)
		G.add_jolly(5)
		await say("Nova", "Thank you!! The Star Core probably sank in the Sugar Deep. You'll need scuba gear from the Dive Shop on the Sugar Coast.", look)
		await say("Nova", "The Comet Fin went toward the Gummy Jungle, way down south. And a Nav Chip... maybe somebody at the Space Academy has one?", look)
		G.ui.toast("NEW STORY: The Star Kid! (Check your Journal.)", Color("ffe066"))
		return
	if step() == 2:
		var gave := 0
		for it in ["star_core", "comet_fin", "nav_chip"]:
			if G.has_item(it):
				G.use_item(it)
				G.set_flag("s3_gave_" + it)
				gave += 1
		if gave > 0:
			Sfx.play("select")
			await say("Nova", "You found %s! *click* It fits perfectly!" % ("a part" if gave == 1 else "%d parts" % gave), look)
		if parts() < 3:
			await say("Nova", "Still missing: %s." % _missing(), look)
			return
		# all three!
		await say("Nova", "That's ALL of them!! Star Core, Comet Fin, Nav Chip... the pod is FIXED!", look)
		await narrate("The star pod hums, glows, and lifts off the ground. Nova climbs in and waves.")
		await say("Nova", "You're the best friend I've ever had. Ever. In the whole galaxy. Here, take this!", look)
		G.coins += 10000
		G.add_jolly(40)
		Sfx.play("level")
		await say("Nova", "...Wait. My pod's radio is beeping. 'CANDY MOON UNDER ATTACK... CAPTAIN CAVITY... SPACE PIRATES...' OH NO!", look)
		await say("Nova", "I have to go home and help! If you can ever get to space... come find me on the Candy Moon! The Space Center can tell you how!", look)
		await narrate("WHOOOOSH! Nova's star pod streaks up into the sky and becomes a tiny twinkling dot. (+10,000 coins!)")
		set_step(4)
		G.world.refresh_npcs()
		await G.ui.show_banner("TO SPACE!", "Get a Space License, a spaceship and a Launch Pass to follow Nova.", Color("7fd8ff"), 3.5)
		X.check_stickers()


func _missing() -> String:
	var out := []
	if not G.flag("s3_gave_star_core"):
		out.append("the Star Core (sunken galleon, Sugar Deep)")
	if not G.flag("s3_gave_comet_fin"):
		out.append("the Comet Fin (Jungle Temple)")
	if not G.flag("s3_gave_nav_chip"):
		out.append("the Nav Chip (Professor Orbit)")
	return ", ".join(PackedStringArray(out))


func on_land(planet: String) -> void:
	if planet == "moon" and step() == 4:
		set_step(5)
		G.world.refresh_npcs()
		await say("Nova", "YOU CAME!! You actually came to SPACE! For ME!", "nova")
		await say("Nova", "We need help. Captain Cavity and his space pirates took over the Sugar Reactor. It keeps the whole moon sweet! Without it, everything goes sugar-free.", "nova")
		await say("Nova", "He's at the reactor, top right of the moon. Please be careful. His candy-cane hook is REALLY pointy.", "nova")
		G.set_flag("nova_moon_met")


func t_nova_moon() -> void:
	var look := "nova"
	match step():
		5:
			await say("Nova", "Captain Cavity is at the Sugar Reactor (top right)! Moon Cheese from Luna Lou heals you all the way, if you need it!", look)
		7:
			await say("Nova", ["You're a SPACE HERO now! The whole moon is talking about you.", "Come visit anytime! I'll race you around the asteroid belt.", "Mom says thank you. She made you a moon pie. It's... very big."].pick_random(), look)
		_:
			await say("Nova", "Welcome to the Candy Moon!", look)


func t_cavity() -> void:
	var look := "cavity"
	if step() >= 7:
		if G.flag("cavity_friend"):
			await say("Captain Cavity", ["I brush THREE times a day now. HAR! ...Minty!", "The pirates are dentists now. Space dentists. We're very busy.", "Thanks for the toothbrush, matey. Best treasure I ever got."].pick_random(), look)
		return
	if step() < 5:
		await say("Captain Cavity", "HAR! Who are YOU? Go away, I'm busy being EVIL.", look)
		return
	await say("Captain Cavity", "HAR HAR! A little Sprinkleton kid, all the way up on MY moon?", look)
	await say("Captain Cavity", "I've got the Sugar Reactor now! I'll pump ALL the sugar in the galaxy into my ship, and nobody will ever brush their teeth again!", look)
	var c: int = await ask("Captain Cavity", "Ready to walk the plank, kid?", ["Let's go, Captain!", "...One sec"], look)
	if c != 0:
		await say("Captain Cavity", "HAR! Take yer time. I'm not going anywhere. I'm SO comfy on this reactor.", look)
		return
	var r: String = await G.main.fight("cavity", false)
	if r == "lose":
		await S.lose_wake("Captain Cavity's sugar-blaster sends you rocketing all the way back home!")
		return
	if r == "flee":
		return
	if r == "friend":
		G.set_flag("cavity_friend")
		await say("Captain Cavity", "...My teeth hurt SO much. All the time. That's why I'm so grumpy. Is that... a TOOTHBRUSH? For ME?", look)
		await say("Captain Cavity", "*brush brush brush* ...OH. Oh, that's MINTY. I feel AMAZING. Pirates! Give back the reactor! We're going straight!", look)
	else:
		await say("Captain Cavity", "ARRGH! Beaten by a KID! In SPACE! Fine, fine! Pirates, back to the ship! We'll find some other moon to... uh... visit nicely.", look)
	await _space_hero()


func _space_hero() -> void:
	set_step(7)
	G.coins += 100000
	G.add_jolly(150)
	G.add_item("star_badge")
	Sfx.play_music("ending")
	await G.ui.show_banner("THE CANDY MOON IS SAVED!", "You're a SPACE HERO! (+100,000 coins, Star Hero Badge)", Color("ffe066"), 4.0)
	await say("Nova", "YOU DID IT! The reactor's glowing again! The whole moon is sweet again!", "nova")
	await say("Nova", "You're officially a Star Hero of the Candy Moon. Here's your badge! Come back and visit, okay? Promise?", "nova")
	X.check_stickers()
	G.world.refresh_npcs()
	G.world.update_music()


# ---------------------------------------------------------------- space program
func t_vega() -> void:
	var look := "astro"
	if not G.flag("vega_met"):
		G.set_flag("vega_met")
		await say("Director Vega", "Welcome to the Sprinkleton Space Center! I'm Director Vega. We send brave kids to SPACE.", look)
		await say("Director Vega", "To launch, you need three things: a Space License from Professor Orbit, a spaceship from Cosmo's Rockets, and a Launch Pass from me.", look)
	while true:
		var opts := ["Buy a Launch Pass (%s)" % G.fmt(PASS_PRICE) if not G.flag("space_pass") else "Launch Pass: OWNED", "Launch now!", "What's up there?", "Bye"]
		var c: int = await ask("Director Vega", "Your checklist: License %s  Ship %s  Pass %s" % ["✓" if has_license() else "✗", "✓" if ship_model() != "" else "✗", "✓" if G.flag("space_pass") else "✗"], opts, look)
		match c:
			0:
				if G.flag("space_pass"):
					await say("Director Vega", "You've already got one! It never expires.", look)
				elif S.pay(PASS_PRICE):
					G.set_flag("space_pass")
					Sfx.play("level")
					await say("Director Vega", "Congratulations! A Launch Pass, good for unlimited launches, forever. Space is OPEN for you!", look)
					X.check_stickers()
				else:
					await say("Director Vega", "A Launch Pass is %s coins. Rockets need a LOT of rocket fuel. (Tip: the stock market at Gumdrop Bank, businesses, and Planet Jawbreaker's crystals... once you're up there.)" % G.fmt(PASS_PRICE), look)
			1:
				await launch()
				if G.area != "spacecenter":
					return
			2:
				await say("Director Vega", ["The CANDY MOON: nougat craters, a moon base, and very friendly moon folk.", "PLANET JAWBREAKER: covered in crystals worth a fortune. Bring a Space Pick!", "The asteroid belt between them is pretty, but don't bump into the rocks."].pick_random(), look)
			_:
				return


## Called from the launch pad (outdoors) or by Director Vega.
func launch() -> void:
	if not has_license():
		await narrate("A speaker crackles: 'NO LICENSE, NO LAUNCH! Get your Space License at the Space Academy.'")
		return
	if ship_model() == "":
		await narrate("There's no rocket on the launch pad. (Cosmo's Rockets sells spaceships!)")
		return
	if not G.flag("space_pass"):
		await narrate("A speaker crackles: 'Launch Pass required! See Director Vega inside the Space Center.'")
		return
	var c: int = await ask("", "Your %s is fueled and ready on the pad. LAUNCH?" % SHIPS[ship_model()]["name"], ["3... 2... 1... LIFTOFF!", "Not yet"])
	if c != 0:
		return
	for n in ["3", "2", "1"]:
		Sfx.play("blip")
		await G.ui.show_banner(n, "", Color("ffe066"), 0.6)
	Sfx.play("jump")
	await G.ui.show_banner("LIFTOFF!", "", Color("ff8f6a"), 0.8)
	await Zn.enter_zone("orbit")
	if not G.flag("first_launch"):
		G.set_flag("first_launch")
		await narrate("You're in SPACE! Fly to a planet's glowing landing pad and press A to land. Hold B for a speed boost.")


func t_orbit() -> void:
	var look := "doc"
	if not G.flag("orbit_met"):
		G.set_flag("orbit_met")
		await say("Professor Orbit", "Ahh, a young space-cadet! I am Professor Orbit. I teach everything about the stars, the planets, and the Candy Moon.", look)
	if step() == 2 and not G.has_item("nav_chip") and not G.flag("s3_gave_nav_chip"):
		await say("Professor Orbit", "A Nav Chip? For a STAR POD? From the CANDY MOON?! Oh my stars. I have one... but only for someone who knows their space facts.", look)
		if await _quiz(3, false):
			G.add_item("nav_chip")
			Sfx.play("level")
			await say("Professor Orbit", "Splendid! Here's the Nav Chip. It knows the way to the Candy Moon. Give your friend my regards!", look)
			X.check_stickers()
		else:
			await say("Professor Orbit", "Not quite! Study up and try again. (Hint: ask around Starfall Heights. Astronomer Ada at the Observatory knows a lot!)", look)
		return
	var opts := ["Space License (%s)" % G.fmt(LICENSE_PRICE) if not has_license() else "Space License: EARNED", "Teach me about space", "Bye"]
	var c: int = await ask("Professor Orbit", "What can I do for you?", opts, look)
	match c:
		0:
			if has_license():
				await say("Professor Orbit", "You're already licensed! Fly safe out there.", look)
				return
			if not G.flag("license_paid"):
				var c2: int = await ask("Professor Orbit", "The Space License course costs %s coins: flight lessons, a spacesuit, and the final exam. You can retake the exam for free." % G.fmt(LICENSE_PRICE), ["Sign me up!", "Not now"], look)
				if c2 != 0:
					return
				if not S.pay(LICENSE_PRICE):
					await say("Professor Orbit", "The course is %s coins. Come back when you've saved up!" % G.fmt(LICENSE_PRICE), look)
					return
				G.set_flag("license_paid")
				await narrate("You learn to fly a rocket simulator, float in the zero-gravity room, and try on a spacesuit. It fits!")
			await say("Professor Orbit", "Now, the FINAL EXAM. Three questions!", look)
			if await _quiz(3, true):
				G.set_flag("space_license")
				Sfx.play("level")
				await G.ui.show_banner("SPACE LICENSE EARNED!", "You can fly spaceships now!", Color("ffe066"), 3.0)
				X.check_stickers()
			else:
				await say("Professor Orbit", "Oh dear, not quite. You can retake it any time, free!", look)
		1:
			await say("Professor Orbit", QUIZ.pick_random()[3], look)


const QUIZ := [
	["What is the Candy Moon made of?", ["Nougat", "Broccoli", "Socks"], 0, "The Candy Moon is made of nougat! The craters are where somebody took bites."],
	["What do you need to breathe in space?", ["A space helmet", "A bigger nose", "Bubblegum"], 0, "In space there's no air, so you always wear a helmet. Even for snacks."],
	["Which is the biggest planet you can see from Sprinkleton?", ["Planet Jawbreaker", "Planet Pebble", "The Sun Cookie"], 0, "Planet Jawbreaker is HUGE and covered in crystals. Bring a Space Pick!"],
	["What's between the Candy Moon and Planet Jawbreaker?", ["An asteroid belt", "A giant sofa", "A swimming pool"], 0, "An asteroid belt! Big chunks of rock candy floating in space."],
	["What should you do before a launch?", ["Count down: 3, 2, 1!", "Take a nap", "Eat 40 tacos"], 0, "Always count down! It's tradition. And very exciting."],
	["Why do things float in space?", ["There's barely any gravity", "They're scared", "Magic sprinkles"], 0, "Far from big planets, gravity is very weak, so everything floats!"],
	["What do shooting stars REALLY look like up close?", ["Space rocks burning up", "Flying puppies", "Lost socks"], 0, "Shooting stars are little space rocks that glow as they zoom through the air."],
]


func _quiz(n: int, harder: bool) -> bool:
	var qs := QUIZ.duplicate()
	qs.shuffle()
	var right := 0
	for i in n:
		var q: Array = qs[i]
		var opts: Array = (q[1] as Array).duplicate()
		var answer: String = opts[q[2]]
		opts.shuffle()
		var c: int = await ask("Professor Orbit", "Question %d: %s" % [i + 1, q[0]], opts, "doc")
		if c >= 0 and opts[c] == answer:
			right += 1
			Sfx.play("select")
		else:
			Sfx.play("wrong")
			await say("Professor Orbit", "Hmm, no. " + str(q[3]), "doc")
	var need := n if harder else n - 1
	await say("Professor Orbit", "You got %d out of %d right!" % [right, n], "doc")
	return right >= need


func t_cosmo() -> void:
	var look := "astro"
	if not G.flag("cosmo_met"):
		G.set_flag("cosmo_met")
		await say("Cosmo Sparks", "WELCOME to Cosmo's Rockets! Every rocket here is hand-built, space-tested and 100% sprinkle-powered!", look)
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in SHIP_ORDER:
			opts.append(SHIPS[id]["name"])
			right.append("FLYING" if ship_model() == id else ("OWNED" if id in ships_owned() else "©" + G.fmt(int(SHIPS[id]["price"]))))
			descs.append(str(SHIPS[id]["desc"]))
		opts.append("Leave")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("COSMO'S ROCKETS   (©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= SHIP_ORDER.size():
			return
		var id: String = SHIP_ORDER[i]
		if id in ships_owned():
			G.xset("ship", id)
			await say("Cosmo Sparks", "The %s is on the launch pad, ready to fly!" % SHIPS[id]["name"], look)
			continue
		var cost := int(SHIPS[id]["price"])
		var c: int = await ask("Cosmo Sparks", "The %s for %s coins? %s" % [SHIPS[id]["name"], G.fmt(cost), SHIPS[id]["desc"]], ["Buy it!", "Not yet"], look)
		if c != 0:
			continue
		if not S.pay(cost):
			await say("Cosmo Sparks", "That's %s coins, space cadet! Keep saving!" % G.fmt(cost), look)
			continue
		var owned: Array = ships_owned()
		owned.append(id)
		G.xset("ships", owned)
		G.xset("ship", id)
		Sfx.play("level")
		await say("Cosmo Sparks", "SOLD! I'll roll the %s onto the launch pad next to the Space Center. %s" % [SHIPS[id]["name"], "" if has_license() else "(You'll need a Space License to fly it!)"], look)
		X.check_stickers()


func t_ada() -> void:
	await say("Astronomer Ada", ["Through this telescope you can see the Candy Moon's craters. Some are shaped like gummy bears!", "Planet Jawbreaker is covered in crystals. Miners get rich up there!", "Every night, shooting stars fall over Starfall Heights. Once, one even had a kid in it!" if step() >= 2 else "I've been seeing strange lights near the crater. Something fell from the sky...", "Professor Orbit's questions? The Candy Moon is made of NOUGAT. Trust me."].pick_random(), "pages")


# ---------------------------------------------------------------- Sugar Coast
func t_dee() -> void:
	var look := "lifeguard"
	if not G.flag("dee_met"):
		G.set_flag("dee_met")
		await say("Diver Dee", "Ahoy! Welcome to the Dive Shop! Under the Soda Sea is the SUGAR DEEP: coral, mer-folk, treasure, and an old sunken galleon!", look)
	while true:
		var opts := ["Scuba Gear (1,500)" if not G.has_item("scuba") else "Scuba Gear: OWNED", "Big Air Tank (6,000)" if not G.has_item("big_tank") else "Big Air Tank: OWNED", "Take me diving!", "Diving tips", "Bye"]
		var c: int = await ask("Diver Dee", "What'll it be?", opts, look)
		match c:
			0:
				if G.has_item("scuba"):
					await say("Diver Dee", "You've already got gear! Go get wet!", look)
				elif S.pay(G.price(1500)):
					G.add_item("scuba")
					Sfx.play("level")
					await say("Diver Dee", "Mask, flippers, air tank! Dive from the buoy at the end of the pier, or I can boat you out right now.", look)
				else:
					await say("Diver Dee", "Scuba gear is 1,500 coins, kiddo.", look)
			1:
				if G.has_item("big_tank"):
					await say("Diver Dee", "You've already got the big one!", look)
				elif S.pay(G.price(6000)):
					G.add_item("big_tank")
					Sfx.play("level")
					await say("Diver Dee", "The Big Air Tank! Twice as much air. Explore longer!", look)
				else:
					await say("Diver Dee", "The Big Tank is 6,000 coins.", look)
			2:
				if not G.has_item("scuba"):
					await say("Diver Dee", "You need scuba gear first!", look)
				else:
					Zn.in_sub = false
					await Zn.enter_zone("reef", Vector2i(-1, -1), {"kind": "pier"})
					return
			3:
				await say("Diver Dee", ["Watch your AIR bar. When it runs out, you shoot back up!", "The bubble column at the top of the reef takes you back up.", "Treasure chests on the sea floor refill every morning.", "Got a submarine? Dive anywhere on the water with it, and stay down as long as you like!", "Kraken Jr. lives in the galleon. He LOVES shiny things."].pick_random(), look)
			_:
				return


func t_keeper() -> void:
	await say("Keeper Barnaby", ["Forty years I've kept this light. Ships see it from all the way across the Soda Sea.", "The old galleon? The 'Sweet Tooth'. Sank 300 years ago with a chest of star-shaped gold.", "Every full moon, the mer-folk sing under the waves. You can hear it from up here.", "Something fell from the sky and splashed into the Soda Sea not long ago. A glowing something..."].pick_random(), "finn")


func t_salty() -> void:
	var stock := ["saltwater_taffy", "fizz_cola", "candy_floss", "mer_bubble"]
	while true:
		var opts := []
		var right := []
		for id in stock:
			opts.append(Data.ITEMS[id]["name"])
			right.append("©%d" % G.price(int(Data.ITEMS[id]["price"])))
		opts.append("Leave")
		right.append("")
		var i = await G.ui.menu("SALTWATER TAFFY   (©%s)" % G.fmt(G.coins), opts, right)
		if i < 0 or i >= stock.size():
			return
		var cost := G.price(int(Data.ITEMS[stock[i]]["price"]))
		if S.pay(cost):
			G.add_item(stock[i])
			G.ui.toast("Bought %s!" % Data.ITEMS[stock[i]]["name"], Color("8ef04a"))
		else:
			G.ui.toast("Not enough coins!", Color("ff8f6a"))


func t_marlin() -> void:
	var n: int = G.xdict("fish_caught").size()
	await say("Curator Marlin", "Welcome to the Soda Sea Aquarium! You've caught %d kinds of fish. %s" % [n, "Amazing! You're a real fish expert!" if n >= 8 else "Keep fishing and come tell me about it!"], "doc")
	if n >= 8 and not G.flag("marlin_prize"):
		G.set_flag("marlin_prize")
		G.coins += 3000
		Sfx.play("level")
		await say("Curator Marlin", "For such a fishy friend, take this reward from the aquarium. (+3,000 coins!)", "doc")


# ---------------------------------------------------------------- the Sugar Deep
func t_queen() -> void:
	var look := "mer_queen"
	if G.flag("queen_done"):
		await say("Queen Coralia", ["My crown sparkles thanks to you, little land-friend.", "Merville is always open to you. Swim with joy!"].pick_random(), look)
		return
	if not G.flag("queen_met"):
		G.set_flag("queen_met")
		await say("Queen Coralia", "A land-kid in the Sugar Deep! Welcome to Merville. I am Queen Coralia.", look)
		await say("Queen Coralia", "My crown lost its five Soda Pearls in a storm. If you find five pearls on the sea floor, I'd reward you royally!", look)
		return
	if int(G.items.get("pearl", 0)) >= 5:
		var c: int = await ask("Queen Coralia", "You found five pearls! Will you give them to me for my crown?", ["Here you go!", "Not yet"], look)
		if c == 0:
			G.items["pearl"] = int(G.items["pearl"]) - 5
			G.set_flag("queen_done")
			G.coins += 8000
			G.add_jolly(30)
			Sfx.play("level")
			await say("Queen Coralia", "My crown shines again! You are now a Friend of Merville. Take this royal treasure! (+8,000 coins!)", look)
			X.check_stickers()
	else:
		await say("Queen Coralia", "I still need five Soda Pearls. You have %d. They sparkle on the sea floor!" % int(G.items.get("pearl", 0)), look)


func t_pearl() -> void:
	var look := "mer"
	var n := int(G.items.get("pearl", 0))
	var opts := ["Sell all my pearls (%d x %d)" % [n, PEARL_PRICE], "Buy a Mer-Bubble (40)", "Bye"]
	var c: int = await ask("Pearl", "Pearls for coins, coins for bubbles! What'll it be, land-kid?", opts, look)
	match c:
		0:
			if n <= 0:
				await say("Pearl", "No pearls? Look for sparkles on the sea floor!", look)
			else:
				G.items["pearl"] = 0
				G.coins += n * PEARL_PRICE
				Sfx.play("coin")
				await say("Pearl", "Ooh, shiny! Here's %s coins!" % G.fmt(n * PEARL_PRICE), look)
		1:
			if S.pay(G.price(40)):
				G.add_item("mer_bubble")
				await say("Pearl", "One Mer-Bubble! Pop it in a battle for a bubble shield.", look)


func t_kraken() -> void:
	var look := "kraken"
	await narrate("A HUGE gummy octopus is curled up asleep around a golden, star-shaped chest. ZZZ...")
	var c: int = await ask("", "Wake up Kraken Jr.?", ["Poke it", "Tiptoe away"])
	if c != 0:
		return
	var r: String = await G.main.fight("kraken", false)
	if r == "lose":
		Zn.in_sub = false
		await S.lose_wake("Kraken Jr. gives you a giant squishy squeeze... and you wake up somewhere else!")
		return
	if r == "flee":
		return
	G.set_flag("kraken_done")
	if r == "friend":
		await say("Kraken Jr.", "...You sing nice. And you gave me a shiny. Okay. You can have the star chest. I have LOTS of shinies.", look)
	else:
		await say("Kraken Jr.", "WAAAH! Okay okay! Take the star chest! I'm going to tell my MOM!", look)
	G.coins += 1000
	G.world.refresh_npcs()


func t_golem() -> void:
	var look := "golem"
	await say("Gumdrop Golem", "*GRRRNK* ...A VISITOR. NONE... SHALL... TOUCH... THE CHEST.", look)
	var c: int = await ask("", "Face the Gumdrop Golem?", ["Let's do this!", "Back away slowly"])
	if c != 0:
		return
	var r: String = await G.main.fight("golem", false)
	if r == "lose":
		await S.lose_wake("The Gumdrop Golem gently but firmly carries you out of the temple... and all the way home.")
		return
	if r == "flee":
		return
	G.set_flag("golem_done")
	if r == "friend":
		await say("Gumdrop Golem", "...You said please. In 1,000 years, nobody said please. You may take the chest, polite one.", look)
	else:
		await say("Gumdrop Golem", "*crumble*... Very... well... the chest... is yours...", look)
	G.world.refresh_npcs()


## Story chests in zones. Returns true if this chest is a story chest.
func chest(area: String, tp: Vector2i) -> bool:
	if area == "wreck" and tp == Vector2i(30, 3):
		if not G.flag("kraken_done"):
			await narrate("A golden, star-shaped chest. Kraken Jr. is curled around it, snoring. One tentacle slaps your hand away. Not yet!")
			return true
		if step() >= 2 and not G.has_item("star_core") and not G.flag("s3_gave_star_core"):
			G.add_item("star_core")
			Sfx.play("level")
			await G.ui.show_banner("STAR CORE!", "It's warm and humming. Nova will be SO happy.", Color("ffe066"), 3.0)
			X.check_stickers()
			return true
		if not G.flag("star_chest_gold"):
			G.set_flag("star_chest_gold")
			G.coins += 15000
			Sfx.play("level")
			await narrate("The star-shaped chest is full of star-shaped gold! +15,000 coins!")
			return true
		await narrate("The star-shaped chest is empty now. Kraken Jr. put a seashell in it. Aww.")
		return true
	if area == "temple" and tp == Vector2i(16, 3):
		if not G.flag("golem_done"):
			await narrate("The Gumdrop Golem stands in front of the chest. You can't reach it!")
			return true
		if step() >= 2 and not G.has_item("comet_fin") and not G.flag("s3_gave_comet_fin"):
			G.add_item("comet_fin")
			Sfx.play("level")
			await G.ui.show_banner("COMET FIN!", "A sparkly fin from Nova's star pod!", Color("ffe066"), 3.0)
			X.check_stickers()
			return true
		if not G.flag("temple_gold"):
			G.set_flag("temple_gold")
			G.coins += 12000
			Sfx.play("level")
			await narrate("The ancient chest is full of golden gumdrop idols! +12,000 coins!")
			return true
		await narrate("The ancient chest is empty. Somebody carved 'NOVA WAS HERE' inside. Ha!")
		return true
	return false


# ---------------------------------------------------------------- Gummy Jungle
func t_pith() -> void:
	var look := "explorer"
	if not G.flag("pith_met"):
		G.set_flag("pith_met")
		await say("Professor Pith", "Ah! A fellow explorer! Professor Pith, adventurer and part-time snack scientist. That temple is 1,000 years old!", look)
	await say("Professor Pith", "Inside are three levers: SUN, STAR and MOON. The old jungle rhyme says how to open the inner gate:", look)
	await say("Professor Pith", "'FIRST the MOON, then the SUN... the STAR is last, and you are done!'", look)
	await say("Professor Pith", ["A Gumdrop Golem guards the inner room, they say. Be polite. VERY polite.", "Jungle gems sparkle in the vines. Bongo at the Banana Hut buys them!", "I once saw a shooting star land in this jungle... a shiny fin was sticking out of the temple roof!"].pick_random(), look)


func t_monkey() -> void:
	if int(G.xget("monkey_day", -1)) != G.day:
		G.xset("monkey_day", G.day)
		G.add_item("banana_taffy")
		await narrate("The Gummy Monkey hands you a Banana Taffy, then does a backflip. (+1 Banana Taffy)")
	else:
		await narrate(["The Gummy Monkey is swinging upside down and giggling.", "The Gummy Monkey tries to take your hat. Cheeky!", "The Gummy Monkey is grooming a jelly bean. Very carefully."].pick_random())


func t_kiki() -> void:
	var look := "chef"
	if int(G.xget("kiki_day", -1)) != G.day:
		G.xset("kiki_day", G.day)
		G.hp = G.max_hp()
		Sfx.play("heal")
		await say("Camp Cook Kiki", "Hungry, explorer? Have a bowl of my famous jungle gumbo! (HP fully restored!)", look)
	else:
		await say("Camp Cook Kiki", ["Come back tomorrow for more gumbo!", "Professor Pith eats FOUR bowls a day. That man loves gumbo.", "The river has the best gumdrop fish. Sweet and a little muddy."].pick_random(), look)


func t_bongo() -> void:
	var look := "dude"
	var n := int(G.items.get("jungle_gem", 0))
	var c: int = await ask("Bongo", "Welcome to the Banana Hut! Bananas, taffy, banana taffy. And I buy jungle gems!", ["Sell my gems (%d x %d)" % [n, GEM_PRICE], "Banana Taffy (15)", "Bye"], look)
	match c:
		0:
			if n <= 0:
				await say("Bongo", "No gems? They sparkle in the jungle vines. New ones every day!", look)
			else:
				G.items["jungle_gem"] = 0
				G.coins += n * GEM_PRICE
				Sfx.play("coin")
				await say("Bongo", "Ooh, sparkly! %s coins for you!" % G.fmt(n * GEM_PRICE), look)
		1:
			if S.pay(G.price(15)):
				G.add_item("banana_taffy")
				await say("Bongo", "One Banana Taffy! Don't share it with the monkey. He'll want ALL of it.", look)


# ---------------------------------------------------------------- the Candy Moon + Planet Jawbreaker
func t_comet() -> void:
	var look := "astro"
	if step() >= 7:
		await say("Commander Comet", ["Moon Base One salutes you, Star Hero!", "The reactor's running sweet as ever, thanks to you.", "Want to join the Moon Patrol? Ha! Maybe when you're older."].pick_random(), look)
	else:
		await say("Commander Comet", ["Welcome to Moon Base One! Mind the low gravity. Boing!", "Captain Cavity's pirates are everywhere! Be careful out there, cadet.", "The Sugar Reactor keeps the moon sweet. Without it... sugar-FREE. *shudder*"].pick_random(), look)


func t_lulu() -> void:
	var look := "lulu"
	var n := int(G.items.get("moon_rock", 0))
	var c: int = await ask("Luna Lou", "Moon Cheese! Moon souvenirs! I buy moon rocks too!", ["Sell moon rocks (%d x %d)" % [n, MOON_ROCK_PRICE], "Moon Cheese (80)", "Bye"], look)
	match c:
		0:
			if n <= 0:
				await say("Luna Lou", "No moon rocks? They sparkle on the moon dust. New ones every day!", look)
			else:
				G.items["moon_rock"] = 0
				G.coins += n * MOON_ROCK_PRICE
				Sfx.play("coin")
				await say("Luna Lou", "Lovely rocks! Here's %s coins!" % G.fmt(n * MOON_ROCK_PRICE), look)
		1:
			if S.pay(G.price(80)):
				G.add_item("moon_cheese")
				await say("Luna Lou", "One Moon Cheese! It heals you ALL the way.", look)


func t_gem() -> void:
	var look := "alien"
	if not G.flag("gem_met"):
		G.set_flag("gem_met")
		await say("Gem the Miner", "Bleep! Gem the Miner, from Planet Jawbreaker! These crystals are worth a FORTUNE back on your planet. They grow back every morning!", look)
	var c: int = await ask("Gem the Miner", "Need a Space Pick? Can't mine without one!", ["Space Pick (5,000)" if not G.has_item("space_pick") else "Space Pick: OWNED", "Mining tips", "Bye"], look)
	match c:
		0:
			if G.has_item("space_pick"):
				await say("Gem the Miner", "You already have one! Go mine! Bleep!", look)
			elif S.pay(G.price(5000)):
				G.add_item("space_pick")
				Sfx.play("level")
				await say("Gem the Miner", "One Space Pick! Walk up to a glowing crystal and press A. CLINK!", look)
			else:
				await say("Gem the Miner", "5,000 coins, earthling!", look)
		1:
			await say("Gem the Miner", ["14 crystals, all over the planet. They grow back every morning!", "Rock Candy Critters guard the crystals. Polish their sparkles and they calm right down.", "Each crystal sells for a LOT. Mining here pays for your rocket in no time!"].pick_random(), look)
