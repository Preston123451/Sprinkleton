extends Node2D
## Turn-based candy battles. BONK (timing bar), CHAT (befriend), SNACK, CHILL.
## Enemy turns: dodge candy with your little gumdrop.

signal _choice(i)
signal _aim_done(mult)
signal _dodge_done

const TEXT_BOX := Rect2(30, 158, 580, 94)
const BTN_NAMES := ["BONK", "CHAT", "SNACK", "CHILL"]
const BTN_COLS := ["ff8f6a", "ffe066", "8ef04a", "ff8fb0"]

var e := {}            # enemy runtime
var eid := ""
var state := ""        # "", "main", "aim", "dodge", "text"
var sel := 0
var flavor := ""
var t := 0.0
var shake := 0.0
var flash := 0.0
var aim_x := 0.0
var aim_hit := -1.0
var arena := Rect2()
var soul := Vector2.ZERO
var invuln := 0.0
var dodge_t := 0.0
var dodge_len := 5.0
var pattern := ""
var pattern2 := ""
var spawn_acc := {}
var proj: Array = []
var spiral_a := 0.0
var shield := false
var burp := false
var rocket := false
var bubble := false
var turn := 0
var boss_used := {}
var night := false
var dmg_pops: Array = []
var result_text := ""
# online co-op
var bid := 0
var net_turn := 1
var stage := 1
var waiting := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


# ================================================================== ENTRY
func fight(id: String, is_night: bool = true, battle_id: int = 0, joined: bool = false) -> String:
	eid = id
	bid = battle_id
	stage = 1
	net_turn = 1
	waiting = false
	var d: Dictionary = Data.ENEMIES[id]
	e = {"name": d["name"], "sprite": d["sprite"], "hp": d["hp"], "max": d["hp"], "atk": d["atk"], "chill": 0}
	if id == "boss":
		e["atk"] = 11
	if bid > 0:
		# multiplayer: tougher, and the host keeps the real HP / chill
		e["atk"] = int(e["atk"]) + (2 if id == "boss" else 1)
		var st: Dictionary = Net.battles.get(bid, {})
		if not st.is_empty():
			e["hp"] = int(st["hp"])
			e["max"] = int(st["max"])
			e["chill"] = int(st["chill"])
			net_turn = int(st["turn"])
			stage = int(st.get("stage", 1))
			if stage == 2:
				_make_mega()
	night = is_night
	sel = 0
	turn = 0
	boss_used = {}
	proj.clear()
	dmg_pops.clear()
	shield = false
	burp = false
	rocket = false
	bubble = false
	visible = true
	G.mode = "battle"
	G.clear_input()
	Sfx.play_music("boss" if id in ["boss", "hero"] else "battle")
	G.ui.box_override = TEXT_BOX
	G.ui.clear_toasts()
	flavor = d["flavor"][0]
	await G.ui.fade_to(0.0, 0.2)
	if joined:
		var stj: Dictionary = Net.battles.get(bid, {})
		await say("You rush in to help %s! %s" % [stj.get("starter", "your friend"), d["intro"]])
	else:
		await say(d["intro"])
	if bid > 0:
		var names: Array = Net.battles.get(bid, {}).get("names", [])
		if names.size() > 1:
			await say("TEAM FIGHT! %s vs %s! (It's tougher with more players.)" % [" & ".join(PackedStringArray(names)), e["name"]])
	var res := await _loop()
	if bid > 0:
		Net.battle_leave(bid)
	G.ui.box_override = Rect2()
	visible = false
	state = ""
	return res


func say(txt: String) -> void:
	state = "text"
	await G.ui.say("", txt)


# ================================================================== LOOP
func _loop() -> String:
	var d: Dictionary = Data.ENEMIES[eid]
	while true:
		turn += 1
		var done := ""
		var acted := false
		var mode := ""   # "bonk" / "chat" / "other"
		var hp0: int = e["hp"]
		var ch0: int = e["chill"]
		while not acted:
			var c := await _choose_main()
			if c == 0:
				var mult := await _aim()
				mode = "bonk"
				acted = true
				if mult <= 0.0:
					await say("You swing your %s... and miss! Whoosh!" % Data.WEAPONS[G.weapon]["name"])
				else:
					var dmg := int(round(G.atk() * mult)) + randi() % 2
					if rocket:
						dmg *= 2
						rocket = false
					dmg = max(1, dmg)
					e["hp"] = max(0, e["hp"] - dmg)
					shake = 0.35
					flash = 0.2
					Sfx.play("bonk")
					dmg_pops.append({"txt": str(dmg), "t": 0.0, "col": Color("ffe066") if mult >= 1.5 else Color("ffffff")})
					var crit := " CRITICAL BONK!" if mult >= 1.5 else ""
					await say("You bonk %s with your %s! %d damage!%s" % [e["name"], Data.WEAPONS[G.weapon]["name"], dmg, crit])
					if e["hp"] <= 0:
						done = "bonk"
			elif c == 1:
				var r := await _chat()
				if r:
					acted = true
					mode = "chat"
			elif c == 2:
				var r2 := await _snack()
				if r2:
					acted = true
					mode = "other"
			elif c == 3:
				var r3 := await _chill_menu()
				if r3 != "":
					acted = true
					mode = "other"
					if r3 == "friend" or r3 == "flee":
						done = r3
		if done == "":
			done = await _allies(mode)
		if done == "":
			if night and eid != "boss" and G.helpers.size() > 0 and randf() < 0.2:
				var h: String = G.helpers.pick_random()
				e["chill"] = min(100, e["chill"] + 15)
				await say("Your friend %s cheers for you from the bushes! %s calms down a bit. (+15 Chill)" % [h, e["name"]])
		if bid > 0:
			if done == "flee":
				return await _finish("flee")
			var st: Dictionary = await _coop_sync(int(e["hp"]) - hp0, int(e["chill"]) - ch0, done)
			done = str(st.get("result", ""))
			if done == "":
				pass
		if done != "":
			return await _finish(done)
		# enemy turn
		if burp:
			burp = false
			await say("%s is too busy laughing at your burp to attack!" % e["name"])
		else:
			await _enemy_turn()
			if G.hp <= 0:
				G.hp = 0
				await say("Oof! You're all out of HP..." + (" Your friends will have to finish without you!" if bid > 0 and Net.battles.get(bid, {}).get("parts", []).size() > 1 else ""))
				return "lose"
		var fl: Array = d["flavor"]
		flavor = fl.pick_random()
		if e["chill"] >= 100:
			flavor = d["chill_text"] + "  (Try CHILL > Befriend!)"
	return "flee"


func _finish(done: String) -> String:
	var d: Dictionary = Data.ENEMIES[eid]
	if eid == "boss" or eid == "hero":
		return done
	if done == "bonk":
		var coins := randi_range(d["coins"][0], d["coins"][1])
		G.coins += coins
		G.bonks += 1
		G.bump("bonk")
		Sfx.play("coin")
		await say("%s  (+%d coins, +%d Jolly)" % [d["bonk_text"], coins, d["jolly_bonk"]])
		G.add_jolly(d["jolly_bonk"])
	elif done == "friend":
		G.befriends += 1
		G.bump("befriend")
		if not (d["name"] in G.helpers):
			G.helpers.append(d["name"])
		Sfx.play("friend")
		await say("%s  You made a friend! (+%d Jolly)" % [d["friend_text"], d["jolly_friend"]])
		G.add_jolly(d["jolly_friend"])
	elif done == "flee":
		await say("You ran away! Your legs are very fast. Like, impressively fast.")
	return done


# ================================================================== ONLINE CO-OP
func _coop_sync(dhp: int, dchill: int, done: String) -> Dictionary:
	waiting = true
	state = "wait"
	var st: Dictionary = await Net.battle_turn(bid, net_turn, dhp, dchill, done)
	waiting = false
	if st.has("hp"):
		e["hp"] = int(st["hp"])
		e["max"] = int(st["max"])
		e["chill"] = int(st["chill"])
		net_turn = int(st.get("turn", net_turn + 1))
		if int(st.get("stage", 1)) > stage:
			stage = int(st["stage"])
			await _stage_two()
	return st


func _make_mega() -> void:
	e["name"] = "MEGA GRUMBLECANE"
	e["atk"] = int(e["atk"]) + 3
	boss_used = {}


func _stage_two() -> void:
	shake = 0.6
	flash = 0.5
	Sfx.play("crash")
	await say("General Grumblecane: ENOUGH! You think you can beat me with your FRIENDS?! Then I'll get... BIGGER!")
	_make_mega()
	shake = 0.8
	flash = 0.6
	Sfx.play("bell", 0.7)
	await say("Grumblecane slurps a whole bucket of peppermint syrup and grows THREE TIMES TALLER! STAGE 2: MEGA GRUMBLECANE!")


func waiting_names() -> String:
	var st: Dictionary = Net.battles.get(bid, {})
	var out := []
	var parts: Array = st.get("parts", [])
	var acted: Array = st.get("acted", [])
	for p in parts:
		if not (p in acted) and p != Net.my_id:
			out.append(str(Net.roster.get(p, "?")))
	return ", ".join(PackedStringArray(out))


# ================================================================== MAIN MENU
func _choose_main() -> int:
	state = "main"
	var r = await _choice
	return int(r)


func _process(delta: float) -> void:
	t += delta
	if not visible:
		return
	queue_redraw()
	shake = max(0.0, shake - delta)
	flash = max(0.0, flash - delta)
	for p in dmg_pops:
		p["t"] += delta
	dmg_pops = dmg_pops.filter(func(p): return p["t"] < 1.0)
	match state:
		"main":
			if G.take("left"):
				sel = (sel + 3) % 4
				Sfx.play("blip")
			if G.take("right"):
				sel = (sel + 1) % 4
				Sfx.play("blip")
			if G.take("ok"):
				Sfx.play("select")
				state = ""
				_choice.emit(sel)
		"aim":
			aim_x += delta * 1.25
			if G.take("ok"):
				var off: float = abs(aim_x - 0.5) * 2.0
				var mult: float = 1.6 if off < 0.08 else lerpf(1.3, 0.45, clampf(off, 0.0, 1.0))
				aim_hit = 0.4
				state = "aim_hold"
				_aim_finish(mult)
			elif aim_x >= 1.0:
				state = ""
				_aim_done.emit(0.0)
		"dodge":
			_update_dodge(delta)


## Phones: tap a big battle button to pick it, or tap anywhere to stop the aim bar.
func tap_at(gp: Vector2) -> bool:
	if state == "main":
		for i in 4:
			if Rect2(30 + i * 148, 290, 136, 50).has_point(gp):
				sel = i
				G.inject["ok"] = true
				return true
	elif state == "aim":
		G.inject["ok"] = true
		return true
	return false


func _aim_finish(mult: float) -> void:
	await get_tree().create_timer(0.35).timeout
	state = ""
	_aim_done.emit(mult)


func _aim() -> float:
	aim_x = 0.0
	aim_hit = -1.0
	state = "aim"
	var m = await _aim_done
	return float(m)


# ================================================================== CHAT
func _chat() -> bool:
	if eid == "boss":
		return await _boss_chat()
	var acts: Array = Data.ENEMIES[eid]["acts"]
	var names := []
	for a in acts:
		names.append(a["name"])
	state = "sub"
	var i = await G.ui.menu("CHAT with " + e["name"], names)
	if i < 0:
		return false
	var a: Dictionary = acts[i].duplicate()
	if eid == "hero" and a["name"] == "Remember the Lollipop":
		if G.flag("gus_gave"):
			a["chill"] = 35
			a["text"] = "'Remember when you were little, and I gave you my lollipop?' Gus's lip wobbles. 'I... I still have the stick.'"
		else:
			a["chill"] = 10
			a["text"] = "'Remember the lollipop?' Gus frowns. 'You mean the one you DIDN'T give me?' Hmm. Awkward."
	var gain: int = a["chill"]
	# repeating the same thing works less well
	var key := "used_%d" % i
	if gain > 0 and boss_used.get(key, 0) > 0:
		gain = int(gain * 0.6)
	boss_used[key] = boss_used.get(key, 0) + 1
	e["chill"] = clampi(e["chill"] + gain, 0, 100)
	var txt: String = a["text"]
	if gain > 0:
		txt += "  (+%d Chill)" % gain
		Sfx.play("heal")
	else:
		txt += "  (%d Chill)" % gain
		Sfx.play("wrong")
	await say(txt)
	return true


func _boss_chat() -> bool:
	var opts := []
	var keys := []
	opts.append("Ask Why He's Angry"); keys.append("why")
	opts.append("Compliment Stripes"); keys.append("stripes")
	opts.append("Peppermint Joke"); keys.append("joke")
	if G.has_item("old_poster") and not boss_used.has("poster"):
		opts.append("Show Old Poster"); keys.append("poster")
	if G.has_item("apology") and not boss_used.has("letter"):
		opts.append("Read Mayor's Letter"); keys.append("letter")
	if (G.helpers.size() > 0 or G.party.size() > 0) and not boss_used.has("friends"):
		opts.append("Call Your Friends"); keys.append("friends")
	if e["chill"] >= 50 and not boss_used.has("parade"):
		opts.append("Invite to a Parade"); keys.append("parade")
	state = "sub"
	var i = await G.ui.menu("CHAT with General Grumblecane", opts)
	if i < 0:
		return false
	var k: String = keys[i]
	var gain := 0
	var txt := ""
	match k:
		"why":
			if not boss_used.has("why"):
				gain = 12
				txt = "'Why am I angry?! Ten years ago, Sprinkleton had PEPPERMINT DAY. I was the STAR! Then they just... forgot. Nobody comes to see me anymore!'"
			else:
				gain = 4
				txt = "Grumblecane: 'I already TOLD you! Hmph.' He sniffs a little."
		"stripes":
			if not boss_used.has("stripes"):
				gain = 15
				txt = "'Those are the crispiest stripes I've ever seen.' Grumblecane blushes... redder? Hard to tell."
			else:
				gain = 5
				txt = "You compliment his stripes again. He pretends not to care. He cares."
		"joke":
			var jokes := [
				"'What do you call a candy cane with no friends? Me! ...wait, that's sad.' Grumblecane snorts a tiny laugh.",
				"'Why did the candy cane go to school? To get a little more MINT-elligent!' Grumblecane's mustache twitches.",
				"'What's a candy cane's favorite dance? The hook-y pokey!' Grumblecane: 'Pfft. ...heh.'",
				"'Knock knock.' 'WHO'S THERE?!' 'Pepper.' 'PEPPER WHO?' 'Pepper-MINT to meet you!' He groans. But he's smiling.",
			]
			gain = 8
			txt = jokes[randi() % jokes.size()]
		"poster":
			gain = 35
			txt = "You show him the Old Poster. 'PEPPERMINT DAY... Starring ME.' His eyes go wobbly. 'You... kept this?'"
		"letter":
			gain = 35
			txt = "You read Mayor Mallow's letter: 'We're sorry we forgot you. Sprinkleton needs you.' Grumblecane sniffles VERY loudly."
		"friends":
			var n := G.helpers.size() + G.party.size()
			gain = mini(10 + n * 4, 35)
			txt = "You shout for your friends! %d candy pals pop in to cheer. Grumblecane is SHOCKED. 'They... like YOU? And you like... ME?'" % n
		"parade":
			gain = 25
			txt = "'What if the Rumble was a PARADE instead? With YOU leading it?' Grumblecane gasps. 'A... parade?'"
	boss_used[k] = true
	e["chill"] = clampi(e["chill"] + gain, 0, 100)
	Sfx.play("heal")
	await say(txt + "  (+%d Chill)" % gain)
	return true


# ================================================================== SNACK
func _snack() -> bool:
	var ids := []
	var names := []
	var right := []
	var descs := []
	for id in G.items:
		var it: Dictionary = Data.ITEMS[id]
		if it["kind"] == "heal" or it["kind"] == "battle":
			ids.append(id)
			names.append(it["name"])
			right.append("x%d" % G.items[id])
			descs.append(it["desc"])
	state = "sub"
	var i = await G.ui.menu("SNACK", names, right, descs)
	if i < 0:
		return false
	var id: String = ids[i]
	var it2: Dictionary = Data.ITEMS[id]
	G.use_item(id)
	match id:
		"burp_blaster":
			burp = true
			Sfx.play("hurt", 0.5)
			await say("You chug the Burp Blaster... BUUUUUURRRRP! %s is speechless!" % e["name"])
		"rocket_root":
			rocket = true
			Sfx.play("level")
			await say("You drink the Rocket Root Beer! Your next BONK will be DOUBLE strength!")
		"bubble_tea":
			bubble = true
			Sfx.play("pop")
			await say("You sip Bubble Tea and blow a giant bubble shield! (Half damage this turn)")
		"chill_soda":
			e["chill"] = min(100, e["chill"] + 40)
			Sfx.play("heal")
			await say("You share a Chill Soda with %s. Ahhh. Refreshing. (+40 Chill)" % e["name"])
		_:
			var healed := G.heal(int(it2.get("heal", 10)))
			Sfx.play("heal")
			await say("You eat the %s. Yum! You recover %d HP." % [it2["name"], healed])
	return true


# ================================================================== CHILL
func _chill_menu() -> String:
	var opts := ["Befriend"]
	if not (eid in ["boss", "pete", "hero"]):
		opts.append("Run Away")
	state = "sub"
	var i = await G.ui.menu("CHILL", opts, [], [
		"If they're chill enough (Chill bar full), become friends! Befriending makes the city like you more.",
		"Try to run away. Works most of the time."])
	if i < 0:
		return ""
	if i == 0:
		if e["chill"] >= 100:
			return "friend"
		Sfx.play("wrong")
		await say("You offer a high-five. %s isn't chill enough yet! (Use CHAT to fill the Chill bar)" % e["name"])
		return "tried"
	if randf() < 0.65:
		return "flee"
	Sfx.play("wrong")
	await say("You try to run, but %s blocks the way!" % e["name"])
	return "tried"


# ================================================================== ALLIES
func _allies(mode: String) -> String:
	var lines := []
	for f in G.party:
		var fd: Dictionary = Data.FRIENDS[f]
		match f:
			"pip", "taffy":
				if mode == "chat":
					var g: int = fd["chill"]
					e["chill"] = min(100, e["chill"] + g)
					lines.append("%s %s (+%d Chill)" % [fd["name"], "cheers you on!" if f == "pip" else "gives a stretchy hug!", g])
				elif mode == "bonk":
					var dmg: int = fd["bonk"] + int(G.lv / 3)
					e["hp"] = max(0, e["hp"] - dmg)
					lines.append("%s %s %d damage!" % [fd["name"], "tosses a gumball!" if f == "pip" else "does a taffy slap!", dmg])
			"choco":
				shield = true
				if turn == 1:
					lines.append("Sir Choco raises his chocolate shield for you!")
			"fizz":
				var h := G.heal(4 + int(G.lv / 2))
				if h > 0:
					lines.append("Fizz sprays you with healing soda! (+%d HP)" % h)
	if lines.size() > 0:
		shake = 0.15 if mode == "bonk" else 0.0
		await say("\n".join(PackedStringArray(lines)))
	if e["hp"] <= 0:
		return "bonk"
	return ""


# ================================================================== DODGE
func _enemy_turn() -> void:
	var pats: Array = Data.ENEMIES[eid]["patterns"]
	pattern = pats[(turn - 1) % pats.size()] if eid == "boss" else pats.pick_random()
	pattern2 = ""
	dodge_len = 4.5
	arena = Rect2(320 - 85, 160, 170, 92)
	if eid == "boss":
		dodge_len = 6.0 if stage == 1 else 7.0
		arena = Rect2(320 - 120, 158, 240, 96)
		if stage == 2 or (e["hp"] < e["max"] * 0.5 and e["chill"] < 60):
			pattern2 = pats.pick_random()
			while pattern2 == pattern and pats.size() > 1:
				pattern2 = pats.pick_random()
	elif eid == "pete" or eid == "marsh" or eid == "donut":
		dodge_len = 5.0
	soul = arena.get_center()
	invuln = 0.0
	dodge_t = 0.0
	proj.clear()
	spawn_acc = {}
	_init_pattern(pattern)
	if pattern2 != "":
		_init_pattern(pattern2)
	G.clear_input()
	state = "dodge"
	await _dodge_done
	proj.clear()
	shield = false
	bubble = false


func _init_pattern(p: String) -> void:
	if p == "bounce":
		var n := 3 if eid != "boss" else 5
		for i in n:
			proj.append({"k": "ball", "p": Vector2(arena.position.x + 20 + i * 40, arena.position.y + 10),
				"v": Vector2(randf_range(-90, 90), randf_range(50, 90)), "r": 6.0,
				"col": [Color("4aa8ff"), Color("ff4f6d"), Color("8ef04a"), Color("ffe066")][i % 4]})


func _spawn(p: String, delta: float) -> void:
	var acc: float = spawn_acc.get(p, 0.0) + delta
	var A := arena
	var hard: float = 1.0 + mini(G.nights, 8) * 0.04
	match p:
		"rain":
			while acc > 0.2 / hard:
				acc -= 0.2 / hard
				proj.append({"k": "sprinkle", "p": Vector2(randf_range(A.position.x + 4, A.end.x - 4), A.position.y - 4),
					"v": Vector2(0, randf_range(100, 150) * hard), "r": 3.5,
					"col": [Color("ff5fa2"), Color("7fd8ff"), Color("ffe066"), Color("8ef04a")].pick_random()})
		"homing":
			while acc > 0.55:
				acc -= 0.55
				var side := randi() % 4
				var sp := Vector2.ZERO
				match side:
					0: sp = Vector2(A.position.x, randf_range(A.position.y, A.end.y))
					1: sp = Vector2(A.end.x, randf_range(A.position.y, A.end.y))
					2: sp = Vector2(randf_range(A.position.x, A.end.x), A.position.y)
					_: sp = Vector2(randf_range(A.position.x, A.end.x), A.end.y)
				proj.append({"k": "bean", "p": sp, "v": (soul - sp).normalized() * 70.0 * hard, "r": 4.5, "home": 0.9,
					"col": [Color("a050e8"), Color("ff8f6a"), Color("ffe066")].pick_random()})
		"sweep":
			while acc > 1.0:
				acc -= 1.0
				var from_left := randf() < 0.5
				var gap := randf_range(A.position.y + 18, A.end.y - 18)
				var x := A.position.x - 6 if from_left else A.end.x + 6
				var y := A.position.y + 4
				while y < A.end.y:
					if abs(y - gap) > 16:
						proj.append({"k": "rope", "p": Vector2(x, y), "v": Vector2(115 * hard if from_left else -115 * hard, 0), "r": 4.0,
							"col": Color("d8283c")})
					y += 8
		"rings":
			while acc > 0.7:
				acc -= 0.7
				var lanes := [A.position.y + 12, A.get_center().y, A.end.y - 12]
				var ly: float = lanes.pick_random()
				var lft := randf() < 0.5
				proj.append({"k": "donut", "p": Vector2(A.position.x - 10 if lft else A.end.x + 10, ly),
					"v": Vector2(140 * hard if lft else -140 * hard, 0), "r": 9.0, "col": Color("ff8fc8")})
		"puff":
			while acc > 0.75:
				acc -= 0.75
				proj.append({"k": "puff", "p": Vector2(randf_range(A.position.x + 14, A.end.x - 14), randf_range(A.position.y + 14, A.end.y - 14)),
					"v": Vector2.ZERO, "r": 15.0, "t": 0.0, "col": Color("fff4f8")})
		"hooks":
			while acc > 0.8:
				acc -= 0.8
				var lft2 := randf() < 0.5
				var sp2 := Vector2(A.position.x - 6 if lft2 else A.end.x + 6, A.position.y + randf_range(0, 20))
				var v2 := Vector2(90 if lft2 else -90, 70)
				for j in 4:
					proj.append({"k": "cane", "p": sp2 - v2.normalized() * j * 9.0, "v": v2, "r": 5.0, "col": Color("e8364f") if j % 2 == 0 else Color("ffffff")})
		"spiral":
			while acc > 0.08:
				acc -= 0.08
				spiral_a += 0.55
				var c := Vector2(A.get_center().x, A.position.y + 14)
				proj.append({"k": "mint", "p": c, "v": Vector2.RIGHT.rotated(spiral_a) * 75.0, "r": 4.0, "col": Color("ffffff")})
		"stripes":
			while acc > 1.0:
				acc -= 1.0
				proj.append({"k": "beam", "p": Vector2(clamp(soul.x + randf_range(-30, 30), A.position.x + 8, A.end.x - 8), A.position.y),
					"v": Vector2.ZERO, "r": 0.0, "t": 0.0, "col": Color("e8364f")})
		"canerain":
			while acc > 0.13:
				acc -= 0.13
				proj.append({"k": "cane1", "p": Vector2(randf_range(A.position.x + 4, A.end.x - 4), A.position.y - 6),
					"v": Vector2(0, 190), "r": 4.0, "col": Color("e8364f")})
	spawn_acc[p] = acc


func _update_dodge(delta: float) -> void:
	dodge_t += delta
	invuln = max(0.0, invuln - delta)
	var v := Vector2.ZERO
	if G.held("left"): v.x -= 1
	if G.held("right"): v.x += 1
	if G.held("up"): v.y -= 1
	if G.held("down"): v.y += 1
	var spd := 125.0 if not G.held("cancel") else 70.0
	soul += v.normalized() * spd * delta
	soul.x = clamp(soul.x, arena.position.x + 5, arena.end.x - 5)
	soul.y = clamp(soul.y, arena.position.y + 5, arena.end.y - 5)
	if dodge_t < dodge_len - 0.6:
		_spawn(pattern, delta)
		if pattern2 != "":
			_spawn(pattern2, delta)
	var i := proj.size() - 1
	while i >= 0:
		var pr: Dictionary = proj[i]
		var k: String = pr["k"]
		if k == "ball":
			pr["p"] += pr["v"] * delta
			if pr["p"].x < arena.position.x + 6 or pr["p"].x > arena.end.x - 6:
				pr["v"].x = -pr["v"].x
			if pr["p"].y < arena.position.y + 6 or pr["p"].y > arena.end.y - 6:
				pr["v"].y = -pr["v"].y
			pr["p"].x = clamp(pr["p"].x, arena.position.x + 6, arena.end.x - 6)
			pr["p"].y = clamp(pr["p"].y, arena.position.y + 6, arena.end.y - 6)
		elif k == "bean":
			if pr["home"] > 0:
				pr["home"] -= delta
				var want: Vector2 = (soul - pr["p"]).normalized() * pr["v"].length()
				pr["v"] = (pr["v"] as Vector2).lerp(want, 2.0 * delta)
			pr["p"] += pr["v"] * delta
		elif k == "puff":
			pr["t"] += delta
			if pr["t"] > 1.3:
				proj.remove_at(i)
				i -= 1
				continue
		elif k == "beam":
			pr["t"] += delta
			if pr["t"] > 1.0:
				proj.remove_at(i)
				i -= 1
				continue
		else:
			pr["p"] += pr["v"] * delta
		# out of bounds
		if not arena.grow(30).has_point(pr["p"]):
			proj.remove_at(i)
			i -= 1
			continue
		# collision
		if invuln <= 0.0:
			var hit := false
			if k == "puff":
				hit = pr["t"] > 0.6 and soul.distance_to(pr["p"]) < pr["r"] + 2
			elif k == "beam":
				hit = pr["t"] > 0.6 and pr["t"] < 0.95 and abs(soul.x - pr["p"].x) < 8
			elif k == "donut":
				var dd: float = soul.distance_to(pr["p"])
				hit = dd < pr["r"] + 2 and dd > 3.0
			else:
				hit = soul.distance_to(pr["p"]) < pr["r"] + 2.5
			if hit:
				_soul_hit()
		i -= 1
	if dodge_t >= dodge_len:
		state = ""
		_dodge_done.emit()


func _soul_hit() -> void:
	var dmg := maxi(1, int(e["atk"]) - G.defense())
	if shield or bubble:
		dmg = int(ceil(dmg / 2.0))
	if Opt.god_mode:
		dmg = 0
	G.hp = max(0, G.hp - dmg)
	invuln = 0.8
	Sfx.play("hurt")
	dmg_pops.append({"txt": "-%d" % dmg, "t": 0.0, "col": Color("ff6a6a"), "soul": true})
	if G.hp <= 0:
		dodge_t = dodge_len


# ================================================================== DRAW
func _draw() -> void:
	if not visible:
		return
	draw_rect(Rect2(0, 0, 640, 360), Color("140c1c"))
	# candy background pattern
	for i in 12:
		var x := fmod(i * 61.0 + t * 12.0, 700.0) - 30
		var y := 20.0 + (i % 4) * 34
		draw_circle(Vector2(x, y), 3, Color(1, 0.4, 0.7, 0.18))
	for i in 9:
		draw_rect(Rect2(0, 150 + i, 640, 1), Color(0.3, 0.15, 0.35, 0.06 * i))
	_draw_enemy()
	# enemy bars
	var nm: String = e.get("name", "")
	var chill_full: bool = e.get("chill", 0) >= 100
	Art.draw_text(self, Vector2(20, 12), nm, Color("ffe066") if chill_full else Color("fffaf0"), 2, true)
	Art.draw_text(self, Vector2(20, 36), "HP", Color("ff8fb0"), 1)
	_bar(Rect2(40, 35, 120, 9), float(e.get("hp", 0)) / max(1, e.get("max", 1)), Color("ff5f7a"))
	Art.draw_text(self, Vector2(20, 50), "CHILL", Color("7fd8ff"), 1)
	_bar(Rect2(56, 49, 104, 9), float(e.get("chill", 0)) / 100.0, Color("7fd8ff") if not chill_full else Color("ffe066"))
	# text / arena
	if state == "dodge":
		_panel(arena.grow(4))
		draw_rect(arena, Color("0a0610"))
		_draw_proj()
		var st: Texture2D = Art.tex["soul_hurt"] if invuln > 0 and int(invuln * 12) % 2 == 0 else Art.tex["soul"]
		draw_texture_rect(st, Rect2(soul - Vector2(6, 6), Vector2(12, 12)), false)
		if shield or bubble:
			draw_arc(soul, 10, 0, TAU, 16, Color(0.6, 0.9, 1.0, 0.6), 2.0)
		var left: float = max(0.0, dodge_len - dodge_t)
		_bar(Rect2(arena.position.x, arena.position.y - 14, arena.size.x, 5), left / dodge_len, Color("ffe066"))
	elif state == "main" or state == "aim" or state == "aim_hold" or state == "sub":
		_panel(TEXT_BOX)
		if state == "aim" or state == "aim_hold":
			_draw_aim()
		else:
			var lines := Art.wrap("* " + flavor, 44)
			for li in min(3, lines.size()):
				Art.draw_text(self, TEXT_BOX.position + Vector2(16, 16 + li * 20), lines[li], Color("fffaf0"), 2)
	elif state == "wait":
		_panel(TEXT_BOX)
		var wn := waiting_names()
		Art.draw_text(self, TEXT_BOX.position + Vector2(16, 16), "Waiting for %s..." % (wn if wn != "" else "your team"), Color("fffaf0"), 2)
		Art.draw_text(self, TEXT_BOX.position + Vector2(16, 44), "Everyone picks a move, then the enemy attacks!", Color("a898c0"), 1)
		for i in 3:
			draw_circle(TEXT_BOX.position + Vector2(530 + i * 14, 70), 4, Color("ff5fa2") if int(t * 4.0) % 3 == i else Color("6a4a7a"))
	if bid > 0 and stage == 2:
		Art.draw_text(self, Vector2(470, 12), "STAGE 2!", Color("ff5f7a"), 2, true)
	# player bar
	var py := 262.0
	Art.draw_text(self, Vector2(30, py), G.player_name.to_upper(), Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(30 + Art.text_width(G.player_name, 2) + 14, py), "LV %d" % G.lv, Color("a898c0"), 2)
	Art.draw_text(self, Vector2(250, py), "HP", Color("ff8fb0"), 2)
	_bar(Rect2(280, py, 120, 16), float(G.hp) / G.max_hp(), Color("ffe066"), Color("8a2a3a"))
	Art.draw_text(self, Vector2(410, py), "%d / %d" % [G.hp, G.max_hp()], Color("fffaf0"), 2)
	# party
	var px := 540.0
	for f in G.party:
		var tx: Texture2D = Art.tex.get(Data.FRIENDS[f]["sprite"])
		if tx:
			draw_texture_rect(tx, Rect2(px, py - 8, 24, 24), false)
		px += 24
	# buttons
	for i in 4:
		var r := Rect2(30 + i * 148, 290, 136, 50)
		var col := Color("#" + BTN_COLS[i])
		var active: bool = state == "main" and sel == i
		draw_rect(r, col if active else col.darkened(0.55))
		draw_rect(r.grow(-3), Color("1d1424"))
		var label: String = BTN_NAMES[i]
		Art.draw_text_centered(self, r.get_center().x, r.position.y + 15, label, col if active else col.darkened(0.3), 3)
		if active:
			Art.draw_text(self, r.position + Vector2(8, 16), "►", col, 2)
	# damage popups
	for p in dmg_pops:
		var a: float = 1.0 - p["t"]
		var c: Color = p["col"]
		c.a = a
		var base := Vector2(320, 120) if not p.get("soul", false) else soul + Vector2(0, -14)
		Art.draw_text_centered(self, base.x, base.y - p["t"] * 30.0, p["txt"], c, 3, true)


func _draw_enemy() -> void:
	var tx: Texture2D = Art.tex.get(e.get("sprite", ""))
	if tx == null:
		return
	var sc := 6.0 if eid != "boss" else (5.0 if stage == 1 else 6.4)
	var sz := Vector2(tx.get_width(), tx.get_height()) * sc
	var bob := sin(t * 2.5) * 4.0
	var off := Vector2(randf_range(-6, 6), 0) if shake > 0 else Vector2.ZERO
	var base := Vector2(320 - sz.x / 2.0, 146 - sz.y + bob) + off
	if state == "dodge" and eid != "boss":
		base.y -= 6
	var mod := Color.WHITE
	if flash > 0:
		mod = Color(3, 3, 3)
	if e.get("chill", 0) >= 100:
		mod = mod * Color(1.0, 1.0, 0.85)
	if stage == 2:
		mod = mod * Color(1.3, 0.7, 0.75)
	draw_texture_rect(tx, Rect2(base, sz), false, mod)
	if e.get("chill", 0) >= 100:
		Art.draw_text(self, base + Vector2(sz.x - 10, 10 + sin(t * 4) * 4), "♥", Color("ff8fb0"), 3, true)


func _draw_aim() -> void:
	var r := Rect2(TEXT_BOX.position.x + 30, TEXT_BOX.position.y + 30, TEXT_BOX.size.x - 60, 34)
	draw_rect(r, Color("2a1a34"))
	# zones
	for i in 20:
		var f := i / 20.0
		var dist: float = abs(f + 0.025 - 0.5) * 2.0
		var col := Color("8ef04a").lerp(Color("ff4f6d"), dist)
		draw_rect(Rect2(r.position.x + f * r.size.x, r.position.y + 4, r.size.x / 20.0 - 2, r.size.y - 8), col.darkened(0.3))
	draw_rect(Rect2(r.get_center().x - 6, r.position.y, 12, r.size.y), Color("ffe066"))
	var cx: float = r.position.x + clamp(aim_x, 0.0, 1.0) * r.size.x
	var ccol := Color("ffffff") if state == "aim" else (Color("ffe066") if int(t * 20) % 2 == 0 else Color("ffffff"))
	draw_rect(Rect2(cx - 3, r.position.y - 6, 6, r.size.y + 12), ccol)
	Art.draw_text(self, Vector2(TEXT_BOX.position.x + 16, TEXT_BOX.position.y + 8), "Press Z when the line hits the middle!", Color("a898c0"), 1)


func _draw_proj() -> void:
	for pr in proj:
		var p: Vector2 = pr["p"]
		if not arena.grow(2).has_point(p) and pr["k"] != "beam":
			continue
		var col: Color = pr["col"]
		match pr["k"]:
			"sprinkle":
				draw_rect(Rect2(p - Vector2(1.5, 4), Vector2(3, 8)), col)
			"ball":
				draw_circle(p, 6, Color("1d1424"))
				draw_circle(p, 5, col)
				draw_circle(p + Vector2(-2, -2), 1.5, Color.WHITE)
			"bean":
				draw_circle(p, 5, Color("1d1424"))
				draw_rect(Rect2(p - Vector2(5, 3), Vector2(10, 6)), col)
			"rope":
				draw_rect(Rect2(p - Vector2(4, 4), Vector2(8, 8)), col)
				draw_rect(Rect2(p - Vector2(4, 1), Vector2(8, 2)), col.darkened(0.4))
			"donut":
				draw_arc(p, 7, 0, TAU, 14, Color("d8a060"), 5.0)
				draw_arc(p, 7, t * 6, t * 6 + PI * 1.2, 10, col, 3.0)
			"puff":
				var k: float = pr["t"]
				if k < 0.6:
					draw_arc(p, pr["r"] * (k / 0.6), 0, TAU, 18, Color(1, 1, 1, 0.5), 2.0)
				else:
					draw_circle(p, pr["r"], col)
					draw_circle(p + Vector2(-4, -4), 4, Color("f0c8d8"))
			"cane", "cane1":
				draw_circle(p, 5, Color("1d1424"))
				draw_circle(p, 4, col)
				if pr["k"] == "cane1":
					draw_rect(Rect2(p + Vector2(-2, -10), Vector2(4, 8)), Color("ffffff"))
			"mint":
				draw_circle(p, 4.5, Color("1d1424"))
				draw_circle(p, 3.5, Color("ffffff"))
				draw_arc(p, 2.5, t * 9, t * 9 + PI, 6, Color("e8364f"), 2.0)
			"beam":
				var bt: float = pr["t"]
				if bt < 0.6:
					draw_rect(Rect2(p.x - 1, arena.position.y, 2, arena.size.y), Color(1, 0.3, 0.4, 0.4 + 0.4 * sin(bt * 40)))
				elif bt < 0.95:
					for s in range(0, int(arena.size.y), 8):
						draw_rect(Rect2(p.x - 7, arena.position.y + s, 14, 4), Color("e8364f"))
						draw_rect(Rect2(p.x - 7, arena.position.y + s + 4, 14, 4), Color("ffffff"))


func _bar(r: Rect2, frac: float, col: Color, back: Color = Color("3a2238")) -> void:
	draw_rect(r, Color("1d1424"))
	draw_rect(r.grow(-1), back)
	var f := r.grow(-1)
	f.size.x *= clamp(frac, 0.0, 1.0)
	draw_rect(f, col)


func _panel(r: Rect2) -> void:
	draw_rect(r.grow(2), Color(0, 0, 0, 0.35))
	draw_rect(r, Color("fffaf0"))
	draw_rect(r.grow(-3), Color("1d1424"))
