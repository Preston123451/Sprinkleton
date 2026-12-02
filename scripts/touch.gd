extends CanvasLayer
## On-screen touch controls for phones and tablets.  Autoload "Touch".
## They press the same input actions as the keyboard ("up", "ok", ...), so the rest of
## the game doesn't know or care.  Shown on iPhone/Android, or as soon as the screen
## is touched; hidden again when a real keyboard key is pressed.

const PAD_DEAD := 10.0              # tiny wiggles in the middle don't move you
const SIDE := 128.0                 # width of each side panel in "wide phone" layout (viewport px)
const SLIDE_TAP := 14.0             # slide & tap: a finger that moves less than this is a tap
const SLIDE_R := 46.0               # slide & tap: radius of the floating stick
const SLIDE_STEP := 40.0            # slide & tap: keep sliding this far = one more menu step
const TAP_MS := 450                 # slide & tap: longer than this isn't a tap

# These are set by _layout() to fit the screen (all in viewport pixels).
var pad_c := Vector2(78, 282)       # D-pad centre
var pad_r := 60.0                   # D-pad radius
var round_btns := []                # [action, centre, radius, label]
var pills := []                     # [action, rect, label]
var game_rect := Rect2(0, 0, 640, 360)   # where the 640x360 game is drawn
var wide := false                   # true: game shrunk into the middle, controls in side panels
var tall := false                   # true: game at the top, controls in a strip under it (iPad)

signal tapped   # any finger touched the screen

var active := false
var _held := {}          # finger index -> Array of actions that finger is holding
var _pad_vec := Vector2.ZERO
var _press_frame := {}   # action -> frame it was pressed (for quick taps)
var _canvas: Node2D
var _slide := {}         # slide & tap: finger index -> {start, o (stick centre), last, t, max, gp}
# v1.3
var _game := {}          # fingers on the game itself: index -> {gp (start, game px), glast, t, max, acc}
var _gest := {"n": 0, "max": 0, "t": 0, "moved": false}   # 2/3-finger taps
var _pad_home := Vector2.ZERO   # floating D-pad: where it sits when no thumb is on it
var _float_finger := -1
var _last_touch := 0     # msec of the last touch (fade when idle)
var _fade := 1.0
var _last_hp := -1
var _pinch := 0.0
var _minif := {}          # v1.4: fingers playing a mini game directly        # big map: finger distance at the last zoom step
var _win: JavaScriptObject = null
var _backs := -1


func _ready() -> void:
	layer = 120
	process_mode = Node.PROCESS_MODE_ALWAYS
	_canvas = Node2D.new()
	_canvas.draw.connect(_draw_controls)
	add_child(_canvas)
	get_tree().root.size_changed.connect(_layout)
	_set_active(OS.has_feature("web_ios") or OS.has_feature("web_android") or OS.has_feature("mobile"))


## Fit the game + controls to the screen.  On wide phones the game shrinks into the middle
## and the controls get their own side panels, so they never cover the text.
func _layout() -> void:
	var root := get_tree().root
	if not active:
		root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
		root.global_canvas_transform = Transform2D.IDENTITY
		transform = Transform2D.IDENTITY
		wide = false
		tall = false
		_default_controls()
		return
	root.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_EXPAND
	var vs := root.get_visible_rect().size
	if vs.x <= 0 or vs.y <= 0:
		return
	var s := minf((vs.x - SIDE * 2.0) / 640.0, vs.y / 360.0)
	wide = s >= 0.72 and not Opt.touch_bigger
	tall = false
	if not wide:
		# Not much room at the sides.  Full-width game; if there's a strip left under it
		# (iPads, 4:3), the controls go there, otherwise on top of the game (16:9).
		s = minf(vs.x / 640.0, vs.y / 360.0)
		tall = vs.y - 360.0 * s >= 96.0
	var size := Vector2(640, 360) * s
	var off := ((vs - size) / 2.0).floor()
	if tall:
		off.y = 0.0
	game_rect = Rect2(off, size)
	root.global_canvas_transform = Transform2D(0.0, Vector2(s, s), 0.0, off)
	# global_canvas_transform moves every layer, this one too: undo it so controls use screen pixels
	transform = root.global_canvas_transform.affine_inverse()
	if wide:
		var lw := off.x                    # left panel width
		var rx := off.x + size.x           # right panel starts here
		var rw := vs.x - rx
		pad_r = minf(lw * 0.42, 62.0)
		pad_c = Vector2(lw / 2.0, vs.y - pad_r - 34.0)
		var a_r := minf(rw * 0.2, 28.0)
		round_btns = [
			["ok", Vector2(rx + rw * 0.70, vs.y - a_r - 58.0), a_r, "A"],
			["cancel", Vector2(rx + rw * 0.30, vs.y - a_r * 0.8 - 22.0), a_r * 0.8, "B"],
		]
		if Opt.touch_quick:
			round_btns.append(["_run", Vector2(rx + rw * 0.32, vs.y - a_r * 2.5 - 58.0), a_r * 0.6, "RUN"])
		var pw := minf(rw - 24.0, 64.0)
		var px := rx + (rw - pw) / 2.0
		pills = [
			["menu", Rect2(px, 14, pw, 26), "MENU"],
			["map", Rect2(px, 48, pw, 26), "MAP"],
			["car", Rect2(px, 82, pw, 26), "CAR"],
			["zoom_in", Rect2(px, 116, pw / 2.0 - 3.0, 26), "+"],
			["zoom_out", Rect2(px + pw / 2.0 + 3.0, 116, pw / 2.0 - 3.0, 26), "-"],
		]
	elif tall:
		var top := size.y                  # the strip under the game
		var h := vs.y - top
		pad_r = minf(h * 0.44, 62.0)
		pad_c = Vector2(pad_r + 18.0, top + h / 2.0)
		var a_r := minf(h * 0.24, 28.0)
		round_btns = [
			["ok", Vector2(vs.x - a_r - 16.0, top + h * 0.40), a_r, "A"],
			["cancel", Vector2(vs.x - a_r * 2.0 - 46.0, top + h * 0.66), a_r * 0.8, "B"],
		]
		if Opt.touch_quick:
			round_btns.append(["_run", Vector2(vs.x - a_r * 2.0 - 46.0, top + h * 0.22), a_r * 0.6, "RUN"])
		var cx := vs.x / 2.0
		var y := top + (h - 26.0 * 2 - 8.0) / 2.0
		pills = [
			["menu", Rect2(cx - 100, y, 64, 26), "MENU"],
			["map", Rect2(cx - 32, y, 64, 26), "MAP"],
			["car", Rect2(cx + 36, y, 64, 26), "CAR"],
			["zoom_in", Rect2(cx - 32, y + 34, 30, 26), "+"],
			["zoom_out", Rect2(cx + 2, y + 34, 30, 26), "-"],
		]
	else:
		_default_controls()
		# same spots as on a 640x360 screen, moved/scaled with the game
		pad_c = game_rect.position + pad_c * s
		pad_r *= s
		for b in round_btns:
			b[1] = game_rect.position + (b[1] as Vector2) * s
			b[2] *= s
		for p in pills:
			var r: Rect2 = p[1]
			p[1] = Rect2(game_rect.position + r.position * s, r.size * s)
	_resize_and_mirror(vs)
	_pad_home = pad_c
	_float_finger = -1
	_canvas.queue_redraw()


## Settings: button size (each group grows around its own middle) and left-handed (mirror).
func _resize_and_mirror(vs: Vector2) -> void:
	var k := Opt.touch_scale()
	if k != 1.0:
		pad_r *= k
		var mid := Vector2.ZERO
		for b in round_btns:
			mid += b[1]
		mid /= maxf(1.0, round_btns.size())
		for b in round_btns:
			b[1] = mid + ((b[1] as Vector2) - mid) * k
			b[2] *= k
		var box := Rect2()
		for j in pills.size():
			box = pills[j][1] if j == 0 else box.merge(pills[j][1])
		var c := box.get_center()
		for pl in pills:
			var r: Rect2 = pl[1]
			pl[1] = Rect2(c + (r.position - c) * k, r.size * k)
	# Settings: button height (not in the iPad strip, there's no room) and notch space
	var hy: float = Opt.TOUCH_HEIGHTS[Opt.touch_height][1]
	var ex: float = Opt.TOUCH_EDGES[Opt.touch_edge][1]
	if tall:
		hy = 0.0
	pad_c += Vector2(ex, hy)
	for b in round_btns:
		b[1] = (b[1] as Vector2) + Vector2(-ex, hy)
	for pl in pills:
		pl[1] = Rect2((pl[1] as Rect2).position + Vector2(-ex, 0), (pl[1] as Rect2).size)
	# keep everything on the screen
	pad_c = pad_c.clamp(Vector2(pad_r + 4, pad_r + 4), vs - Vector2(pad_r + 4, pad_r + 4))
	var shift := Vector2.ZERO
	for b in round_btns:
		var r: float = b[2]
		var cc: Vector2 = b[1]
		shift.x = minf(shift.x, vs.x - 4 - r - cc.x)
		shift.y = minf(shift.y, vs.y - 4 - r - cc.y)
	for b in round_btns:
		b[1] = (b[1] as Vector2) + shift
	shift = Vector2.ZERO
	for pl in pills:
		var r: Rect2 = pl[1]
		shift.x = minf(shift.x, vs.x - 4 - r.end.x)
		shift.y = maxf(shift.y, 4 - r.position.y)
	for pl in pills:
		pl[1] = Rect2((pl[1] as Rect2).position + shift, (pl[1] as Rect2).size)
	if Opt.touch_lefty:
		pad_c.x = vs.x - pad_c.x
		for b in round_btns:
			b[1] = Vector2(vs.x - b[1].x, b[1].y)
		for pl in pills:
			var r: Rect2 = pl[1]
			pl[1] = Rect2(vs.x - r.end.x, r.position.y, r.size.x, r.size.y)


## Re-read the settings (called by the Settings menu).
func refresh() -> void:
	for f in _held.keys():
		_release_finger(f)
	_slide.clear()
	_game.clear()
	_minif.clear()
	_layout()


func slide_mode() -> bool:
	return Opt.touch_style == 1


func floating() -> bool:
	return Opt.touch_style == 2


func slide_step() -> float:
	return [58.0, SLIDE_STEP, 26.0][Opt.touch_sens]


func _default_controls() -> void:
	pad_c = Vector2(78, 282)
	pad_r = 60.0
	round_btns = [["ok", Vector2(592, 290), 28.0, "A"], ["cancel", Vector2(536, 324), 22.0, "B"]]
	if Opt.touch_quick and active:
		round_btns.append(["_run", Vector2(536, 254), 16.0, "RUN"])
	pills = [
		["menu", Rect2(584, 132, 52, 24), "MENU"],
		["map", Rect2(584, 162, 52, 24), "MAP"],
		["car", Rect2(584, 192, 52, 24), "CAR"],
		["zoom_in", Rect2(584, 222, 24, 24), "+"],
		["zoom_out", Rect2(612, 222, 24, 24), "-"],
	]


## True when names etc. should be typed with the phone's own keyboard (a pop-up box).
func use_text_popup() -> bool:
	return active and OS.has_feature("web")


## Ask for text with the browser's pop-up box (which brings up the phone keyboard).
## Returns "" if the player cancelled.
func popup_text(title: String, max_len: int) -> String:
	var r = JavaScriptBridge.eval("(function(){var v=window.prompt(%s,'');return v===null?'':v;})()" % JSON.stringify(title))
	var out := ""
	for ch in str(r if r != null else "").strip_edges():
		var c := ch.unicode_at(0)
		if c >= 32 and c < 127 and out.length() < max_len:
			out += ch
	return out.strip_edges()


func _input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and active:
		_set_active(false)   # a real keyboard showed up
		return
	if event is InputEventScreenTouch:
		var t: InputEventScreenTouch = event
		if t.pressed:
			if not active:
				_set_active(true)
			_last_touch = Time.get_ticks_msec()
			var pos := _screen_pos(t.position)
			if _held.has(t.index) or _slide.has(t.index):
				_finger_up(t.index)   # (a lost "finger up": start fresh)
			var free := _button_at(pos).is_empty()
			var mg = _mini_target()
			if free and mg != null and (slide_mode() or pos.distance_to(pad_c) > pad_r * 1.25):
				_minif[t.index] = true
				mg.touch_press(t.position)
				tapped.emit()
				get_viewport().set_input_as_handled()
				return
			if free and floating() and _float_finger < 0 and _in_float_zone(pos) and not _ui_taps():
				_float_finger = t.index
				pad_c = pos.clamp(Vector2(pad_r, pad_r), get_tree().root.get_visible_rect().size - Vector2(pad_r, pad_r))
				_finger_at(t.index, pos)
			elif slide_mode() and free:
				_slide_start(t.index, pos)
				_slide[t.index]["gp"] = t.position
				_gest_down()
			else:
				_finger_at(t.index, pos)
				if _held.get(t.index, []) == ["_none"]:
					_game[t.index] = {"gp": t.position, "glast": t.position, "t": Time.get_ticks_msec(), "max": 0.0, "acc": 0.0}
					_gest_down()
					_pinch = 0.0
			tapped.emit()
		elif _minif.has(t.index):
			_minif.erase(t.index)
			var mg2 = _mini_target()
			if mg2 != null and _minif.is_empty():
				mg2.touch_release()
		else:
			_finger_up(t.index)
		get_viewport().set_input_as_handled()
	elif event is InputEventScreenDrag and active:
		var d: InputEventScreenDrag = event
		_last_touch = Time.get_ticks_msec()
		if _minif.has(d.index):
			var mg3 = _mini_target()
			if mg3 != null:
				mg3.touch_drag(d.position)
		elif _slide.has(d.index):
			_slide_move(d.index, _screen_pos(d.position))
			if (_slide[d.index]["max"] as float) >= SLIDE_TAP:
				_gest["moved"] = true
		elif _game.has(d.index):
			_game_move(d.index, d.position)
		elif _held.has(d.index):
			_finger_at(d.index, _screen_pos(d.position))
		get_viewport().set_input_as_handled()


func _finger_up(index: int) -> void:
	if _slide.has(index):
		_slide_end(index)
		_gest_up()
	elif _game.has(index):
		var g: Dictionary = _game[index]
		_game.erase(index)
		_release_finger(index)
		if g["max"] < SLIDE_TAP and Time.get_ticks_msec() - int(g["t"]) <= TAP_MS:
			_tap(g["gp"], false)
		_gest_up()
	else:
		_release_finger(index)
		if index == _float_finger:
			_float_finger = -1
			pad_c = _pad_home
			_canvas.queue_redraw()


## Touch events arrive in the (shrunk, moved) game's coordinates; the controls live in
## screen (viewport) coordinates, so convert back.
func _screen_pos(p: Vector2) -> Vector2:
	return get_tree().root.global_canvas_transform * p


func _set_active(on: bool) -> void:
	active = on
	_canvas.visible = on
	if not on:
		for f in _held.keys():
			_release_finger(f)
		_slide.clear()
	_layout()


## Work out what a finger at `pos` should be holding, and press/release to match.
func _finger_at(index: int, pos: Vector2) -> void:
	var want: Array = []
	var was: Array = _held.get(index, [])
	var on_pad := not slide_mode() and (pos.distance_to(pad_c) <= pad_r * 1.25 or (was.size() > 0 and _is_dir(was[0])))
	if on_pad:
		var v := pos - pad_c
		_pad_vec = v.limit_length(pad_r * 0.6) if v.length() > PAD_DEAD else Vector2.ZERO
		want = _dirs(v)
	elif was.is_empty():
		want = _button_at(pos)
		if want.is_empty():
			want.append("_none")   # a tap on the game itself: ignore this finger
	else:
		want = was               # buttons stay held until the finger lifts
	_set_held(index, want)


## The buttons under a finger (in slide & tap mode there's no D-pad and no A button).
func _button_at(pos: Vector2) -> Array:
	var out := []
	for b in round_btns:
		if slide_mode() and b[0] == "ok":
			continue
		if pos.distance_to(b[1]) <= b[2] * 1.3:
			out.append(b[0])
	for p in pills:
		if (p[1] as Rect2).grow(4).has_point(pos):
			out.append(p[0])
	return out


## 8 directions from a thumb offset: each diagonal also holds both of its neighbours.
func _dirs(v: Vector2) -> Array:
	var want := []
	if v.length() <= PAD_DEAD:
		return want
	var ang := rad_to_deg(v.angle())   # 0 = right, 90 = down
	if ang > -67.5 and ang < 67.5: want.append("right")
	if ang > 112.5 or ang < -112.5: want.append("left")
	if ang > 22.5 and ang < 157.5: want.append("down")
	if ang < -22.5 and ang > -157.5: want.append("up")
	return want


func _set_held(index: int, want: Array) -> void:
	var was: Array = _held.get(index, [])
	_held[index] = want
	for a in was:
		if not want.has(a) and a != "_none" and a != "_run":
			_release_action(a)
	for a in want:
		if not was.has(a) and a != "_none":
			if a == "_run":
				_toggle_run()
				continue
			Input.action_press(a)
			_press_frame[a] = Engine.get_process_frames()
			if not _is_dir(a):
				buzz(12)
	_canvas.queue_redraw()


func _release_finger(index: int) -> void:
	var was: Array = _held.get(index, [])
	_held.erase(index)
	for a in was:
		if a != "_none" and a != "_run":
			_release_action(a)
		if _is_dir(a):
			_pad_vec = Vector2.ZERO
	_canvas.queue_redraw()


## Let go of an action -- but a super quick tap still has to last a couple of frames,
## or the game never sees it (a press + release in the same frame doesn't count).
func _release_action(a: String) -> void:
	if Engine.get_process_frames() - int(_press_frame.get(a, -100)) < 2:
		await get_tree().process_frame
		await get_tree().process_frame
		if _pressed(a):
			return   # another finger (or the same one again) is holding it now
	Input.action_release(a)


# ---------------------------------------------------------------- slide & tap
## A finger went down on the game: it's a tap (A) unless it slides, then it's a stick.
func _slide_start(index: int, pos: Vector2) -> void:
	_slide[index] = {"start": pos, "o": pos, "last": pos, "t": Time.get_ticks_msec(), "max": 0.0}
	_held[index] = []


func _slide_move(index: int, pos: Vector2) -> void:
	var s: Dictionary = _slide[index]
	s["max"] = maxf(s["max"], pos.distance_to(s["start"]))
	if s["max"] < SLIDE_TAP:
		return
	# the stick's middle follows the finger, so turning around works right away
	var v: Vector2 = pos - s["o"]
	if v.length() > SLIDE_R:
		s["o"] = pos - v.normalized() * SLIDE_R
		v = pos - s["o"]
	var want := _dirs(v)
	var was: Array = _held.get(index, [])
	if want != was:
		s["last"] = pos
		_set_held(index, want)
	elif not want.is_empty() and (pos - (s["last"] as Vector2)).dot(v.normalized()) > slide_step():
		# kept sliding the same way: one more step (scrolls through menus)
		s["last"] = pos
		for a in want:
			G.inject[a] = true
	_canvas.queue_redraw()


func _slide_end(index: int) -> void:
	var s: Dictionary = _slide[index]
	_slide.erase(index)
	_release_finger(index)
	if s["max"] < SLIDE_TAP and Time.get_ticks_msec() - int(s["t"]) <= TAP_MS:
		_tap(s.get("gp", Vector2(320, 180)), true)   # a tap = the A button (or the menu row you tapped)
	_canvas.queue_redraw()


func _press_ok() -> void:
	Input.action_press("ok")
	_press_frame["ok"] = Engine.get_process_frames()
	_release_action("ok")


func _is_dir(a: String) -> bool:
	return a in ["up", "down", "left", "right"]


func _pressed(a: String) -> bool:
	for f in _held:
		if (_held[f] as Array).has(a):
			return true
	return false


# ================================================================== key names -> buttons
const KEY_NAMES := {"Z": "A", "X": "B", "C": "MENU", "F": "CAR", "M": "MAP", "T": "chat", "Q": "emote"}
var _key_cache := {}
var _rules: Array = []


## Rewrites keyboard hints for touch players: "press Z" -> "tap A", "F next to it" -> "CAR"...
## Called by Art when drawing text, only while the touch controls are showing.
func keys(text: String) -> String:
	if _key_cache.has(text):
		return _key_cache[text]
	if _rules.is_empty():
		_build_rules()
	var out := text
	for r in _rules:
		var re: RegEx = r[0]
		if r[1] is String:
			out = re.sub(out, r[1], true)
		else:
			var parts := ""
			var last := 0
			for m in re.search_all(out):
				parts += out.substr(last, m.get_start() - last) + (r[1] as Callable).call(m)
				last = m.get_end()
			out = parts + out.substr(last)
	if _key_cache.size() > 4000:
		_key_cache.clear()
	_key_cache[text] = out
	return out


func _build_rules() -> void:
	var fixed := [
		["Arrows ?/ ?WASD", "D-pad"], ["\\bArrows\\b", "D-pad"],
		["Z or Enter", "A"], ["X or Shift", "B"], ["C or Esc", "MENU"],
		["\\+/- or Z: zoom", "+/-: zoom"], ["M/X: close", "B: close"], ["\\(Esc = cancel\\)", ""],
		["Type a name, then press ENTER", "Tap the screen to type"],
	]
	for f in fixed:
		var re := RegEx.new()
		re.compile(f[0])
		_rules.append([re, f[1]])
	var press := RegEx.new()   # "press Z" / "Hold X" / "Press F"
	press.compile("\\b([Pp]ress|PRESS|[Hh]old) ([ZXCFMTQ])\\b")
	_rules.append([press, func(m: RegExMatch) -> String:
		var verb := m.get_string(1)
		if verb.to_lower() == "press":
			verb = "Tap" if verb == "Press" else ("TAP" if verb == "PRESS" else "tap")
		return verb + " " + KEY_NAMES[m.get_string(2)]])
	var label := RegEx.new()   # "Z = change", "Z: OK", "X: back"
	label.compile("(?<![A-Za-z])([ZXCFM])(?= ?[:=] )")
	_rules.append([label, func(m: RegExMatch) -> String: return KEY_NAMES[m.get_string(1)]])
	var lone_z := RegEx.new()  # "Arrows pick, Z SMASHES!" - a lone Z is always the OK key
	lone_z.compile("(?<![A-Za-z'-])Z(?![A-Za-z'-])")
	_rules.append([lone_z, "A"])
	var lone_x := RegEx.new()  # "Z use item   X Sugar Boost" - every lone X in the game is the back key
	lone_x.compile("(?<![A-Za-z'-])X(?![A-Za-z'-])")
	_rules.append([lone_x, "B"])
	var nextto := RegEx.new()  # "F next to land", "Kart in/out: F", "Map: M"
	nextto.compile("(?<![A-Za-z])([FM])(?= next to|$|\\)|\\.|,)")
	_rules.append([nextto, func(m: RegExMatch) -> String: return KEY_NAMES[m.get_string(1)]])


# ================================================================== drawing
func _draw_controls() -> void:
	var ci := _canvas
	var edge := Color(1, 1, 1, 0.45)
	var fill := Color(0.1, 0.07, 0.14, 0.35)
	var lit := Color(1, 0.88, 0.4, 0.55)
	var txt := Color(1, 1, 1, 0.85)
	if wide or tall:
		# side panels (also hide anything the game draws past its own edges)
		var vs := get_tree().root.get_visible_rect().size
		var bg := Color("120d1a")
		var g := game_rect
		ci.draw_rect(Rect2(0, 0, g.position.x, vs.y), bg)
		ci.draw_rect(Rect2(g.end.x, 0, vs.x - g.end.x, vs.y), bg)
		ci.draw_rect(Rect2(g.position.x, 0, g.size.x, g.position.y), bg)
		ci.draw_rect(Rect2(g.position.x, g.end.y, g.size.x, vs.y - g.end.y), bg)
		ci.draw_rect(g.grow(1), Color(1, 1, 1, 0.12), false, 1.0)
		fill = Color(1, 1, 1, 0.06)
		edge = Color(1, 1, 1, 0.35)
	# Settings: see-through buttons
	var k := Opt.touch_opacity / 100.0 * _fade
	edge.a *= k
	fill.a *= k
	lit.a *= k
	txt.a *= k
	if slide_mode():
		_draw_slide(ci, edge, fill, txt)
	elif floating() and _float_finger < 0 and not _ui_taps():
		# the floating D-pad waits (faint) at home until a thumb lands
		_draw_pad(ci, Color(edge, edge.a * 0.45), Color(fill, fill.a * 0.45), lit)
	else:
		_draw_pad(ci, edge, fill, lit)
	# A / B (and RUN)
	for b in round_btns:
		if slide_mode() and b[0] == "ok":
			continue
		var on: bool = _pressed(b[0]) or (b[0] == "_run" and Opt.auto_run)
		ci.draw_circle(b[1], b[2], lit if on else fill)
		ci.draw_arc(b[1], b[2], 0, TAU, 40, edge, 2.0)
		Art.draw_text_centered(ci, b[1].x, b[1].y - (7 if b[3].length() == 1 else 4), b[3], txt, 2 if b[3].length() == 1 else 1)
	# small pills
	for p in pills:
		var r: Rect2 = p[1]
		ci.draw_rect(r, lit if _pressed(p[0]) else fill)
		ci.draw_rect(r, edge, false, 1.5)
		Art.draw_text_centered(ci, r.get_center().x, r.get_center().y - 4, p[2], txt, 1)


## Slide & tap: a ring under each sliding finger, and a little hint where the D-pad was.
func _draw_slide(ci: Node2D, edge: Color, fill: Color, txt: Color) -> void:
	var sliding := false
	for f in _slide:
		var s: Dictionary = _slide[f]
		if s["max"] < SLIDE_TAP:
			continue
		sliding = true
		ci.draw_circle(s["o"], SLIDE_R, fill)
		ci.draw_arc(s["o"], SLIDE_R, 0, TAU, 40, edge, 2.0)
		var dv := Vector2.ZERO
		for a in _held.get(f, []):
			dv += {"up": Vector2.UP, "down": Vector2.DOWN, "left": Vector2.LEFT, "right": Vector2.RIGHT}[a]
		ci.draw_circle((s["o"] as Vector2) + dv.normalized() * SLIDE_R * 0.6, 14, Color(1, 1, 1, 0.3 * txt.a))
	if not sliding and (wide or tall):
		var hint := Color(txt, txt.a * 0.6)
		Art.draw_text_centered(ci, pad_c.x, pad_c.y - 18, "Slide to", hint, 1)
		Art.draw_text_centered(ci, pad_c.x, pad_c.y - 6, "move", hint, 1)
		Art.draw_text_centered(ci, pad_c.x, pad_c.y + 10, "Tap = A", hint, 1)


func _draw_pad(ci: Node2D, edge: Color, fill: Color, lit: Color) -> void:
	# D-pad: a ring, four arrows, and a knob that follows your thumb
	ci.draw_circle(pad_c, pad_r, fill)
	ci.draw_arc(pad_c, pad_r, 0, TAU, 48, edge, 2.0)
	for d in [["up", Vector2(0, -1)], ["down", Vector2(0, 1)], ["left", Vector2(-1, 0)], ["right", Vector2(1, 0)]]:
		var dir: Vector2 = d[1]
		var tip := pad_c + dir * (pad_r - 8)
		var side := Vector2(-dir.y, dir.x) * 9
		var base := tip - dir * 13
		ci.draw_colored_polygon(PackedVector2Array([tip, base + side, base - side]), lit if _pressed(d[0]) else edge)
	ci.draw_circle(pad_c + _pad_vec, 16, Color(1, 1, 1, 0.3 * edge.a / 0.45))


# ================================================================== v1.3 phone extras
## Floating D-pad: thumbs on this side of the screen grab the D-pad.
func _in_float_zone(pos: Vector2) -> bool:
	var vs := get_tree().root.get_visible_rect().size
	return pos.x < vs.x * 0.45 if not Opt.touch_lefty else pos.x > vs.x * 0.55


## True while a menu / talking / the map is up and tapping it should work.
func _ui_taps() -> bool:
	return Opt.touch_tapmenus and G.ui != null and (not G.ui.mnu.is_empty() or not G.ui.dlg.is_empty() or G.ui.map_mode)


## A finger on the game itself moved: drag the big map, pinch to zoom, drag menus to scroll.
func _game_move(index: int, gpos: Vector2) -> void:
	var g: Dictionary = _game[index]
	var glast: Vector2 = g["glast"]
	g["glast"] = gpos
	var k := get_tree().root.global_canvas_transform.get_scale().x
	g["max"] = maxf(g["max"], gpos.distance_to(g["gp"]) * k)
	if g["max"] < SLIDE_TAP:
		return
	_gest["moved"] = true
	var ui = G.ui
	if ui == null:
		return
	if ui.map_mode and Opt.touch_gestures:
		if _game.size() >= 2:
			var pts := []
			for f in _game:
				pts.append(_game[f]["glast"])
			var dist: float = (pts[0] as Vector2).distance_to(pts[1])
			if _pinch <= 0.0:
				_pinch = dist
			elif dist > _pinch * 1.3:
				G.inject["zoom_in"] = true
				_pinch = dist
			elif dist < _pinch / 1.3:
				G.inject["zoom_out"] = true
				_pinch = dist
		else:
			ui.map_center -= (gpos - glast) / ui.map_zoom
		return
	if Opt.touch_tapmenus and (not ui.mnu.is_empty() or ui.dlg.get("mode", "") == "ask"):
		g["acc"] = float(g["acc"]) + (gpos.y - glast.y)
		if absf(g["acc"]) >= 22.0:
			var down: bool = g["acc"] > 0
			G.inject["down" if down else "up"] = true
			g["acc"] = float(g["acc"]) - (22.0 if down else -22.0)


## A quick tap on the game (gp = game pixels).  slide: true in Slide & tap, where a tap is A.
func _tap(gp: Vector2, slide: bool) -> void:
	if Opt.touch_gestures and int(_gest["max"]) >= 2:
		return   # part of a two/three finger tap
	var ui = G.ui
	if Opt.touch_tapmenus and ui != null:
		if ui.map_mode:
			G.inject["ok"] = true   # (zooms in)
			return
		if not ui.name_mode.is_empty():
			return
		var row: int = ui._row_at(gp)
		if row >= 0:
			if not ui.mnu.is_empty():
				ui.mnu["sel"] = row
			else:
				ui.dlg["sel"] = row
			G.inject["ok"] = true
			buzz(10)
			return
		var asking: bool = ui.dlg.get("mode", "") == "ask" and float(ui.dlg.get("shown", 0)) >= str(ui.dlg.get("text", "")).length()
		if not ui.mnu.is_empty() or asking:
			if slide:
				_press_ok()
			return
		if not ui.dlg.is_empty() or not ui.banner.is_empty():
			G.inject["ok"] = true
			return
		if G.battle != null and G.battle.visible and G.battle.tap_at(gp):
			buzz(10)
			return
		if G.mode == "world" and G.world != null and not G.world.busy and ui.minimap_rect().has_point(gp):
			G.inject["map"] = true
			buzz(10)
			return
	if slide:
		_press_ok()


func _gest_down() -> void:
	var now := Time.get_ticks_msec()
	if int(_gest["n"]) <= 0:
		_gest = {"n": 0, "max": 0, "t": now, "moved": false}
	elif now - int(_gest["t"]) > 400:
		_gest["moved"] = true   # too slow to be a two-finger tap
	_gest["n"] = int(_gest["n"]) + 1
	_gest["max"] = maxi(int(_gest["max"]), int(_gest["n"]))


func _gest_up() -> void:
	_gest["n"] = maxi(0, int(_gest["n"]) - 1)
	if int(_gest["n"]) > 0 or not Opt.touch_gestures or int(_gest["max"]) < 2:
		return
	if not _gest["moved"] and Time.get_ticks_msec() - int(_gest["t"]) < 700:
		G.inject["cancel" if int(_gest["max"]) == 2 else "menu"] = true
		buzz(20)


func _toggle_run() -> void:
	Opt.auto_run = not Opt.auto_run
	Opt.save_settings()
	buzz(15)
	if G.ui:
		G.ui.toast("Running: ON (hold B to walk)" if Opt.auto_run else "Running: OFF (hold B to run)", Color("8ef04a"))


## A tiny buzz (Android; iPhones with iOS 18 use the switch-click trick in the page).
func buzz(ms: int) -> void:
	if not Opt.touch_vibrate or not active:
		return
	if OS.has_feature("web"):
		JavaScriptBridge.eval("window.sprBuzz&&sprBuzz(%d)" % ms)
	elif OS.has_feature("mobile"):
		Input.vibrate_handheld(ms)


func _process(delta: float) -> void:
	if not active:
		return
	# fade when idle
	var idle := Opt.touch_fade and _held.is_empty() and _slide.is_empty() and Time.get_ticks_msec() - _last_touch > 3500
	var want := 0.25 if idle else 1.0
	if _fade != want:
		_fade = move_toward(_fade, want, delta * (1.5 if idle else 6.0))
		_canvas.queue_redraw()
	# the phone's Back button (browser): B
	if OS.has_feature("web") and Engine.get_process_frames() % 6 == 0:
		if _win == null:
			_win = JavaScriptBridge.get_interface("window")
		if _win != null:
			var n := int(_win.__sprBack)
			if n != _backs:
				if _backs >= 0:
					G.inject["cancel"] = true
				_backs = n
	# first time on a phone: point at the new tricks
	if not Opt.tips_seen and G.mode == "world" and G.ui != null and not G.test_mode and G.world != null and not G.world.busy:
		Opt.tips_seen = true
		Opt.save_settings()
		G.ui.toast("Phone tip: tap menus to pick, 2-finger tap = back.", Color("8ef04a"))
		G.ui.toast("More in Menu > Settings > Mobile settings!", Color("8ef04a"))
	# buzz when you get hurt
	if G.hp < _last_hp and (G.mode == "battle" or G.mode == "world"):
		buzz(45)
	_last_hp = G.hp


## v1.4: the mini game that takes taps right now (Touch mini games on), or null.
func _mini_target():
	if not Opt.touch_minis or G.main == null:
		return null
	if G.mode == "mini" and G.main.mini != null and G.main.mini.active:
		return G.main.mini
	if G.mode == "job" and G.main.job != null and G.main.job.active:
		return G.main.job
	return null
