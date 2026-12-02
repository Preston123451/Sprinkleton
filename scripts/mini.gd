extends Node2D
## Extra mini-games: school classes (math, spelling, gym), factory catch, chef kitchen.
## Each returns an int score through run().

signal _done(score)

var mode := ""
var active := false
var t := 0.0
var time_left := 0.0
var score := 0
var msg := ""
var msg_t := 0.0
var msg_col := Color.WHITE
var ending := false
var title := ""

# quiz
var q_text := ""
var q_opts: Array = []
var q_ans := 0
var q_sel := 0
var q_num := 0
var q_total := 6
var q_timer := 0.0

# gym / catch
var soul := Vector2.ZERO
var arena := Rect2(170, 90, 300, 200)
var balls: Array = []
var hits := 0
var basket_x := 320.0
var drops: Array = []
var drop_acc := 0.0
var caught := 0

# chef
const INGR := [
	{"name": "BUN", "col": "e8b060", "act": "left", "arrow": "<"},
	{"name": "PATTY", "col": "8a5030", "act": "up", "arrow": "^"},
	{"name": "CHEESE", "col": "ffd030", "act": "right", "arrow": ">"},
	{"name": "LETTUCE", "col": "8ef04a", "act": "down", "arrow": "v"},
]
const DISHES := ["Gummy Burger", "Taffy Taco", "Licorice Noodles", "Sprinkle Pizza", "Fudge Sandwich", "Mint Wrap"]
var order: Array = []
var plate: Array = []
var dish := ""
var cook_x := 0.0
var cooking := false
var earned := 0
var served := 0

const WORDS := ["CANDY", "SUGAR", "TAFFY", "GUMMY", "FUDGE", "MINTY", "SWEET", "COCOA", "TREAT", "LOLLY", "SPRINKLE", "CARAMEL", "LICORICE", "JELLYBEAN", "PEPPERMINT"]


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


var params := {}
# race
var race_t := 0.0
var finish_t: Array = []
var race_x: Array = []
var commentary := ""
var comm_stage := 0
const RACER_TEX := ["gummy", "licorice", "taffy", "jock", "marsh", "sour"]
# lifeguard / sort / brush
var ring := Vector2(320, 200)
var swimmers: Array = []
var swim_acc := 0.0
var saved := 0
var book := ""
var book_ans := 0
var book_t := 0.0
var books_done := 0
var bug_tooth := -1
var bug_t := 0.0
var brushed := 0
const BOOK_TITLES := ["Apple Pie Adventures", "Bubblegum Bandits", "Caramel Castle", "Dino Donuts", "Easy Fudge", "Fizzy Facts",
	"Gummy Giants", "Happy Hard Candy", "Ice Cream Island", "Jelly Jungle", "Kooky Kettle Corn", "Lollipop Lost",
	"Marshmallow Moon", "Nougat Ninjas", "Orange Owls", "Peppermint Pirates", "Quiet Quince", "Rock Candy Rocket",
	"Sour Space", "Toffee Time", "Upside-Down Cake", "Very Vanilla", "Waffle World", "Xtra Sprinkles", "Yummy Yams", "Zany Zucchini"]
# candy range + candy crazy
var cross := Vector2(320, 180)
var targets: Array = []
var bubbles: Array = []
var spawn_t := 0.0
var shake_t := 0.0
var slots: Array = []        # rage room objects
var slot_sel := 0
var bits: Array = []         # flying candy pieces
var smashed := 0
var combo_t := 0.0
const RANGE_ROWS := [110.0, 170.0, 230.0]
const RAGE_KINDS := ["vase", "tv", "lamp", "cake", "jar"]
# fishing
var fish_state := ""
var fish_timer := 0.0
var fish_result := -1


func run(m: String, p: Dictionary = {}) -> int:
	params = p
	mode = m
	active = true
	visible = true
	ending = false
	score = 0
	t = 0.0
	msg = ""
	msg_t = 0.0
	G.clear_input()
	match m:
		"math", "spell":
			title = "CANDY MATH" if m == "math" else "SPELLING BEE"
			q_num = 0
			_next_question()
		"gym":
			title = "GYM: DODGEBALL"
			time_left = 15.0
			hits = 0
			soul = arena.get_center()
			balls.clear()
			for i in 4:
				_add_ball()
		"catch":
			title = "CANDY FACTORY"
			time_left = 35.0
			caught = 0
			drops.clear()
			basket_x = 320.0
		"race":
			title = "SUGAR SPEEDWAY"
			race_t = 0.0
			comm_stage = 0
			commentary = "Racers, take your marks..."
			var winner: int = params.get("winner", 0)
			finish_t = []
			race_x = []
			for i in E.RACERS.size():
				finish_t.append(7.0 if i == winner else randf_range(7.35, 9.0))
				race_x.append(0.0)
		"lifeguard":
			title = "LIFEGUARD DUTY"
			time_left = 30.0
			saved = 0
			swimmers.clear()
			swim_acc = 0.0
			ring = Vector2(320, 200)
		"sort":
			title = "SHELVE THE BOOKS"
			books_done = 0
			score = 0
			_next_book()
		"brush":
			title = "SUGAR BUG BRUSHING"
			time_left = 25.0
			brushed = 0
			bug_tooth = -1
			bug_t = 0.6
		"range":
			title = "CANDY RANGE" if not params.get("shift", false) else "RANGE SHIFT"
			time_left = 40.0
			score = 0
			targets.clear()
			bubbles.clear()
			spawn_t = 0.0
			cross = Vector2(320, 170)
		"rage":
			title = "CANDY CRAZY"
			time_left = 30.0
			smashed = 0
			slot_sel = 0
			bits.clear()
			slots.clear()
			for r in 3:
				for c in 4:
					slots.append({"p": Vector2(140 + c * 120, 105 + r * 80), "kind": RAGE_KINDS.pick_random(), "t": 0.0, "col": randi() % 5})
		"fish":
			title = "FISHING"
			fish_state = "wait"
			fish_timer = randf_range(1.5, 4.0)
			fish_result = -1
		"chef":
			title = "KITCHEN"
			time_left = 45.0
			earned = 0
			served = 0
			_new_dish()
	var r = await _done
	visible = false
	active = false
	return int(r)


func _flash(m: String, c: Color) -> void:
	msg = m
	msg_t = 1.0
	msg_col = c


# ------------------------------------------------------------------ quiz
func _next_question() -> void:
	q_num += 1
	q_sel = 0
	q_timer = 7.0
	var hard := G.age >= 1
	if mode == "math":
		var a := randi_range(2, 9 if not hard else 15)
		var b := randi_range(1, 9 if not hard else 12)
		var op := randi() % (2 if not hard else 3)
		var res := 0
		var things: String = ["gumdrops", "lollipops", "jellybeans", "cupcakes"].pick_random()
		match op:
			0:
				res = a + b
				q_text = "%d %s + %d %s = ?" % [a, things, b, things]
			1:
				if b > a:
					var tmp := a
					a = b
					b = tmp
				res = a - b
				q_text = "%d %s - %d %s = ?" % [a, things, b, things]
			_:
				a = randi_range(2, 9)
				b = randi_range(2, 6)
				res = a * b
				q_text = "%d bags of %d %s = ?" % [a, b, things]
		var opts := [res]
		while opts.size() < 3:
			var o := res + randi_range(-4, 4)
			if o >= 0 and not (o in opts):
				opts.append(o)
		opts.shuffle()
		q_opts = []
		for o in opts:
			q_opts.append(str(o))
		q_ans = opts.find(res)
	else:
		var pool := WORDS.slice(0, 10) if not hard else WORDS
		var word: String = pool.pick_random()
		var scr := word
		var tries := 0
		while scr == word and tries < 20:
			var chars := []
			for ch in word:
				chars.append(ch)
			chars.shuffle()
			scr = "".join(PackedStringArray(chars))
			tries += 1
		q_text = "Unscramble:  %s" % scr
		var opts2 := [word]
		while opts2.size() < 3:
			var w2 := _misspell(word)
			if not (w2 in opts2):
				opts2.append(w2)
		opts2.shuffle()
		q_opts = opts2
		q_ans = opts2.find(word)


func _misspell(w: String) -> String:
	var i := randi() % (w.length() - 1)
	var chars := []
	for ch in w:
		chars.append(ch)
	match randi() % 3:
		0:
			var tmp = chars[i]
			chars[i] = chars[i + 1]
			chars[i + 1] = tmp
		1:
			chars[i] = "AEIOU"[randi() % 5]
		_:
			chars.insert(i, chars[i])
	var out := "".join(PackedStringArray(chars))
	return out if out != w else w + "E"


func _quiz_answer(correct: bool) -> void:
	if correct:
		score += 1
		Sfx.play("coin")
		_flash("CORRECT!", Color("8ef04a"))
	else:
		Sfx.play("wrong")
		_flash("Oops! It was %s" % q_opts[q_ans], Color("ff8f6a"))
	if q_num >= q_total:
		ending = true
	else:
		_next_question()


# ------------------------------------------------------------------ gym
func _add_ball() -> void:
	var side := randi() % 4
	var p := arena.get_center()
	match side:
		0: p = Vector2(arena.position.x + 8, randf_range(arena.position.y, arena.end.y))
		1: p = Vector2(arena.end.x - 8, randf_range(arena.position.y, arena.end.y))
		2: p = Vector2(randf_range(arena.position.x, arena.end.x), arena.position.y + 8)
		_: p = Vector2(randf_range(arena.position.x, arena.end.x), arena.end.y - 8)
	var v := (arena.get_center() - p).normalized().rotated(randf_range(-0.6, 0.6)) * randf_range(110, 160)
	balls.append({"p": p, "v": v, "col": [Color("ff5f7a"), Color("4aa8ff"), Color("ffe066")].pick_random()})


# ------------------------------------------------------------------ chef
func _new_dish() -> void:
	dish = DISHES.pick_random()
	order = []
	var n := mini(3 + int(served / 2), 6)
	order.append(0)
	for i in n - 2:
		order.append(randi_range(1, 3))
	order.append(0)
	plate = []
	cooking = false
	cook_x = 0.0


# ------------------------------------------------------------------ process
func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	msg_t = max(0.0, msg_t - delta)
	queue_redraw()
	if ending:
		if t > 0.5 and G.take("ok"):
			var result := score
			if mode == "gym":
				result = max(0, 6 - hits)
			elif mode == "catch":
				result = caught
			elif mode == "chef":
				result = earned
			elif mode == "race":
				result = params.get("winner", 0)
			elif mode == "fish":
				result = fish_result
			elif mode == "lifeguard":
				result = saved
			elif mode == "sort":
				result = score
			elif mode == "brush":
				result = brushed
			elif mode == "range":
				result = score
			elif mode == "rage":
				result = smashed
			_done.emit(result)
		return
	match mode:
		"lifeguard":
			_process_lifeguard(delta)
			return
		"range":
			_process_range(delta)
			return
		"rage":
			_process_rage(delta)
			return
		"sort":
			_process_sort(delta)
			return
		"brush":
			_process_brush(delta)
			return
		"race":
			_process_race(delta)
		"fish":
			_process_fish(delta)
		"math", "spell":
			q_timer -= delta
			if G.take("up") or G.take("left"):
				q_sel = (q_sel + 2) % 3
				Sfx.play("blip")
			if G.take("down") or G.take("right"):
				q_sel = (q_sel + 1) % 3
				Sfx.play("blip")
			if G.take("ok"):
				_quiz_answer(q_sel == q_ans)
			elif q_timer <= 0.0:
				_quiz_answer(false)
		"gym":
			time_left -= delta
			var v := Vector2.ZERO
			if G.held("left"): v.x -= 1
			if G.held("right"): v.x += 1
			if G.held("up"): v.y -= 1
			if G.held("down"): v.y += 1
			soul += v.normalized() * 150.0 * delta
			soul = soul.clamp(arena.position + Vector2(6, 6), arena.end - Vector2(6, 6))
			if int(t * 10) % 25 == 0 and balls.size() < 4 + int((15.0 - time_left) / 3.0):
				_add_ball()
			for b in balls:
				b["p"] += b["v"] * delta
				if b["p"].x < arena.position.x + 7 or b["p"].x > arena.end.x - 7:
					b["v"].x = -b["v"].x
				if b["p"].y < arena.position.y + 7 or b["p"].y > arena.end.y - 7:
					b["v"].y = -b["v"].y
				b["p"] = (b["p"] as Vector2).clamp(arena.position + Vector2(7, 7), arena.end - Vector2(7, 7))
				if (b["p"] as Vector2).distance_to(soul) < 12 and b.get("cd", 0.0) <= 0.0:
					hits += 1
					b["cd"] = 1.0
					b["v"] = -b["v"]
					Sfx.play("hurt")
					_flash("BONK! (%d hits)" % hits, Color("ff8f6a"))
				b["cd"] = max(0.0, b.get("cd", 0.0) - delta)
			if time_left <= 0.0:
				ending = true
				t = 0.0
		"catch":
			time_left -= delta
			if G.held("left"):
				basket_x -= 260.0 * delta
			if G.held("right"):
				basket_x += 260.0 * delta
			basket_x = clamp(basket_x, 60, 580)
			drop_acc += delta
			var rate: float = max(0.35, 0.8 - (35.0 - time_left) * 0.012)
			while drop_acc > rate:
				drop_acc -= rate
				var bad := randf() < 0.25
				drops.append({"p": Vector2(randf_range(60, 580), 40), "v": randf_range(90, 150) + (35.0 - time_left) * 3.0, "bad": bad,
					"col": [Color("ff5f7a"), Color("4aa8ff"), Color("8ef04a"), Color("ffe066"), Color("b36bc2")].pick_random()})
			var i := drops.size() - 1
			while i >= 0:
				var d: Dictionary = drops[i]
				d["p"].y += d["v"] * delta
				if d["p"].y > 300 and d["p"].y < 320 and abs(d["p"].x - basket_x) < 36:
					drops.remove_at(i)
					if d["bad"]:
						caught = max(0, caught - 2)
						Sfx.play("wrong")
						_flash("Eww, a Sour Lump! -2", Color("ff8f6a"))
					else:
						caught += 1
						Sfx.play("coin", 1.0 + randf() * 0.3)
				elif d["p"].y > 360:
					drops.remove_at(i)
				i -= 1
			if time_left <= 0.0:
				ending = true
				t = 0.0
		"chef":
			time_left -= delta
			if time_left <= 0.0:
				ending = true
				t = 0.0
				return
			if cooking:
				cook_x += delta * 0.9
				if G.take("ok"):
					var off: float = abs(cook_x - 0.5) * 2.0
					var pay := 6 + order.size() * 2
					if off < 0.25:
						pay += 6
						_flash("PERFECTLY COOKED! +%d" % pay, Color("8ef04a"))
					elif off < 0.6:
						_flash("Tasty! +%d" % pay, Color("ffe066"))
					else:
						pay = int(pay / 2)
						_flash("A little burnt... +%d" % pay, Color("ff8f6a"))
					earned += pay
					served += 1
					Sfx.play("coin")
					_new_dish()
				elif cook_x >= 1.0:
					_flash("BURNT! The customer left.", Color("ff6a6a"))
					Sfx.play("wrong")
					_new_dish()
				return
			for k in 4:
				if G.take(INGR[k]["act"]):
					if k == order[plate.size()]:
						plate.append(k)
						Sfx.play("pour", 0.8 + plate.size() * 0.1)
						if plate.size() == order.size():
							cooking = true
							cook_x = 0.0
							Sfx.play("select")
					else:
						Sfx.play("wrong")
						_flash("Wrong ingredient! Start over.", Color("ff6a6a"))
						plate = []
					return


# ------------------------------------------------------------------ race
func _process_race(delta: float) -> void:
	race_t += delta
	var go := race_t - 1.5
	if go < 0:
		return
	var lead := 0
	for i in finish_t.size():
		var base: float = go / float(finish_t[i])
		var wob: float = sin(go * (1.3 + i * 0.37) + i * 2.0) * 0.06 * clampf(1.0 - base, 0.0, 1.0) * clampf(base * 4.0, 0.0, 1.0)
		race_x[i] = clampf(base + wob, 0.0, 1.0)
		if race_x[i] > race_x[lead]:
			lead = i
	var names := []
	for r in E.RACERS:
		names.append(r["name"])
	if comm_stage == 0:
		comm_stage = 1
		commentary = "AND THEY'RE OFF!"
		Sfx.play("bell", 1.5)
	elif comm_stage == 1 and go > 2.0:
		comm_stage = 2
		commentary = "%s takes the early lead!" % names[lead]
	elif comm_stage == 2 and go > 4.2:
		comm_stage = 3
		var mover: int = randi() % names.size()
		commentary = ["%s is making a move!", "%s gets a sugar rush!", "%s trips on a sprinkle! Recovers!"].pick_random() % names[mover]
	elif comm_stage == 3 and go > 6.2:
		comm_stage = 4
		commentary = "It's neck and neck! Well... neck and gummy!"
	var all_done := true
	for x in race_x:
		if x < 1.0:
			all_done = false
	if comm_stage == 4 and race_x[params.get("winner", 0)] >= 1.0:
		comm_stage = 5
		commentary = "%s WINS!" % names[params.get("winner", 0)]
		Sfx.play("level")
	if all_done or go > 10.0:
		ending = true
		t = 0.0


func _draw_race() -> void:
	draw_rect(Rect2(0, 30, 640, 330), Color("6cc26a"))
	var top := 70.0
	var lane_h := 38.0
	for i in E.RACERS.size():
		var y := top + i * lane_h
		draw_rect(Rect2(30, y, 580, lane_h - 4), Color("c8a070"))
		draw_rect(Rect2(30, y + lane_h - 6, 580, 2), Color("fffaf0"))
		var picked: bool = i == params.get("pick", -1)
		var nx := 34.0
		Art.draw_text(self, Vector2(nx, y + 2), E.RACERS[i]["name"], Color("ffe066") if picked else Color(1, 1, 1, 0.7), 1, true)
		var x: float = 50.0 + float(race_x[i]) * 530.0
		var tx: Texture2D = Art.tex.get(RACER_TEX[i])
		var hop := absf(sin(t * 12.0 + i)) * 4.0 if race_t > 1.5 and race_x[i] < 1.0 else 0.0
		if tx:
			draw_texture_rect(tx, Rect2(Vector2(x - 16, y + 2 - hop), Vector2(32, 32)), false)
		if picked:
			Art.draw_text(self, Vector2(x - 6, y - 10), "v", Color("ffe066"), 2, true)
	# finish line
	for k in 12:
		var cy := top + k * 19.0
		draw_rect(Rect2(586, cy, 8, 10), Color.WHITE if k % 2 == 0 else Color("1d1424"))
		draw_rect(Rect2(594, cy, 8, 10), Color("1d1424") if k % 2 == 0 else Color.WHITE)
	draw_rect(Rect2(0, 300, 640, 60), Color(0.11, 0.08, 0.14, 0.85))
	Art.draw_text_centered(self, 320, 318, commentary, Color("fffaf0"), 2, true)
	var pick: int = params.get("pick", 0)
	Art.draw_text(self, Vector2(330, 8), "YOUR PICK: " + E.RACERS[pick]["name"], Color("ffe066"), 1)


# ------------------------------------------------------------------ candy range
func _gun_radius() -> float:
	return 12.0 + 5.0 * int(params.get("gun", 0))


func _process_range(delta: float) -> void:
	time_left -= delta
	shake_t = maxf(0.0, shake_t - delta)
	var v := Vector2.ZERO
	if G.held("left"): v.x -= 1
	if G.held("right"): v.x += 1
	if G.held("up"): v.y -= 1
	if G.held("down"): v.y += 1
	cross += v.normalized() * 330.0 * delta
	cross = cross.clamp(Vector2(30, 70), Vector2(610, 280))
	spawn_t -= delta
	if spawn_t <= 0.0:
		spawn_t = randf_range(0.35, 0.75)
		var row := randi() % RANGE_ROWS.size()
		var from_left := randf() < 0.5
		var r := randf()
		var kind := "gummy" if r < 0.7 else ("sour" if r < 0.9 else "gold")
		var spd := randf_range(70.0, 150.0) * (1.0 + (40.0 - time_left) / 60.0)
		targets.append({"p": Vector2(-20.0 if from_left else 660.0, RANGE_ROWS[row]), "v": spd * (1.0 if from_left else -1.0), "kind": kind, "pop": 0.0})
	for tg in targets.duplicate():
		if float(tg["pop"]) > 0.0:
			tg["pop"] = float(tg["pop"]) + delta
			if float(tg["pop"]) > 0.35:
				targets.erase(tg)
			continue
		tg["p"] = (tg["p"] as Vector2) + Vector2(float(tg["v"]) * delta, 0)
		if (tg["p"] as Vector2).x < -40 or (tg["p"] as Vector2).x > 680:
			targets.erase(tg)
	for b in bubbles.duplicate():
		b["t"] = float(b["t"]) + delta
		if float(b["t"]) >= 0.12 and not bool(b["hit"]):
			b["hit"] = true
			_bubble_hits(b["to"])
		if float(b["t"]) > 0.5:
			bubbles.erase(b)
	if G.take("ok"):
		bubbles.append({"to": cross, "t": 0.0, "hit": false})
		Sfx.play("pop", 1.2)
	if time_left <= 0.0:
		ending = true
		t = 0.0


func _bubble_hits(at: Vector2) -> void:
	var rad := _gun_radius()
	for tg in targets:
		if float(tg["pop"]) > 0.0:
			continue
		if (tg["p"] as Vector2).distance_to(at) < rad + 14.0:
			tg["pop"] = 0.01
			match str(tg["kind"]):
				"gummy":
					score += 1
					Sfx.play("coin")
				"gold":
					score += 3
					Sfx.play("level")
					_flash("GOLD! +3", Color("ffe066"))
				"sour":
					score = maxi(0, score - 2)
					shake_t = 0.3
					Sfx.play("hurt")
					_flash("SOUR! -2", Color("8ef04a"))


func _draw_range() -> void:
	var off := Vector2(randf_range(-4, 4), 0) if shake_t > 0.0 else Vector2.ZERO
	draw_rect(Rect2(0, 30, 640, 330), Color("3a2238"))
	for i in 16:
		draw_rect(Rect2(i * 40, 30, 20, 26), Color("e8364f") if i % 2 == 0 else Color("fffaf0"))
	for ry in RANGE_ROWS:
		draw_rect(Rect2(Vector2(0, ry + 18) + off, Vector2(640, 6)), Color("8a5a3a"))
	for tg in targets:
		var p: Vector2 = tg["p"] + off
		var kind := str(tg["kind"])
		var pop := float(tg["pop"])
		if pop > 0.0:
			for k in 6:
				var a := k * TAU / 6.0
				draw_circle(p + Vector2(cos(a), sin(a)) * pop * 60.0, 4, Color("ff9ad0") if kind != "sour" else Color("8ef04a"))
			continue
		var tex: Texture2D = Art.tex.get("gummy" if kind != "sour" else "sour")
		var mod := Color.WHITE if kind == "gummy" else (Color(1.6, 1.3, 0.4) if kind == "gold" else Color.WHITE)
		draw_rect(Rect2(p + Vector2(-2, 0), Vector2(4, 22)), Color("5a3a2a"))
		if tex:
			draw_texture_rect(tex, Rect2(p - Vector2(16, 26), Vector2(32, 32)), false, mod)
	for b in bubbles:
		var bt := clampf(float(b["t"]) / 0.12, 0.0, 1.0)
		var from := Vector2(320, 360)
		var bp: Vector2 = from.lerp(b["to"], bt)
		var rr := 6.0 + _gun_radius() * bt
		if float(b["t"]) < 0.3:
			draw_circle(bp, rr, Color(1.0, 0.6, 0.85, 0.55))
			draw_arc(bp, rr, 0, TAU, 20, Color(1, 1, 1, 0.8), 2.0)
	draw_arc(cross, _gun_radius(), 0, TAU, 24, Color("fffaf0"), 2.0)
	draw_line(cross - Vector2(_gun_radius() + 6, 0), cross + Vector2(_gun_radius() + 6, 0), Color("ff5fa2"), 2.0)
	draw_line(cross - Vector2(0, _gun_radius() + 6), cross + Vector2(0, _gun_radius() + 6), Color("ff5fa2"), 2.0)
	Art.draw_text(self, Vector2(330, 8), "Time %d   Pops %d" % [int(ceilf(time_left)), score], Color("fffaf0"), 2)
	draw_rect(Rect2(0, 322, 640, 38), Color(0.11, 0.08, 0.14, 0.85))
	Art.draw_text_centered(self, 320, 334, "Arrows aim, Z shoots. Gummies +1, GOLD +3, SOUR -2!", Color("fffaf0"), 1)


# ------------------------------------------------------------------ candy crazy
func _process_rage(delta: float) -> void:
	time_left -= delta
	combo_t = maxf(0.0, combo_t - delta)
	var cols := 4
	if G.take("left"):
		slot_sel = (slot_sel + slots.size() - 1) % slots.size()
	if G.take("right"):
		slot_sel = (slot_sel + 1) % slots.size()
	if G.take("up"):
		slot_sel = (slot_sel + slots.size() - cols) % slots.size()
	if G.take("down"):
		slot_sel = (slot_sel + cols) % slots.size()
	for s2 in slots:
		if float(s2["t"]) > 0.0:
			s2["t"] = float(s2["t"]) - delta
			if float(s2["t"]) <= 0.0:
				s2["kind"] = RAGE_KINDS.pick_random()
				s2["col"] = randi() % 5
	if G.take("ok"):
		var sl: Dictionary = slots[slot_sel]
		if float(sl["t"]) <= 0.0:
			sl["t"] = 1.1
			smashed += 2 if combo_t > 0.0 else 1
			combo_t = 0.6
			Sfx.play("crash", randf_range(0.9, 1.3))
			for k in 10:
				bits.append({"p": sl["p"], "v": Vector2(randf_range(-160, 160), randf_range(-220, -40)), "life": 0.9, "c": randi() % 5})
			if smashed % 10 == 0:
				_flash("SMASH COMBO! %d" % smashed, Color("ff5fa2"))
		else:
			Sfx.play("blip")
	for b in bits.duplicate():
		b["life"] = float(b["life"]) - delta
		b["v"] = (b["v"] as Vector2) + Vector2(0, 520.0 * delta)
		b["p"] = (b["p"] as Vector2) + (b["v"] as Vector2) * delta
		if float(b["life"]) <= 0.0:
			bits.erase(b)
	if time_left <= 0.0:
		ending = true
		t = 0.0


func _draw_rage() -> void:
	draw_rect(Rect2(0, 30, 640, 330), Color("2a1830"))
	var cols := [Color("ff5f7a"), Color("ffd030"), Color("8ef04a"), Color("4aa8ff"), Color("ff9ad0")]
	for r in 3:
		draw_rect(Rect2(80, 132 + r * 80, 480, 8), Color("8a5a3a"))
	for i in slots.size():
		var sl: Dictionary = slots[i]
		var p: Vector2 = sl["p"]
		var col: Color = cols[int(sl["col"])]
		if float(sl["t"]) <= 0.0:
			match str(sl["kind"]):
				"vase":
					draw_circle(p + Vector2(0, 8), 18, col)
					draw_rect(Rect2(p + Vector2(-7, -18), Vector2(14, 12)), col.darkened(0.2))
					draw_circle(p + Vector2(-6, 2), 4, Color(1, 1, 1, 0.6))
				"tv":
					draw_rect(Rect2(p + Vector2(-24, -14), Vector2(48, 38)), Color("5a3420"))
					draw_rect(Rect2(p + Vector2(-19, -9), Vector2(38, 26)), Color("7fd8ff"))
				"lamp":
					draw_rect(Rect2(p + Vector2(-2, -4), Vector2(4, 28)), Color("fffaf0"))
					draw_circle(p + Vector2(0, -12), 14, col)
					draw_arc(p + Vector2(0, -12), 8, 0, TAU * 0.8, 10, Color(1, 1, 1, 0.8), 3)
				"cake":
					draw_rect(Rect2(p + Vector2(-22, 0), Vector2(44, 24)), Color("fff0e0"))
					draw_rect(Rect2(p + Vector2(-22, -4), Vector2(44, 8)), col)
					draw_rect(Rect2(p + Vector2(-2, -16), Vector2(4, 12)), Color("ffe066"))
				"jar":
					draw_rect(Rect2(p + Vector2(-16, -16), Vector2(32, 40)), Color(0.8, 0.9, 1.0, 0.5))
					for k in 6:
						draw_circle(p + Vector2(-8 + (k % 3) * 8, 10 - int(k / 3) * 10), 4, cols[k % 5])
		if i == slot_sel:
			draw_rect(Rect2(p - Vector2(34, 32), Vector2(68, 64)), Color("ffe066"), false, 3.0)
	for b in bits:
		draw_rect(Rect2(b["p"], Vector2(5, 5)), cols[int(b["c"])])
	Art.draw_text(self, Vector2(330, 8), "Time %d   Smashed %d" % [int(ceilf(time_left)), smashed], Color("fffaf0"), 2)
	if combo_t > 0.0:
		Art.draw_text_centered(self, 320, 300, "COMBO x2!", Color("ff5fa2"), 2, true)
	Art.draw_text_centered(self, 320, 334, "Arrows pick, Z SMASHES! Smash fast for combos!", Color("fffaf0"), 1)


# ------------------------------------------------------------------ lifeguard
func _process_lifeguard(delta: float) -> void:
	time_left -= delta
	var v := Vector2.ZERO
	if G.held("left"): v.x -= 1
	if G.held("right"): v.x += 1
	if G.held("up"): v.y -= 1
	if G.held("down"): v.y += 1
	ring += v.normalized() * 230.0 * delta
	ring = ring.clamp(Vector2(30, 70), Vector2(610, 300))
	swim_acc -= delta
	if swim_acc <= 0.0 and swimmers.size() < 4:
		swim_acc = randf_range(0.8, 1.8)
		swimmers.append({"p": Vector2(randf_range(50, 590), randf_range(80, 290)), "life": randf_range(4.0, 5.5),
			"ball": randf() < 0.22, "c": randi() % 4})
	for s in swimmers.duplicate():
		s["life"] = float(s["life"]) - delta
		if float(s["life"]) <= 0.0:
			swimmers.erase(s)
			if not bool(s["ball"]):
				_flash("They paddled back alone. Phew!", Color("a8e4ff"))
	if G.take("ok"):
		var best: Dictionary = {}
		for s in swimmers:
			if (s["p"] as Vector2).distance_to(ring) < 26.0:
				best = s
		if best.is_empty():
			Sfx.play("blip")
		elif bool(best["ball"]):
			swimmers.erase(best)
			Sfx.play("wrong")
			_flash("That's a BEACH BALL!", Color("ffe066"))
		else:
			swimmers.erase(best)
			saved += 1
			Sfx.play("friend")
			_flash("SAVED! (%d)" % saved, Color("8ef04a"))
	if time_left <= 0.0:
		ending = true
		t = 0.0


func _draw_lifeguard() -> void:
	draw_rect(Rect2(0, 30, 640, 30), Color("f0dca0"))
	for i in 12:
		var wy := 70.0 + i * 20.0
		for k in 10:
			var wx := fmod(k * 70.0 + t * (20 + i * 3), 700.0) - 30.0
			draw_line(Vector2(wx, wy), Vector2(wx + 14, wy - 3), Color(1, 1, 1, 0.35), 2)
	for s in swimmers:
		var p: Vector2 = s["p"]
		var bob := sin(t * 5.0 + p.x) * 2.0
		var fade := clampf(float(s["life"]), 0.0, 1.0)
		if bool(s["ball"]):
			draw_circle(p + Vector2(0, bob), 10, Color("fffaf0"))
			draw_arc(p + Vector2(0, bob), 10, 0, PI, 8, Color("e8364f"), 4)
		else:
			var col: Color = [Color("ff5f7a"), Color("ffd030"), Color("8ef04a"), Color("ff9ad0")][int(s["c"])]
			draw_circle(p + Vector2(0, bob), 9, Color("f5c08f"))
			draw_rect(Rect2(p + Vector2(-9, bob - 9), Vector2(18, 5)), col)
			var wave := sin(t * 12.0) * 6.0
			draw_line(p + Vector2(8, bob), p + Vector2(16, bob - 12 + wave), Color("f5c08f"), 3)
			if fade < 1.0 or float(s["life"]) < 1.5:
				Art.draw_text(self, p + Vector2(-4, bob - 30), "!", Color("ff5f7a"), 2, true)
	draw_arc(ring, 16, 0, TAU, 20, Color("e8364f"), 6)
	for a in 4:
		var ang := a * PI / 2.0 + PI / 4.0
		draw_line(ring + Vector2.from_angle(ang) * 12, ring + Vector2.from_angle(ang) * 20, Color("fffaf0"), 6)
	Art.draw_text(self, Vector2(330, 8), "Time %d   Saved %d" % [int(ceilf(time_left)), saved], Color("fffaf0"), 2)
	Art.draw_text_centered(self, 320, 330, "Move the ring onto swimmers, press Z. Not the beach balls!", Color("1d1424"), 1)


# ------------------------------------------------------------------ sort books
func _next_book() -> void:
	book = BOOK_TITLES.pick_random()
	var first := book.unicode_at(0)
	book_ans = 0 if first <= 72 else (1 if first <= 80 else 2)   # A-H, I-P, Q-Z
	book_t = 5.0


func _process_sort(delta: float) -> void:
	book_t -= delta
	var pick := -1
	if G.take("left"): pick = 0
	if G.take("up") or G.take("down"): pick = 1
	if G.take("right"): pick = 2
	if pick >= 0 or book_t <= 0.0:
		if pick == book_ans:
			score += 1
			Sfx.play("coin")
			_flash("Correct shelf!", Color("8ef04a"))
		else:
			Sfx.play("wrong")
			_flash("Oops! '%s' goes on %s" % [book.substr(0, 1), J.SORT_SHELVES[book_ans]], Color("ff8f6a"))
		books_done += 1
		if books_done >= 12:
			ending = true
			t = 0.0
		else:
			_next_book()


func _draw_sort() -> void:
	draw_rect(Rect2(0, 30, 640, 330), Color("5a3a2a"))
	var keys := ["LEFT", "UP", "RIGHT"]
	for i in 3:
		var x := 60.0 + i * 190.0
		draw_rect(Rect2(x, 200, 140, 110), Color("8a5a3a"))
		for r in 3:
			draw_rect(Rect2(x + 6, 210 + r * 32, 128, 4), Color("6a4020"))
			for b in 7:
				var bc: Color = [Color("e8364f"), Color("4aa8ff"), Color("8ef04a"), Color("ffd030"), Color("ff9ad0")][(b + r + i) % 5]
				draw_rect(Rect2(x + 10 + b * 17, 186 + r * 32 + 10, 12, 14), bc)
		Art.draw_text_centered(self, x + 70, 316, J.SORT_SHELVES[i] + "  (" + keys[i] + ")", Color("ffe066"), 1, true)
	draw_rect(Rect2(170, 60, 300, 90), Color("fffaf0"))
	draw_rect(Rect2(170, 60, 12, 90), Color("e8364f"))
	Art.draw_text_centered(self, 326, 84, book, Color("1d1424"), 2)
	Art.draw_text_centered(self, 326, 118, "First letter: " + book.substr(0, 1), Color("8a3048"), 2)
	draw_rect(Rect2(170, 154, 300 * clampf(book_t / 5.0, 0.0, 1.0), 5), Color("ffe066"))
	Art.draw_text(self, Vector2(330, 8), "Book %d/12   Right %d" % [books_done + 1, score], Color("fffaf0"), 2)


# ------------------------------------------------------------------ brushing
func _process_brush(delta: float) -> void:
	time_left -= delta
	bug_t -= delta
	if bug_tooth < 0 and bug_t <= 0.0:
		bug_tooth = randi() % 4
		bug_t = maxf(0.75, 1.5 - brushed * 0.03)
	elif bug_tooth >= 0 and bug_t <= 0.0:
		bug_tooth = -1
		bug_t = 0.3
		Sfx.play("wrong")
		_flash("The bug got away!", Color("ff8f6a"))
	var dirs := ["left", "up", "right", "down"]
	for i in 4:
		if G.take(dirs[i]):
			if i == bug_tooth:
				brushed += 1
				bug_tooth = -1
				bug_t = randf_range(0.35, 0.7)
				Sfx.play("pour")
				_flash("SCRUB! (%d)" % brushed, Color("8fd8ff"))
			else:
				Sfx.play("blip")
	if time_left <= 0.0:
		ending = true
		t = 0.0


func _draw_brush() -> void:
	draw_rect(Rect2(0, 30, 640, 330), Color("ff8fa8"))
	draw_rect(Rect2(110, 90, 420, 200), Color("c84a6a"))
	var pos := [Vector2(170, 190), Vector2(320, 120), Vector2(470, 190), Vector2(320, 255)]
	var keys := ["LEFT", "UP", "RIGHT", "DOWN"]
	for i in 4:
		var p: Vector2 = pos[i]
		draw_rect(Rect2(p - Vector2(34, 26), Vector2(68, 52)), Color("fffaf0"))
		draw_rect(Rect2(p - Vector2(34, 26), Vector2(68, 6)), Color("ffffff"))
		Art.draw_text_centered(self, p.x, p.y + 30, keys[i], Color("1d1424"), 1)
		if i == bug_tooth:
			var wig := sin(t * 20.0) * 3.0
			draw_circle(p + Vector2(wig, 0), 13, Color("8ef04a"))
			draw_circle(p + Vector2(wig - 5, -4), 3, Color("fffaf0"))
			draw_circle(p + Vector2(wig + 5, -4), 3, Color("fffaf0"))
			draw_circle(p + Vector2(wig - 5, -4), 1.5, Color("1d1424"))
			draw_circle(p + Vector2(wig + 5, -4), 1.5, Color("1d1424"))
			draw_line(p + Vector2(wig - 6, 5), p + Vector2(wig + 6, 5), Color("1d1424"), 2)
	Art.draw_text(self, Vector2(330, 8), "Time %d   Brushed %d" % [int(ceilf(time_left)), brushed], Color("fffaf0"), 2)
	Art.draw_text_centered(self, 320, 330, "Press the arrow of the tooth with the Sugar Bug!", Color("1d1424"), 1)


# ------------------------------------------------------------------ fishing
func _process_fish(delta: float) -> void:
	fish_timer -= delta
	match fish_state:
		"wait":
			if G.take("ok"):
				fish_state = "miss"
				msg = "Too early! It swam away."
				msg_t = 1.5
				msg_col = Color("ff8f6a")
				Sfx.play("wrong")
				fish_timer = 1.2
			elif fish_timer <= 0.0:
				fish_state = "bite"
				fish_timer = float(params.get("window", 0.8))
				Sfx.play("pop")
		"bite":
			if G.take("ok"):
				fish_state = "caught"
				fish_result = int(params.get("fish", 0))
				Sfx.play("coin")
				fish_timer = 1.2
				msg = "GOT IT!"
				msg_t = 1.5
				msg_col = Color("8ef04a")
			elif fish_timer <= 0.0:
				fish_state = "miss"
				msg = "Too slow! It got away."
				msg_t = 1.5
				msg_col = Color("ff8f6a")
				Sfx.play("wrong")
				fish_timer = 1.2
		_:
			if fish_timer <= 0.0:
				ending = true
				t = 0.0


func _draw_fish() -> void:
	draw_rect(Rect2(0, 30, 640, 330), Color("4aa8e8"))
	for k in 8:
		var wy := 60.0 + k * 36.0
		draw_rect(Rect2(fmod(k * 90.0 + t * 20.0, 700.0) - 60, wy, 50, 3), Color("a8e0ff"))
	# dock + you
	draw_rect(Rect2(0, 250, 200, 110), Color("b07a4a"))
	for x in range(0, 200, 20):
		draw_rect(Rect2(x, 250, 2, 110), Color("7a4a2a"))
	var tx: Texture2D = Art.tex.get(G.player_look())
	if tx:
		draw_texture_rect(tx, Rect2(110, 186, 64, 64), false)
	# line + bobber
	var bob := Vector2(380, 200)
	if fish_state == "bite":
		bob.y += 10 + sin(t * 40.0) * 3
	else:
		bob.y += sin(t * 2.0) * 3
	draw_line(Vector2(170, 196), Vector2(260, 120), Color("8a5a3a"), 3.0)
	draw_line(Vector2(260, 120), bob, Color(1, 1, 1, 0.7), 1.5)
	draw_circle(bob, 8, Color("1d1424"))
	draw_circle(bob, 7, Color("ffffff"))
	draw_rect(Rect2(bob - Vector2(7, 7), Vector2(14, 7)), Color("e8364f"))
	if fish_state == "bite":
		Art.draw_text_centered(self, bob.x, bob.y - 50, "!", Color("ffe066"), 5, true)
	if fish_state == "caught":
		var f: Dictionary = X.FISH[fish_result]
		Art.draw_text_centered(self, 420, 250, f["name"], Color("ffe066"), 3, true)
	Art.draw_text_centered(self, 320, 330, "Wait for the bobber to dip... then press Z!", Color("1d1424"), 2)


# ------------------------------------------------------------------ draw
func _draw() -> void:
	if not active:
		return
	var bg := {"range": "3a2238", "rage": "2a1830", "lifeguard": "4aa8e8", "sort": "5a3a2a", "brush": "ff8fa8", "math": "2f5a3a", "spell": "2f5a3a", "gym": "c87a4a", "catch": "3a3a48", "chef": "fff0f0", "race": "6cc26a", "fish": "4aa8e8"}
	draw_rect(Rect2(0, 0, 640, 360), Color("#" + bg.get(mode, "2a1830")))
	draw_rect(Rect2(0, 0, 640, 30), Color(0.11, 0.08, 0.14, 0.9))
	Art.draw_text(self, Vector2(12, 8), title, Color("ffe066"), 2)
	match mode:
		"range":
			_draw_range()
		"rage":
			_draw_rage()
		"lifeguard":
			_draw_lifeguard()
		"sort":
			_draw_sort()
		"brush":
			_draw_brush()
		"race":
			_draw_race()
		"fish":
			_draw_fish()
		"math", "spell":
			_draw_quiz()
		"gym":
			_draw_gym()
		"catch":
			_draw_catch()
		"chef":
			_draw_chef()
	if touch_on() and mode != "chef" and mode != "race" and not ending:
		var y0 := 326.0 if mode == "sort" else 318.0
		draw_rect(Rect2(0, y0, 640, 360 - y0), Color(0.11, 0.08, 0.14, 0.92))
		Art.draw_text_centered(self, 320, y0 + 13, touch_hint(), Color("fffaf0"), 1)
	if msg_t > 0:
		var mc := msg_col
		mc.a = clamp(msg_t * 2.0, 0.0, 1.0)
		Art.draw_text_centered(self, 320, 200 if mode == "chef" else 60, msg, mc, 3, true)
	if ending:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.85))
		var line := ""
		match mode:
			"math", "spell":
				line = "You got %d / %d right!  Grade: %s" % [score, q_total, G.grade_letter(score, q_total)]
			"gym":
				line = "Hit %d times.  Grade: %s" % [hits, G.grade_letter(max(0, 6 - hits), 6)]
			"catch":
				line = "You caught %d candies!" % caught
			"chef":
				line = "Served %d dishes. Earned %d coins!" % [served, earned]
			"race":
				line = "WINNER: %s!" % E.RACERS[params.get("winner", 0)]["name"]
			"lifeguard":
				line = "You saved %d swimmers!" % saved
			"range":
				line = "You popped %d points of targets!" % score
			"rage":
				line = "You SMASHED %d things!" % smashed
			"sort":
				line = "You shelved %d / 12 books correctly!" % score
			"brush":
				line = "You brushed away %d Sugar Bugs!" % brushed
			"fish":
				line = ("You caught a %s!" % X.FISH[fish_result]["name"]) if fish_result >= 0 else "No fish this time."
		Art.draw_text_centered(self, 320, 130, "DONE!", Color("ffe066"), 4, true)
		Art.draw_text_centered(self, 320, 190, line, Color("fffaf0"), 2, true)
		Art.draw_text_centered(self, 320, 240, "Press Z", Color("a898c0"), 2)


func _draw_quiz() -> void:
	# chalkboard
	draw_rect(Rect2(40, 50, 560, 120), Color("7a4a2a"))
	draw_rect(Rect2(48, 58, 544, 104), Color("234a2e"))
	Art.draw_text(self, Vector2(60, 66), "Question %d of %d" % [q_num, q_total], Color(1, 1, 1, 0.6), 1)
	Art.draw_text_centered(self, 320, 98, q_text, Color("fffaf0"), 3)
	for i in q_opts.size():
		var r := Rect2(120, 190 + i * 50, 400, 40)
		var sel := i == q_sel
		draw_rect(r, Color("fffaf0") if sel else Color("1d1424"))
		draw_rect(r.grow(-3), Color("ff8fb0").darkened(0.4) if sel else Color("2a1830"))
		Art.draw_text_centered(self, 320, r.position.y + 10, str(q_opts[i]), Color("ffe066") if sel else Color("fffaf0"), 3)
	var f: float = clamp(q_timer / 7.0, 0.0, 1.0)
	draw_rect(Rect2(120, 340, 400 * f, 8), Color("ffe066"))
	Art.draw_text(self, Vector2(430, 8), "SCORE %d" % score, Color("8ef04a"), 2)


func _draw_gym() -> void:
	draw_rect(arena.grow(4), Color("fffaf0"))
	draw_rect(arena, Color("e0a070"))
	draw_line(Vector2(arena.get_center().x, arena.position.y), Vector2(arena.get_center().x, arena.end.y), Color(1, 1, 1, 0.5), 2)
	for b in balls:
		draw_circle(b["p"], 8, Color("1d1424"))
		draw_circle(b["p"], 7, b["col"])
		draw_circle(b["p"] + Vector2(-2, -2), 2, Color.WHITE)
	var tx: Texture2D = Art.tex.get(G.player_look())
	if tx:
		draw_texture_rect(tx, Rect2(soul - Vector2(12, 18), Vector2(24, 24)), false)
	Art.draw_text(self, Vector2(250, 8), "TIME %d" % int(ceil(time_left)), Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(430, 8), "HITS %d" % hits, Color("ff8f6a"), 2)
	Art.draw_text_centered(self, 320, 320, "Arrow keys to dodge the balls!", Color("1d1424"), 2)


func _draw_catch() -> void:
	# conveyor top
	draw_rect(Rect2(0, 30, 640, 14), Color("5a5a6a"))
	for x in range(0, 640, 20):
		draw_rect(Rect2(fmod(x + t * 40.0, 640.0), 32, 8, 10), Color("8a8a9a"))
	for d in drops:
		var p: Vector2 = d["p"]
		if d["bad"]:
			draw_circle(p, 9, Color("1d1424"))
			draw_circle(p, 8, Color("6a8a3a"))
			draw_circle(p + Vector2(-3, -2), 2, Color("3a5a1a"))
		else:
			draw_rect(Rect2(p - Vector2(12, 6), Vector2(24, 12)), Color("1d1424"))
			draw_rect(Rect2(p - Vector2(10, 5), Vector2(20, 10)), d["col"])
			draw_rect(Rect2(p - Vector2(16, 3), Vector2(4, 6)), d["col"].lightened(0.3))
			draw_rect(Rect2(p + Vector2(12, -3), Vector2(4, 6)), d["col"].lightened(0.3))
	# basket
	draw_rect(Rect2(basket_x - 40, 300, 80, 30), Color("1d1424"))
	draw_rect(Rect2(basket_x - 37, 303, 74, 24), Color("c8956a"))
	for x in range(-34, 34, 8):
		draw_rect(Rect2(basket_x + x, 303, 3, 24), Color("8a5a3a"))
	Art.draw_text(self, Vector2(250, 8), "TIME %d" % int(ceil(time_left)), Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(430, 8), "CAUGHT %d" % caught, Color("8ef04a"), 2)
	Art.draw_text_centered(self, 320, 342, "Catch candy! Avoid green Sour Lumps!", Color("a898c0"), 1)


func _draw_chef() -> void:
	# order ticket
	draw_rect(Rect2(30, 44, 260, 140), Color("1d1424"))
	draw_rect(Rect2(33, 47, 254, 134), Color("fffaf0"))
	Art.draw_text(self, Vector2(44, 56), "ORDER: " + dish, Color("1d1424"), 2)
	for i in order.size():
		var ing: Dictionary = INGR[order[i]]
		var p := Vector2(44 + (i % 6) * 40, 90)
		var done := i < plate.size()
		draw_rect(Rect2(p, Vector2(34, 34)), Color("#" + ing["col"]).darkened(0.5 if done else 0.0))
		Art.draw_text(self, p + Vector2(11, 10), ing["arrow"], Color("fffaf0"), 2, true)
	Art.draw_text(self, Vector2(44, 140), "Stack it, then cook it!", Color("8a5a3a"), 1)
	# plate stack
	draw_rect(Rect2(360, 250, 160, 12), Color("c8c8d8"))
	for i in plate.size():
		var ing2: Dictionary = INGR[plate[i]]
		draw_rect(Rect2(380, 238 - i * 14, 120, 12), Color("#" + ing2["col"]))
	# cook bar
	if cooking:
		var r := Rect2(320, 80, 280, 30)
		draw_rect(r, Color("2a1a34"))
		draw_rect(Rect2(r.position.x + r.size.x * 0.375, r.position.y, r.size.x * 0.25, r.size.y), Color("8ef04a"))
		var cx: float = r.position.x + clamp(cook_x, 0.0, 1.0) * r.size.x
		draw_rect(Rect2(cx - 3, r.position.y - 5, 6, r.size.y + 10), Color("ffffff"))
		Art.draw_text(self, Vector2(320, 120), "Press Z in the green to cook!", Color("1d1424"), 2)
	# key guide
	for i in 4:
		var f: Dictionary = INGR[i]
		var gp := Vector2(30 + i * 75, 300)
		draw_rect(Rect2(gp, Vector2(70, 40)), Color("1d1424"))
		draw_rect(Rect2(gp + Vector2(3, 3), Vector2(24, 34)), Color("#" + f["col"]))
		Art.draw_text(self, gp + Vector2(9, 14), f["arrow"], Color("fffaf0"), 2)
		Art.draw_text(self, gp + Vector2(30, 16), f["name"], Color("fffaf0"), 1)
	Art.draw_text(self, Vector2(250, 8), "TIME %d" % int(ceil(time_left)), Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(430, 8), "EARNED ©%d" % earned, Color("8ef04a"), 2)


# ------------------------------------------------------------------ v1.4 touch mini games
## Mobile settings > Touch mini games: tap and drag right on the game instead of using the D-pad.
var tfinger := Vector2(-1, -1)   # where the finger is now (game px), or (-1,-1)
var tlast := Vector2.ZERO


func touch_on() -> bool:
	return active and Opt.touch_minis and Touch.active


func touch_press(gp: Vector2) -> void:
	tfinger = gp
	tlast = gp
	if ending:
		if t > 0.5:
			G.inject["ok"] = true
		return
	match mode:
		"math", "spell":
			for i in q_opts.size():
				if Rect2(120, 190 + i * 50, 400, 40).grow(4).has_point(gp):
					q_sel = i
					G.inject["ok"] = true
		"chef":
			if cooking:
				G.inject["ok"] = true
				return
			for k in 4:
				if Rect2(30 + k * 75, 300, 70, 40).grow(5).has_point(gp):
					G.inject[INGR[k]["act"]] = true
		"lifeguard":
			ring = gp.clamp(Vector2(30, 70), Vector2(610, 300))
			G.inject["ok"] = true
		"sort":
			if gp.y > 150:
				G.inject[["left", "up", "right"][clampi(int((gp.x - 25.0) / 190.0), 0, 2)]] = true
		"brush":
			var pos := [Vector2(170, 190), Vector2(320, 120), Vector2(470, 190), Vector2(320, 255)]
			var best := -1
			var bd := 70.0
			for i in 4:
				var d: float = (pos[i] as Vector2).distance_to(gp)
				if d < bd:
					bd = d
					best = i
			if best >= 0:
				G.inject[["left", "up", "right", "down"][best]] = true
		"range":
			cross = gp.clamp(Vector2(30, 70), Vector2(610, 280))
			G.inject["ok"] = true
		"rage":
			var best2 := -1
			var bd2 := 56.0
			for i in slots.size():
				var d2: float = (slots[i]["p"] as Vector2).distance_to(gp)
				if d2 < bd2:
					bd2 = d2
					best2 = i
			if best2 >= 0:
				slot_sel = best2
				G.inject["ok"] = true
		"fish":
			G.inject["ok"] = true


func touch_drag(gp: Vector2) -> void:
	if tfinger.x < 0:
		return
	var dv := gp - tlast
	tlast = gp
	tfinger = gp
	if ending:
		return
	match mode:
		"gym":   # drag anywhere: you move the same way (your finger never covers you)
			soul = (soul + dv * 1.2).clamp(arena.position + Vector2(6, 6), arena.end - Vector2(6, 6))
		"catch":
			basket_x = clampf(basket_x + dv.x * 1.3, 60, 580)


func touch_release() -> void:
	tfinger = Vector2(-1, -1)


## Hints for the bottom of the screen when Touch mini games is on.
func touch_hint() -> String:
	match mode:
		"math", "spell": return "Tap the right answer!"
		"gym": return "Drag anywhere to dodge the balls!"
		"catch": return "Drag left and right to move the basket!"
		"chef": return "Tap the ingredients in order, then tap to cook in the green!"
		"lifeguard": return "Tap swimmers to save them. Not the beach balls!"
		"sort": return "Tap the right shelf!"
		"brush": return "Tap the tooth with the Sugar Bug!"
		"range": return "Tap targets to shoot! Gummies +1, GOLD +3, SOUR -2!"
		"rage": return "Tap things to SMASH them! Fast = combos!"
		"fish": return "Wait for the bobber to dip... then tap!"
	return ""
