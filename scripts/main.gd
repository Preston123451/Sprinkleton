extends Node2D
## Root: owns world/battle/job/ui, title screen, credits.

const WorldScript := preload("res://scripts/world.gd")
const BattleScript := preload("res://scripts/battle.gd")
const JobScript := preload("res://scripts/job.gd")
const UIScript := preload("res://scripts/ui.gd")
const MiniScript := preload("res://scripts/mini.gd")
const KartScript := preload("res://scripts/kart.gd")
const UpdaterScript := preload("res://scripts/updater.gd")

var world: Node2D
var battle: Node2D
var job: Node2D
var mini: Node2D
var kart: Node2D
var updater: Node2D
var ui: Node2D
var t := 0.0
var credit_lines: Array = []
var credit_t := 0.0
var sprinkles: Array = []
var title_running := false
var logo_tex: Texture2D
var updated_checked := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	G.main = self
	world = WorldScript.new()
	battle = BattleScript.new()
	job = JobScript.new()
	ui = UIScript.new()
	mini = MiniScript.new()
	kart = KartScript.new()
	add_child(world)
	add_child(battle)
	add_child(job)
	add_child(mini)
	add_child(kart)
	add_child(ui)
	updater = UpdaterScript.new()
	add_child(updater)
	G.world = world
	G.battle = battle
	G.ui = ui
	for i in 60:
		sprinkles.append({"p": Vector2(randf() * 640, randf() * 360), "v": randf_range(20, 60),
			"c": [Color("ff5fa2"), Color("7fd8ff"), Color("ffe066"), Color("8ef04a"), Color("ffffff")].pick_random(), "r": randf() * TAU})
	if OS.get_cmdline_user_args().has("--autotest"):
		var tester = load("res://tests/autotest.gd").new()
		add_child(tester)
		return
	go_title()


func _process(delta: float) -> void:
	G.poll_input()
	t += delta
	if G.mode == "title" or G.mode == "ending":
		for s in sprinkles:
			s["p"].y += s["v"] * delta
			s["r"] += delta * 2.0
			if s["p"].y > 370:
				s["p"] = Vector2(randf() * 640, -10)
		queue_redraw()
	if G.mode == "ending":
		credit_t += delta


func go_title() -> void:
	if title_running:
		return
	title_running = true
	G.mode = "title"
	world.busy = false
	world.driving = false
	ui.dlg = {}
	ui.mnu = {}
	ui.fade = 0.0
	Sfx.play_music("title")
	queue_redraw()
	await get_tree().process_frame
	if not updated_checked:
		updated_checked = true
		if updater.just_updated != "":
			ui.toast(updater.just_updated, Color("8ef04a"))
		await updater.run_title_flow()
	while true:
		var opts := ["New Game"]
		if G.has_save():
			opts.append("Continue")
		opts.append_array(["How to Play", "Music On/Off", "Quit"])
		ui.box_override = Rect2()
		var i = await ui.menu("SPRINKLETON", opts, [], [], false, 0, 150.0)
		var pick: String = opts[i]
		if pick == "New Game":
			if G.has_save():
				var c = await ui.ask("", "Start a new game? Your old save will be replaced when you next save.", ["Yes!", "No"])
				if c != 0:
					continue
			title_running = false
			await new_game()
			return
		elif pick == "Continue":
			if G.load_game():
				title_running = false
				await continue_game()
				return
			ui.toast("Couldn't load the save!", Color("ff6a6a"))
		elif pick == "How to Play":
			await ui.say("", "You're a kid, lost in SPRINKLETON, a city made of candy. Every night at 9 PM the CANDY RUMBLE starts, and candy folk roam the streets looking for a fight!")
			await ui.say("", "Earn coins at the Fizzy Pop soda bar. Buy gear, a house (nobody can break in!), and a go-kart. Upgrade the kart's Speed, Armor, and Gas Tank. You'll need all three.")
			await ui.say("", "In battle: BONK to attack (press Z when the line hits the middle), or CHAT until they're chill, then befriend them. Dodge candy on enemy turns!")
			await ui.say("", "Survive a few nights, collect 4 clues, and find out who's behind the Rumble. Your choices matter: be kind, or be... bonky.")
			await ui.say("", "Controls: Arrows/WASD move. Z = OK/talk. X = back/run. C = menu. F = hop in/out of your kart.")
		elif pick == "Music On/Off":
			Sfx.toggle_mute()
		elif pick == "Quit":
			get_tree().quit()
			return


func new_game() -> void:
	G.reset()
	world.rumblers.clear()
	world.shots.clear()
	world.driving = false
	var nm = await ui.enter_name()
	G.player_name = nm
	G.mode = "intro"
	world.busy = true
	await S.intro()
	world.busy = false
	G.clear_input()


func continue_game() -> void:
	await ui.fade_to(1.0, 0.3)
	world.driving = false
	world.rumblers.clear()
	world.set_area(G.area, Vector2i(int(G.px / 16), int(G.py / 16)), "down")
	world.pos = Vector2(G.px, G.py)
	G.mode = "world"
	world.was_night = G.is_night()
	world.refresh_npcs()
	world.update_music()
	world.busy = false
	await ui.fade_to(0.0, 0.4)
	ui.toast("Welcome back, %s!" % G.player_name, Color("ffe066"))
	# saves from before Life Mode existed: unlock it now
	if G.flag("boss_done") and not G.life_mode():
		world.busy = true
		await L.start_life()
		world.busy = false
		G.clear_input()


func fight(id: String, is_night: bool) -> String:
	var r: String = await battle.fight(id, is_night)
	G.mode = "world"
	world.update_music()
	G.clear_input()
	return r


func play_job() -> int:
	G.mode = "job"
	Sfx.play_music("battle")
	var coins: int = await job.run()
	G.mode = "world"
	world.update_music()
	G.clear_input()
	return coins


func play_mini(m: String) -> int:
	G.mode = "mini"
	Sfx.play_music("battle")
	var r: int = await mini.run(m)
	G.mode = "world"
	world.update_music()
	G.clear_input()
	return r


func play_race(pick: int, winner: int) -> int:
	G.mode = "mini"
	Sfx.play_music("battle")
	var r: int = await mini.run("race", {"pick": pick, "winner": winner})
	G.mode = "world"
	world.update_music()
	G.clear_input()
	return r


func play_gp(track_i: int, cup_i: int, grid: Array, trial: bool) -> Dictionary:
	G.mode = "kart"
	Sfx.play_music("race")
	var r: Dictionary = await kart.run_race(track_i, cup_i, grid, trial)
	G.mode = "world"
	world.update_music()
	G.clear_input()
	return r


func play_gp_table(title: String, rows: Array) -> void:
	G.mode = "kart"
	await kart.show_table(title, rows)
	G.mode = "world"
	G.clear_input()


func play_fish(fish: int, window: float) -> int:
	G.mode = "mini"
	var r: int = await mini.run("fish", {"fish": fish, "window": window})
	G.mode = "world"
	G.clear_input()
	return r


func credits(lines: Array) -> void:
	await ui.fade_to(1.0, 1.0)
	credit_lines = lines
	credit_t = 0.0
	G.mode = "ending"
	await ui.fade_to(0.0, 0.8)
	while credit_t < 3.0 + lines.size() * 1.4:
		await get_tree().process_frame
		if credit_t > 3.0 and G.take("ok"):
			break
	credit_lines = []
	await ui.fade_to(1.0, 0.6)
	G.mode = "world"


func _draw() -> void:
	if G.mode == "title":
		_draw_title()
	elif G.mode == "ending":
		_draw_credits()


func _draw_bg() -> void:
	for y in 18:
		var k := y / 18.0
		draw_rect(Rect2(0, y * 20, 640, 20), Color("2a1840").lerp(Color("ff8fb0"), k * 0.55))
	for s in sprinkles:
		var p: Vector2 = s["p"]
		var d := Vector2(cos(s["r"]), sin(s["r"])) * 4
		draw_line(p - d, p + d, s["c"], 3.0)


func _draw_title() -> void:
	_draw_bg()
	# skyline
	for i in 12:
		var bx := i * 56.0
		var bh := 40.0 + fmod(i * 37.0, 60.0)
		var col: Color = ([Color("ff5fa2"), Color("8a6ad8"), Color("4dd9c0"), Color("ffb030")][i % 4] as Color).darkened(0.35)
		draw_rect(Rect2(bx, 360 - bh - 60, 50, bh + 60), col)
		for wy in range(0, int(bh), 16):
			draw_rect(Rect2(bx + 10, 360 - bh - 50 + wy, 8, 8), Color("ffe9a0"))
			draw_rect(Rect2(bx + 30, 360 - bh - 50 + wy, 8, 8), Color("ffe9a0"))
	var wob := sin(t * 2.0) * 4.0
	if logo_tex == null and ResourceLoader.exists("res://logo.png"):
		logo_tex = load("res://logo.png")
	if logo_tex:
		# 262x84 pixel-art logo at 1.5x (crisp 3x on the 1280x720 window)
		draw_texture_rect(logo_tex, Rect2(Vector2(320 - 196.5, 8 + wob), Vector2(393, 126)), false)
	else:
		Art.draw_text_centered(self, 324, 54 + wob, "SPRINKLETON", Color("1d1424"), 7)
		Art.draw_text_centered(self, 320, 50 + wob, "SPRINKLETON", Color("ffe066"), 7)
		Art.draw_text_centered(self, 320, 118, "~ the Candy Rumble ~", Color("fffaf0"), 2, true)
	# lineup
	var looks := ["player", "gummy", "pip", "taffy", "boss", "choco", "fizz", "sour"]
	for i in looks.size():
		var tex: Texture2D = Art.tex.get(looks[i])
		if tex == null:
			continue
		var sc := 3.0
		var sz := Vector2(tex.get_width(), tex.get_height()) * sc
		var x := 60 + i * 70.0
		var y: float = 330 - sz.y - absf(sin(t * 3.0 + i)) * 6
		draw_texture_rect(tex, Rect2(Vector2(x, y), sz), false)
	Art.draw_text(self, Vector2(8, 346), "v" + G.VERSION, Color(1, 1, 1, 0.5), 1)


func _draw_credits() -> void:
	_draw_bg()
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.55))
	var cy := 24.0
	for i in credit_lines.size():
		var a: float = clamp(credit_t - i * 1.0, 0.0, 1.0)
		var line: String = credit_lines[i]
		var col := Color("ffe066") if i == 0 or i == credit_lines.size() - 1 else Color("fffaf0")
		col.a = a
		var sc := 3 if i == 0 else 2
		var lines := Art.wrap(line, 48 if sc == 2 else 30)
		for l in lines:
			Art.draw_text_centered(self, 320, cy, l, col, sc, true)
			cy += 22.0 if sc == 2 else 34.0
		if line == "":
			cy += 2.0
	if credit_t > 3.0:
		Art.draw_text_centered(self, 320, 340, "Press Z", Color(1, 1, 1, 0.5 + sin(t * 4) * 0.3), 1)
