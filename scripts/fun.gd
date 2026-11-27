extends Node
## v1.0: Candy Range (bubble-gun shooting gallery + attendant job + bubble guns),
## Candy Crazy (a candy rage room), Sugar Salon (change your look) and the Fountain of Youth rebirth.
## Autoload "Fun".

const GUNS := ["bubble_gun", "bubble_blaster", "mega_bubbler"]


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


func talk(id: String) -> bool:
	match id:
		"pop": await t_pop()
		"smashley": await t_smashley()
		"sasha": await Look.salon()
		_:
			return false
	return true


func npc_has_news(id: String) -> bool:
	match id:
		"pop", "smashley", "sasha":
			return not G.flag(id + "_met")
	return false


func gun_level() -> int:
	var best := 0
	for i in GUNS.size():
		if G.weapon == GUNS[i] or G.xdict("guns").has(GUNS[i]):
			best = i + 1
	return best


# ================================================================== Candy Range
func t_pop() -> void:
	var look := "freezy"
	if not G.flag("pop_met"):
		G.set_flag("pop_met")
		G.set_flag("range_met")
		await say("Bubbles McPop", "POP POP POP! Welcome to the CANDY RANGE! Pop the gummy targets with a bubble gun. Don't pop the SOUR ones, they pop back!", look)
		await say("Bubbles McPop", "Play for fun, work a shift as my range attendant, or buy your very own bubble gun. They work in battles too!", look)
	while true:
		var best := G.xint("range_best")
		var c: int = await ask("Bubbles McPop", "What'll it be? (Best score: %d)" % best, ["Play (10 coins)", "Work a shift (attendant)", "Buy a bubble gun", "Leave"], look)
		match c:
			0:
				if not S.pay(G.price(10)):
					await say("Bubbles McPop", "10 coins a round, sharpshooter!", look)
					continue
				var sc: int = await G.main.play_mini_p("range", {"gun": gun_level()})
				await _range_result(sc, false)
			1:
				if G.is_night():
					await say("Bubbles McPop", "We're closed for shifts at night. Come back in the morning!", look)
					continue
				await say("Bubbles McPop", "Attendant shift! Show the customers how it's done. Every pop earns you pay!", look)
				var sc2: int = await G.main.play_mini_p("range", {"gun": gun_level(), "shift": true})
				var pay := G.job_pay("range", sc2 * 3 + 10)
				J._pay_shift("range", pay, 60.0)
				await say("Bubbles McPop", "%d pops! Here's your pay: %d coins. Nice shootin'!" % [sc2, pay], look)
				await _range_result(sc2, true)
			2:
				await _gun_shop(look)
			_:
				return


func _range_result(score: int, shift: bool) -> void:
	G.bump("range")
	Story2.contest("range", score)
	if score > G.xint("range_best"):
		G.xset("range_best", score)
		Sfx.play("level")
		G.ui.toast("NEW RANGE RECORD: %d!" % score, Color("ffe066"))
	if not shift and score >= 25:
		G.add_item("candy_floss")
		G.ui.toast("Prize for 25+ pops: Candy Floss!", Color("8ef04a"))
	X.check_stickers()


func _gun_shop(look: String) -> void:
	var opts := []
	var right := []
	var descs := []
	for g in GUNS:
		var wd: Dictionary = Data.WEAPONS[g]
		opts.append(wd["name"])
		right.append("EQUIPPED" if G.weapon == g else ("OWNED" if G.xdict("guns").has(g) else "©%d" % G.price(int(wd["price"]))))
		descs.append(str(wd["desc"]) + " Better guns make bigger bubbles at the Range too!")
	opts.append("Back")
	right.append("")
	descs.append("")
	var i = await G.ui.menu("BUBBLE GUNS   (©%s)" % G.fmt(G.coins), opts, right, descs)
	if i < 0 or i >= GUNS.size():
		return
	var g2: String = GUNS[i]
	if not G.xdict("guns").has(g2):
		if not S.pay(G.price(int(Data.WEAPONS[g2]["price"]))):
			await say("Bubbles McPop", "Not enough coins for that one!", look)
			return
		G.xdict("guns")[g2] = true
		Sfx.play("level")
	G.weapon = g2
	await say("Bubbles McPop", "The %s is yours and equipped! Bubble 'em good. (ATK %d)" % [Data.WEAPONS[g2]["name"], int(Data.WEAPONS[g2]["atk"])], look)


# ================================================================== Candy Crazy (rage room)
func t_smashley() -> void:
	var look := "jock"
	if not G.flag("smashley_met"):
		G.set_flag("smashley_met")
		await say("Smashley", "WELCOME TO CANDY CRAZY! Got the grumpies? Grab a rock candy hammer and SMASH some candy! Gumball vases! Chocolate TVs! Lollipop lamps! It's all candy, so it's all fine!", look)
	var c: int = await ask("Smashley", "Smash session? 30 seconds of pure candy chaos! (Best: %d smashed)" % G.xint("crazy_best"), ["SMASH! (15 coins)", "Not now"], look)
	if c != 0:
		return
	if not S.pay(G.price(15)):
		await say("Smashley", "15 coins, smasher!", look)
		return
	var n: int = await G.main.play_mini_p("rage", {})
	G.bump("smash", n)
	G.add_jolly(clampi(int(n / 8), 1, 6))
	if n > G.xint("crazy_best"):
		G.xset("crazy_best", n)
		G.ui.toast("NEW SMASH RECORD: %d!" % n, Color("ffe066"))
	await say("Smashley", "%d things SMASHED! Feel better? You look better. All sticky, but better." % n, look)
	X.check_stickers()


# ================================================================== Rebirth (Fountain of Youth decoration)
func rebirths() -> int:
	return G.xint("rebirths")


## Smarts you earn are multiplied by this (+50% per rebirth).
func smarts_mult() -> float:
	return 1.0 + 0.5 * rebirths()


## Job pay is multiplied by this (+25% per rebirth).
func pay_mult() -> float:
	return 1.0 + 0.25 * rebirths()


func fountain() -> void:
	if G.age < 2:
		await narrate("The Fountain of Youth bubbles with sparkly rainbow water. It only works on grown-ups. (Come back when you're an Adult!)")
		return
	var n := rebirths()
	var c: int = await ask("", "THE FOUNTAIN OF YOUTH. Drink, and become a KID again! You keep EVERYTHING (money, homes, cars, friends). Only your age resets. Each rebirth: +25 Smarts, Smarts earned 50%% faster, and +25%% pay at every job. (Rebirths so far: %d)" % n, ["Drink! Be a kid again!", "Not yet"])
	if c != 0:
		return
	await G.ui.fade_to(1.0, 0.8)
	Sfx.play("heal")
	G.age = 0
	G.life_day = 0
	G.xset("rebirths", n + 1)
	G.smarts += 25
	G.hp = G.max_hp()
	await G.ui.fade_to(0.0, 0.8)
	await G.ui.show_banner("REBORN!", "You're a kid again! Rebirth #%d: Smarts earned x%s, job pay x%s" % [n + 1, str(smarts_mult()), str(pay_mult())], Color("ff9ad0"), 3.5)
	X.check_stickers()
