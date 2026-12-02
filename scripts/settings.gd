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

# v1.2 mobile / touch settings (used by the Touch autoload)
const TOUCH_STYLES := ["D-pad & buttons", "Slide & tap", "Floating D-pad"]
const TOUCH_SIZES := [["Small", 0.8], ["Normal", 1.0], ["Big", 1.25], ["Huge", 1.5]]
var touch_style := 0      # 0 = D-pad + A/B (default), 1 = slide anywhere to move, tap to OK
var touch_opacity := 100  # 20..100 %
var touch_size := 1       # index into TOUCH_SIZES
var touch_lefty := false  # mirror the controls (D-pad on the right)
var touch_bigger := false # wide phones: bigger game with the buttons on top of it
# v1.3 more mobile settings
const TOUCH_HEIGHTS := [["Lower", 18.0], ["Normal", 0.0], ["Higher", -44.0]]
const TOUCH_EDGES := [["None", 0.0], ["Small", 16.0], ["Big", 34.0]]
const TOUCH_SENS := ["Slow", "Normal", "Fast"]
const GFX := [["Fast", 1.0], ["Balanced", 2.0], ["Sharpest", 9.0]]   # phone screen detail (pixel ratio cap)
var touch_height := 1     # move the D-pad / A / B up or down (index into TOUCH_HEIGHTS)
var touch_edge := 0       # keep buttons away from the screen edge (notches, rounded corners)
var touch_sens := 1       # slide & tap: how far you slide for a step
var touch_tapmenus := true # tap menu rows / tap to skip text / tap the minimap
var touch_gestures := true # 2-finger tap = B, 3-finger tap = MENU, pinch the map
var touch_vibrate := true # little buzz on button presses (Android; iPhone 18+ in Safari)
var touch_fade := false   # fade the buttons when you haven't touched them in a while
var touch_minis := false  # v1.4: tap/drag right on mini games
var touch_quick := false  # extra RUN button (turns auto-run on/off)
var mobile_gfx := 1       # Fast / Balanced / Sharpest (browser on a phone)
var keep_awake := true    # stop the phone screen from going dark while playing
var touch_back := true    # phone Back button / swipe-back = B instead of leaving the game (browser)
var tips_seen := false    # the one-time "phone tips" toast

# v1.2 "More settings"
const MINIMAPS := ["Off", "Normal", "Big"]
const WINDOW_SIZES := [["960 x 540", Vector2i(960, 540)], ["1280 x 720", Vector2i(1280, 720)], ["1600 x 900", Vector2i(1600, 900)], ["1920 x 1080", Vector2i(1920, 1080)]]
var auto_run := false     # run all the time (hold B to walk)
var minimap := 1          # 0 off, 1 normal, 2 big
var clock24 := false
var battery := false      # 30 FPS cap (phones get warm less, batteries last longer)
var win_size := 1         # index into WINDOW_SIZES (PC, windowed)
var sharp := false        # pixel-perfect (integer) scaling
var save_on_leave := true # save when you switch away from the game (phones / browser)
var show_fps := false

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
	var tc = d.get("touch", {})
	if typeof(tc) == TYPE_DICTIONARY:
		touch_style = clampi(int(tc.get("style", 0)), 0, TOUCH_STYLES.size() - 1)
		touch_opacity = clampi(int(tc.get("opacity", 100)), 20, 100)
		touch_size = clampi(int(tc.get("size", 1)), 0, TOUCH_SIZES.size() - 1)
		touch_lefty = bool(tc.get("lefty", false))
		touch_bigger = bool(tc.get("bigger", false))
		touch_height = clampi(int(tc.get("height", 1)), 0, TOUCH_HEIGHTS.size() - 1)
		touch_edge = clampi(int(tc.get("edge", 0)), 0, TOUCH_EDGES.size() - 1)
		touch_sens = clampi(int(tc.get("sens", 1)), 0, TOUCH_SENS.size() - 1)
		touch_tapmenus = bool(tc.get("tapmenus", true))
		touch_gestures = bool(tc.get("gestures", true))
		touch_vibrate = bool(tc.get("vibrate", true))
		touch_fade = bool(tc.get("fade", false))
		touch_quick = bool(tc.get("quick", false))
		touch_minis = bool(tc.get("minis", false))
		mobile_gfx = clampi(int(tc.get("gfx", 1)), 0, GFX.size() - 1)
		keep_awake = bool(tc.get("awake", true))
		touch_back = bool(tc.get("back", true))
		tips_seen = bool(tc.get("tips", false))
	var mo = d.get("more", {})
	if typeof(mo) == TYPE_DICTIONARY:
		auto_run = bool(mo.get("auto_run", false))
		minimap = clampi(int(mo.get("minimap", 1)), 0, 2)
		clock24 = bool(mo.get("clock24", false))
		battery = bool(mo.get("battery", false))
		win_size = clampi(int(mo.get("win_size", 1)), 0, WINDOW_SIZES.size() - 1)
		sharp = bool(mo.get("sharp", false))
		save_on_leave = bool(mo.get("save_on_leave", true))
		show_fps = bool(mo.get("show_fps", false))
	keys = {}
	var k: Dictionary = d.get("keys", {})
	for a in k:
		keys[a] = int(k[a])


func save_settings() -> void:
	var d := {"music": music_vol, "sfx": sfx_vol, "fullscreen": fullscreen, "text_speed": text_speed, "keys": keys,
		"touch": {"style": touch_style, "opacity": touch_opacity, "size": touch_size, "lefty": touch_lefty, "bigger": touch_bigger,
			"height": touch_height, "edge": touch_edge, "sens": touch_sens, "tapmenus": touch_tapmenus, "gestures": touch_gestures,
			"vibrate": touch_vibrate, "fade": touch_fade, "quick": touch_quick, "minis": touch_minis, "gfx": mobile_gfx, "awake": keep_awake, "back": touch_back, "tips": tips_seen},
		"more": {"auto_run": auto_run, "minimap": minimap, "clock24": clock24, "battery": battery, "win_size": win_size, "sharp": sharp,
			"save_on_leave": save_on_leave, "show_fps": show_fps}}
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
		var was_full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED)
		if not fullscreen and not OS.has_feature("web") and not OS.has_feature("mobile") and (was_full or not _sized):
			_sized = true
			var sz: Vector2i = WINDOW_SIZES[win_size][1]
			DisplayServer.window_set_size(sz)
			var scr := DisplayServer.screen_get_usable_rect()
			DisplayServer.window_set_position(scr.position + (scr.size - sz) / 2)
	Engine.max_fps = 30 if battery else 0
	get_tree().root.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER if sharp else Window.CONTENT_SCALE_STRETCH_FRACTIONAL
	for a in keys:
		_bind(a, int(keys[a]))
	apply_web_phone()


## Browser-only phone stuff: screen detail (pixel ratio cap) and keeping the screen awake.
func apply_web_phone() -> void:
	if not OS.has_feature("web"):
		return
	JavaScriptBridge.eval("window.sprGfx&&sprGfx(%s);window.sprAwake&&sprAwake(%s);window.sprBackTrap&&sprBackTrap(%s);" % [str(GFX[mobile_gfx][1]),
		"true" if keep_awake else "false", "true" if touch_back else "false"])


func touch_scale() -> float:
	return float(TOUCH_SIZES[touch_size][1])


func _reset_touch() -> void:
	touch_style = 0
	touch_opacity = 100
	touch_size = 1
	touch_lefty = false
	touch_bigger = false
	touch_height = 1
	touch_edge = 0
	touch_sens = 1
	touch_tapmenus = true
	touch_gestures = true
	touch_vibrate = true
	touch_fade = false
	touch_quick = false
	touch_minis = false
	mobile_gfx = 1
	keep_awake = true
	touch_back = true
	apply_web_phone()
	Touch.refresh()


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


var _sized := false


## Phones/browsers: save when you switch away (so closing the app never loses your progress).
func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT or what == NOTIFICATION_APPLICATION_PAUSED or what == NOTIFICATION_WM_CLOSE_REQUEST:
		if save_on_leave and (OS.has_feature("web") or OS.has_feature("mobile") or what == NOTIFICATION_WM_CLOSE_REQUEST):
			quick_save()


func quick_save() -> void:
	if G.test_mode or G.world == null or G.mode != "world" or G.world.busy or G.ui.blocking() or G.player_name == "":
		return
	if not G.world.visible:
		return
	S.save_now()


func _input(event: InputEvent) -> void:
	# PC hotkeys: F11 fullscreen, F12 screenshot
	if event is InputEventKey and event.pressed and not event.echo and not capturing:
		if event.keycode == KEY_F11 and not OS.has_feature("web"):
			fullscreen = not fullscreen
			apply()
			save_settings()
			get_viewport().set_input_as_handled()
			return
		if event.keycode == KEY_F12:
			screenshot()
			get_viewport().set_input_as_handled()
			return
	if capturing and event is InputEventKey and event.pressed and not event.echo:
		capturing = false
		get_viewport().set_input_as_handled()
		_key_captured.emit(event)


# ================================================================== settings menu
func settings_menu() -> void:
	while true:
		var opts := ["Music volume", "Sound effects volume", "Fullscreen", "Text speed", "Controls", "More settings", "Reset to defaults", "Admin Panel", "Back"]
		var right := ["%d/10" % music_vol, "%d/10" % sfx_vol, "ON" if fullscreen else "OFF", TEXT_SPEEDS[text_speed][0], "", "", "", "UNLOCKED" if admin else "", ""]
		var descs := ["How loud the music is (0 = off).", "How loud the sound effects are.", "Fill the whole screen.",
			"How fast the dialogue text appears.", "Change which keys do what.", "Auto-run, minimap, clock, battery saver, window size...",
			"Put every setting back to normal.", "For the game's owner. Needs a secret code.", ""]
		var mobile := show_mobile()
		if mobile:
			opts.insert(4, "Mobile settings")
			right.insert(4, TOUCH_STYLES[touch_style])
			descs.insert(4, "Control style, buttons, tap menus, gestures, vibration, screen detail, battery...")
			opts[5] = "Keyboard keys"
		var i = await G.ui.menu("SETTINGS", opts, right, descs)
		if mobile:
			if i == 4:
				await mobile_menu()
				save_settings()
				continue
			if i > 4:
				i -= 1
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
				await more_menu()
			6:
				music_vol = 6
				sfx_vol = 7
				fullscreen = false
				text_speed = 1
				_reset_touch()
				auto_run = false
				minimap = 1
				clock24 = false
				battery = false
				sharp = false
				show_fps = false
				save_on_leave = true
				keys = {}
				_reset_keys()
				apply()
				G.ui.toast("Settings reset!", Color("8ef04a"))
			7:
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


## Show the "Mobile controls" settings: in the browser/phone versions, or whenever the
## touch controls are on screen.
func screenshot() -> void:
	var img := get_viewport().get_texture().get_image()
	DirAccess.make_dir_recursive_absolute("user://screenshots")
	var path := "user://screenshots/sprinkleton_%s.png" % Time.get_datetime_string_from_system().replace(":", "-")
	img.save_png(path)
	if G.ui:
		G.ui.toast("Screenshot saved! (%s)" % ProjectSettings.globalize_path(path).get_file(), Color("8ef04a"))


func more_menu() -> void:
	var sel := 0
	while true:
		var pc := not OS.has_feature("web") and not OS.has_feature("mobile")
		var opts := ["Auto-run", "Minimap", "Clock", "Battery saver (30 FPS)", "Show FPS"]
		var right := ["ON" if auto_run else "OFF", MINIMAPS[minimap], "24-hour" if clock24 else "12-hour", "ON" if battery else "OFF", "ON" if show_fps else "OFF"]
		var descs := ["Always run (hold B / X / Shift to walk instead).", "Show the little map in the corner. Big = easier to read on a phone.",
			"12-hour (3:00 PM) or 24-hour (15:00) clock.", "Runs at 30 frames per second. Phones stay cooler and the battery lasts longer.",
			"Shows how many frames per second the game is running at."]
		if pc:
			opts.append_array(["Window size", "Sharp pixels"])
			right.append_array([WINDOW_SIZES[win_size][0], "ON" if sharp else "OFF"])
			descs.append_array(["How big the game window is (when not fullscreen). F11 = fullscreen, F12 = screenshot.",
				"Pixel-perfect scaling: crisper pixels, maybe with black borders."])
		else:
			opts.append("Save when I leave")
			right.append("ON" if save_on_leave else "OFF")
			descs.append("Saves your game when you switch apps or close the browser, so you never lose progress.")
		opts.append("Back")
		right.append("")
		descs.append("")
		var i = await G.ui.menu("MORE SETTINGS", opts, right, descs, true, sel)
		if i < 0 or i == opts.size() - 1:
			return
		sel = i
		match opts[i]:
			"Auto-run": auto_run = not auto_run
			"Minimap": minimap = (minimap + 1) % MINIMAPS.size()
			"Clock": clock24 = not clock24
			"Battery saver (30 FPS)": battery = not battery
			"Show FPS": show_fps = not show_fps
			"Window size":
				win_size = (win_size + 1) % WINDOW_SIZES.size()
				_sized = false
			"Sharp pixels": sharp = not sharp
			"Save when I leave": save_on_leave = not save_on_leave
		apply()
		Sfx.play("select")
		save_settings()


func show_mobile() -> bool:
	return Touch.active or OS.has_feature("web") or OS.has_feature("mobile")


func mobile_menu() -> void:
	var sel := 0
	while true:
		var opts := ["Control style", "Buttons...", "Touch & feel...", "Screen & battery...", "Phone tips", "Test sound", "Reset mobile settings", "Back"]
		var right := [TOUCH_STYLES[touch_style], "", "", "", "", "", "", ""]
		var descs := [
			"D-pad: the normal controls.  Slide & tap: slide anywhere to walk, tap for A.  Floating D-pad: the D-pad pops up where your thumb lands.",
			"See-through, size, left-handed, height, notch space, RUN button, fading.",
			"Tap menus, finger gestures, slide speed and vibration.",
			"Game size, screen detail, keep the screen on, battery saver, minimap.",
			"Quick tips for playing on a phone or tablet.",
			"Plays a jingle. Hear nothing? Turn the volume up, and on iPhone turn off Silent mode.",
			"Put all the mobile settings back to normal.", ""]
		var i = await G.ui.menu("MOBILE SETTINGS", opts, right, descs, true, sel)
		if i < 0 or i >= 7:
			return
		sel = i
		match i:
			0:
				touch_style = (touch_style + 1) % TOUCH_STYLES.size()
				G.ui.toast(["D-pad & buttons", "Slide a finger to walk, tap for A!", "Put your thumb down anywhere on the left!"][touch_style], Color("8ef04a"))
			1:
				await _mobile_buttons()
			2:
				await _mobile_feel()
			3:
				await _mobile_screen()
			4:
				await phone_tips()
			5:
				Sfx.play("level")
			6:
				_reset_touch()
				G.ui.toast("Mobile settings reset!", Color("8ef04a"))
		Touch.refresh()
		if i == 0 or i == 6:
			Sfx.play("select")
		save_settings()


func _onoff(b: bool) -> String:
	return "ON" if b else "OFF"


## A settings sub-list: rows = [[name, value text, help text, Callable that changes it], ...]
func _sub_menu(title: String, rows_fn: Callable) -> void:
	var sel := 0
	while true:
		var rows: Array = rows_fn.call()
		var opts := []
		var right := []
		var descs := []
		for r in rows:
			opts.append(r[0])
			right.append(r[1])
			descs.append(r[2])
		opts.append("Back")
		right.append("")
		descs.append("")
		var i = await G.ui.menu(title, opts, right, descs, true, sel)
		if i < 0 or i >= rows.size():
			return
		sel = i
		(rows[i][3] as Callable).call()
		Sfx.play("select")
		apply_web_phone()
		Touch.refresh()
		save_settings()


func _mobile_buttons() -> void:
	await _sub_menu("BUTTONS", func() -> Array: return [
		["See-through", "%d%%" % touch_opacity, "How solid the buttons look (lower = more see-through).",
			func(): touch_opacity = 100 if touch_opacity <= 20 else touch_opacity - 20],
		["Size", TOUCH_SIZES[touch_size][0], "Make the buttons smaller or bigger.",
			func(): touch_size = (touch_size + 1) % TOUCH_SIZES.size()],
		["Left-handed", _onoff(touch_lefty), "Swap sides: move with your right thumb, buttons on the left.",
			func(): touch_lefty = not touch_lefty],
		["Height", TOUCH_HEIGHTS[touch_height][0], "Move the D-pad and A / B buttons up or down, to wherever your thumbs rest.",
			func(): touch_height = (touch_height + 1) % TOUCH_HEIGHTS.size()],
		["Notch space", TOUCH_EDGES[touch_edge][0], "Keep the buttons away from the edges of the screen (notches, rounded corners, phone cases).",
			func(): touch_edge = (touch_edge + 1) % TOUCH_EDGES.size()],
		["RUN button", _onoff(touch_quick), "Adds a RUN button: tap it to switch running on or off, so you don't have to hold B.",
			func(): touch_quick = not touch_quick],
		["Fade when idle", _onoff(touch_fade), "The buttons fade away when you're not touching them, and come back when you do.",
			func(): touch_fade = not touch_fade],
	])


func _toggle_vibrate() -> void:
	touch_vibrate = not touch_vibrate
	Touch.buzz(30)


func _toggle_battery() -> void:
	battery = not battery
	apply()


func _mobile_feel() -> void:
	await _sub_menu("TOUCH & FEEL", func() -> Array: return [
		["Tap menus", _onoff(touch_tapmenus), "Tap a menu row to pick it, tap to skip talking, drag to scroll, tap the minimap to open the map.",
			func(): touch_tapmenus = not touch_tapmenus],
		["Touch mini games", _onoff(touch_minis), "Work and fun mini games: tap answers, shelves, teeth, swimmers and targets, drag to dodge and catch. No D-pad needed!",
			func(): touch_minis = not touch_minis],
		["Gestures", _onoff(touch_gestures), "Two-finger tap = B (back).  Three-finger tap = MENU.  On the big map: drag to look around, pinch to zoom.",
			func(): touch_gestures = not touch_gestures],
		["Slide speed", TOUCH_SENS[touch_sens], "Slide & tap: how far you slide to move one step in a menu.",
			func(): touch_sens = (touch_sens + 1) % TOUCH_SENS.size()],
		["Back button = B", _onoff(touch_back), "The phone's Back button (or swiping back) works like B, so you don't leave the game by accident.",
			func(): touch_back = not touch_back],
		["Vibration", _onoff(touch_vibrate), "A tiny buzz when you press a button or get hit (Android phones, and iPhones with iOS 18).",
			_toggle_vibrate],
	])


func _mobile_screen() -> void:
	await _sub_menu("SCREEN & BATTERY", func() -> Array: return [
		["Game size", "Bigger" if touch_bigger else "Fit", "Fit: the game sits between the buttons.  Bigger: the game fills the screen and the buttons go on top.",
			func(): touch_bigger = not touch_bigger],
		["Screen detail", GFX[mobile_gfx][0], "Fast: smoothest, coolest phone.  Balanced: looks the same on most phones.  Sharpest: every pixel (can be slow on old phones).",
			func(): mobile_gfx = (mobile_gfx + 1) % GFX.size()],
		["Keep screen on", _onoff(keep_awake), "Stops your phone's screen going dark while you play.",
			func(): keep_awake = not keep_awake],
		["Battery saver", _onoff(battery), "Runs at 30 frames per second. Phones stay cooler and the battery lasts longer.",
			_toggle_battery],
		["Minimap", MINIMAPS[minimap], "Show the little map in the corner. Big = easier to read on a phone.",
			func(): minimap = (minimap + 1) % MINIMAPS.size()],
		["Save when I leave", _onoff(save_on_leave), "Saves your game when you switch apps or lock your phone, so you never lose progress.",
			func(): save_on_leave = not save_on_leave],
	])


func phone_tips() -> void:
	var tips := [
		"Add Sprinkleton to your Home Screen (Share, then Add to Home Screen) to play full screen, like a real app.",
		"Tap a menu row to pick it.  Tap anywhere to skip talking.  Drag up and down to scroll long lists.",
		"Two-finger tap = B (back).  Three-finger tap = opens the MENU.",
		"Tap the minimap to open the big map.  On the big map, drag to look around and pinch to zoom.",
		"Thumbs tired?  Try Floating D-pad or Slide & tap in Control style, or turn on the RUN button.",
		"Mini games tricky with the D-pad?  Turn on Touch mini games (Touch & feel) to tap and drag right on the game.",
		"Phone getting warm?  Set Screen detail to Fast and turn Battery saver on.",
		"Your game saves itself when you switch apps, so you never lose progress.",
	]
	for i in tips.size():
		await G.ui.say("TIP %d / %d" % [i + 1, tips.size()], tips[i])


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
