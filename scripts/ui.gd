extends Node2D
## Dialogue boxes, choice menus, shop lists, toasts, banners, HUD, fades.

signal _dlg_done(result)
signal _menu_done(result)
signal _banner_done
signal _name_done(text)
signal _map_done

var dlg := {}
var mnu := {}
var banner := {}
var name_mode := {}
var map_mode := false
var toasts: Array = []
var fade := 0.0
var t := 0.0
var blip_acc := 0.0
var box_override := Rect2()

const BOX := Rect2(16, 246, 608, 100)
const C_BG := Color("1d1424")
const C_EDGE := Color("fffaf0")
const C_TEXT := Color("fffaf0")
const C_DIM := Color("a898c0")
const C_HI := Color("ffe066")
const C_PINK := Color("ff8fb0")


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	z_index = 50


func blocking() -> bool:
	return not dlg.is_empty() or not mnu.is_empty() or not banner.is_empty() or not name_mode.is_empty() or map_mode


# ================================================================== API
func toast(text: String, col: Color = Color("fffaf0")) -> void:
	for tt in toasts:
		if tt["text"] == text:
			tt["life"] = 3.2
			return
	toasts.append({"text": text, "col": col, "life": 3.2})
	if toasts.size() > 3:
		toasts.pop_front()


func _box() -> Rect2:
	if box_override.size != Vector2.ZERO:
		return box_override
	return BOX


func say(speaker: String, text: String, look: String = "") -> void:
	var cpl := _chars_per_line(look)
	var lines := Art.wrap(text, cpl)
	var pages := []
	var i := 0
	while i < lines.size():
		pages.append("\n".join(lines.slice(i, i + 3)))
		i += 3
	for p in pages:
		dlg = {"mode": "say", "name": speaker, "look": look, "text": p, "shown": 0.0, "opts": [], "sel": 0}
		await _dlg_done


func ask(speaker: String, text: String, opts: Array, look: String = "") -> int:
	var cpl := _chars_per_line(look)
	var lines := Art.wrap(text, cpl)
	# show all but the last page as plain says
	if lines.size() > 3:
		var head := lines.slice(0, lines.size() - 3)
		await say(speaker, " ".join(head), look)
		lines = lines.slice(lines.size() - 3)
	dlg = {"mode": "ask", "name": speaker, "look": look, "text": "\n".join(lines), "shown": 0.0, "opts": opts, "sel": 0}
	var r = await _dlg_done
	return int(r)


## A scrolling list menu. opts: Array of String; right: optional values (prices);
## descs: optional description per option. Returns index or -1 if cancelled.
func menu(title: String, opts: Array, right: Array = [], descs: Array = [], can_cancel: bool = true, start: int = 0, y: float = 20.0) -> int:
	mnu = {"y": y, "title": title, "opts": opts, "right": right, "descs": descs, "sel": clampi(start, 0, max(0, opts.size() - 1)),
		"scroll": 0, "cancel": can_cancel}
	var r = await _menu_done
	return int(r)


func show_banner(title: String, sub: String = "", col: Color = Color("ffe066"), dur: float = 3.0) -> void:
	banner = {"title": title, "sub": sub, "col": col, "t": 0.0, "dur": dur}
	await _banner_done


func enter_name(title: String = "What's your name?", max_len: int = 10) -> String:
	name_mode = {"text": "", "title": title, "max": max_len}
	if Touch.use_text_popup():
		_touch_name.call_deferred(title, max_len)
	var r = await _name_done
	return str(r)


func show_map() -> void:
	_map_open()
	map_mode = true
	Sfx.play("select")
	await _map_done


func fade_to(a: float, dur: float = 0.4) -> void:
	var tw := create_tween()
	tw.tween_property(self, "fade", a, dur)
	await tw.finished


func _chars_per_line(look: String) -> int:
	var w := _box().size.x - 32
	if look != "" and Art.tex.has(look):
		w -= 76
	return int(w / (Art.ADV * 2))


# ================================================================== PROCESS
func _input(event: InputEvent) -> void:
	if event is InputEventMouse:
		_mouse(event)
	if name_mode.is_empty():
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k: InputEventKey = event
		if k.keycode == KEY_ENTER or k.keycode == KEY_KP_ENTER:
			var txt: String = name_mode["text"].strip_edges()
			if txt.length() > 0:
				name_mode = {}
				Sfx.play("select")
				get_viewport().set_input_as_handled()
				_finish_name.call_deferred(txt)
		elif k.keycode == KEY_BACKSPACE:
			var s: String = name_mode["text"]
			name_mode["text"] = s.substr(0, max(0, s.length() - 1))
			Sfx.play("back")
		elif k.unicode >= 32 and k.unicode < 127:
			if (name_mode["text"] as String).length() < int(name_mode.get("max", 10)):
				name_mode["text"] += char(k.unicode)
				Sfx.play("blip")
		get_viewport().set_input_as_handled()


# ================================================================== v1.2 mouse (PC)
## Hover to highlight, left click = choose / next, right click = back, wheel = scroll.
func _mouse(event: InputEvent) -> void:
	if event.device == InputEvent.DEVICE_ID_EMULATION or Touch.active or map_mode:
		return   # (phones fake mouse clicks from touches; the touch controls handle those)
	if mnu.is_empty() and dlg.is_empty():
		return
	var mp := get_global_mouse_position()
	if event is InputEventMouseMotion:
		var row := _row_at(mp)
		if row >= 0:
			if not mnu.is_empty():
				mnu["sel"] = row
			elif dlg.get("mode", "") == "ask":
				dlg["sel"] = row
		return
	if not (event is InputEventMouseButton) or not event.pressed:
		return
	var mb: InputEventMouseButton = event
	match mb.button_index:
		MOUSE_BUTTON_LEFT:
			var row2 := _row_at(mp)
			if row2 >= 0:
				if not mnu.is_empty():
					mnu["sel"] = row2
				else:
					dlg["sel"] = row2
			G.inject["ok"] = true
		MOUSE_BUTTON_RIGHT:
			G.inject["cancel"] = true
		MOUSE_BUTTON_WHEEL_UP:
			G.inject["up"] = true
		MOUSE_BUTTON_WHEEL_DOWN:
			G.inject["down"] = true
	get_viewport().set_input_as_handled()


## Which menu / answer row is under the mouse (-1 = none).
func _row_at(mp: Vector2) -> int:
	if not mnu.is_empty():
		var opts: Array = mnu["opts"]
		var mr := _menu_rect()
		var vis := mini(_vis_rows(), opts.size())
		for vi in vis:
			var i: int = int(mnu["scroll"]) + vi
			var yy: float = mr.position.y + 42 + vi * 24
			if i < opts.size() and Rect2(mr.position.x + 8, yy - 3, mr.size.x - 16, 22).has_point(mp):
				return i
		return -1
	if dlg.get("mode", "") == "ask" and dlg["shown"] >= (dlg["text"] as String).length():
		var opts2: Array = dlg["opts"]
		var w := 0
		for o in opts2:
			w = max(w, Art.text_width(str(o), 2))
		var r := _box()
		var oh := opts2.size() * 22 + 14
		var orr := Rect2(r.end.x - w - 52, r.position.y - oh - 6, w + 44, oh)
		for i in opts2.size():
			if Rect2(orr.position.x, orr.position.y + 5 + i * 22, orr.size.x, 22).has_point(mp):
				return i
	return -1


func _menu_rect() -> Rect2:
	var opts: Array = mnu["opts"]
	var right: Array = mnu["right"]
	var vis := mini(_vis_rows(), opts.size())
	var w := 300
	for i in opts.size():
		var rw := Art.text_width(str(right[i]), 2) + 24 if i < right.size() else 0
		w = max(w, Art.text_width(str(opts[i]), 2) + rw + 60)
	w = mini(w, 600)
	var h: int = 40 + maxi(1, vis) * 24 + 8
	return Rect2(320 - w / 2.0, mnu.get("y", 20.0), w, h)


## Phones have no keyboard to type into the game, so use the browser's pop-up box.
func _touch_name(title: String, max_len: int) -> void:
	while not name_mode.is_empty():
		await get_tree().create_timer(0.35).timeout
		var txt: String = Touch.popup_text(title, max_len)
		if name_mode.is_empty():
			return
		if txt != "":
			name_mode = {}
			Sfx.play("select")
			_finish_name(txt)
			return
		name_mode["text"] = ""
		await Touch.tapped   # they cancelled: ask again when they tap


func _finish_name(txt: String) -> void:
	await get_tree().process_frame
	G.clear_input()
	_name_done.emit(txt)


func _process(delta: float) -> void:
	t += delta
	queue_redraw()
	var i := toasts.size() - 1
	while i >= 0:
		toasts[i]["life"] -= delta
		if toasts[i]["life"] <= 0:
			toasts.remove_at(i)
		i -= 1
	if not name_mode.is_empty():
		G.clear_input()
		return
	if map_mode:
		if G.take("cancel") or G.take("map") or G.take("menu"):
			map_mode = false
			Sfx.play("back")
			_map_done.emit()
			return
		_map_input(delta)
		return
	if G.mode == "world" and dlg.is_empty() and mnu.is_empty():
		if G.take("zoom_in"):
			mini_zoom = maxi(0, mini_zoom - 1)
			Sfx.play("blip")
		elif G.take("zoom_out"):
			mini_zoom = mini(MINI_TILES.size() - 1, mini_zoom + 1)
			Sfx.play("blip")
	if not banner.is_empty():
		banner["t"] += delta
		if banner["t"] > banner["dur"] or (banner["t"] > 0.6 and G.take("ok")):
			banner = {}
			_banner_done.emit()
		return
	if not dlg.is_empty():
		_process_dlg(delta)
		return
	if not mnu.is_empty():
		_process_menu()


func _process_dlg(delta: float) -> void:
	var full: String = dlg["text"]
	if dlg["shown"] < full.length():
		var before := int(dlg["shown"])
		dlg["shown"] = min(full.length(), dlg["shown"] + delta * Opt.text_cps())
		if int(dlg["shown"]) != before:
			blip_acc += 1
			if int(blip_acc) % 2 == 0 and full[min(before, full.length() - 1)] != " ":
				Sfx.play("blip", 0.9 + randf() * 0.2)
		if G.take("ok") or G.take("cancel"):
			dlg["shown"] = full.length()
		return
	if dlg["mode"] == "ask":
		var n: int = dlg["opts"].size()
		if G.take("up") or G.take("left"):
			dlg["sel"] = (dlg["sel"] - 1 + n) % n
			Sfx.play("blip")
		if G.take("down") or G.take("right"):
			dlg["sel"] = (dlg["sel"] + 1) % n
			Sfx.play("blip")
		if G.take("ok"):
			var r: int = dlg["sel"]
			dlg = {}
			Sfx.play("select")
			_dlg_done.emit(r)
		return
	if G.take("ok") or G.take("cancel"):
		dlg = {}
		_dlg_done.emit(0)


func _process_menu() -> void:
	var n: int = mnu["opts"].size()
	if n == 0:
		if G.take("ok") or G.take("cancel"):
			mnu = {}
			_menu_done.emit(-1)
		return
	if G.take("up"):
		mnu["sel"] = (mnu["sel"] - 1 + n) % n
		Sfx.play("blip")
	if G.take("down"):
		mnu["sel"] = (mnu["sel"] + 1) % n
		Sfx.play("blip")
	var vis := _vis_rows()
	if mnu["sel"] < mnu["scroll"]:
		mnu["scroll"] = mnu["sel"]
	elif mnu["sel"] >= mnu["scroll"] + vis:
		mnu["scroll"] = mnu["sel"] - vis + 1
	if G.take("ok"):
		var r: int = mnu["sel"]
		mnu = {}
		Sfx.play("select")
		_menu_done.emit(r)
	elif G.take("cancel") and mnu["cancel"]:
		mnu = {}
		Sfx.play("back")
		_menu_done.emit(-1)


# ================================================================== DRAW
func panel(r: Rect2, bg: Color = C_BG) -> void:
	draw_rect(r.grow(2), Color(0, 0, 0, 0.35))
	draw_rect(r, C_EDGE)
	draw_rect(r.grow(-3), bg)


func bar(r: Rect2, frac: float, col: Color, back: Color = Color("4a2a3a")) -> void:
	draw_rect(r, Color("1d1424"))
	draw_rect(r.grow(-1), back)
	var f := r.grow(-1)
	f.size.x *= clamp(frac, 0.0, 1.0)
	draw_rect(f, col)


func _draw() -> void:
	if G.mode == "world":
		_draw_hud()
	# the fade sits UNDER text boxes, so story text is readable on a dark screen
	if fade > 0.001:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, fade))
	if not mnu.is_empty():
		_draw_menu()
	if not dlg.is_empty():
		_draw_dlg()
	if not banner.is_empty():
		_draw_banner()
	if not name_mode.is_empty():
		_draw_name()
	if map_mode:
		_draw_full_map()
	if Opt.show_fps:
		Art.draw_text(self, Vector2(6, 350), "%d FPS" % Engine.get_frames_per_second(), Color("8ef04a"), 1, true)
	# toasts
	var y := 58.0 if G.mode == "world" else 8.0
	for tt in toasts:
		var txt: String = tt["text"]
		var lines := Art.wrap(txt, 46)
		var h := lines.size() * 20 + 10
		var w := 0
		for l in lines:
			w = max(w, Art.text_width(l, 2))
		var a: float = clamp(tt["life"] * 2.0, 0.0, 1.0)
		var r := Rect2(320 - w / 2.0 - 10, y, w + 20, h)
		draw_rect(r, Color(0.11, 0.08, 0.14, 0.88 * a))
		for li in lines.size():
			var col: Color = tt["col"]
			col.a = a
			Art.draw_text_centered(self, 320, y + 6 + li * 20, lines[li], col, 2, true)
		y += h + 4


func _draw_dlg() -> void:
	var r := _box()
	panel(r)
	var tx := r.position.x + 16
	var look: String = dlg["look"]
	if look != "" and Art.tex.has(look):
		var tex: Texture2D = Art.tex[look]
		var s: float = 64.0 / maxi(tex.get_width(), tex.get_height())
		var sz := Vector2(tex.get_width(), tex.get_height()) * s
		draw_rect(Rect2(r.position + Vector2(12, 14), Vector2(68, 68)), Color("2e2238"))
		draw_texture_rect(tex, Rect2(r.position + Vector2(14 + (64 - sz.x) / 2.0, 16 + (64 - sz.y) / 2.0), sz), false)
		tx += 76
	var nm: String = dlg["name"]
	if nm != "":
		var nw := Art.text_width(nm, 2) + 16
		var np := Vector2(r.position.x + 12, r.position.y - 20)
		draw_rect(Rect2(np, Vector2(nw, 22)), C_EDGE)
		draw_rect(Rect2(np + Vector2(2, 2), Vector2(nw - 4, 18)), C_PINK.darkened(0.45))
		Art.draw_text(self, np + Vector2(8, 4), nm, C_HI, 2)
	var full: String = dlg["text"]
	var shown := full.substr(0, int(dlg["shown"]))
	Art.draw_text(self, Vector2(tx, r.position.y + 14), shown, C_TEXT, 2)
	if dlg["mode"] == "say" and dlg["shown"] >= full.length():
		if int(t * 3) % 2 == 0:
			Art.draw_text(self, r.end - Vector2(24, 22), "►", C_HI, 2)
	if dlg["mode"] == "ask" and dlg["shown"] >= full.length():
		var opts: Array = dlg["opts"]
		var w := 0
		for o in opts:
			w = max(w, Art.text_width(str(o), 2))
		var oh := opts.size() * 22 + 14
		var orr := Rect2(r.end.x - w - 52, r.position.y - oh - 6, w + 44, oh)
		panel(orr)
		for i in opts.size():
			var sel: bool = i == dlg["sel"]
			var col := C_HI if sel else C_TEXT
			if sel:
				Art.draw_text(self, orr.position + Vector2(10, 8 + i * 22), "►", C_PINK, 2)
			Art.draw_text(self, orr.position + Vector2(28, 8 + i * 22), str(opts[i]), col, 2)


func _draw_menu() -> void:
	var opts: Array = mnu["opts"]
	var right: Array = mnu["right"]
	var vis := mini(_vis_rows(), opts.size())
	var w := 300
	for i in opts.size():
		var rw := Art.text_width(str(right[i]), 2) + 24 if i < right.size() else 0
		w = max(w, Art.text_width(str(opts[i]), 2) + rw + 60)
	w = mini(w, 600)
	var h: int = 40 + maxi(1, vis) * 24 + 8
	var r := Rect2(320 - w / 2.0, mnu.get("y", 20.0), w, h)
	panel(r)
	Art.draw_text(self, r.position + Vector2(14, 10), str(mnu["title"]), C_HI, 2)
	draw_rect(Rect2(r.position + Vector2(10, 32), Vector2(w - 20, 2)), C_DIM)
	if opts.is_empty():
		Art.draw_text(self, r.position + Vector2(30, 44), "(nothing here)", C_DIM, 2)
	var sc: int = mnu["scroll"]
	for vi in range(vis):
		var i := sc + vi
		if i >= opts.size():
			break
		var yy := r.position.y + 42 + vi * 24
		var sel: bool = i == mnu["sel"]
		if sel:
			draw_rect(Rect2(r.position.x + 8, yy - 3, w - 16, 22), Color("3a2a4a"))
			Art.draw_text(self, Vector2(r.position.x + 12, yy), "►", C_PINK, 2)
		Art.draw_text(self, Vector2(r.position.x + 32, yy), str(opts[i]), C_HI if sel else C_TEXT, 2)
		if i < right.size() and str(right[i]) != "":
			var rs := str(right[i])
			Art.draw_text(self, Vector2(r.end.x - 14 - Art.text_width(rs, 2), yy), rs, C_DIM if not sel else C_TEXT, 2)
	if sc > 0:
		Art.draw_text(self, Vector2(r.end.x - 24, r.position.y + 10), "^", C_DIM, 2)
	if sc + vis < opts.size():
		Art.draw_text(self, Vector2(r.end.x - 24, r.end.y - 18), "v", C_DIM, 2)
	var descs: Array = mnu["descs"]
	if mnu["sel"] < descs.size() and str(descs[mnu["sel"]]) != "":
		var br := BOX
		panel(br)
		var lines := Art.wrap(str(descs[mnu["sel"]]), 48)
		for li in min(4, lines.size()):
			Art.draw_text(self, br.position + Vector2(16, 14 + li * 20), lines[li], C_TEXT, 2)


func _draw_banner() -> void:
	var a: float = clamp(banner["t"] * 3.0, 0.0, 1.0) * clamp((banner["dur"] - banner["t"]) * 3.0, 0.0, 1.0)
	draw_rect(Rect2(0, 120, 640, 100), Color(0.07, 0.05, 0.1, 0.85 * a))
	var col: Color = banner["col"]
	col.a = a
	var wob := sin(t * 6.0) * 2.0
	Art.draw_text_centered(self, 320, 140 + wob, banner["title"], col, 4, true)
	var sub := Color(C_TEXT)
	sub.a = a
	Art.draw_text_centered(self, 320, 190, banner["sub"], sub, 2, true)


func _draw_name() -> void:
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.9))
	Art.draw_text_centered(self, 320, 90, name_mode.get("title", "What's your name?"), C_HI, 3, true)
	var r := Rect2(170, 150, 300, 50)
	panel(r)
	var txt: String = name_mode["text"]
	var cur := "_" if int(t * 2) % 2 == 0 else " "
	Art.draw_text_centered(self, 320, 166, txt + cur, C_TEXT, 3)
	Art.draw_text_centered(self, 320, 230, "Tap the screen to type" if Touch.use_text_popup() else "Type a name, then press ENTER", C_DIM, 2)


func _draw_hud() -> void:
	if G.world == null:
		return
	# left panel: day / time / hp / coins
	var r := Rect2(6, 6, 196, 48)
	draw_rect(r, Color(0.11, 0.08, 0.14, 0.8))
	var night := G.is_night()
	var tcol := Color("9ab8ff") if night else C_HI
	Art.draw_text(self, Vector2(12, 11), "DAY %d" % G.day, C_TEXT, 2)
	Art.draw_text(self, Vector2(84, 11), G.clock_text(), tcol, 2)
	Art.draw_text(self, Vector2(12, 33), "HP", C_PINK, 1)
	bar(Rect2(28, 32, 70, 10), float(G.hp) / G.max_hp(), Color("ff5f7a"))
	Art.draw_text(self, Vector2(104, 31), "%d/%d" % [G.hp, G.max_hp()], C_TEXT, 1)
	Art.draw_text(self, Vector2(150, 31), "©" + G.fmt(G.coins), C_HI, 1)
	Art.draw_text(self, Vector2(150, 42), "Lv%d" % G.lv, C_DIM, 1)
	if night and not G.flag("rumble_over"):
		var pulse := 0.6 + sin(t * 5.0) * 0.4
		Art.draw_text(self, Vector2(12, 58), "CANDY RUMBLE!", Color(1.0, 0.45, 0.6, pulse), 1, true)
	# car panel
	if G.car["owned"] and not Zn.is_zone(G.area):
		var cr := Rect2(470, 6, 164, 36)
		draw_rect(cr, Color(0.11, 0.08, 0.14, 0.8))
		var fuel := float(G.car["fuel"]) / G.car_tank()
		Art.draw_text(self, Vector2(476, 11), "GAS", C_HI, 1)
		bar(Rect2(500, 10, 80, 9), fuel, Color("ffb030") if fuel > 0.25 else Color("ff4f4f"))
		Art.draw_text(self, Vector2(586, 11), "%d" % int(G.car["fuel"]), C_TEXT, 1)
		Art.draw_text(self, Vector2(476, 25), "KART", C_PINK, 1)
		var ch := float(G.car["hp"]) / G.car_max_hp()
		bar(Rect2(506, 24, 74, 9), ch, Color("7fd8ff") if ch > 0.0 else Color("ff4f4f"))
		Art.draw_text(self, Vector2(586, 25), "%d" % int(G.car["hp"]), C_TEXT, 1)
	_draw_minimap()
	# objective
	if not blocking():
		var obj := S.objective()
		if obj != "":
			var w := Art.text_width(obj, 1) + 12
			draw_rect(Rect2(634 - w, 340, w, 14), Color(0.11, 0.08, 0.14, 0.7))
			Art.draw_text(self, Vector2(640 - w, 343), obj, C_DIM, 1)


func _vis_rows() -> int:
	if mnu.is_empty():
		return 8
	if mnu["descs"].size() > 0 and float(mnu.get("y", 20.0)) < 100.0:
		return 7
	return 8


func clear_toasts() -> void:
	toasts.clear()


# ================================================================== MAPS
const MAP_LABELS := ["bank", "rumble_museum", "history", "art", "speedway", "hall", "library", "boutique", "police", "bar", "inn", "realtor", "snack", "garage", "arcade",
	"mansion", "cottage", "diner", "plant", "school", "post", "factory", "taxi", "grill", "shop", "bungalow",
	"townhouse", "loft", "castle", "ranger", "clinic", "news", "petshop", "marina", "houseboat"]
const SHORT := {"hall": "Hall", "library": "Books", "boutique": "Weapons", "police": "Police",
	"bar": "Fizzy Pop", "inn": "Inn", "realtor": "Homes", "snack": "Snacks", "garage": "Garage", "arcade": "Arcade",
	"mansion": "Mansion", "cottage": "Cottage", "diner": "Diner", "plant": "Peppermint Plant", "school": "School",
	"post": "Post", "factory": "Factory", "taxi": "Taxi", "grill": "Grill", "shop": "Shop", "bungalow": "Bungalow",
	"townhouse": "Townhs", "loft": "Loft", "castle": "Castle", "bank": "Bank", "rumble_museum": "Rumble Museum",
	"history": "History Museum", "art": "Art Museum", "speedway": "Speedway",
	"ranger": "Gumdrop Woods", "clinic": "Dentist", "news": "Newspaper", "petshop": "Pets", "marina": "Marina", "houseboat": "Houseboat"}


## Where the minimap is on screen (empty when it's hidden).  Phones tap it to open the map.
func minimap_rect() -> Rect2:
	var w = G.world
	if w == null or w.minimap_tex == null or G.area != "out" or Opt.minimap == 0:
		return Rect2()
	var top := 46.0 if G.car["owned"] else 6.0
	return Rect2(518, top, 116, 76) if Opt.minimap == 1 else Rect2(462, top, 172, 112)


func _draw_minimap() -> void:
	var w = G.world
	var box := minimap_rect()
	if box.size == Vector2.ZERO:
		return
	var tiles: Vector2 = MINI_TILES[mini_zoom]
	var ptile: Vector2 = w.pos / 16.0
	var src := Rect2(ptile - tiles / 2.0, tiles)
	src.position.x = clamp(src.position.x, 0, w.W - tiles.x)
	src.position.y = clamp(src.position.y, 0, w.H - tiles.y)
	draw_rect(box.grow(2), Color("1d1424"))
	draw_texture_rect_region(w.minimap_tex, box, src, Color(1, 1, 1, 0.92))
	if G.is_night():
		draw_rect(box, Color(0.06, 0.04, 0.22, 0.35))
	var k := box.size.x / tiles.x
	# task targets
	for tp in w.task_targets():
		var mp := box.position + (Vector2(tp) + Vector2(0.5, 0.5) - src.position) * k
		mp.x = clamp(mp.x, box.position.x + 3, box.end.x - 3)
		mp.y = clamp(mp.y, box.position.y + 3, box.end.y - 3)
		var col := Color("ff5fa2") if G.task.get("kind", "") == "prank" else Color("ffe066")
		draw_rect(Rect2(mp - Vector2(3, 3), Vector2(6, 6)), Color("1d1424"))
		draw_rect(Rect2(mp - Vector2(2, 2), Vector2(4, 4)), col)
	# car
	if G.car["owned"] and G.car["area"] == "out" and not w.driving:
		var cp: Vector2 = box.position + (w.car_pos() / 16.0 - src.position) * k
		if box.has_point(cp):
			draw_rect(Rect2(cp - Vector2(2, 2), Vector2(5, 4)), Color("7fd8ff"))
	# online friends: a dot with their name (inside a building = at its door)
	if Net.active:
		for rid in Net.remotes:
			var rp: Dictionary = Net.remotes[rid]
			var rt := _remote_tile(rp)
			if rt.x < 0:
				continue
			var mp2 := box.position + (rt - src.position) * k
			mp2.x = clamp(mp2.x, box.position.x + 3, box.end.x - 3)
			mp2.y = clamp(mp2.y, box.position.y + 3, box.end.y - 3)
			draw_circle(mp2, 3.0, Color("1d1424"))
			draw_circle(mp2, 2.2, Color("7fd8ff"))
			var nm := str(rp.get("name", "?"))
			Art.draw_text(self, mp2 + Vector2(-Art.text_width(nm, 1) / 2.0, -11), nm, Color("7fd8ff"), 1, true)
	# player
	var pp := box.position + (ptile - src.position) * k
	draw_circle(pp, 3.5, Color("1d1424"))
	draw_circle(pp, 2.5, Color("ffffff") if int(t * 3) % 2 == 0 else Color("ffe066"))
	Art.draw_text(self, box.position + Vector2(3, box.size.y - 9), "Tap = map  +/-" if Touch.active and Opt.touch_tapmenus else "M: map  +/-", Color(1, 1, 1, 0.7), 1, true)


## Where an online friend is, in map tiles (or (-1,-1) if unknown).
func _remote_tile(rp: Dictionary) -> Vector2:
	if not rp.has("pos"):
		return Vector2(-1, -1)
	var area := str(rp.get("area", ""))
	if area == "out":
		return (rp["pos"] as Vector2) / 16.0
	var w = G.world
	if w and w.bld_by_id.has(area):
		var d: Vector2i = w.building_door(area)
		return Vector2(d) + Vector2(0.5, 1.0)
	return Vector2(-1, -1)


var map_zoom := 2.7
var map_center := Vector2.ZERO
const MAP_VIEW := Rect2(10, 26, 620, 312)
const MINI_TILES := [Vector2(30, 20), Vector2(58, 38), Vector2(110, 72)]
var mini_zoom := 1
const REGION_LABELS := [["SUGAR FLATS", Vector2(122, 20)], ["GUMDROP WOODS", Vector2(122, 70)], ["LAKE LOLLIPOP", Vector2(70, 151)],
	["GINGERBREAD VILLAGE", Vector2(48, 194)], ["FROSTING FIELDS", Vector2(122, 196)], ["CHOCOLATE DESERT", Vector2(76, 270)],
	["PEPPERMINT PEAKS", Vector2(205, 140)], ["PEPPERMINT PLANT", Vector2(185, 8)], ["BUBBLEGUM BAY", Vector2(48, 90)]]


func _map_fit_zoom() -> float:
	var w = G.world
	return minf(MAP_VIEW.size.x / float(w.W), MAP_VIEW.size.y / float(w.H))


## Called when the big map opens: centered on you, medium zoom.
func _map_open() -> void:
	var w = G.world
	var ppos: Vector2 = w.pos
	if G.area != "out" and w.bld_by_id.has(G.area):
		var d: Vector2i = w.building_door(G.area)
		ppos = Vector2(d.x * 16 + 8, d.y * 16 + 8)
	map_center = ppos / 16.0
	map_zoom = 2.7


func _map_input(delta: float) -> void:
	var w = G.world
	var zooms := [_map_fit_zoom(), 1.6, 2.7, 4.5, 7.0]
	var zi := 0
	for i in zooms.size():
		if map_zoom >= float(zooms[i]) - 0.01:
			zi = i
	if G.take("zoom_in") or G.take("ok"):
		map_zoom = zooms[mini(zi + 1, zooms.size() - 1)]
		Sfx.play("blip")
	if G.take("zoom_out"):
		map_zoom = zooms[maxi(zi - 1, 0)]
		Sfx.play("blip")
	var v := Vector2.ZERO
	if G.held("left"): v.x -= 1
	if G.held("right"): v.x += 1
	if G.held("up"): v.y -= 1
	if G.held("down"): v.y += 1
	map_center += v * delta * 260.0 / map_zoom
	var half := MAP_VIEW.size / map_zoom / 2.0
	var mx := Vector2(w.W, w.H)
	map_center.x = clampf(map_center.x, half.x, mx.x - half.x) if half.x * 2.0 < mx.x else mx.x / 2.0
	map_center.y = clampf(map_center.y, half.y, mx.y - half.y) if half.y * 2.0 < mx.y else mx.y / 2.0


func _map_pt(tile: Vector2) -> Vector2:
	var vs := MAP_VIEW.size / map_zoom
	var src_pos := map_center - vs / 2.0
	return MAP_VIEW.position + (tile - src_pos) * map_zoom


func _map_view_ok(p: Vector2) -> bool:
	return MAP_VIEW.grow(-2).has_point(p)


func _draw_full_map() -> void:
	var w = G.world
	draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.95))
	if w == null or w.minimap_tex == null:
		return
	var vs := MAP_VIEW.size / map_zoom
	var src := Rect2(map_center - vs / 2.0, vs)
	var clip := src.intersection(Rect2(Vector2.ZERO, Vector2(w.W, w.H)))
	draw_rect(MAP_VIEW.grow(3), C_EDGE)
	draw_rect(MAP_VIEW, Color("1d1424"))
	if clip.size.x > 0 and clip.size.y > 0:
		draw_texture_rect_region(w.minimap_tex, Rect2(_map_pt(clip.position), clip.size * map_zoom), clip)
	Art.draw_text(self, Vector2(12, 6), "MAP", C_HI, 2)
	Art.draw_text(self, Vector2(70, 10), "Arrows: move   +/- or Z: zoom   M/X: close", C_DIM, 1)
	var placed: Array = []
	if map_zoom >= 1.5:
		for id in MAP_LABELS:
			var b: Dictionary = w.bld_by_id.get(id, {})
			if b.is_empty():
				continue
			var c := _map_pt(Vector2(b["x"] + b["w"] / 2.0, b["y"] + b["h"] / 2.0))
			if not _map_view_ok(c):
				continue
			var label: String = SHORT.get(id, id)
			var lw := Art.text_width(label, 1)
			var r := Rect2(c.x - lw / 2.0 - 2, c.y - 5, lw + 4, 10)
			var tries := 0
			while tries < 6:
				var hit := false
				for pr in placed:
					if (pr as Rect2).intersects(r):
						hit = true
				if not hit:
					break
				r.position.y += 11 if tries % 2 == 0 else -22
				tries += 1
			placed.append(r)
			draw_rect(r, Color(0.11, 0.08, 0.14, 0.85))
			Art.draw_text(self, r.position + Vector2(2, 1), label, Color("fffaf0"), 1)
	for rl in REGION_LABELS:
		var rp := _map_pt(rl[1])
		if _map_view_ok(rp):
			Art.draw_text_centered(self, rp.x, rp.y, rl[0], Color(1, 1, 1, 0.75), 1 if map_zoom < 4.0 else 2, true)
	for tp in w.task_targets():
		var mp := _map_pt(Vector2(tp) + Vector2(0.5, 0.5))
		if _map_view_ok(mp):
			draw_circle(mp, 5, Color("1d1424"))
			draw_circle(mp, 4, Color("ffe066") if G.task.get("kind", "") != "prank" else Color("ff5fa2"))
	if G.car["owned"] and G.car["area"] == "out":
		var cp: Vector2 = _map_pt(w.car_pos() / 16.0)
		if _map_view_ok(cp):
			draw_rect(Rect2(cp - Vector2(4, 3), Vector2(8, 6)), Color("7fd8ff"))
			Art.draw_text(self, cp + Vector2(6, -4), "kart", Color("7fd8ff"), 1)
	if Net.active:
		for rid in Net.remotes:
			var rp2: Dictionary = Net.remotes[rid]
			var rt := _remote_tile(rp2)
			if rt.x < 0:
				continue
			var rmp := _map_pt(rt)
			if _map_view_ok(rmp):
				draw_circle(rmp, 5, Color("1d1424"))
				draw_circle(rmp, 3.8, Color("7fd8ff"))
				Art.draw_text(self, rmp + Vector2(7, -4), str(rp2.get("name", "?")), Color("7fd8ff"), 1, true)
	var ppos: Vector2 = w.pos
	if G.area != "out" and w.bld_by_id.has(G.area):
		var d: Vector2i = w.building_door(G.area)
		ppos = Vector2(d.x * 16 + 8, d.y * 16 + 8)
	var pp := _map_pt(ppos / 16.0)
	if _map_view_ok(pp):
		draw_circle(pp, 6, Color("1d1424"))
		draw_circle(pp, 4.5, Color("ffffff") if int(t * 3) % 2 == 0 else Color("ff5fa2"))
		Art.draw_text(self, pp + Vector2(8, -4), "YOU", Color("ffffff"), 1, true)
	else:
		var dirv := (pp - MAP_VIEW.get_center()).normalized()
		var edge := MAP_VIEW.get_center() + dirv * Vector2(290, 140)
		draw_circle(edge, 7, Color("ff5fa2"))
		Art.draw_text(self, edge + Vector2(-8, 9), "YOU", Color("ffffff"), 1, true)
