extends Node
## v1.0: the Journal: "what do I do next?" + checklists of everything there is to find.
## Autoload "Jr". Opened from the pause menu.


func narrate(text: String) -> void:
	await G.ui.say("", text)


func goals() -> Array:
	var out := []
	out.append("STORY: " + S.objective())
	if G.life_mode():
		out.append("LIFE: " + L.life_objective())
	var st := Story2.objective()
	if st != "":
		out.append("NEW STORY: " + st)
	var st3 := Story3.objective()
	if st3 != "":
		out.append("THE STAR KID: " + st3)
	if not G.task.is_empty():
		out.append("JOB IN PROGRESS: " + L.task_text())
	var q: Array = X.todays_request()
	if int(G.xget("request_claimed", -1)) != G.day:
		out.append("DAILY REQUEST (Clerk Kandy, City Hall): %s  (%d/%d)" % [q[2], G.today_count(q[0]), int(q[1])])
	return out


func checklist() -> Array:
	var rows := []
	rows.append(["Stickers", G.xdict("stickers").size(), X.STICKERS.size()])
	rows.append(["Paintings seen", G.xdict("art_seen").size(), X.PAINTINGS.size()])
	rows.append(["Fossils donated", G.xdict("donated").size(), X.FOSSILS.size()])
	rows.append(["Fish species", G.xdict("fish_caught").size(), X.FISH.size()])
	rows.append(["Trail stamps", G.xdict("stamps").size(), J.STAMPS.size()])
	rows.append(["Homes", L.home_count(), L.HOMES.size()])
	rows.append(["Cars", G.cars_owned().size(), G.CAR_ORDER.size()])
	rows.append(["Boats", Lake.boats_owned().size(), Lake.BOAT_ORDER.size()])
	rows.append(["Spaceships", Story3.ships_owned().size(), Story3.SHIP_ORDER.size()])
	var zs := 0
	for z in Zn.ZONES:
		if G.flag("zone_" + z):
			zs += 1
	rows.append(["Wild places explored", zs, Zn.ZONES.size()])
	rows.append(["House pets", D.house_pets().size(), D.PET_ORDER.size()])
	var tried := 0
	for j in J.JOB_LIST:
		if int(G.jobs.get(j[0], 0)) > 0:
			tried += 1
	rows.append(["Jobs tried", tried, J.JOB_LIST.size()])
	var gp := 0
	for c in G.main.kart.CUPS.size():
		var b: int = G.main.kart.best_place(c)
		if b >= 1 and b <= 3:
			gp += 1
	rows.append(["Grand Prix trophies", gp, G.main.kart.CUPS.size()])
	rows.append(["Clues", G.clue_count(), 4])
	return rows


## Short hints for things the player hasn't found yet (first few only).
func hints() -> Array:
	var h := []
	var add := func(cond: bool, text: String):
		if cond and h.size() < 4:
			h.append(text)
	add.call(not G.car["owned"], "Buy a go-kart at the Turbo Taffy Garage. It's much faster than walking!")
	add.call(L.home_count() == 0, "Buy a house at Doughnut Homes. You can sleep (and save) there, and nobody can break in.")
	add.call(not G.has_item("rod"), "Get a fishing rod (Finn, Captain Salt or the Marina) and fish in any water.")
	add.call(G.xdict("stamps").size() < J.STAMPS.size(), "Explore Gumdrop Woods (east of Bubblegum Bay) and collect Trail Passport stamps.")
	add.call(Lake.boats_owned().is_empty(), "Visit the Marina on Lake Lollipop (south of the Bay) to buy a boat.")
	add.call(int(G.car.get("speed", 1)) < 3, "Speed Lv 3 lets your kart jump the canyon to the far east.")
	add.call(D.total_placed() == 0 and L.home_count() > 0, "Decorate your home: Interior Iris at Doughnut Homes, then Menu > Decorate Home.")
	add.call(D.house_pets().is_empty() and L.home_count() > 0, "Adopt a house pet at the Pet Palace.")
	add.call(G.age < 2 and G.life_mode(), "Go to school in Bubblegum Bay to get smarter and earn your diploma.")
	add.call(G.age == 2 and not G.flag("millionaire"), "Buy businesses at the Gumdrop Bank. They pay every morning. Goal: 1,000,000 coins!")
	add.call(G.flag("millionaire") and not G.flag("went_home"), "You're a millionaire! The bus stop by City Hall can take you home now.")
	add.call(not G.flag("gp_met"), "Race in the Kart Grand Prix at the Sugar Speedway (Bubblegum Bay).")
	add.call(not G.flag("range_met"), "Try the Candy Range in Gingerbread Village. Pop targets with a bubble gun!")
	return h


func journal() -> void:
	while true:
		var i = await G.ui.menu("JOURNAL", ["What to do next", "Checklist", "Hints", "Back"], [], [
			"Your current goals: story, job, daily request.", "Everything there is to collect, and how much you've found.",
			"Ideas for what to try next.", ""])
		match i:
			0:
				for g in goals():
					await narrate(g)
			1:
				var opts := []
				var right := []
				for r in checklist():
					opts.append(("★ " if int(r[1]) >= int(r[2]) else "  ") + str(r[0]))
					right.append("%d / %d" % [int(r[1]), int(r[2])])
				await G.ui.menu("CHECKLIST", opts, right)
			2:
				var hs := hints()
				if hs.is_empty():
					await narrate("You've tried just about everything! Go for 100% on the Checklist.")
				for x in hs:
					await narrate("TIP: " + x)
			_:
				return
