extends Node
## v0.8: furniture + decorations for your homes. Autoload "D".
## Buy from Interior Iris (Doughnut Homes), then Menu > Decorate Home inside a home you own.
## Saved per player in G.ext: "furni_inv" {item: count}, "decor" {home_id: [[item, x, y], ...]}.

signal _picked(tile)

const GOLD := Color(1.6, 1.3, 0.45)
const FURNITURE := {
	"plant": {"name": "Gumdrop Plant", "price": 40, "tile": "POT", "desc": "A happy little potted gumdrop."},
	"rug": {"name": "Fluffy Rug", "price": 60, "tile": "RUG", "desc": "Soft and squishy. You can walk on it."},
	"table": {"name": "Candy Table", "price": 90, "tile": "TABLE", "desc": "For snacks. And more snacks."},
	"sofa": {"name": "Gummy Sofa", "price": 120, "tile": "BENCH", "desc": "Sit down and relax."},
	"shelf": {"name": "Bookshelf", "price": 150, "tile": "SHELF", "desc": "Read a book once a day for +1 Smarts."},
	"desk": {"name": "Study Desk", "price": 180, "tile": "DESK", "desc": "Do homework once a day for +1 Smarts."},
	"bed": {"name": "Extra Bed", "price": 200, "tile": "BED", "desc": "For sleepovers!"},
	"fridge": {"name": "Soda Fridge", "price": 250, "tile": "FRIDGE", "desc": "A free Fizz Cola every day."},
	"tv": {"name": "Big TV", "price": 300, "tile": "TV", "desc": "Watch the news."},
	"candy_shelf": {"name": "Candy Display", "price": 350, "tile": "CANDY_SHELF", "desc": "Grab a free Gummy Worm once a day."},
	"gumball": {"name": "Gumball Machine", "price": 400, "sprite": "gumball_machine", "desc": "Free gumball every day! (+2 Jolly)"},
	"painting": {"name": "Fancy Painting", "price": 500, "tile": "PAINTING", "desc": "Fancy art for a fancy home."},
	"stove": {"name": "Mini Kitchen", "price": 600, "tile": "STOVE", "desc": "Cook a Choco Bar once a day."},
	"soda": {"name": "Soda Fountain", "price": 800, "tile": "SODA_TABLE", "desc": "Pour a free soda that heals you fully, once a day."},
	"arcade": {"name": "Arcade Cabinet", "price": 900, "tile": "ARCADE", "desc": "Play the arcade at home!"},
	"aquarium": {"name": "Home Aquarium", "price": 1200, "tile": "AQUARIUM", "desc": "Shows the fish you've caught."},
	"marsh": {"name": "Marshmallow Sculpture", "price": 1500, "sprite": "marsh", "scale": 1.2, "tint": [1.2, 1.2, 1.25], "desc": "Very artsy. Very fluffy."},
	"trophy": {"name": "Giant Gold Trophy", "price": 2000, "sprite": "trophy_1", "scale": 1.4, "desc": "You're a winner! It says so right there."},
	"dino": {"name": "Mini Gummysaurus", "price": 5000, "sprite": "dino", "scale": 0.55, "desc": "A little skeleton model. RAWR (politely)."},
	"statue": {"name": "Golden Grumblecane", "price": 8000, "sprite": "boss", "scale": 1.0, "tint": [1.6, 1.3, 0.45], "desc": "A solid-gold statue of everyone's favorite candy cane."},
}
const ORDER := ["plant", "rug", "table", "sofa", "shelf", "desk", "bed", "fridge", "tv", "candy_shelf", "gumball", "painting",
	"stove", "soda", "arcade", "aquarium", "marsh", "trophy", "dino", "statue"]

var cursor_on := false
var cursor := Vector2i.ZERO
var cursor_item := ""
var cursor_mode := ""    # "place" / "remove"
var t := 0.0


func W() -> Node:
	return G.world


func say(who: String, text: String, look: String = "") -> void:
	await G.ui.say(who, text, look)


func narrate(text: String) -> void:
	await G.ui.say("", text)


# ================================================================== data
func inv() -> Dictionary:
	return G.xdict("furni_inv")


func placed_in(home: String) -> Array:
	var d: Dictionary = G.xdict("decor")
	if not d.has(home):
		d[home] = []
	return d[home]


func tile_for(item: String) -> int:
	var f: Dictionary = FURNITURE.get(item, {})
	var consts: Dictionary = W().get_script().get_script_constant_map()
	if f.has("tile"):
		return int(consts[f["tile"]])
	return int(consts["FURNI"])


func item_at(home: String, tp: Vector2i) -> String:
	for p in placed_in(home):
		if int(p[1]) == tp.x and int(p[2]) == tp.y:
			return str(p[0])
	return ""


func coziness(home: String) -> int:
	return placed_in(home).size() if home != "" else 0


func total_placed() -> int:
	var n := 0
	var d: Dictionary = G.xdict("decor")
	for h in d:
		n += (d[h] as Array).size()
	return n


## Called by world.build_interior: add this player's furniture to a home they own.
func apply_to_interior(id: String, tiles: PackedByteArray, w: int, h: int) -> void:
	if not L.is_home(id) or not L.owns(id):
		return
	for p in placed_in(id):
		var x := int(p[1])
		var y := int(p[2])
		if x > 0 and y > 1 and x < w - 1 and y < h - 1:
			tiles[y * w + x] = tile_for(str(p[0]))


## Sprite decorations (gumball machine, statues...) for X.decor_for.
func sprites_for(area: String) -> Array:
	var out := []
	if not L.is_home(area) or not L.owns(area):
		return out
	for p in placed_in(area):
		var f: Dictionary = FURNITURE.get(str(p[0]), {})
		if f.has("sprite"):
			var tn: Array = f.get("tint", [1.0, 1.0, 1.0])
			out.append([f["sprite"], int(p[1]), int(p[2]), float(f.get("scale", 1.0)), Color(tn[0], tn[1], tn[2])])
	return out


# ================================================================== shop: Interior Iris
func t_iris() -> void:
	var look := "iris"
	if not G.flag("iris_met"):
		G.set_flag("iris_met")
		await say("Interior Iris", "Darling! I'm Interior Iris, Sprinkleton's most fabulous decorator. A house is just a box until it has FURNITURE.", look)
		await say("Interior Iris", "Buy something here, then go home and open your Menu: choose DECORATE HOME to put it anywhere you like. More furniture = a COZIER home, and cozy homes put you in a great mood every morning!", look)
	while true:
		var opts := []
		var right := []
		var descs := []
		for id in ORDER:
			var f: Dictionary = FURNITURE[id]
			opts.append(f["name"])
			right.append("©%s" % G.fmt(G.price(int(f["price"]))))
			var have := int(inv().get(id, 0))
			descs.append(str(f["desc"]) + ("  (You have %d to place)" % have if have > 0 else ""))
		opts.append("Leave")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("IRIS'S INTERIORS   (you have ©%s)" % G.fmt(G.coins), opts, right, descs)
		if i < 0 or i >= ORDER.size():
			break
		var id2: String = ORDER[i]
		var cost := G.price(int(FURNITURE[id2]["price"]))
		if G.coins < cost:
			Sfx.play("wrong")
			G.ui.toast("Not enough coins for the %s!" % FURNITURE[id2]["name"], Color("ff8f6a"))
			continue
		G.coins -= cost
		inv()[id2] = int(inv().get(id2, 0)) + 1
		Sfx.play("coin")
		G.ui.toast("Bought: %s! Place it with Menu > Decorate Home." % FURNITURE[id2]["name"], Color("8ef04a"))
	await say("Interior Iris", "Ta-ta! Remember: Menu > Decorate Home!", look)


# ================================================================== decorating
func can_decorate() -> bool:
	return L.is_home(G.area) and L.owns(G.area)


func decorate() -> void:
	var home := G.area
	while true:
		var n_inv := 0
		for k in inv():
			n_inv += int(inv()[k])
		var c = await G.ui.menu("DECORATE: %s   (Cozy %d)" % [L.HOMES[home]["name"], coziness(home)],
			["Place furniture (%d)" % n_inv, "Pick up furniture", "Done"], [], [
			"Put something you bought from Interior Iris into your home.",
			"Put a piece back in your bag so you can move it.", ""])
		if c == 0:
			await _place_flow(home)
		elif c == 1:
			await _remove_flow(home)
		else:
			return


func _place_flow(home: String) -> void:
	var ids := []
	var opts := []
	var right := []
	for id in ORDER:
		var n := int(inv().get(id, 0))
		if n > 0:
			ids.append(id)
			opts.append(FURNITURE[id]["name"])
			right.append("x%d" % n)
	if ids.is_empty():
		await narrate("You don't have any furniture to place. Interior Iris at Doughnut Homes sells lots!")
		return
	var i = await G.ui.menu("PLACE WHAT?", opts, right)
	if i < 0:
		return
	var item: String = ids[i]
	while true:
		var tp: Vector2i = await _pick_tile("place", item)
		if tp.x < 0:
			return
		var why := can_place(home, tp, item)
		if why != "":
			Sfx.play("wrong")
			G.ui.toast(why, Color("ff8f6a"))
			continue
		placed_in(home).append([item, tp.x, tp.y])
		inv()[item] = int(inv()[item]) - 1
		if int(inv()[item]) <= 0:
			inv().erase(item)
		_rebuild()
		Sfx.play("pop")
		G.ui.toast("Placed the %s! (Cozy %d)" % [FURNITURE[item]["name"], coziness(home)], Color("8ef04a"))
		X.check_stickers()
		return


func _remove_flow(home: String) -> void:
	if placed_in(home).is_empty():
		await narrate("You haven't placed any furniture here yet. (The furniture that came with the house stays put.)")
		return
	while true:
		var tp: Vector2i = await _pick_tile("remove", "")
		if tp.x < 0:
			return
		var item := item_at(home, tp)
		if item == "":
			Sfx.play("wrong")
			G.ui.toast("Pick one of YOUR pieces (the house's own furniture stays).", Color("ff8f6a"))
			continue
		var arr := placed_in(home)
		for j in arr.size():
			if int(arr[j][1]) == tp.x and int(arr[j][2]) == tp.y:
				arr.remove_at(j)
				break
		inv()[item] = int(inv().get(item, 0)) + 1
		_rebuild()
		Sfx.play("back")
		G.ui.toast("Picked up the %s." % FURNITURE[item]["name"], Color("ffe066"))
		return


func _rebuild() -> void:
	var w = W()
	var keep: Vector2 = w.pos
	var d: String = w.dir
	w.build_interior(G.area)
	w.pos = keep
	w.dir = d


## Returns "" if OK, otherwise why not.
func can_place(home: String, tp: Vector2i, item: String) -> String:
	var w = W()
	var iw: int = w.interior["w"]
	var ih: int = w.interior["h"]
	if tp.x <= 0 or tp.y <= 1 or tp.x >= iw - 1 or tp.y >= ih - 1:
		return "That's the wall!"
	var floor_t: int = w.INTERIORS[home]["floor"]
	if w.tile_at(tp.x, tp.y) != floor_t:
		return "Something is already there."
	var entry := Vector2i(int(iw / 2), ih - 2)
	if tp == entry or tp == Vector2i(int(iw / 2), ih - 1):
		return "Keep the doorway clear!"
	var me := Vector2i(int(w.pos.x / 16), int(w.pos.y / 16))
	if tp == me:
		return "You're standing there!"
	var walk: bool = FURNITURE[item].get("tile", "") == "RUG"
	if walk:
		return ""
	# would it block the way to anything?
	var tiles: PackedByteArray = w.interior["tiles"].duplicate()
	tiles[tp.y * iw + tp.x] = tile_for(item)
	var solid: Array = w.SOLID
	var seen := {entry: true}
	var q := [entry]
	while q.size() > 0:
		var p: Vector2i = q.pop_front()
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = p + dv
			if n.x < 0 or n.y < 0 or n.x >= iw or n.y >= ih or seen.has(n):
				continue
			if int(tiles[n.y * iw + n.x]) in solid:
				continue
			seen[n] = true
			q.append(n)
	for y in range(2, ih - 1):
		for x in range(1, iw - 1):
			var tt := int(tiles[y * iw + x])
			var v := Vector2i(x, y)
			if not (tt in solid):
				if not seen.has(v):
					return "That would block part of your room!"
			else:
				var reach := false
				for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					if seen.has(v + dv):
						reach = true
				if not reach and tt != w.WALL and tt != w.WALL_DARK:
					return "You wouldn't be able to reach something anymore!"
	return ""


func _pick_tile(mode: String, item: String) -> Vector2i:
	var w = W()
	cursor_mode = mode
	cursor_item = item
	cursor = Vector2i(int(w.pos.x / 16), int(w.pos.y / 16)) + {"up": Vector2i(0, -1), "down": Vector2i(0, 1), "left": Vector2i(-1, 0), "right": Vector2i(1, 0)}.get(w.dir, Vector2i(0, -1))
	cursor.x = clampi(cursor.x, 1, int(w.interior["w"]) - 2)
	cursor.y = clampi(cursor.y, 2, int(w.interior["h"]) - 2)
	cursor_on = true
	G.clear_input()
	var r = await _picked
	cursor_on = false
	return r


func _process(delta: float) -> void:
	t += delta
	if not cursor_on or G.world == null:
		return
	var w = G.world
	var mv := Vector2i.ZERO
	if G.take("left"): mv.x -= 1
	if G.take("right"): mv.x += 1
	if G.take("up"): mv.y -= 1
	if G.take("down"): mv.y += 1
	if mv != Vector2i.ZERO:
		cursor.x = clampi(cursor.x + mv.x, 1, int(w.interior["w"]) - 2)
		cursor.y = clampi(cursor.y + mv.y, 2, int(w.interior["h"]) - 2)
		Sfx.play("blip")
	if G.take("ok"):
		_picked.emit(cursor)
	elif G.take("cancel") or G.take("menu"):
		_picked.emit(Vector2i(-1, -1))


func draw_cursor(w: Node2D, c: Vector2) -> void:
	if not cursor_on:
		return
	var sp: Vector2 = w.to_screen(Vector2(cursor.x * 16, cursor.y * 16), c)
	var sz := Vector2(32, 32)
	if cursor_mode == "place" and cursor_item != "":
		var f: Dictionary = FURNITURE[cursor_item]
		var tex: Texture2D = null
		if f.has("tile"):
			tex = Art.tile_tex(str(f["tile"]).to_lower())
		elif f.has("sprite"):
			tex = Art.tex.get(f["sprite"])
		if tex:
			w.draw_texture_rect(tex, Rect2(sp, sz), false, Color(1, 1, 1, 0.55))
		var ok := can_place(G.area, cursor, cursor_item) == ""
		var col := Color("8ef04a") if ok else Color("ff5f7a")
		w.draw_rect(Rect2(sp, sz), col, false, 3.0)
	else:
		var col2 := Color("ffe066") if item_at(G.area, cursor) != "" else Color(1, 1, 1, 0.6)
		w.draw_rect(Rect2(sp, sz), col2, false, 3.0)
	var pulse := 0.5 + 0.5 * sin(t * 8.0)
	w.draw_rect(Rect2(sp - Vector2(2, 2), sz + Vector2(4, 4)), Color(1, 1, 1, 0.25 * pulse), false, 2.0)
	var label := ("Place: " + str(FURNITURE[cursor_item]["name"])) if cursor_mode == "place" else "Pick up which piece?"
	w.draw_rect(Rect2(0, 330, 640, 30), Color(0.11, 0.08, 0.14, 0.85))
	Art.draw_text(w, Vector2(10, 338), label + "   Arrows: move   Z: OK   X: cancel", Color("fffaf0"), 1)


# ================================================================== using furniture at home
## Returns true if handled.
func home_interact(key: String, tp: Vector2i) -> bool:
	if not L.is_home(G.area) or not L.owns(G.area):
		return false
	var item := item_at(G.area, tp)
	var day_key := "%s_%d_%d" % [G.area, tp.x, tp.y]
	var used: Dictionary = G.xdict("furni_used")
	var today: bool = int(used.get(day_key, -1)) == G.day
	match key:
		"desk", "shelf":
			if today:
				await narrate("You already studied here today. Your brain is full! Come back tomorrow.")
				return true
			used[day_key] = G.day
			G.smarts += 1
			Sfx.play("level")
			await narrate("You %s. Smarts +1! (Now %d)" % ["do some homework" if key == "desk" else "read a chapter of 'Sprinkles Through History'", G.smarts])
			return true
		"candy_shelf":
			if today:
				await narrate("You already grabbed today's candy. Self control!")
				return true
			used[day_key] = G.day
			G.add_item("gummy_worm")
			Sfx.play("pop")
			await narrate("You grab a Gummy Worm from your Candy Display!")
			return true
		"stove":
			if today:
				await narrate("You already cooked today. The kitchen needs a rest.")
				return true
			used[day_key] = G.day
			G.add_item("choco_bar")
			Sfx.play("pour")
			await narrate("Sizzle sizzle... You cook up a fresh Chocolate Bar!")
			return true
		"soda_table":
			if today:
				await narrate("The soda fountain is recharging its fizz. Tomorrow!")
				return true
			used[day_key] = G.day
			G.hp = G.max_hp()
			Sfx.play("heal")
			await narrate("You pour a giant soda and drink it ALL. Burp! HP fully restored.")
			return true
		"bench":
			await narrate(["You flop onto your sofa. Ahhh. Home sweet home.", "The sofa is SO squishy. You might just live here now."].pick_random())
			return true
		"furni":
			var f: Dictionary = FURNITURE.get(item, {})
			match item:
				"gumball":
					if today:
						await narrate("You already got today's gumball. Patience, sweet tooth.")
					else:
						used[day_key] = G.day
						G.add_jolly(2)
						Sfx.play("coin")
						await narrate("Clink, clunk... a rainbow gumball rolls out! You chew it happily. (+2 Jolly)")
				_:
					await narrate("Your %s. %s" % [f.get("name", "decoration"), f.get("desc", "")])
			return true
	return false


func morning_bonus() -> String:
	var home := L.best_home()
	var cz := coziness(home)
	if cz <= 0:
		return ""
	var j := mini(10, 1 + int(cz / 2))
	G.add_jolly(j)
	return "Your cozy home (Cozy %d) puts you in a great mood! (+%d Jolly)" % [cz, j]
