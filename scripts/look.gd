extends Node2D
## v1.0: character creator (gender, hairstyle, skin, hair, shirt, pants) with a live preview.
## Autoload "Look". Saved per player in G.ext["look"]. Used at New Game, the Sugar Salon and the Mirror.

const SKIN := ["ffd2a6", "f5c08f", "e0a878", "c88a5c", "a8704a", "7a4a2a"]
const HAIR_COL := ["5a3420", "1d1424", "e8b04a", "c8541a", "f4f0e8", "ff5fa2", "4aa8ff", "8ef04a"]
const CLOTH := ["ff7a59", "4a8aff", "8ef04a", "ffd030", "b36bc2", "ff9ad0", "e8364f", "3a3a58", "fffaf0", "4dd9c0"]
const STYLES := ["short", "long", "spiky", "curly", "bun"]
const STYLE_NAMES := {"short": "Short", "long": "Long", "spiky": "Spiky", "curly": "Curly", "bun": "Bun"}

var open := false
var t := 0.0
var _built_for := {}   # remote prefix -> cfg json (so we only rebuild when it changes)


func _ready() -> void:
	z_index = 200
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func cfg() -> Dictionary:
	var d: Dictionary = G.xdict("look")
	if d.is_empty():
		d.merge(default_cfg())
	return d


func default_cfg() -> Dictionary:
	return {"gender": "boy", "style": "short", "skin": 0, "hair": 0, "shirt": 0, "pants": 1}


## Rebuild the player's sprites from the saved look.
func apply() -> void:
	Art.build_player(cfg(), "")


func _process(delta: float) -> void:
	t += delta
	if open:
		queue_redraw()


func _draw() -> void:
	if not open:
		return
	var key := (G.player_look() if G.age > 0 else "player")
	var box := Rect2(14, 60, 170, 230)
	draw_rect(box.grow(3), Color("fffaf0"))
	draw_rect(box, Color("2a1830"))
	Art.draw_text_centered(self, box.get_center().x, box.position.y + 8, "PREVIEW", Color("ffe066"), 2)
	var dirs := ["down", "side", "up"]
	var d: String = dirs[int(t * 0.8) % 3]
	var f: int = [1, 0, 2, 0][int(t * 6.0) % 4]
	var tx: Texture2D = Art.tex.get("%s_%s_%d" % [key, d, f])
	if tx:
		draw_texture_rect(tx, Rect2(box.position + Vector2(29, 40), Vector2(112, 112)), false)
	for i in 3:
		var small: Texture2D = Art.tex.get(["player", "player_teen", "player_adult"][i] + "_down_0")
		if small:
			draw_texture_rect(small, Rect2(box.position + Vector2(14 + i * 50, 166), Vector2(40, 40)), false)
	Art.draw_text_centered(self, box.get_center().x, box.end.y - 16, "Kid   Teen   Adult", Color("a898c0"), 1)


## The creator menu. Returns when the player picks Done.
func creator(title: String = "MAKE YOUR KID!") -> void:
	var c := cfg()
	G.xset("look", c)
	open = true
	apply()
	var row := 0
	while true:
		var opts := ["Boy / Girl", "Hairstyle", "Skin", "Hair color", "Shirt", "Pants", "Random!", "Done"]
		var right := [str(c["gender"]).capitalize(), STYLE_NAMES[c["style"]], "%d/%d" % [int(c["skin"]) + 1, SKIN.size()],
			"%d/%d" % [int(c["hair"]) + 1, HAIR_COL.size()], "%d/%d" % [int(c["shirt"]) + 1, CLOTH.size()],
			"%d/%d" % [int(c["pants"]) + 1, CLOTH.size()], "", ""]
		var i = await G.ui.menu(title, opts, right, ["Z = change", "", "", "", "", "", "Surprise me!", "Looks great!"], false, row)
		row = maxi(0, i)
		match i:
			0:
				c["gender"] = "girl" if c["gender"] == "boy" else "boy"
				if c["gender"] == "girl" and c["style"] == "short":
					c["style"] = "long"
				elif c["gender"] == "boy" and c["style"] == "long":
					c["style"] = "short"
			1:
				c["style"] = STYLES[(STYLES.find(c["style"]) + 1) % STYLES.size()]
			2:
				c["skin"] = (int(c["skin"]) + 1) % SKIN.size()
			3:
				c["hair"] = (int(c["hair"]) + 1) % HAIR_COL.size()
			4:
				c["shirt"] = (int(c["shirt"]) + 1) % CLOTH.size()
			5:
				c["pants"] = (int(c["pants"]) + 1) % CLOTH.size()
			6:
				c["gender"] = ["boy", "girl"].pick_random()
				c["style"] = STYLES.pick_random()
				c["skin"] = randi() % SKIN.size()
				c["hair"] = randi() % HAIR_COL.size()
				c["shirt"] = randi() % CLOTH.size()
				c["pants"] = randi() % CLOTH.size()
			_:
				break
		Sfx.play("blip")
		G.xset("look", c)
		apply()
	open = false
	queue_redraw()
	Sfx.play("select")


func salon() -> void:
	if not G.flag("sasha_met"):
		G.set_flag("sasha_met")
		await G.ui.say("Stylist Sasha", "Darling, WELCOME to the Sugar Salon! New hair? New colors? New YOU? Haircuts are free for first-timers!", "iris")
	var c: int = await G.ui.ask("Stylist Sasha", "Ready for a makeover?", ["Yes, make me fabulous! (25)", "Just looking"], "iris")
	if c != 0:
		return
	if G.flag("salon_paid") and not S.pay(G.price(25)):
		await G.ui.say("Stylist Sasha", "25 coins for a makeover, sweetie!", "iris")
		return
	G.set_flag("salon_paid")
	await creator("SUGAR SALON MAKEOVER")
	await G.ui.say("Stylist Sasha", "Ooh, STUNNING. The mirror loves you. I love you. Everyone loves you!", "iris")


# ---------------------------------------------------------------- online: other players' looks
## Builds sprites for a remote player's look and returns the texture prefix to draw with.
func remote_prefix(id: int, look_cfg: Dictionary) -> String:
	if look_cfg.is_empty():
		return ""
	var pre := "rp%d_" % id
	var js := JSON.stringify(look_cfg)
	if _built_for.get(pre, "") != js:
		_built_for[pre] = js
		Art.build_player(look_cfg, pre)
	return pre
