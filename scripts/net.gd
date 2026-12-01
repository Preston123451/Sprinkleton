extends Node
## Online multiplayer: one host + up to 3 friends, over ENet (UDP).  Autoload "Net".
##
## The HOST owns the world: time of day, story progress (flags/clues), the team sticker book,
## shared homes, and everyone's player records (saved in the host's multiplayer slot).
## Each player keeps their OWN money, items, kart, smarts, age, job experience and homes.
## Every computer runs its own copy of the game; this script keeps the shared parts in sync.

signal _connected_result(ok: bool, why: String)
signal _welcome_received
signal _battle_update(bid: int)
signal _woke_up

const PORT := 24565
const MAX_PLAYERS := 4
const GRACE_SAVE_SEC := 3.0

var active := false
var is_host := false
var my_name := ""
var my_id := 1
var world: Dictionary = {}          # host: {"world_name", "players": {name: record}, "play_time"}
var roster := {}                    # peer_id -> name (everyone, incl. host = 1)
var remotes := {}                   # peer_id -> {name, area, pos, target, dir, moving, driving, look, hat, car}
var net_clock := 480.0
var _last_shared := {}              # path -> json string (what everyone already knows)
var _sync_t := 0.0
var _pos_t := 0.0
var _rec_t := 0.0
var _clock_t := 0.0
var _peer: MultiplayerPeer
var _welcome: Dictionary = {}
var _reject_why := ""
var sleeping := {}                  # host: peer_id -> true
var _sleep_wait := false
var _sleep_asking := false
var battles := {}                   # host: bid -> battle dict;  everyone: bid -> last state
var _next_bid := 1
var pending_joins: Array = []       # battles we were pulled into, waiting for the world to be free
var pending_asks: Array = []        # home-share questions waiting for the world to be free
var upnp_status := ""
var public_ip := ""
var _upnp  # UPNP (not available in the web build)
var _upnp_thread: Thread


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	multiplayer.connected_to_server.connect(func(): _connected_result.emit(true, ""))
	multiplayer.connection_failed.connect(func(): _connected_result.emit(false, "Couldn't reach the host."))
	multiplayer.server_disconnected.connect(_on_server_gone)


func n_players() -> int:
	return maxi(1, roster.size())


func port() -> int:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--mp-port="):
			return int(a.substr(10))
	return PORT


# ================================================================== host / join
## Host a world from multiplayer slot `slot_i`. Returns "" on success or an error message.
func host_world(slot_i: int, name: String, world_name: String = "") -> String:
	G.use_slot("mp", slot_i)
	var d = G._read_save(G.SAVE_PATH)
	if d == null:
		d = G._read_save(G.BACKUP_PATH)
	if d == null or not d.get("mp", false):
		world = {"mp": true, "world_name": world_name if world_name != "" else "%s's World" % name, "players": {}, "shared": {},
			"play_time": 0.0}
	else:
		world = d
	if not ClassDB.class_exists("ENetMultiplayerPeer"):
		return "Online play isn't available in the browser version. Download the desktop game to play with friends!"
	_peer = ClassDB.instantiate("ENetMultiplayerPeer")
	var err: int = _peer.create_server(port(), MAX_PLAYERS - 1)
	if err != OK:
		return "Couldn't start hosting (port %d busy?). Close other copies of the game and try again." % port()
	multiplayer.multiplayer_peer = _peer
	active = true
	is_host = true
	my_id = 1
	my_name = name
	roster = {1: name}
	remotes.clear()
	battles.clear()
	sleeping.clear()
	var rec: Dictionary = world["players"].get(name, {})
	_apply_world_and_record(world.get("shared", {}), rec, name)
	net_clock = G.clock
	_reset_shared_baseline()
	if not G.test_mode:
		_start_upnp()
	return ""


## Join a friend's game. Returns "" on success (and G is filled in) or an error message.
func join(address: String, name: String) -> String:
	if not ClassDB.class_exists("ENetMultiplayerPeer"):
		return "Online play isn't available in the browser version. Download the desktop game to play with friends!"
	_peer = ClassDB.instantiate("ENetMultiplayerPeer")
	var err: int = _peer.create_client(address.strip_edges(), port())
	if err != OK:
		return "That address doesn't look right."
	multiplayer.multiplayer_peer = _peer
	_welcome = {}
	_reject_why = ""
	var timer := get_tree().create_timer(10.0)
	var done := {"ok": false, "why": "", "fin": false}
	var on_res := func(ok: bool, why: String):
		done["ok"] = ok
		done["why"] = why
		done["fin"] = true
	_connected_result.connect(on_res, CONNECT_ONE_SHOT)
	while not done["fin"] and timer.time_left > 0.0:
		await get_tree().process_frame
	if not done["fin"]:
		if _connected_result.is_connected(on_res):
			_connected_result.disconnect(on_res)
		_close()
		return "No answer from %s. Check the address, and that your friend is hosting." % address
	if not done["ok"]:
		_close()
		return str(done["why"])
	my_id = multiplayer.get_unique_id()
	_hello.rpc_id(1, name, G.VERSION)
	var t2 := get_tree().create_timer(10.0)
	while _welcome.is_empty() and _reject_why == "" and t2.time_left > 0.0:
		await get_tree().process_frame
	if _reject_why != "":
		_close()
		return _reject_why
	if _welcome.is_empty():
		_close()
		return "The host didn't answer. Try again!"
	active = true
	is_host = false
	my_name = name
	roster = {}
	for k in _welcome["roster"]:
		roster[int(k)] = _welcome["roster"][k]
	_apply_world_and_record(_welcome["shared"], _welcome["record"], name)
	net_clock = G.clock
	_reset_shared_baseline()
	return ""


var fresh_player := false


func is_new_player() -> bool:
	return fresh_player


func leave() -> void:
	if not active:
		return
	if is_host:
		save_world()
	else:
		_send_record()
	await get_tree().create_timer(0.3).timeout
	_close()


func _close() -> void:
	if _peer:
		_peer.close()
	multiplayer.multiplayer_peer = null
	_peer = null
	active = false
	is_host = false
	roster.clear()
	remotes.clear()
	battles.clear()
	pending_joins.clear()
	pending_asks.clear()
	_stop_upnp()


func _on_server_gone() -> void:
	if not active:
		return
	_close()
	G.ui.toast("The host left the game.", Color("ff8f6a"))
	G.world.busy = true
	await G.ui.say("", "Lost connection to the host. Your progress was saved in their world up to a few seconds ago.")
	G.world.busy = false
	G.main.back_to_title()


func _on_peer_connected(_id: int) -> void:
	pass


func _on_peer_disconnected(id: int) -> void:
	var nm: String = roster.get(id, "A friend")
	if is_host and roster.has(id):
		save_world()
	roster.erase(id)
	remotes.erase(id)
	sleeping.erase(id)
	if is_host:
		for bid in battles.keys():
			_battle_drop(bid, id)
		_roster.rpc(_roster_payload())
		_check_all_asleep()
	if active and G.ui:
		G.ui.toast("%s left the game." % nm, Color("ffb0b0"))


func _sender() -> int:
	var s := multiplayer.get_remote_sender_id()
	return 1 if s == 0 else s


func _roster_payload() -> Dictionary:
	var r := {}
	for k in roster:
		r[str(k)] = roster[k]
	return r


# ---------------------------------------------------------------- handshake (client -> host)
@rpc("any_peer", "reliable")
func _hello(name: String, version: String) -> void:
	if not is_host:
		return
	var id := _sender()
	if version != G.VERSION:
		_reject.rpc_id(id, "Version mismatch: the host has v%s and you have v%s. Restart the game so it updates, then try again." % [G.VERSION, version])
		return
	if roster.size() >= MAX_PLAYERS:
		_reject.rpc_id(id, "That world is full (%d players max)." % MAX_PLAYERS)
		return
	for k in roster:
		if str(roster[k]).to_lower() == name.to_lower():
			_reject.rpc_id(id, "Someone called %s is already playing. Pick a different name!" % name)
			return
	roster[id] = name
	var rec: Dictionary = world["players"].get(name, {})
	_welcome_msg.rpc_id(id, collect_shared_full(), rec, _roster_payload())
	_roster.rpc(_roster_payload())
	G.ui.toast("%s joined the game!" % name, Color("8ef04a"))
	Sfx.play("friend")


@rpc("authority", "reliable")
func _welcome_msg(shared: Dictionary, record: Dictionary, roster_d: Dictionary) -> void:
	_welcome = {"shared": shared, "record": record, "roster": roster_d}


@rpc("authority", "reliable")
func _reject(why: String) -> void:
	_reject_why = why


@rpc("authority", "reliable")
func _roster(r: Dictionary) -> void:
	var before := roster.duplicate()
	roster = {}
	for k in r:
		roster[int(k)] = r[k]
	for k in roster:
		if not before.has(k) and k != my_id and active and G.ui:
			G.ui.toast("%s joined the game!" % roster[k], Color("8ef04a"))
	for k in remotes.keys():
		if not roster.has(k):
			remotes.erase(k)


# ================================================================== per-frame sync
func _process(delta: float) -> void:
	if not active:
		return
	tick_bubbles(delta)
	# --- clock: the host's clock is the world's clock (keeps ticking during menus and battles)
	net_clock += delta * G.MINUTES_PER_SECOND
	if net_clock >= 1440.0:
		net_clock -= 1440.0
	G.clock = net_clock
	if is_host:
		_clock_t -= delta
		if _clock_t <= 0.0:
			_clock_t = 1.0
			_clock.rpc(net_clock, G.day, G.nights)
		world["play_time"] = float(world.get("play_time", 0.0)) + delta
	# --- my position (10x a second)
	_pos_t -= delta
	if _pos_t <= 0.0 and G.world:
		_pos_t = 0.1
		var w = G.world
		_pos.rpc({"area": G.area, "x": w.pos.x, "y": w.pos.y, "dir": w.dir, "mv": w.moving, "drv": w.driving,
			"look": G.player_look() if G.age > 0 else "player", "hat": str(G.xget("hat", "")), "car": int(G.car.get("armor", 1)), "cm": G.car_model(), "boat": Lake.boat_model() if Lake.boating else "", "lk": Look.cfg(),
			"mode": G.mode})
	for id in remotes:
		var r: Dictionary = remotes[id]
		r["pos"] = (r["pos"] as Vector2).lerp(r["target"], clampf(delta * 12.0, 0.0, 1.0))
	# --- shared world changes (story flags, clues, team stickers...)
	_sync_t -= delta
	if _sync_t <= 0.0:
		_sync_t = 0.4
		var patch := _diff_shared()
		if not patch.is_empty():
			if is_host:
				_shared_apply.rpc(patch)
			else:
				_shared_patch.rpc_id(1, patch)
	# --- my player record -> host (so the host can save it)
	_rec_t -= delta
	if _rec_t <= 0.0:
		_rec_t = GRACE_SAVE_SEC
		_send_record()
	# --- things that need the world to be free
	if G.mode == "world" and G.world and not G.world.busy and not G.ui.blocking():
		if not pending_joins.is_empty():
			var j: Dictionary = pending_joins.pop_front()
			G.world.run(_join_battle.bind(j))
		elif not pending_asks.is_empty():
			var a: Dictionary = pending_asks.pop_front()
			G.world.run(_answer_share.bind(a))


@rpc("authority", "unreliable_ordered")
func _clock(c: float, d: int, nights: int) -> void:
	# small drift is fixed smoothly, big jumps (sleeping) right away
	var diff := c - net_clock
	if absf(diff) > 30.0:
		net_clock = c
	else:
		net_clock += diff * 0.5
	# the host's day count is the real one (stops a morning being counted twice)
	G.day = d
	G.nights = nights


@rpc("any_peer", "unreliable_ordered")
func _pos(p: Dictionary) -> void:
	var id := _sender()
	if not roster.has(id):
		return
	var r: Dictionary = remotes.get(id, {})
	var tgt := Vector2(float(p.get("x", 0.0)), float(p.get("y", 0.0)))
	if r.is_empty() or str(r.get("area", "")) != str(p.get("area", "")):
		r["pos"] = tgt
	r["target"] = tgt
	r["name"] = roster[id]
	r["id"] = id
	r["lk"] = p.get("lk", {})
	for k in ["area", "dir", "look", "hat", "mode", "cm", "boat"]:
		r[k] = p.get(k, "")
	r["moving"] = bool(p.get("mv", false))
	r["driving"] = bool(p.get("drv", false))
	r["car"] = int(p.get("car", 1))
	remotes[id] = r


func _send_record() -> void:
	if not active:
		return
	var rec := player_record()
	if is_host:
		world["players"][my_name] = rec
	else:
		_record.rpc_id(1, rec)


@rpc("any_peer", "reliable")
func _record(rec: Dictionary) -> void:
	if not is_host:
		return
	var id := _sender()
	if roster.has(id):
		world["players"][roster[id]] = rec


# ================================================================== shared state
func _flatten_shared() -> Dictionary:
	var out := {}
	for k in G.flags:
		if not G.is_personal_flag(str(k)):
			out["flags/" + str(k)] = G.flags[k]
	for k in G.clues:
		out["clues/" + str(k)] = G.clues[k]
	for k in G.SHARED_EXT:
		if G.ext.has(k):
			out["ext/" + k] = G.ext[k]
	return out


func _diff_shared() -> Dictionary:
	var cur := _flatten_shared()
	var patch := {}
	for p in cur:
		var js := JSON.stringify(cur[p])
		if _last_shared.get(p, "") != js:
			patch[p] = cur[p]
			_last_shared[p] = js
	for p in _last_shared.keys():
		if not cur.has(p) and str(p).begins_with("flags/"):
			patch[p] = null
			_last_shared.erase(p)
	return patch


func _reset_shared_baseline() -> void:
	_last_shared.clear()
	var cur := _flatten_shared()
	for p in cur:
		_last_shared[p] = JSON.stringify(cur[p])


func _apply_patch(patch: Dictionary) -> void:
	for p in patch:
		var v = patch[p]
		var path := str(p)
		if path.begins_with("flags/"):
			var k := path.substr(6)
			if v == null:
				G.flags.erase(k)
			else:
				G.flags[k] = v
		elif path.begins_with("clues/"):
			G.clues[path.substr(6)] = v
		elif path == "nights":
			G.nights = maxi(G.nights, int(v))
		elif path.begins_with("ext/"):
			G.ext[path.substr(4)] = v
		if v == null:
			_last_shared.erase(path)
		else:
			_last_shared[path] = JSON.stringify(v)


@rpc("any_peer", "reliable")
func _shared_patch(patch: Dictionary) -> void:
	if not is_host:
		return
	_apply_patch(patch)
	var from := _sender()
	for id in roster:
		if id != 1 and id != from:
			_shared_apply.rpc_id(id, patch)


@rpc("authority", "reliable")
func _shared_apply(patch: Dictionary) -> void:
	_apply_patch(patch)


func collect_shared_full() -> Dictionary:
	var fl := {}
	for k in G.flags:
		if not G.is_personal_flag(str(k)):
			fl[k] = G.flags[k]
	var ex := {}
	for k in G.SHARED_EXT:
		if G.ext.has(k):
			ex[k] = G.ext[k]
	return {"day": G.day, "clock": G.clock, "nights": G.nights, "flags": fl, "clues": G.clues, "ext": ex}


## This player's own stuff (money, items, kart, smarts, age, jobs, homes...).
func player_record() -> Dictionary:
	var d := G.make_save_dict()
	for k in G.SHARED_KEYS:
		d.erase(k)
	var pf := {}
	for k in G.flags:
		if G.is_personal_flag(str(k)):
			pf[k] = G.flags[k]
	d["pflags"] = pf
	var ex: Dictionary = (d.get("ext", {}) as Dictionary).duplicate()
	for k in G.SHARED_EXT:
		ex.erase(k)
	d["ext"] = ex
	return d


func _apply_world_and_record(shared: Dictionary, rec: Dictionary, name: String) -> void:
	fresh_player = rec.is_empty() or not rec.has("px")
	var d: Dictionary = rec.duplicate(true)
	d["player_name"] = name
	d["day"] = shared.get("day", 1)
	d["clock"] = shared.get("clock", 480.0)
	d["nights"] = shared.get("nights", 0)
	d["clues"] = shared.get("clues", {})
	var fl: Dictionary = (shared.get("flags", {}) as Dictionary).duplicate()
	var pf: Dictionary = rec.get("pflags", {})
	for k in pf:
		fl[k] = pf[k]
	d["flags"] = fl
	var ex: Dictionary = (rec.get("ext", {}) as Dictionary).duplicate()
	var sx: Dictionary = shared.get("ext", {})
	for k in sx:
		ex[k] = sx[k]
	d["ext"] = ex
	d.erase("pflags")
	G.apply_save_dict(d)
	G.player_name = name


func save_world() -> bool:
	if not active:
		return false
	if not is_host:
		_send_record()
		_save_request.rpc_id(1)
		return true
	world["players"][my_name] = player_record()
	world["shared"] = collect_shared_full()
	world["mp"] = true
	world["game_version"] = G.VERSION
	return G.write_json_safely(G.SAVE_PATH, G.BACKUP_PATH, world)


@rpc("any_peer", "reliable")
func _save_request() -> void:
	if is_host:
		save_world()


# ================================================================== sleeping together
## Called when this player gets into bed. Returns true once morning comes.
func sleep_until_morning() -> bool:
	_sleep_wait = true
	if is_host:
		_sleep_flag(true)
	else:
		_sleep_flag.rpc_id(1, true)
	var woke := {"v": false}
	var cb := func(): woke["v"] = true
	_woke_up.connect(cb, CONNECT_ONE_SHOT)
	while not woke["v"] and active:
		var ready_n := sleeping.size() if is_host else -1
		_sleep_asking = true
		var c: int = await G.ui.ask("", "Zzz... Waiting for everyone to go to bed.%s" % ("" if ready_n < 0 else " (%d/%d asleep)" % [ready_n, n_players()]), ["Keep sleeping", "Get up"])
		_sleep_asking = false
		if woke["v"]:
			break
		if c == 1:
			break
	if _woke_up.is_connected(cb):
		_woke_up.disconnect(cb)
	_sleep_wait = false
	if is_host:
		_sleep_flag(false)
	elif active:
		_sleep_flag.rpc_id(1, false)
	return woke["v"]


@rpc("any_peer", "reliable")
func _sleep_flag(on: bool) -> void:
	if not is_host:
		return
	var id := _sender()
	if on:
		sleeping[id] = true
	else:
		sleeping.erase(id)
	_check_all_asleep()


func _check_all_asleep() -> void:
	if not is_host or sleeping.is_empty():
		return
	for id in roster:
		if not sleeping.has(id):
			return
	sleeping.clear()
	net_clock = float(G.DAY_START) + 1.0
	_clock.rpc(net_clock, G.day, G.nights)
	_wake.rpc()
	_wake()


@rpc("authority", "reliable")
func _wake() -> void:
	net_clock = float(G.DAY_START) + 1.0
	G.clock = net_clock
	_woke_up.emit()
	# close the "waiting for everyone" question properly (answer: keep sleeping -> we're awake now)
	if _sleep_asking and str(G.ui.dlg.get("mode", "")) == "ask":
		_sleep_asking = false
		G.ui.dlg = {}
		G.ui._dlg_done.emit(0)


# ================================================================== homes: sharing
func home_owner(id: String) -> String:
	var hs: Dictionary = G.xdict("home_share")
	return str((hs.get(id, {}) as Dictionary).get("owner", ""))


func is_home_guest(id: String) -> bool:
	var hs: Dictionary = G.xdict("home_share")
	return G.player_name in (hs.get(id, {}) as Dictionary).get("guests", [])


func register_home(id: String) -> void:
	var hs: Dictionary = G.xdict("home_share")
	if not hs.has(id):
		hs[id] = {"owner": G.player_name, "guests": []}


func ask_to_share(id: String) -> void:
	var owner := home_owner(id)
	for pid in roster:
		if roster[pid] == owner:
			if pid == my_id:
				return
			if is_host:
				_share_ask_relay(pid, id, my_name)
			else:
				_share_ask.rpc_id(1, owner, id)
			G.ui.toast("Asked %s if you can move in. Wait for their answer!" % owner, Color("ffe066"))
			return
	G.ui.toast("%s isn't online right now. Ask them when they're playing!" % owner, Color("ffb0b0"))


@rpc("any_peer", "reliable")
func _share_ask(owner: String, home_id: String) -> void:
	if not is_host:
		return
	var from_name: String = roster.get(_sender(), "?")
	for pid in roster:
		if roster[pid] == owner:
			_share_ask_relay(pid, home_id, from_name)


func _share_ask_relay(pid: int, home_id: String, from_name: String) -> void:
	if pid == 1:
		_share_question(home_id, from_name)
	else:
		_share_question.rpc_id(pid, home_id, from_name)


@rpc("authority", "reliable")
func _share_question(home_id: String, from_name: String) -> void:
	pending_asks.append({"home": home_id, "from": from_name})


func _answer_share(a: Dictionary) -> void:
	var hname: String = L.HOMES.get(a["home"], {}).get("name", a["home"])
	var c: int = await G.ui.ask("", "%s wants to move into your %s with you. Share your home?" % [a["from"], hname], ["Yes, move in!", "No thanks"])
	if c == 0:
		var hs: Dictionary = G.xdict("home_share")
		var e: Dictionary = hs.get(a["home"], {"owner": G.player_name, "guests": []})
		if not (a["from"] in e["guests"]):
			(e["guests"] as Array).append(a["from"])
		hs[a["home"]] = e
		G.ext["home_share"] = hs.duplicate(true)   # new value -> gets synced
		G.ui.toast("%s moved in! Home sweet home." % a["from"], Color("8ef04a"))


# ================================================================== co-op battles
## Called when this player starts a fight. Returns the battle id (0 = solo).
func battle_begin(eid: String, is_night: bool) -> int:
	if not active:
		return 0
	var bid := -1
	if is_host:
		bid = _battle_open(1, eid, is_night)
	else:
		_battle_start_req.rpc_id(1, eid, is_night, G.area, G.world.pos)
		var t0 := get_tree().create_timer(3.0)
		while not battles.has(-my_id) and t0.time_left > 0.0:
			await get_tree().process_frame
		var st: Dictionary = battles.get(-my_id, {})
		battles.erase(-my_id)
		bid = int(st.get("bid", 0))
		if bid > 0:
			battles[bid] = st
	return maxi(bid, 0)


@rpc("any_peer", "reliable")
func _battle_start_req(eid: String, is_night: bool, area: String, pos: Vector2) -> void:
	if not is_host:
		return
	var id := _sender()
	if roster.has(id):
		remotes[id] = remotes.get(id, {})
		remotes[id]["area"] = area
		remotes[id]["target"] = pos
		remotes[id]["pos"] = pos
	var bid := _battle_open(id, eid, is_night)
	_battle_opened.rpc_id(id, battles[bid])


@rpc("authority", "reliable")
func _battle_opened(st: Dictionary) -> void:
	battles[-my_id] = st


func _player_area_pos(id: int) -> Array:
	if id == my_id:
		return [G.area, G.world.pos, G.mode]
	var r: Dictionary = remotes.get(id, {})
	return [str(r.get("area", "")), r.get("pos", Vector2(-9999, -9999)), str(r.get("mode", ""))]


func _battle_open(starter: int, eid: String, is_night: bool) -> int:
	var bid := _next_bid
	_next_bid += 1
	var sp: Array = _player_area_pos(starter)
	var parts := [starter]
	for id in roster:
		if id == starter:
			continue
		var op: Array = _player_area_pos(id)
		if G.test_mode:
			print("[net] battle ", eid, ": starter in ", sp[0], "; ", roster.get(id, "?"), " is in ", op[0], " mode ", op[2], " dist ", (op[1] as Vector2).distance_to(sp[1]))
		if op[0] != sp[0] or op[2] != "world":
			continue
		if eid == "boss" or (op[1] as Vector2).distance_to(sp[1]) < 12.0 * 16.0:
			parts.append(id)
	var d: Dictionary = Data.ENEMIES[eid]
	var scale := 1.0 + 0.75 * (parts.size() - 1)
	var hp := int(round(float(d["hp"]) * scale * 1.15))
	var names := []
	for id in parts:
		names.append(roster.get(id, "?"))
	var st := {"bid": bid, "eid": eid, "night": is_night, "hp": hp, "max": hp, "chill": 0, "turn": 1, "result": "",
		"stage": 1, "parts": parts, "names": names, "acted": [], "starter": roster.get(starter, "?")}
	battles[bid] = st
	for id in parts:
		if id == starter:
			continue
		if id == 1:
			_battle_pull(st)
		else:
			_battle_pull.rpc_id(id, st)
	return bid


@rpc("authority", "reliable")
func _battle_pull(st: Dictionary) -> void:
	battles[int(st["bid"])] = st
	pending_joins.append(st)


func _join_battle(st: Dictionary) -> void:
	if G.mode != "world":
		return
	G.ui.toast("%s needs help! Jumping into the fight!" % st.get("starter", "A friend"), Color("ff8f6a"))
	await G.main.fight_coop(str(st["eid"]), bool(st["night"]), int(st["bid"]))


## After acting: tell the host what my turn did, then wait for everyone. Returns the new state.
func battle_turn(bid: int, turn: int, dhp: int, dchill: int, done: String) -> Dictionary:
	if is_host:
		_battle_report_apply(1, bid, turn, dhp, dchill, done)
	else:
		_battle_report.rpc_id(1, bid, turn, dhp, dchill, done)
	var t0 := 0.0
	while active:
		var st: Dictionary = battles.get(bid, {})
		if st.is_empty():
			return {"result": "flee"}
		if str(st.get("result", "")) != "" or int(st.get("turn", 0)) > turn:
			return st
		await get_tree().process_frame
		t0 += get_process_delta_time()
		if is_host and t0 > 35.0:
			_battle_advance(bid)   # someone is AFK: don't wait forever
	return {"result": "flee"}


func battle_leave(bid: int) -> void:
	if bid <= 0:
		return
	if is_host:
		_battle_drop(bid, 1)
	elif active:
		_battle_leave_req.rpc_id(1, bid)
	battles.erase(bid)


@rpc("any_peer", "reliable")
func _battle_leave_req(bid: int) -> void:
	if is_host:
		_battle_drop(bid, _sender())


@rpc("any_peer", "reliable")
func _battle_report(bid: int, turn: int, dhp: int, dchill: int, done: String) -> void:
	if is_host:
		_battle_report_apply(_sender(), bid, turn, dhp, dchill, done)


func _battle_report_apply(id: int, bid: int, turn: int, dhp: int, dchill: int, done: String) -> void:
	var st: Dictionary = battles.get(bid, {})
	if st.is_empty() or str(st["result"]) != "":
		return
	st["hp"] = clampi(int(st["hp"]) + dhp, 0, int(st["max"]))
	st["chill"] = clampi(int(st["chill"]) + dchill, 0, 100)
	if not (id in st["acted"]):
		(st["acted"] as Array).append(id)
	if done == "friend" and int(st["chill"]) >= 100:
		st["result"] = "friend"
	elif int(st["hp"]) <= 0:
		st["result"] = "bonk"
	if str(st["result"]) != "" and str(st["eid"]) == "boss" and int(st["stage"]) == 1:
		# MULTIPLAYER FINAL BOSS: he comes back for round two!
		st["result"] = ""
		st["stage"] = 2
		var mx := int(round(260.0 * (1.0 + 0.75 * ((st["parts"] as Array).size() - 1))))
		st["hp"] = mx
		st["max"] = mx
		st["chill"] = 0
		st["acted"] = []
		st["turn"] = int(st["turn"]) + 1
		_battle_broadcast(bid)
		return
	var all := true
	for p in st["parts"]:
		if not (p in st["acted"]):
			all = false
	if all or str(st["result"]) != "":
		_battle_advance(bid)
	else:
		_battle_broadcast(bid)


func _battle_advance(bid: int) -> void:
	var st: Dictionary = battles.get(bid, {})
	if st.is_empty():
		return
	if str(st["result"]) == "":
		st["turn"] = int(st["turn"]) + 1
		st["acted"] = []
	_battle_broadcast(bid)
	if str(st["result"]) != "":
		var keep := st.duplicate()
		get_tree().create_timer(30.0).timeout.connect(func(): if battles.get(bid, {}) == keep: battles.erase(bid))


func _battle_drop(bid: int, id: int) -> void:
	var st: Dictionary = battles.get(bid, {})
	if st.is_empty():
		return
	(st["parts"] as Array).erase(id)
	(st["acted"] as Array).erase(id)
	if (st["parts"] as Array).is_empty():
		battles.erase(bid)
		return
	var all := true
	for p in st["parts"]:
		if not (p in st["acted"]):
			all = false
	if all:
		_battle_advance(bid)


func _battle_broadcast(bid: int) -> void:
	var st: Dictionary = battles[bid]
	for p in st["parts"]:
		if p == 1:
			_battle_state(st.duplicate(true))
		else:
			_battle_state.rpc_id(p, st)


@rpc("authority", "reliable")
func _battle_state(st: Dictionary) -> void:
	battles[int(st["bid"])] = st
	_battle_update.emit(int(st["bid"]))


# ================================================================== chat, emotes, gifts
const EMOTES := ["<3", "Hi!", "!", "?", "HAHA", "Zzz", "GG", "Help!"]
var bubbles := {}   # peer_id -> {"text", "t"}


func say_chat(text: String) -> void:
	text = text.strip_edges().substr(0, 40)
	if text == "" or not active:
		return
	bubbles[my_id] = {"text": text, "t": 5.0}
	_chat.rpc(text)


@rpc("any_peer", "reliable")
func _chat(text: String) -> void:
	var id := _sender()
	bubbles[id] = {"text": text.substr(0, 40), "t": 5.0}
	if G.ui:
		G.ui.toast("%s: %s" % [roster.get(id, "?"), text.substr(0, 40)], Color("7fd8ff"))


func bubble_for(id: int) -> String:
	var b: Dictionary = bubbles.get(id, {})
	return str(b.get("text", "")) if float(b.get("t", 0.0)) > 0.0 else ""


func tick_bubbles(delta: float) -> void:
	for k in bubbles.keys():
		bubbles[k]["t"] = float(bubbles[k]["t"]) - delta
		if float(bubbles[k]["t"]) <= 0.0:
			bubbles.erase(k)


## Give coins or an item to another player.
func gift(to_id: int, coins: int, item: String) -> bool:
	if not roster.has(to_id) or to_id == my_id:
		return false
	if coins > 0:
		if G.coins < coins:
			return false
		G.coins -= coins
	if item != "":
		if not G.has_item(item):
			return false
		G.use_item(item)
	_gift.rpc_id(to_id, coins, item, my_name)
	_send_record()
	return true


@rpc("any_peer", "reliable")
func _gift(coins: int, item: String, from: String) -> void:
	if coins > 0:
		G.coins += coins
	if item != "" and Data.ITEMS.has(item):
		G.add_item(item)
	Sfx.play("coin")
	if G.ui:
		G.ui.toast("%s gave you %s!" % [from, ("%d coins" % coins) if coins > 0 else Data.ITEMS.get(item, {}).get("name", item)], Color("8ef04a"))


# ================================================================== world messages (admin)
func broadcast_message(from: String, msg: String) -> void:
	if is_host:
		_world_msg.rpc(from, msg)
	else:
		_world_msg_req.rpc_id(1, from, msg)


@rpc("any_peer", "reliable")
func _world_msg_req(from: String, msg: String) -> void:
	if is_host:
		_world_msg.rpc(from, msg)
		_world_msg(from, msg)


@rpc("authority", "reliable")
func _world_msg(from: String, msg: String) -> void:
	if from == my_name:
		return   # the sender already sees it
	if G.ui:
		G.ui.show_banner.call_deferred("MESSAGE FROM %s" % from.to_upper(), msg, Color("ffe066"), 4.0)
		Sfx.play("bell", 1.5)


# ================================================================== router port (UPnP)
func _start_upnp() -> void:
	upnp_status = "Opening your router's port..."
	_upnp_thread = Thread.new()
	_upnp_thread.start(_upnp_work)


func _upnp_work() -> void:
	if not ClassDB.class_exists("UPNP"):
		return
	_upnp = ClassDB.instantiate("UPNP")
	var err: int = _upnp.discover(2500, 2)
	if err != 0 or _upnp.get_gateway() == null or not _upnp.get_gateway().is_valid_gateway():
		call_deferred("_set_upnp", "Couldn't open the router port automatically. Friends on the same Wi-Fi can still join.", "")
		return
	var r: int = _upnp.add_port_mapping(port(), port(), "Sprinkleton", "UDP")
	var ip: String = _upnp.query_external_address()
	if r == 0:  # UPNP_RESULT_SUCCESS
		call_deferred("_set_upnp", "Router port opened! Friends anywhere can join.", ip)
	else:
		call_deferred("_set_upnp", "Couldn't open the router port automatically. Friends on the same Wi-Fi can still join.", ip)


func _set_upnp(status: String, ip: String) -> void:
	upnp_status = status
	public_ip = ip


func _stop_upnp() -> void:
	if _upnp_thread:
		_upnp_thread.wait_to_finish()
		_upnp_thread = null
	if _upnp and _upnp.get_gateway() and _upnp.get_gateway().is_valid_gateway():
		_upnp.delete_port_mapping(port(), "UDP")
	_upnp = null


func local_ips() -> Array:
	var out := []
	for a in IP.get_local_addresses():
		var s := str(a)
		if s.begins_with("192.168.") or s.begins_with("10.") or (s.begins_with("172.") and s.split(".").size() == 4):
			out.append(s)
	return out


func _exit_tree() -> void:
	if active:
		if is_host:
			save_world()
		_close()
