extends Node2D
## Kart Grand Prix: drivable top-down kart races at the Sugar Speedway.
## Controls: UP gas, DOWN brake, LEFT/RIGHT steer, Z use item, X Sugar Boost.
## Your real kart upgrades matter: Speed = top speed, Armor = bump/spin resistance,
## Gas Tank = how many Sugar Boosts you get per race.

signal _done(res)

const CUPS := [
	{"id": "gumdrop", "name": "Gumdrop Cup", "fee": 50, "tracks": [0, 1, 2], "ai": 114.0,
		"prize": [400, 200, 100], "need": "", "tip": "Easy. Any kart can win this one!"},
	{"id": "sprinkle", "name": "Sprinkle Cup", "fee": 250, "tracks": [2, 3, 1], "ai": 146.0,
		"prize": [2000, 1000, 500], "need": "gumdrop", "tip": "Medium. Speed level 2+ helps a lot."},
	{"id": "grumble", "name": "Grumble Cup", "fee": 1000, "tracks": [3, 4, 0], "ai": 178.0,
		"prize": [10000, 5000, 2500], "need": "sprinkle", "tip": "HARD. Bring Speed 3+ and a big Gas Tank."},
]
const POINTS := [10, 8, 6, 5, 4, 3, 2]
const PLACE := ["1st", "2nd", "3rd", "4th", "5th", "6th", "7th"]
const TRACKS := [
	{"name": "Gumdrop Loop", "laps": 3, "theme": "grass",
		"pts": [[300, 300], [1300, 300], [1520, 600], [1300, 900], [300, 900], [90, 600]]},
	{"name": "Frosting Circuit", "laps": 3, "theme": "frosting",
		"pts": [[300, 250], [900, 190], [1420, 360], [1460, 820], [1100, 1020], [820, 720], [520, 1020], [200, 800]]},
	{"name": "Licorice Twist", "laps": 3, "theme": "licorice",
		"pts": [[200, 200], [700, 150], [900, 500], [1300, 250], [1720, 400], [1620, 900], [1120, 1120], [820, 860], [420, 1120], [150, 720]]},
	{"name": "Chocolate Canyon", "laps": 3, "theme": "choco",
		"pts": [[300, 300], [820, 200], [1240, 450], [1020, 760], [1420, 1000], [920, 1270], [400, 1120], [640, 720], [200, 600]]},
	{"name": "Peppermint Peak", "laps": 2, "theme": "mint",
		"pts": [[250, 250], [900, 150], [1500, 250], [1820, 600], [1500, 820], [1000, 660], [700, 920], [1100, 1160], [1720, 1200], [1520, 1520], [600, 1520], [190, 1110], [450, 700]]},
]
const THEMES := {
	"grass": {"g1": "6cc26a", "g2": "64b862", "road": "8a8098", "curb": "e8364f", "curb2": "fffaf0", "decor": ["gumdrop", "lolly", "tree"]},
	"frosting": {"g1": "ffc8dc", "g2": "ffbcd4", "road": "9a7a8a", "curb": "4aa8ff", "curb2": "fffaf0", "decor": ["cupcake", "lolly", "sprinkle"]},
	"licorice": {"g1": "4a2a5a", "g2": "432552", "road": "746882", "curb": "d8283c", "curb2": "1d1424", "decor": ["swirl", "gumdrop", "lolly"]},
	"choco": {"g1": "8a5a3a", "g2": "805334", "road": "b8987a", "curb": "fff0e0", "curb2": "5a3420", "decor": ["rock", "swirl", "tree"]},
	"mint": {"g1": "eef6ff", "g2": "e2eef8", "road": "7a8aa0", "curb": "e8364f", "curb2": "fffaf0", "decor": ["cane", "tree", "gumdrop"]},
}
const HW := 38.0          # half track width
const RACER_TEX := ["gummy", "licorice", "taffy", "jock", "marsh", "sour"]
const ITEM_NAMES := {"rush": "SUGAR RUSH", "jaw": "JAWBREAKER", "taffy": "TAFFY PUDDLE"}

var active := false
var state := ""          # count, race, post, results, table
var t := 0.0
var st_t := 0.0
var race_t := 0.0
var track := 0
var cup := -1
var trial := false
var autopilot := false   # tests: the player drives itself
var pts := PackedVector2Array()
var dirs := PackedVector2Array()
var nrm := PackedVector2Array()
var seglen := PackedFloat32Array()
var n := 0
var laps := 3
var karts: Array = []
var me := 0              # index into karts of the player
var finish_order: Array = []
var boxes: Array = []
var pads: Array = []
var puddles: Array = []
var taffies: Array = []
var jaws: Array = []
var decor: Array = []
var cam := Vector2.ZERO
var msg := ""
var msg_t := 0.0
var msg_col := Color.WHITE
var sugar := 0
var bump_cd := 0.0
var theme: Dictionary = {}
var mm_rect := Rect2()
var mm_scale := 1.0
var mm_min := Vector2.ZERO
var table_rows: Array = []
var table_title := ""
var result := {}
var race_log: Array = []   # debug: [track, place, time]


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


# ================================================================== track building
func build_track(i: int) -> void:
	track = i
	var tr: Dictionary = TRACKS[i]
	laps = tr["laps"]
	theme = THEMES[tr["theme"]]
	var cp: Array = []
	for p in tr["pts"]:
		cp.append(Vector2(p[0], p[1]))
	pts = PackedVector2Array()
	var m := cp.size()
	for k in m:
		var p0: Vector2 = cp[(k - 1 + m) % m]
		var p1: Vector2 = cp[k]
		var p2: Vector2 = cp[(k + 1) % m]
		var p3: Vector2 = cp[(k + 2) % m]
		var steps := maxi(4, int(ceilf(p1.distance_to(p2) / 26.0)))
		for s in steps:
			var u := float(s) / steps
			var u2 := u * u
			var u3 := u2 * u
			pts.append(0.5 * ((2.0 * p1) + (-p0 + p2) * u + (2.0 * p0 - 5.0 * p1 + 4.0 * p2 - p3) * u2 + (-p0 + 3.0 * p1 - 3.0 * p2 + p3) * u3))
	n = pts.size()
	dirs.resize(n)
	nrm.resize(n)
	seglen.resize(n)
	for k in n:
		var d := pts[(k + 1) % n] - pts[k]
		seglen[k] = d.length()
		dirs[k] = d.normalized()
	for k in n:
		var avg := (dirs[k] + dirs[(k - 1 + n) % n]).normalized()
		nrm[k] = Vector2(-avg.y, avg.x)
	# boost pads, item boxes, hazards
	var rng := RandomNumberGenerator.new()
	rng.seed = 7919 * (i + 1)
	pads = []
	for f in [0.28, 0.66]:
		var k := int(n * f) + rng.randi_range(-3, 3)
		pads.append({"i": k, "off": rng.randf_range(-0.45, 0.45) * HW})
	boxes = []
	for f in [0.14, 0.5, 0.82]:
		var k := int(n * f)
		for o in [-0.55, 0.0, 0.55]:
			boxes.append({"p": pts[k] + nrm[k] * o * HW, "cd": 0.0})
	puddles = []
	if tr["theme"] == "choco":
		for k in 7:
			var j := int(n * (0.08 + k * 0.13)) % n
			puddles.append({"p": pts[j] + nrm[j] * rng.randf_range(-0.6, 0.6) * HW, "r": rng.randf_range(14, 20)})
	# scenery away from the road
	decor = []
	var lo := Vector2(1e9, 1e9)
	var hi := Vector2(-1e9, -1e9)
	for p in pts:
		lo = Vector2(minf(lo.x, p.x), minf(lo.y, p.y))
		hi = Vector2(maxf(hi.x, p.x), maxf(hi.y, p.y))
	var tries := 0
	while decor.size() < 150 and tries < 3000:
		tries += 1
		var p := Vector2(rng.randf_range(lo.x - 260, hi.x + 260), rng.randf_range(lo.y - 200, hi.y + 200))
		if _dist_to_track(p) > HW + 26:
			var kinds: Array = theme["decor"]
			decor.append({"p": p, "k": kinds[rng.randi() % kinds.size()], "s": rng.randf_range(0.8, 1.4), "c": rng.randi() % 5})
	# minimap
	mm_min = lo
	var sz := hi - lo
	mm_scale = minf(110.0 / sz.x, 80.0 / sz.y)
	mm_rect = Rect2(640 - 12 - sz.x * mm_scale - 8, 360 - 12 - sz.y * mm_scale - 8, sz.x * mm_scale + 8, sz.y * mm_scale + 8)


func _dist_to_track(p: Vector2) -> float:
	var best := 1e9
	for k in n:
		best = minf(best, _seg_dist(p, k))
	return best


func _seg_dist(p: Vector2, k: int) -> float:
	var a := pts[k]
	var b := pts[(k + 1) % n]
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))


## Smallest gap between two far-apart parts of the track (tests: must be > 2*HW).
func track_clearance(i: int) -> float:
	build_track(i)
	var best := 1e9
	for a in n:
		for b in n:
			var di := absi(a - b)
			di = mini(di, n - di)
			if di * 26.0 > HW * 5.0:
				best = minf(best, pts[a].distance_to(pts[b]))
	return best


func track_point(prog: float, off: float) -> Vector2:
	var k := int(floorf(prog)) % n
	if k < 0:
		k += n
	var f := prog - floorf(prog)
	var p := pts[k].lerp(pts[(k + 1) % n], f)
	return p + nrm[k] * off


# ================================================================== race setup
func _make_kart(id: int, name: String, col: Color, look: String, maxv: float) -> Dictionary:
	return {"id": id, "name": name, "col": col, "look": look, "max": maxv, "pos": Vector2.ZERO, "ang": 0.0,
		"spd": 0.0, "lap": 0, "idx": 0, "frac": 0.0, "off": 0.0, "prog": 0.0, "half": true, "done": false,
		"time": 0.0, "lap_t": 0.0, "best": 0.0, "spin": 0.0, "spin_vis": 0.0, "boost": 0.0, "item": "",
		"item_t": 0.0, "lane": 0.0, "slow": 0.0, "ai": id != 6}


func player_top_speed() -> float:
	var mult := 1.0
	if bool(G.car.get("owned", false)):
		mult = clampf(float(G.CAR_MODELS[G.car_model()]["spd"]), 0.9, 1.2)   # fancy cars help a little
	return (120.0 + 30.0 * float(_lvl("speed"))) * mult


func _lvl(stat: String) -> int:
	if not bool(G.car.get("owned", false)):
		return 1
	return clampi(int(G.car.get(stat, 1)), 1, 4)


func _resist() -> float:
	return 1.25 - 0.17 * float(_lvl("armor"))   # 1.08 .. 0.57


func racer_name(i: int) -> String:
	if i == 4 and cup == 2 and G.flag("boss_done"):
		return "General Grumblecane"
	return E.RACERS[i]["name"]


func _setup_race(grid: Array) -> void:
	karts = []
	var c: Dictionary = CUPS[maxi(cup, 0)]
	for i in E.RACERS.size():
		var r: Dictionary = E.RACERS[i]
		var look: String = RACER_TEX[i]
		var col := Color("#" + str(r["col"]))
		if racer_name(i) == "General Grumblecane":
			look = "boss"
			col = Color("e8364f")
		var k := _make_kart(i, racer_name(i), col, look, float(c["ai"]) * float(r["spd"]) * randf_range(0.98, 1.02))
		k["lane"] = randf_range(-0.5, 0.5)
		karts.append(k)
	var pc: Array = ["", "e8364f", "ff9a2a", "4a8aff", "ffd030"]
	var my_col := Color("#" + str(pc[_lvl("armor")]))
	if bool(G.car.get("owned", false)) and G.car_model() != "kart":
		my_col = Color("#" + str(G.CAR_MODELS[G.car_model()]["col"]))
	karts.append(_make_kart(6, G.player_name, my_col, G.player_look() if G.age > 0 else "player", player_top_speed()))
	me = 6
	if trial:
		karts = [karts[6]]
		me = 0
		grid = [6]
	# grid: two columns behind the start line, front first
	for gi in grid.size():
		var kid: int = grid[gi]
		var k: Dictionary = karts[me] if trial else karts[kid]
		var back := 2.0 + gi * 1.15
		var prog := float(n) - back
		var off := (-0.42 if gi % 2 == 0 else 0.42) * HW
		k["pos"] = track_point(prog, off)
		k["idx"] = int(floorf(prog)) % n
		k["frac"] = prog - floorf(prog)
		k["ang"] = dirs[k["idx"]].angle()
		k["prog"] = prog
	finish_order = []
	taffies = []
	jaws = []
	for b in boxes:
		b["cd"] = 0.0
	sugar = _lvl("tank")
	cam = karts[me]["pos"]
	race_t = 0.0
	msg = ""
	msg_t = 0.0


## Runs one race. Returns {"order": [kart ids], "place": 1.., "time": s, "best": s}.
func run_race(track_i: int, cup_i: int, grid: Array, is_trial: bool = false) -> Dictionary:
	cup = cup_i
	trial = is_trial
	build_track(track_i)
	_setup_race(grid)
	active = true
	visible = true
	state = "count"
	st_t = 0.0
	t = 0.0
	G.clear_input()
	var r = await _done
	return r


func show_table(title: String, rows: Array) -> void:
	table_title = title
	table_rows = rows
	state = "table"
	st_t = 0.0
	active = true
	visible = true
	G.clear_input()
	await _done


func close() -> void:
	active = false
	visible = false
	state = ""


# ================================================================== simulation
func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	st_t += delta
	msg_t = maxf(0.0, msg_t - delta)
	bump_cd = maxf(0.0, bump_cd - delta)
	queue_redraw()
	match state:
		"count":
			var before := int(ceilf(3.0 - (st_t - delta)))
			var now := int(ceilf(3.0 - st_t))
			if now != before and now >= 1 and now <= 3:
				Sfx.play("blip")
			if st_t >= 3.0 and race_t == 0.0:
				Sfx.play("select")
				_flash("GO!", Color("8ef04a"))
				state = "race"
				race_t = 0.0001
			_follow_cam(delta)
		"race", "post":
			race_t += delta
			_sim(delta)
			_follow_cam(delta)
			if state == "race" and bool(karts[me]["done"]):
				state = "post"
				st_t = 0.0
			if state == "post":
				var all_done := true
				for k in karts:
					if not bool(k["done"]):
						all_done = false
				if all_done or st_t > 9.0:
					_finish_results()
			elif race_t > 360.0:
				_finish_results()
		"results":
			if st_t > 0.8 and G.take("ok"):
				close()
				_done.emit(result)
		"table":
			if st_t > 0.6 and G.take("ok"):
				close()
				_done.emit({})


func _follow_cam(delta: float) -> void:
	var k: Dictionary = karts[me]
	var target: Vector2 = k["pos"] + Vector2.from_angle(float(k["ang"])) * clampf(float(k["spd"]) * 0.35, 0.0, 60.0)
	cam = cam.lerp(target, clampf(delta * 6.0, 0.0, 1.0))


func _flash(m: String, c: Color) -> void:
	msg = m
	msg_t = 1.4
	msg_col = c


func _sim(delta: float) -> void:
	var pk: Dictionary = karts[me]
	# player input
	if not bool(pk["done"]) and not autopilot:
		if G.take("ok"):
			_use_item(pk)
		if G.take("cancel"):
			if sugar > 0 and float(pk["spin"]) <= 0.0:
				sugar -= 1
				pk["boost"] = 1.4
				Sfx.play("jump")
				_flash("SUGAR BOOST!", Color("ff9ad0"))
			elif sugar <= 0:
				_flash("No Sugar Boosts left!", Color("a898c0"))
	elif autopilot and not bool(pk["done"]):
		_ai_items(pk, delta)
		if int(pk["lap"]) == laps and sugar > 0 and float(pk["boost"]) <= 0.0 and float(pk["spin"]) <= 0.0:
			sugar -= 1
			pk["boost"] = 1.4
	for k in karts:
		_drive(k, delta)
	_collide()
	_update_boxes(delta)
	_update_jaws(delta)
	for tf in taffies.duplicate():
		tf["life"] -= delta
		if float(tf["life"]) <= 0.0:
			taffies.erase(tf)
	# ranking for item luck / rubber band
	if not trial:
		var order := karts.duplicate()
		order.sort_custom(func(a, b): return _rank_key(a) > _rank_key(b))
		for i in order.size():
			order[i]["place"] = i


func _rank_key(k: Dictionary) -> float:
	if bool(k["done"]):
		return 1e9 - float(k["time"])
	return float(k["prog"])


func _drive(k: Dictionary, delta: float) -> void:
	var steer := 0.0
	var gas := false
	var brake := false
	var controlled := bool(k["ai"]) or autopilot or bool(k["done"])
	if controlled:
		var look_ahead := 4.0 + clampf(float(k["spd"]) / 60.0, 0.0, 3.0)
		var lane := float(k["lane"]) + sin(t * 0.7 + float(k["id"])) * 0.15
		if bool(k["ai"]) and not puddles.is_empty():
			for pd in puddles:
				if (pd["p"] as Vector2).distance_to(k["pos"]) < 90.0:
					lane = -0.6 if (track_point(float(k["prog"]) + look_ahead, 0.0).direction_to(pd["p"]).dot(nrm[int(k["idx"])]) > 0.0) else 0.6
		var target := track_point(float(k["prog"]) + look_ahead, lane * HW * 0.6)
		var want := ((target - (k["pos"] as Vector2)) as Vector2).angle()
		var diff := wrapf(want - float(k["ang"]), -PI, PI)
		steer = clampf(diff * 2.6, -1.0, 1.0)
		gas = absf(diff) < 1.1
		brake = absf(diff) > 1.6
		if bool(k["ai"]) and not bool(k["done"]):
			_ai_items(k, delta)
	else:
		if G.held("left"):
			steer -= 1.0
		if G.held("right"):
			steer += 1.0
		gas = G.held("up")
		brake = G.held("down")
	# top speed this frame
	var maxv := float(k["max"])
	if bool(k["done"]):
		maxv *= 0.6
	elif bool(k["ai"]) and not trial:
		var gap := float(k["prog"]) - float(karts[me]["prog"])
		if gap < -n * 0.25:
			maxv *= 1.07
		elif gap > n * 0.35:
			maxv *= 0.95
	var offroad := absf(float(k["off"])) > HW + 2.0
	if offroad:
		maxv *= 0.5
	if float(k["slow"]) > 0.0:
		maxv *= 0.45
	k["slow"] = maxf(0.0, float(k["slow"]) - delta)
	var spd := float(k["spd"])
	if float(k["boost"]) > 0.0:
		k["boost"] = float(k["boost"]) - delta
		maxv *= 1.45
		spd = move_toward(spd, maxv, 600.0 * delta)
	elif float(k["spin"]) > 0.0:
		k["spin"] = float(k["spin"]) - delta
		k["spin_vis"] = float(k["spin_vis"]) + delta * 14.0
		spd = move_toward(spd, 0.0, 260.0 * delta)
		steer = 0.0
	elif gas:
		spd = move_toward(spd, maxv, (210.0 if spd < maxv else 260.0) * delta)
	elif brake:
		spd = move_toward(spd, -50.0, 330.0 * delta)
	else:
		spd = move_toward(spd, 0.0, 90.0 * delta)
	if spd > maxv and float(k["boost"]) <= 0.0:
		spd = move_toward(spd, maxv, 260.0 * delta)
	if float(k["spin"]) <= 0.0:
		k["spin_vis"] = 0.0
	var grip := clampf(absf(spd) / 70.0, 0.0, 1.0) * signf(spd if spd != 0.0 else 1.0)
	k["ang"] = float(k["ang"]) + steer * 2.7 * grip * delta
	k["spd"] = spd
	var p: Vector2 = k["pos"] + Vector2.from_angle(float(k["ang"])) * spd * delta
	k["pos"] = p
	_track_progress(k)
	# candy fence: never get lost in the grass
	var lim := HW * 2.3
	if absf(float(k["off"])) > lim:
		var base := track_point(float(k["idx"]) + float(k["frac"]), 0.0)
		var nn: Vector2 = nrm[int(k["idx"])]
		k["pos"] = base + nn * signf(float(k["off"])) * lim
		k["spd"] = float(k["spd"]) * 0.9
		k["off"] = signf(float(k["off"])) * lim
	# hazards
	for pd in puddles:
		if (pd["p"] as Vector2).distance_to(k["pos"]) < float(pd["r"]):
			if float(k["slow"]) <= 0.0 and k == karts[me]:
				_flash("Chocolate puddle! Sticky!", Color("c8954a"))
			k["slow"] = 0.4
	for tf in taffies.duplicate():
		if (tf["p"] as Vector2).distance_to(k["pos"]) < 15.0 and (tf["owner"] != k["id"] or float(tf["life"]) < 23.0):
			taffies.erase(tf)
			_spin(k, 0.9, "Stuck in TAFFY!")
	for pd in pads:
		var pp := track_point(float(pd["i"]), float(pd["off"]))
		if pp.distance_to(k["pos"]) < 20.0 and float(k["boost"]) < 0.5:
			k["boost"] = 0.9
			if k == karts[me]:
				Sfx.play("select")


func _track_progress(k: Dictionary) -> void:
	var p: Vector2 = k["pos"]
	var prev := int(k["idx"])
	var best := 1e9
	var bi := prev
	for j in range(prev - 6, prev + 12):
		var jj := (j % n + n) % n
		var d := _seg_dist(p, jj)
		if d < best:
			best = d
			bi = jj
	var a := pts[bi]
	var dv: Vector2 = dirs[bi]
	var f := clampf((p - a).dot(dv) / maxf(seglen[bi], 0.001), 0.0, 1.0)
	var side := signf((p - a).dot(Vector2(-dv.y, dv.x)))
	k["off"] = best * (side if side != 0.0 else 1.0)
	k["idx"] = bi
	k["frac"] = f
	# lap counting
	if bi > n * 0.4 and bi < n * 0.6:
		k["half"] = true
	if prev > n * 0.7 and bi < n * 0.3:
		if bool(k["half"]):
			k["lap"] = int(k["lap"]) + 1
			k["half"] = false
			_on_lap(k)
	elif prev < n * 0.3 and bi > n * 0.7:
		k["lap"] = int(k["lap"]) - 1
		k["half"] = true
	k["prog"] = float(int(k["lap"]) * n + bi) + f


func _on_lap(k: Dictionary) -> void:
	var lap := int(k["lap"])
	if lap >= 2:
		var lt := race_t - float(k["lap_t"])
		if float(k["best"]) <= 0.0 or lt < float(k["best"]):
			k["best"] = lt
	k["lap_t"] = race_t
	if lap > laps and not bool(k["done"]):
		k["done"] = true
		k["time"] = race_t
		finish_order.append(k["id"])
		if k == karts[me]:
			var pl := finish_order.size()
			if trial:
				_flash("FINISH!", Color("ffe066"))
			else:
				_flash("FINISH!  %s PLACE!" % PLACE[pl - 1], Color("ffe066") if pl <= 3 else Color("fffaf0"))
			Sfx.play("level" if pl <= 3 or trial else "back")
	elif k == karts[me] and lap >= 1:
		if lap == laps:
			_flash("FINAL LAP!", Color("ff9ad0"))
			Sfx.play("coin")
		elif lap > 1:
			_flash("LAP %d" % lap, Color("fffaf0"))


func _spin(k: Dictionary, sec: float, why: String) -> void:
	if float(k["boost"]) > 0.3 and why != "BONK! Jawbreaker!":
		return
	var s := sec * (_resist() if k == karts[me] else 0.85)
	k["spin"] = maxf(float(k["spin"]), s)
	k["boost"] = 0.0
	if k == karts[me]:
		Sfx.play("crash")
		_flash(why, Color("ff8f6a"))


func _collide() -> void:
	for a in karts.size():
		for b in range(a + 1, karts.size()):
			var ka: Dictionary = karts[a]
			var kb: Dictionary = karts[b]
			var d: Vector2 = kb["pos"] - ka["pos"]
			var dist := d.length()
			if dist < 17.0 and dist > 0.01:
				var push := (17.0 - dist) * 0.5
				var nd := d / dist
				var wa := 1.0
				var wb := 1.0
				if a == me:
					wa = _resist()
				if b == me:
					wb = _resist()
				ka["pos"] = (ka["pos"] as Vector2) - nd * push * wa
				kb["pos"] = (kb["pos"] as Vector2) + nd * push * wb
				ka["spd"] = float(ka["spd"]) * (1.0 - 0.04 * wa)
				kb["spd"] = float(kb["spd"]) * (1.0 - 0.04 * wb)
				if (a == me or b == me) and bump_cd <= 0.0:
					bump_cd = 0.5
					Sfx.play("bonk", 1.4)


func _update_boxes(delta: float) -> void:
	for b in boxes:
		if float(b["cd"]) > 0.0:
			b["cd"] = float(b["cd"]) - delta
			continue
		for k in karts:
			if str(k["item"]) == "" and not bool(k["done"]) and (b["p"] as Vector2).distance_to(k["pos"]) < 16.0:
				b["cd"] = 3.0
				k["item"] = _roll_item(k)
				k["item_t"] = randf_range(0.6, 3.0)
				if k == karts[me]:
					Sfx.play("coin")
					_flash("Got: %s!  (Press Z)" % ITEM_NAMES[k["item"]], Color("7fd8ff"))
				break


func _roll_item(k: Dictionary) -> String:
	if trial:
		return "rush"
	var place := int(k.get("place", 3))
	var r := randf()
	if place >= 4:
		return "rush" if r < 0.55 else ("jaw" if r < 0.85 else "taffy")
	if place == 0:
		return "taffy" if r < 0.55 else ("jaw" if r < 0.8 else "rush")
	return "jaw" if r < 0.4 else ("rush" if r < 0.7 else "taffy")


func _ai_items(k: Dictionary, delta: float) -> void:
	if str(k["item"]) == "":
		return
	k["item_t"] = float(k["item_t"]) - delta
	if float(k["item_t"]) > 0.0:
		return
	var it := str(k["item"])
	if it == "taffy":
		var behind := false
		for o in karts:
			var g := float(k["prog"]) - float(o["prog"])
			if o != k and g > 0.5 and g < 6.0:
				behind = true
		if not behind and float(k["item_t"]) > -4.0:
			return
	_use_item(k)


func _use_item(k: Dictionary) -> void:
	var it := str(k["item"])
	if it == "":
		return
	k["item"] = ""
	var mine: bool = k == karts[me]
	match it:
		"rush":
			k["boost"] = 1.6
			if mine:
				Sfx.play("jump")
				_flash("SUGAR RUSH!", Color("ff9ad0"))
		"jaw":
			jaws.append({"prog": float(k["prog"]) + 1.0, "off": clampf(float(k["off"]), -HW * 0.8, HW * 0.8), "owner": k["id"], "life": 4.0})
			if mine:
				Sfx.play("shot")
		"taffy":
			var back := Vector2.from_angle(float(k["ang"])) * -18.0
			taffies.append({"p": (k["pos"] as Vector2) + back, "owner": k["id"], "life": 25.0})
			if mine:
				Sfx.play("pop")


func _update_jaws(delta: float) -> void:
	for j in jaws.duplicate():
		var k := int(floorf(float(j["prog"]))) % n
		j["prog"] = float(j["prog"]) + 430.0 * delta / maxf(seglen[(k + n) % n], 1.0)
		j["life"] = float(j["life"]) - delta
		var p := track_point(float(j["prog"]), float(j["off"]))
		j["p"] = p
		var hit := false
		for kk in karts:
			if kk["id"] != j["owner"] and not bool(kk["done"]) and (kk["pos"] as Vector2).distance_to(p) < 16.0:
				_spin(kk, 1.1, "BONK! Jawbreaker!")
				if j["owner"] == karts[me]["id"] and kk != karts[me]:
					_flash("Bonked %s!" % kk["name"], Color("8ef04a"))
				hit = true
				break
		if hit or float(j["life"]) <= 0.0:
			jaws.erase(j)


func _finish_results() -> void:
	var order: Array = finish_order.duplicate()
	var rest := []
	for k in karts:
		if not order.has(k["id"]):
			rest.append(k)
	rest.sort_custom(func(a, b): return float(a["prog"]) > float(b["prog"]))
	for k in rest:
		order.append(k["id"])
	var pk: Dictionary = karts[me]
	result = {"order": order, "place": order.find(6) + 1, "time": float(pk["time"]) if bool(pk["done"]) else -1.0,
		"best": float(pk["best"]), "track": track}
	state = "results"
	st_t = 0.0
	race_log.append([track, result["place"], snappedf(float(result["time"]), 0.1)])
	if race_log.size() > 20:
		race_log.pop_front()


static func fmt_time(s: float) -> String:
	if s <= 0.0:
		return "--:--.-"
	return "%d:%04.1f" % [int(s / 60.0), fmod(s, 60.0)]


# ================================================================== drawing
func _w(p: Vector2) -> Vector2:
	return p - cam + Vector2(320, 190)


func _draw() -> void:
	if not active:
		return
	if state == "table":
		_draw_table()
		return
	_draw_ground()
	_draw_track()
	for d in decor:
		var sp := _w(d["p"])
		if sp.x > -40 and sp.x < 680 and sp.y > -60 and sp.y < 400:
			_draw_decor(sp, str(d["k"]), float(d["s"]), int(d["c"]))
	# karts (y-sorted)
	var order := karts.duplicate()
	order.sort_custom(func(a, b): return (a["pos"] as Vector2).y < (b["pos"] as Vector2).y)
	for k in order:
		_draw_kart(k)
	_draw_hud()
	if state == "results":
		_draw_results()


func _draw_ground() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("#" + str(theme["g1"])))
	var g2 := Color("#" + str(theme["g2"]))
	var o := _w(Vector2.ZERO)
	var x0 := int(floorf(-o.x / 64.0)) - 1
	var y0 := int(floorf(-o.y / 64.0)) - 1
	for gy in range(y0, y0 + 8):
		for gx in range(x0, x0 + 12):
			if (gx + gy) % 2 == 0:
				draw_rect(Rect2(o + Vector2(gx * 64, gy * 64), Vector2(64, 64)), g2)


func _draw_track() -> void:
	var screen := PackedVector2Array()
	for p in pts:
		screen.append(_w(p))
	screen.append(screen[0])
	var curb := Color("#" + str(theme["curb"]))
	var curb2 := Color("#" + str(theme["curb2"]))
	var road := Color("#" + str(theme["road"]))
	var view := Rect2(-80, -80, 800, 520)
	draw_polyline(screen, curb, (HW + 6.0) * 2.0)
	for k in n:
		if view.has_point(screen[k]):
			draw_circle(screen[k], HW + 6.0, curb)
	for k in n:
		if k % 2 == 0 and view.has_point(screen[k]):
			for sgn in [-1.0, 1.0]:
				draw_line(screen[k] + nrm[k] * sgn * (HW + 3.0), screen[k + 1] + nrm[(k + 1) % n] * sgn * (HW + 3.0), curb2, 6.0)
	draw_polyline(screen, road, HW * 2.0)
	for k in n:
		if view.has_point(screen[k]):
			draw_circle(screen[k], HW, road)
	for k in n:
		if k % 3 == 0 and view.has_point(screen[k]):
			draw_line(screen[k], screen[k].lerp(screen[k + 1], 0.6), Color(1, 1, 1, 0.35), 2.0)
	# start / finish checkers
	var s0 := screen[0]
	var nn := nrm[0]
	var dd := dirs[0]
	for row in 2:
		for c in 10:
			var p := s0 + nn * (-HW + c * (HW * 2.0 / 10.0) + 3.8) + dd * (row * 7.0 - 3.5)
			draw_rect(Rect2(p - Vector2(3.5, 3.5), Vector2(7, 7)), Color.WHITE if (c + row) % 2 == 0 else Color("1d1424"))
	# pads
	for pd in pads:
		var c := _w(track_point(float(pd["i"]), float(pd["off"])))
		var dv := dirs[int(pd["i"]) % n]
		var side := Vector2(-dv.y, dv.x)
		var pulse := 0.6 + 0.4 * sin(t * 8.0)
		draw_circle(c, 15, Color(1.0, 0.85, 0.2, 0.35))
		for a in 2:
			var tip := c + dv * (6.0 + a * 7.0 - 7.0)
			draw_line(tip, tip - dv * 7 + side * 7, Color(1, 1, 1, pulse), 3)
			draw_line(tip, tip - dv * 7 - side * 7, Color(1, 1, 1, pulse), 3)
	for pd in puddles:
		var c := _w(pd["p"])
		draw_circle(c, float(pd["r"]), Color("5a3420"))
		draw_circle(c + Vector2(-3, -3), float(pd["r"]) * 0.45, Color("7a4a2a"))
	for b in boxes:
		if float(b["cd"]) > 0.0:
			continue
		var c := _w(b["p"]) + Vector2(0, sin(t * 4.0 + (b["p"] as Vector2).x) * 2.0)
		var hue := fmod(t * 0.4 + (b["p"] as Vector2).x * 0.01, 1.0)
		draw_rect(Rect2(c - Vector2(8, 8), Vector2(16, 16)), Color("1d1424"))
		draw_rect(Rect2(c - Vector2(7, 7), Vector2(14, 14)), Color.from_hsv(hue, 0.5, 1.0))
		Art.draw_text(self, c - Vector2(3, 7), "?", Color("fffaf0"), 2)
	for tf in taffies:
		var c := _w(tf["p"])
		draw_circle(c, 11, Color("ff9ad0"))
		draw_circle(c + Vector2(4, 2), 6, Color("ffc8e0"))
	for j in jaws:
		var c := _w(j.get("p", Vector2.ZERO))
		draw_circle(c + Vector2(0, 3), 6, Color(0, 0, 0, 0.25))
		draw_circle(c, 6, Color("4aa8ff"))
		draw_circle(c + Vector2(-2, -2), 2, Color(1, 1, 1, 0.8))


func _draw_decor(sp: Vector2, kind: String, s: float, c: int) -> void:
	var cols := [Color("ff5f7a"), Color("ffd030"), Color("8ef04a"), Color("4aa8ff"), Color("ff9ad0")]
	var col: Color = cols[c]
	draw_circle(sp + Vector2(0, 2), 9 * s, Color(0, 0, 0, 0.12))
	match kind:
		"gumdrop":
			draw_circle(sp + Vector2(0, -6 * s), 8 * s, col.darkened(0.25))
			draw_rect(Rect2(sp + Vector2(-8, -6) * s, Vector2(16, 7) * s), col.darkened(0.25))
			draw_circle(sp + Vector2(0, -7 * s), 6 * s, col)
			draw_circle(sp + Vector2(-2, -10 * s), 2 * s, Color(1, 1, 1, 0.6))
		"lolly":
			draw_rect(Rect2(sp + Vector2(-1, -18) * s, Vector2(2, 18) * s), Color("fffaf0"))
			draw_circle(sp + Vector2(0, -22 * s), 8 * s, col)
			draw_arc(sp + Vector2(0, -22 * s), 4.5 * s, 0, TAU * 0.8, 10, Color(1, 1, 1, 0.8), 2)
		"tree":
			draw_rect(Rect2(sp + Vector2(-2, -12) * s, Vector2(4, 12) * s), Color("8a5a3a"))
			draw_circle(sp + Vector2(0, -20 * s), 11 * s, Color("ffc8dc") if theme.get("g1", "") != "ffc8dc" else Color("8ef04a"))
			draw_circle(sp + Vector2(-4, -23 * s), 3 * s, Color(1, 1, 1, 0.5))
		"cupcake":
			draw_rect(Rect2(sp + Vector2(-7, -8) * s, Vector2(14, 8) * s), Color("c8954a"))
			draw_circle(sp + Vector2(0, -11 * s), 8 * s, col.lightened(0.3))
			draw_circle(sp + Vector2(0, -19 * s), 3 * s, Color("e8364f"))
		"sprinkle":
			for i in 4:
				var a := float(i) * 1.7 + c
				draw_line(sp + Vector2(cos(a), sin(a)) * 8 * s, sp + Vector2(cos(a), sin(a)) * 8 * s + Vector2(4, 2), cols[(c + i) % 5], 2)
		"swirl":
			draw_circle(sp + Vector2(0, -8 * s), 9 * s, Color("1d1424"))
			draw_arc(sp + Vector2(0, -8 * s), 6 * s, 0, TAU * 0.75, 10, Color("d8283c"), 2)
			draw_arc(sp + Vector2(0, -8 * s), 3 * s, 1.0, TAU * 0.9, 8, Color("d8283c"), 2)
		"rock":
			draw_circle(sp + Vector2(0, -5 * s), 9 * s, Color("5a3420"))
			draw_circle(sp + Vector2(-3, -8 * s), 4 * s, Color("7a4a2a"))
		"cane":
			for i in 5:
				draw_rect(Rect2(sp + Vector2(-2, -4 - i * 4) * s, Vector2(4, 4) * s), Color("e8364f") if i % 2 == 0 else Color("fffaf0"))
			draw_arc(sp + Vector2(4, -24) * s, 5 * s, PI, TAU, 8, Color("e8364f"), 4 * s)


func _draw_kart(k: Dictionary) -> void:
	var sp := _w(k["pos"])
	if sp.x < -40 or sp.x > 680 or sp.y < -40 or sp.y > 400:
		return
	var ang := float(k["ang"]) + float(k["spin_vis"])
	var col: Color = k["col"]
	draw_set_transform(sp + Vector2(0, 3), ang, Vector2.ONE)
	draw_rect(Rect2(-12, -8, 24, 16), Color(0, 0, 0, 0.25))
	draw_set_transform(sp, ang, Vector2.ONE)
	var dark := Color("1d1424")
	for w in [Vector2(-9, -9), Vector2(4, -9), Vector2(-9, 6), Vector2(4, 6)]:
		draw_rect(Rect2(w, Vector2(6, 3)), dark)
	draw_rect(Rect2(-11, -7, 22, 14), dark)
	draw_rect(Rect2(-10, -6, 20, 12), col)
	draw_rect(Rect2(6, -4, 5, 8), col.lightened(0.3))
	draw_rect(Rect2(-12, -6, 3, 12), col.darkened(0.4))
	draw_rect(Rect2(-4, -4, 7, 8), col.darkened(0.2))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
	var tex: Texture2D = Art.tex.get(str(k["look"]))
	if tex:
		var big := 18.0 if str(k["look"]) != "boss" else 22.0
		draw_texture_rect(tex, Rect2(sp + Vector2(-big / 2.0, -big + 2.0), Vector2(big, big)), false)
	if float(k["boost"]) > 0.0:
		var back := sp - Vector2.from_angle(float(k["ang"])) * 15.0
		draw_circle(back, 4.0 + sin(t * 40.0) * 1.5, Color("ffb030"))
		draw_circle(back, 2.0, Color("fff0a0"))
	if float(k["spin"]) > 0.0:
		for i in 3:
			var a := t * 6.0 + i * TAU / 3.0
			draw_circle(sp + Vector2(cos(a) * 12, -20 + sin(a) * 4), 2, Color("ffe066"))
	if k == karts[me] and not trial:
		Art.draw_text(self, sp + Vector2(-3, -36), "v", Color("ffe066"), 1, true)


func _draw_hud() -> void:
	var pk: Dictionary = karts[me]
	draw_rect(Rect2(0, 0, 640, 26), Color(0.11, 0.08, 0.14, 0.85))
	var lap := clampi(int(pk["lap"]), 1, laps)
	Art.draw_text(self, Vector2(10, 6), "LAP %d/%d" % [lap, laps], Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(150, 6), fmt_time(race_t if state != "count" else 0.0), Color("a898c0"), 2)
	if not trial:
		var pl := int(pk.get("place", 6))
		if bool(pk["done"]):
			pl = finish_order.find(6)
		Art.draw_text(self, Vector2(290, 2), PLACE[clampi(pl, 0, 6)], Color("ffe066") if pl < 3 else Color("fffaf0"), 3, true)
	else:
		Art.draw_text(self, Vector2(270, 8), "TIME TRIAL", Color("ffe066"), 2)
	# item slot
	draw_rect(Rect2(430, 2, 22, 22), Color("fffaf0"))
	draw_rect(Rect2(432, 4, 18, 18), Color("2a1830"))
	var it := str(pk["item"])
	match it:
		"rush":
			draw_circle(Vector2(441, 13), 6, Color("ff9ad0"))
			draw_rect(Rect2(439, 6, 4, 4), Color("fffaf0"))
		"jaw":
			draw_circle(Vector2(441, 13), 6, Color("4aa8ff"))
		"taffy":
			draw_circle(Vector2(441, 14), 7, Color("ff9ad0"))
			draw_circle(Vector2(443, 12), 3, Color("ffc8e0"))
	Art.draw_text(self, Vector2(456, 9), "Z", Color("a898c0"), 1)
	# sugar boosts
	Art.draw_text(self, Vector2(474, 9), "BOOST X", Color("a898c0"), 1)
	for i in _lvl("tank"):
		var c := Color("ff9ad0") if i < sugar else Color(1, 1, 1, 0.15)
		draw_circle(Vector2(526 + i * 13, 13), 5, c)
	# speedometer
	var sv := clampf(float(pk["spd"]) / maxf(player_top_speed() * 1.45, 1.0), 0.0, 1.0)
	draw_rect(Rect2(10, 334, 104, 14), Color("1d1424"))
	draw_rect(Rect2(12, 336, 100 * sv, 10), Color("ffb030") if float(pk["boost"]) > 0.0 else Color("8ef04a"))
	Art.draw_text(self, Vector2(12, 322), "SPEED", Color("fffaf0"), 1, true)
	# minimap
	draw_rect(mm_rect, Color(0.11, 0.08, 0.14, 0.7))
	var mp := PackedVector2Array()
	for p in pts:
		mp.append(_mm(p))
	mp.append(mp[0])
	draw_polyline(mp, Color("fffaf0"), 2.0)
	for k in karts:
		if k != pk:
			draw_circle(_mm(k["pos"]), 2.5, k["col"])
	draw_circle(_mm(pk["pos"]), 3.5, Color("1d1424"))
	draw_circle(_mm(pk["pos"]), 2.5, Color("ffe066"))
	# countdown + messages
	if state == "count":
		var c := int(ceilf(3.0 - st_t))
		if c >= 1:
			Art.draw_text_centered(self, 320, 120, str(c), Color("ffe066"), 6, true)
		Art.draw_text_centered(self, 320, 70, TRACKS[track]["name"], Color("fffaf0"), 3, true)
		if st_t < 3.0:
			draw_rect(Rect2(100, 250, 440, 54), Color(0.11, 0.08, 0.14, 0.8))
			Art.draw_text_centered(self, 320, 258, "UP gas   DOWN brake   LEFT/RIGHT steer", Color("fffaf0"), 1)
			Art.draw_text_centered(self, 320, 274, "Z use item   X Sugar Boost (%d)" % sugar, Color("fffaf0"), 1)
			Art.draw_text_centered(self, 320, 290, "Grab ? boxes. Drive over arrows for a boost!", Color("a898c0"), 1)
	if msg_t > 0.0:
		var mc := msg_col
		mc.a = clampf(msg_t * 2.0, 0.0, 1.0)
		Art.draw_text_centered(self, 320, 60, msg, mc, 3, true)


func _mm(p: Vector2) -> Vector2:
	return mm_rect.position + Vector2(4, 4) + (p - mm_min) * mm_scale


func _draw_results() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.85))
	Art.draw_text_centered(self, 320, 30, "RACE RESULTS - " + str(TRACKS[track]["name"]).to_upper(), Color("ffe066"), 2, true)
	var order: Array = result.get("order", [])
	for i in order.size():
		var id: int = order[i]
		var k: Dictionary = {}
		for kk in karts:
			if kk["id"] == id:
				k = kk
		if k.is_empty():
			continue
		var y := 70 + i * 30
		var mine: bool = id == 6
		if mine:
			draw_rect(Rect2(120, y - 4, 400, 24), Color(1, 0.88, 0.4, 0.2))
		Art.draw_text(self, Vector2(130, y), PLACE[i], Color("ffe066") if i < 3 else Color("fffaf0"), 2)
		draw_circle(Vector2(196, y + 7), 6, k["col"])
		Art.draw_text(self, Vector2(210, y), str(k["name"]), Color("ffe066") if mine else Color("fffaf0"), 2)
		var tt := fmt_time(float(k["time"])) if bool(k["done"]) else "racing..."
		Art.draw_text(self, Vector2(430, y), tt, Color("a898c0"), 2)
		if not trial and cup >= 0:
			Art.draw_text(self, Vector2(530, y), "+%d" % POINTS[i], Color("8ef04a"), 2)
	var by := 70 + order.size() * 30 + 8
	if float(result.get("best", 0.0)) > 0.0:
		Art.draw_text_centered(self, 320, by, "Your best lap: " + fmt_time(float(result["best"])), Color("7fd8ff"), 2)
	if st_t > 0.8:
		Art.draw_text_centered(self, 320, 336, "Press Z", Color("a898c0"), 2)


func _draw_table() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color("2a1830"))
	for i in 16:
		draw_rect(Rect2(i * 40, 0, 20, 12), Color.WHITE if i % 2 == 0 else Color("1d1424"))
		draw_rect(Rect2(i * 40 + 20, 0, 20, 12), Color("1d1424") if i % 2 == 0 else Color.WHITE)
	Art.draw_text_centered(self, 320, 28, table_title, Color("ffe066"), 3, true)
	for i in table_rows.size():
		var r: Array = table_rows[i]
		var y := 76 + i * 30
		var hl: bool = r.size() > 3 and bool(r[3])
		if hl:
			draw_rect(Rect2(110, y - 4, 420, 24), Color(1, 0.88, 0.4, 0.2))
		Art.draw_text(self, Vector2(120, y), str(r[0]), Color("ffe066") if i < 3 else Color("fffaf0"), 2)
		Art.draw_text(self, Vector2(190, y), str(r[1]), Color("ffe066") if hl else Color("fffaf0"), 2)
		Art.draw_text(self, Vector2(460, y), str(r[2]), Color("8ef04a"), 2)
	if st_t > 0.6:
		Art.draw_text_centered(self, 320, 336, "Press Z", Color("a898c0"), 2)


# ================================================================== Marshal Checkers (sign-ups)
func best_place(c: int) -> int:
	return int(G.xdict("gp_best").get(CUPS[c]["id"], 0))


func cup_unlocked(c: int) -> bool:
	var need: String = CUPS[c]["need"]
	if need == "":
		return true
	for j in CUPS.size():
		if CUPS[j]["id"] == need:
			var b := best_place(j)
			return b >= 1 and b <= 3
	return false


func trophy_name(place: int) -> String:
	return ["", "GOLD", "SILVER", "BRONZE"][place] if place >= 1 and place <= 3 else ""


func t_marshal() -> void:
	var look := "marshal"
	if not G.flag("gp_met"):
		G.set_flag("gp_met")
		await say("Marshal Checkers", "VROOOM! Welcome to the KART GRAND PRIX! I'm Marshal Checkers. Three cups, three races each, seven racers, ONE champion!", look)
		await say("Marshal Checkers", "Your kart's upgrades really matter out there. SPEED is your top speed. ARMOR keeps you steady when you get bumped. A bigger GAS TANK means more Sugar Boosts!", look)
	if G.is_night():
		await say("Marshal Checkers", "The track's closed for the night. Even karts need their beauty sleep.", look)
		return
	while true:
		var opts := []
		var right := []
		var descs := []
		for c in CUPS.size():
			var cd: Dictionary = CUPS[c]
			opts.append(cd["name"])
			if not cup_unlocked(c):
				right.append("LOCKED")
				descs.append("Finish top 3 in the %s Cup to unlock." % str(CUPS[c - 1]["name"]).split(" ")[0])
				continue
			var b := best_place(c)
			right.append(trophy_name(b) if b >= 1 and b <= 3 else "©%d" % int(cd["fee"]))
			var tr_names := []
			for ti in cd["tracks"]:
				tr_names.append(TRACKS[ti]["name"])
			descs.append("Fee ©%d. 1st prize ©%s. %s  Tracks: %s." % [int(cd["fee"]), G.fmt(int(cd["prize"][0])), cd["tip"], ", ".join(tr_names)])
		opts.append_array(["Time Trial", "Records", "Driving Tips", "Leave"])
		right.append_array(["Free", "", "", ""])
		descs.append_array(["Race alone against the clock. Set a record!", "Your trophies and best times.", "How to win.", ""])
		var i = await G.ui.menu("KART GRAND PRIX   Wallet ©%s" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i == CUPS.size() + 3:
			break
		if i < CUPS.size():
			if not cup_unlocked(i):
				await say("Marshal Checkers", "Not so fast, rookie! Get a trophy in the %s first." % str(CUPS[i - 1]["name"]), look)
				continue
			await _enter_cup(i)
		elif i == CUPS.size():
			await _time_trial()
		elif i == CUPS.size() + 1:
			await _records()
		else:
			await say("Marshal Checkers", "Hold UP to go, and steer with LEFT and RIGHT. Ease off in tight turns. Grass is SLOW!", look)
			await say("Marshal Checkers", "Drive into ? boxes for items, then press Z. SUGAR RUSH is a boost. A JAWBREAKER rolls ahead and bonks whoever it hits. TAFFY PUDDLES get dropped behind you.", look)
			await say("Marshal Checkers", "Press X for a Sugar Boost. You get one per Gas Tank level. Save them for the last straight!", look)
			if not bool(G.car.get("owned", false)):
				await say("Marshal Checkers", "No kart? No problem. You can borrow my Rental Rocket. It's... a little slow. Buy and upgrade your own kart at the garage!", look)
	await say("Marshal Checkers", "Keep your wheels on the road and your candy in your pocket!", look)


func _enter_cup(c: int) -> void:
	var cd: Dictionary = CUPS[c]
	var fee: int = cd["fee"]
	var spd := _lvl("speed")
	var line := "The %s! Entry is %d coins. Your kart: Speed %d, Armor %d, Gas Tank %d." % [cd["name"], fee, spd, _lvl("armor"), _lvl("tank")]
	if not bool(G.car.get("owned", false)):
		line = "The %s! Entry is %d coins. You'll be driving my Rental Rocket (all level 1)." % [cd["name"], fee]
	await say("Marshal Checkers", line, "marshal")
	if c >= 1 and spd < c + 1:
		await say("Marshal Checkers", "Heads up: these racers are FAST. A Speed upgrade at the garage would help a lot.", "marshal")
	var yes = await G.ui.ask("Marshal Checkers", "Enter the %s for %d coins?" % [cd["name"], fee], ["Let's race!", "Not yet"], "marshal")
	if yes != 0:
		return
	if G.coins < fee:
		await say("Marshal Checkers", "You need %d coins to enter. Come back when your pockets jingle!" % fee, "marshal")
		return
	G.coins -= fee
	Sfx.play("coin")
	var pts_tbl := {}
	for id in 7:
		pts_tbl[id] = 0
	var grid: Array = [0, 1, 2, 3, 4, 5, 6]
	grid.shuffle()
	grid.erase(6)
	grid.append(6)
	var tracks: Array = cd["tracks"]
	var res := {}
	for ri in tracks.size():
		res = await G.main.play_gp(int(tracks[ri]), c, grid, false)
		var order: Array = res["order"]
		for p in order.size():
			pts_tbl[order[p]] = int(pts_tbl[order[p]]) + POINTS[p]
		_record_time(int(tracks[ri]), res)
		Story2.contest("race", int(res["place"]))
		G.bump("gp")
		G.xset("gp_races", G.xint("gp_races") + 1)
		if int(res["place"]) == 1:
			G.xset("gp_wins", G.xint("gp_wins") + 1)
		var standings := _standings(pts_tbl)
		# next grid: leader starts at the back
		grid = standings.duplicate()
		grid.reverse()
		var rows := []
		for p in standings.size():
			var id: int = standings[p]
			rows.append([PLACE[p], G.player_name if id == 6 else racer_name(id), "%d pts" % int(pts_tbl[id]), id == 6])
		var title := "%s - AFTER RACE %d/%d" % [str(cd["name"]).to_upper(), ri + 1, tracks.size()]
		if ri == tracks.size() - 1:
			title = "%s - FINAL STANDINGS" % str(cd["name"]).to_upper()
		await G.main.play_gp_table(title, rows)
	var final := _standings(pts_tbl)
	var place := final.find(6) + 1
	G.clock = fmod(G.clock + 60.0, 1440.0)
	var best: Dictionary = G.xdict("gp_best")
	var old := int(best.get(cd["id"], 0))
	if old == 0 or place < old:
		best[cd["id"]] = place
	G.xset("gp_cups", G.xint("gp_cups") + 1)
	if place <= 3:
		var prize := int(cd["prize"][place - 1])
		G.coins += prize
		G.add_jolly(10 * (4 - place) * (c + 1))
		Sfx.play("level")
		await say("Marshal Checkers", "%s PLACE in the %s! Here's your %s TROPHY and %d coins!" % [PLACE[place - 1].to_upper(), cd["name"], trophy_name(place), prize], "marshal")
		if place == 1:
			await say("Marshal Checkers", ["The crowd goes WILD! Somebody get this kid a juice box!", "CHAMPION! I'm putting your trophy in the case right now!", "Unbelievable! Even Sour Streak is clapping. Sourly."].pick_random(), "marshal")
			if c == 2 and G.flag("boss_done"):
				await say("General Grumblecane", "HMPH! Beaten again! ...Fine. That was actually fun. Same time next week?", "boss")
		if old == 0 or place < old:
			await say("", "Your %s trophy is now on display in the Speedway trophy case!" % trophy_name(place))
		E.check_millionaire()
	else:
		await say("Marshal Checkers", "%s place. No trophy this time, but you drove with HEART. Upgrade that kart and try again!" % PLACE[place - 1], "marshal")


func _standings(tbl: Dictionary) -> Array:
	var ids: Array = [0, 1, 2, 3, 4, 5, 6]
	ids.sort_custom(func(a, b):
		if int(tbl[a]) == int(tbl[b]):
			return a == 6
		return int(tbl[a]) > int(tbl[b]))
	return ids


func _record_time(ti: int, res: Dictionary) -> bool:
	var rec: Dictionary = G.xdict("gp_laps")
	var b := float(res.get("best", 0.0))
	var improved := false
	if b > 0.0 and (not rec.has(str(ti)) or b < float(rec[str(ti)])):
		rec[str(ti)] = b
		improved = true
	var tt: Dictionary = G.xdict("gp_times")
	var tm := float(res.get("time", -1.0))
	if tm > 0.0 and (not tt.has(str(ti)) or tm < float(tt[str(ti)])):
		tt[str(ti)] = tm
		improved = true
	return improved


func _time_trial() -> void:
	var opts := []
	var right := []
	var tt: Dictionary = G.xdict("gp_times")
	for ti in TRACKS.size():
		opts.append(TRACKS[ti]["name"])
		right.append(fmt_time(float(tt.get(str(ti), 0.0))) if tt.has(str(ti)) else "no record")
	var i = await G.ui.menu("TIME TRIAL - pick a track", opts, right)
	if i < 0:
		return
	var old := float(tt.get(str(i), 0.0))
	var res: Dictionary = await G.main.play_gp(i, -1, [6], true)
	G.clock = fmod(G.clock + 15.0, 1440.0)
	G.bump("gp")
	var better := _record_time(i, res)
	var tm := float(res.get("time", -1.0))
	if tm <= 0.0:
		await say("Marshal Checkers", "Didn't finish? Happens to the best of us. Try again!", "marshal")
	elif old <= 0.0 or tm < old:
		Sfx.play("level")
		await say("Marshal Checkers", "NEW RECORD on %s: %s! I'm writing it on the big board!" % [TRACKS[i]["name"], fmt_time(tm)], "marshal")
		if old > 0.0:
			var gain := 25 + int((old - tm) * 10.0)
			G.coins += clampi(gain, 25, 500)
			await say("Marshal Checkers", "Beating your own record earns a bonus: %d coins!" % clampi(gain, 25, 500), "marshal")
	else:
		await say("Marshal Checkers", "%s. Your record is still %s. So close!" % [fmt_time(tm), fmt_time(old)], "marshal")


func _records() -> void:
	var rows := []
	for c in CUPS.size():
		var b := best_place(c)
		rows.append([str(CUPS[c]["name"]), trophy_name(b) if b >= 1 and b <= 3 else (PLACE[b - 1] if b > 0 else "-")])
	var tt: Dictionary = G.xdict("gp_times")
	var lp: Dictionary = G.xdict("gp_laps")
	var lines := []
	for r in rows:
		lines.append("%s: %s" % [r[0], r[1]])
	await say("", "TROPHIES   " + "   ".join(lines))
	var tl := []
	for ti in TRACKS.size():
		if tt.has(str(ti)):
			tl.append("%s %s (lap %s)" % [TRACKS[ti]["name"], fmt_time(float(tt[str(ti)])), fmt_time(float(lp.get(str(ti), 0.0)))])
	await say("", ("BEST TIMES   " + "   ".join(tl)) if not tl.is_empty() else "No best times yet. Finish a race to set one!")
	await say("", "Races: %d   Wins: %d   Cups entered: %d" % [G.xint("gp_races"), G.xint("gp_wins"), G.xint("gp_cups")])
