extends Node
## Money game: Gumdrop Bank (savings + stocks), Business Broker, Sugar Speedway betting,
## net worth and the road to 1,000,000. Autoloaded as "E".

const INTEREST := 0.015          # 1.5% per day on savings
const MAX_INTEREST := 20000      # per day
const MILLION := 1000000

const STOCKS := {
	"GUMY": {"name": "Gummy Corp", "start": 20.0, "vol": 0.06, "desc": "Makes gummy everything. Steady and chewy."},
	"MINT": {"name": "Peppermint Inc", "start": 45.0, "vol": 0.08, "desc": "Mints, canes, and festival floats."},
	"FIZZ": {"name": "Fizzy Pop Co", "start": 35.0, "vol": 0.05, "desc": "Barry's soda empire. Bubbly but safe."},
	"TAFY": {"name": "Taffy Tech", "start": 12.0, "vol": 0.13, "desc": "Stretchy gadgets. VERY risky. Could go to the moon."},
	"CHOC": {"name": "Choco Holdings", "start": 80.0, "vol": 0.035, "desc": "Old, rich, and boring. Melts slowly."},
}
const STOCK_ORDER := ["GUMY", "MINT", "FIZZ", "TAFY", "CHOC"]
const NEWS_UP := [
	"%s invents a candy that never runs out! Stock SOARS!",
	"Mayor Mallow says %s is 'super yummy'. Shares jump!",
	"%s opens 100 new stores across the Sugar Flats!",
	"Kids everywhere are obsessed with %s! Stock skyrockets!",
]
const NEWS_DOWN := [
	"%s accidentally made broccoli-flavored candy. Stock tumbles!",
	"A sticky scandal at %s! Shares drop!",
	"%s's factory got stuck in a giant marshmallow. Stock falls!",
	"Experts say %s is 'kinda meh'. Ouch!",
]

# id: name, price, base income/day, max count (for stackables), requirement
const BIZ := {
	"gumball": {"name": "Gumball Machines", "price": 400, "income": 22, "max": 10, "stack": true,
		"desc": "Little machines all over town. Buy up to 10! Each earns %d a day."},
	"bakery": {"name": "Sprinkle Bakery", "price": 4000, "income": 190, "max": 1, "stack": false,
		"desc": "Cupcakes, cookies, and drama. Earns %d a day."},
	"arcade": {"name": "Sugarbyte Arcade", "price": 12000, "income": 560, "max": 1, "stack": false,
		"desc": "Buy the arcade! Earns %d a day. Tilt and Bit come free."},
	"hotel": {"name": "Gumdrop Hotel", "price": 40000, "income": 1700, "max": 1, "stack": false,
		"desc": "Fancy rooms for candy tourists. Earns %d a day."},
	"factory": {"name": "The Candy Factory", "price": 90000, "income": 3900, "max": 1, "stack": false,
		"desc": "Own the whole factory! Foreman Fudge works for YOU now. Earns %d a day."},
	"park": {"name": "Peppermint Theme Park", "price": 250000, "income": 11500, "max": 1, "stack": false,
		"desc": "Turn the old Peppermint Plant into a theme park! Needs the Rumble to be over. Earns %d a day."},
}
const BIZ_ORDER := ["gumball", "bakery", "arcade", "hotel", "factory", "park"]
const BIZ_MULT := [0.0, 1.0, 1.6, 2.4]
const BIZ_UPCOST := [0.0, 0.0, 0.75, 1.5]

const RACERS := [
	{"name": "Gumdrop Gary", "col": "ff5f7a", "spd": 1.00, "luck": 0.35},
	{"name": "Licorice Lightning", "col": "d8283c", "spd": 1.06, "luck": 0.20},
	{"name": "Taffy Twister", "col": "ff9ad0", "spd": 0.96, "luck": 0.55},
	{"name": "Jawbreaker Jim", "col": "4aa8ff", "spd": 1.03, "luck": 0.25},
	{"name": "Marshmallow Molly", "col": "fff4f8", "spd": 0.92, "luck": 0.60},
	{"name": "Sour Streak", "col": "8ef04a", "spd": 1.09, "luck": 0.10},
]


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func ask(who: String, text: String, opts: Array, look: String = "") -> int:
	return await G.ui.ask(who, text, opts, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


# ================================================================== state
func bank() -> int:
	return G.xint("bank")


func stock_price(sym: String) -> float:
	var p: Dictionary = G.xdict("stock_price")
	if not p.has(sym):
		p[sym] = STOCKS[sym]["start"]
	return float(p[sym])


func shares(sym: String) -> int:
	return int(G.xdict("shares").get(sym, 0))


func biz_level(id: String) -> int:
	return int(G.xdict("biz").get(id, 0))


func biz_income(id: String) -> int:
	var lv := biz_level(id)
	if lv <= 0:
		return 0
	var b: Dictionary = BIZ[id]
	if b["stack"]:
		return int(b["income"]) * lv
	return int(round(int(b["income"]) * BIZ_MULT[mini(lv, 3)]))


func total_biz_income() -> int:
	var n := 0
	for id in BIZ:
		n += biz_income(id)
	return n


func stocks_value() -> int:
	var v := 0.0
	for s in STOCK_ORDER:
		v += shares(s) * stock_price(s)
	return int(v)


func biz_value() -> int:
	var v := 0
	for id in BIZ:
		var lv := biz_level(id)
		if lv > 0:
			var b: Dictionary = BIZ[id]
			v += int(b["price"]) * (lv if b["stack"] else 1)
	return int(v * 0.6)


func homes_value() -> int:
	var v := 0
	for id in L.HOMES:
		if L.owns(id):
			v += int(L.HOMES[id]["price"])
	return v


func net_worth() -> int:
	return G.coins + bank() + stocks_value() + biz_value() + homes_value() + (int(L.SHOP_COST[1]) if G.shop_lv > 0 else 0)


func cash_total() -> int:
	return G.coins + bank()


# ================================================================== morning
func on_morning() -> void:
	var notes := []
	# interest
	var b := bank()
	if b > 0:
		var interest := mini(int(b * INTEREST), MAX_INTEREST)
		if interest > 0:
			G.xset("bank", b + interest)
			notes.append("Bank interest: +%d coins (saved in the bank)." % interest)
	# stocks
	var news := "" if (Net.active and not Net.is_host) else _update_stocks()   # online: host moves the market
	if news != "":
		notes.append("CANDY NEWS: " + news)
	# businesses
	var inc := total_biz_income()
	if inc > 0:
		var boom := ""
		if randf() < 0.15:
			var owned := []
			for id in BIZ:
				if biz_level(id) > 0:
					owned.append(id)
			if owned.size() > 0:
				var lucky: String = owned.pick_random()
				var extra := biz_income(lucky)
				inc += extra
				boom = "  %s had a HUGE day! Double money!" % BIZ[lucky]["name"]
		G.coins += inc
		notes.append("Your businesses earned %d coins.%s" % [inc, boom])
	S.morning_notes.append_array(notes)
	check_millionaire()


func _update_stocks() -> String:
	var prices: Dictionary = G.xdict("stock_price")
	var trends: Dictionary = G.xdict("stock_trend")
	var news := ""
	var news_sym := ""
	if randf() < 0.35:
		news_sym = STOCK_ORDER.pick_random()
	for sym in STOCK_ORDER:
		var p := stock_price(sym)
		var tr := float(trends.get(sym, 0.0))
		tr = clamp(tr * 0.8 + randf_range(-0.02, 0.022), -0.06, 0.06)
		var vol: float = STOCKS[sym]["vol"]
		var change := tr + randf_range(-vol, vol)
		if sym == news_sym:
			var up := randf() < 0.55
			var big := randf_range(0.15, 0.45)
			change += big if up else -big * 0.7
			news = ((NEWS_UP if up else NEWS_DOWN).pick_random() as String) % STOCKS[sym]["name"]
		p = max(2.0, p * (1.0 + change))
		prices[sym] = snappedf(p, 0.01)
		trends[sym] = tr
	var hist: Dictionary = G.xdict("stock_hist")
	for sym in STOCK_ORDER:
		var h: Array = hist.get(sym, [])
		h.append(prices[sym])
		if h.size() > 8:
			h = h.slice(h.size() - 8)
		hist[sym] = h
	return news


func check_millionaire() -> void:
	if cash_total() >= MILLION and not G.flag("millionaire"):
		G.set_flag("millionaire")
		Sfx.play("level")
		G.ui.toast("YOU'RE A MILLIONAIRE! 1,000,000 coins! The Rumble Museum just added a golden plaque for you!", Color("ffe066"))


# ================================================================== Bank
func t_banker() -> void:
	await say("Ms. Penny", "Welcome to the Gumdrop Bank! Money in the bank grows %.1f%% every morning. And nobody can bonk it out of you at night!" % (INTEREST * 100.0), "banker")
	while true:
		var i = await G.ui.menu("GUMDROP BANK   Wallet ©%s   Bank ©%s" % [G.fmt(G.coins), G.fmt(bank())],
			["Deposit", "Withdraw", "Stock Market", "Net Worth", "Leave"], [], [
				"Put coins in the bank. They earn interest every morning.",
				"Take coins out of the bank.",
				"Buy and sell candy company shares. Prices change every morning!",
				"See everything you own, added up.", ""])
		match i:
			0:
				await _amount_flow("Deposit how much?", G.coins, _deposit)
			1:
				await _amount_flow("Withdraw how much?", bank(), _withdraw)
			2:
				await stock_market()
			3:
				await narrate("Wallet %d + Bank %d + Stocks %d + Businesses %d + Homes %d\nNET WORTH: %d coins" % [
					G.coins, bank(), stocks_value(), biz_value(), homes_value(), net_worth()])
				if not G.flag("millionaire"):
					await narrate("Coins in wallet + bank: %d / 1,000,000. %s" % [cash_total(), _million_tip()])
			_:
				break
	await say("Ms. Penny", "Have a sweet day! Spend wisely. Or don't. I'm a banker, not your mom.", "banker")


func _deposit(n: int) -> void:
	G.coins -= n
	G.xset("bank", bank() + n)


func _withdraw(n: int) -> void:
	G.xset("bank", bank() - n)
	G.coins += n


func _million_tip() -> String:
	if total_biz_income() == 0:
		return "Tip: buy businesses from Mr. Bigsby. They pay every morning!"
	if bank() < 5000:
		return "Tip: big savings grow fast with daily interest."
	return "Keep going! Upgrade your businesses."


func _amount_flow(title: String, maxv: int, apply: Callable) -> void:
	if maxv <= 0:
		Sfx.play("wrong")
		await narrate("There's nothing to move!")
		return
	var amounts := []
	for a in [10, 100, 1000, 10000, 100000]:
		if a < maxv:
			amounts.append(a)
	amounts.append(maxv)
	var labels := []
	for a in amounts:
		labels.append("ALL (%d)" % a if a == maxv else str(a))
	var i = await G.ui.menu(title, labels)
	if i < 0:
		return
	apply.call(int(amounts[i]))
	Sfx.play("coin")


func stock_market() -> void:
	while true:
		var opts := []
		var right := []
		var descs := []
		for sym in STOCK_ORDER:
			var h: Array = G.xdict("stock_hist").get(sym, [])
			var arrow := ""
			if h.size() >= 2:
				arrow = " ^" if float(h[-1]) >= float(h[-2]) else " v"
			opts.append("%s %s" % [sym, STOCKS[sym]["name"]])
			right.append("©%.2f%s" % [stock_price(sym), arrow])
			descs.append("%s  You own %d shares (worth %d)." % [STOCKS[sym]["desc"], shares(sym), int(shares(sym) * stock_price(sym))])
		opts.append("Done")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("STOCK MARKET   Wallet ©%s" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= STOCK_ORDER.size():
			return
		var sym2: String = STOCK_ORDER[i]
		var c = await G.ui.menu("%s @ ©%.2f" % [STOCKS[sym2]["name"], stock_price(sym2)], ["Buy", "Sell", "Back"])
		if c == 0:
			var can := int(G.coins / stock_price(sym2))
			await _shares_flow(sym2, can, true)
		elif c == 1:
			await _shares_flow(sym2, shares(sym2), false)


func _shares_flow(sym: String, maxn: int, buying: bool) -> void:
	if maxn <= 0:
		Sfx.play("wrong")
		await narrate("You can't afford any shares." if buying else "You don't own any shares of that.")
		return
	var amounts := []
	for a in [1, 10, 100, 1000, 10000]:
		if a < maxn:
			amounts.append(a)
	amounts.append(maxn)
	var labels := []
	for a in amounts:
		labels.append(("MAX (%d)" % a) if a == maxn else "%d shares" % a)
	var i = await G.ui.menu("%s how many?" % ("Buy" if buying else "Sell"), labels)
	if i < 0:
		return
	var n: int = amounts[i]
	var p := stock_price(sym)
	var sh: Dictionary = G.xdict("shares")
	var cost: Dictionary = G.xdict("share_cost")
	if buying:
		var total := int(ceil(n * p))
		if total > G.coins:
			return
		G.coins -= total
		sh[sym] = shares(sym) + n
		cost[sym] = float(cost.get(sym, 0.0)) + total
		Sfx.play("coin")
		G.ui.toast("Bought %d %s shares for %d coins." % [n, sym, total], Color("8ef04a"))
	else:
		var have := shares(sym)
		var avg: float = float(cost.get(sym, 0.0)) / maxi(1, have)
		var gain := int(n * p)
		var profit := int(gain - avg * n)
		G.coins += gain
		sh[sym] = have - n
		cost[sym] = float(cost.get(sym, 0.0)) - avg * n
		Sfx.play("coin")
		if profit > 0:
			G.xset("stock_profit", G.xint("stock_profit") + profit)
		G.ui.toast("Sold %d %s shares for %d coins (%s%d profit)." % [n, sym, gain, "+" if profit >= 0 else "", profit],
			Color("8ef04a") if profit >= 0 else Color("ff8f6a"))
	check_millionaire()


# ================================================================== Business Broker
func t_broker() -> void:
	await say("Mr. Bigsby", "Bigsby's the name, BUSINESS is the game! Buy a business and it pays you every single morning. That's how you get to a MILLION, kid.", "broker")
	if G.age < 2 and not G.flag("broker_kid_ok"):
		G.set_flag("broker_kid_ok")
		await say("Mr. Bigsby", "You're a bit young for business... but your money's as good as anyone's! Heh heh.", "broker")
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in BIZ_ORDER:
			var b: Dictionary = BIZ[id]
			var lv := biz_level(id)
			if b["stack"]:
				opts.append("%s (%d/%d)" % [b["name"], lv, b["max"]])
				right.append("MAX" if lv >= int(b["max"]) else "©%d" % G.price(b["price"]))
				descs.append((b["desc"] as String) % b["income"] + "  Now earning %d/day." % biz_income(id))
			elif lv == 0:
				opts.append(b["name"])
				right.append("©%d" % G.price(b["price"]))
				descs.append((b["desc"] as String) % b["income"])
			else:
				opts.append("%s  Lv %d" % [b["name"], lv])
				right.append("MAX" if lv >= 3 else "UP ©%d" % _upcost(id))
				descs.append("You own this! Earning %d/day. %s" % [biz_income(id),
					"Upgrade to earn %d/day." % int(round(int(b["income"]) * BIZ_MULT[lv + 1])) if lv < 3 else "Fully upgraded!"])
		opts.append("Leave")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("BUSINESSES  ©%s/day  Wallet ©%s" % [G.fmt(total_biz_income()), G.fmt(G.coins)], opts, right, descs)
		if i < 0 or i >= BIZ_ORDER.size():
			break
		await _buy_biz(BIZ_ORDER[i])
	await say("Mr. Bigsby", "Pleasure doing business! Ka-CHING!", "broker")


func _upcost(id: String) -> int:
	var lv := biz_level(id)
	return int(G.price(BIZ[id]["price"]) * BIZ_UPCOST[mini(lv + 1, 3)])


func _buy_biz(id: String) -> void:
	var b: Dictionary = BIZ[id]
	var lv := biz_level(id)
	var bz: Dictionary = G.xdict("biz")
	if id == "park" and not G.flag("boss_done"):
		await say("Mr. Bigsby", "The Peppermint Plant? With General Grumblecane in there rumbling every night? No way! End the Rumble first.", "broker")
		return
	var cost := 0
	if b["stack"] or lv == 0:
		if b["stack"] and lv >= int(b["max"]):
			await narrate("You already own the max number!")
			return
		cost = G.price(b["price"])
	else:
		if lv >= 3:
			await narrate("That business is fully upgraded!")
			return
		cost = _upcost(id)
	if G.coins < cost:
		Sfx.play("wrong")
		await say("Mr. Bigsby", "That's %d coins, kid. Come back with a fatter wallet! (Tip: you can withdraw from the bank.)" % cost, "broker")
		return
	G.coins -= cost
	bz[id] = lv + 1
	Sfx.play("level")
	if lv == 0 or b["stack"]:
		await say("Mr. Bigsby", "SOLD! The %s is yours. It'll pay out every morning!" % b["name"], "broker")
	else:
		await say("Mr. Bigsby", "UPGRADED! The %s is now level %d!" % [b["name"], lv + 1], "broker")
	G.add_jolly(5)


# ================================================================== Sugar Speedway
func racer_odds() -> Array:
	# Today's odds: based on speed, plus a little daily form
	var form: Dictionary = G.xdict("race_form")
	if int(form.get("day", -1)) != G.day:
		form["day"] = G.day
		for i in RACERS.size():
			form[str(i)] = randf_range(-0.04, 0.04)
	var power := []
	var total := 0.0
	for i in RACERS.size():
		var pw: float = pow(float(RACERS[i]["spd"]) + float(form[str(i)]), 18.0)
		power.append(pw)
		total += pw
	var odds := []
	for pw in power:
		var chance: float = pw / total
		odds.append(clampf(snappedf(0.9 / chance, 0.5), 1.5, 25.0))
	return odds


func pick_winner() -> int:
	var form: Dictionary = G.xdict("race_form")
	racer_odds()
	var power := []
	var total := 0.0
	for i in RACERS.size():
		var pw: float = pow(float(RACERS[i]["spd"]) + float(form[str(i)]), 18.0)
		power.append(pw)
		total += pw
	var r := randf() * total
	for i in power.size():
		r -= power[i]
		if r <= 0.0:
			return i
	return power.size() - 1


func racer_strengths() -> Array:
	var form: Dictionary = G.xdict("race_form")
	racer_odds()
	var out := []
	for i in RACERS.size():
		out.append(float(RACERS[i]["spd"]) + float(form.get(str(i), 0.0)))
	return out


func t_bookie() -> void:
	await say("Bettina Bet", "Welcome to the SUGAR SPEEDWAY! Six candies, one track, ZERO rules! Pick a racer, place a bet, and cheer!", "bookie")
	if G.is_night():
		await say("Bettina Bet", "No races at night. The track lights attract too many rumblers.", "bookie")
		return
	while true:
		var odds := racer_odds()
		var opts := []
		var right := []
		var descs := []
		for i in RACERS.size():
			opts.append(RACERS[i]["name"])
			right.append("%sx" % str(odds[i]))
			descs.append("Win pays %s times your bet. %s" % [str(odds[i]), _racer_blurb(i)])
		opts.append("Leave")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("SUGAR SPEEDWAY   Wallet ©%s" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= RACERS.size():
			break
		var bets := []
		for a in [10, 50, 100, 500, 1000, 5000, 25000]:
			if a <= G.coins:
				bets.append(a)
		if bets.is_empty():
			await say("Bettina Bet", "You need at least 10 coins to bet, sugar.", "bookie")
			continue
		var labels := []
		for a in bets:
			labels.append("©%d" % a)
		var bi = await G.ui.menu("Bet on %s (%sx)" % [RACERS[i]["name"], str(odds[i])], labels)
		if bi < 0:
			continue
		var bet: int = bets[bi]
		G.coins -= bet
		Sfx.play("coin")
		var winner := pick_winner()
		await G.main.play_race(i, winner)
		G.clock = fmod(G.clock + 30.0, 1440.0)
		G.xset("races", G.xint("races") + 1)
		G.bump("race")
		if winner == i:
			var win := int(bet * float(odds[i]))
			G.coins += win
			Sfx.play("level")
			if float(odds[i]) >= 5.0:
				G.set_flag("long_shot")
			G.xset("race_wins", G.xint("race_wins") + 1)
			await say("Bettina Bet", "WINNER WINNER! %s takes it! You win %d coins!" % [RACERS[i]["name"], win], "bookie")
			check_millionaire()
		else:
			await say("Bettina Bet", "%s wins! Better luck next time, sugar." % RACERS[winner]["name"], "bookie")
	await say("Bettina Bet", "Come back and race again!", "bookie")


func _racer_blurb(i: int) -> String:
	return ["Reliable. Bouncy. Loves his mom.", "Fast, but sometimes forgets which way is forward.", "Slow... unless she does the TWIST.",
		"Hard to stop once he's rolling.", "Very slow. Very fluffy. Very lucky.", "The fastest racer. Also the sourest loser."][i]
