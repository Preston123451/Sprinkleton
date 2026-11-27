extends Node
## Tiny chiptune synth: generates sound effects and looping music at runtime.

const RATE := 16000
var sounds := {}
var songs := {}
var music: AudioStreamPlayer
var players: Array = []
var current_song := ""
var music_volume := 0.55
var muted := false

const NOTE := {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	music = AudioStreamPlayer.new()
	music.volume_db = linear_to_db(music_volume)
	add_child(music)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.volume_db = -6.0
		add_child(p)
		players.append(p)
	_make_sounds()


func freq(n: String) -> float:
	# "C4", "F#5", "Bb3"
	var name := n[0]
	var semis: int = NOTE[name]
	var i := 1
	if n.length() > 2:
		if n[1] == "#":
			semis += 1
			i = 2
		elif n[1] == "b":
			semis -= 1
			i = 2
	var octave := int(n.substr(i))
	return 440.0 * pow(2.0, (semis + (octave - 4) * 12) / 12.0)


func _wav(buf: PackedFloat32Array, loop: bool) -> AudioStreamWAV:
	var data := PackedByteArray()
	data.resize(buf.size() * 2)
	for i in buf.size():
		data.encode_s16(i * 2, int(clamp(buf[i], -1.0, 1.0) * 32000.0))
	var w := AudioStreamWAV.new()
	w.format = AudioStreamWAV.FORMAT_16_BITS
	w.mix_rate = RATE
	w.stereo = false
	w.data = data
	if loop:
		w.loop_mode = AudioStreamWAV.LOOP_FORWARD
		w.loop_begin = 0
		w.loop_end = buf.size()
	return w


func _osc(wave: String, phase: float) -> float:
	var p := fmod(phase, 1.0)
	match wave:
		"square":
			return 1.0 if p < 0.5 else -1.0
		"pulse":
			return 1.0 if p < 0.25 else -1.0
		"tri":
			return 4.0 * abs(p - 0.5) - 1.0
		"saw":
			return 2.0 * p - 1.0
		"noise":
			return randf() * 2.0 - 1.0
	return sin(phase * TAU)


func _tone(buf: PackedFloat32Array, start: int, dur: float, f0: float, f1: float, wave: String, vol: float, decay: float = 4.0) -> void:
	var n := int(dur * RATE)
	if start + n > buf.size():
		buf.resize(start + n)
	var phase := 0.0
	for i in n:
		var t := float(i) / n
		var f: float = lerpf(f0, f1, t)
		phase += f / RATE
		var env: float = exp(-decay * t) * minf(1.0, i / 80.0) * minf(1.0, (n - i) / 120.0)
		buf[start + i] += _osc(wave, phase) * vol * env


func _make_sounds() -> void:
	var s := {
		"blip": [[0.03, 880, 880, "square", 0.12, 1.0]],
		"select": [[0.05, 660, 990, "square", 0.18, 2.0]],
		"back": [[0.06, 500, 300, "square", 0.15, 2.0]],
		"hit": [[0.12, 220, 80, "square", 0.3, 3.0], [0.1, 0, 0, "noise", 0.2, 5.0]],
		"bonk": [[0.18, 400, 90, "square", 0.35, 3.0]],
		"hurt": [[0.2, 300, 120, "saw", 0.3, 2.0]],
		"coin": [[0.06, 988, 988, "square", 0.2, 1.0], [0.18, 1319, 1319, "square", 0.2, 3.0, 0.06]],
		"heal": [[0.3, 500, 1000, "tri", 0.3, 1.0]],
		"level": [[0.1, 523, 523, "square", 0.2, 1.0], [0.1, 659, 659, "square", 0.2, 1.0, 0.1], [0.3, 784, 784, "square", 0.2, 2.0, 0.2]],
		"bell": [[1.4, 330, 330, "tri", 0.4, 2.5], [1.4, 495, 495, "sine", 0.25, 3.0], [1.4, 660, 660, "sine", 0.15, 4.0, 0.0]],
		"friend": [[0.12, 587, 587, "tri", 0.3, 1.0], [0.12, 740, 740, "tri", 0.3, 1.0, 0.12], [0.35, 880, 880, "tri", 0.3, 2.0, 0.24]],
		"engine": [[0.25, 80, 110, "saw", 0.18, 1.0]],
		"jump": [[0.4, 200, 700, "square", 0.2, 1.5]],
		"crash": [[0.35, 0, 0, "noise", 0.35, 4.0], [0.3, 150, 60, "square", 0.2, 3.0]],
		"pour": [[0.2, 0, 0, "noise", 0.12, 1.0]],
		"wrong": [[0.12, 200, 200, "square", 0.2, 1.0], [0.2, 150, 150, "square", 0.2, 1.0, 0.12]],
		"door": [[0.1, 300, 200, "tri", 0.3, 3.0]],
		"shot": [[0.15, 900, 300, "square", 0.15, 3.0]],
		"pop": [[0.08, 600, 1200, "sine", 0.3, 4.0]],
	}
	for k in s:
		var buf := PackedFloat32Array()
		for part in s[k]:
			var start := int((part[6] if part.size() > 6 else 0.0) * RATE)
			_tone(buf, start, part[0], part[1], part[2], part[3], part[4], part[5])
		sounds[k] = _wav(buf, false)


func play(name: String, pitch: float = 1.0) -> void:
	if muted or not sounds.has(name):
		return
	for p in players:
		if not p.playing:
			p.stream = sounds[name]
			p.pitch_scale = pitch
			p.play()
			return
	players[0].stream = sounds[name]
	players[0].play()


# ------------------------------------------------------------------ music
# Each song: bpm, then tracks [wave, vol, "notes"], notes separated by spaces,
# "-" holds previous note, "." is rest. Each token = one eighth note.
const SONGS := {
	"title": [132, [
		["pulse", 0.11, "E5 . G5 . A5 - G5 E5 C5 . D5 E5 - - . . E5 . G5 . A5 - C6 A5 G5 - E5 - D5 - - ."],
		["tri", 0.22, "C3 - G3 - C3 - G3 - A2 - E3 - A2 - E3 - F2 - C3 - F2 - C3 - G2 - D3 - G2 - B2 -"],
	]],
	"town": [124, [
		["pulse", 0.10, "C5 . E5 G5 - E5 C5 . D5 . F5 A5 - F5 D5 . E5 . G5 C6 - B5 A5 G5 F5 - E5 - D5 - . . C5 . E5 G5 - E5 C5 . D5 . F5 A5 - C6 A5 . G5 - E5 - C5 - D5 - C5 - - - . . . ."],
		["tri", 0.22, "C3 . G3 . C3 . G3 . D3 . A3 . D3 . A3 . E3 . B3 . A2 . E3 . F2 . C3 . G2 . D3 . C3 . G3 . C3 . G3 . D3 . A3 . D3 . A3 . F2 . C3 . G2 . D3 . C3 . G2 . C3 . . ."],
		["noise", 0.04, "x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . . x . . ."],
	]],
	"night": [140, [
		["square", 0.08, "A4 . C5 . E5 . D5 C5 A4 . G4 . A4 - - . A4 . C5 . E5 . G5 E5 D5 . C5 . D5 - - . F4 . A4 . C5 . B4 A4 G4 . E4 . G4 - - . A4 . C5 . E5 . D5 . C5 B4 A4 . A4 - - ."],
		["tri", 0.24, "A2 A2 . A2 E3 . A2 . A2 A2 . A2 G2 . A2 . F2 F2 . F2 C3 . F2 . G2 G2 . G2 D3 . G2 . F2 F2 . F2 C3 . F2 . E2 E2 . E2 B2 . E2 . A2 A2 . A2 E3 . A2 . A2 . E2 . A2 . . ."],
		["noise", 0.05, "x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x . x ."],
	]],
	"battle": [160, [
		["square", 0.08, "E5 E5 . E5 G5 . E5 . D5 D5 . D5 F5 . D5 . C5 C5 . C5 E5 . G5 . A5 - G5 - E5 - D5 - E5 E5 . E5 G5 . E5 . D5 D5 . D5 F5 . A5 . G5 . E5 . C5 . D5 . E5 - - - . . . ."],
		["tri", 0.24, "C3 C3 G3 C3 C3 C3 G3 C3 Bb2 Bb2 F3 Bb2 Bb2 Bb2 F3 Bb2 A2 A2 E3 A2 A2 A2 E3 A2 F2 F2 C3 F2 G2 G2 D3 G2 C3 C3 G3 C3 C3 C3 G3 C3 Bb2 Bb2 F3 Bb2 Bb2 Bb2 F3 Bb2 A2 A2 E3 A2 F2 F2 C3 F2 G2 G2 D3 G2 G2 . . ."],
		["noise", 0.06, "x . x x x . x . x . x x x . x . x . x x x . x . x . x x x x x x x . x x x . x . x . x x x . x . x . x x x . x . x . x x x x x x"],
	]],
	"boss": [150, [
		["square", 0.09, "A4 . A4 . C5 . A4 . E5 - D5 - C5 - B4 - A4 . A4 . C5 . E5 . G5 - F5 - E5 - D5 - F5 . F5 . E5 . D5 . C5 - D5 - E5 - . . A4 . C5 . E5 . A5 . G#5 - - - E5 - - -"],
		["tri", 0.26, "A2 A2 A2 A2 A2 A2 A2 A2 A2 A2 A2 A2 G2 G2 G2 G2 A2 A2 A2 A2 A2 A2 A2 A2 C3 C3 C3 C3 B2 B2 B2 B2 F2 F2 F2 F2 F2 F2 F2 F2 E2 E2 E2 E2 E2 E2 E2 E2 A2 A2 A2 A2 A2 A2 A2 A2 E2 E2 E2 E2 E2 E2 E2 E2"],
		["noise", 0.07, "x . x . x x x . x . x . x x x . x . x . x x x . x . x . x x x x x . x . x x x . x . x . x x x . x . x . x x x . x x x x x x x x"],
	]],
	"race": [176, [
		["square", 0.08, "G5 . G5 A5 B5 . G5 . D6 . B5 . A5 G5 E5 . F#5 . F#5 G5 A5 . F#5 . D5 . E5 F#5 G5 - - . G5 . G5 A5 B5 . G5 . D6 . E6 . D6 B5 G5 . A5 . B5 A5 G5 . F#5 . G5 - - - . . . ."],
		["tri", 0.24, "G2 G3 G2 G3 G2 G3 G2 G3 E2 E3 E2 E3 E2 E3 E2 E3 C3 C3 C3 C3 D3 D3 D3 D3 G2 G3 G2 G3 D3 D3 D3 D3 G2 G3 G2 G3 G2 G3 G2 G3 C3 C3 C3 C3 C3 C3 C3 C3 D3 D3 D3 D3 D3 D3 D3 D3 G2 G2 G2 G2 G2 . . ."],
		["noise", 0.06, "x . x . x . x x x . x . x . x x x . x . x . x x x . x . x x x x x . x . x . x x x . x . x . x x x . x . x . x x x x x x x x x x"],
	]],
	"woods": [100, [
		["tri", 0.15, "G5 - E5 - D5 - E5 G5 A5 - G5 - E5 - - - D5 - B4 - A4 - B4 D5 E5 - D5 - B4 - - - G5 - E5 - D5 - E5 G5 C6 - B5 - A5 - G5 - E5 - D5 - E5 - G5 - - - - - . ."],
		["tri", 0.17, "C3 - - - G3 - - - C3 - - - G3 - - - G2 - - - D3 - - - G2 - - - D3 - - - A2 - - - E3 - - - F2 - - - C3 - - - G2 - - - D3 - - - C3 - - - - - - -"],
		["noise", 0.015, "x . . . . . . . x . . . . . . . x . . . . . . . x . . . . . . . x . . . . . . . x . . . . . . . x . . . . . . . x . . . . . . ."],
	]],
	"museum": [84, [
		["tri", 0.16, "E5 - - G5 - - C6 - B5 - G5 - - - . . D5 - - F5 - - B5 - A5 - F5 - - - . . C5 - - E5 - - A5 - G5 - E5 - C5 - D5 - E5 - - - - - . . . ."],
		["tri", 0.18, "C3 - - - - - G2 - - - - - . . . . D3 - - - - - G2 - - - - - . . . . A2 - - - - - E3 - - - - - F2 - - - G2 - - - C3 - - - . . . ."],
	]],
	"ending": [96, [
		["tri", 0.2, "C5 - E5 - G5 - - - A5 - G5 - E5 - - - F5 - A5 - C6 - - - B5 - G5 - D5 - - - C5 - E5 - G5 - - - A5 - G5 - E5 - C5 - D5 - - - G4 - - - C5 - - - - - - -"],
		["tri", 0.2, "C3 - - - G3 - - - A2 - - - E3 - - - F2 - - - C3 - - - G2 - - - D3 - - - C3 - - - G3 - - - A2 - - - E3 - - - F2 - - - G2 - - - C3 - - - - - - -"],
	]],
}


func _render_song(name: String) -> AudioStreamWAV:
	var spec: Array = SONGS[name]
	var bpm: float = spec[0]
	var step := 60.0 / bpm / 2.0
	var longest := 0
	for tr in spec[1]:
		longest = max(longest, (tr[2] as String).split(" ", false).size())
	var buf := PackedFloat32Array()
	buf.resize(int(longest * step * RATE) + 10)
	for tr in spec[1]:
		var wave: String = tr[0]
		var vol: float = tr[1]
		var toks: PackedStringArray = (tr[2] as String).split(" ", false)
		var i := 0
		while i < toks.size():
			var t := toks[i]
			if t == "." or t == "-":
				i += 1
				continue
			var holds := 1
			while i + holds < toks.size() and toks[i + holds] == "-":
				holds += 1
			var start := int(i * step * RATE)
			if wave == "noise":
				_tone(buf, start, step * 0.5, 0, 0, "noise", vol, 8.0)
			else:
				var f := freq(t)
				_tone(buf, start, step * holds * 0.95, f, f, wave, vol, 1.2 if wave == "tri" else 2.0)
			i += holds
	buf.resize(int(longest * step * RATE))
	return _wav(buf, true)


func play_music(name: String) -> void:
	if name == current_song:
		return
	current_song = name
	if name == "":
		music.stop()
		return
	if not songs.has(name):
		songs[name] = _render_song(name)
	music.stream = songs[name]
	if not muted:
		music.play()


func toggle_mute() -> void:
	muted = not muted
	if muted:
		music.stop()
	elif current_song != "":
		music.play()
