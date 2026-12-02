extends Node2D
## Fizzy Pop soda-serving shift. Press the arrow for each flavor in the order.

signal _done(coins)

const FLAVORS := [
	{"name": "COLA", "col": "8a5030", "act": "left", "arrow": "<"},
	{"name": "LIME", "col": "8ef04a", "act": "up", "arrow": "^"},
	{"name": "GRAPE", "col": "a050e8", "act": "right", "arrow": ">"},
	{"name": "BERRY", "col": "ff5fa2", "act": "down", "arrow": "v"},
]
const LOOKS := ["kid1", "kid2", "lady", "dude", "jogger", "gummy", "sour", "marsh", "pip", "finn", "bit", "taffy"]
const SHIFT := 40.0

var active := false
var time_left := 0.0
var order: Array = []
var cup: Array = []
var patience := 0.0
var patience_max := 7.0
var earned := 0
var served := 0
var look := "kid1"
var msg := ""
var msg_t := 0.0
var msg_col := Color.WHITE
var t := 0.0
var shake := 0.0
var ending := false


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false


func run() -> int:
	active = true
	ending = false
	visible = true
	time_left = SHIFT
	earned = 0
	served = 0
	msg = "GO!"
	msg_t = 1.0
	msg_col = Color("ffe066")
	_new_customer()
	G.clear_input()
	var r = await _done
	visible = false
	return int(r)


func _new_customer() -> void:
	look = LOOKS.pick_random()
	var n := mini(2 + int(served / 3), 5)
	order = []
	for i in n:
		order.append(randi() % 4)
	cup = []
	patience_max = 6.0 + n * 0.6
	patience = patience_max


func _process(delta: float) -> void:
	if not active:
		return
	t += delta
	queue_redraw()
	msg_t = max(0.0, msg_t - delta)
	shake = max(0.0, shake - delta)
	if ending:
		if G.take("ok"):
			active = false
			_done.emit(earned)
		return
	time_left -= delta
	patience -= delta
	if time_left <= 0.0:
		time_left = 0.0
		ending = true
		Sfx.play("level")
		return
	if patience <= 0.0:
		_flash("Too slow! They left grumpy.", Color("ff8f6a"))
		Sfx.play("wrong")
		_new_customer()
		return
	for i in 4:
		if G.take(FLAVORS[i]["act"]):
			_press(i)
			return


func _press(i: int) -> void:
	var want: int = order[cup.size()]
	if i == want:
		cup.append(i)
		Sfx.play("pour", 0.8 + cup.size() * 0.15)
		if cup.size() == order.size():
			var pay := 3 + order.size() * 2 + int(G.lv / 2)
			var quick := patience > patience_max * 0.55
			if quick:
				pay += 3
			earned += pay
			served += 1
			Sfx.play("coin")
			_flash(("Speedy! +%d" if quick else "Served! +%d") % pay, Color("8ef04a"))
			_new_customer()
	else:
		Sfx.play("wrong")
		shake = 0.3
		cup = []
		patience -= 1.2
		_flash("Oops! Wrong flavor! Start over!", Color("ff6a6a"))


func _flash(m: String, c: Color) -> void:
	msg = m
	msg_t = 1.2
	msg_col = c


func _draw() -> void:
	if not active:
		return
	draw_rect(Rect2(0, 0, 640, 360), Color("2a1830"))
	# back wall + shelves
	draw_rect(Rect2(0, 0, 640, 200), Color("ffd0e0"))
	for x in range(0, 640, 32):
		draw_rect(Rect2(x, 0, 16, 200), Color("ffc0d4"))
	for sy in [40, 100]:
		draw_rect(Rect2(380, sy, 240, 6), Color("8a5a3a"))
		for k in 8:
			var bc := Color("#" + FLAVORS[k % 4]["col"])
			draw_rect(Rect2(392 + k * 28, sy - 26, 14, 26), bc)
			draw_rect(Rect2(395 + k * 28, sy - 32, 8, 6), bc.lightened(0.3))
	# counter
	draw_rect(Rect2(0, 200, 640, 160), Color("8a5a3a"))
	draw_rect(Rect2(0, 200, 640, 18), Color("c8956a"))
	# customer
	var tex: Texture2D = Art.tex.get(look)
	if tex:
		var bob := sin(t * 3.0) * 3.0
		draw_texture_rect(tex, Rect2(60, 70 + bob, 128, 128), false)
	# speech bubble with order
	var br := Rect2(190, 40, 30 + order.size() * 40, 60)
	draw_rect(br, Color("1d1424"))
	draw_rect(br.grow(-3), Color("fffaf0"))
	for i in order.size():
		var f: Dictionary = FLAVORS[order[i]]
		var c := Color("#" + f["col"])
		var p := Vector2(br.position.x + 18 + i * 40, br.position.y + 12)
		var done := i < cup.size()
		draw_rect(Rect2(p, Vector2(32, 36)), c if not done else c.darkened(0.6))
		Art.draw_text(self, p + Vector2(10, 10), f["arrow"], Color("fffaf0"), 2, true)
		if done:
			Art.draw_text(self, p + Vector2(8, 10), "OK", Color("8ef04a"), 1, true)
	# patience bar
	Art.draw_text(self, Vector2(60, 206), "PATIENCE", Color("1d1424"), 1)
	_bar(Rect2(116, 205, 100, 9), patience / patience_max, Color("8ef04a") if patience > patience_max * 0.35 else Color("ff6a6a"))
	# cup
	var off := Vector2(randf_range(-4, 4), 0) if shake > 0 else Vector2.ZERO
	var cr := Rect2(Vector2(290, 220) + off, Vector2(70, 110))
	draw_rect(cr.grow(4), Color("1d1424"))
	draw_rect(cr, Color(0.85, 0.95, 1.0, 0.35))
	var layer_h: float = cr.size.y / maxi(1, order.size())
	for i in cup.size():
		var lc := Color("#" + FLAVORS[cup[i]]["col"])
		draw_rect(Rect2(cr.position.x, cr.end.y - (i + 1) * layer_h, cr.size.x, layer_h), lc)
		for b in 3:
			var bx := cr.position.x + 10 + fmod(b * 23 + t * 20, 50)
			draw_circle(Vector2(bx, cr.end.y - (i + 0.5) * layer_h + sin(t * 5 + b) * 4), 2, Color(1, 1, 1, 0.5))
	draw_rect(Rect2(cr.position.x + 46, cr.position.y - 30, 6, 40), Color("ff5fa2"))
	# key guide
	for i in 4:
		var f: Dictionary = FLAVORS[i]
		var gp := Vector2(400 + (i % 2) * 110, 240 + int(i / 2) * 44)
		draw_rect(Rect2(gp, Vector2(100, 36)), Color("1d1424"))
		draw_rect(Rect2(gp + Vector2(3, 3), Vector2(30, 30)), Color("#" + f["col"]))
		Art.draw_text(self, gp + Vector2(12, 10), f["arrow"], Color("fffaf0"), 2)
		Art.draw_text(self, gp + Vector2(40, 12), f["name"], Color("fffaf0"), 2)
	if touch_on() and not ending:
		Art.draw_text(self, Vector2(400, 330), "Tap the flavors in order!", Color("fffaf0"), 1)
	# header
	draw_rect(Rect2(0, 0, 640, 30), Color(0.11, 0.08, 0.14, 0.85))
	Art.draw_text(self, Vector2(12, 8), "FIZZY POP SHIFT", Color("ffe066"), 2)
	Art.draw_text(self, Vector2(250, 8), "TIME %d" % int(ceil(time_left)), Color("fffaf0"), 2)
	Art.draw_text(self, Vector2(400, 8), "EARNED ©%d" % earned, Color("8ef04a"), 2)
	if msg_t > 0:
		var mc := msg_col
		mc.a = clamp(msg_t * 2.0, 0.0, 1.0)
		Art.draw_text_centered(self, 320, 160, msg, mc, 3, true)
	if ending:
		draw_rect(Rect2(0, 0, 640, 360), Color(0.07, 0.05, 0.1, 0.8))
		Art.draw_text_centered(self, 320, 120, "SHIFT OVER!", Color("ffe066"), 4, true)
		Art.draw_text_centered(self, 320, 180, "Served %d customers.  Earned %d coins!" % [served, earned], Color("fffaf0"), 2, true)
		Art.draw_text_centered(self, 320, 230, "Press Z", Color("a898c0"), 2)


func _bar(r: Rect2, frac: float, col: Color) -> void:
	draw_rect(r, Color("1d1424"))
	draw_rect(r.grow(-1), Color("4a2a3a"))
	var f := r.grow(-1)
	f.size.x *= clamp(frac, 0.0, 1.0)
	draw_rect(f, col)


# ------------------------------------------------------------------ v1.4 touch mini games
func touch_on() -> bool:
	return active and Opt.touch_minis and Touch.active


## Tap a flavor box to pour it (or tap anywhere when the shift is over).
func touch_press(gp: Vector2) -> void:
	if ending:
		G.inject["ok"] = true
		return
	for i in 4:
		var bp := Vector2(400 + (i % 2) * 110, 240 + int(i / 2) * 44)
		if Rect2(bp, Vector2(100, 36)).grow(5).has_point(gp):
			G.inject[FLAVORS[i]["act"]] = true
			return


func touch_drag(_gp: Vector2) -> void:
	pass


func touch_release() -> void:
	pass
