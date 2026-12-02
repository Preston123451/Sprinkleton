extends Node
## Automated smoke test. Run: godot --headless --path . -- --autotest
## Mashes buttons through every system and reports progress. Errors show up as SCRIPT ERROR.

var frame := 0
var pattern: Array = ["ok"]
var auto := true
var hold_dir := ""
var befriend_mode := false
var results := []
var next_names: Array = []   # names/codes the tester types into text boxes (default "Mittens")


func _ready() -> void:
	Engine.time_scale = 4.0
	run.call_deferred()


func _process(_d: float) -> void:
	frame += 1
	if not G.ui.name_mode.is_empty():
		G.ui.name_mode = {}
		G.ui._finish_name.call_deferred(next_names.pop_front() if next_names.size() > 0 else "Mittens")
		return
	if not auto:
		return
	if Look.open and not G.ui.mnu.is_empty():
		# character creator: just pick "Done"
		G.ui.mnu["sel"] = G.ui.mnu["opts"].size() - 1
		if frame % 4 == 0:
			G.inject["ok"] = true
		return
	if G.mode == "battle" and G.battle.state == "dodge":
		if frame % 20 == 0:
			_hold(["left", "right", "up", "down"].pick_random())
		return
	if G.mode == "job":
		if frame % 3 == 0:
			var j = G.main.job
			if j.ending:
				G.inject["ok"] = true
			elif j.order.size() > j.cup.size() and randf() < 0.8:
				G.inject[["left", "up", "right", "down"][j.order[j.cup.size()]]] = true
			else:
				G.inject[["left", "up", "right", "down"].pick_random()] = true
		return
	if (befriend_mode or G.battle.turn > 25) and G.mode == "battle" and G.battle.state == "main":
		if frame % 3 == 0:
			G.battle.sel = 3 if G.battle.e["chill"] >= 100 else 1
			G.inject["ok"] = true
		return
	if G.mode == "mini":
		_auto_mini()
		return
	if G.mode == "kart":
		G.main.kart.autopilot = true
		if G.main.kart.state in ["results", "table"] and frame % 5 == 0:
			G.inject["ok"] = true
		return
	if G.mode == "battle" and G.battle.state == "aim":
		if G.battle.aim_x > 0.48:
			G.inject["ok"] = true
		return
	if frame % 3 == 0:
		var a: String = pattern[int(frame / 3) % pattern.size()]
		G.inject[a] = true


func _hold(d: String) -> void:
	for a in ["left", "right", "up", "down"]:
		Input.action_release(a)
	hold_dir = d
	if d != "":
		Input.action_press(d)


func step(name: String, fn: Callable, timeout: float = 30.0) -> void:
	print("--- STEP: ", name)
	frame = -1   # start the button pattern from its first entry
	var state := {"done": false}
	var runner := func():
		await fn.call()
		state["done"] = true
	runner.call()
	var t0 := Time.get_ticks_msec()
	while not state["done"]:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > timeout * 1000.0:
			print("!!! TIMEOUT in ", name, "  mode=", G.mode, " ui_blocking=", G.ui.blocking(), " battle_state=", G.battle.state, " bvis=", G.battle.visible, " dodge_t=", G.battle.dodge_t, "/", G.battle.dodge_len, " hp=", G.hp, " ehp=", G.battle.e.get("hp", -1), " chill=", G.battle.e.get("chill", -1), " turn=", G.battle.turn, " wpn=", G.weapon, " party=", G.party,
				" dlg=", G.ui.dlg.get("text", "").substr(0, 60), " menu=", G.ui.mnu.get("title", ""), " sel=", G.ui.mnu.get("sel", -1), " opts=", G.ui.mnu.get("opts", []).size(), " map=", G.ui.map_mode)
			results.append("TIMEOUT " + name)
			# unstick: mash cancel for a bit
			pattern = ["cancel", "ok"]
			for i in 200:
				await get_tree().process_frame
				if state["done"]:
					break
			return
	results.append("OK " + name)


func wait(sec: float) -> void:
	await get_tree().create_timer(sec).timeout


func run() -> void:
	var W = G.world
	if OS.get_cmdline_user_args().has("--hero"):
		G.reset()
		G.mode = "world"
		G.lv = 10
		G.set_flag("gus_gave")
		G.world.set_area("out", Vector2i(42, 32))
		for route in ["friend", "bonk"]:
			G.hp = G.max_hp()
			befriend_mode = route == "friend"
			pattern = ["ok"]
			var res := {"r": ""}
			await step("hero " + route, func(): res["r"] = await G.main.fight("hero", true), 300)
			print("hero route ", route, " -> ", res["r"], " hp left ", G.hp, " turns ", G.battle.turn)
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--shots2"):
		await shots2()
		return
	if OS.get_cmdline_user_args().has("--dbg"):
		G.reset()
		G.mode = "world"
		G.coins = 20000
		for id in L.HOME_ORDER:
			G.set_flag("own_" + id)
		G.world.set_area("out", Vector2i(42, 32))
		G.items = {"gummy_worm": 3, "old_poster": 1, "choco_bar": 1, "wallet": 1}
		G.hp = 5
		pattern = ["ok", "cancel", "down", "ok", "ok", "ok", "cancel", "cancel"]
		var st := {"d": false}
		var f := func():
			await S.pause_menu()
			st["d"] = true
		f.call()
		for i in 40:
			await wait(0.5)
			var u = G.ui
			print("t=", i * 0.5, " dlg=", u.dlg.get("text", "").substr(0, 30), " mode=", u.dlg.get("mode", ""), " menu=", u.mnu.get("title", ""), " sel=", u.mnu.get("sel", -1), " done=", st["d"])
			if st["d"]:
				break
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--hat"):
		G.reset()
		G.mode = "world"
		G.coins = 6000
		G.world.enter_building("boutique")
		auto = false
		var st := {"d": false}
		var f := func():
			await S.t_betty()
			st["d"] = true
		f.call()
		var bought := false
		for i in 400:
			await get_tree().process_frame
			var u = G.ui
			if not u.dlg.is_empty() and i % 4 == 0:
				G.inject["ok"] = true
			elif not u.mnu.is_empty() and i % 4 == 0:
				if not bought:
					u.mnu["sel"] = u.mnu["opts"].size() - 1
					G.inject["ok"] = true
					bought = true
				else:
					G.inject["cancel"] = true
			if st["d"]:
				break
		print("hat test: hats=", G.xdict("hats"), " wearing=", G.xget("hat", ""), " coins=", G.coins, " done=", st["d"])
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--bank"):
		G.reset()
		G.mode = "world"
		G.coins = 5000
		G.world.set_area("out", Vector2i(42, 32))
		pattern = ["ok"]
		await step("deposit", E._amount_flow.bind("Deposit?", G.coins, E._deposit), 20)
		print("after deposit: coins ", G.coins, " bank ", E.bank())
		pattern = ["down", "ok"]
		await step("withdraw", E._amount_flow.bind("Withdraw?", E.bank(), E._withdraw), 20)
		print("after withdraw: coins ", G.coins, " bank ", E.bank())
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--gpsim"):
		gp_sim()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--mp-host"):
		await mp_host_test()
		return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mp-join="):
			await mp_join_test(a.substr(10))
			return
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mapimg="):
			map_image(a.substr(9))
			get_tree().quit()
			return
	if OS.get_cmdline_user_args().has("--shots3"):
		await shots3()
		return
	if OS.get_cmdline_user_args().has("--tour"):
		await tour()
		return
	if OS.get_cmdline_user_args().has("--v12"):
		await v12_test()
		return
	if OS.get_cmdline_user_args().has("--v1"):
		await v1_test()
		return
	if OS.get_cmdline_user_args().has("--settings"):
		await settings_test()
		return
	if OS.get_cmdline_user_args().has("--touch"):
		await touch_test()
		return
	if OS.get_cmdline_user_args().has("--lake"):
		await lake_test()
		return
	if OS.get_cmdline_user_args().has("--decor"):
		await decor_test()
		return
	if OS.get_cmdline_user_args().has("--cars"):
		await cars_test()
		return
	if OS.get_cmdline_user_args().has("--savecompat"):
		save_compat_test()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--jobs"):
		await jobs_test()
		return
	if OS.get_cmdline_user_args().has("--gp"):
		await gp_test()
		return
	if OS.get_cmdline_user_args().has("--v3"):
		await v3_test()
		return
	if OS.get_cmdline_user_args().has("--life"):
		await life_test()
		return
	if OS.get_cmdline_user_args().has("--map"):
		map_test()
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--introshot"):
		Engine.time_scale = 1.0
		auto = false
		DirAccess.make_dir_recursive_absolute(SHOT_DIR)
		G.reset()
		G.player_name = "Tester"
		G.mode = "intro"
		G.world.busy = true
		S.intro()
		await wait(1.5)
		await snap("intro_1")
		G.inject["ok"] = true
		await wait(0.2)
		G.inject["ok"] = true
		await wait(0.2)
		G.inject["ok"] = true
		await wait(1.5)
		await snap("intro_2")
		for i in 4:
			G.inject["ok"] = true
			await wait(0.6)
		await wait(1.0)
		await snap("intro_3")
		get_tree().quit()
		return
	if OS.get_cmdline_user_args().has("--shots"):
		await shots()
		return
	if OS.get_cmdline_user_args().has("--boss"):
		await boss_test()
		return
	# -------- new game + intro
	G.reset()
	G.player_name = "Tester"
	G.mode = "intro"
	W.busy = true
	pattern = ["ok"]
	await step("intro", S.intro, 60)
	W.busy = false
	print("area=", G.area, " pos=", W.pos, " mode=", G.mode, " weapon=", G.weapon)
	# -------- walk around
	auto = false
	_hold("right")
	await wait(1.0)
	_hold("down")
	await wait(0.5)
	_hold("")
	print("walked to ", W.pos)
	auto = true
	# -------- rich tester
	G.coins = 6000
	G.lv = 10
	G.hp = G.max_hp()
	G.nights = 3
	# -------- every building + every NPC
	for b in W.BUILDINGS:
		var id: String = b["id"]
		if id == "plant" or not W.INTERIORS.has(id):
			continue
		W.enter_building(id)
		await get_tree().process_frame
		for n in W.npcs.duplicate():
			pattern = ["ok", "ok", "down", "ok", "ok", "cancel", "ok", "cancel", "cancel"]
			if n["id"] in ["pop", "greta", "smashley", "sasha"]:
				continue   # looping shops / mini-games: covered by the --v1 suite
			if n["id"] in ["marshal", "pam", "coral", "iris"]:
				pattern = ["cancel"]   # looping shops have their own suites
			await step("talk %s/%s" % [id, n["id"]], S.talk.bind(n["id"]), 60)
			if G.area != id and G.area != "out":
				pass
			if G.area == "out":
				W.enter_building(id)
		W.exit_building(id)
	print("coins=", G.coins, " party=", G.party, " house=", G.house, " car=", G.car, " clues=", G.clues, " items=", G.items)
	# -------- outdoor npcs
	W.set_area("out", Vector2i(42, 32))
	for n in W.npcs.duplicate():
		pattern = ["ok", "ok", "ok", "cancel"]
		await step("talk out/%s" % n["id"], S.talk.bind(n["id"]), 30)
	# -------- tile interactions
	for k in ["pump", "bed", "tv", "fridge", "arcade", "shelf", "candy_shelf", "bus_sign", "bench", "sign", "gate", "tools", "bush", "water", "lolli_tree"]:
		pattern = ["ok", "ok", "cancel"]
		await step("tile " + k, S.interact_tile.bind(k, Vector2i(31, 13)), 20)
	# -------- pickups
	pattern = ["ok", "ok"]
	await step("wallet", S.pickup.bind(Vector2i(18, 26)), 20)
	# -------- pause menu (open items, then status, then exit)
	pattern = ["down", "ok", "ok", "ok", "ok", "cancel", "cancel", "cancel", "cancel", "cancel"]
	await step("pause menu", S.pause_menu, 30)
	# -------- battles
	G.hp = G.max_hp()
	for e in ["gummy", "sour", "jelly", "licorice", "marsh", "donut", "pete"]:
		G.hp = G.max_hp()
		G.add_item("chill_soda", 1)
		G.add_item("burp_blaster", 1)
		pattern = ["ok", "ok", "right", "ok", "ok", "ok", "right", "ok", "ok", "ok", "ok"]
		await step("battle " + e, S.night_battle.bind(e), 120)
		G.mode = "world"
	print("after battles: bonks=", G.bonks, " befriends=", G.befriends, " helpers=", G.helpers, " lv=", G.lv, " clues=", G.clues)
	# -------- job
	pattern = ["ok"]
	await step("job", func(): await G.main.play_job(), 60)
	# -------- car, driving, ramp
	G.car["owned"] = true
	G.car["speed"] = 3
	G.car["armor"] = 3
	G.car["tank"] = 4
	G.car["fuel"] = 140.0
	G.car["hp"] = G.car_max_hp()
	W.set_area("out", Vector2i(144, 30))
	W.place_car(Vector2i(144, 30))
	W.pos = W.car_pos()
	W._toggle_car()
	print("driving=", W.driving)
	auto = false
	_hold("right")
	await wait(3.0)
	_hold("")
	print("after ramp drive: pos tile x=", int(W.pos.x / 16), " jumped=", G.flag("jumped"), " fuel=", G.car["fuel"])
	# -------- turrets
	G.set_flag("gate_open")
	W.pos = Vector2(172 * 16 + 8, 30 * 16 + 12)
	G.car["x"] = W.pos.x
	G.car["y"] = W.pos.y
	_hold("right")
	await wait(2.0)
	_hold("")
	print("turret test: kart hp=", G.car["hp"], " shots=", W.shots.size())
	auto = true
	# -------- night
	W.driving = false
	W.set_area("out", Vector2i(42, 32))
	G.clock = 20 * 60 + 58
	pattern = ["ok"]
	await wait(3.0)
	print("night? ", G.is_night(), " rumblers=", W.rumblers.size(), " mode=", G.mode)
	await wait(4.0)
	print("rumblers after wait=", W.rumblers.size())
	if W.rumblers.size() > 0:
		W.pos = W.rumblers[0]["pos"]
		pattern = ["ok", "ok", "right", "ok", "ok"]
		await wait(15.0)
		print("after rumbler contact: mode=", G.mode, " busy=", W.busy)
	# -------- sleep + morning
	G.mode = "world"
	pattern = ["ok"]
	await step("sleep", S.sleep_now.bind("inn"), 30)
	print("after sleep: day=", G.day, " nights=", G.nights, " clock=", G.clock_text())
	# -------- save / load
	S.save_now()
	var ok_load := G.load_game()
	print("save/load ok=", ok_load, " name=", G.player_name, " coins=", G.coins)
	# -------- boss (befriend route)
	G.add_item("old_poster")
	G.add_item("apology")
	G.hp = G.max_hp()
	G.lv = 12
	W.set_area("plant", Vector2i(9, 9), "up")
	pattern = ["ok", "ok", "right", "ok", "ok", "ok", "ok", "cancel"]
	await step("boss", S.boss_encounter, 240)
	print("boss_done=", G.flag("boss_done"), " ending=", G.flags.get("ending", ""), " mode=", G.mode)
	print("==== RESULTS ====")
	for r in results:
		print(r)
	G.delete_save()
	get_tree().quit()


func boss_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.lv = 12
	G.hp = G.max_hp()
	G.weapon = "cannon"
	G.party = ["pip", "taffy", "choco", "fizz"]
	G.helpers = ["A", "B", "C"]
	G.add_item("old_poster")
	G.add_item("apology")
	W.set_area("plant", Vector2i(9, 9), "up")
	# befriend route: always CHAT (right then ok) then CHILL > Befriend when full
	pattern = ["ok"]
	befriend_mode = true
	var res := {"r": ""}
	await step("boss befriend", func():
		while true:
			var r = await G.main.fight("boss", false)
			res["r"] = r
			if r != "lose":
				break
			G.hp = G.max_hp()
		await S.ending(res["r"]), 400)
	print("befriend route result=", res["r"], " ending=", G.flags.get("ending", ""), " mode=", G.mode, " area=", G.area)
	befriend_mode = false
	# bonk route
	G.flags.erase("boss_done")
	G.flags.erase("rumble_over")
	W.set_area("plant", Vector2i(9, 9), "up")
	pattern = ["ok"]
	await step("boss bonk", func():
		var r = await G.main.fight("boss", false)
		res["r"] = r
		if r != "lose":
			await S.ending(r), 400)
	print("bonk route result=", res["r"], " ending=", G.flags.get("ending", ""), " mode=", G.mode)
	# lose route
	G.flags.erase("boss_done")
	G.hp = 1
	G.lv = 1
	W.set_area("plant", Vector2i(9, 9), "up")
	auto = true
	pattern = ["ok"]
	await step("boss lose", func():
		G.hp = 1
		var r = await G.main.fight("boss", false)
		res["r"] = r
		if r == "lose":
			await S.lose_wake("test lose"), 200)
	print("lose route result=", res["r"], " area=", G.area, " hp=", G.hp)
	print("==== RESULTS ====")
	for r in results:
		print(r)
	G.delete_save()
	get_tree().quit()


const SHOT_DIR := "user://shots/"


func snap(name: String) -> void:
	await get_tree().process_frame
	await get_tree().process_frame
	var img := get_viewport().get_texture().get_image()
	img.save_png(SHOT_DIR + name + ".png")
	print("shot ", name)


func shots() -> void:
	Engine.time_scale = 1.0
	auto = false
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var W = G.world
	G.main.go_title()
	await wait(1.0)
	await snap("01_title")
	G.ui.mnu = {}
	G.main.title_running = false
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	W.set_area("out", Vector2i(42, 32), "down")
	W.was_night = false
	W.busy = false
	await wait(0.5)
	await snap("02_busstop")
	G.ui.say("Lil Gus", "Hey! Hey you! You're new, right? I can tell. You have that 'I'm lost' face.", "gus")
	await wait(1.5)
	await snap("03_dialogue")
	G.inject["ok"] = true
	await wait(0.3)
	G.ui.dlg = {}
	W.set_area("out", Vector2i(30, 20), "down")
	await wait(0.3)
	await snap("04_park")
	W.set_area("out", Vector2i(70, 49), "down")
	G.car["owned"] = true
	W.place_car(Vector2i(72, 49))
	await wait(0.3)
	await snap("05_garage_street")
	W.enter_building("bar")
	await wait(0.3)
	await snap("06_bar_inside")
	G.ui.menu("FIZZY POP", ["Work a shift (2 hours)", "Buy sodas", "Hear rumors", "Leave"], [], ["Earn coins!", "", "", ""])
	await wait(0.3)
	await snap("07_menu")
	G.ui.mnu = {}
	W.set_area("out", Vector2i(42, 32), "down")
	G.clock = 22 * 60
	W.was_night = true
	G.nights = 4
	W.refresh_npcs()
	for i in 6:
		W._spawn_rumbler(false)
	for r in W.rumblers:
		r["pos"] = W.pos + Vector2(randf_range(-120, 120), randf_range(-70, 70))
	await wait(0.2)
	await snap("08_night")
	G.helpers = ["Lil Gus"]
	G.party = ["pip", "choco"]
	G.main.fight("gummy", true)
	await wait(2.0)
	G.inject["ok"] = true
	await wait(0.6)
	G.inject["ok"] = true
	await wait(0.5)
	await snap("09_battle_menu")
	G.battle.e["chill"] = 60
	G.battle.state = ""
	G.battle._enemy_turn()
	await wait(1.6)
	await snap("10_battle_dodge")
	await wait(4.0)
	G.battle.state = "aim"
	G.battle.aim_x = 0.3
	await wait(0.1)
	await snap("11_battle_aim")
	G.battle.visible = false
	G.battle.state = ""
	G.mode = "world"
	G.clock = 12 * 60
	W.was_night = false
	W.rumblers.clear()
	G.main.play_job()
	await wait(1.0)
	await snap("12_job")
	G.main.job.active = false
	G.main.job.visible = false
	G.mode = "world"
	W.set_area("out", Vector2i(146, 30), "right")
	W.driving = true
	G.car["x"] = W.pos.x
	G.car["y"] = W.pos.y
	await wait(0.3)
	await snap("13_canyon")
	W.set_area("out", Vector2i(178, 30), "right")
	G.car["x"] = W.pos.x
	G.car["y"] = W.pos.y
	await wait(2.5)
	await snap("14_plant_yard")
	W.driving = false
	W.set_area("plant", Vector2i(9, 9), "up")
	await wait(0.3)
	await snap("15_plant_inside")
	G.main.fight("boss", false)
	await wait(2.0)
	await snap("16_boss")
	G.inject["ok"] = true
	await wait(0.5)
	G.battle._enemy_turn()
	await wait(2.5)
	await snap("17_boss_dodge")
	G.battle.visible = false
	G.ui.dlg = {}
	G.main.credits(["THE CANDY RUMBLE IS OVER!", "", "From that night on, Sprinkleton had a parade every evening.", "General Grumblecane led it.", "", "BEST FRIEND ENDING"])
	await wait(7.0)
	await snap("18_credits")
	get_tree().quit()


func map_test() -> void:
	var W = G.world
	G.area = "out"
	W.interior = {}
	var start := Vector2i(42, 32)
	var seen := {start: true}
	var q := [start]
	while q.size() > 0:
		var p: Vector2i = q.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= W.W or n.y >= W.H:
				continue
			if n.x >= 150 and n.y < 100:
				continue  # north-east (plant side) needs a car jump; the south bridge is open to walkers
			if W.is_solid(n.x, n.y):
				continue
			seen[n] = true
			q.append(n)
	var bad := 0
	for k in W.door_at:
		var below: Vector2i = k + Vector2i(0, 1)
		if W.door_at[k] != "plant" and not seen.has(below):
			print("UNREACHABLE door ", W.door_at[k], " at ", k)
			bad += 1
	for n in W.OUT_NPCS:
		var tp := Vector2i(n[1], n[2])
		var ok := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if seen.has(tp + d):
				ok = true
		if not ok:
			print("UNREACHABLE npc ", n[0])
			bad += 1
	var extra := [Vector2i(78, 43), Vector2i(81, 43), Vector2i(138, 26), Vector2i(31, 13), Vector2i(18, 26),
		Vector2i(134, 107), Vector2i(141, 62), Vector2i(120, 91)]
	for id in J.STAMPS:
		extra.append(J.STAMPS[id]["post"])
		if id != "falls":
			extra.append(J.STAMPS[id]["at"] + Vector2i(0, 1))
	for sg in J.SIGNS:
		extra.append(sg)
	extra.append_array(J.DOG_SPOTS)
	extra.append_array(J.ICE_SPOTS)
	extra.append_array(Rg.NEW_PUMPS)
	var woods := 0
	for k in seen:
		if J.in_woods(Vector2(k.x * 16 + 8, k.y * 16 + 8)):
			woods += 1
	print("woods walkable tiles reachable: ", woods, "  critters: ", J.critters.size())
	for tp in extra:
		var ok2 := false
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if seen.has(tp + d):
				ok2 = true
		if not ok2:
			print("UNREACHABLE spot ", tp)
			bad += 1
	# far side of the canyon: plant door reachable from landing spot?
	var s2 := Vector2i(157, 30)
	var seen2 := {s2: true}
	var q2 := [s2]
	G.set_flag("gate_open")
	while q2.size() > 0:
		var p2: Vector2i = q2.pop_front()
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n2: Vector2i = p2 + d
			if seen2.has(n2) or n2.x < 156 or n2.y < 0 or n2.x >= W.W or n2.y >= W.H or W.is_solid(n2.x, n2.y):
				continue
			seen2[n2] = true
			q2.append(n2)
	var pd: Vector2i = W.building_door("plant") + Vector2i(0, 1)
	print("plant door reachable after jump: ", seen2.has(pd))
	print("reachable tiles: ", seen.size(), "  problems: ", bad)


func _auto_mini() -> void:
	var m = G.main.mini
	if m.mode == "fish" and m.fish_state == "bite" and not m.ending:
		G.inject["ok"] = true
		return
	if m.ending:
		if frame % 5 == 0:
			G.inject["ok"] = true
		return
	match m.mode:
		"range":
			var best = null
			for tg in m.targets:
				if str(tg["kind"]) != "sour" and float(tg["pop"]) <= 0.0 and (tg["p"] as Vector2).x > 40 and (tg["p"] as Vector2).x < 600:
					best = tg
					break
			if best != null:
				m.cross = (best["p"] as Vector2) + Vector2(float(best["v"]) * 0.12, 0)
				if frame % 4 == 0:
					G.inject["ok"] = true
		"rage":
			for i in m.slots.size():
				if float(m.slots[i]["t"]) <= 0.0:
					m.slot_sel = i
					break
			if frame % 4 == 0:
				G.inject["ok"] = true
		"lifeguard":
			for s in m.swimmers:
				if not s["ball"]:
					m.ring = s["p"]
					if frame % 4 == 0:
						G.inject["ok"] = true
					break
		"sort":
			if frame % 8 == 0:
				G.inject[["left", "up", "right"][m.book_ans]] = true
		"brush":
			if m.bug_tooth >= 0 and frame % 3 == 0:
				G.inject[["left", "up", "right", "down"][m.bug_tooth]] = true
		"math", "spell":
			if frame % 6 == 0:
				m.q_sel = m.q_ans if randf() < 0.8 else (m.q_ans + 1) % 3
				G.inject["ok"] = true
		"gym":
			if frame % 15 == 0:
				_hold(["left", "right", "up", "down"].pick_random())
		"catch":
			for d in m.drops:
				if not d["bad"] and d["p"].y > 150:
					m.basket_x = d["p"].x
					break
		"chef":
			if m.cooking:
				if abs(m.cook_x - 0.5) < 0.08:
					G.inject["ok"] = true
			elif frame % 4 == 0 and m.plate.size() < m.order.size():
				G.inject[m.INGR[m.order[m.plate.size()]]["act"]] = true


func _go_to(tp: Vector2i) -> void:
	var W = G.world
	W.pos = Vector2(tp.x * 16 + 8, tp.y * 16 + 8)
	if W.driving:
		G.car["x"] = W.pos.x
		G.car["y"] = W.pos.y


func _talk_in(bld: String, npc: String, pat: Array, timeout: float = 90.0) -> void:
	var W = G.world
	W.enter_building(bld)
	await get_tree().process_frame
	pattern = pat
	await step("%s/%s" % [bld, npc], S.talk.bind(npc), timeout)
	G.mode = "world"


func _finish_task(label: String) -> void:
	var W = G.world
	var guard := 0
	while not G.task.is_empty() and guard < 12:
		guard += 1
		var tg: Array = W.task_targets()
		if tg.is_empty():
			break
		_go_to(tg[0])
		for i in 40:
			await get_tree().process_frame
			if not W.busy and (G.task.is_empty() or W.task_targets().is_empty() or W.task_targets()[0] != tg[0]):
				break
		while W.busy:
			await get_tree().process_frame
	print(label, " task done? ", G.task.is_empty(), " coins=", G.coins)
	results.append(("OK " if G.task.is_empty() else "FAIL ") + label)


func life_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 20000
	G.lv = 10
	G.hp = G.max_hp()
	G.clock = 9 * 60
	W.set_area("out", Vector2i(42, 32))
	W.was_night = false
	auto = true
	# ---- pre-life: factory gear quest
	await _talk_in("factory", "foreman", ["ok"])
	await _talk_in("garage", "gina", ["ok", "cancel", "cancel"])
	print("has gear: ", G.has_item("gear"))
	await _talk_in("factory", "foreman", ["ok", "ok", "ok", "ok"], 120)
	print("factory fixed: ", G.flag("factory_fixed"), " factory xp ", G.jobs)
	# ---- chef quest + sprinkles
	await _talk_in("grill", "chef", ["ok", "ok", "ok", "down", "down", "ok"])
	W.set_area("out", Vector2i(42, 32))
	for tp in L.SPRINKLE_SPOTS:
		pattern = ["ok"]
		await step("sprinkle " + str(tp), S.pickup.bind(tp), 20)
	print("sprinkles: ", G.flags.get("sprinkles_found", 0))
	await _talk_in("grill", "chef", ["ok", "ok", "ok", "ok", "down", "down", "ok"])
	print("chef_done: ", G.flag("chef_done"))
	# ---- mail route
	G.clock = 9 * 60
	await _talk_in("post", "postmaster", ["ok", "ok", "ok"])
	W.set_area("out", Vector2i(30, 104))
	await _finish_task("mail route")
	# ---- food delivery
	await _talk_in("grill", "chef", ["ok", "ok"])
	W.set_area("out", Vector2i(68, 104))
	await _finish_task("food delivery")
	# ---- lunchbox quest
	await _talk_in("school", "classmate", ["ok"])
	W.set_area("out", Vector2i(42, 32))
	pattern = ["ok"]
	await step("lunchbox pickup", S.pickup.bind(L.LUNCHBOX_SPOT), 20)
	await _talk_in("arcade", "arcade_kid", ["ok"])
	print("lunch done: ", G.flag("lunch_done"))
	# ---- buy all houses
	for id in L.HOME_ORDER:
		G.set_flag("own_" + id)
	print("best home: ", L.best_home(), " count ", L.home_count())
	pattern = ["ok", "down", "ok", "ok", "ok", "cancel", "cancel"]
	await step("realtor menu", S.t_toffee, 60)
	# ---- become a resident (as if after the ending)
	G.set_flag("boss_done")
	G.set_flag("rumble_over")
	G.flags["ending"] = "friend"
	pattern = ["ok"]
	await step("start life", L.start_life, 60)
	# ---- school (kid)
	G.clock = 9 * 60
	await _talk_in("school", "principal", ["ok", "ok", "ok"], 120)
	print("smarts after class: ", G.smarts)
	# ---- mornings: rent, aging
	var c0 := G.coins
	for d in 10:
		pattern = ["ok"]
		await step("sleep %d" % d, S.sleep_now.bind(L.best_home()), 30)
		G.set_flag("school_today", false)
	print("after 10 mornings: age=", G.age_name(), " life_day=", G.life_day, " coins gained=", G.coins - c0, " area=", G.area)
	# ---- graduation
	G.smarts = 45
	await _talk_in("school", "principal", ["ok"], 60)
	print("diploma: ", G.has_item("diploma"))
	# ---- taxi
	G.car["owned"] = true
	G.car["speed"] = 4
	G.car["tank"] = 4
	G.car["fuel"] = 140.0
	G.car["hp"] = G.car_max_hp()
	G.clock = 10 * 60
	await _talk_in("taxi", "dispatch", ["ok", "ok", "ok"])
	W.set_area("out", Vector2i(56, 104))
	W.place_car(Vector2i(56, 104))
	W.pos = W.car_pos()
	W._toggle_car()
	await _finish_task("taxi ride")
	W.driving = false
	# ---- chef kitchen
	G.clock = 10 * 60
	await _talk_in("grill", "chef", ["ok", "down", "ok", "ok", "ok", "ok"], 150)
	print("chef xp: ", G.jobs)
	# ---- corner shop (adult)
	G.clock = 10 * 60
	await _talk_in("shop", "shopkeep", ["ok", "ok", "ok"])
	print("shop lv: ", G.shop_lv)
	await _talk_in("shop", "shopkeep", ["down", "ok", "ok", "cancel", "cancel"], 60)
	print("shop lv after upgrade: ", G.shop_lv)
	# ---- full map + menus
	W.set_area("out", Vector2i(42, 32))
	pattern = ["ok", "cancel"]   # Z zooms the big map now; X closes it
	await step("full map", G.ui.show_map, 10)
	pattern = ["down", "down", "ok", "ok", "ok", "ok", "ok", "ok", "ok", "ok", "ok", "cancel", "cancel", "cancel", "cancel", "cancel", "cancel", "cancel", "cancel"]
	await step("pause menu life", S.pause_menu, 30)
	# ---- Rumble boss mode
	W.set_area("plant", Vector2i(13, 4), "up")
	pattern = ["ok"]
	await step("ring bell", L.bell, 60)
	print("villain: ", G.flag("villain"))
	W.set_area("out", Vector2i(42, 32))
	pattern = ["ok"]
	await step("villain night", L.villain_night, 30)
	print("prank targets: ", W.task_targets().size())
	await _finish_task("pranks")
	print("chaos=", G.chaos)
	pattern = ["ok", "ok", "right", "ok", "ok"]
	G.hp = G.max_hp()
	await step("cop battle", S.night_battle.bind("cop"), 120)
	G.chaos = 7
	G.set_flag("hero_coming")
	G.hp = G.max_hp()
	befriend_mode = true
	pattern = ["ok"]
	await step("hero showdown", L.villain_night, 300)
	befriend_mode = false
	print("hero_done=", G.flag("hero_done"), " villain=", G.flag("villain"), " parade=", G.flag("parade_with_gus"))
	# ---- second villain run, end with bell
	W.set_area("plant", Vector2i(13, 4), "up")
	pattern = ["ok"]
	await step("ring bell again", L.bell, 60)
	pattern = ["ok"]
	await step("end via bell", L.bell, 60)
	print("villain after bell: ", G.flag("villain"))
	# ---- save/load roundtrip
	S.save_now()
	var age0 := G.age
	var ok := G.load_game()
	print("load ok=", ok, " age kept=", G.age == age0, " smarts=", G.smarts, " shop=", G.shop_lv, " jobs=", G.jobs)
	print("==== RESULTS ====")
	for r in results:
		print(r)
	G.delete_save()
	get_tree().quit()


func shots2() -> void:
	Engine.time_scale = 1.0
	DirAccess.make_dir_recursive_absolute(SHOT_DIR)
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.clock = 10 * 60
	G.car["owned"] = true
	W.set_area("out", Vector2i(30, 104), "down")
	W.place_car(Vector2i(33, 104))
	W.was_night = false
	auto = false
	await wait(0.5)
	await snap("20_bay_school")
	W.set_area("out", Vector2i(46, 86), "down")
	G.task = {"kind": "mail", "targets": [W.building_door("grill") + Vector2i(0, 1)], "idx": 0, "ordered": true, "time": 90.0, "label": "Deliver mail (yellow marker)", "names": ["grill"]}
	await wait(0.5)
	await snap("21_bay_task")
	G.ui.show_map()
	await wait(0.5)
	await snap("22_full_map")
	G.ui.map_mode = false
	G.ui._map_done.emit()
	G.task = {}
	G.age = 1
	W.set_area("out", Vector2i(68, 113), "down")
	await wait(0.4)
	await snap("23_teen_castle")
	G.age = 2
	W.enter_building("castle")
	await wait(0.4)
	await snap("24_adult_castle")
	for m in ["math", "spell", "gym", "catch", "chef"]:
		auto = true
		G.main.play_mini(m)
		await wait(2.5)
		await snap("25_mini_" + m)
		auto = false
		G.main.mini.ending = true
		G.inject["ok"] = true
		await wait(0.6)
		G.inject["ok"] = true
		await wait(0.6)
	W.set_area("out", Vector2i(42, 32), "down")
	G.set_flag("villain")
	G.clock = 22 * 60
	W.was_night = true
	G.task = {"kind": "prank", "targets": [W.building_door("bar") + Vector2i(0, 1), W.building_door("inn") + Vector2i(0, 1)], "ordered": false, "label": "Prank the pink buildings! (Chaos 0)"}
	for i in 6:
		W._spawn_rumbler(false)
	for r in W.rumblers:
		r["pos"] = W.pos + Vector2(randf_range(-120, 120), randf_range(-70, 70))
	await wait(0.4)
	await snap("26_villain_night")
	get_tree().quit()


func v3_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 500000
	G.lv = 10
	G.hp = G.max_hp()
	G.clock = 9 * 60
	W.set_area("out", Vector2i(42, 32))
	W.was_night = false
	auto = true
	# ---- bank: deposit, withdraw, stocks
	await _talk_in("bank", "banker", ["ok", "ok", "down", "down", "down", "down", "down", "ok", "cancel", "cancel"], 60)
	print("bank after deposit flow: ", E.bank(), " coins ", G.coins)
	G.xset("bank", 100000)
	G.coins -= 100000
	await _talk_in("bank", "banker", ["ok", "down", "ok", "up", "ok", "cancel", "cancel"], 60)
	print("bank after withdraw flow: ", E.bank(), " coins ", G.coins)
	# stocks: buy then sell
	var sh: Dictionary = G.xdict("shares")
	pattern = ["ok", "ok", "ok", "down", "ok", "cancel", "cancel", "cancel"]
	await step("stock market", E.stock_market, 60)
	print("shares: ", G.xdict("shares"))
	# ---- businesses: buy everything a few times
	G.set_flag("boss_done")
	for b in E.BIZ_ORDER:
		for k in 3:
			pattern = ["ok"]
			await step("biz %s %d" % [b, k], E._buy_biz.bind(b), 20)
	print("biz: ", G.xdict("biz"), " income/day ", E.total_biz_income())
	# ---- broker menu
	await _talk_in("bank", "broker", ["ok", "ok", "ok", "cancel", "cancel"], 60)
	# ---- mornings: interest, stocks, income, millionaire
	var c0 := G.coins
	for d in 3:
		pattern = ["ok"]
		await step("sleep %d" % d, S.sleep_now.bind("inn"), 30)
	print("3 mornings: +", G.coins - c0, " coins, bank ", E.bank(), " prices ", G.xdict("stock_price"))
	print("net worth ", E.net_worth(), " millionaire ", G.flag("millionaire"))
	# ---- races
	G.clock = 10 * 60
	await _talk_in("speedway", "bookie", ["ok", "ok", "ok", "ok", "ok", "down", "ok", "ok", "ok", "cancel", "cancel"], 120)
	print("races run: ", G.xint("races"), " wins ", G.xint("race_wins"))
	# ---- museums
	G.set_flag("boss_done")
	G.flags["ending"] = "friend"
	G.set_flag("hero_done")
	G.set_flag("parade_with_gus")
	for id in ["art", "history", "rumble_museum"]:
		W.set_area("out", Vector2i(42, 32))
		pattern = ["ok"]
		await step("enter " + id, S.try_enter.bind(id), 30)
		print("area now ", G.area, " decor ", X.decor_for(G.area).size())
		for n in W.npcs.duplicate():
			pattern = ["ok", "ok", "ok", "cancel"]
			await step("talk %s/%s" % [id, n["id"]], S.talk.bind(n["id"]), 60)
	W.enter_building("art")
	for x in range(2, 17, 2):
		pattern = ["ok"]
		await step("painting %d" % x, S.interact_tile.bind("painting", Vector2i(x, 2)), 20)
	for tp in [Vector2i(6, 7), Vector2i(12, 7)]:
		await step("sculpture", S.interact_tile.bind("pedestal", tp), 20)
	W.enter_building("rumble_museum")
	for tp in [Vector2i(9, 5), Vector2i(4, 5), Vector2i(14, 7), Vector2i(3, 2), Vector2i(11, 2)]:
		pattern = ["ok"]
		await step("rumble exhibit %s" % str(tp), S.interact_tile.bind("pedestal" if tp.y > 2 else "plaque", tp), 20)
	# ---- fossils
	G.add_item("shovel")
	W.set_area("out", Vector2i(42, 32))
	var spots: Array = X.dig_spots()
	print("dig spots today: ", spots.size())
	for tp in spots:
		pattern = ["ok"]
		await step("dig", S.pickup.bind(tp), 20)
	for i in 6:
		G.add_item("fossil_%d" % i)
	await _talk_in("history", "dig", ["ok"], 60)
	W.enter_building("history")
	for x in range(11, 17):
		pattern = ["ok"]
		await step("case", S.interact_tile.bind("case", Vector2i(x, 3)), 20)
	await step("dino", S.interact_tile.bind("pedestal", Vector2i(5, 6)), 20)
	# ---- fishing
	G.add_item("rod")
	W.set_area("out", Vector2i(21, 78))
	for k in 4:
		pattern = ["cancel"]
		await step("fish %d" % k, X.try_fish, 40)
	print("fish caught: ", G.xdict("fish_caught"), " items ", G.items.keys())
	await step("aquarium", S.interact_tile.bind("aquarium", Vector2i(11, 7)), 20)
	pattern = ["ok", "ok", "ok"]
	await step("sell fish", X.sell_fish.bind("Finn", "finn"), 20)
	# ---- pet
	G.flags["kitten"] = 3
	pattern = ["ok"]
	await step("adopt pet", X.offer_pet, 30)
	print("pet: ", X.pet_name())
	for k in 3:
		await wait(0.3)
	W.set_area("out", Vector2i(42, 32))
	auto = false
	_hold("right")
	await wait(1.0)
	_hold("")
	print("pet follows: dist=", W.pet_pos.distance_to(W.pos))
	auto = true
	pattern = ["ok"]
	await step("pet the pet", X.pet_pet, 20)
	# ---- stickers + menus
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").size(), " / ", X.STICKERS.size(), " -> ", G.xdict("stickers").keys())
	pattern = ["cancel"]
	await step("sticker book", X.sticker_book, 20)
	pattern = ["down", "down", "down", "ok", "ok", "ok", "ok", "cancel", "cancel", "cancel", "cancel", "cancel"]
	await step("pause money", S.pause_menu, 40)
	# ---- hats, wardrobe, weather, gumball machines drawn
	await _talk_in("boutique", "betty", ["ok", "ok", "up", "ok", "ok", "cancel", "cancel", "cancel"], 60)
	print("hats owned: ", G.xdict("hats"), " wearing ", G.xget("hat", ""))
	G.xdict("hats")["crown"] = true
	G.xdict("hats")["propeller"] = true
	pattern = ["down", "down", "down", "down", "down", "down", "ok", "down", "ok", "cancel", "cancel", "cancel"]
	await step("wardrobe", S.pause_menu, 40)
	G.xset("hat", "propeller")
	G.xset("weather", "sprinkles")
	W.set_area("out", Vector2i(42, 32))
	auto = false
	_hold("left")
	await wait(1.0)
	_hold("")
	auto = true
	print("weather+hat drawn ok, hat=", G.xget("hat", ""))
	# ---- daily request
	await _talk_in("hall", "clerk", ["ok", "ok", "ok"], 30)
	var q: Array = X.todays_request()
	G.bump(q[0], q[1])
	var cbefore := G.coins
	await _talk_in("hall", "clerk", ["ok", "ok"], 30)
	print("daily request ", q[0], " claimed: ", int(G.xget("request_claimed", -1)) == G.day, " reward ", G.coins - cbefore)
	# ---- millionaire
	G.coins = 1000001
	E.check_millionaire()
	print("millionaire: ", G.flag("millionaire"))
	W.enter_building("rumble_museum")
	pattern = ["ok"]
	await step("statue millionaire", S.interact_tile.bind("pedestal", Vector2i(9, 5)), 20)
	# ---- save/load keeps ext
	S.save_now()
	var before := JSON.stringify(G.ext).length()
	G.load_game()
	print("ext survived save/load: ", JSON.stringify(G.ext).length() == before, " pet=", X.pet_name(), " bank=", E.bank())
	print("==== RESULTS ====")
	for r in results:
		print(r)
	G.delete_save()
	get_tree().quit()


## Fixed-step balance sweep: autopilot player vs AI for each cup and upgrade level.
func gp_sim() -> void:
	var K = G.main.kart
	G.reset()
	for ti in K.TRACKS.size():
		print("track ", ti, " ", K.TRACKS[ti]["name"], " samples=", K.n if K.track == ti else -1, " clearance=", snapped(K.track_clearance(ti), 0.1), " (need > ", K.HW * 2.0 + 8.0, ")")
	K.autopilot = true
	for c in K.CUPS.size():
		for lv in range(1, 5):
			G.car["owned"] = true
			G.car["speed"] = lv
			G.car["armor"] = lv
			G.car["tank"] = lv
			var places := []
			var times := []
			for ti in K.CUPS[c]["tracks"]:
				K.cup = c
				K.trial = false
				K.build_track(ti)
				K._setup_race([0, 1, 2, 3, 4, 5, 6])
				K.state = "race"
				K.race_t = 0.0001
				var steps := 0
				while steps < 60 * 400:
					steps += 1
					K.race_t += 1.0 / 60.0
					K.t += 1.0 / 60.0
					K._sim(1.0 / 60.0)
					if bool(K.karts[K.me]["done"]):
						break
				K._finish_results()
				places.append(K.result["place"])
				times.append(snapped(K.race_t, 0.1))
			print("cup ", K.CUPS[c]["name"], " lv", lv, " places=", places, " times=", times)
	K.close()


func gp_test() -> void:
	var W = G.world
	var K = G.main.kart
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 20000
	G.clock = 9 * 60
	G.car["owned"] = true
	G.car["speed"] = 4
	G.car["armor"] = 4
	G.car["tank"] = 4
	W.set_area("out", Vector2i(42, 32))
	W.was_night = false
	auto = true
	# Marshal: first talk, enter Gumdrop Cup (menu 0 -> confirm)
	W.enter_building("speedway")
	pattern = ["cancel"]
	await step("marshal intro", S.talk.bind("marshal"), 60)
	G.mode = "world"
	print("after first talk: cups=", G.xint("gp_cups"))
	pattern = ["ok"]
	await step("gumdrop cup", K._enter_cup.bind(0), 400)
	print("race log: ", K.race_log)
	print("gp after cup: best=", G.xdict("gp_best"), " cups=", G.xint("gp_cups"), " races=", G.xint("gp_races"), " wins=", G.xint("gp_wins"), " coins=", G.coins)
	# Time trial on track 4 via direct call
	pattern = ["ok"]
	await step("time trial", K._time_trial, 200)
	print("gp times=", G.xdict("gp_times"), " laps=", G.xdict("gp_laps"))
	pattern = ["ok"]
	await step("records", K._records, 30)
	# Trophy case
	W.enter_building("speedway")
	for x in [2, 3, 4]:
		print("case icon ", x, ": ", X.case_icon(Vector2i(x, 6)))
		pattern = ["ok"]
		await step("case %d" % x, S.interact_tile.bind("case", Vector2i(x, 6)), 20)
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").keys())
	# Draw paths once in each state (headless draw executes)
	var fails := 0
	for r in results:
		if not r.begins_with("OK"):
			fails += 1
	print("GP RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


func jobs_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 1000
	G.age = 2
	G.clock = 7 * 60
	G.car["owned"] = true
	G.car["speed"] = 3
	G.flags["intro_done"] = true
	W.set_area("out", Vector2i(42, 32))
	W.was_night = false
	auto = true
	# fuel use check: drive 100 tiles worth
	var f0 := float(G.car["fuel"])
	print("fuel per tile now ", W.FUEL_PER_TILE, " -> tank of ", G.car_tank(), " lasts ", int(G.car_tank() / W.FUEL_PER_TILE), " tiles")
	# outdoor task jobs
	for job in [["ned", "news"], ["gail", ""], ["patty", ""], ["mo", ""], ["rosie", "ranger"], ["freezy", ""]]:
		G.clock = 8 * 60
		var c0 := G.coins
		if job[0] == "freezy":
			W.set_area("out", Vector2i(75, 53))
			W.driving = true
			G.car["area"] = "out"
		if job[1] != "":
			W.enter_building(job[1])
			await get_tree().process_frame
		pattern = ["ok"]
		await step("talk " + job[0], S.talk.bind(job[0]), 60)
		G.mode = "world"
		W.set_area("out", Vector2i(42, 32))
		if job[0] == "freezy":
			W.driving = true
		print(job[0], " task: ", G.task.get("kind", "NONE"), " targets ", G.task.get("targets", []).size())
		pattern = ["cancel"] if job[0] == "freezy" else ["ok"]
		await _finish_task("job " + job[0])
		W.driving = false
		print("  paid ", G.coins - c0)
	# mini-game jobs
	for job in [["wave", ""], ["floss", "clinic"], ["bo", "library"]]:
		G.clock = 9 * 60
		var c1 := G.coins
		if job[1] != "":
			W.enter_building(job[1])
			await get_tree().process_frame
		pattern = ["ok"]
		await step("talk " + job[0], S.talk.bind(job[0]), 120)
		G.mode = "world"
		W.set_area("out", Vector2i(42, 32))
		print(job[0], " paid ", G.coins - c1, " smarts ", G.smarts)
	print("jobs xp: ", G.jobs)
	# job board + ranger board
	W.enter_building("hall")
	pattern = ["ok"]
	await step("job board", S.interact_tile.bind("board", Vector2i(11, 2)), 30)
	W.set_area("out", Vector2i(42, 32))
	# woods: stamps, campfire, berries, telescope, falls, mushroom, signs, critter
	for id in J.STAMP_ORDER:
		pattern = ["ok"]
		await step("stamp " + id, S.interact_tile.bind("stamp", J.STAMPS[id]["post"]), 20)
	print("stamps: ", G.xdict("stamps").size())
	W.enter_building("ranger")
	pattern = ["ok", "ok", "down", "down", "down", "ok"]
	await step("rosie passport", S.talk.bind("rosie"), 60)
	G.task = {}
	W.set_area("out", Vector2i(101, 86))
	G.hp = 1
	for k in [["campfire", Vector2i(134, 107)], ["berry", Vector2i(110, 64)], ["berry", Vector2i(110, 64)], ["telescope", Vector2i(141, 62)],
			["falls", Vector2i(120, 91)], ["mushroom", Vector2i(126, 80)], ["log", Vector2i(132, 107)], ["stump", Vector2i(105, 111)],
			["sign", Vector2i(99, 82)]]:
		pattern = ["ok"]
		await step("woods " + k[0], S.interact_tile.bind(k[0], k[1]), 20)
	print("hp after campfire ", G.hp, "/", G.max_hp(), " items ", G.items)
	for i in 3:
		pattern = ["ok"]
		await step("pet critter", J.pet_critter.bind(J.critters[i]), 20)
	# walk around the woods a bit so critters + draw code run
	W.set_area("out", Vector2i(110, 100))
	for i in 60:
		await get_tree().process_frame
	G.clock = 22 * 60
	for i in 20:
		await get_tree().process_frame
	G.clock = 9 * 60
	# woods NPCs
	for n in ["birder", "camper"]:
		pattern = ["ok"]
		await step("talk " + n, S.talk.bind(n), 20)
	W.enter_building("ranger")
	pattern = ["ok"]
	await step("talk hiker", S.talk.bind("hiker"), 20)
	W.set_area("out", Vector2i(42, 32))
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").keys())
	pattern = ["ok"]
	await step("life status", S.life_status, 30)
	# save/load roundtrip (TEST_ONLY file)
	G.save_game()
	var st_before := G.xdict("stamps").size()
	G.xset("stamps", {})
	G.load_game()
	print("stamps after reload: ", G.xdict("stamps").size(), " (was ", st_before, ")  save path ", G.SAVE_PATH)
	var fails := 0
	for r in results:
		if not r.begins_with("OK"):
			fails += 1
			print("  ", r)
	print("JOBS RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


## A save written by a NEWER version (unknown keys/items) must survive load + save in this version.
func save_compat_test() -> void:
	print("save path: ", G.SAVE_PATH)
	assert(G.SAVE_PATH.contains("TEST_ONLY"))
	G.reset()
	G.player_name = "Compat"
	G.coins = 1234
	G.add_item("gumberry", 3)
	G.save_game()
	var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_PATH))
	print("game_version written: ", d.get("game_version"))
	d["future_feature"] = {"dragons": 3}
	d["items"]["rocket_skates"] = 2
	var f := FileAccess.open(G.SAVE_PATH, FileAccess.WRITE)
	f.store_string(JSON.stringify(d))
	f.close()
	var ok := G.load_game()
	print("loaded: ", ok, " coins ", G.coins, " items ", G.items)
	G.coins += 1
	G.save_game()
	var d2: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_PATH))
	var kept_key: bool = d2.has("future_feature") and int(d2["future_feature"]["dragons"]) == 3
	var kept_item: bool = d2.get("_unknown_items", {}).has("rocket_skates")
	print("kept future key: ", kept_key, "  kept future item: ", kept_item, "  coins saved: ", d2.get("coins"))
	# new game after that must NOT inherit the future data
	G.reset()
	G.save_game()
	var d3: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_PATH))
	print("fresh game clean: ", not d3.has("future_feature"))
	print("SAVECOMPAT ", "PASS" if kept_key and kept_item and int(d2.get("coins")) == 1235 and not d3.has("future_feature") else "FAIL")


# ================================================================== multiplayer (2 headless copies)
func _wait_flag(k: String, sec: float) -> bool:
	var t0 := Time.get_ticks_msec()
	while not G.flag(k):
		await get_tree().process_frame
		if Time.get_ticks_msec() - t0 > sec * 1000.0:
			print("!!! timed out waiting for flag ", k)
			results.append("TIMEOUT flag " + k)
			return false
	return true


func _mp_strong() -> void:
	G.lv = 30
	G.hp = G.max_hp()
	G.weapon = "candy_cane" if Data.WEAPONS.has("candy_cane") else G.weapon
	G.coins = 5000


func _mp_report(tag: String) -> void:
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print(tag, " RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


func mp_host_test() -> void:
	var W = G.world
	pattern = ["ok"]
	# always start from a brand-new test world (old checkpoint flags would desync the two copies)
	for pth in [G.slot_path("mp", 1), G.slot_path("mp", 1).replace(".json", ".bak.json")]:
		if FileAccess.file_exists(pth) and pth.contains("TEST_ONLY"):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(pth))
	var err: String = Net.host_world(1, "Hosty")
	print("host_world: '", err, "' save ", G.SAVE_PATH)
	if err != "":
		_mp_report("MPHOST")
		return
	await step("host intro", G.main._enter_mp_world, 90)
	_mp_strong()
	G.set_flag("intro_done")
	W.set_area("out", Vector2i(42, 32))
	G.mode = "world"
	# 1. wait for the friend
	var t0 := Time.get_ticks_msec()
	while Net.n_players() < 2 and Time.get_ticks_msec() - t0 < 90000:
		await get_tree().process_frame
	print("players: ", Net.roster)
	results.append(("OK " if Net.n_players() == 2 else "FAIL ") + "friend joined")
	# 2. positions
	await wait(2.0)
	var rid: int = Net.remotes.keys()[0] if Net.remotes.size() > 0 else -1
	print("remote: ", Net.remotes.get(rid, {}).get("name", "?"), " area ", Net.remotes.get(rid, {}).get("area", "?"), " pos ", Net.remotes.get(rid, {}).get("pos", "?"))
	results.append(("OK " if rid > 0 and str(Net.remotes[rid].get("name", "")) == "Joiny" else "FAIL ") + "see friend's position")
	# 3. shared story flags (both directions)
	G.set_flag("p_host_hello")
	var ok3 := await _wait_flag("p_client_hello", 30)
	results.append(("OK " if ok3 else "FAIL ") + "flags sync both ways")
	# 3b. chat + gifts
	Net.say_chat("hello friend")
	var jid: int = Net.remotes.keys()[0] if Net.remotes.size() > 0 else -1
	var c_before := G.coins
	var gave: bool = Net.gift(jid, 100, "")
	results.append(("OK " if gave and G.coins == c_before - 100 else "FAIL ") + "gift 100 coins")
	await _wait_flag("p_client_got_gift", 30)
	results.append(("OK " if G.flag("p_client_got_gift") else "FAIL ") + "friend received the gift + chat")
	# 4. team sticker book
	G.xdict("stickers")["first_friend"] = G.day
	G.xdict("sticker_by")["first_friend"] = "Hosty"
	await _wait_flag("p_client_saw_sticker", 30)
	results.append(("OK " if G.xdict("stickers").has("pet") else "FAIL ") + "team sticker from friend")
	# 5. co-op battle: start a fight right next to the friend
	G.set_flag("p_battle_ready")
	await _wait_flag("p_client_in_world", 30)
	await wait(1.0)
	G.clock = 23 * 60
	await step("coop battle", S.night_battle.bind("gummy"), 240)
	G.mode = "world"
	print("host battle done, bonks ", G.bonks, " befriends ", G.befriends, " hp ", G.hp)
	await _wait_flag("p_client_battle_done", 120)
	# 6. homes: buy the cottage, friend asks to move in, we say yes
	G.set_flag("own_cottage")
	Net.register_home("cottage")
	G.set_flag("p_home_bought")
	pattern = ["ok"]
	var t6 := Time.get_ticks_msec()
	while not G.flag("p_client_moved_in") and Time.get_ticks_msec() - t6 < 60000:
		await get_tree().process_frame
	print("home_share: ", G.xdict("home_share"))
	results.append(("OK " if "Joiny" in G.xdict("home_share").get("cottage", {}).get("guests", []) else "FAIL ") + "home shared with friend")
	# 7. sleep together
	G.set_flag("p_sleep")
	G.clock = 23 * 60
	W.enter_building("cottage")
	pattern = ["ok"]
	var day0 := G.day
	var t7 := Time.get_ticks_msec()
	await step("sleep together", S.sleep_now.bind("cottage"), 120)
	print("after sleep: day ", day0, " -> ", G.day, "  took ", (Time.get_ticks_msec() - t7) / 1000.0, "s")
	results.append(("OK " if G.day == day0 + 1 else "FAIL ") + "slept until morning")
	W.set_area("out", Vector2i(42, 32))
	G.mode = "world"
	# 8. save world: both players inside
	await wait(4.0)
	Net.save_world()
	var wd: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(G.SAVE_PATH))
	print("world save players: ", wd.get("players", {}).keys(), "  shared flags ", (wd.get("shared", {}).get("flags", {}) as Dictionary).size())
	results.append(("OK " if wd.get("players", {}).has("Joiny") and wd.get("players", {}).has("Hosty") else "FAIL ") + "world save has both players")
	results.append(("OK " if not wd["players"]["Hosty"].get("pflags", {}).is_empty() and wd["players"]["Hosty"]["pflags"].has("own_cottage") else "FAIL ") + "home stays personal")
	# 9. final boss with 2 stages, both players in the plant
	_mp_strong()
	G.set_flag("p_boss")
	W.enter_building("plant")
	await _wait_flag("p_client_in_plant", 30)
	await wait(1.5)
	G.mode = "world"
	var res := {"r": ""}
	var bossfn := func():
		res["r"] = await G.main.fight("boss", false)
	await step("boss 2 stages", bossfn, 600)
	print("boss result: ", res["r"], "  stage reached ", G.battle.stage)
	results.append(("OK " if G.battle.stage == 2 and res["r"] in ["bonk", "friend"] else "FAIL ") + "boss stage 2 beaten")
	G.mode = "world"
	G.set_flag("p_done")
	var t9 := Time.get_ticks_msec()
	while Net.n_players() > 1 and Time.get_ticks_msec() - t9 < 30000:
		await get_tree().process_frame
	results.append(("OK " if Net.n_players() == 1 else "FAIL ") + "friend left cleanly")
	Net._close()
	_mp_report("MPHOST")


func mp_join_test(addr: String) -> void:
	var W = G.world
	pattern = ["ok"]
	var err := "x"
	var t0 := Time.get_ticks_msec()
	while err != "" and Time.get_ticks_msec() - t0 < 60000:
		err = await Net.join(addr, "Joiny")
		if err != "":
			await wait(1.0)
	print("join: '", err, "' roster ", Net.roster)
	results.append(("OK " if err == "" else "FAIL ") + "joined host")
	if err != "":
		_mp_report("MPJOIN")
		return
	await step("joiner intro", G.main._enter_mp_world, 90)
	_mp_strong()
	W.set_area("out", Vector2i(43, 32))
	G.mode = "world"
	await _wait_flag("p_host_hello", 30)
	results.append(("OK " if G.flag("p_host_hello") else "FAIL ") + "got host's flag")
	G.set_flag("p_client_hello")
	var cj0 := G.coins
	var t1b := Time.get_ticks_msec()
	while (G.coins < cj0 + 100 or Net.bubble_for(1) == "") and Time.get_ticks_msec() - t1b < 30000:
		await get_tree().process_frame
	print("joiner: coins +", G.coins - cj0, " host bubble '", Net.bubble_for(1), "'")
	results.append(("OK " if G.coins >= cj0 + 100 and Net.bubble_for(1) == "hello friend" else "FAIL ") + "got gift + saw chat bubble")
	G.set_flag("p_client_got_gift")
	# team sticker: see the host's, add one of ours
	var t1 := Time.get_ticks_msec()
	while not G.xdict("stickers").has("first_friend") and Time.get_ticks_msec() - t1 < 30000:
		await get_tree().process_frame
	results.append(("OK " if G.xdict("stickers").has("first_friend") else "FAIL ") + "team sticker from host")
	G.xdict("stickers")["pet"] = G.day
	G.set_flag("p_client_saw_sticker")
	# co-op battle: just stand here; the host's fight pulls us in
	await _wait_flag("p_battle_ready", 30)
	W.set_area("out", Vector2i(43, 32))
	G.mode = "world"
	W.busy = false
	G.set_flag("p_client_in_world")
	var joined := false
	var t2 := Time.get_ticks_msec()
	while Time.get_ticks_msec() - t2 < 60000:
		await get_tree().process_frame
		if G.mode == "battle":
			joined = true
		if joined and G.mode == "world" and not W.busy:
			break
	print("joiner battle: joined=", joined, " bonks ", G.bonks, " befriends ", G.befriends)
	results.append(("OK " if joined else "FAIL ") + "pulled into co-op battle")
	G.set_flag("p_client_battle_done")
	# homes: ask to move into the host's cottage
	await _wait_flag("p_home_bought", 30)
	await wait(1.0)
	print("owner of cottage: ", Net.home_owner("cottage"))
	Net.ask_to_share("cottage")
	var t3 := Time.get_ticks_msec()
	while not L.owns("cottage") and Time.get_ticks_msec() - t3 < 40000:
		await get_tree().process_frame
	results.append(("OK " if L.owns("cottage") and not G.flag("own_cottage") else "FAIL ") + "moved into host's home (shared, not owned)")
	G.set_flag("p_client_moved_in")
	# sleep together
	await _wait_flag("p_sleep", 30)
	W.enter_building("cottage")
	pattern = ["ok"]
	var jday0 := G.day
	await step("joiner sleeps", S.sleep_now.bind("cottage"), 120)
	print("joiner after sleep: day ", jday0, " -> ", G.day)
	results.append(("OK " if G.day == jday0 + 1 else "FAIL ") + "woke up together")
	W.set_area("out", Vector2i(43, 32))
	G.mode = "world"
	# boss: go into the plant and get pulled into the fight
	await _wait_flag("p_boss", 60)
	_mp_strong()
	W.enter_building("plant")
	G.mode = "world"
	W.busy = false
	G.set_flag("p_client_in_plant")
	var t4 := Time.get_ticks_msec()
	var saw2 := false
	var in_boss := false
	var dbg_t := 0
	while Time.get_ticks_msec() - t4 < 600000:
		await get_tree().process_frame
		if Time.get_ticks_msec() - dbg_t > 5000 and Time.get_ticks_msec() - t4 < 40000:
			dbg_t = Time.get_ticks_msec()
			print("[joiner] mode ", G.mode, " area ", G.area, " busy ", W.busy, " ui ", G.ui.blocking(), " pending ", Net.pending_joins.size(), " dlg ", str(G.ui.dlg.get("text", "")).substr(0, 50))
		if G.mode == "battle":
			in_boss = true
			if G.battle.stage == 2:
				saw2 = true
		if G.flag("p_done"):
			break
	print("joiner boss: joined=", in_boss, " saw stage 2=", saw2)
	results.append(("OK " if in_boss and saw2 else "FAIL ") + "fought MEGA GRUMBLECANE together")
	while G.mode != "world" or W.busy:
		await get_tree().process_frame
		if Time.get_ticks_msec() - t4 > 660000:
			break
	await Net.leave()
	_mp_report("MPJOIN")


func cars_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 100000
	G.clock = 10 * 60
	G.car["owned"] = true
	G.xset("cars", ["kart"])
	W.set_area("out", Vector2i(42, 32))
	W.place_car(Vector2i(43, 32))
	print("kart: spd ", G.car_speed(), " hp ", G.car_max_hp(), " tank ", G.car_tank())
	# buy the jeep (menu index 1) and swap to it
	W.enter_building("garage")
	pattern = ["down", "ok", "ok", "ok", "ok", "ok", "cancel", "cancel"]
	await step("buy jeep", S.car_dealer, 40)
	print("owned ", G.cars_owned(), " driving ", G.car_model(), " spd ", G.car_speed(), " hp ", G.car_max_hp(), " tank ", G.car_tank(), " coins ", G.coins)
	results.append(("OK " if "jeep" in G.cars_owned() else "FAIL ") + "bought jeep")
	results.append(("OK " if G.car_model() == "jeep" and G.car_max_hp() == 70 else "FAIL ") + "driving jeep with its bonus")
	# saucer locked before the Rumble ends
	G.car["model"] = "saucer"
	var ok_lock := G.car_model() == "saucer"
	G.car["model"] = "jeep"
	# every car draws while driving (headless draw runs)
	W.set_area("out", Vector2i(42, 32))
	for m in G.CAR_ORDER:
		G.car["model"] = m
		print(m, " tex ", Art.tex.has(G.car_tex_key()), " speed ", int(G.car_speed()), " hp ", G.car_max_hp(), " tank ", G.car_tank())
		results.append(("OK " if Art.tex.has(G.car_tex_key()) else "FAIL ") + "texture " + m)
		W.driving = true
		for i in 10:
			await get_tree().process_frame
		W.driving = false
	G.xset("cars", G.CAR_ORDER.duplicate())
	X.check_stickers()
	print("stickers ", G.xdict("stickers").keys())
	# save/load keeps model + garage
	G.car["model"] = "limo"
	G.save_game()
	G.load_game()
	print("after reload: model ", G.car_model(), " owned ", G.cars_owned())
	results.append(("OK " if G.car_model() == "limo" and G.cars_owned().size() == G.CAR_ORDER.size() else "FAIL ") + "car survives save/load")
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("CARS RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


func _press(a: String) -> void:
	G.inject[a] = true
	await get_tree().process_frame
	await get_tree().process_frame


func decor_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 50000
	G.clock = 10 * 60
	G.set_flag("own_cottage")
	G.house = "cottage"
	W.set_area("out", Vector2i(42, 32))
	# shop: buy a plant from Iris
	await _talk_in("realtor", "iris", ["ok", "ok", "ok", "cancel", "ok", "ok"], 40)
	print("inventory after shop: ", D.inv(), " coins ", G.coins)
	results.append(("OK " if int(D.inv().get("plant", 0)) >= 1 else "FAIL ") + "bought furniture from Iris")
	# give a bunch more
	for k in ["sofa", "desk", "gumball", "soda", "stove", "statue", "rug", "candy_shelf", "arcade", "aquarium", "table"]:
		D.inv()[k] = int(D.inv().get(k, 0)) + 1
	W.enter_building("cottage")
	G.mode = "world"
	# cursor-driven placement of the plant (cursor starts in front of the player)
	auto = false
	W.pos = Vector2(5 * 16 + 8, 12 * 16 + 12)   # v1.2: the cottage's big front hall
	W.dir = "up"
	var flow := {"done": false}
	W.busy = true   # like the real Menu > Decorate Home (world.run)
	var pf := func():
		await D._place_flow("cottage")
		flow["done"] = true
	pf.call()
	await get_tree().process_frame
	await _press("ok")          # PLACE WHAT? -> first item (plant)
	for i in 5:
		await get_tree().process_frame
	print("cursor on: ", D.cursor_on, " at ", D.cursor, " ok? '", D.can_place("cottage", D.cursor, "plant"), "'")
	for i in 3:
		await get_tree().process_frame     # let the cursor draw
	await _press("ok")          # place it
	for i in 10:
		await get_tree().process_frame
	auto = true
	W.busy = false
	print("placed: ", D.placed_in("cottage"), " flow done ", flow["done"])
	results.append(("OK " if D.placed_in("cottage").size() == 1 else "FAIL ") + "placed with the cursor")
	# place the rest automatically on any legal tile
	var iw: int = W.interior["w"]
	var ih: int = W.interior["h"]
	for k in ["sofa", "desk", "gumball", "soda", "stove", "statue", "rug", "candy_shelf", "arcade", "aquarium", "table"]:
		var done := false
		for y in range(2, ih - 1):
			for x in range(1, iw - 1):
				if not done and D.can_place("cottage", Vector2i(x, y), k) == "":
					D.placed_in("cottage").append([k, x, y])
					D.inv()[k] = int(D.inv()[k]) - 1
					D._rebuild()
					done = true
		if not done:
			print("  no room for ", k)
	print("cottage decor (", D.coziness("cottage"), "): ", D.placed_in("cottage"))
	# reachability: every walkable tile + furniture still reachable
	var bad := 0
	var tiles: PackedByteArray = W.interior["tiles"]
	var entry := Vector2i(int(iw / 2), ih - 2)
	var seen := {entry: true}
	var q := [entry]
	while q.size() > 0:
		var p: Vector2i = q.pop_front()
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + dv
			if n.x < 0 or n.y < 0 or n.x >= iw or n.y >= ih or seen.has(n) or W.is_solid(n.x, n.y):
				continue
			seen[n] = true
			q.append(n)
	for y in range(2, ih - 1):
		for x in range(1, iw - 1):
			if not W.is_solid(x, y) and not seen.has(Vector2i(x, y)):
				bad += 1
	results.append(("OK " if bad == 0 else "FAIL ") + "room still fully walkable (%d stuck tiles)" % bad)
	# the blocking rule: try to wall off the bed corner
	var blocked := 0
	for y in range(2, ih - 1):
		for x in range(1, iw - 1):
			var why := D.can_place("cottage", Vector2i(x, y), "table")
			if why.contains("block") or why.contains("reach"):
				blocked += 1
	print("spots refused because they'd block something: ", blocked)
	# sprites + interactions
	print("sprites: ", X.decor_for("cottage").size())
	results.append(("OK " if X.decor_for("cottage").size() >= 2 else "FAIL ") + "gumball + statue drawn as decorations")
	var s0 := G.smarts
	for k in ["desk", "soda", "stove", "gumball", "candy_shelf", "sofa", "statue"]:
		for pl in D.placed_in("cottage"):
			if pl[0] == k:
				var tp := Vector2i(int(pl[1]), int(pl[2]))
				var key: String = {"desk": "desk", "soda": "soda_table", "stove": "stove", "gumball": "furni", "candy_shelf": "candy_shelf", "sofa": "bench", "statue": "furni"}[k]
				pattern = ["ok"]
				G.hp = 1
				await step("use " + k, S.interact_tile.bind(key, tp), 20)
				if k == "desk":
					await step("use desk again", S.interact_tile.bind(key, tp), 20)
	print("smarts ", s0, " -> ", G.smarts, "  hp ", G.hp, "  items ", G.items)
	results.append(("OK " if G.smarts == s0 + 1 else "FAIL ") + "desk gives +1 smarts once a day")
	print("morning: ", D.morning_bonus())
	# pick one back up with the cursor
	auto = false
	var pl0: Array = D.placed_in("cottage")[0]
	var rf := {"done": false}
	W.busy = true
	var rfn := func():
		await D._remove_flow("cottage")
		rf["done"] = true
	rfn.call()
	await get_tree().process_frame
	D.cursor = Vector2i(int(pl0[1]), int(pl0[2]))
	await _press("ok")
	for i in 5:
		await get_tree().process_frame
	auto = true
	W.busy = false
	results.append(("OK " if int(D.inv().get(str(pl0[0]), 0)) >= 1 and D.item_at("cottage", Vector2i(int(pl0[1]), int(pl0[2]))) == "" else "FAIL ") + "picked furniture back up")
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").keys())
	G.save_game()
	var before := D.placed_in("cottage").size()
	G.load_game()
	results.append(("OK " if D.placed_in("cottage").size() == before else "FAIL ") + "furniture saved")
	# someone else's home doesn't get my furniture
	G.flags.erase("own_cottage")
	W.enter_building("cottage")
	results.append(("OK " if X.decor_for("cottage").is_empty() else "FAIL ") + "only shows in homes you own")
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("DECOR RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


## Debug: write the whole outdoor map (tiles + buildings + doors + NPCs) to a PNG.
func map_image(path: String) -> void:
	var W = G.world
	var k := 4
	var img := Image.create_empty(W.W * k, W.H * k, false, Image.FORMAT_RGBA8)
	for y in W.H:
		for x in W.W:
			var col := Color("#" + W.MINI_COLORS.get(W.T(x, y), "5eb35e"))
			img.fill_rect(Rect2i(x * k, y * k, k, k), col)
	for b in W.BUILDINGS:
		img.fill_rect(Rect2i(b["x"] * k, b["y"] * k, b["w"] * k, b["h"] * k), Color("#" + b["roof"]))
		img.fill_rect(Rect2i(b["x"] * k, (b["y"] + b["h"] - 1) * k, b["w"] * k, k), Color("#" + b["wall"]).darkened(0.2))
	for d in W.door_at:
		img.fill_rect(Rect2i(d.x * k, d.y * k, k, k), Color.BLACK)
	for n in W.OUT_NPCS:
		img.fill_rect(Rect2i(n[1] * k, n[2] * k, k, k), Color.MAGENTA)
	img.save_png(path)
	print("map image saved ", W.W, "x", W.H)


func _check(ok: bool, what: String) -> void:
	results.append(("OK " if ok else "FAIL ") + what)


func lake_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 200000
	G.clock = 10 * 60
	G.set_flag("own_cottage")
	W.set_area("out", Vector2i(42, 32))
	# ---- pets
	var stop_after := func(cond: Callable):
		while not cond.call():
			await get_tree().process_frame
		pattern = ["cancel", "cancel", "ok"]
	stop_after.call(func(): return D.house_pets().size() >= 1)
	await _talk_in("petshop", "pam", ["ok"], 60)
	print("pets: ", D.house_pets())
	_check(D.house_pets().size() >= 1 and D.house_pets()[0]["home"] == "cottage", "adopted a house pet")
	W.enter_building("cottage")
	G.mode = "world"
	for i in 90:
		await get_tree().process_frame
	print("pet ents in cottage: ", D.pet_ents.size(), " pos ", D.pet_ents[0]["pos"] if D.pet_ents.size() > 0 else "-")
	_check(D.pet_ents.size() >= 1, "pet lives in the house")
	if D.pet_ents.size() > 0:
		pattern = ["ok"]
		await step("pet the pet", D.pet_house_pet.bind(D.pet_ents[0]), 20)
	W.set_area("out", Vector2i(42, 32))
	G.mode = "world"
	_check(D.pet_ents.is_empty() or G.area == "out", "pets don't follow you outside")
	# ---- boats at the marina
	stop_after.call(func(): return Lake.boats_owned().size() >= 1)
	await _talk_in("marina", "coral", ["ok"], 60)
	print("boats: ", Lake.boats_owned(), " current ", Lake.boat_model())
	_check(Lake.boats_owned().size() >= 1, "bought a boat")
	# launch from the end of the marina pier
	W.set_area("out", Vector2i(Lake.PIER_X, 139))
	G.mode = "world"
	W.dir = "down"
	var water := Vector2i(Lake.PIER_X, 141)
	print("tile below pier end: ", W.T(water.x, water.y), " water=", W.WATER)
	pattern = ["ok"]
	await step("launch boat", S.interact_tile.bind("water", water), 20)
	_check(Lake.boating, "sailing on the lake")
	# sail around
	G.mode = "world"
	W.busy = false
	auto = false
	var p0: Vector2 = W.pos
	_hold("right")
	await wait(1.0)
	_hold("down")
	await wait(0.6)
	_hold("")
	auto = true
	var tp := Vector2i(int(W.pos.x / 16), int(W.pos.y / 16))
	print("boat moved ", p0, " -> ", W.pos, " tile ", W.T(tp.x, tp.y))
	_check(W.pos.distance_to(p0) > 20 and W.T(tp.x, tp.y) == W.WATER, "boat moves and stays on water")
	# boat menu: fish, sell, sleep
	pattern = ["ok"]
	await step("fish from boat", Lake.boat_menu, 60)
	print("items after fishing: ", G.items)
	G.add_item("fish_9", 2)
	var c0 := G.coins
	pattern = ["ok"]
	await step("sell from boat cooler", X.sell_fish.bind("Fish Cooler", ""), 30)
	print("cooler sold for ", G.coins - c0)
	_check(G.coins > c0, "sold fish from the boat")
	G.clock = 22 * 60
	var day0 := G.day
	pattern = ["ok"]
	await step("sleep on boat", Lake.boat_sleep, 60)
	print("boat sleep: day ", day0, " -> ", G.day, " save px ", G.px, ",", G.py)
	_check(G.day == day0 + 1, "slept in the boat's bed")
	var sp := Vector2i(int(G.px / 16), int(G.py / 16))
	_check(W.T(sp.x, sp.y) != W.WATER, "save never puts you in the water")
	# hop off next to the pier
	W.pos = Vector2(Lake.PIER_X * 16 + 8 + 16, 138 * 16 + 10)
	print("hop-off spot tile ", W.T(Lake.PIER_X + 1, 138))
	var off: bool = Lake.hop_off()
	_check(off and not Lake.boating, "hopped off onto the pier")
	# ---- fisherman job at midnight
	G.clock = 0.5 * 60
	G.add_item("fish_10", 2)
	G.add_item("fish_0", 2)
	var c1 := G.coins
	await _talk_in("marina", "pike", ["ok"], 40)
	print("pike paid ", G.coins - c1, " fisher rank xp ", G.jobs.get("fisher", 0), " at clock ", int(G.clock))
	_check(G.coins > c1 and int(G.jobs.get("fisher", 0)) == 1, "fisherman job works at midnight")
	# ---- houseboat home
	G.set_flag("own_houseboat")
	W.set_area("out", Vector2i(42, 32))
	pattern = ["ok"]
	await step("enter houseboat", S.try_enter.bind("houseboat"), 30)
	print("area ", G.area)
	_check(G.area == "houseboat", "houseboat is a home you can enter")
	G.add_item("fish_8", 3)
	var c2 := G.coins
	pattern = ["ok"]
	await step("houseboat cooler", S.interact_tile.bind("cooler", Vector2i(9, 2)), 20)
	_check(G.coins > c2, "sell fish at the houseboat")
	# ---- hometown
	W.set_area("out", Vector2i(40, 34))
	G.mode = "world"
	pattern = ["ok"]
	await step("bus before a million", S.interact_tile.bind("bus_sign", Vector2i(39, 33)), 20)
	_check(G.area == "out", "no bus home before a million")
	G.set_flag("millionaire")
	await step("bus home", S.interact_tile.bind("bus_sign", Vector2i(39, 33)), 60)
	print("area after bus: ", G.area, " went_home ", G.flag("went_home"))
	_check(G.area == "hometown" and G.flag("went_home"), "rode the bus home")
	G.mode = "world"
	for n in ["mom", "dad", "sib"]:
		pattern = ["ok"]
		await step("talk " + n, S.talk.bind(n), 20)
	await step("photo album", S.interact_tile.bind("board", Vector2i(12, 2)), 20)
	pattern = ["ok"]
	await step("bus back", Lake.leave_hometown, 30)
	print("back in ", G.area, " at ", W.pos / 16)
	_check(G.area == "out", "bus back to Sprinkleton")
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").keys())
	G.save_game()
	G.load_game()
	_check(Lake.boats_owned().size() >= 1 and D.house_pets().size() >= 1, "boats + pets saved")
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("LAKE RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


func settings_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.clock = 10 * 60
	W.set_area("out", Vector2i(42, 32))
	# text speed cycles, volumes apply
	Opt.text_speed = 3
	print("instant text cps ", Opt.text_cps())
	Opt.text_speed = 1
	# admin: wrong code first
	next_names = ["letmein"]
	pattern = ["down", "down", "down", "down", "down", "down", "down", "ok", "cancel", "cancel"]   # v1.2: Admin Panel is 8th
	await step("admin wrong code", Opt.settings_menu, 30)
	_check(not Opt.admin, "wrong code is refused")
	next_names = ["fcsewq2"]
	await step("admin right code", Opt.settings_menu, 30)
	_check(Opt.admin, "right code unlocks the admin panel")
	# admin features (call directly)
	var c0 := G.coins
	pattern = ["ok"]
	await step("admin +10k", Opt._admin_money, 20)
	_check(G.coins == c0 + 10000, "admin: +10,000 coins")
	pattern = ["ok"]
	await step("admin god mode", Opt._admin_powers, 20)
	_check(Opt.god_mode, "admin: god mode on")
	pattern = ["down", "down", "down", "ok"]
	await step("admin night", Opt._admin_world, 20)
	print("clock after admin night ", G.clock)
	_check(G.clock >= 21 * 60, "admin: set time to night")
	pattern = ["down", "down", "down", "down", "ok", "ok"]
	await step("admin teleport", Opt._admin_world, 20)
	print("teleported to ", W.pos / 16)
	G.hp = 10
	G.battle.e = {"atk": 99, "chill": 0}
	G.battle._soul_hit()
	_check(G.hp == 10, "god mode: no damage")
	G.battle.visible = false
	G.mode = "world"
	Opt.world_message("Hello world!")
	await wait(2.0)   # let the banner finish
	# rebinding (simulate a captured key)
	auto = false
	var guard := 0
	while (not G.ui.dlg.is_empty() or W.busy or not G.ui.mnu.is_empty()) and guard < 400:
		guard += 1
		await _press("ok" if G.ui.mnu.is_empty() else "cancel")
	var flow := {"done": false}
	var fl := func():
		await Opt.controls_menu()
		flow["done"] = true
	fl.call()
	print("[rebind] started, menu=", G.ui.mnu.get("title", ""), " banner=", G.ui.banner.size(), " dlg=", G.ui.dlg.get("text", ""), " name=", G.ui.name_mode, " map=", G.ui.map_mode)
	while G.ui.mnu.is_empty():
		await get_tree().process_frame
	await wait(0.5)
	for i in 4:
		await _press("down")       # Move up -> ... -> OK / Talk (index 4)
	await _press("ok")
	print("[rebind] after ok: sel=", G.ui.mnu.get("sel", -1), " capturing=", Opt.capturing, " menu=", G.ui.mnu.get("title", ""))
	var tw := 0
	while not Opt.capturing and tw < 200:
		tw += 1
		await get_tree().process_frame
	print("[rebind] capturing=", Opt.capturing)
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_P
	ev.pressed = true
	Opt._input(ev)
	await wait(0.5)
	await _press("cancel")
	for i in 5:
		await get_tree().process_frame
	auto = true
	_check(Opt.key_name("ok").contains("P"), "rebind OK to P")
	print("ok keys now: ", Opt.key_name("ok"))
	Opt._reset_keys()
	Opt.keys = {}
	Opt.save_settings()
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("SETTINGS RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


func _clear_ui() -> void:
	var W = G.world
	var guard := 0
	while (not G.ui.dlg.is_empty() or not G.ui.mnu.is_empty() or W.busy or not G.ui.banner.is_empty()) and guard < 600:
		guard += 1
		await _press("ok" if G.ui.mnu.is_empty() else "cancel")


func v1_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.coins = 500000
	G.lv = 40
	G.hp = G.max_hp()
	G.weapon = "cannon"
	G.clock = 10 * 60
	G.set_flag("own_cottage")
	W.set_area("out", Vector2i(42, 32))
	# ---- journal
	pattern = ["ok", "ok", "ok", "ok", "ok", "ok", "ok", "ok", "cancel"]
	await step("journal", Jr.journal, 40)
	print("journal goals: ", Jr.goals().size(), "  checklist rows ", Jr.checklist().size(), "  hints ", Jr.hints().size())
	_check(Jr.checklist().size() >= 10, "journal checklist")
	# ---- character creator: toggle gender + style, then Done
	auto = false
	var cf := {"done": false}
	var cfn := func():
		await Look.creator("TEST")
		cf["done"] = true
	cfn.call()
	await wait(0.4)
	await _press("ok")          # gender -> girl
	await wait(0.2)
	await _press("down")
	await _press("ok")          # style
	await wait(0.2)
	for i in 6:
		await _press("down")
	await _press("ok")          # Done
	await wait(0.3)
	auto = true
	print("look: ", G.xdict("look"), " done ", cf["done"])
	_check(str(G.xdict("look").get("gender", "")) == "girl" and Art.tex.has("player_side_1"), "character creator saves your look")
	# ---- Candy Range: play, a shift, buy a gun
	G.clock = 10 * 60
	W.enter_building("range")
	G.set_flag("pop_met")
	G.set_flag("range_met")
	pattern = ["ok"]
	var c0 := G.coins
	var pop_play := func():
		var sc: int = await G.main.play_mini_p("range", {"gun": 0})
		await Fun._range_result(sc, false)
	await step("range round", pop_play, 60)
	print("range best ", G.xint("range_best"))
	_check(G.xint("range_best") > 0, "Candy Range: popped targets")
	var shift := func():
		var sc2: int = await G.main.play_mini_p("range", {"gun": 1, "shift": true})
		J._pay_shift("range", G.job_pay("range", sc2 * 3 + 10), 60.0)
	var c1 := G.coins
	await step("range shift", shift, 60)
	_check(G.coins > c1 and int(G.jobs.get("range", 0)) == 1, "Range attendant job pays")
	pattern = ["ok", "ok", "ok"]
	await step("buy bubble gun", Fun._gun_shop.bind("freezy"), 30)
	print("weapon ", G.weapon, " guns ", G.xdict("guns"))
	_check(G.weapon == "bubble_gun", "bought + equipped a bubble gun")
	# ---- Candy Crazy
	var rage := func():
		var n: int = await G.main.play_mini_p("rage", {})
		G.bump("smash", n)
	await step("candy crazy", rage, 60)
	print("smashed: ", G.xdict("stats").get("smash", 0))
	_check(int(G.xdict("stats").get("smash", 0)) > 5, "Candy Crazy smashing")
	# ---- rebirth
	G.age = 2
	G.set_flag("life_mode")
	G.life_day = 12
	var sm0 := G.smarts
	var pay0 := G.job_pay("soda", 100)
	pattern = ["ok"]
	await step("fountain", Fun.fountain, 30)
	print("after rebirth: age ", G.age, " life_day ", G.life_day, " rebirths ", Fun.rebirths(), " smarts ", sm0, "->", G.smarts, " pay ", pay0, "->", G.job_pay("soda", 100))
	_check(G.age == 0 and Fun.rebirths() == 1 and G.smarts == sm0 + 25 and G.job_pay("soda", 100) > pay0, "rebirth: kid again, +25 smarts, better pay")
	var sm1 := G.smarts
	G.add_smarts(2)
	_check(G.smarts == sm1 + 3, "smarts earned 50% faster after a rebirth")
	# ---- STORY 2
	G.set_flag("boss_done")
	G.flags["ending"] = "friend"
	G.life_day = 2
	print("morning news: ", Story2.on_morning(), " step ", Story2.step())
	G.mode = "world"
	await _talk_in("hall", "mayor", ["ok"], 30)
	_check(Story2.step() == 2, "story: the Mayor asks for help")
	W.set_area("out", Vector2i(42, 32))
	for fp in Story2.FOOTPRINTS:
		pattern = ["ok"]
		await step("footprint", S.pickup.bind(fp), 20)
	_check(Story2.step() == 3, "story: 3 sour footprints")
	await _talk_in("embassy", "sourpuss", ["ok"], 30)
	_check(Story2.step() == 4, "story: Sourville's contests")
	Story2.contest("range", 25)
	Story2.contest("race", 1)
	pattern = ["ok"]
	await _talk_in("embassy", "sourpuss", ["ok"], 120)
	G.mode = "world"
	await _clear_ui()
	print("champion beaten: ", G.flag("s2_c_battle"))
	await _talk_in("embassy", "sourpuss", ["ok"], 30)
	_check(Story2.step() == 5, "story: the Thief strikes tonight")
	G.clock = 23 * 60
	_check(Story2.npc_visible("thief"), "story: Thief appears at night")
	W.set_area("out", Vector2i(112, 199))
	pattern = ["ok"]
	await step("fight thief", S.talk.bind("thief"), 180)
	G.mode = "world"
	await _clear_ui()
	_check(Story2.step() == 6, "story: Thief beaten")
	G.clock = 11 * 60
	pattern = ["ok"]
	await step("fight sour king", S.talk.bind("sourking"), 240)
	G.mode = "world"
	await _clear_ui()
	_check(Story2.step() == 7, "story: Sour King beaten, sprinkles saved")
	G.age = 2
	print("act 3 news: ", Story2.on_morning())
	await _talk_in("lodge", "lumi", ["ok"], 30)
	_check(Story2.step() == 9, "story: the Melting begins")
	W.set_area("out", Vector2i(42, 32))
	for cr in Story2.CRYSTALS:
		pattern = ["ok"]
		await step("crystal", S.pickup.bind(cr), 20)
	_check(Story2.step() == 10, "story: 5 Frost Crystals")
	await _talk_in("lodge", "lumi", ["ok"], 300)
	G.mode = "world"
	await _clear_ui()
	_check(Story2.step() == 11, "story: Sir Scorchalot beaten")
	# ---- regions: farmer job, Greta, desert treasure, pumps
	G.task = {}
	G.clock = 9 * 60
	await _talk_in("farm", "fudgeworth", ["ok"], 30)
	G.mode = "world"
	W.set_area("out", Vector2i(110, 197))
	print("farm task: ", G.task.get("kind", "none"), " targets ", G.task.get("targets", []).size())
	pattern = ["ok"]
	await _finish_task("farm harvest")
	G.add_item("shovel")
	var ts: Array = Rg.treasure_spots()
	var c3 := G.coins
	pattern = ["ok"]
	await step("dig treasure", S.pickup.bind(ts[0]), 20)
	print("treasure spots ", ts.size(), " coins +", G.coins - c3, " items ", G.items.keys())
	_check(ts.size() == 5, "5 desert treasure spots today")
	X.check_stickers()
	print("stickers: ", G.xdict("stickers").keys())
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("V1 RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


## Visual tour (WINDOWED): saves screenshots of every new area, menu and mini-game.
func shots3() -> void:
	Engine.time_scale = 1.0
	auto = false
	var W = G.world
	var dirp := ProjectSettings.globalize_path("user://shots3/")
	DirAccess.make_dir_recursive_absolute(dirp)
	var shot := func(name: String):
		await get_tree().process_frame
		await get_tree().process_frame
		await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(dirp + name + ".png")
		print("shot ", name)
	# title
	G.main.go_title()
	await wait(1.2)
	await shot.call("01_title")
	G.ui.mnu = {}
	G.main.title_running = false
	# a rich, grown-up player with lots of stuff
	G.reset()
	G.player_name = "Mittens"
	G.coins = 250000
	G.lv = 25
	G.hp = G.max_hp()
	G.age = 1
	G.set_flag("life_mode")
	G.set_flag("boss_done")
	G.set_flag("intro_done")
	G.flags["ending"] = "friend"
	G.set_flag("own_cottage")
	G.car["owned"] = true
	G.car["model"] = "racer"
	G.car["speed"] = 3
	G.xset("cars", ["kart", "racer"])
	G.xset("boats", ["speedboat"])
	G.xset("boat", "speedboat")
	G.xset("hat", "propeller")
	G.xdict("hats")["propeller"] = true
	G.mode = "world"
	G.clock = 10 * 60
	W.was_night = false
	# character creator
	G.xset("look", {"gender": "girl", "style": "long", "skin": 1, "hair": 3, "shirt": 5, "pants": 1})
	var cr := func():
		await Look.creator("MAKE YOUR KID, MITTENS!")
	cr.call()
	await wait(0.8)
	await shot.call("02_creator")
	G.ui.mnu["sel"] = G.ui.mnu["opts"].size() - 1
	G.inject["ok"] = true
	await wait(0.5)
	var places := [["03_city", "out", Vector2i(42, 33)], ["04_bank_block", "out", Vector2i(24, 41)], ["05_petshop_block", "out", Vector2i(70, 40)],
		["06_woods", "out", Vector2i(110, 99)], ["07_marina", "out", Vector2i(34, 128)], ["08_village", "out", Vector2i(42, 208)],
		["09_fields", "out", Vector2i(121, 199)], ["10_desert", "out", Vector2i(70, 255)], ["11_peaks", "out", Vector2i(203, 187)],
		["12_bridge", "out", Vector2i(152, 187)], ["13_lakeshore_houseboat", "out", Vector2i(96, 136)]]
	for pl in places:
		W.set_area(pl[1], pl[2], "down")
		W.place_car(Vector2i(pl[2].x + 2, pl[2].y))
		await wait(0.6)
		await shot.call(pl[0])
	# sailing
	W.set_area("out", Vector2i(60, 145), "right")
	Lake.boating = true
	await wait(0.6)
	await shot.call("14_sailing")
	Lake.boating = false
	# peaks at night
	G.clock = 22 * 60
	W.was_night = true
	W.set_area("out", Vector2i(225, 142), "down")
	await wait(0.6)
	await shot.call("15_peaks_night_ice")
	G.clock = 10 * 60
	W.was_night = false
	# decorated cottage with pets
	for k in ["sofa", "plant", "gumball", "tv", "aquarium", "statue", "mirror", "rug", "desk", "fountain"]:
		D.inv()[k] = 1
	W.enter_building("cottage")
	var iw: int = W.interior["w"]
	var ih: int = W.interior["h"]
	for k in ["sofa", "plant", "gumball", "aquarium", "statue", "mirror", "rug", "desk", "fountain"]:
		var placed := false
		for y in range(2, ih - 1):
			for x in range(1, iw - 1):
				if not placed and D.can_place("cottage", Vector2i(x, y), k) == "":
					D.placed_in("cottage").append([k, x, y])
					placed = true
		D._rebuild()
	G.xset("house_pets", [{"kind": "puppy", "name": "Biscuit", "home": "cottage"}, {"kind": "dragon", "name": "Ember", "home": "cottage"}, {"kind": "parrot", "name": "Polly", "home": "cottage"}])
	D._pets_area = ""
	await wait(1.5)
	await shot.call("16_home_decor_pets")
	# decorate cursor
	W.busy = true
	var dec := func():
		await D._place_flow("cottage")
	D.inv()["tv"] = 1
	dec.call()
	await wait(0.3)
	G.inject["ok"] = true
	await wait(0.4)
	await shot.call("17_decorate_cursor")
	G.inject["cancel"] = true
	await wait(0.3)
	W.busy = false
	# interiors
	for it in [["18_range", "range"], ["19_lodge", "lodge"], ["20_marina_in", "marina"], ["21_hometown", "hometown"]]:
		if it[1] == "hometown":
			W.set_area("hometown", Vector2i(11, 9), "up")
		else:
			W.enter_building(it[1])
		await wait(0.6)
		await shot.call(it[0])
	# maps
	W.set_area("out", Vector2i(60, 140), "down")
	await wait(0.4)
	for z in [0, 2]:
		G.ui.mini_zoom = z
		await wait(0.3)
		await shot.call("22_minimap_zoom%d" % z)
	G.ui.mini_zoom = 1
	var mp := func():
		await G.ui.show_map()
	mp.call()
	await wait(0.5)
	await shot.call("23_bigmap_default")
	G.ui.map_zoom = G.ui._map_fit_zoom()
	G.ui._map_input(0.0)
	await wait(0.3)
	await shot.call("24_bigmap_whole_world")
	G.ui.map_zoom = 7.0
	G.ui.map_center = Vector2(45, 200)
	G.ui._map_input(0.0)
	await wait(0.3)
	await shot.call("25_bigmap_zoomed_village")
	G.inject["map"] = true
	await wait(0.4)
	# menus
	var pm := func():
		await S.pause_menu()
	pm.call()
	await wait(0.5)
	await shot.call("26_pause_menu")
	G.inject["cancel"] = true
	await wait(0.4)
	var jr := func():
		await Jr.journal()
	jr.call()
	await wait(0.4)
	G.inject["down"] = true
	await wait(0.2)
	G.inject["ok"] = true
	await wait(0.5)
	await shot.call("27_journal_checklist")
	G.inject["cancel"] = true
	await wait(0.3)
	G.inject["cancel"] = true
	await wait(0.3)
	var st := func():
		await Opt.settings_menu()
	st.call()
	await wait(0.5)
	await shot.call("28_settings")
	Opt.admin = true
	G.ui.mnu = {}
	G.ui._menu_done.emit(6)
	await wait(0.6)
	await shot.call("29_admin_panel")
	G.inject["cancel"] = true
	await wait(0.3)
	G.inject["cancel"] = true
	await wait(0.3)
	# mini-games
	var rg := func():
		await G.main.play_mini_p("range", {"gun": 2})
	rg.call()
	await wait(3.0)
	await shot.call("30_candy_range")
	G.main.mini.time_left = 0.0
	await wait(0.6)
	G.main.mini._done.emit(0)
	await wait(0.6)
	var rc := func():
		await G.main.play_mini_p("rage", {})
	rc.call()
	await wait(0.8)
	for i in 4:
		G.inject["ok"] = true
		await wait(0.15)
		G.inject["right"] = true
		await wait(0.1)
	await shot.call("31_candy_crazy")
	G.main.mini.time_left = 0.0
	await wait(0.6)
	G.main.mini._done.emit(0)
	await wait(0.6)
	# battles
	G.weapon = "bubble_blaster"
	for b in [["32_battle_thief", "thief"], ["33_battle_sourking", "sourking"], ["34_battle_scorch", "scorch"]]:
		var bf := func():
			await G.main.fight(b[1], false)
		bf.call()
		await wait(1.6)
		await shot.call(b[0])
		G.ui.dlg = {}
		G.ui._dlg_done.emit(0)
		await wait(0.4)
		G.battle._choice.emit(1)
		await wait(0.6)
		await shot.call(b[0] + "_chat")
		G.battle.visible = false
		G.battle.state = ""
		G.mode = "world"
		G.ui.dlg = {}
		G.ui.mnu = {}
		G.ui.box_override = Rect2()
		await wait(0.3)
	# kart race
	var race := func():
		await G.main.play_gp(4, 2, [0, 1, 2, 3, 4, 5, 6], false)
	G.main.kart.autopilot = true
	race.call()
	await wait(7.0)
	await shot.call("35_grand_prix_peaks")
	print("SHOTS3 DONE in ", dirp)
	get_tree().quit()


# ================================================================== touch controls (phones)
func _touch_ev(idx: int, vp_pos: Vector2, pressed: bool) -> void:
	# Real touches reach Touch._input in the game's (scaled) coordinates; do the same.
	var ev := InputEventScreenTouch.new()
	ev.index = idx
	ev.pressed = pressed
	ev.position = get_tree().root.global_canvas_transform.affine_inverse() * vp_pos
	Touch._input(ev)


func _drag_ev(idx: int, vp_pos: Vector2) -> void:
	var ev := InputEventScreenDrag.new()
	ev.index = idx
	ev.position = get_tree().root.global_canvas_transform.affine_inverse() * vp_pos
	Touch._input(ev)


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _tap(vp_pos: Vector2) -> void:
	_touch_ev(0, vp_pos, true)
	_touch_ev(0, vp_pos, false)   # same frame on purpose: the tap must still count
	for i in 4:
		await get_tree().process_frame


func _btn(action: String) -> Vector2:
	for b in Touch.round_btns:
		if b[0] == action:
			return b[1]
	for p in Touch.pills:
		if p[0] == action:
			return (p[1] as Rect2).get_center()
	return Vector2.ZERO


func _gs(gp: Vector2) -> Vector2:
	return get_tree().root.global_canvas_transform * gp   # game px -> screen px


func _mini_start(m: String) -> Node:
	var M = G.main.mini
	G.main.play_mini(m)
	await _frames(3)
	return M


func _mini_stop(M) -> void:
	M._done.emit(0)
	await _frames(3)


func _touch_v14() -> void:
	var root := get_tree().root
	root.size = Vector2i(852, 393)
	Opt._reset_touch()
	G.mode = "world"
	Touch.refresh()
	await _frames(2)
	_check(not Opt.touch_minis, "Touch mini games is OFF by default")
	# OFF: tapping an answer does nothing
	var M = await _mini_start("math")
	await _tap(_gs(Vector2(320, 190 + M.q_ans * 50 + 20)))
	_check(M.score == 0 and M.q_num == 1, "OFF: tapping a quiz answer does nothing")
	await _mini_stop(M)
	Opt.touch_minis = true
	# quiz
	M = await _mini_start("math")
	await _tap(_gs(Vector2(320, 190 + M.q_ans * 50 + 20)))
	_check(M.score == 1 and M.q_num == 2, "quiz: tap the right answer")
	await _mini_stop(M)
	# brushing
	M = await _mini_start("brush")
	M.bug_tooth = 2
	M.bug_t = 9.0
	await _tap(_gs(Vector2(470, 190)))
	_check(M.brushed == 1, "brushing: tap the bug's tooth")
	await _mini_stop(M)
	# shelving
	M = await _mini_start("sort")
	M.book_ans = 2
	M.book_t = 9.0
	await _tap(_gs(Vector2(500, 250)))
	_check(M.score == 1, "books: tap the shelf")
	await _mini_stop(M)
	# lifeguard
	M = await _mini_start("lifeguard")
	M.swimmers = [{"p": Vector2(200, 200), "life": 9.0, "ball": false, "c": 0}]
	M.swim_acc = 99.0
	await _tap(_gs(Vector2(200, 200)))
	_check(M.saved == 1, "lifeguard: tap a swimmer to save them")
	await _mini_stop(M)
	# range
	M = await _mini_start("range")
	await _tap(_gs(Vector2(300, 200)))
	_check(M.cross.distance_to(Vector2(300, 200)) < 2.0 and M.bubbles.size() >= 1, "range: tap to aim + shoot")
	await _mini_stop(M)
	# candy crazy
	M = await _mini_start("rage")
	await _tap(_gs(M.slots[5]["p"]))
	_check(M.smashed >= 1 and M.slot_sel == 5, "candy crazy: tap to smash")
	await _mini_stop(M)
	# catch (drag)
	M = await _mini_start("catch")
	var b0: float = M.basket_x
	_touch_ev(0, _gs(Vector2(320, 200)), true)
	for j in 5:
		_drag_ev(0, _gs(Vector2(320 + (j + 1) * 16, 200)))
		await _frames(1)
	_touch_ev(0, _gs(Vector2(400, 200)), false)
	_check(M.basket_x > b0 + 60.0, "catch: drag moves the basket")
	await _mini_stop(M)
	# gym (drag)
	M = await _mini_start("gym")
	M.balls.clear()
	var s0: Vector2 = M.soul
	_touch_ev(0, _gs(Vector2(320, 300)), true)
	for j in 4:
		_drag_ev(0, _gs(Vector2(320, 300 - (j + 1) * 10)))
		await _frames(1)
	_touch_ev(0, _gs(Vector2(320, 260)), false)
	_check(M.soul.y < s0.y - 30.0, "gym: drag to dodge")
	await _mini_stop(M)
	# chef: tap ingredients in order
	M = await _mini_start("chef")
	var first: int = M.order[0]
	await _tap(_gs(Vector2(30 + first * 75 + 35, 320)))
	_check(M.plate.size() == 1, "chef: tap an ingredient")
	await _mini_stop(M)
	# the D-pad still works in mini games
	M = await _mini_start("math")
	var sel0: int = M.q_sel
	await _tap(Touch.pad_c + Vector2(0, Touch.pad_r * 0.7))
	_check(M.q_sel != sel0, "the D-pad still works in mini games")
	await _mini_stop(M)
	# Fizzy Pop job
	var J = G.main.job
	G.main.play_job()
	await _frames(3)
	var want: int = J.order[0]
	await _tap(_gs(Vector2(400 + (want % 2) * 110 + 50, 240 + int(want / 2) * 44 + 18)))
	_check(J.cup.size() == 1, "Fizzy Pop: tap a flavor")
	J.active = false
	J._done.emit(0)
	await _frames(3)
	# saved
	Opt.save_settings()
	Opt.touch_minis = false
	Opt.load_settings()
	_check(Opt.touch_minis, "Touch mini games setting is saved")
	Opt._reset_touch()
	Opt.save_settings()
	G.mode = "world"


func _touch_v13(res: Dictionary, run_menu: Callable) -> void:
	var W = G.world
	var root := get_tree().root
	root.size = Vector2i(852, 393)
	Opt._reset_touch()
	G.mode = "world"
	W.set_area("out", Vector2i(42, 32))
	await _frames(3)
	# tap a menu row to pick it (D-pad mode)
	res["i"] = -99
	run_menu.call()
	await _frames(2)
	await _tap(_gs(Vector2(320, 62 + 24 + 8)))
	await _frames(6)
	print("tapped row -> ", res["i"])
	_check(res["i"] == 1, "tapping a menu row picks it")
	# drag to scroll, then tap outside the rows does nothing
	res["i"] = -99
	run_menu.call()
	await _frames(2)
	var c: Vector2 = _gs(Vector2(320, 200))
	_touch_ev(0, c, true)
	for j in 6:
		_drag_ev(0, c + Vector2(0, (j + 1) * 9.0 * Touch.game_rect.size.y / 360.0))
		await _frames(2)
	_touch_ev(0, c + Vector2(0, 54.0 * Touch.game_rect.size.y / 360.0), false)
	await _frames(4)
	_check(G.ui.mnu.get("sel", -1) == 2 and res["i"] == -99, "dragging down scrolls the menu (and doesn't pick)")
	# two-finger tap = B
	_touch_ev(1, c, true)
	_touch_ev(2, c + Vector2(60, 0), true)
	_touch_ev(1, c, false)
	_touch_ev(2, c + Vector2(60, 0), false)
	await _frames(6)
	_check(res["i"] == -1, "two-finger tap = B closes the menu")
	# three-finger tap = MENU
	G.inject.clear()
	for f in 3:
		_touch_ev(3 + f, c + Vector2(f * 40, 0), true)
	for f in 3:
		_touch_ev(3 + f, c + Vector2(f * 40, 0), false)
	_check(G.inject.get("menu", false), "three-finger tap = MENU")
	G.inject.clear()
	await _frames(3)
	G.clear_input()
	# tap to skip / finish talking
	var said := {"done": false}
	var talk := func():
		await G.ui.say("Tester", "Hi there! This is a test line.")
		said["done"] = true
	talk.call()
	await _frames(2)
	for j in 3:
		await _tap(c)
		await _frames(3)
	_check(said["done"], "tapping the game skips and closes talking")
	# tap the minimap = big map
	Opt.minimap = 1
	await _frames(2)
	var mr: Rect2 = G.ui.minimap_rect()
	_check(mr.size.x > 0, "minimap is showing")
	G.inject.clear()
	_touch_ev(6, _gs(mr.get_center()), true)
	_touch_ev(6, _gs(mr.get_center()), false)
	_check(G.inject.get("map", false), "tapping the minimap opens the map")
	G.inject.clear()
	# big map: drag pans, pinch zooms
	G.ui._map_open()
	G.ui.map_mode = true
	var mc0: Vector2 = G.ui.map_center
	_touch_ev(7, c, true)
	_drag_ev(7, c + Vector2(80, 0))
	_drag_ev(7, c + Vector2(120, 30))
	_touch_ev(7, c + Vector2(120, 30), false)
	print("map ", mc0, " -> ", G.ui.map_center)
	_check(G.ui.map_center.x < mc0.x, "dragging the big map looks around")
	G.inject.clear()
	_touch_ev(8, c - Vector2(20, 0), true)
	_touch_ev(9, c + Vector2(20, 0), true)
	_drag_ev(8, c - Vector2(30, 0))
	_drag_ev(9, c + Vector2(30, 0))
	_drag_ev(8, c - Vector2(70, 0))
	_drag_ev(9, c + Vector2(70, 0))
	_check(G.inject.get("zoom_in", false), "pinching out zooms the map in")
	_touch_ev(8, c - Vector2(70, 0), false)
	_touch_ev(9, c + Vector2(70, 0), false)
	G.inject.clear()
	G.ui.map_mode = false
	await _frames(3)
	G.clear_input()
	# battle: tap a big button
	var B = G.battle
	B.state = "main"
	B.sel = 0
	_check(B.tap_at(Vector2(30 + 2 * 148 + 60, 310)) and B.sel == 2, "tapping a battle button picks it")
	B.state = ""
	G.inject.clear()
	# floating D-pad: appears where your thumb lands, walks, goes home after
	Opt.touch_style = 2
	Touch.refresh()
	var home: Vector2 = Touch.pad_c
	var spot := home + Vector2(30, -110)
	var p0: Vector2 = W.pos
	_touch_ev(10, spot, true)
	_check(Touch.pad_c.distance_to(spot) < 1.0, "floating D-pad jumps to your thumb")
	_drag_ev(10, spot + Vector2(40, 0))
	await _frames(30)
	_touch_ev(10, spot + Vector2(40, 0), false)
	await _frames(3)
	print("float walked ", p0, " -> ", W.pos)
	_check(W.pos.x > p0.x and Touch.pad_c == home and not Input.is_action_pressed("right"), "floating D-pad walks, then goes home")
	# RUN button
	Opt.touch_style = 0
	Opt.touch_quick = true
	Opt.auto_run = false
	Touch.refresh()
	_check(_btn("_run") != Vector2.ZERO and not Touch.game_rect.has_point(_btn("_run")), "RUN button is beside the game")
	await _tap(_btn("_run"))
	_check(Opt.auto_run, "RUN button turns running on")
	await _tap(_btn("_run"))
	_check(not Opt.auto_run, "RUN button turns running off")
	# height + notch space
	Touch.refresh()
	var ok_y: float = _btn("ok").y
	var pad0: Vector2 = Touch.pad_c
	Opt.touch_height = 2
	Opt.touch_edge = 2
	Touch.refresh()
	_check(Touch.pad_c.y < pad0.y and _btn("ok").y < ok_y and Touch.pad_c.x > pad0.x, "Height: Higher + Notch space move the buttons")
	for sz in [Vector2i(1280, 720), Vector2i(1024, 768), Vector2i(852, 393)]:
		root.size = sz
		Touch._layout()
		var vs := root.get_visible_rect().size
		var inside := Rect2(Vector2.ZERO, vs).has_point(Touch.pad_c)
		for b in Touch.round_btns:
			inside = inside and Rect2(Vector2.ZERO, vs).has_point(b[1])
		_check(inside, "moved buttons stay on screen at %s" % str(sz))
	# fade when idle
	Opt.touch_fade = true
	Touch._last_touch = Time.get_ticks_msec() - 9000
	await _frames(40)
	_check(Touch._fade < 0.9, "buttons fade when idle")
	await _tap(Touch.pad_c + Vector2(0, -Touch.pad_r - 200))
	await _frames(10)
	_check(Touch._fade > 0.5, "buttons come back on touch")
	# the new settings are saved
	Opt.touch_sens = 2
	Opt.touch_vibrate = false
	Opt.mobile_gfx = 0
	Opt.save_settings()
	Opt._reset_touch()
	Opt.load_settings()
	_check(Opt.touch_height == 2 and Opt.touch_edge == 2 and Opt.touch_quick and Opt.touch_fade and Opt.touch_sens == 2 and not Opt.touch_vibrate and Opt.mobile_gfx == 0, "new mobile settings are saved")
	_check(Touch.slide_step() < Touch.SLIDE_STEP, "Slide speed: Fast = shorter slides")
	# the sub-menus open and close
	var mm := func(): await Opt.mobile_menu()
	mm.call()
	await _frames(3)
	G.inject["down"] = true
	await _frames(3)
	G.inject["ok"] = true
	await _frames(4)
	_check(str(G.ui.mnu.get("title", "")) == "BUTTONS", "Buttons... opens its own list")
	G.inject["cancel"] = true
	await _frames(4)
	G.inject["cancel"] = true
	await _frames(4)
	_check(G.ui.mnu.is_empty(), "mobile settings close")
	Opt._reset_touch()
	Opt.save_settings()
	G.clear_input()


func touch_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.clock = 10 * 60
	W.set_area("out", Vector2i(42, 32))
	auto = false
	# --- hint text: keyboard keys become touch buttons
	Touch._set_active(true)
	var cases := {
		"Z = change": "A = change",
		"Press Z": "Tap A",
		"Hold X to run, kid.": "Hold B to run, kid.",
		"Park your kart first! (Press F to hop out)": "Park your kart first! (Tap CAR to hop out)",
		"Arrows pick, Z SMASHES!": "D-pad pick, A SMASHES!",
		"Z use item   X Sugar Boost (3)": "A use item   B Sugar Boost (3)",
		"Sailing! Z = boat menu (fish, sleep, sell). F next to land = hop off.": "Sailing! A = boat menu (fish, sleep, sell). CAR next to land = hop off.",
		"Arrows: move   +/- or Z: zoom   M/X: close": "D-pad: move   +/-: zoom   B: close",
		"It's 9 PM. Zelda's X-ray STOP THE PRESSES!": "It's 9 PM. Zelda's X-ray STOP THE PRESSES!",
	}
	for k in cases:
		var got: String = Touch.keys(k)
		if got != cases[k]:
			print("  keys(", k, ") = ", got)
		_check(got == cases[k], "hint: " + k)
	_check(Art.text_width("Z = change", 1) == Art.text_width("A = change", 1), "text width uses touch hints")
	# --- layouts: a wide phone gets side panels, a 16:9 screen gets the overlay
	var root := get_tree().root
	for sz in [Vector2i(852, 393), Vector2i(1280, 720), Vector2i(1024, 768)]:
		root.size = sz
		Touch._layout()
		var vs := root.get_visible_rect().size
		var inside := true
		for b in Touch.round_btns:
			inside = inside and Rect2(Vector2.ZERO, vs).has_point(b[1])
		for p in Touch.pills:
			inside = inside and Rect2(Vector2.ZERO, vs).encloses(p[1])
		print("screen ", sz, " -> view ", vs, " wide=", Touch.wide, " game=", Touch.game_rect)
		_check(inside, "controls on screen at %s" % str(sz))
		if sz.x == 1024:
			_check(Touch.tall and not Touch.game_rect.has_point(Touch.pad_c) and not Touch.game_rect.has_point(_btn("ok")), "iPad: controls in a strip under the game")
		if sz.x == 852:
			_check(Touch.wide, "iPhone landscape uses side panels")
			var g: Rect2 = Touch.game_rect
			var clear := not g.has_point(Touch.pad_c) and not g.has_point(_btn("ok")) and not g.has_point(_btn("menu"))
			_check(clear, "side panel controls don't cover the game")
	root.size = Vector2i(852, 393)
	Touch._layout()
	# --- tapping drives a real menu (quick taps, press+release in one frame)
	var res := {"i": -99}
	var run_menu := func():
		res["i"] = await G.ui.menu("Touch test", ["one", "two", "three"], [], [], true)
	run_menu.call()
	await get_tree().process_frame
	await _tap(Touch.pad_c + Vector2(0, Touch.pad_r * 0.7))   # down
	await _tap(Touch.pad_c + Vector2(0, Touch.pad_r * 0.7))   # down
	await _tap(_btn("ok"))
	for i in 10:
		await get_tree().process_frame
	print("menu picked ", res["i"])
	_check(res["i"] == 2, "D-pad + A picks the third menu item")
	# --- holding the D-pad walks; letting go stops
	var p0: Vector2 = W.pos
	_touch_ev(1, Touch.pad_c + Vector2(Touch.pad_r * 0.8, 0), true)
	for i in 30:
		await get_tree().process_frame
	_check(Input.is_action_pressed("right"), "holding the pad holds right")
	_touch_ev(1, Touch.pad_c, false)
	for i in 4:
		await get_tree().process_frame
	print("walked ", p0, " -> ", W.pos)
	_check(W.pos.x > p0.x, "holding right on the pad walks right")
	_check(not Input.is_action_pressed("right"), "letting go stops walking")
	# --- battles: dodging candy with a diagonal on the pad (moves up AND left)
	var B = G.battle
	B.arena = Rect2(200, 150, 240, 120)   # same size as a real fight's box
	B.soul = B.arena.get_center()
	B.dodge_len = 0.0
	B.pattern = ""
	B.pattern2 = ""
	B.proj.clear()
	var s0: Vector2 = B.soul
	_touch_ev(2, Touch.pad_c + Vector2(-1, -1).normalized() * Touch.pad_r * 0.8, true)
	await get_tree().process_frame
	B._update_dodge(0.2)
	_touch_ev(2, Touch.pad_c, false)
	print("soul ", s0, " -> ", B.soul)
	_check(B.soul.x < s0.x and B.soul.y < s0.y, "diagonal on the pad dodges up-left in battle")
	# --- v1.2 Slide & tap: slide anywhere to move/scroll, tap = A
	Opt.touch_style = 1
	Touch.refresh()
	_check(Touch._button_at(_btn("ok")).is_empty() and Touch._button_at(_btn("cancel")) == ["cancel"], "slide mode: A button gone, B still there")
	res["i"] = -99
	run_menu.call()
	await _frames(2)
	var c := Touch.game_rect.get_center()
	_touch_ev(3, c, true)
	_drag_ev(3, c + Vector2(0, 30))       # slide down: one step
	await _frames(3)
	_drag_ev(3, c + Vector2(0, 75))       # keep sliding: another step
	await _frames(3)
	_touch_ev(3, c + Vector2(0, 75), false)
	await _frames(4)
	await _tap(c)                          # tap anywhere = A
	await _frames(10)
	print("slide menu picked ", res["i"])
	_check(res["i"] == 2, "slide down twice + tap picks the third item")
	G.mode = "world"
	p0 = W.pos
	_touch_ev(4, c, true)
	_drag_ev(4, c + Vector2(-60, 0))
	await _frames(30)
	_check(Input.is_action_pressed("left"), "sliding left holds left")
	_touch_ev(4, c + Vector2(-60, 0), false)
	await _frames(4)
	print("slid ", p0, " -> ", W.pos)
	_check(W.pos.x < p0.x and not Input.is_action_pressed("left"), "slide walks left, letting go stops")
	_touch_ev(5, c, true)
	_drag_ev(5, c + Vector2(5, 3))         # a tiny wiggle is still a tap
	_touch_ev(5, c + Vector2(5, 3), false)
	_check(Input.is_action_pressed("ok") and not Input.is_action_pressed("right"), "a wiggly tap still presses A")
	await _frames(4)
	_check(not Input.is_action_pressed("ok"), "A lets go after a tap")
	# --- v1.2 mobile settings: left-handed, size, see-through, bigger game, saved
	Opt.touch_style = 0
	Opt.touch_lefty = true
	Touch.refresh()
	var vs2 := root.get_visible_rect().size
	_check(Touch.pad_c.x > vs2.x / 2 and _btn("ok").x < vs2.x / 2 and _btn("menu").x < vs2.x / 2, "left-handed swaps sides")
	_check(not Touch.game_rect.has_point(Touch.pad_c) and not Touch.game_rect.has_point(_btn("ok")), "left-handed controls still beside the game")
	Opt.touch_lefty = false
	for sz in [0, 3]:
		Opt.touch_size = sz
		Touch.refresh()
		var on_screen := Rect2(Vector2.ZERO, vs2).grow(0.5).has_point(Touch.pad_c + Vector2(Touch.pad_r, Touch.pad_r)) and Rect2(Vector2.ZERO, vs2).grow(0.5).has_point(Touch.pad_c - Vector2(Touch.pad_r, Touch.pad_r))
		for b in Touch.round_btns:
			on_screen = on_screen and Rect2(Vector2.ZERO, vs2).grow(0.5).encloses(Rect2(b[1] - Vector2(b[2], b[2]), Vector2(b[2], b[2]) * 2))
		for pl in Touch.pills:
			on_screen = on_screen and Rect2(Vector2.ZERO, vs2).grow(0.5).encloses(pl[1])
		print("size ", Opt.TOUCH_SIZES[sz][0], ": pad r ", Touch.pad_r, " A r ", Touch.round_btns[0][2])
		_check(on_screen, "button size %s stays on screen" % Opt.TOUCH_SIZES[sz][0])
	_check(Touch.pad_r > 60.0, "Huge makes the D-pad bigger")
	Opt.touch_size = 1
	Opt.touch_bigger = true
	Touch.refresh()
	print("bigger game: ", Touch.game_rect)
	_check(not Touch.wide and Touch.game_rect.size.y >= vs2.y - 1.0, "Bigger game fills the screen height")
	Opt.touch_bigger = false
	Opt.touch_opacity = 40
	Opt.touch_style = 1
	Opt.save_settings()
	Opt.touch_opacity = 100
	Opt.touch_style = 0
	Opt.load_settings()
	_check(Opt.touch_opacity == 40 and Opt.touch_style == 1, "mobile settings are saved")
	# the Mobile controls menu: A on "Control style" switches it back
	Touch.refresh()
	var mm := func(): await Opt.mobile_menu()
	mm.call()
	await _frames(3)
	G.inject["ok"] = true
	await _frames(6)
	G.inject["cancel"] = true
	await _frames(6)
	_check(Opt.touch_style == 2, "Mobile settings menu changes the control style")
	_check(Opt.show_mobile(), "Mobile controls shows up while touch is on")
	Opt._reset_touch()
	Opt.save_settings()
	# ================= v1.3 phone extras
	await _touch_v13(res, run_menu)
	await _touch_v14()
	# --- a keyboard key switches back to the normal layout
	var k := InputEventKey.new()
	k.keycode = KEY_Z
	k.pressed = true
	Touch._input(k)
	_check(not Touch.active and root.global_canvas_transform == Transform2D.IDENTITY, "keyboard puts the normal screen back")
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("TOUCH RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


# ================================================================== v1.2: the biggest update
## Can you walk from `from` to every tile in `goals` (outdoors)? Returns the ones you can't reach.
func _out_unreachable(from: Vector2i, goals: Array) -> Array:
	var W = G.world
	var seen := {from: true}
	var q := [from]
	var head := 0
	while head < q.size():
		var p: Vector2i = q[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= W.W or n.y >= W.H:
				continue
			var tt: int = W.T(n.x, n.y)
			if tt in W.SOLID and tt != W.GATE and tt != W.DOOR:
				continue
			if tt == W.WATER or tt == W.CANYON:
				continue
			seen[n] = true
			if tt != W.DOOR:
				q.append(n)
	var out := []
	for g in goals:
		if not seen.has(g):
			out.append(g)
	return out


## Inside an area: which of `goals` can't be reached from `from` (a goal counts if you can stand next to it).
func _in_unreachable(tiles: PackedByteArray, w: int, h: int, from: Vector2i, goals: Array) -> Array:
	var W = G.world
	var seen := {from: true}
	var q := [from]
	var head := 0
	while head < q.size():
		var p: Vector2i = q[head]
		head += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + d
			if seen.has(n) or n.x < 0 or n.y < 0 or n.x >= w or n.y >= h:
				continue
			var tt := int(tiles[n.y * w + n.x])
			if tt in W.SOLID or tt == W.WATER:
				continue
			seen[n] = true
			q.append(n)
	var out := []
	for g in goals:
		var ok: bool = seen.has(g)
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			if seen.has(g + d):
				ok = true
			# shopkeepers: you talk to them across the counter
			var mid: Vector2i = g + d
			if mid.x >= 0 and mid.y >= 0 and mid.x < w and mid.y < h and int(tiles[mid.y * w + mid.x]) == W.COUNTER and seen.has(g + d * 2):
				ok = true
		if not ok:
			out.append(g)
	return out


func v12_test() -> void:
	var W = G.world
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.clock = 10 * 60
	G.lv = 40
	G.hp = G.max_hp()
	W.set_area("out", Vector2i(42, 32))
	W.busy = true   # the world ignores the tester's button mashing; each step drives the game itself
	# ---- the map got bigger, and every door can be reached on foot
	_check(W.W == 360 and W.H == 340, "the map is bigger (360 x 340)")
	var doors := []
	var names := {}
	for b in W.BUILDINGS + Zn.BUILDINGS:
		var d: Vector2i = W.building_door(b["id"]) + Vector2i(0, 1)
		doors.append(d)
		names[d] = b["id"]
	var bad := _out_unreachable(Vector2i(42, 32), doors)
	var bad_names := []
	for d in bad:
		bad_names.append(names[d])
	print("unreachable doors: ", bad_names)
	_check(bad.is_empty(), "every building door can be walked to from City Hall")
	_check(_out_unreachable(Vector2i(42, 32), [Zn.DIVE_SPOT + Vector2i(-1, 0), Vector2i(Zn.LAUNCH_PAD.position.x, Zn.LAUNCH_PAD.position.y)] + Zn.jungle_spots_all()).is_empty(), "dive spot, launch pad and jungle gems are reachable")
	# ---- every room and zone: the way in leads to the way out, to every NPC, and to the important stuff
	var problems := []
	for id in W.interiors:
		W.set_area(id, Vector2i(1, 1))
		var it: Dictionary = W.interior
		var dd: Dictionary = W.interiors[id]
		var entry: Vector2i = dd.get("entry", Vector2i(int(it["w"] / 2), it["h"] - 2))
		var goals := []
		for y in it["h"]:
			for x in it["w"]:
				var tt := int(it["tiles"][y * it["w"] + x])
				if tt in [W.EXIT, W.BED, W.PAD, W.HATCH, W.LEVER, W.CHEST, W.CRYSTAL_ORE]:
					goals.append(Vector2i(x, y))
		for n in dd.get("npc", []):
			if S.npc_visible(n[0]) and not (id == "temple" and n[0] == "golem") and not (id == "wreck" and n[0] == "kraken"):
				goals.append(Vector2i(n[1], n[2]))
		if id == "temple" or id == "wreck":
			goals = goals.filter(func(g): return g.y >= 9 or id == "wreck")
		var miss := _in_unreachable(it["tiles"], it["w"], it["h"], entry, goals)
		if not miss.is_empty():
			problems.append("%s: %s" % [id, str(miss)])
	print("room problems: ", problems)
	_check(problems.is_empty(), "every room/zone: entrance reaches the exit, beds, pads, chests, levers and NPCs")
	# ---- houses are MUCH bigger and the good ones have a butler
	var small_ok := true
	for h in L.HOMES:
		var d2: Dictionary = W.interiors[h]
		if int(d2["w"]) * int(d2["h"]) < 280:
			small_ok = false
		var has_b := false
		for n in d2["npc"]:
			if n[0] == "butler":
				has_b = true
		if has_b != Hm.has_butler(h):
			small_ok = false
			print("butler mismatch in ", h)
	_check(small_ok, "all houses are big, butlers in every good house")
	_check(int(W.interiors["estate"]["w"]) >= 50, "Starlight Estate is HUGE")
	# ---- art: every tile, person, enemy, ship and car has a picture
	var missing := []
	for tt in W.TILE_TEX:
		if not Art.tiles.has(W.TILE_TEX[tt]):
			missing.append(W.TILE_TEX[tt])
	var looks := []
	for n in Zn.OUT_NPCS:
		looks.append(n[3])
	for id in W.interiors:
		for n in W.interiors[id].get("npc", []):
			looks.append(n[3])
	for e in ["seajelly", "eel", "kraken", "golem", "pirate", "rockbit", "cavity"]:
		looks.append(Data.ENEMIES[e]["sprite"])
	for lk in looks:
		if not Art.tex.has(lk) and not Art.tex.has(lk + "_down_0"):
			missing.append(lk)
	for m in G.CAR_ORDER:
		if not Art.tex.has(G.car_tex_key(m)):
			missing.append(G.car_tex_key(m))
	for s in Story3.SHIP_ORDER:
		if not Art.tex.has("ship_" + s):
			missing.append("ship_" + s)
	print("missing art: ", missing)
	_check(missing.is_empty(), "every new tile/person/enemy/ship/car has art")
	# ---- diving from the pier (with an air timer)
	W.set_area("out", Zn.DIVE_SPOT + Vector2i(-1, 0))
	W.dir = "right"
	G.add_item("scuba")
	pattern = ["ok"]
	await step("dive from the pier", Zn.dive_from_pier, 20)
	_check(G.area == "reef" and Zn.oxygen > 100.0, "diving puts you in the Sugar Deep with air")
	Zn.oxygen = 0.3
	Zn.critters.clear()
	W.busy = false
	pattern = ["ok"]
	for i in 240:
		await get_tree().process_frame
		if G.area == "out":
			break
	while W.busy:
		await get_tree().process_frame
	_check(G.area == "out", "running out of air takes you back up")
	W.busy = true
	pattern = ["ok"]
	# ---- the submarine dives anywhere and stays down
	G.xset("boats", ["sub"])
	G.xset("boat", "sub")
	W.set_area("out", Vector2i(70, 151))
	Lake.boating = true
	await step("sub dive", Zn.dive_sub, 20)
	_check(G.area == "reef" and Zn.in_sub, "your sub can dive into the Sugar Deep")
	Zn.critters.clear()
	W.busy = false
	pattern = ["zoom_in"]
	for i in 30:
		await get_tree().process_frame
	W.busy = true
	pattern = ["ok"]
	_check(G.area == "reef", "no air timer in the sub")
	await step("sub surface", Zn.surface, 20)
	_check(G.area == "out" and Lake.boating, "surfacing puts you back in your sub on the water")
	Lake.boating = false
	# ---- THE STAR KID
	G.set_flag("boss_done")
	G.day = 3
	G.flags["s3"] = 0
	Story3.on_morning()
	_check(Story3.step() == 1, "the shooting star crashes after the Candy Rumble")
	W.set_area("out", Vector2i(338, 97))
	pattern = ["ok"]
	await step("meet Nova", S.talk.bind("nova"), 60)
	_check(Story3.step() == 2, "Nova asks for help")
	# the sunken galleon: Kraken Jr. + the Star Core
	W.set_area("reef", Zn.REEF_HATCH)
	W.dir = "up"
	await step("into the wreck", Zn._enter_wreck, 20)
	print("after wreck: area=", G.area, " busy=", W.busy)
	_check(G.area == "wreck", "the hatch leads into the sunken galleon")
	G.hp = G.max_hp()
	pattern = ["ok"]
	await step("Kraken Jr.", S.talk.bind("kraken"), 240)
	_check(G.flag("kraken_done"), "beat Kraken Jr.")
	await step("star chest", Zn._open_chest.bind(Vector2i(30, 3)), 20)
	_check(G.has_item("star_core"), "got the Star Core")
	# the Jungle Temple: levers in the right order, then the golem
	W.enter_building("temple")
	await get_tree().process_frame
	G.xset("temple_seq", [])
	await step("wrong lever", Zn._pull_lever.bind(Zn.LEVERS[0]), 20)
	_check(not G.flag("temple_open"), "the wrong lever resets the puzzle")
	for li in Zn.TEMPLE_ORDER:
		await step("lever %d" % li, Zn._pull_lever.bind(Zn.LEVERS[li]), 20)
	_check(G.flag("temple_open"), "moon, sun, star opens the temple gate")
	var tt2: int = W.tile_at(16, 8)
	_check(not (tt2 in W.SOLID), "the gate is open in the room itself")
	_check(_in_unreachable(W.interior["tiles"], W.interior["w"], W.interior["h"], Vector2i(16, 18), [Vector2i(16, 3)]).is_empty(), "the inner chest can be reached")
	G.hp = G.max_hp()
	await step("Gumdrop Golem", S.talk.bind("golem"), 240)
	_check(G.flag("golem_done"), "beat the Gumdrop Golem")
	await step("temple chest", Zn._open_chest.bind(Vector2i(16, 3)), 20)
	_check(G.has_item("comet_fin"), "got the Comet Fin")
	G.add_item("nav_chip")
	W.set_area("out", Vector2i(338, 97))
	G.mode = "world"
	await step("fix the pod", S.talk.bind("nova"), 60)
	print("after pod: s3=", Story3.step(), " parts=", Story3.parts(), " items=", G.items)
	_check(Story3.step() == 4 and G.coins >= 10000, "Nova flies home (+10,000)")
	# ---- the space program
	W.set_area("out", Vector2i(Zn.LAUNCH_PAD.position.x, Zn.LAUNCH_PAD.position.y))
	await step("launch without a license", Story3.launch, 20)
	_check(G.area == "out", "no license, no launch")
	G.coins = 2000000
	W.enter_building("rockets")
	pattern = ["ok"]
	_stop_when(func(): return Story3.ship_model() != "")
	await step("buy a spaceship", Story3.t_cosmo, 40)
	print("after cosmo: ship=", Story3.ship_model(), " coins=", G.coins, " ships=", Story3.ships_owned())
	_check(Story3.ship_model() == "skipper" and G.coins == 2000000 - 250000, "bought the Star Skipper (250,000)")
	G.set_flag("license_paid")
	G.set_flag("space_license")
	W.enter_building("spacecenter")
	pattern = ["ok"]
	_stop_when(func(): return G.flag("space_pass"), ["up", "ok"])   # then pick "Bye" (the last answer)
	await step("buy a launch pass", Story3.t_vega, 40)
	_check(G.flag("space_pass") and G.coins == 2000000 - 250000 - 500000, "bought the Launch Pass (500,000)")
	W.set_area("out", Vector2i(Zn.LAUNCH_PAD.position.x, Zn.LAUNCH_PAD.position.y))
	pattern = ["ok"]
	await step("LIFTOFF", Story3.launch, 40)
	_check(G.area == "orbit", "launched into space!")
	# flying the ship
	pattern = ["ok"]
	var clear := 0
	for i in 600:   # wait until nothing has been on screen for a while (arrival messages)
		clear = 0 if G.ui.blocking() else clear + 1
		if clear >= 30:
			break
		await get_tree().process_frame
	var p0: Vector2 = W.pos
	pattern = ["zoom_in"]
	Zn.critters.clear()   # (random space rocks can sit right in front of the ship)
	for d in ["up", "down", "left", "right"]:
		Input.action_release(d)   # (earlier steps can leave a direction held: up + down = no move)
	for d in ["up", "down", "left", "right"]:
		for i in 40:
			W.busy = false
			Input.action_press(d)
			await get_tree().process_frame
		Input.action_release(d)
		if W.pos.distance_to(p0) > 20.0:
			break
	print("ship ", p0, " -> ", W.pos)
	W.busy = true
	pattern = ["ok"]
	_check(W.pos.distance_to(p0) > 20.0, "the spaceship flies")
	await step("land on the moon", Zn.land.bind("moon"), 60)
	_check(G.area == "moon" and Story3.step() == 5, "landed on the Candy Moon, Nova asks for help")
	Zn.critters.clear()
	G.hp = G.max_hp()
	pattern = ["ok"]
	await step("Captain Cavity", S.talk.bind("cavity"), 300)
	_check(Story3.step() == 7 and G.has_item("star_badge"), "beat Captain Cavity, saved the Candy Moon")
	await step("take off", Zn.take_off, 30)
	_check(G.area == "orbit", "took off from the moon")
	await step("land on Jawbreaker", Zn.land.bind("jawbreaker"), 30)
	_check(G.area == "jawbreaker", "landed on Planet Jawbreaker")
	Zn.critters.clear()
	var c0 := G.coins
	await step("mine without a pick", Zn._mine.bind(Zn.ORE_SPOTS[0]), 20)
	_check(G.coins == c0, "can't mine without a Space Pick")
	G.add_item("space_pick")
	await step("mine", Zn._mine.bind(Zn.ORE_SPOTS[0]), 20)
	_check(G.coins > c0, "mining a crystal pays")
	var c1 := G.coins
	await step("mine again", Zn._mine.bind(Zn.ORE_SPOTS[0]), 20)
	_check(G.coins == c1, "a crystal only once a day")
	await step("take off 2", Zn.take_off, 30)
	await step("land home", Zn.land.bind("home"), 30)
	_check(G.area == "out", "landed back home at the Space Center")
	# ---- big houses + the butler
	G.set_flag("own_estate")
	W.enter_building("estate")
	await get_tree().process_frame
	var bn := false
	for n in W.npcs:
		if n["id"] == "butler":
			bn = true
	_check(bn, "the Starlight Estate has a butler")
	pattern = ["ok"]
	await step("limo ride", Hm.limo.bind("Lord Marzipan III", "butler"), 30)
	_check(G.area == "out" and W.pos.distance_to(Vector2(W.building_door("hall")) * 16.0) < 64.0, "the butler's limo drives you to City Hall")
	# ---- Gina's free car
	G.flags.erase("victory_gift")
	W.enter_building("garage")
	pattern = ["ok"]
	await step("victory gift", S.victory_gift, 30)
	_check("victory" in G.cars_owned(), "Gina gives the hero the Victory Roadster")
	# ---- jungle gems
	W.set_area("out", Vector2i(42, 32))
	var spots: Array = Zn.jungle_spots()
	if spots.size() > 0:
		await step("jungle gem", S.pickup.bind(spots[0]), 20)
	_check(G.has_item("jungle_gem"), "picked up a jungle gem")
	# ---- settings
	Opt.auto_run = true
	Opt.minimap = 2
	Opt.clock24 = true
	Opt.save_settings()
	Opt.auto_run = false
	Opt.minimap = 1
	Opt.clock24 = false
	Opt.load_settings()
	_check(Opt.auto_run and Opt.minimap == 2 and Opt.clock24, "More settings are saved")
	G.clock = 15 * 60
	_check(G.clock_text() == "15:00", "24-hour clock")
	Opt.auto_run = false
	Opt.minimap = 1
	Opt.clock24 = false
	Opt.save_settings()
	# ---- stickers
	X.check_stickers()
	var st: Dictionary = G.xdict("stickers")
	_check(st.has("deep_diver") and st.has("space_hero") and st.has("victory_lap") and st.has("temple_raider"), "new stickers unlock")
	var fails := 0
	for r in results:
		if not str(r).begins_with("OK"):
			fails += 1
			print("  ", r)
	print("V12 RESULTS: ", results.size(), " steps, ", fails, " problems")
	get_tree().quit()


## When cond() becomes true, switch the tester's buttons (to back out of shop menus).
func _stop_when(cond: Callable, pat: Array = ["cancel"]) -> void:
	while not cond.call():
		await get_tree().process_frame
	pattern = pat


## Visual tour of the v1.2 places (for screenshots from the web build). Prints "TOUR <name>" at each stop.
func tour() -> void:
	var W = G.world
	auto = false
	Engine.time_scale = 1.0
	G.reset()
	G.player_name = "Tester"
	G.mode = "world"
	G.clock = 11 * 60
	G.lv = 30
	G.coins = 999999
	G.car["owned"] = true
	G.xset("ships", ["skipper"])
	G.xset("ship", "skipper")
	G.set_flag("boss_done")
	G.flags["s3"] = 2
	for h in L.HOME_ORDER:
		G.set_flag("own_" + h)
	W.busy = true
	var stop := func(name: String, sec: float = 2.5) -> void:
		print("TOUR ", name)
		if OS.has_feature("web"):
			JavaScriptBridge.eval("window.__tour = %s; window.__tour_n = (window.__tour_n || 0) + 1;" % JSON.stringify(name))
		await wait(sec)
	W.set_area("out", Vector2i(312, 24))
	await stop.call("starfall")
	W.set_area("out", Vector2i(330, 172))
	await stop.call("coast")
	W.set_area("out", Vector2i(338, 97))
	await stop.call("crash_nova")
	W.set_area("out", Vector2i(148, 298))
	await stop.call("jungle")
	G.add_item("scuba")
	Zn.in_sub = false
	await Zn.enter_zone("reef", Vector2i(20, 22), {"kind": "pier"})
	await stop.call("reef_merville")
	W.pos = Vector2(Zn.REEF_HATCH.x * 16 + 8, (Zn.REEF_HATCH.y + 2) * 16 + 8)
	await stop.call("reef_wreck")
	await Zn._enter_wreck()
	await stop.call("wreck")
	W.enter_building("temple")
	await stop.call("temple")
	await Zn.enter_zone("orbit", Vector2i(90, 30))
	await stop.call("orbit_moon")
	W.pos = Vector2(60 * 16, 62 * 16)
	await stop.call("orbit_home")
	await Zn.enter_zone("moon")
	W.pos = Vector2(32 * 16, 16 * 16)
	await stop.call("moon_base")
	W.pos = Vector2(54 * 16 + 8, 13 * 16)
	await stop.call("moon_reactor")
	await Zn.enter_zone("jawbreaker")
	await stop.call("jawbreaker")
	W.enter_building("estate")
	await stop.call("estate_door")
	W.pos = Vector2(10 * 16, 8 * 16)
	await stop.call("estate_rooms")
	W.pos = Vector2(46 * 16, 10 * 16)
	await stop.call("estate_pool")
	W.enter_building("cottage")
	await stop.call("cottage")
	W.set_area("out", Vector2i(69, 51))
	for m in ["sedan", "sports", "victory", "jeep", "truck", "limo", "racer"]:
		G.car["model"] = m
		W.place_car(Vector2i(71, 51))
		await stop.call("car_" + m, 1.2)
	G.flags["s3"] = 1
	W.set_area("out", Vector2i(338, 98))
	await stop.call("pod")
	W.set_area("out", Vector2i(300, 30))
	await stop.call("rocket_on_pad")
	W.enter_building("estate")
	W.busy = false
	S.talk.call("butler")
	await wait(1.0)
	G.inject["ok"] = true
	await stop.call("butler")
	G.ui.dlg = {}
	G.ui.mnu = {}
	W.busy = true
	Opt.more_menu.call()
	await stop.call("more_settings")
	G.ui.mnu = {}
	W.set_area("out", Vector2i(312, 24))
	G.ui.show_map.call()
	await stop.call("bigmap", 3.0)
	print("TOUR done")
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.__tour = 'done'; window.__tour_n = (window.__tour_n || 0) + 1;")
	get_tree().quit()
