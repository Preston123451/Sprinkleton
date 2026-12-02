extends Node
## Global game state, input helper, and save/load. Autoloaded as "G".

const VERSION := "1.4.0"
var SAVE_PATH := "user://sprinkleton_save.json"
var BACKUP_PATH := "user://sprinkleton_save.bak.json"
const DAY_START := 6 * 60        # 6:00 AM
const NIGHT_START := 21 * 60     # 9:00 PM
const MINUTES_PER_SECOND := 4.8  # 24h in 5 real minutes

# Node references (set by main.gd)
var main: Node
var ui: Node
var world: Node
var battle: Node

# ---------------- Input ----------------
const ACTIONS := {
	"up": [KEY_UP, KEY_W], "down": [KEY_DOWN, KEY_S],
	"left": [KEY_LEFT, KEY_A], "right": [KEY_RIGHT, KEY_D],
	"ok": [KEY_Z, KEY_ENTER, KEY_SPACE, KEY_KP_ENTER],
	"cancel": [KEY_X, KEY_SHIFT, KEY_BACKSPACE],
	"menu": [KEY_C, KEY_ESCAPE, KEY_TAB],
	"car": [KEY_F, KEY_E],
	"map": [KEY_M],
	"zoom_in": [KEY_EQUAL, KEY_KP_ADD, KEY_PAGEUP],
	"zoom_out": [KEY_MINUS, KEY_KP_SUBTRACT, KEY_PAGEDOWN],
	"chat": [KEY_T],
	"emote": [KEY_Q],
}
const PAD := {
	"up": [JOY_BUTTON_DPAD_UP], "down": [JOY_BUTTON_DPAD_DOWN],
	"left": [JOY_BUTTON_DPAD_LEFT], "right": [JOY_BUTTON_DPAD_RIGHT],
	"ok": [JOY_BUTTON_A], "cancel": [JOY_BUTTON_B],
	"menu": [JOY_BUTTON_START], "car": [JOY_BUTTON_Y], "map": [JOY_BUTTON_BACK],
	"zoom_in": [JOY_BUTTON_RIGHT_SHOULDER], "zoom_out": [JOY_BUTTON_LEFT_SHOULDER],
	"chat": [], "emote": [JOY_BUTTON_LEFT_STICK],
}
var inp := {}
var inject := {}   # used by the automated tester

# ---------------- State ----------------
var mode := "title"
var player_name := "Kid"
var day := 1
var clock := 8.0 * 60.0
var nights := 0
var coins := 30
var jolly := 0
var lv := 1
var hp := 20
var weapon := "lollipop"
var armor := "none"
var items := {}
var flags := {}
var clues := {}
var party: Array = []
var helpers: Array = []
var bonks := 0
var befriends := 0
var house := ""
var shifts_today := 0
var car := {}
var area := "out"
var px := 0.0
var py := 0.0
var play_time := 0.0
# ---- life sim (after beating the game)
var age := 0            # 0 kid, 1 teen, 2 adult
var life_day := 0
var smarts := 0
var jobs := {}          # job id -> xp
var shop_lv := 0        # 0 = no shop
var chaos := 0
var task := {}          # active job route (not saved)
var ext := {}           # v0.3 extras: bank, stocks, businesses, stickers, museums, pets... (saved)


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	# automated tests must NEVER touch the player's real save
	if OS.get_cmdline_user_args().has("--autotest"):
		test_mode = true
		SAVE_PATH = "user://TEST_ONLY_save.json"
		BACKUP_PATH = "user://TEST_ONLY_save.bak.json"
	else:
		_migrate_legacy_save()
		use_slot("sp", 1)
	for a in ACTIONS:
		if not InputMap.has_action(a):
			InputMap.add_action(a, 0.4)
		for k in ACTIONS[a]:
			var ev := InputEventKey.new()
			ev.physical_keycode = k
			InputMap.action_add_event(a, ev)
		for b in PAD[a]:
			var jb := InputEventJoypadButton.new()
			jb.button_index = b
			InputMap.action_add_event(a, jb)
	var axes := {"left": [JOY_AXIS_LEFT_X, -1.0], "right": [JOY_AXIS_LEFT_X, 1.0],
		"up": [JOY_AXIS_LEFT_Y, -1.0], "down": [JOY_AXIS_LEFT_Y, 1.0]}
	for a in axes:
		var jm := InputEventJoypadMotion.new()
		jm.axis = axes[a][0]
		jm.axis_value = axes[a][1]
		InputMap.action_add_event(a, jm)
	reset()


func poll_input() -> void:
	for a in ACTIONS:
		inp[a] = Input.is_action_just_pressed(a) or inject.get(a, false)
	inject.clear()


## Returns true once per press (consumes it).
func take(a: String) -> bool:
	if inp.get(a, false):
		inp[a] = false
		return true
	return false


func held(a: String) -> bool:
	return Input.is_action_pressed(a)


func clear_input() -> void:
	for a in ACTIONS:
		inp[a] = false


# ---------------- New game ----------------
func reset() -> void:
	_loaded_extra = {}
	player_name = "Kid"
	day = 1
	clock = 8.0 * 60.0
	nights = 0
	coins = 30
	jolly = 0
	lv = 1
	hp = 20
	weapon = "lollipop"
	armor = "none"
	items = {"gummy_worm": 2}
	flags = {}
	clues = {}
	party = []
	helpers = []
	bonks = 0
	befriends = 0
	house = ""
	shifts_today = 0
	car = {"owned": false, "model": "kart", "speed": 1, "armor": 1, "tank": 1, "fuel": 40.0, "hp": 30,
		"area": "out", "x": 0.0, "y": 0.0, "flip": false}
	area = "out"
	px = 0.0
	py = 0.0
	play_time = 0.0
	age = 0
	life_day = 0
	smarts = 0
	jobs = {}
	shop_lv = 0
	chaos = 0
	task = {}
	ext = {}


# ---------------- Stats ----------------
const LV_TABLE := [0, 15, 40, 80, 130, 200, 290, 400, 530, 680, 850, 1050, 99999]
const MAX_LV := 12


func max_hp() -> int:
	return 20 + (lv - 1) * 6


func atk() -> int:
	return lv + 1 + int(Data.WEAPONS[weapon]["atk"])


func defense() -> int:
	return int((lv - 1) / 3) + int(Data.ARMORS[armor]["def"])


func next_lv_jolly() -> int:
	return LV_TABLE[lv] if lv < MAX_LV else 0


func add_jolly(n: int) -> void:
	jolly += n
	while lv < MAX_LV and jolly >= LV_TABLE[lv]:
		lv += 1
		hp = max_hp()
		if ui:
			ui.toast("JOLLY LEVEL UP!  You're now Lv %d!" % lv, Color("ffe066"))
		Sfx.play("level")


func heal(n: int) -> int:
	var before := hp
	hp = min(max_hp(), hp + n)
	return hp - before


func add_item(id: String, n: int = 1) -> void:
	items[id] = int(items.get(id, 0)) + n


func use_item(id: String) -> void:
	items[id] = int(items.get(id, 0)) - 1
	if items[id] <= 0:
		items.erase(id)


func has_item(id: String) -> bool:
	return int(items.get(id, 0)) > 0


func flag(f: String) -> bool:
	return bool(flags.get(f, false))


func set_flag(f: String, v = true) -> void:
	flags[f] = v


func clue_count() -> int:
	var n := 0
	for c in ["bell", "tracks", "poster", "pete"]:
		if clues.get(c, false):
			n += 1
	return n


## The city gets nervous of you if you bonk way more than you befriend.
func nervous() -> bool:
	return bonks >= 6 and bonks > befriends * 2


func price(base: int) -> int:
	var p := float(base)
	if nervous():
		p *= 1.25
	return int(round(p))


func is_night() -> bool:
	return clock >= NIGHT_START or clock < DAY_START


func clock_text() -> String:
	var m := int(clock) % 1440
	var h := int(m / 60)
	var mm := m % 60
	if Opt.clock24:
		return "%02d:%02d" % [h, mm]
	var ampm := "AM" if h < 12 else "PM"
	var h12 := h % 12
	if h12 == 0:
		h12 = 12
	return "%d:%02d %s" % [h12, mm, ampm]


# ---------------- Car ----------------
const CAR_SPEED := [0, 95, 125, 165, 205]
const CAR_HP := [0, 30, 55, 85, 120]
const CAR_TANK := [0, 40, 70, 100, 140]
const UPGRADE_COST := [0, 0, 80, 180, 350]


# v0.7: different cars. Your Speed/Armor/Gas Tank upgrades work in every car; the car adds its own bonus.
const CAR_MODELS := {
	"kart": {"name": "Jellybean Junker", "price": 100, "spd": 1.0, "hp": 0, "tank": 0, "col": "e8364f",
		"desc": "Your trusty go-kart. It goes!"},
	"jeep": {"name": "Gumdrop Jeep", "price": 900, "spd": 0.95, "hp": 40, "tank": 30, "col": "ff9a2a",
		"desc": "Tough and roomy. Candy bounces right off it."},
	"racer": {"name": "Licorice Racer", "price": 2500, "spd": 1.3, "hp": -5, "tank": -10, "col": "d8283c",
		"desc": "SUPER fast! A bit fragile, and it drinks gas."},
	"truck": {"name": "Taffy Truck", "price": 4000, "spd": 0.9, "hp": 70, "tank": 90, "col": "ff9ad0",
		"desc": "Giant gas tank, super tough. Slow and steady."},
	"limo": {"name": "Cotton Candy Limo", "price": 15000, "spd": 1.15, "hp": 50, "tank": 60, "col": "fff0fa",
		"desc": "Pure luxury. Fast, tough and VERY fancy."},
	"saucer": {"name": "Sugar Saucer", "price": 60000, "spd": 1.5, "hp": 80, "tank": 120, "col": "a8b8c8",
		"desc": "A hovering flying saucer! The fastest ride in town.", "need": "boss_done"},
	# v1.2: real cars
	"sedan": {"name": "Sugar Sedan", "price": 6000, "spd": 1.1, "hp": 45, "tank": 50, "col": "4a8aff",
		"desc": "A real family car! Four doors, comfy seats, cup holders for your soda."},
	"sports": {"name": "Sprinkle Sports Car", "price": 25000, "spd": 1.45, "hp": 20, "tank": 30, "col": "ffd030",
		"desc": "A sleek sports car with racing stripes. VROOOOM!"},
	"victory": {"name": "Victory Roadster", "price": 0, "spd": 1.35, "hp": 60, "tank": 70, "col": "ffd030",
		"desc": "A golden convertible. Gina's FREE gift to the hero who ended the Candy Rumble!", "need": "boss_done"},
}
const CAR_ORDER := ["kart", "jeep", "sedan", "racer", "truck", "limo", "sports", "victory", "saucer"]


func car_model() -> String:
	var m := str(car.get("model", "kart"))
	return m if CAR_MODELS.has(m) else "kart"


func car_tex_key(model: String = "", armor_lv: int = -1) -> String:
	if model == "":
		model = car_model()
	if armor_lv < 0:
		armor_lv = int(car["armor"])
	return ("car_%d" % clampi(armor_lv, 1, 4)) if model == "kart" else "car_" + model


func cars_owned() -> Array:
	var out: Array = xget("cars", [])
	if car["owned"] and not ("kart" in out) and out.is_empty():
		out = ["kart"]
	if car["owned"] and not (car_model() in out):
		out.append(car_model())
	return out


func car_speed() -> float:
	return float(CAR_SPEED[int(car["speed"])]) * float(CAR_MODELS[car_model()]["spd"])


func car_max_hp() -> int:
	return maxi(10, CAR_HP[int(car["armor"])] + int(CAR_MODELS[car_model()]["hp"]))


func car_tank() -> int:
	return maxi(20, CAR_TANK[int(car["tank"])] + int(CAR_MODELS[car_model()]["tank"]))


# ---------------- Save / Load ----------------
const SLOT_COUNT := 5
const LEGACY_SAVE := "user://sprinkleton_save.json"
const LEGACY_BACKUP := "user://sprinkleton_save.bak.json"
var test_mode := false
var slot_kind := "sp"    # "sp" single player, "mp" multiplayer world (host)
var slot := 1

# In multiplayer these are shared by everyone in the world (host owns them).
const SHARED_KEYS := ["day", "clock", "nights", "flags", "clues"]
const SHARED_EXT := ["weather", "stock_price", "stock_hist", "stock_trend", "race_form", "donated", "stickers", "sticker_by", "home_share"]
const PERSONAL_FLAGS := ["fridge_day", "school_today", "mail_today", "millionaire", "long_shot", "drive_tip", "home_tip",
	"jumped", "arcade_day", "passport_done", "lookout_seen"]


static func is_personal_flag(k: String) -> bool:
	return k.begins_with("own_") or k in PERSONAL_FLAGS


var _loaded_extra := {}
const KNOWN_SAVE_KEYS := ["v", "player_name", "day", "clock", "nights", "coins", "jolly", "lv", "hp", "weapon", "armor",
	"items", "flags", "clues", "party", "helpers", "bonks", "befriends", "house", "shifts_today", "car", "area",
	"px", "py", "play_time", "age", "life_day", "smarts", "jobs", "shop_lv", "chaos", "ext", "game_version", "_unknown_items"]


func slot_path(kind: String, i: int) -> String:
	return "user://slots/%s%s_%d.json" % ["TEST_ONLY_" if test_mode else "", kind, i]


func use_slot(kind: String, i: int) -> void:
	slot_kind = kind
	slot = i
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://slots"))
	SAVE_PATH = slot_path(kind, i)
	BACKUP_PATH = SAVE_PATH.replace(".json", ".bak.json")


## Copies the pre-slots save into Slot 1 once. The old file is left exactly where it was.
func _migrate_legacy_save() -> void:
	var marker := "user://slots/.migrated"
	if FileAccess.file_exists(marker):
		return
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("user://slots"))
	var dst := slot_path("sp", 1)
	if not FileAccess.file_exists(dst):
		var src := LEGACY_SAVE if _read_save(LEGACY_SAVE) != null else LEGACY_BACKUP
		if _read_save(src) != null:
			DirAccess.copy_absolute(ProjectSettings.globalize_path(src), ProjectSettings.globalize_path(dst))
	var m := FileAccess.open(marker, FileAccess.WRITE)
	if m:
		m.store_string("legacy save copied to slot 1")
		m.close()


## Summary for the slot picker, or {} when the slot is empty.
func slot_info(kind: String, i: int) -> Dictionary:
	var p := slot_path(kind, i)
	var d = _read_save(p)
	if d == null:
		d = _read_save(p.replace(".json", ".bak.json"))
	if d == null:
		return {}
	if kind == "mp":
		var sh: Dictionary = d.get("shared", {})
		var names := []
		for k in d.get("players", {}):
			names.append(str(k))
		return {"name": str(d.get("world_name", "World")), "day": int(sh.get("day", 1)), "players": names,
			"play_time": float(d.get("play_time", 0.0))}
	return {"name": str(d.get("player_name", "?")), "day": int(d.get("day", 1)), "play_time": float(d.get("play_time", 0.0)),
		"age": int(d.get("age", 0)), "life": bool((d.get("flags", {}) as Dictionary).get("life_mode", false)),
		"done": bool((d.get("flags", {}) as Dictionary).get("boss_done", false))}


## "Deleting" a slot moves it into slots/trash/ so a mistake can still be undone by hand.
func delete_slot(kind: String, i: int) -> void:
	var trash := "user://slots/trash"
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(trash))
	var stamp := Time.get_datetime_string_from_system().replace(":", "-")
	for p in [slot_path(kind, i), slot_path(kind, i).replace(".json", ".bak.json")]:
		if FileAccess.file_exists(p):
			DirAccess.rename_absolute(ProjectSettings.globalize_path(p),
				ProjectSettings.globalize_path("%s/%s_%s" % [trash, stamp, p.get_file()]))


func make_save_dict() -> Dictionary:
	var d := {
		"v": 1, "player_name": player_name, "day": day, "clock": clock, "nights": nights,
		"coins": coins, "jolly": jolly, "lv": lv, "hp": hp, "weapon": weapon, "armor": armor,
		"items": items, "flags": flags, "clues": clues, "party": party, "helpers": helpers,
		"bonks": bonks, "befriends": befriends, "house": house, "shifts_today": shifts_today,
		"car": car, "area": area, "px": px, "py": py, "play_time": play_time,
		"age": age, "life_day": life_day, "smarts": smarts, "jobs": jobs, "shop_lv": shop_lv, "chaos": chaos,
		"ext": ext, "game_version": VERSION,
	}
	# keep anything a newer version of the game wrote that this version doesn't know about
	for k in _loaded_extra:
		if not d.has(k):
			d[k] = _loaded_extra[k]
	return d


func write_json_safely(path: String, backup: String, d: Dictionary) -> bool:
	# write to a temp file first, then keep the old file as a backup
	var tmp := path + ".tmp"
	var f := FileAccess.open(tmp, FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(d))
	f.close()
	if _read_save(tmp) == null:
		return false
	var dir := DirAccess.open(path.get_base_dir())
	if dir == null:
		return false
	if FileAccess.file_exists(path):
		dir.copy(path, backup)
	return dir.rename(tmp, path) == OK


func save_game() -> bool:
	if Net.active:
		return Net.save_world()
	return write_json_safely(SAVE_PATH, BACKUP_PATH, make_save_dict())


func has_save() -> bool:
	return FileAccess.file_exists(SAVE_PATH) or FileAccess.file_exists(BACKUP_PATH)


func _read_save(path: String):
	if not FileAccess.file_exists(path):
		return null
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return null
	var d = JSON.parse_string(f.get_as_text())
	if typeof(d) != TYPE_DICTIONARY:
		return null
	return d


func load_game() -> bool:
	var d = _read_save(SAVE_PATH)
	if d == null:
		d = _read_save(BACKUP_PATH)   # main save broken? use the backup
	if d == null:
		return false
	apply_save_dict(d)
	return true


func apply_save_dict(d: Dictionary) -> void:
	reset()
	_loaded_extra = {}
	for k in d:
		if not k in KNOWN_SAVE_KEYS:
			_loaded_extra[k] = d[k]
	# items this version doesn't know (from a newer version) are kept aside, not lost
	var unknown_items := {}
	for k in d.get("items", {}):
		if not Data.ITEMS.has(k):
			unknown_items[k] = d["items"][k]
	if not unknown_items.is_empty():
		_loaded_extra["_unknown_items"] = unknown_items
	player_name = str(d.get("player_name", "Kid"))
	day = int(d.get("day", 1))
	clock = float(d.get("clock", 480.0))
	nights = int(d.get("nights", 0))
	coins = int(d.get("coins", 30))
	jolly = int(d.get("jolly", 0))
	lv = int(d.get("lv", 1))
	hp = int(d.get("hp", 20))
	weapon = str(d.get("weapon", "lollipop"))
	armor = str(d.get("armor", "none"))
	if not Data.WEAPONS.has(weapon):
		weapon = "lollipop"
	if not Data.ARMORS.has(armor):
		armor = "none"
	items = {}
	for k in d.get("items", {}):
		if Data.ITEMS.has(k):
			items[k] = int(d["items"][k])
	for k in d.get("_unknown_items", {}):
		if Data.ITEMS.has(k):   # an item from a newer version that this version now knows
			items[k] = int(items.get(k, 0)) + int(d["_unknown_items"][k])
		else:
			unknown_items[k] = d["_unknown_items"][k]
	if not unknown_items.is_empty():
		_loaded_extra["_unknown_items"] = unknown_items
	else:
		_loaded_extra.erase("_unknown_items")
	flags = d.get("flags", {})
	clues = d.get("clues", {})
	party = d.get("party", [])
	helpers = d.get("helpers", [])
	bonks = int(d.get("bonks", 0))
	befriends = int(d.get("befriends", 0))
	house = str(d.get("house", ""))
	shifts_today = int(d.get("shifts_today", 0))
	var c: Dictionary = d.get("car", {})
	for k in car:
		if c.has(k):
			car[k] = c[k]
	for k in ["speed", "armor", "tank", "hp"]:
		car[k] = int(car[k])
	car["fuel"] = float(car["fuel"])
	car["x"] = float(car["x"])
	car["y"] = float(car["y"])
	area = str(d.get("area", "out"))
	px = float(d.get("px", 0.0))
	py = float(d.get("py", 0.0))
	play_time = float(d.get("play_time", 0.0))
	age = int(d.get("age", 0))
	life_day = int(d.get("life_day", 0))
	smarts = int(d.get("smarts", 0))
	jobs = {}
	for k in d.get("jobs", {}):
		jobs[k] = int(d["jobs"][k])
	shop_lv = int(d.get("shop_lv", 0))
	chaos = int(d.get("chaos", 0))
	ext = d.get("ext", {})


## Only the automated tests delete saves, and only their own test file.
func delete_save() -> void:
	if not SAVE_PATH.contains("TEST_ONLY"):
		return
	for p in [SAVE_PATH, BACKUP_PATH]:
		if FileAccess.file_exists(p):
			DirAccess.remove_absolute(ProjectSettings.globalize_path(p))


# ---------------- Life sim helpers ----------------
func life_mode() -> bool:
	return flag("life_mode")


func age_name() -> String:
	return ["Kid", "Teen", "Adult"][clampi(age, 0, 2)]


func player_look() -> String:
	return ["player", "player_teen", "player_adult"][clampi(age, 0, 2)]


## Job rank 0..5 from experience.
func job_rank(id: String) -> int:
	var xp := int(jobs.get(id, 0))
	var r := 0
	for need in [3, 8, 15, 25, 40]:
		if xp >= need:
			r += 1
	return r


const PAY_BOOST := 1.6   # v0.7: every job pays 60% more, and promotions are worth more

func job_pay(id: String, base: int) -> int:
	return int(round(base * PAY_BOOST * (1.0 + 0.2 * job_rank(id)) * Fun.pay_mult()))


## Smarts you earn (school, books, desks...). Rebirths make it grow faster.
func add_smarts(n: int) -> void:
	smarts += maxi(1, int(round(n * Fun.smarts_mult()))) if n > 0 else n


func add_job_xp(id: String) -> void:
	var before := job_rank(id)
	jobs[id] = int(jobs.get(id, 0)) + 1
	if job_rank(id) > before and ui:
		ui.toast("PROMOTION! Your %s rank is now %d. You earn more now!" % [id.capitalize(), job_rank(id)], Color("8ef04a"))
		Sfx.play("level")


func grade_letter(score: int, out_of: int) -> String:
	var f: float = float(score) / maxi(1, out_of)
	if f >= 0.9: return "A"
	if f >= 0.75: return "B"
	if f >= 0.55: return "C"
	if f >= 0.35: return "D"
	return "F"


func rumble_active() -> bool:
	if not is_night():
		return false
	if flag("villain"):
		return true
	return not flag("rumble_over")


# ---------------- ext helpers (JSON turns ints into floats, so always cast) ----------------
func xget(key: String, default = 0):
	return ext.get(key, default)


func xset(key: String, v) -> void:
	ext[key] = v


func xdict(key: String) -> Dictionary:
	if not ext.has(key) or typeof(ext[key]) != TYPE_DICTIONARY:
		ext[key] = {}
	return ext[key]


func xint(key: String) -> int:
	return int(ext.get(key, 0))


## Count things the player does (lifetime + today) for daily requests and stats.
func bump(key: String, n: int = 1) -> void:
	var st := xdict("stats")
	st[key] = int(st.get(key, 0)) + n
	var dl := xdict("daily")
	if int(dl.get("day", -1)) != day:
		dl.clear()
		dl["day"] = day
	dl[key] = int(dl.get(key, 0)) + n


func today_count(key: String) -> int:
	var dl := xdict("daily")
	if int(dl.get("day", -1)) != day:
		return 0
	return int(dl.get(key, 0))


## Short money text for titles/HUD: 950, 12.3k, 4.56M
func fmt(n: int) -> String:
	var a := absi(n)
	var sgn := "-" if n < 0 else ""
	if a < 10000:
		return sgn + str(a)
	if a < 1000000:
		return sgn + ("%.1fk" % (a / 1000.0))
	return sgn + ("%.2fM" % (a / 1000000.0))
