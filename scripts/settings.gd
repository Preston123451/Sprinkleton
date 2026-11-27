extends Node
## v1.0: Settings (volume, fullscreen, text speed, key rebinding) + the code-locked Admin Panel.
## Autoload "Opt". Settings live in user://settings.json (not in save slots).

signal _key_captured(ev)

## SHA-256 fingerprint of the admin code (the code itself is never stored in the game).
const ADMIN_HASH := "12c8527d8f8a775042522dce6a9dda1b6962cb95e12ae59dcde1b6f369205a14"
const REBIND := ["up", "down", "left", "right", "ok", "cancel", "menu", "car", "map", "zoom_in", "zoom_out", "chat", "emote"]
const ACTION_NAMES := {"up": "Move up", "down": "Move down", "left": "Move left", "right": "Move right", "ok": "OK / Talk",
	"cancel": "Back / Run", "menu": "Menu", "car": "Kart / Boat", "map": "Map", "zoom_in": "Zoom in", "zoom_out": "Zoom out",
	"chat": "Chat (online)", "emote": "Emote (online)"}
const TEXT_SPEEDS := [["Slow", 30.0], ["Normal", 55.0], ["Fast", 110.0], ["Instant", 99999.0]]

var music_vol := 6       # 0..10
var sfx_vol := 7         # 0..10
var fullscreen := false
var text_speed := 1
var keys := {}           # action -> physical keycode (int) overrides
var capturing := false

# admin (only for this session, after typing the code)
var admin := false
var god_mode := false
var super_speed := false
var giant := false


func _path() -> String:
	return "user://%ssettings.json" % ("TEST_ONLY_" if OS.get_cmdline_user_args().has("--autotest") else "")


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	load_settings()
	apply.call_deferred()


func load_settings() -> void:
	if not FileAccess.file_exists(_path()):
		return
	var d = JSON.parse_string(FileAccess.get_file_as_string(_path()))
	if typeof(d) != TYPE_DICTIONARY:
		return
	music_vol = clampi(int(d.get("music", music_vol)), 0, 10)
	sfx_vol = clampi(int(d.get("sfx", sfx_vol)), 0, 10)
	fullscreen = bool(d.get("fullscreen", false))
	text_speed = clampi(int(d.get("text_speed", 1)), 0, TEXT_SPEEDS.size() - 1)
	keys = {}
	var k: Dictionary = d.get("keys", {})
	for a in k:
		keys[a] = int(k[a])


func save_settings() -> void:
	var d := {"music": music_vol, "sfx": sfx_vol, "fullscreen": fullscreen, "text_speed": text_speed, "keys": keys}
	var f := FileAccess.open(_path(), FileAccess.WRITE)
	if f:
		f.store_string(JSON.stringify(d))
		f.close()


func apply() -> void:
	if Sfx.music:
		Sfx.music.volume_db = linear_to_db(maxf(0.0001, Sfx.music_volume * music_vol / 6.0))
		Sfx.music.stream_paused = music_vol == 0
	for p in Sfx.players:
		p.volume_db = linear_to_db(maxf(0.0001, 0.5 * sfx_vol / 7.0))
	if not OS.get_cmdline_user_args().has("--autotest") and DisplayServer.get_name() != "headless":
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
	for a in keys:
		_bind(a, int(keys[a]))


func text_cps() -> float:
	return float(TEXT_SPEEDS[text_speed][1])


func _bind(action: String, keycode: int) -> void:
	if not InputMap.has_action(action):
		return
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			InputMap.action_erase_event(action, ev)
	var k := InputEventKey.new()
	k.physical_keycode = keycode as Key
	InputMap.action_add_event(action, k)
	# keep the second default key too (e.g. arrows + WASD) unless it's the one we just took
	for dk in G.ACTIONS[action]:
		if int(dk) != keycode:
			var k2 := InputEventKey.new()
			k2.physical_keycode = dk
			InputMap.action_add_event(action, k2)
			break


func key_name(action: String) -> String:
	var names := []
	for ev in InputMap.action_get_events(action):
		if ev is InputEventKey:
			var kc: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
			names.append(OS.get_keycode_string(kc))
	return " / ".join(PackedStringArray(names.slice(0, 2)))


func _input(event: InputEvent) -> void:
	if capturing and event is InputEventKey and event.pressed and not event.echo:
		capturing = false
		get_viewport().set_input_as_handled()
		_key_captured.emit(event)


# ================================================================== settings menu
func settings_menu() -> void:
	while true:
		var opts := ["Music volume", "Sound effects volume", "Fullscreen", "Text speed", "Controls", "Reset to defaults", "Admin Panel", "Back"]
		var right := ["%d/10" % music_vol, "%d/10" % sfx_vol, "ON" if fullscreen else "OFF", TEXT_SPEEDS[text_speed][0], "", "", "UNLOCKED" if admin else "", ""]
		var descs := ["How loud the music is (0 = off).", "How loud the sound effects are.", "Fill the whole screen.",
			"How fast the dialogue text appears.", "Change which keys do what.", "Put every setting back to normal.",
			"For the game's owner. Needs a secret code.", ""]
		var i = await G.ui.menu("SETTINGS", opts, right, descs)
		match i:
			0, 1:
				var vals := []
				for v in 11:
					vals.append("%d%s" % [v, "  (off)" if v == 0 else ""])
				var cur := music_vol if i == 0 else sfx_vol
				var c = await G.ui.menu(opts[i].to_upper(), vals, [], [], true, cur)
				if c >= 0:
					if i == 0:
						music_vol = c
					else:
						sfx_vol = c
					apply()
					Sfx.play("blip")
			2:
				fullscreen = not fullscreen
				apply()
			3:
				text_speed = (text_speed + 1) % TEXT_SPEEDS.size()
			4:
				await controls_menu()
			5:
				music_vol = 6
				sfx_vol = 7
				fullscreen = false
				text_speed = 1
				keys = {}
				_reset_keys()
				apply()
				G.ui.toast("Settings reset!", Color("8ef04a"))
			6:
				if not admin:
					var code: String = await G.ui.enter_name("Admin code?", 20)
					if code.strip_edges().sha256_text() == ADMIN_HASH:
						admin = true
						Sfx.play("level")
						G.ui.toast("Admin Panel unlocked!", Color("ffe066"))
					else:
						Sfx.play("wrong")
						G.ui.toast("Wrong code.", Color("ff8f6a"))
						continue
				await admin_panel()
			_:
				save_settings()
				return
		save_settings()


func _reset_keys() -> void:
	for a in G.ACTIONS:
		for ev in InputMap.action_get_events(a):
			if ev is InputEventKey:
				InputMap.action_erase_event(a, ev)
		for kc in G.ACTIONS[a]:
			var k := InputEventKey.new()
			k.physical_keycode = kc
			InputMap.action_add_event(a, k)


func controls_menu() -> void:
	while true:
		var opts := []
		var right := []
		for a in REBIND:
			opts.append(ACTION_NAMES[a])
			right.append(key_name(a))
		opts.append("Back")
		right.append("")
		var i = await G.ui.menu("CONTROLS  (pick one, then press the new key)", opts, right)
		if i < 0 or i >= REBIND.size():
			return
		var action: String = REBIND[i]
		G.ui.toast("Press the new key for %s... (Esc = cancel)" % ACTION_NAMES[action], Color("ffe066"))
		capturing = true
		var ev = await _key_captured
		var kc: int = ev.physical_keycode if ev.physical_keycode != 0 else ev.keycode
		if kc == KEY_ESCAPE and action != "menu":
			G.ui.toast("Cancelled.", Color("a898c0"))
		else:
			keys[action] = kc
			_bind(action, kc)
			Sfx.play("select")
			G.ui.toast("%s is now %s" % [ACTION_NAMES[action], OS.get_keycode_string(kc)], Color("8ef04a"))
		await get_tree().process_frame
		G.clear_input()


# ================================================================== admin panel
func admin_panel() -> void:
	while true:
		var opts := ["Money & items", "Player powers", "World control", "Fun chaos", "Send a world message", "Lock admin panel", "Back"]
		var i = await G.ui.menu("ADMIN PANEL", opts, [], [
			"Coins, every item, cars, boats, pets, furniture, max upgrades.",
			"God mode, super speed, max level, age, smarts.",
			"Time of day, teleport, Life Mode, stickers.",
			"Spawn rumblers, boss fights, sprinkle rain, giant mode.",
			"Show a message to everyone (online: every player!).",
			"Lock it again until the code is typed.", ""])
		match i:
			0:
				await _admin_money()
			1:
				await _admin_powers()
			2:
				await _admin_world()
			3:
				await _admin_chaos()
			4:
				var msg: String = await G.ui.enter_name("Message for everyone:", 40)
				world_message(msg)
			5:
				admin = false
				god_mode = false
				super_speed = false
				giant = false
				G.ui.toast("Admin Panel locked.", Color("a898c0"))
				return
			_:
				return


func world_message(msg: String) -> void:
	if msg.strip_edges() == "":
		return
	G.ui.show_banner.call_deferred("MESSAGE", msg, Color("ffe066"), 4.0)
	if Net.active:
		Net.broadcast_message(G.player_name, msg)


func _admin_money() -> void:
	var opts := ["+10,000 coins", "+1,000,000 coins", "One of every item", "Every car + max upgrades", "Every boat", "One of every furniture", "One of every house pet (in your home)", "Every house", "Back"]
	var i = await G.ui.menu("ADMIN: MONEY & ITEMS", opts)
	match i:
		0:
			G.coins += 10000
		1:
			G.coins += 1000000
			E.check_millionaire()
		2:
			for id in Data.ITEMS:
				G.add_item(id)
		3:
			G.car["owned"] = true
			G.car["speed"] = 4
			G.car["armor"] = 4
			G.car["tank"] = 4
			G.car["hp"] = G.car_max_hp()
			G.car["fuel"] = float(G.car_tank())
			G.xset("cars", G.CAR_ORDER.duplicate())
			if G.car["area"] != "out" or (float(G.car["x"]) == 0.0 and float(G.car["y"]) == 0.0):
				var d: Vector2i = G.world.building_door("garage")
				G.world.place_car(Vector2i(d.x + 2, d.y + 1))
		4:
			G.xset("boats", Lake.BOAT_ORDER.duplicate())
			G.xset("boat", "sub")
		5:
			for id in D.ORDER:
				D.inv()[id] = int(D.inv().get(id, 0)) + 1
		6:
			var home := L.best_home()
			if home == "":
				G.ui.toast("Get a house first (try 'Every house').", Color("ff8f6a"))
			else:
				var list: Array = D.house_pets()
				for k in D.PET_ORDER:
					list.append({"kind": k, "name": D.PETS[k]["name"], "home": home})
				G.xset("house_pets", list)
		7:
			for h in L.HOMES:
				G.set_flag("own_" + h)
			G.house = L.best_home()
		_:
			return
	Sfx.play("coin")
	G.ui.toast("Done!", Color("8ef04a"))
	X.check_stickers()


func _admin_powers() -> void:
	var opts := ["God mode: %s" % ("ON" if god_mode else "OFF"), "Super speed: %s" % ("ON" if super_speed else "OFF"),
		"Max level + full HP", "Be a Kid", "Be a Teen", "Be an Adult", "+50 Smarts", "Back"]
	var i = await G.ui.menu("ADMIN: PLAYER POWERS", opts)
	match i:
		0:
			god_mode = not god_mode
		1:
			super_speed = not super_speed
		2:
			G.lv = 40
			G.hp = G.max_hp()
		3, 4, 5:
			G.age = i - 3
			if not G.life_mode():
				G.set_flag("life_mode")
		6:
			G.smarts += 50
		_:
			return
	Sfx.play("select")
	G.ui.toast("Done!", Color("8ef04a"))


func _admin_world() -> void:
	var opts := ["Morning", "Noon", "Evening", "Night (Rumble!)", "Teleport...", "Skip to Life Mode", "Unlock all stickers", "Back"]
	var i = await G.ui.menu("ADMIN: WORLD", opts)
	match i:
		0, 1, 2, 3:
			var t: float = [6.5 * 60, 12 * 60, 19.5 * 60, 22 * 60][i]
			G.clock = t
			if Net.active:
				Net.net_clock = t
		4:
			await _teleport()
			return
		5:
			G.set_flag("boss_done")
			G.set_flag("rumble_over")
			if not G.flags.has("ending"):
				G.flags["ending"] = "friend"
			if not G.life_mode():
				await L.start_life()
		6:
			var got: Dictionary = G.xdict("stickers")
			for st in X.STICKERS:
				got[st[0]] = G.day
		_:
			return
	Sfx.play("select")
	G.ui.toast("Done!", Color("8ef04a"))


func _teleport() -> void:
	var w = G.world
	var ids := []
	var names := []
	for b in w.BUILDINGS:
		if str(b["name"]) != "":
			ids.append(b["id"])
			names.append(str(b["name"]).capitalize())
	var i = await G.ui.menu("TELEPORT TO...", names)
	if i < 0:
		return
	var d: Vector2i = w.building_door(ids[i])
	w.driving = false
	Lake.boating = false
	w.set_area("out", Vector2i(d.x, d.y + 1), "down")
	Sfx.play("jump")


func _admin_chaos() -> void:
	var opts := ["Spawn 5 rumblers", "Fight General Grumblecane", "Fight a random rumbler", "Sprinkle shower!", "Giant mode: %s" % ("ON" if giant else "OFF"), "Back"]
	var i = await G.ui.menu("ADMIN: FUN CHAOS", opts)
	match i:
		0:
			if G.area != "out":
				G.ui.toast("Go outside first!", Color("ff8f6a"))
				return
			for n in 5:
				G.world._spawn_rumbler(false)
		1:
			await G.main.fight("boss", false)
		2:
			var pool: Array = Data.night_pool(maxi(1, G.nights), false)
			await G.main.fight(str(pool.pick_random()), true)
		3:
			G.xset("weather", "sprinkles")
		4:
			giant = not giant
		_:
			return
	G.ui.toast("Chaos!", Color("ff5fa2"))
