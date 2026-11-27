extends Node
## v1.0 post-game story, one timeline:
##   ACT 2 "The Sprinkle Thief": Sourville (a rival candy town) sends a thief to steal Sprinkleton's sprinkles.
##     Mayor -> 3 sour footprints -> Sourville Embassy -> 3 contests -> the Thief (night, Frosting Farm)
##     -> the Sour King (Peppermint Peaks summit).
##   ACT 3 "The Melting" (once you're an Adult): a heat wave! Find 5 Frost Crystals, help Lumi build the
##     Frost Engine, and beat Sir Scorchalot.
## Autoload "Story2". Progress is the shared flag "s2" (so it's shared online, like the main story).

const FOOTPRINTS := [Vector2i(24, 21), Vector2i(46, 81), Vector2i(52, 188)]
const CRYSTALS := [Vector2i(128, 79), Vector2i(48, 149), Vector2i(76, 270), Vector2i(122, 237), Vector2i(236, 121)]
const CRYSTAL_NAMES := ["Gumdrop Woods", "Lake Lollipop island", "Chocolate Desert", "Frosting Fields", "Peppermint Peaks"]


func step() -> int:
	return int(G.flags.get("s2", 0))


func set_step(n: int) -> void:
	G.flags["s2"] = n


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func objective() -> String:
	match step():
		0:
			return ""
		1:
			return "Sprinkles are vanishing! Talk to Mayor Mallow at City Hall."
		2:
			return "Find the 3 sour footprints (park, bay boardwalk, Gingerbread Village). %d/3" % _footprints()
		3:
			return "The footprints lead to the Sourville Embassy in Gingerbread Village."
		4:
			return "Beat Sourville's contests: Candy Range 20+ %s, win a Grand Prix race %s, beat their champion %s." % [
				"✓" if G.flag("s2_c_range") else "✗", "✓" if G.flag("s2_c_race") else "✗", "✓" if G.flag("s2_c_battle") else "✗"]
		5:
			return "Catch the Sprinkle Thief at Frosting Farm, at NIGHT."
		6:
			return "Face the Sour King at the top of Peppermint Peaks (north of the Ski Lodge road)."
		7:
			return "" if G.age >= 2 else "Sprinkleton is safe! (More story when you're an Adult...)"
		8:
			return "HEAT WAVE! Talk to Lodge Keeper Lumi at the Ski Lodge (Peppermint Peaks)."
		9:
			return "Find the 5 Frost Crystals (%d/5): woods, lake island, desert oasis, farm fields, Peaks." % _crystals()
		10:
			return "Bring the Frost Crystals to Lumi at the Ski Lodge!"
	return ""


func _footprints() -> int:
	var n := 0
	for i in FOOTPRINTS.size():
		if G.flag("s2_fp_%d" % i):
			n += 1
	return n


func _crystals() -> int:
	var n := 0
	for i in CRYSTALS.size():
		if G.flag("s2_cr_%d" % i):
			n += 1
	return n


# ================================================================== hooks
func on_morning() -> String:
	if step() == 0 and G.flag("boss_done") and G.life_mode() and G.life_day >= 1:
		set_step(1)
		return "NEWS: SPRINKLE THIEF STRIKES! Sprinkles are vanishing from every bakery in town. Mayor Mallow is asking for help!"
	if step() == 7 and G.age >= 2:
		set_step(8)
		return "NEWS: HEAT WAVE!! It's SO hot that Sprinkleton is starting to MELT! Lodge Keeper Lumi up in Peppermint Peaks might know what to do."
	return ""


func npc_visible(id: String) -> bool:
	match id:
		"thief":
			return step() == 5 and G.is_night()
		"sourking":
			return step() == 6
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"mayor":
			return step() == 1
		"sourpuss":
			return step() == 3 or (step() == 4 and _contests_done())
		"lumi":
			return step() == 8 or (step() == 10)
		"thief", "sourking":
			return true
	return false


func pickups_visible() -> Array:
	var out := []
	if G.area != "out":
		return out
	if step() == 2:
		for i in FOOTPRINTS.size():
			if not G.flag("s2_fp_%d" % i):
				out.append(FOOTPRINTS[i])
	if step() == 9:
		for i in CRYSTALS.size():
			if not G.flag("s2_cr_%d" % i):
				out.append(CRYSTALS[i])
	return out


func pickup(tp: Vector2i) -> bool:
	if step() == 2 and tp in FOOTPRINTS:
		var i := FOOTPRINTS.find(tp)
		if G.flag("s2_fp_%d" % i):
			return false
		G.set_flag("s2_fp_%d" % i)
		Sfx.play("pop")
		var n := _footprints()
		await narrate(["A sticky green footprint! It smells... SOUR. Like a lemon that's mad at you.", "Another sour footprint! Whoever this is, they've got BIG sour feet.", "The last footprint! The trail of sourness leads south... toward Gingerbread Village."][mini(n - 1, 2)] + " (%d/3)" % n)
		if n >= 3:
			set_step(3)
			await narrate("All 3 footprints point to the SOURVILLE EMBASSY in Gingerbread Village. Time to ask some questions!")
		return true
	if step() == 9 and tp in CRYSTALS:
		var j := CRYSTALS.find(tp)
		if G.flag("s2_cr_%d" % j):
			return false
		G.set_flag("s2_cr_%d" % j)
		Sfx.play("level")
		var m := _crystals()
		await narrate("You found a FROST CRYSTAL in the %s! It's ice cold, even in this heat. (%d/5)" % [CRYSTAL_NAMES[j], m])
		if m >= 5:
			set_step(10)
			await narrate("All 5 Frost Crystals! Hurry back to Lumi at the Ski Lodge!")
		return true
	return false


## Called after a Candy Range round and after Grand Prix races.
func contest(kind: String, value: int) -> void:
	if step() != 4:
		return
	if kind == "range" and value >= 20 and not G.flag("s2_c_range"):
		G.set_flag("s2_c_range")
		G.ui.toast("SOURVILLE CONTEST WON: Candy Range! Take that, Sourville!", Color("8ef04a"))
	elif kind == "race" and value == 1 and not G.flag("s2_c_race"):
		G.set_flag("s2_c_race")
		G.ui.toast("SOURVILLE CONTEST WON: Grand Prix race! Their champion is SO sour about it.", Color("8ef04a"))


func _contests_done() -> bool:
	return G.flag("s2_c_range") and G.flag("s2_c_race") and G.flag("s2_c_battle")


func heat() -> float:
	return 1.0 if step() in [8, 9, 10] else 0.0


func draw_overlay(w: Node2D) -> void:
	if heat() <= 0.0 or G.area != "out":
		return
	w.draw_rect(Rect2(0, 0, 640, 360), Color(1.0, 0.45, 0.1, 0.12))
	for i in 18:
		var x := fmod(i * 47.0 + Time.get_ticks_msec() * 0.02, 660.0) - 10.0
		var y := 360.0 - fmod(i * 31.0 + Time.get_ticks_msec() * 0.05, 380.0)
		w.draw_line(Vector2(x, y), Vector2(x + sin(y * 0.1) * 4.0, y - 14), Color(1, 0.8, 0.5, 0.25), 2.0)


# ================================================================== people
func talk(id: String) -> bool:
	match id:
		"sourpuss":
			await t_sourpuss()
		"thief":
			await t_thief()
		"sourking":
			await t_sourking()
		_:
			return false
	return true


## Mayor hook: returns true if the story took over the conversation.
func mayor() -> bool:
	if step() != 1:
		return false
	await say("Mayor Mallow", "Oh, thank goodness, our HERO! Something terrible is happening. Every night, SPRINKLES vanish! From the bakeries, the cupcakes, even the sprinkle showers!", "mayor")
	await say("Mayor Mallow", "We found strange footprints. Green. Sticky. They smell SOUR. One's in the park, one on the bay boardwalk, and one way down in Gingerbread Village.", "mayor")
	await say("Mayor Mallow", "Please, find out who's behind this! A city without sprinkles is just... a city.", "mayor")
	set_step(2)
	return true


func t_sourpuss() -> void:
	var look := "sour"
	match step():
		0, 1, 2:
			await say("Ambassador Sourpuss", "Welcome to the Sourville Embassy. Sourville is a peaceful, totally-not-suspicious town. Please enjoy a complimentary sour gummy.", look)
		3:
			await say("Ambassador Sourpuss", "Footprints? SOUR footprints? Leading HERE? Ha! A coincidence. Sourville would NEVER steal sprinkles. We think sprinkles are... *shudder*... too sweet.", look)
			await say("Ambassador Sourpuss", "But if you insist on accusing us, prove you're worthy! Beat Sourville's three contests, and I'll tell you everything.", look)
			await say("Ambassador Sourpuss", "ONE: score 20 at the Candy Range. TWO: win a race in the Kart Grand Prix. THREE: defeat our champion, Sir Sourgrape, in a battle. Right here!", look)
			set_step(4)
		4:
			if _contests_done():
				await say("Ambassador Sourpuss", "WHAT?! You beat ALL our contests?! ...Fine. FINE! Yes, it was us! The Sour King sent the SPRINKLE THIEF to steal every sprinkle in Sprinkleton!", look)
				await say("Ambassador Sourpuss", "Without sprinkles, Sprinkleton will be just as sour as Sourville. Then EVERYONE will move to Sourville! Mwahaha... ha... sorry, I'm not good at evil laughs.", look)
				await say("Ambassador Sourpuss", "The Thief strikes again TONIGHT, at Frosting Farm. Not that I told you that. Oops.", look)
				set_step(5)
				return
			var c: int = await ask("Ambassador Sourpuss", "Contests: Range %s, Race %s, Champion %s. Want to fight our champion now?" % [
				"WON" if G.flag("s2_c_range") else "not yet", "WON" if G.flag("s2_c_race") else "not yet", "WON" if G.flag("s2_c_battle") else "not yet"],
				["Fight Sir Sourgrape!", "Later"], look)
			if c == 0 and not G.flag("s2_c_battle"):
				var r: String = await G.main.fight("sour_champ", false)
				if r == "bonk" or r == "friend":
					G.set_flag("s2_c_battle")
					await say("Ambassador Sourpuss", "Our champion... defeated?! Impossible! He trained for WEEKS. Mostly eating lemons.", look)
				elif r == "lose":
					await S.lose_wake("Sir Sourgrape puckers up and wins. So sour!")
			elif c == 0:
				await say("Ambassador Sourpuss", "You already beat him. Please stop. He's been crying into a lemon.", look)
		_:
			await say("Ambassador Sourpuss", ["Sourville and Sprinkleton are... friends now. Sweet-and-sour friends. It's a whole new flavor!", "The Sour King says hi. He's learning to like sprinkles. Slowly."].pick_random(), look)


func t_thief() -> void:
	await say("???", "WHO'S THERE?! ...Oh no. A HERO. I've got 40 bags of sprinkles and NOWHERE to hide them!", "thief")
	await say("Sprinkle Thief", "You'll never take my sprinkles! I mean, YOUR sprinkles! I mean... EN GARDE!", "thief")
	var r: String = await G.main.fight("thief", true)
	if r == "lose":
		await S.lose_wake("The Sprinkle Thief tosses sprinkles in your eyes and runs!")
		return
	if r == "flee":
		return
	Sfx.play("level")
	if r == "friend":
		await say("Sprinkle Thief", "You... you're being NICE to me? Nobody in Sourville is nice. Okay. Here: every sprinkle, back where it belongs.", "thief")
	else:
		await say("Sprinkle Thief", "OW! Okay, okay! I give up! Take the sprinkles back!", "thief")
	await say("Sprinkle Thief", "The Sour King made me do it! He's waiting at the TOP of Peppermint Peaks in his Sour Blimp. He wants Sprinkleton for himself!", "thief")
	G.coins += 1000
	G.add_jolly(40)
	await narrate("The sprinkles are saved! Every bakery in town cheers. (+1000 coins, +40 Jolly) But the Sour King is still out there...")
	set_step(6)


func t_sourking() -> void:
	await say("The Sour King", "SO! The little hero climbed MY mountain. I am the SOUR KING, ruler of Sourville! Sprinkleton will be SOUR, and everyone will move to MY town!", "sourking")
	var c: int = await ask("The Sour King", "Bow before the SOUR, child!", ["Never! Let's fight!", "...Not yet"], "sourking")
	if c != 0:
		await say("The Sour King", "HAH! Run home to your sweet little city! For now.", "sourking")
		return
	var r: String = await G.main.fight("sourking", false)
	if r == "lose":
		await S.lose_wake("The Sour King's pucker blast sends you tumbling down the mountain!")
		return
	if r == "flee":
		return
	if r == "friend":
		await say("The Sour King", "...You know, nobody ever offered to share their candy with me before. Maybe... sweet and sour could be FRIENDS?", "sourking")
	else:
		await say("The Sour King", "ARGH! Defeated by a KID! Fine! Sourville will leave Sprinkleton alone. ...Can I at least keep ONE sprinkle?", "sourking")
	G.coins += 5000
	G.add_jolly(100)
	set_step(7)
	Sfx.play_music("ending")
	await G.ui.show_banner("SPRINKLETON IS SAVED!", "The Sour King flies home in his Sour Blimp. Sprinkles for everyone! (+5000 coins)", Color("ffe066"), 4.0)
	X.check_stickers()
	G.world.update_music()


## Lumi hook for Act 3. Returns true if the story took over.
func lumi() -> bool:
	match step():
		8:
			await say("Lodge Keeper Lumi", "Phew, it's even hot up HERE! Listen: a heat monster called SIR SCORCHALOT woke up under the desert. He's melting everything!", "lady")
			await say("Lodge Keeper Lumi", "Long ago, 5 FROST CRYSTALS kept him asleep. They got scattered: the woods, a lake island, the desert, the farm fields, and right here in the Peaks.", "lady")
			await say("Lodge Keeper Lumi", "Find all 5 and bring them to me. I'll build a FROST ENGINE. Then we can cool that hothead DOWN!", "lady")
			set_step(9)
			return true
		10:
			await say("Lodge Keeper Lumi", "You found them ALL! Quick, help me build the Frost Engine!", "lady")
			await narrate("CLANK! WHIRRR! BRRRRR! The Frost Engine blasts icy wind down the mountain... and something HUGE and FIERY comes stomping up the road!")
			await say("Sir Scorchalot", "WHO DARES COOL MY BEAUTIFUL HEAT WAVE?! I'll melt your engine AND your ice cream!", "scorch")
			var r: String = await G.main.fight("scorch", false)
			if r == "lose" or r == "flee":
				await S.lose_wake("Sir Scorchalot's heat makes you all wobbly...")
				return true
			if r == "friend":
				await say("Sir Scorchalot", "...Huh. You're right. Maybe I don't have to melt things. Maybe I could... toast marshmallows? For everyone?", "scorch")
			else:
				await say("Sir Scorchalot", "Ssssss... I'm... cooling... down... Fine, I'll go back to sleep. Wake me up for marshmallow season.", "scorch")
			set_step(11)
			G.coins += 10000
			G.add_jolly(150)
			Sfx.play_music("ending")
			await G.ui.show_banner("THE MELTING IS OVER!", "Sprinkleton is cool again. You're a hero (again)! (+10,000 coins)", Color("7fd8ff"), 4.0)
			X.check_stickers()
			G.world.update_music()
			return true
	return false
