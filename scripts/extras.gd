extends Node
## Museums (Art, Candy History, Candy Rumble), fossil digging, fishing, pet kitten,
## and the Sticker Book (achievements). Autoloaded as "X".

const PAINTINGS := [
	{"title": "Starry Sprinkle Night", "artist": "Vincent van Gumdrop", "desc": "Swirly sprinkles in a midnight-blue sky. The artist ate the moon after painting it."},
	{"title": "The Lollipop Swirl", "artist": "Pablo Pickasso", "desc": "Round and round and round. Staring at it for too long makes you hungry AND dizzy."},
	{"title": "Gumdrop Hills at Noon", "artist": "Claude Monet-Bonbon", "desc": "A peaceful landscape. Every hill is a gumdrop. Every cloud is cotton candy."},
	{"title": "Candy Cane Composition #3", "artist": "Piet Mint-drian", "desc": "Red. White. Stripes. More stripes. The museum's most-licked painting."},
	{"title": "Portrait of a Gummy", "artist": "Leonardo da Gummi", "desc": "Her smile is mysterious. Is she happy? Is she sticky? Scientists still argue."},
	{"title": "The Scream (Sour Edition)", "artist": "Edvard Munch-y", "desc": "A Sour Patch kid realizes how sour he is. Very relatable."},
	{"title": "Sprinkles #47", "artist": "Jackson Pollock-o-Pops", "desc": "The artist threw sprinkles at a canvas for 3 hours. It sold for a million gumdrops."},
	{"title": "Sunrise Over the Fizzy Pop", "artist": "Barry Bubbles", "desc": "Painted by Barry himself! He says it's 'pretty okay'. It's actually really good."},
]

const FOSSILS := [
	{"name": "Gummysaurus Skull", "pay": 120, "desc": "A huge gummy dinosaur skull. Still a little squishy after 65 million years."},
	{"name": "Taffy-dactyl Wing", "pay": 90, "desc": "A stretchy wing from a flying taffy lizard."},
	{"name": "Jawbreaker Egg", "pay": 80, "desc": "Nobody has ever cracked it. Nobody ever will."},
	{"name": "Licorice Trilobite", "pay": 70, "desc": "A twisty little sea bug from the ancient Soda Ocean."},
	{"name": "The First Lollipop", "pay": 150, "desc": "The very first lollipop in history. Lick-tested by cavemen."},
	{"name": "Sugar Mammoth Tusk", "pay": 110, "desc": "From the shaggy Sugar Mammoths of the Ice Cream Age."},
]

const FISH := [
	{"name": "Gumfish", "pay": 10, "weight": 30, "window": 0.9},
	{"name": "Licorice Eel", "pay": 15, "weight": 22, "window": 0.85},
	{"name": "Swedish Fish", "pay": 25, "weight": 18, "window": 0.8},
	{"name": "Jelly-fish", "pay": 30, "weight": 12, "window": 0.75},
	{"name": "Cotton Candy Puffer", "pay": 45, "weight": 8, "window": 0.7},
	{"name": "Rock Candy Crab", "pay": 60, "weight": 6, "window": 0.6},
	{"name": "Golden Gummy Shark", "pay": 150, "weight": 3, "window": 0.5},
	{"name": "Peppermint Whale", "pay": 400, "weight": 1, "window": 0.42},
	# lake-only fish (v0.9)
	{"name": "Gumdrop Trout", "pay": 22, "weight": 0, "window": 0.85},
	{"name": "Caramel Catfish", "pay": 40, "weight": 0, "window": 0.75},
	{"name": "Toffee Pike", "pay": 70, "weight": 0, "window": 0.62},
	{"name": "Golden Lollipop Carp", "pay": 300, "weight": 0, "window": 0.45},
]

const STICKERS := [
	["first_friend", "First Friend", "Befriend a rumbler."],
	["peacemaker", "Peacemaker", "Befriend 15 rumblers."],
	["bonk_boss", "Bonk Boss", "Bonk 15 rumblers."],
	["homeowner", "Homeowner", "Buy your first house."],
	["landlord", "Landlord", "Own 3 houses."],
	["castle", "Castle Royalty", "Own the Cotton Candy Castle."],
	["speed4", "Speed Demon", "Max out your kart's Speed."],
	["jumper", "Canyon Jumper", "Jump the canyon in your kart."],
	["rumble_end", "Rumble Ender", "End the Candy Rumble."],
	["best_friend", "Best Friend Ending", "Befriend General Grumblecane."],
	["grown_up", "All Grown Up", "Become an Adult."],
	["graduate", "Graduate", "Get your Diploma."],
	["chef", "Master Chef", "Reach Chef rank 3."],
	["taxi", "Taxi Legend", "Reach Taxi rank 3."],
	["shopkeeper", "Shopkeeper", "Own the Corner Shop."],
	["tycoon", "Tycoon", "Own 3 different businesses."],
	["stocks", "Stock Wizard", "Make 1,000 coins of profit selling stocks."],
	["long_shot", "Long Shot", "Win a race bet at 5x or better."],
	["millionaire", "MILLIONAIRE", "Have 1,000,000 coins (wallet + bank)."],
	["art_lover", "Art Lover", "Look at every painting in the Art Museum."],
	["fossils", "Paleontologist", "Donate all 6 fossils."],
	["angler", "Angler", "Catch 5 different kinds of fish."],
	["whale", "Whale Watcher", "Catch the Peppermint Whale!"],
	["pet", "Pet Parent", "Adopt a kitten."],
	["rumble_boss", "Rumble Boss", "Start your own Candy Rumble."],
	["parade", "Parade Partners", "Make peace with Captain Gus."],
	["helpful", "Helpful Citizen", "Finish 5 Daily Requests."],
	["hatter", "Mad Hatter", "Own every hat."],
	["rookie", "Rookie Racer", "Finish a Kart Grand Prix cup."],
	["podium", "Podium Finish", "Win a Grand Prix trophy."],
	["gp_champ", "Grand Champion", "Win GOLD in all three Grand Prix cups."],
	["car_collector", "Car Collector", "Own 4 different cars."],
	["sailor", "Sailor", "Buy your first boat."],
	["reborn", "Born Again", "Use the Fountain of Youth."],
	["sprinkle_savior", "Sprinkle Savior", "Defeat the Sour King and save the sprinkles."],
	["cool_hero", "Cool Hero", "End the Melting."],
	["sharpshooter", "Sharpshooter", "Score 30+ at the Candy Range."],
	["smasher", "Candy Crusher", "Smash 100 things at Candy Crazy."],
	["treasure", "Treasure Hunter", "Dig up 5 desert treasures."],
	["lake_legend", "Lake Legend", "Catch the Golden Lollipop Carp!"],
	["pet_lover", "Pet Lover", "Adopt 3 house pets."],
	["homecoming", "Homecoming", "Ride the bus back to your hometown."],
	["decorator", "Interior Decorator", "Place 10 pieces of furniture in your homes."],
	["dream_home", "Dream Home", "Make one home Cozy 20."],
	["saucer", "Out of This World", "Own the Sugar Saucer."],
	["trailblazer", "Trail Blazer", "Fill your Trail Passport in Gumdrop Woods."],
	["bunny", "Bunny Buddy", "Pet 10 woodland critters."],
	["jack", "Jack of All Trades", "Work 10 different jobs."],
	["workhorse", "Hard Worker", "Reach rank 3 in any 3 jobs."],
	# v1.2
	["deep_diver", "Deep Diver", "Dive into the Sugar Deep."],
	["mer_friend", "Friend of Merville", "Give Queen Coralia five pearls."],
	["star_kid", "Star Kid", "Fix Nova's star pod."],
	["licensed", "Licensed Pilot", "Earn your Space License."],
	["astronaut", "Astronaut", "Fly to space!"],
	["moonwalker", "Moonwalker", "Land on the Candy Moon."],
	["space_hero", "Space Hero", "Save the Candy Moon from Captain Cavity."],
	["crystal_miner", "Crystal Miner", "Mine 10 jawbreaker crystals."],
	["temple_raider", "Temple Explorer", "Open the Jungle Temple's inner gate."],
	["victory_lap", "Victory Lap", "Get the Victory Roadster from Gina."],
	["dream_home", "Dream Home", "Own the Starlight Estate."],
]

const REQUESTS := [
	["fish", 2, "Catch 2 fish (get a rod from Finn or Captain Salt)"],
	["race", 1, "Bet on a candy race at the Sugar Speedway"],
	["gp", 2, "Drive 2 races in the Kart Grand Prix (Sugar Speedway)"],
	["hike", 2, "Stamp 2 Trail Passport posts in Gumdrop Woods (repeats count)"],
	["berries", 4, "Pick 4 Gumberries in Gumdrop Woods"],
	["shift", 3, "Work 3 job shifts or routes"],
	["delivery", 2, "Finish 2 delivery jobs (mail, food or taxi)"],
	["befriend", 2, "Befriend 2 rumblers"],
	["dig", 2, "Dig up 2 spots (Dr. Dig sells shovels)"],
	["shift", 2, "Work 2 shifts at any job"],
	["bonk", 3, "Bonk 3 rumblers"],
]

var tick_t := 0.0
var dig_cache: Array = []


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


# ================================================================== stickers
func sticker_done(id: String) -> bool:
	match id:
		"first_friend": return G.befriends >= 1
		"peacemaker": return G.befriends >= 15
		"bonk_boss": return G.bonks >= 15
		"homeowner": return L.home_count() >= 1
		"landlord": return L.home_count() >= 3
		"castle": return L.owns("castle")
		"speed4": return int(G.car.get("speed", 1)) >= 4
		"jumper": return G.flag("jumped")
		"rumble_end": return G.flag("boss_done")
		"best_friend": return G.flags.get("ending", "") == "friend"
		"grown_up": return G.age >= 2
		"graduate": return G.has_item("diploma")
		"chef": return G.job_rank("chef") >= 3
		"taxi": return G.job_rank("taxi") >= 3
		"shopkeeper": return G.shop_lv > 0
		"tycoon":
			var n := 0
			for b in E.BIZ:
				if E.biz_level(b) > 0:
					n += 1
			return n >= 3
		"stocks": return G.xint("stock_profit") >= 1000
		"long_shot": return G.flag("long_shot")
		"millionaire": return G.flag("millionaire")
		"art_lover": return G.xdict("art_seen").size() >= PAINTINGS.size()
		"fossils": return G.xdict("donated").size() >= FOSSILS.size()
		"angler": return G.xdict("fish_caught").size() >= 5
		"whale": return G.xdict("fish_caught").has("7")
		"pet": return str(G.xget("pet", "")) != ""
		"rumble_boss": return G.flag("villain") or G.flag("hero_done") or G.chaos > 0
		"parade": return G.flag("parade_with_gus")
		"helpful": return G.xint("requests_done") >= 5
		"rookie": return G.xint("gp_cups") >= 1
		"sailor": return Lake.boats_owned().size() >= 1
		"reborn": return Fun.rebirths() >= 1
		"sprinkle_savior": return Story2.step() >= 7
		"cool_hero": return Story2.step() >= 11
		"deep_diver": return G.flag("zone_reef")
		"mer_friend": return G.flag("queen_done")
		"star_kid": return Story3.step() >= 4
		"licensed": return G.flag("space_license")
		"astronaut": return G.flag("zone_orbit")
		"moonwalker": return G.flag("zone_moon")
		"space_hero": return Story3.step() >= 7
		"crystal_miner": return int(G.xdict("stats").get("mined", 0)) >= 10
		"temple_raider": return G.flag("temple_open")
		"victory_lap": return "victory" in G.cars_owned()
		"dream_home": return L.owns("estate")
		"sharpshooter": return G.xint("range_best") >= 30
		"smasher": return int(G.xdict("stats").get("smash", 0)) >= 100
		"treasure": return int(G.xdict("stats").get("treasure", 0)) >= 5
		"lake_legend": return G.xdict("fish_caught").has("11")
		"pet_lover": return D.house_pets().size() >= 3
		"homecoming": return G.flag("went_home")
		"decorator": return D.total_placed() >= 10
		"dream_home":
			for hid in G.xdict("decor"):
				if D.coziness(str(hid)) >= 20:
					return true
			return false
		"car_collector": return G.cars_owned().size() >= 4
		"saucer": return "saucer" in G.cars_owned()
		"trailblazer": return G.xdict("stamps").size() >= J.STAMPS.size()
		"bunny": return int(G.xdict("stats").get("bunny", 0)) >= 10
		"jack":
			var nj := 0
			for k in G.jobs:
				if int(G.jobs[k]) > 0:
					nj += 1
			return nj >= 10
		"workhorse":
			var nr := 0
			for k in G.jobs:
				if G.job_rank(k) >= 3:
					nr += 1
			return nr >= 3
		"podium":
			for v in G.xdict("gp_best").values():
				if int(v) >= 1 and int(v) <= 3:
					return true
			return false
		"gp_champ":
			var gb: Dictionary = G.xdict("gp_best")
			return int(gb.get("gumdrop", 0)) == 1 and int(gb.get("sprinkle", 0)) == 1 and int(gb.get("grumble", 0)) == 1
		"hatter": return G.xdict("hats").size() >= Data.HAT_ORDER.size()
	return false


func check_stickers() -> void:
	var got: Dictionary = G.xdict("stickers")
	for st in STICKERS:
		if not got.has(st[0]) and sticker_done(st[0]):
			got[st[0]] = G.day
			G.xdict("sticker_by")[st[0]] = G.player_name
			Sfx.play("friend")
			G.ui.toast(("STICKER UNLOCKED: %s!" if not Net.active else "TEAM STICKER: %s!") % st[1], Color("ff8fb0"))


func sticker_book() -> void:
	var got: Dictionary = G.xdict("stickers")
	var opts := []
	var right := []
	var descs := []
	for st in STICKERS:
		var have := got.has(st[0])
		opts.append(("★ " if have else "  ") + st[1])
		right.append("GOT" if have else "")
		var by := str(G.xdict("sticker_by").get(st[0], ""))
		if have and Net.active and by != "":
			right[right.size() - 1] = by.to_upper()
		descs.append(st[2] + ("  (Unlocked on day %d%s)" % [int(got[st[0]]), (" by " + by) if by != "" and Net.active else ""] if have else ""))
	await G.ui.menu(("TEAM STICKER BOOK  %d / %d" if Net.active else "STICKER BOOK  %d / %d") % [got.size(), STICKERS.size()], opts, right, descs)


func tick(delta: float) -> void:
	tick_t += delta
	if tick_t > 2.0:
		tick_t = 0.0
		check_stickers()


# ================================================================== talk / news
func talk(id: String) -> bool:
	match id:
		"banker": await E.t_banker()
		"broker": await E.t_broker()
		"bookie": await E.t_bookie()
		"coral": await Lake.t_coral()
		"flo": await Lake.t_flo()
		"pike": await Lake.t_pike()
		"pam": await D.t_pam()
		"mom", "dad", "sib": await Lake.t_family(id)
		"iris": await D.t_iris()
		"marshal": await G.main.kart.t_marshal()
		"mona": await t_mona()
		"dig": await t_dig()
		"cora": await t_cora()
		"fan": await say("Museum Fan", ["I come here every day to look at the statue. It's SO shiny.", "Did you know there's a statue of the hero in here? Wait... it looks like you!", "The Grumblecane exhibit gives me goosebumps. Peppermint-flavored goosebumps."].pick_random(), "kid1")
		"clerk": await t_clerk()
		"racefan": await say("Race Fan", ["GO GARY GO! ...Sorry, habit.", "Sour Streak is fast, but Marshmallow Molly wins when you least expect it!", "I bet my whole allowance on Taffy Twister. I regret nothing.", "Have you tried the Kart Grand Prix? Marshal Checkers lets ANYONE race!", "Pro tip: save your Sugar Boosts for the last straight. Trust me."].pick_random(), "dude")
		_:
			if await Rg.talk(id):
				return true
			if await Story2.talk(id):
				return true
			if await Fun.talk(id):
				return true
			if await Story3.talk(id):
				return true
			return await J.talk(id)
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"marshal":
			return not G.flag("gp_met")
		"iris":
			return not G.flag("iris_met")
		"coral":
			return not G.flag("coral_met")
		"pike":
			return not G.flag("pike_met")
		"pam":
			return not G.flag("pam_met")
		"clerk":
			return int(G.xget("request_claimed", -1)) != G.day
		"dig":
			for i in FOSSILS.size():
				if G.has_item("fossil_%d" % i):
					return true
			return not G.has_item("shovel")
		"cora":
			return G.flag("boss_done") and not G.flag("seen_statue")
		"broker":
			return E.total_biz_income() == 0 and G.coins >= 400
	return J.npc_has_news(id) or Rg.npc_has_news(id) or Story2.npc_has_news(id) or Fun.npc_has_news(id) or Story3.npc_has_news(id)


# ================================================================== Art Museum
func t_mona() -> void:
	var seen: Dictionary = G.xdict("art_seen")
	await say("Curator Mona", "Welcome to the Sprinkleton Art Museum! Every painting here is a masterpiece. Some are even made of actual paint.", "lady")
	await say("Curator Mona", "You've looked at %d of our %d paintings. Walk up to one and press Z to read about it!" % [seen.size(), PAINTINGS.size()], "lady")
	if seen.size() >= PAINTINGS.size() and not G.flag("art_reward"):
		G.set_flag("art_reward")
		G.coins += 100
		G.add_jolly(10)
		Sfx.play("level")
		await say("Curator Mona", "You've seen EVERY painting! A true art lover. Please take this Patron's Award. (+100 coins)", "lady")


func painting_index(tp: Vector2i) -> int:
	return clampi(int((tp.x - 2) / 2), 0, PAINTINGS.size() - 1)


func view_painting(tp: Vector2i) -> void:
	var i := painting_index(tp)
	var p: Dictionary = PAINTINGS[i]
	G.xdict("art_seen")[str(i)] = true
	await narrate("\"%s\" by %s." % [p["title"], p["artist"]])
	await narrate(p["desc"])


# ================================================================== Candy History Museum
func t_dig() -> void:
	var donated: Dictionary = G.xdict("donated")
	var any := false
	for i in FOSSILS.size():
		if G.has_item("fossil_%d" % i):
			any = true
			G.use_item("fossil_%d" % i)
			donated[str(i)] = true
			var f: Dictionary = FOSSILS[i]
			G.coins += int(f["pay"])
			Sfx.play("level")
			await say("Dr. Dig", "A %s! For the museum! Here's %d coins for your excellent digging." % [f["name"], f["pay"]], "foreman")
	if any:
		G.add_jolly(6)
		if donated.size() >= FOSSILS.size() and not G.flag("fossil_reward"):
			G.set_flag("fossil_reward")
			G.coins += 300
			await say("Dr. Dig", "THE COLLECTION IS COMPLETE! You're a real paleontologist! Take this bonus. (+300 coins)", "foreman")
		return
	await say("Dr. Dig", "Dr. Dig, Candy History Museum! Under Sprinkleton are fossils from the age of the Sugar-saurs!", "foreman")
	if not G.has_item("shovel"):
		var c: int = await ask("Dr. Dig", "Want to help dig? You'll need a shovel. Only 80 coins!", ["Buy shovel (80)", "No thanks"], "foreman")
		if c == 0:
			if G.coins >= 80:
				G.coins -= 80
				G.add_item("shovel")
				Sfx.play("coin")
				await say("Dr. Dig", "Excellent! Look for sparkly dig spots out in the Sugar Flats (east of town) and on the beach. New spots every day!", "foreman")
			else:
				await say("Dr. Dig", "Ah, not enough coins. Come back soon!", "foreman")
	else:
		await say("Dr. Dig", "Found any fossils? Dig spots sparkle out in the Sugar Flats and on the beach. %d of %d fossils donated so far." % [donated.size(), FOSSILS.size()], "foreman")


func case_icon(tp: Vector2i) -> String:
	# history museum cases at x 11..16, y 3 -> fossil index
	if G.area == "speedway":
		var c := tp.x - 2
		if tp.y == 6 and c >= 0 and c < 3:
			var b := int(G.xdict("gp_best").get(["gumdrop", "sprinkle", "grumble"][c], 0))
			if b >= 1 and b <= 3:
				return "trophy_%d" % b
		return ""
	if G.area != "history":
		return ""
	var i := tp.x - 11
	if tp.y == 3 and i >= 0 and i < FOSSILS.size() and G.xdict("donated").has(str(i)):
		return "fossil_%d" % i
	return ""


func view_case(tp: Vector2i) -> void:
	if G.area == "speedway":
		var cups := ["Gumdrop Cup", "Sprinkle Cup", "Grumble Cup"]
		var c := clampi(tp.x - 2, 0, 2)
		var b := int(G.xdict("gp_best").get(["gumdrop", "sprinkle", "grumble"][c], 0))
		if b >= 1 and b <= 3:
			await narrate("The %s %s TROPHY. The label says: 'Won by %s!' It's very shiny." % [cups[c], ["", "GOLD", "SILVER", "BRONZE"][b], G.player_name])
		else:
			await narrate("An empty spot for the %s trophy. Talk to Marshal Checkers to race for it!" % cups[c])
		return
	var i := tp.x - 11
	if tp.y != 3 or i < 0 or i >= FOSSILS.size():
		await narrate("A glass case. It's spotless. Somebody cleans it a LOT.")
		return
	var f: Dictionary = FOSSILS[i]
	if G.xdict("donated").has(str(i)):
		await narrate("%s. %s (Donated by %s!)" % [f["name"], f["desc"], G.player_name])
	else:
		await narrate("An empty case. The label says: '%s - MISSING. Have you seen one?'" % f["name"])


func view_aquarium() -> void:
	var caught: Dictionary = G.xdict("fish_caught")
	if caught.is_empty():
		await narrate("The Sprinkleton Aquarium. It's empty! Catch fish and they'll show up here. (Finn at the docks knows all about fishing.)")
		return
	var names := []
	for k in caught:
		names.append("%s x%d" % [FISH[int(k)]["name"], int(caught[k])])
	await narrate("THE AQUARIUM: " + ", ".join(PackedStringArray(names)))
	await narrate("Species found: %d of %d." % [caught.size(), FISH.size()])


# ================================================================== Candy Rumble Museum
func rumble_museum_open() -> bool:
	return G.flag("boss_done")


func t_cora() -> void:
	await say("Curator Cora", "Welcome to the CANDY RUMBLE MUSEUM, where we remember the ten long years of the Rumble... and the hero who ended it!", "pages")
	if not G.flag("seen_statue"):
		G.set_flag("seen_statue")
		await say("Curator Cora", "Wait... it's YOU! The hero! Please, go see your statue in the middle of the hall. We polished it all morning!", "pages")
		G.add_jolly(10)


func view_statue(which: String) -> void:
	match which:
		"player":
			await narrate("A shiny golden statue of %s, standing proud." % G.player_name)
			var ending := "befriended General Grumblecane and started the Candy Parade" if G.flags.get("ending", "") == "friend" else "defeated General Grumblecane"
			await narrate("PLAQUE: '%s, HERO OF SPRINKLETON. Arrived lost on a bus. %s and ended the Candy Rumble. Befriended %d candy folk. Bonked %d.'" % [
				G.player_name.to_upper(), ending.capitalize(), G.befriends, G.bonks])
			if G.flag("millionaire"):
				await narrate("A second golden plaque: 'ALSO A MILLIONAIRE. Show-off.'")
			if G.flag("parade_with_gus"):
				await narrate("A small note taped to the statue: 'Thanks for the parade. -- Captain Gus'")
		"boss":
			if G.flags.get("ending", "") == "friend":
				await narrate("A statue of General Grumblecane, smiling and waving his hat. PLAQUE: 'The General. Once grumbly, now the Grand Marshal of the nightly Candy Parade.'")
			else:
				await narrate("A statue of General Grumblecane, frowning. PLAQUE: 'The General who rang the bell for ten years. He still grumbles in his empty plant.'")
		"gus":
			if G.flag("parade_with_gus"):
				await narrate("A bronze statue of Captain Gus in his towel-cape. PLAQUE: 'Captain Gus, who stopped the Second Rumble by making a friend.'")
			else:
				await narrate("A bronze statue of Captain Gus in his towel-cape. PLAQUE: 'Captain Gus, who stood up to the Rumble Boss. Twice. Maybe three times.'")


func view_plaque(tp: Vector2i) -> void:
	if G.area == "rumble_museum":
		if tp.x <= 8:
			var friends := []
			for h in G.helpers:
				friends.append(str(h))
			for f in G.party:
				friends.append(Data.FRIENDS[f]["name"])
			await narrate("WALL OF FRIENDS: Candy folk who were befriended during the Rumble:")
			await narrate(", ".join(PackedStringArray(friends)) if friends.size() > 0 else "(The wall is empty. Kind of sad.)")
		else:
			var lines := ["The Bell from the East", "Peppermint Tire Tracks", "The Old Poster", "Pete's Confession"]
			await narrate("THE CLUES THAT CRACKED THE CASE: " + ", ".join(PackedStringArray(lines)) + ". Found by %s." % G.player_name)
			if G.chaos > 0:
				await narrate("A newer plaque: 'THE SECOND RUMBLE. Started by a mysterious Rumble Boss. Total chaos: %d pranks.' ...Hmm. Mysterious." % G.chaos)
		return
	await narrate("A brass plaque. It's very shiny.")


# ================================================================== decor (statues) for world
func decor_for(area: String) -> Array:
	# [texture key, tile x, tile y, scale, tint]
	match area:
		"rumble_museum":
			var out := [[G.player_look() if G.age > 0 else "player", 9, 5, 2.0, Color(1.6, 1.3, 0.45)],
				["boss", 4, 5, 1.6, Color(0.9, 0.9, 1.0) if G.flags.get("ending", "") == "friend" else Color(0.7, 0.7, 0.75)]]
			if G.flag("hero_done"):
				out.append(["gus_teen", 14, 7, 1.8, Color(1.1, 0.75, 0.45)])
			return out
		"history":
			return [["dino", 5, 6, 2.0, Color(1, 1, 1)]]
		_:
			if L.is_home(area):
				return D.sprites_for(area)
		"art":
			return [["marsh", 6, 7, 1.5, Color(1.2, 1.2, 1.25)], ["taffy", 12, 7, 1.5, Color(1.1, 0.9, 1.2)]]
	return []


func statue_at(area: String, tp: Vector2i) -> String:
	if area == "rumble_museum":
		if tp == Vector2i(9, 5):
			return "player"
		if tp == Vector2i(4, 5):
			return "boss"
		if tp == Vector2i(14, 7) and G.flag("hero_done"):
			return "gus"
	if area == "history" and tp.x >= 4 and tp.x <= 6 and tp.y >= 5 and tp.y <= 6:
		return "dino"
	if area == "art":
		return "sculpture"
	return ""


func exhibit(key: String, tp: Vector2i) -> void:
	match key:
		"painting":
			await view_painting(tp)
		"case":
			await view_case(tp)
		"aquarium":
			await view_aquarium()
		"plaque":
			await view_plaque(tp)
		"pedestal":
			var s := statue_at(G.area, tp)
			match s:
				"dino":
					await narrate("The mighty GUMMYSAURUS REX! The biggest gummy that ever lived. It ate whole cupcake trees for breakfast.")
				"sculpture":
					await narrate(["'Marshmallow Thinker' by Auguste Rodin-Rodough. He's thinking about s'mores. Probably.", "'Venus de Taffy'. Her arms stretched off long ago."].pick_random())
				"":
					await narrate("An empty pedestal. Waiting for a hero, maybe?")
				_:
					await view_statue(s)


# ================================================================== digging
func _dig_candidates() -> Array:
	if not dig_cache.is_empty():
		return dig_cache
	var w = W()
	for y in range(3, 70):
		for x in range(100, 146):
			if w.T(x, y) == w.DIRT and abs(y - 30.5) > 3:
				dig_cache.append(Vector2i(x, y))
	for x in range(4, 90):
		for y in [75, 76]:
			if w.T(x, y) == w.SAND:
				dig_cache.append(Vector2i(x, y))
	return dig_cache


func dig_spots() -> Array:
	if not G.has_item("shovel"):
		return []
	var cand := _dig_candidates()
	if cand.is_empty():
		return []
	var rng := RandomNumberGenerator.new()
	rng.seed = G.day * 7919 + 13
	var dug: Array = G.xdict("dug").get(str(G.day), [])
	var out := []
	for i in 4:
		var tp: Vector2i = cand[rng.randi() % cand.size()]
		if not (str(tp) in dug):
			out.append(tp)
	return out


func dig(tp: Vector2i) -> void:
	var dug: Dictionary = G.xdict("dug")
	for k in dug.keys():
		if int(k) < G.day - 1:
			dug.erase(k)
	var today: Array = dug.get(str(G.day), [])
	today.append(str(tp))
	dug[str(G.day)] = today
	G.bump("dig")
	Sfx.play("pop")
	var missing := []
	for i in FOSSILS.size():
		if not G.xdict("donated").has(str(i)) and not G.has_item("fossil_%d" % i):
			missing.append(i)
	if missing.size() > 0 and randf() < 0.55:
		var f: int = missing.pick_random()
		G.add_item("fossil_%d" % f)
		Sfx.play("level")
		await narrate("You dig and dig... and find a FOSSIL: the %s! Bring it to Dr. Dig at the Candy History Museum." % FOSSILS[f]["name"])
	else:
		var loot := randi_range(8, 60)
		G.coins += loot
		await narrate(["You dig up an old bottle cap... with %d coins stuck to it!", "You find a buried treasure chest! It's tiny. It has %d coins in it.", "Just dirt... wait, %d coins! Somebody lost their allowance."].pick_random() % loot)


# ================================================================== fishing
func can_fish() -> bool:
	return G.has_item("rod")


func try_fish() -> bool:
	if not can_fish():
		return false
	var total := 0
	for f in FISH:
		total += int(f["weight"])
	var r := randi() % total
	var pick := 0
	for i in FISH.size():
		r -= int(FISH[i]["weight"])
		if r < 0:
			pick = i
			break
	var got: int = await G.main.play_fish(pick, float(FISH[pick]["window"]))
	G.clock = fmod(G.clock + 20.0, 1440.0)
	if got < 0:
		await narrate("It got away! The fish laughs at you from under the water. Rude.")
		return true
	await record_catch(got)
	return true


func record_catch(got: int) -> void:
	var f: Dictionary = FISH[got]
	G.bump("fish")
	G.add_item("fish_%d" % got)
	var caught: Dictionary = G.xdict("fish_caught")
	caught[str(got)] = int(caught.get(str(got), 0)) + 1
	Sfx.play("level" if int(f["pay"]) >= 60 else "coin")
	await narrate("You caught a %s! (Worth %d coins. Sell it at the Marina, a fish cooler, Finn or Captain Salt.)" % [f["name"], f["pay"]])


func sell_fish(who: String, look: String) -> void:
	var total := 0
	var count := 0
	for i in FISH.size():
		var k := "fish_%d" % i
		while G.has_item(k):
			G.use_item(k)
			total += int(FISH[i]["pay"])
			count += 1
	if count == 0:
		await say(who, "You got no fish to sell me!", look)
		return
	G.coins += total
	Sfx.play("coin")
	await say(who, "%d fish! Fine catch. Here's %d coins." % [count, total], look)


# ================================================================== pet kitten
func offer_pet() -> void:
	if str(G.xget("pet", "")) != "" or int(G.flags.get("kitten", 0)) < 3:
		return
	if G.flag("pet_declined_day%d" % G.day):
		return
	var c: int = await ask("Grandma Fudge", "Guess what, dearie? Sprinkles had KITTENS! Would you like to adopt one? She'd follow you everywhere.", ["Yes please!", "Maybe later"], "grandma")
	if c != 0:
		G.set_flag("pet_declined_day%d" % G.day)
		return
	var nm: String = await G.ui.enter_name("Name your kitten!")
	G.xset("pet", nm)
	Sfx.play("friend")
	await say("Grandma Fudge", "%s! What a sweet name. Take good care of each other!" % nm, "grandma")
	await narrate("%s the kitten is now your pet! Press Z next to them for some pets." % nm)


func pet_name() -> String:
	return str(G.xget("pet", ""))


func pet_pet() -> void:
	var n := pet_name()
	G.xset("pets_given", G.xint("pets_given") + 1)
	Sfx.play("friend", 1.2)
	var lines := ["You pet %s. Purrrrr.", "%s rolls over for belly rubs. A trap? No, just love.", "%s headbutts your hand. Maximum affection.", "%s meows at you. You meow back. Deep conversation."]
	await narrate((lines.pick_random() as String) % n)
	if G.xint("pets_given") % 10 == 0:
		G.add_jolly(2)
		G.ui.toast("%s loves you! (+2 Jolly)" % n, Color("ff8fb0"))


# ================================================================== pickups
func pickups_visible() -> Array:
	if G.area != "out":
		return []
	return dig_spots()


func pickup(tp: Vector2i) -> bool:
	if tp in dig_spots():
		await dig(tp)
		return true
	return false


func pickup_tex(tp: Vector2i) -> String:
	if tp in dig_spots():
		return "dig"
	return ""


# ================================================================== daily requests (City Hall)
func todays_request() -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = G.day * 4241 + 7
	var pool := REQUESTS.duplicate()
	if not G.life_mode():
		pool = pool.filter(func(q): return q[0] != "class")
	return pool[r.randi() % pool.size()]


func request_reward() -> int:
	return mini(60 + G.day * 15, 600)


func t_clerk() -> void:
	var q := todays_request()
	var have := G.today_count(q[0])
	var need: int = q[1]
	if int(G.xget("request_claimed", -1)) == G.day:
		await say("Clerk Kandy", "You already finished today's request. Thanks, citizen! New one tomorrow!", "chip")
		return
	if have >= need:
		var rw := request_reward()
		G.coins += rw
		G.add_jolly(6)
		G.xset("request_claimed", G.day)
		G.xset("requests_done", G.xint("requests_done") + 1)
		Sfx.play("level")
		await say("Clerk Kandy", "Request complete! The city thanks you. Here's %d coins! (%d requests done so far)" % [rw, G.xint("requests_done")], "chip")
		return
	await say("Clerk Kandy", "Clerk Kandy, Daily Requests! Today the city needs you to: %s." % q[2], "chip")
	await say("Clerk Kandy", "Progress today: %d / %d. Reward: %d coins. Come back when you're done!" % [have, need, request_reward()], "chip")
