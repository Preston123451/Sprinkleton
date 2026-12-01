extends Node
## All pixel art is generated here at startup: bitmap font, sprites, tiles.

const GW := 5
const GH := 8
const ADV := 6

var font_tex: ImageTexture
var glyph_index := {}
var tex := {}          # sprite name -> ImageTexture
var tiles := {}        # tile id -> ImageTexture (or Array of frames)

# ------------------------------------------------------------------ FONT
const FONT := {
	" ": ".....|.....|.....|.....|.....|.....|.....|.....",
	"A": ".###.|#...#|#...#|#####|#...#|#...#|#...#|.....",
	"B": "####.|#...#|#...#|####.|#...#|#...#|####.|.....",
	"C": ".###.|#...#|#....|#....|#....|#...#|.###.|.....",
	"D": "####.|#...#|#...#|#...#|#...#|#...#|####.|.....",
	"E": "#####|#....|#....|####.|#....|#....|#####|.....",
	"F": "#####|#....|#....|####.|#....|#....|#....|.....",
	"G": ".###.|#...#|#....|#.###|#...#|#...#|.####|.....",
	"H": "#...#|#...#|#...#|#####|#...#|#...#|#...#|.....",
	"I": ".###.|..#..|..#..|..#..|..#..|..#..|.###.|.....",
	"J": "..###|...#.|...#.|...#.|...#.|#..#.|.##..|.....",
	"K": "#...#|#..#.|#.#..|##...|#.#..|#..#.|#...#|.....",
	"L": "#....|#....|#....|#....|#....|#....|#####|.....",
	"M": "#...#|##.##|#.#.#|#.#.#|#...#|#...#|#...#|.....",
	"N": "#...#|##..#|#.#.#|#..##|#...#|#...#|#...#|.....",
	"O": ".###.|#...#|#...#|#...#|#...#|#...#|.###.|.....",
	"P": "####.|#...#|#...#|####.|#....|#....|#....|.....",
	"Q": ".###.|#...#|#...#|#...#|#.#.#|#..#.|.##.#|.....",
	"R": "####.|#...#|#...#|####.|#.#..|#..#.|#...#|.....",
	"S": ".###.|#...#|#....|.###.|....#|#...#|.###.|.....",
	"T": "#####|..#..|..#..|..#..|..#..|..#..|..#..|.....",
	"U": "#...#|#...#|#...#|#...#|#...#|#...#|.###.|.....",
	"V": "#...#|#...#|#...#|#...#|#...#|.#.#.|..#..|.....",
	"W": "#...#|#...#|#...#|#.#.#|#.#.#|#.#.#|.#.#.|.....",
	"X": "#...#|#...#|.#.#.|..#..|.#.#.|#...#|#...#|.....",
	"Y": "#...#|#...#|.#.#.|..#..|..#..|..#..|..#..|.....",
	"Z": "#####|....#|...#.|..#..|.#...|#....|#####|.....",
	"a": ".....|.....|.###.|....#|.####|#...#|.####|.....",
	"b": "#....|#....|####.|#...#|#...#|#...#|####.|.....",
	"c": ".....|.....|.###.|#....|#....|#...#|.###.|.....",
	"d": "....#|....#|.####|#...#|#...#|#...#|.####|.....",
	"e": ".....|.....|.###.|#...#|#####|#....|.###.|.....",
	"f": "..##.|.#..#|.#...|###..|.#...|.#...|.#...|.....",
	"g": ".....|.....|.####|#...#|#...#|.####|....#|.###.",
	"h": "#....|#....|#.##.|##..#|#...#|#...#|#...#|.....",
	"i": "..#..|.....|.##..|..#..|..#..|..#..|.###.|.....",
	"j": "...#.|.....|..##.|...#.|...#.|...#.|#..#.|.##..",
	"k": "#....|#....|#..#.|#.#..|##...|#.#..|#..#.|.....",
	"l": ".##..|..#..|..#..|..#..|..#..|..#..|.###.|.....",
	"m": ".....|.....|##.#.|#.#.#|#.#.#|#.#.#|#.#.#|.....",
	"n": ".....|.....|#.##.|##..#|#...#|#...#|#...#|.....",
	"o": ".....|.....|.###.|#...#|#...#|#...#|.###.|.....",
	"p": ".....|.....|####.|#...#|#...#|####.|#....|#....",
	"q": ".....|.....|.####|#...#|#...#|.####|....#|....#",
	"r": ".....|.....|#.##.|##..#|#....|#....|#....|.....",
	"s": ".....|.....|.###.|#....|.###.|....#|####.|.....",
	"t": ".#...|.#...|###..|.#...|.#...|.#..#|..##.|.....",
	"u": ".....|.....|#...#|#...#|#...#|#..##|.##.#|.....",
	"v": ".....|.....|#...#|#...#|#...#|.#.#.|..#..|.....",
	"w": ".....|.....|#...#|#...#|#.#.#|#.#.#|.#.#.|.....",
	"x": ".....|.....|#...#|.#.#.|..#..|.#.#.|#...#|.....",
	"y": ".....|.....|#...#|#...#|#...#|.####|....#|.###.",
	"z": ".....|.....|#####|...#.|..#..|.#...|#####|.....",
	"0": ".###.|#...#|#..##|#.#.#|##..#|#...#|.###.|.....",
	"1": "..#..|.##..|..#..|..#..|..#..|..#..|.###.|.....",
	"2": ".###.|#...#|....#|...#.|..#..|.#...|#####|.....",
	"3": "#####|...#.|..#..|...#.|....#|#...#|.###.|.....",
	"4": "...#.|..##.|.#.#.|#..#.|#####|...#.|...#.|.....",
	"5": "#####|#....|####.|....#|....#|#...#|.###.|.....",
	"6": "..##.|.#...|#....|####.|#...#|#...#|.###.|.....",
	"7": "#####|....#|...#.|..#..|.#...|.#...|.#...|.....",
	"8": ".###.|#...#|#...#|.###.|#...#|#...#|.###.|.....",
	"9": ".###.|#...#|#...#|.####|....#|...#.|.##..|.....",
	"!": "..#..|..#..|..#..|..#..|..#..|.....|..#..|.....",
	"?": ".###.|#...#|....#|...#.|..#..|.....|..#..|.....",
	".": ".....|.....|.....|.....|.....|.....|..#..|.....",
	",": ".....|.....|.....|.....|.....|..#..|..#..|.#...",
	"'": "..#..|..#..|.#...|.....|.....|.....|.....|.....",
	"\"": ".#.#.|.#.#.|.....|.....|.....|.....|.....|.....",
	":": ".....|..#..|..#..|.....|..#..|..#..|.....|.....",
	";": ".....|..#..|..#..|.....|..#..|..#..|.#...|.....",
	"-": ".....|.....|.....|.###.|.....|.....|.....|.....",
	"+": ".....|..#..|..#..|#####|..#..|..#..|.....|.....",
	"=": ".....|.....|#####|.....|#####|.....|.....|.....",
	"(": "...#.|..#..|.#...|.#...|.#...|..#..|...#.|.....",
	")": ".#...|..#..|...#.|...#.|...#.|..#..|.#...|.....",
	"/": "....#|....#|...#.|..#..|.#...|#....|#....|.....",
	"*": ".....|..#..|#.#.#|.###.|#.#.#|..#..|.....|.....",
	"%": "##..#|##.#.|...#.|..#..|.#...|.#.##|#..##|.....",
	"&": ".##..|#..#.|#.#..|.#...|#.#.#|#..#.|.##.#|.....",
	"#": ".#.#.|.#.#.|#####|.#.#.|#####|.#.#.|.#.#.|.....",
	"$": "..#..|.####|#.#..|.###.|..#.#|####.|..#..|.....",
	"<": "...#.|..#..|.#...|#....|.#...|..#..|...#.|.....",
	">": ".#...|..#..|...#.|....#|...#.|..#..|.#...|.....",
	"[": ".###.|.#...|.#...|.#...|.#...|.#...|.###.|.....",
	"]": ".###.|...#.|...#.|...#.|...#.|...#.|.###.|.....",
	"_": ".....|.....|.....|.....|.....|.....|#####|.....",
	"~": ".....|.....|.#...|#.#.#|...#.|.....|.....|.....",
	"@": ".###.|#...#|#.###|#.#.#|#.###|#....|.###.|.....",
	"^": "..#..|.#.#.|#...#|.....|.....|.....|.....|.....",
	"♥": ".....|.#.#.|#####|#####|.###.|..#..|.....|.....",
	"★": "..#..|..#..|#####|.###.|.###.|.#.#.|.....|.....",
	"►": ".#...|.##..|.###.|.####|.###.|.##..|.#...|.....",
	"©": "..#..|.###.|#.#..|#.#..|#.#..|.###.|..#..|.....",
}

# ------------------------------------------------------------------ SPRITES
# Half sprites (8 wide) are mirrored to 16 wide.
const PERSON := [
	"........", "......kk", "....kkhh", "...khhhh", "...khhss", "...ksess", "...ksbss", "....kssm",
	"...kcccc", "..kccccc", "..kscccc", "...kcccc", "...kpppp", "...kpppk", "...kppk.", "...kkkk.",
]
const GUMMY := [
	"........", "..kk....", ".kggk...", ".kgggkkk", "..kggggg", ".kgwgggg", ".kggeggg", ".kgggggg",
	".kgbgggk", "..kggggg", "kggkgggg", "kggkgggg", ".kkggggg", "..kggggg", "..kgggk.", "..kkkkk.",
]
const SOUR := [
	"........", "....kkkk", "...kgygg", "..kgggyg", "..kgyggg", "..kggegg", "..kggggg", "..kggykk",
	"...kgggg", "..kkgygg", "..kggggg", ".kggkggg", ".kk.kggg", "....kggg", "....kgk.", "....kkk.",
]
const JELLY := [
	"........", "........", ".....kkk", "....kggg", "...kgwgg", "..kggggg", "..kkkkkk", "..kkwkkk",
	"..kggggg", "..kggggk", "..kggggg", "...kgggg", "...kgggg", "....kggg", "....kk..", "........",
]
const LICORICE := [
	"....kkkk", "...kgGgg", "...kggGg", "...kgGgg", "...kgegg", "...kggGg", "...kggkk", "...kGggg",
	".kgkgGgg", ".kgkggGg", "...kgGgg", "...kggGg", "...kgGgg", "...kggGg", "...kgk..", "...kkk..",
]
const MARSH := [
	"........", "..kkkkkk", ".kgggggg", "kggggggg", "kggggggg", "kgggeggg", "kggbgggg", "kggggggk",
	"kggggggg", "kggggggg", "kGgggggg", "kGGggggg", ".kGGGGGG", "..kkkkkk", "..kgk...", "..kkk...",
]
const DONUT := [
	"........", "........", "........", "....kkkk", "..kkgggg", ".kgyggcg", "kggggygg", "kgcggk..",
	"kggegk..", "kGgggk..", "kGGgggkk", ".kGGGGgg", "..kkGGGG", "....kkkk", "........", "........",
]
const GUMBALL := [
	"........", ".....kkk", "...kkggg", "..kgwggg", ".kgwgggg", ".kgggegg", ".kgggggg", ".kgbgggk",
	"..kggggg", "...kkggg", "....kkkk", "....kccc", "...ksccc", "....kccc", "....kpk.", "....kkk.",
]
const TAFFY := [
	"...kk...", "..kwwk..", "...kwkkk", "...kgggg", "..kggggg", "..kggegg", "..kbgggg", "..kggggk",
	"...kgggg", "kggkgggg", "kgk.kggg", "....kggg", "....kggg", "...kgggg", "...kgk..", "...kkk..",
]
const CHOCO := [
	"......kr", "......kr", "....kGGG", "...kGGGG", "...kGkkk", "...kGkwk", "...kGGGG", "....kkgg",
	"..kGGggg", "..kGgggg", ".kgkgggg", ".kGkgggg", "...kgggg", "...kgggk", "...kGGk.", "...kkkk.",
]
const FIZZ := [
	"......ky", ".......k", "....kkkk", "...kGGGG", "...kgggg", "...kgegg", "...kgggg", "...kwwww",
	"...kwwgw", "..kkgggg", "..k.kggg", "...kgggg", "...kGGGG", "....kkkk", "....kGk.", "....kkk.",
]
const MAYOR := [
	"....kkkk", "....kHHH", "....kHHH", "....kHHH", "..kkkrrr", "...kgggg", "..kggegg", "..kggggg",
	"..kgbggk", "..kggggg", ".kgggrgg", "kggkgggg", "kgk.kggg", "...kgggg", "...kggk.", "...kkkk.",
]
const KITTEN := [
	"........", "........", "........", "........", "........", "...k....", "..kgk...", "..kggkkk",
	"..kgeggg", "..kggggk", "...kgggg", "..kggggg", "..kggggg", "..kgkgkk", "..kk.kk.", "........",
]
const CLOUD := [
	"........", "........", ".....kkk", "...kkggg", "..kggggg", ".kgggggg", "kgggeggg", "kggggggg",
	"kgbggggk", ".kgggggg", "..kkgggg", "....kkkk", "........", "....kgk.", "....kkk.", "........",
]
const JOCK := [
	"........", ".....kkk", "...kkggg", "..kgGGGG", ".krrrrrr", ".kgGyyyy", "kgGyeyyy", "kgGyyyyy",
	"kgGyyyyk", ".kgGGGGG", "..kggggg", "...kkggg", "....kkkk", "....kgk.", "....kkk.", "........",
]
const COP_CAP := ["........", ".....kkk", "...kkHHH", "..kHHHyH", "..kkkkkk"]

const BOSS := [
	"....kkkkkkk.....",
	"...kHHHHHHHk....",
	"...kHHHyHHHk....",
	"..kkkkkkkkkkk...",
	"...kwwrrwwrrkk..",
	"..kwwrrwwrrwwrk.",
	"..krrwwrrwwrrwwk",
	"..kwwrrwwkkkkrrk",
	"..krrwwrrk..kwwk",
	"..kBBwwBBk..krrk",
	"..kwBwwBwk...kk.",
	"..kwewwewk......",
	"..kwwwwwwk......",
	"..kwkkkkwk......",
	"..kwwwwwwk......",
	"..kwwrrwwk......",
	".kkrrwwrrkk.....",
	"krkwwrrwwkrk....",
	"kk.krrwwrk.kk...",
	"...kwwrrwk......",
	"...krrwwrk......",
	"...kwwrrwk......",
	"...kkrrwkk......",
	"....kkkk........",
]

const CAR := [
	"................",
	"................",
	"................",
	"................",
	"......kkk.......",
	".....khhhk......",
	".....kssek......",
	"..kkkkkkkkkkk...",
	".kgggggggwwgk...",
	"kgggggggggggggk.",
	"kgGGgggggggGGgkk",
	"kgkkkgggggkkkggk",
	".kkdkkkkkkkdkkk.",
	"..kkk.....kkk...",
	"................",
	"................",
]

const CAR_JEEP := [
	"................",
	"................",
	"...kkkkkkkk.....",
	"...k......k.....",
	"...k.kkk..k.....",
	"...kkhhhk.k.....",
	"...kkssek.k.....",
	".kkkkkkkkkkkkk..",
	"kgggggggggggcgk.",
	"kgggggggggggggyk",
	"kGGGGgggggGGGGgk",
	"kkkkkkggggkkkkkk",
	".kdddkkkkkkdddk.",
	".kdkdk....kdkdk.",
	"..kkk......kkk..",
	"................",
]

const CAR_RACER := [
	"................",
	"................",
	"................",
	"................",
	"kk..............",
	"kgk.....kkk.....",
	"kgk....khhhk....",
	"kgkkkkkkssekkk..",
	"kggggggggggggwkk",
	"kgGgggggggggggyk",
	"kGGGGGGGGGGGGGGk",
	"kkdkkkkkkkkkdkkk",
	".kdddk....kdddk.",
	"..kkk......kkk..",
	"................",
	"................",
]

const CAR_TRUCK := [
	"................",
	"................",
	"..........kkkk..",
	"..........kcck..",
	"..........kcck..",
	"..........kkkkk.",
	"kkkkkkkkkkkgggk.",
	"kGGGGGGGGkggggk.",
	"kgggggggggggggyk",
	"kgggggggggggggyk",
	"kGGGGGGGGGGGGGGk",
	"kkkdddkkkkkdddkk",
	"..kdkdk...kdkdk.",
	"..kkkkk...kkkkk.",
	"................",
	"................",
]

const CAR_LIMO := [
	"........................",
	"........................",
	"........................",
	"........................",
	"......kkkkkkkkkkk.......",
	".....kcccckcccckck......",
	"....kccccckcccckcck.....",
	"kkkkkkkkkkkkkkkkkkkkkkk.",
	"kgggggggggggggggggggggyk",
	"kgwgggggggggggggggggwggk",
	"kGGGGGGGGGGGGGGGGGGGGGGk",
	"kkkdddkkkkkkkkkkkkdddkkk",
	"..kdkdk..........kdkdk..",
	"...kkk............kkk...",
	"........................",
	"........................",
]

const CAR_SAUCER := [
	"................",
	"................",
	"......kkkk......",
	".....kccwck.....",
	"....kcckhcck....",
	"....kccsseck....",
	"...kkkkkkkkkk...",
	".kkggggggggggkk.",
	"kgygggygggygggyk",
	"kGGGGGGGGGGGGGGk",
	".kkGGGGGGGGGGkk.",
	"...kkkkkkkkkk...",
	".....yy..yy.....",
	"....y......y....",
	"................",
	"................",
]

const BOAT_ROWBOAT := [
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"kk......................kk",
	"kgkkkkkkkkkkkkkkkkkkkkkkgk",
	"kgggGgggggGgggggGgggggGggk",
	".kgggggggggggggggggggggk..",
	"..kkkkkkkkkkkkkkkkkkkkk...",
]

const BOAT_CANOE := [
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"k........................k",
	"kgkkkkkkkkkkkkkkkkkkkkkkgk",
	".kggggGGGGGGGGGGGGGGggggk.",
	"..kkkkkkkkkkkkkkkkkkkkkk..",
]

const BOAT_SPEEDBOAT := [
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"............ccc...........",
	"...........cccck..........",
	"kkkkkkkkkkkkkkkkkkkkkkk...",
	"kwwwwwwwwwwwwwwwwwwwwwkk..",
	"kggggggggggggggggggggggkk.",
	".kGGGGGGGGGGGGGGGGGGGGGk..",
	"..kkkkkkkkkkkkkkkkkkkkk...",
]

const BOAT_PONTOON := [
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..........................",
	"..k.....k.....k.....k.....",
	"..kkkkkkkkkkkkkkkkkkkkk...",
	".kgggggggggggggggggggggk..",
	".kkkkkkkkkkkkkkkkkkkkkkk..",
	".kdddddddddddddddddddddk..",
	"..kkkkkkkkkkkkkkkkkkkkk...",
]

const BOAT_YACHT := [
	"..........................",
	"..........................",
	"..........................",
	"..........kkkkk...........",
	".........kccccck..........",
	"......kkkkkkkkkkkkk.......",
	"......kwcwcwcwcwcwk.......",
	"kkkkkkkkkkkkkkkkkkkkkkkkk.",
	"kgggggggggggggggggggggggk.",
	".kgyggggggggggggggggggyk..",
	"..kGGGGGGGGGGGGGGGGGGGk...",
	"...kkkkkkkkkkkkkkkkkkk....",
]

const BOAT_SUB := [
	"..........................",
	"..........................",
	"...........k..............",
	"...........kk.............",
	"...........k..............",
	"........kkkkkkk...........",
	"......kkgggggggkk.........",
	"...kkkgggcggcggcgggkk.....",
	"..kggggggggggggggggggk....",
	"..kgggggggggggggggggggkk..",
	"...kkgggggggggggggggkk.k..",
	".....kkkkkkkkkkkkkkk......",
]

const PET_HAMSTER := [
	"............",
	"............",
	"............",
	"............",
	"............",
	"...kk..kk...",
	"..kaakkaak..",
	".kaaaaaaaak.",
	".kaekaaekak.",
	".kaaabbaaak.",
	".kwwwwwwwwk.",
	"..kkkkkkkk..",
]

const PET_BUNNY := [
	"............",
	"............",
	"...kk..kk...",
	"...kbk.kbk..",
	"...kak.kak..",
	"..kaaakaaak.",
	".kaaaaaaaaak",
	".kaekaaaekak",
	".kaaaabaaaak",
	"..kaaaaaaak.",
	"..kakkkkkak.",
	"..kk.....kk.",
]

const PET_PUPPY := [
	"............",
	"............",
	"............",
	".kk......kk.",
	"kAAk....kAAk",
	"kAakkkkkkaAk",
	".kaaaaaaaak.",
	".kaekaaekak.",
	".kaaakkaaak.",
	"..kaaaaaak..",
	"..kakkkkak..",
	"..kk....kk..",
]

const PET_TURTLE := [
	"............",
	"............",
	"............",
	"............",
	"............",
	"............",
	"....kkkk....",
	"..kkAaAakk..",
	".kAaAaAaAak.",
	"kkaAaAaAaAkk",
	"kbkkkkkkkkbk",
	".kk......kk.",
]

const PET_PARROT := [
	"............",
	"....kkk.....",
	"...krrrk....",
	"..krwkrrk...",
	"..krrrrrkk..",
	"...kryrrrk..",
	"...kgggggk..",
	"..kgggggggk.",
	"..kbbbbbbk..",
	"...kbbbbk...",
	"....kyyk....",
	"....k..k....",
]

const PET_DRAGON := [
	"............",
	"..k......k..",
	".kAk....kAk.",
	".kAAkkkkAAk.",
	"..kaaaaaak..",
	".kaekaaekak.",
	".kaaaaaaaak.",
	"..kawwwwak..",
	"kkkaaaaaakkk",
	"kAAkaaaakAAk",
	".kk.kaak.kk.",
	"....kk.kk...",
]

const THIEF := [
	"................",
	"......kkkk......",
	".....kHHHHk.....",
	"....kHHHHHHk....",
	"....kHkkkkHk....",
	"....kkwkkwkk....",
	"....kHkkkkHk....",
	".....kHHHHk..kk.",
	"....kHHHHHHkkyyk",
	"...kHHHHHHHHkyyk",
	"...kHkHHHHkHkyyk",
	"....kHHHHHHk.kk.",
	"....kHHkkHHk....",
	"....kHk..kHk....",
	"....kkk..kkk....",
	"................",
]

const SOURKING := [
	"....y..y..y.....",
	"....yyyyyyy.....",
	"....yryyyry.....",
	"...kkkkkkkkk....",
	"..kgggggggggk...",
	".kgggwkggwkggk..",
	".kgggkkggkkggk..",
	".kggggggggggggk.",
	".kgggkkkkkgggk..",
	".kggggggggggggk.",
	".kgYggYggYggYgk.",
	"..kggggggggggk..",
	"..kgggk..kgggk..",
	"..kkkkk..kkkkk..",
	"................",
	"................",
]

const SCORCH := [
	"......y.........",
	".....yoy..y.....",
	"....yooy.yoy....",
	"...yoorroooy....",
	"..yoorrrroooy...",
	"..yorrwkrwkroy..",
	"..yorrkkrkkroy..",
	"..yorrrrrrrroy..",
	"..yoorrkkkrrooy.",
	"...yoorrrrrooy..",
	"...yooooooooy...",
	"....yoooooooy...",
	".....yyyyyyy....",
	"................",
	"................",
	"................",
]

const BASE_PAL := {
	"k": "1d1424", "w": "fffaf0", "e": "1d1424", "b": "ff8fb0", "m": "8a3048",
	"y": "ffe066", "c": "7fd8ff", "d": "6b6b7a", "B": "1d1424", "H": "3b2f6b", "r": "e8364f",
}

const PERSON_LOOKS := {
	"player": {"s": "ffd2a6", "h": "5a3420", "c": "ff7a59", "p": "3d5aa8"},
	"gus": {"s": "f5c08f", "h": "e8b04a", "c": "8fd16a", "p": "6b4a8a"},
	"grandma": {"s": "ffd9c0", "h": "e8e8f0", "c": "b36bc2", "p": "7a4a9a"},
	"finn": {"s": "e0a878", "h": "3a3a48", "c": "ffd34d", "p": "2f5c8a"},
	"jogger": {"s": "c88a5c", "h": "1d1424", "c": "4dd9c0", "p": "e85d75"},
	"bit": {"s": "ffd2a6", "h": "7a4ad9", "c": "3a3a48", "p": "2a2a38"},
	"pages": {"s": "e8b890", "h": "b0503a", "c": "4a7a5a", "p": "3a4a3a"},
	"betty": {"s": "f5c08f", "h": "ff5fa2", "c": "ffb0d0", "p": "8a3a6a"},
	"barry": {"s": "ffd2a6", "h": "7fd8ff", "c": "ffffff", "p": "2a2a48"},
	"nana": {"s": "ffd9c0", "h": "c0c0d0", "c": "e88a4a", "p": "8a5a3a"},
	"toffee": {"s": "e0a878", "h": "8a5a2a", "c": "c8954a", "p": "5a3a1a"},
	"gina": {"s": "b8805a", "h": "2a1a1a", "c": "5a7ab8", "p": "3a4a6a"},
	"chip": {"s": "ffd2a6", "h": "e8364f", "c": "66cc66", "p": "4a4a5a"},
	"mae": {"s": "f0c8a0", "h": "4dd9a0", "c": "ffffff", "p": "4dd9a0"},
	"kid1": {"s": "c88a5c", "h": "1d1424", "c": "ffd34d", "p": "3d5aa8"},
	"kid2": {"s": "ffd2a6", "h": "ff9a3a", "c": "b36bc2", "p": "2a2a48"},
	"lady": {"s": "e8b890", "h": "5a2a5a", "c": "4dd9c0", "p": "2a5a6a"},
	"player_teen": {"s": "ffd2a6", "h": "5a3420", "c": "4a8aff", "p": "2a2a48", "H": "ff5fa2"},
	"player_adult": {"s": "ffd2a6", "h": "5a3420", "c": "3a3a58", "p": "2a2a38"},
	"chef": {"s": "f0c8a0", "h": "ffffff", "c": "ffffff", "p": "3a3a48"},
	"post": {"s": "c88a5c", "h": "2a2a2a", "c": "3a5aa8", "p": "2a3a6a"},
	"foreman": {"s": "e0a878", "h": "ffd030", "c": "ff8f6a", "p": "3a4a6a"},
	"dispatch": {"s": "ffd2a6", "h": "e85d75", "c": "ffd030", "p": "2a2a38"},
	"principal": {"s": "e8b890", "h": "a0a0b0", "c": "6b4a8a", "p": "3a3a48"},
	"shopkeep": {"s": "c88a5c", "h": "4a2a1a", "c": "8ef04a", "p": "3a3a48"},
	"gus_teen": {"s": "f5c08f", "h": "e8b04a", "c": "4a8aff", "p": "ffd030", "H": "e8364f"},
	"kid3": {"s": "e0a878", "h": "1d1424", "c": "ff8f6a", "p": "4a4a5a"},
	"banker": {"s": "e8b890", "h": "2a1a1a", "c": "ffd030", "p": "3a3a48"},
	"broker": {"s": "c88a5c", "h": "c0c0d0", "c": "3a3a58", "p": "2a2a38"},
	"bookie": {"s": "ffd2a6", "h": "ff8f6a", "c": "e8364f", "p": "fffaf0"},
	"sailor2": {"s": "c88a5c", "h": "fffaf0", "c": "4aa8ff", "p": "fffaf0"},
	"pam": {"s": "f5c08f", "h": "ff8f6a", "c": "8ef04a", "p": "4a6a8a"},
	"mom": {"s": "ffd2a6", "h": "7a4a2a", "c": "ff9ad0", "p": "6a4a8a"},
	"dad": {"s": "f0b890", "h": "3a2a1a", "c": "4a8aff", "p": "3a3a48"},
	"sib": {"s": "ffd2a6", "h": "5a3420", "c": "ffd030", "p": "e8364f"},
	"iris": {"s": "ffd2a6", "h": "b36bc2", "c": "ff9ad0", "p": "fffaf0"},
	"marshal": {"s": "f5c08f", "h": "1d1424", "c": "fffaf0", "p": "1d1424"},
	"gardener": {"s": "e0a878", "h": "e8e8f0", "c": "8ef04a", "p": "7a5a3a"},
	"lifeguard": {"s": "c88a5c", "h": "ffd030", "c": "e8364f", "p": "e8364f"},
	"nova": {"s": "ffe0d0", "h": "e8ecff", "c": "ffd030", "p": "6a4ab8"},
	"astro": {"s": "f5c08f", "h": "3a3a48", "c": "f4f4ff", "p": "c8c8d8"},
	"butler": {"s": "f0c8a0", "h": "d8d8e0", "c": "1d1424", "p": "2a2a34"},
	"explorer": {"s": "e0a878", "h": "e8d8a0", "c": "c8b080", "p": "8a6a3a"},
	"surfer": {"s": "c88a5c", "h": "ffd030", "c": "4dd9c0", "p": "ff8f6a"},
	"mer": {"s": "ffd2c0", "h": "ff8fb0", "c": "4dd9c0", "p": "2aa89a"},
	"mer_queen": {"s": "ffd2c0", "h": "ffd030", "c": "b38aff", "p": "2aa89a"},
	"lulu": {"s": "d8c8ff", "h": "ff9ad0", "c": "7fd8ff", "p": "4a4a6a"},
	"freezy": {"s": "ffd2a6", "h": "fffaf0", "c": "7fd8ff", "p": "fffaf0"},
	"miner": {"s": "e0a878", "h": "ffd030", "c": "8a5a3a", "p": "4a4a5a"},
	"ranger": {"s": "c88a5c", "h": "7a4a2a", "c": "4a8a4a", "p": "8a6a3a"},
	"hiker": {"s": "f5c08f", "h": "c8954a", "c": "ff8f6a", "p": "4a6a8a"},
	"doc": {"s": "e0a878", "h": "e8e8f0", "c": "c8954a", "p": "5a3a1a"},
	"dude": {"s": "a8704a", "h": "2a2a2a", "c": "e85d75", "p": "3a3a48"},
}

const CREATURE_LOOKS := {
	"gummy": [GUMMY, {"g": "ff4f6d", "G": "b02a48"}],
	"gummy_green": [GUMMY, {"g": "6ee06e", "G": "2f9a4a"}],
	"officer": [GUMMY, {"g": "ffb030", "G": "c07010"}],
	"sour": [SOUR, {"g": "8ef04a", "y": "fffff0"}],
	"pete": [SOUR, {"g": "ffd84a", "y": "fffff0"}],
	"jelly": [JELLY, {"g": "a050e8"}],
	"licorice": [LICORICE, {"g": "d8283c", "G": "8a1020"}],
	"marsh": [MARSH, {"g": "fff4f8", "G": "f0c8d8"}],
	"donut": [DONUT, {"g": "ff8fc8", "G": "d8a060"}],
	"pip": [GUMBALL, {"g": "4aa8ff", "c": "ffe066", "p": "3a3a48", "s": "ffd2a6"}],
	"taffy": [TAFFY, {"g": "ff9ad0"}],
	"choco": [CHOCO, {"g": "8a5030", "G": "b8b8c8"}],
	"fizz": [FIZZ, {"g": "e8364f", "G": "c8c8d8"}],
	"mayor": [MAYOR, {"g": "fff4f8"}],
	"kitten": [KITTEN, {"g": "ffa040"}],
	"cop": [GUMMY, {"g": "4a8aff", "G": "2a5aa8"}],
	"cloud": [CLOUD, {"g": "ffc8ec"}],
	"jock": [JOCK, {"g": "4aa8ff", "G": "ff5fa2", "y": "ffe066"}],
}


func _ready() -> void:
	_build_font()
	_build_sprites()
	_build_tiles()
	_build_v12()


# ------------------------------------------------------------------ builders
func _build_font() -> void:
	var keys := FONT.keys()
	var img := Image.create_empty(keys.size() * GW, GH, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for i in keys.size():
		var ch: String = keys[i]
		glyph_index[ch] = i
		var rows: PackedStringArray = FONT[ch].split("|")
		for y in rows.size():
			var row: String = rows[y]
			for x in min(GW, row.length()):
				if row[x] == "#":
					img.set_pixel(i * GW + x, y, Color.WHITE)
	font_tex = ImageTexture.create_from_image(img)


func _hex(c: String) -> Color:
	return Color("#" + c)


func mirror(half: Array) -> Array:
	var out := []
	for r in half:
		out.append(r + (r as String).reverse())
	return out


func make_tex(rows: Array, pal: Dictionary) -> ImageTexture:
	var h := rows.size()
	var w := 0
	for r in rows:
		w = max(w, (r as String).length())
	var img := Image.create_empty(w, h, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in h:
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if ch == ".":
				continue
			var col = pal.get(ch, BASE_PAL.get(ch, null))
			if col == null:
				continue
			img.set_pixel(x, y, _hex(col) if col is String else col)
	return ImageTexture.create_from_image(img)


func _person_rows(dir: String, frame: int, look_mod: String = "") -> Array:
	var rows := mirror(PERSON)
	if dir == "up":
		rows[4] = "...khhhhhhhhk..."
		rows[5] = "...khhhhhhhhk..."
		rows[6] = "...khhhhhhhhk..."
		rows[7] = "....khhhhhhk...."
	elif dir == "side":
		rows[4] = "...khhhhhsssk..."
		rows[5] = "...khhsssssek..."
		rows[6] = "...khhssssbsk..."
		rows[7] = "....kssssssk...."
		rows[9] = "...kccccccck...."
		rows[10] = "...kccccscck...."
	if look_mod == "cap" and dir != "up":
		rows[1] = "....kkkkkkkk...."
		rows[2] = "...kHHHHHHHHk..."
		rows[3] = "..kkkkkkkkkkkk.." if dir == "down" else "...kkkkkkkkkkkkk"
	elif look_mod == "cap":
		rows[1] = "....kkkkkkkk...."
		rows[2] = "...kHHHHHHHHk..."
		rows[3] = "...kHHHHHHHHk..."
	if look_mod == "tie" and dir == "down":
		rows[8] = "...kccwwwwcck..."
		rows[9] = "..kccccrrcccck.."
		rows[10] = "..ksccrrrrccsk.."
		rows[11] = "...kccrrrrcck..."
	if frame == 1:
		rows[13] = "...kpppkkpppk..."
		rows[14] = "...kppk..kkkk..."
		rows[15] = "...kkkk........."
	elif frame == 2:
		rows[13] = "...kpppkkpppk..."
		rows[14] = "...kkkk..kppk..."
		rows[15] = ".........kkkk..."
	return rows


## v1.0 character creator: rebuild player / player_teen / player_adult (with an optional name prefix
## for other online players) from a look: gender, hairstyle, skin, hair, shirt, pants.
func build_player(cfg: Dictionary, prefix: String) -> void:
	var skin: String = Look.SKIN[clampi(int(cfg.get("skin", 0)), 0, Look.SKIN.size() - 1)]
	var hair: String = Look.HAIR_COL[clampi(int(cfg.get("hair", 0)), 0, Look.HAIR_COL.size() - 1)]
	var shirt: String = Look.CLOTH[clampi(int(cfg.get("shirt", 0)), 0, Look.CLOTH.size() - 1)]
	var pants: String = Look.CLOTH[clampi(int(cfg.get("pants", 1)), 0, Look.CLOTH.size() - 1)]
	var style := str(cfg.get("style", "short"))
	var girl: bool = str(cfg.get("gender", "boy")) == "girl"
	for look in ["player", "player_teen", "player_adult"]:
		var pal: Dictionary = (PERSON_LOOKS[look] as Dictionary).duplicate()
		pal["s"] = skin
		pal["h"] = hair
		if look == "player":
			pal["c"] = shirt
			pal["p"] = pants
		elif look == "player_teen":
			pal["c"] = shirt
			pal["p"] = pants
			pal["H"] = Look.CLOTH[(int(cfg.get("shirt", 0)) + 3) % Look.CLOTH.size()]
		else:
			pal["p"] = pants
		for dir in ["down", "up", "side"]:
			for f in 3:
				var mod := "cap" if look == "player_teen" else ("tie" if look == "player_adult" else "")
				var rows := _person_rows(dir, f, mod)
				_style_rows(rows, dir, style, girl, mod == "cap")
				tex["%s%s_%s_%d" % [prefix, look, dir, f]] = make_tex(rows, pal)
		tex[prefix + look] = tex["%s%s_down_0" % [prefix, look]]


func _style_rows(rows: Array, dir: String, style: String, girl: bool, capped: bool) -> void:
	if not capped:
		match style:
			"long":
				if dir == "down":
					rows[4] = "..khhhsssshhhk.."
					rows[5] = "..khsesssseshk.."
					rows[6] = "..khsbssssbshk.."
					rows[7] = "..khhkssmsskhhk."
					rows[8] = "..khkcccccccckh."
				elif dir == "side":
					rows[7] = "..khhkssssssk..."
					rows[8] = "..khhkccccccck.."
				else:
					rows[8] = "...khhhhhhhhk..."
					rows[9] = "...khhhhhhhhk..."
			"spiky":
				rows[0] = "...k.k.kk.k.k..."
				rows[1] = "...khkhkkhkhk..."
				rows[2] = "...khhhhhhhhk..."
			"curly":
				rows[1] = "....khkhhkhk...."
				rows[2] = "...khhhhhhhhk..."
				rows[3] = "..khhhhhhhhhhk.."
				if dir == "down":
					rows[4] = "..khhhsssshhhk.."
			"bun":
				rows[0] = "......kkkk......"
				rows[1] = ".....khhhhk....."
				rows[2] = "....kkhhhhkk...."
	if girl and dir != "up":
		rows[12] = "..kcccccccccck.." if dir == "down" else "..kccccccccck..."


func _build_sprites() -> void:
	for look in PERSON_LOOKS:
		var pal: Dictionary = PERSON_LOOKS[look]
		for dir in ["down", "up", "side"]:
			for f in 3:
				var mod := ""
				if look in ["player_teen", "gus_teen"]:
					mod = "cap"
				elif look in ["player_adult"]:
					mod = "tie"
				tex["%s_%s_%d" % [look, dir, f]] = make_tex(_person_rows(dir, f, mod), pal)
		tex[look] = tex["%s_down_0" % look]
	for look in CREATURE_LOOKS:
		var rows: Array = mirror(CREATURE_LOOKS[look][0])
		if look == "officer" or look == "cop":
			for i in COP_CAP.size():
				rows[i] = (COP_CAP[i] as String) + (COP_CAP[i] as String).reverse()
		tex[look] = make_tex(rows, CREATURE_LOOKS[look][1])
	tex["boss"] = make_tex(BOSS, {"H": "2f4a3a"})
	var car_cols := ["", "e8364f", "ff9a2a", "4a8aff", "ffd030"]
	for a in range(1, 5):
		tex["car_%d" % a] = make_tex(CAR, {"g": car_cols[a], "G": "5a2a3a", "s": "ffd2a6", "h": "5a3420"})
	tex["car_jeep"] = make_tex(CAR_JEEP, {"g": "ff9a2a", "G": "b8641a", "s": "ffd2a6", "h": "5a3420"})
	tex["car_racer"] = make_tex(CAR_RACER, {"g": "d8283c", "G": "8a1424", "s": "ffd2a6", "h": "5a3420"})
	tex["car_truck"] = make_tex(CAR_TRUCK, {"g": "ff9ad0", "G": "c86a9a", "s": "ffd2a6", "h": "5a3420"})
	tex["car_limo"] = make_tex(CAR_LIMO, {"g": "fff0fa", "G": "d8a8c8", "s": "ffd2a6", "h": "5a3420"})
	tex["car_saucer"] = make_tex(CAR_SAUCER, {"g": "a8b8c8", "G": "6a7a8a", "s": "ffd2a6", "h": "5a3420"})
	tex["boat_rowboat"] = make_tex(BOAT_ROWBOAT, {"g": "c8884a", "G": "8a5a2a"})
	tex["boat_canoe"] = make_tex(BOAT_CANOE, {"g": "d8283c", "G": "8a1424"})
	tex["boat_speedboat"] = make_tex(BOAT_SPEEDBOAT, {"g": "4aa8ff", "G": "2a5a9a"})
	tex["boat_pontoon"] = make_tex(BOAT_PONTOON, {"g": "8ef04a", "G": "4a8a2a"})
	tex["boat_yacht"] = make_tex(BOAT_YACHT, {"g": "fff0fa", "G": "d8a8c8"})
	tex["boat_sub"] = make_tex(BOAT_SUB, {"g": "ffd030", "G": "b8901a"})
	tex["pet_hamster"] = make_tex(PET_HAMSTER, {"a": "e8b070", "b": "ff8fb0"})
	tex["pet_bunny"] = make_tex(PET_BUNNY, {"a": "fff8f4", "b": "ffb0c8"})
	tex["pet_puppy"] = make_tex(PET_PUPPY, {"a": "d8a060", "A": "8a5a2a"})
	tex["pet_turtle"] = make_tex(PET_TURTLE, {"a": "5aa84a", "A": "2f6a2a", "b": "a8d878"})
	tex["pet_parrot"] = make_tex(PET_PARROT, {"r": "e8364f", "g": "5ac85a", "b": "4aa8ff", "y": "ffd030"})
	tex["pet_dragon"] = make_tex(PET_DRAGON, {"a": "ff8fc0", "A": "b36bc2"})
	tex["thief"] = make_tex(THIEF, {"H": "3a2a5a", "y": "ff5fa2"})
	tex["sourking"] = make_tex(SOURKING, {"g": "8ef04a", "Y": "e8ff4a", "y": "ffd030", "r": "e8364f"})
	tex["scorch"] = make_tex(SCORCH, {"y": "ffd030", "o": "ff8f30", "r": "e8364f"})
	# battle soul: a tiny gumdrop
	tex["soul"] = make_tex([
		"..kk..", ".kyyk.", "kywyyk", "kyyyyk", "kyyyyk", ".kkkk.",
	], {"y": "ff5fa2"})
	tex["soul_hurt"] = make_tex([
		"..kk..", ".kwwk.", "kwwwwk", "kwwwwk", "kwwwwk", ".kkkk.",
	], {})
	# misc small objects
	tex["wallet"] = make_tex(["........", "........", "..kkkk..", ".kyyyyk.", ".kycyyk.", ".kyyyyk.", "..kkkk..", "........"],
		{"y": "8a5a2a", "c": "ffe066"})
	tex["golden"] = make_tex(["........", "...y....", "..yyy.y.", ".y.y..yy", "..y.yy..", ".yy..y..", "...y.yyy", "........"], {"y": "ffd030"})
	var tcols := ["", "ffd030", "d8dce8", "d08a4a"]
	for tp in range(1, 4):
		tex["trophy_%d" % tp] = make_tex(["........", ".kyyyyk.", "kyywyyyk", ".kyyyyk.", "..kyyk..", "...kk...", "..kyyk..", ".kkkkkk."], {"y": tcols[tp]})
	tex["lunchbox"] = make_tex(["........", "...kk...", "..k..k..", ".kkkkkk.", ".krrrrk.", ".kryyrk.", ".krrrrk.", ".kkkkkk."], {"y": "ffe066"})
	tex["dig"] = make_tex(["........", "..w..w..", "...ww...", ".wwddww.", "..dddd..", ".dddddd.", "..d..d..", "........"], {"d": "8a5a2a"})
	tex["dino"] = make_tex([
		"................................",
		"...................kkkkkk.......",
		"..................kwwwwwwk......",
		".................kwwkwwwwwk.....",
		".................kwwwwwwwwk.....",
		"..................kwwkkwwk......",
		"..................kwk..kk.......",
		".................kwwk...........",
		"...............kkwwk............",
		"..kkk.........kwwwwk............",
		"..kwwk.......kwkwkwk............",
		"...kwwk.....kwwwwwwwk...........",
		"....kwwkkkkkwkwkwkwwk...........",
		".....kwwwwwwwwwwwwwk............",
		"......kwkwkwkwkwkwk.............",
		".......kwwwwwwwwwk..............",
		"........kwk...kwk...............",
		"........kwk...kwk...............",
		".......kwwk..kwwk...............",
		".......kkkk..kkkk...............",
	], {"w": "f4ecd8"})
	var fcols := ["ff5f7a", "ff9ad0", "4aa8ff", "d8283c", "ffe066", "f4ecd8"]
	for i in 6:
		tex["fossil_%d" % i] = make_tex(["........", "..kkkk..", ".kffffk.", "kffwffk.", "kfffffk.", ".kffffk.", "..kkkk..", "........"], {"f": fcols[i]})
	tex["hat_party"] = make_tex(["....y...", "...rrr..", "...ryr..", "..rrrrr.", "..ryrrr.", ".rrrryrr", "kkkkkkkk"], {"y": "ffe066", "r": "ff5fa2"})
	tex["hat_propeller"] = make_tex(["..yyyy..", "....k...", "...rrb..", "..rrrbb.", ".rrrrbbb", "kkkkkkkk"], {"y": "ffe066", "r": "e8364f", "b": "4aa8ff"})
	tex["hat_chef"] = make_tex([".wwwwww.", "wwwwwwww", "wwwwwwww", ".wwwwww.", ".wwwwww.", ".kkkkkk."], {})
	tex["hat_top"] = make_tex(["..kkkk..", "..kHHk..", "..kHHk..", "..krrk..", "kkkkkkkk"], {})
	tex["hat_crown"] = make_tex(["y..y..y.", "yy.yy.yy", "yyyyyyyy", "yryybyyy", "yyyyyyyy"], {"y": "ffd030", "b": "4aa8ff"})
	tex["gumball_machine"] = make_tex([
		"................", ".....kkkkkk.....", "....kwwwwwwk....", "...kwryybgrwk...", "...kwgbryybwk...", "...kwybgrryk....",
		"....kwwwwwwk....", ".....kkkkkk.....", "......krrk......", ".....krrrrk.....", ".....krkkrk.....", ".....krrrrk.....",
		".....krrrrk.....", "....kkkkkkkk....", "................", "................"], {"g": "8ef04a", "b": "4aa8ff"})
	tex["sparkle"] = make_tex([".....", "..w..", ".www.", "..w..", "....."], {})


# ------------------------------------------------------------------ TILES
var rng := RandomNumberGenerator.new()


func _img() -> Image:
	var img := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	return img


func _noise(img: Image, base: Color, var_cols: Array, chance: float) -> void:
	for y in 16:
		for x in 16:
			var c := base
			if rng.randf() < chance:
				c = var_cols[rng.randi() % var_cols.size()]
			img.set_pixel(x, y, c)


func _rect(img: Image, x: int, y: int, w: int, h: int, c: Color) -> void:
	for yy in range(y, y + h):
		for xx in range(x, x + w):
			if xx >= 0 and yy >= 0 and xx < img.get_width() and yy < img.get_height():
				img.set_pixel(xx, yy, c)


func _t(img: Image) -> ImageTexture:
	return ImageTexture.create_from_image(img)


func _build_tiles() -> void:
	rng.seed = 7
	var grass := Color("6cc26a")
	var grass_v := [Color("5eb35e"), Color("7ad07a"), Color("58a858")]
	# grass variants
	var gv := []
	for i in 3:
		var img := _img()
		_noise(img, grass, grass_v, 0.18)
		if i == 1:
			img.set_pixel(4, 5, Color("8fe08f")); img.set_pixel(4, 4, Color("8fe08f"))
			img.set_pixel(11, 10, Color("8fe08f")); img.set_pixel(11, 9, Color("8fe08f"))
		gv.append(_t(img))
	tiles["grass"] = gv
	# flowers
	var fl := _img()
	_noise(fl, grass, grass_v, 0.15)
	for p in [[3, 4, "ff6fa8"], [10, 3, "ffe066"], [6, 11, "8fd8ff"], [13, 12, "ff6fa8"]]:
		var c := Color("#" + p[2])
		fl.set_pixel(p[0], p[1], c); fl.set_pixel(p[0] + 1, p[1], c)
		fl.set_pixel(p[0], p[1] + 1, c); fl.set_pixel(p[0] + 1, p[1] + 1, Color("fff8a0"))
	tiles["flower"] = _t(fl)
	# road
	var road := _img()
	_noise(road, Color("4a4658"), [Color("444052"), Color("504c5e")], 0.25)
	tiles["road"] = _t(road)
	# highway (with dash)
	var hw := road.duplicate()
	_rect(hw, 2, 7, 6, 2, Color("ffd34d"))
	tiles["highway"] = _t(hw)
	# lot
	var lot := _img()
	_noise(lot, Color("6a6678"), [Color("625e70"), Color("727080")], 0.2)
	tiles["lot"] = _t(lot)
	# sidewalk
	var sw := _img()
	_noise(sw, Color("c8c0d0"), [Color("bcb4c4"), Color("d0c8d8")], 0.15)
	_rect(sw, 0, 15, 16, 1, Color("a8a0b4"))
	_rect(sw, 15, 0, 1, 16, Color("a8a0b4"))
	tiles["sidewalk"] = _t(sw)
	# park path
	var path := _img()
	_noise(path, Color("e8c890"), [Color("dcbc84"), Color("f0d4a0")], 0.2)
	tiles["path"] = _t(path)
	# sand
	var sand := _img()
	_noise(sand, Color("f0dca0"), [Color("e4cc8c"), Color("f8e8b8")], 0.2)
	tiles["sand"] = _t(sand)
	# outskirts dirt
	var dirt := _img()
	_noise(dirt, Color("c8a070"), [Color("b89060"), Color("d4ac7c")], 0.2)
	tiles["dirt"] = _t(dirt)
	# water (2 frames)
	var wf := []
	for f in 2:
		var w := _img()
		_noise(w, Color("4aa8e8"), [Color("44a0e0")], 0.2)
		for k in 3:
			var yy := 3 + k * 5
			var xx := (k * 6 + f * 3) % 12
			_rect(w, xx, yy, 4, 1, Color("a8e0ff"))
		wf.append(_t(w))
	tiles["water"] = wf
	# bridge
	var br := _img()
	_noise(br, Color("b07a4a"), [Color("a06e40")], 0.15)
	for y in [0, 5, 10, 15]:
		_rect(br, 0, y, 16, 1, Color("7a4a2a"))
	tiles["bridge"] = _t(br)
	# tree (on grass)
	var tr := _img()
	_noise(tr, grass, grass_v, 0.18)
	_rect(tr, 7, 11, 2, 4, Color("7a4a2a"))
	for y in range(1, 12):
		for x in range(1, 15):
			var d := Vector2(x - 7.5, y - 6.5).length()
			if d < 6.2:
				tr.set_pixel(x, y, Color("2f8a4a") if d > 4.8 else (Color("3fa85a") if rng.randf() < 0.8 else Color("5cc070")))
	tr.set_pixel(5, 4, Color("ff5f7a")); tr.set_pixel(10, 7, Color("ff5f7a")); tr.set_pixel(7, 9, Color("ffe066"))
	tiles["tree"] = _t(tr)
	# lollipop tree variant
	var lt := _img()
	_noise(lt, grass, grass_v, 0.18)
	_rect(lt, 7, 8, 2, 8, Color("fff4f0"))
	for y in range(1, 10):
		for x in range(3, 13):
			var d2 := Vector2(x - 7.5, y - 5).length()
			if d2 < 4.6:
				var ang := atan2(y - 5, x - 7.5) + d2 * 0.9
				lt.set_pixel(x, y, Color("ff5fa2") if sin(ang * 2.0) > 0 else Color("fff0f6"))
	tiles["lolli_tree"] = _t(lt)
	# bush
	var bu := _img()
	_noise(bu, grass, grass_v, 0.18)
	for y in range(4, 15):
		for x in range(1, 15):
			if Vector2((x - 7.5) * 0.8, y - 9.5).length() < 5.2:
				bu.set_pixel(x, y, Color("3a9a4f") if rng.randf() < 0.85 else Color("58b868"))
	tiles["bush"] = _t(bu)
	# fence
	var fe := _img()
	_noise(fe, grass, grass_v, 0.18)
	_rect(fe, 0, 6, 16, 2, Color("fff4f0"))
	_rect(fe, 0, 11, 16, 2, Color("fff4f0"))
	for x in [1, 7, 13]:
		_rect(fe, x, 3, 2, 12, Color("ffffff"))
		_rect(fe, x, 15, 2, 1, Color("c8c0d0"))
	tiles["fence"] = _t(fe)
	# mint fence (plant)
	var mf := _img()
	_noise(mf, Color("c8a070"), [Color("b89060")], 0.2)
	for x in [1, 7, 13]:
		for y in range(2, 16):
			mf.set_pixel(x, y, Color("e8364f") if (y / 2) % 2 == 0 else Color("ffffff"))
			mf.set_pixel(x + 1, y, Color("e8364f") if (y / 2) % 2 == 1 else Color("ffffff"))
	_rect(mf, 0, 6, 16, 1, Color("8a8a9a"))
	_rect(mf, 0, 11, 16, 1, Color("8a8a9a"))
	tiles["mint_fence"] = _t(mf)
	# gate
	var ga := _img()
	_noise(ga, Color("c8a070"), [Color("b89060")], 0.2)
	_rect(ga, 0, 2, 16, 14, Color("5a5a6a"))
	for x in range(1, 16, 3):
		_rect(ga, x, 3, 1, 12, Color("9a9aaa"))
	_rect(ga, 6, 7, 4, 3, Color("ffe066"))
	tiles["gate"] = _t(ga)
	# canyon
	var ca := _img()
	_noise(ca, Color("2a1a2a"), [Color("3a2438"), Color("1a101a")], 0.25)
	tiles["canyon"] = _t(ca)
	# ramp
	var ra := _img()
	_noise(ra, Color("4a4658"), [Color("444052")], 0.2)
	for i in 16:
		ra.set_pixel(i, 15 - i, Color("ffe066"))
		if i < 15:
			ra.set_pixel(i + 1, 15 - i, Color("ffe066"))
	for y in range(0, 16, 4):
		_rect(ra, 0, y, 16, 1, Color("e8364f"))
	tiles["ramp"] = _t(ra)
	# rock
	var ro := _img()
	_noise(ro, Color("c8a070"), [Color("b89060")], 0.2)
	for y in range(3, 15):
		for x in range(2, 14):
			if Vector2(x - 8, (y - 9) * 1.2).length() < 6:
				ro.set_pixel(x, y, Color("8a7a8a") if rng.randf() < 0.8 else Color("a89aa8"))
	tiles["rock"] = _t(ro)
	# cactus-candy (rock candy crystal) for outskirts
	var cr := _img()
	_noise(cr, Color("c8a070"), [Color("b89060")], 0.2)
	_rect(cr, 7, 8, 2, 7, Color("fff4f0"))
	for y in range(1, 9):
		for x in range(4, 12):
			if abs(x - 7.5) + abs(y - 5) < 4.2:
				cr.set_pixel(x, y, Color("8fd8ff") if (x + y) % 3 else Color("e0f6ff"))
	tiles["crystal"] = _t(cr)
	# interior floor
	var fw := _img()
	_noise(fw, Color("d8a878"), [Color("cc9c6c"), Color("e0b484")], 0.15)
	for y in [3, 7, 11, 15]:
		_rect(fw, 0, y, 16, 1, Color("b8845a"))
	tiles["floor"] = _t(fw)
	var ft := _img()
	for y in 16:
		for x in 16:
			ft.set_pixel(x, y, Color("f0e8f8") if ((x / 8) + (y / 8)) % 2 == 0 else Color("ff9ac8"))
	tiles["floor_tile"] = _t(ft)
	var fm := _img()
	_noise(fm, Color("8a8a9a"), [Color("80808f"), Color("9494a4")], 0.2)
	tiles["floor_metal"] = _t(fm)
	# rug
	var rg := _img()
	_rect(rg, 0, 0, 16, 16, Color("c84a6a"))
	_rect(rg, 1, 1, 14, 14, Color("e86a8a"))
	_rect(rg, 3, 3, 10, 10, Color("ffd34d"))
	_rect(rg, 5, 5, 6, 6, Color("e86a8a"))
	tiles["rug"] = _t(rg)
	# interior wall
	var iw := _img()
	_rect(iw, 0, 0, 16, 16, Color("ffd0e0"))
	for x in range(0, 16, 4):
		_rect(iw, x, 0, 2, 12, Color("ffc0d4"))
	_rect(iw, 0, 12, 16, 4, Color("b86a8a"))
	_rect(iw, 0, 12, 16, 1, Color("8a4a6a"))
	tiles["wall"] = _t(iw)
	var iw2 := _img()
	_rect(iw2, 0, 0, 16, 16, Color("6a7a9a"))
	_rect(iw2, 0, 12, 16, 4, Color("3a4a6a"))
	for x in range(0, 16, 8):
		_rect(iw2, x, 0, 1, 12, Color("5a6a8a"))
	tiles["wall_dark"] = _t(iw2)
	# counter
	var co := _img()
	_rect(co, 0, 2, 16, 14, Color("8a5a3a"))
	_rect(co, 0, 2, 16, 4, Color("c8956a"))
	_rect(co, 0, 6, 16, 1, Color("5a3a2a"))
	tiles["counter"] = _t(co)
	# shelf
	var sh := _img()
	_rect(sh, 0, 0, 16, 16, Color("7a4a2a"))
	for y in [1, 6, 11]:
		_rect(sh, 1, y, 14, 4, Color("4a2a1a"))
		for x in range(1, 15, 3):
			var bc: Color = [Color("e8364f"), Color("4aa8ff"), Color("8ef04a"), Color("ffe066"), Color("b36bc2")][rng.randi() % 5]
			_rect(sh, x, y, 2, 4, bc)
	tiles["shelf"] = _t(sh)
	# candy shelf
	var cs := _img()
	_rect(cs, 0, 0, 16, 16, Color("ffb0d0"))
	for y in [1, 6, 11]:
		_rect(cs, 1, y + 3, 14, 1, Color("c86a9a"))
		for x in range(2, 14, 4):
			var cc: Color = [Color("ff4f6d"), Color("4aa8ff"), Color("8ef04a"), Color("ffe066")][rng.randi() % 4]
			_rect(cs, x, y, 3, 3, cc)
	tiles["candy_shelf"] = _t(cs)
	# table
	var tb := _img()
	_rect(tb, 2, 3, 12, 8, Color("c8956a"))
	_rect(tb, 2, 3, 12, 2, Color("e0b484"))
	_rect(tb, 3, 11, 2, 4, Color("7a4a2a"))
	_rect(tb, 11, 11, 2, 4, Color("7a4a2a"))
	tiles["table"] = _t(tb)
	# soda table (bar) with cups
	var st := tb.duplicate()
	_rect(st, 4, 1, 2, 3, Color("e8364f")); _rect(st, 9, 1, 2, 3, Color("8ef04a"))
	tiles["soda_table"] = _t(st)
	# bed
	var bd := _img()
	_rect(bd, 1, 1, 14, 15, Color("7a4a2a"))
	_rect(bd, 2, 2, 12, 13, Color("ff9ac8"))
	_rect(bd, 3, 2, 10, 4, Color("ffffff"))
	_rect(bd, 2, 8, 12, 1, Color("e06aa0"))
	tiles["bed"] = _t(bd)
	# tv
	var tv := _img()
	_rect(tv, 1, 3, 14, 10, Color("2a2a38"))
	_rect(tv, 2, 4, 12, 8, Color("4dd9c0"))
	_rect(tv, 4, 13, 8, 2, Color("5a5a6a"))
	tiles["tv"] = _t(tv)
	# plant pot
	var pp := _img()
	_rect(pp, 5, 10, 6, 5, Color("c86a3a"))
	for y in range(2, 11):
		for x in range(3, 13):
			if Vector2(x - 7.5, y - 6).length() < 4.4:
				pp.set_pixel(x, y, Color("3fa85a"))
	tiles["pot"] = _t(pp)
	# soda machine / fridge
	var fr := _img()
	_rect(fr, 1, 0, 14, 16, Color("e8364f"))
	_rect(fr, 3, 2, 10, 8, Color("a8e0ff"))
	for x in [4, 7, 10]:
		_rect(fr, x, 4, 2, 4, [Color("8a5030"), Color("8ef04a"), Color("ffe066")][x % 3])
	_rect(fr, 3, 12, 10, 2, Color("2a2a38"))
	tiles["fridge"] = _t(fr)
	# arcade cabinet
	var ac := _img()
	_rect(ac, 2, 0, 12, 16, Color("3a2a6a"))
	_rect(ac, 4, 2, 8, 6, Color("8ef04a"))
	_rect(ac, 4, 10, 2, 2, Color("e8364f")); _rect(ac, 9, 10, 3, 2, Color("ffe066"))
	tiles["arcade"] = _t(ac)
	# tools / lift (garage)
	var tl := _img()
	_rect(tl, 0, 0, 16, 16, Color("5a5a6a"))
	_rect(tl, 2, 2, 12, 3, Color("ffe066"))
	_rect(tl, 3, 7, 1, 7, Color("c8c8d8")); _rect(tl, 6, 7, 2, 6, Color("e8364f")); _rect(tl, 10, 7, 3, 3, Color("c8c8d8"))
	tiles["tools"] = _t(tl)
	# exit mat
	var ex := _img()
	_rect(ex, 0, 0, 16, 16, Color("d8a878"))
	_rect(ex, 2, 4, 12, 10, Color("8a3a5a"))
	_rect(ex, 4, 6, 8, 6, Color("b85a7a"))
	tiles["exit"] = _t(ex)
	# gas pump
	var gp := _img()
	_rect(gp, 0, 0, 16, 16, Color("6a6678"))
	_rect(gp, 3, 1, 10, 14, Color("e8364f"))
	_rect(gp, 5, 3, 6, 4, Color("fffaf0"))
	_rect(gp, 13, 6, 2, 6, Color("2a2a38"))
	tiles["pump"] = _t(gp)
	# bench
	var be := _img()
	_rect(be, 1, 5, 14, 3, Color("b07a4a"))
	_rect(be, 1, 9, 14, 2, Color("b07a4a"))
	_rect(be, 2, 11, 2, 4, Color("5a5a6a")); _rect(be, 12, 11, 2, 4, Color("5a5a6a"))
	tiles["bench"] = _t(be)
	# bus stop sign
	var bs := _img()
	_rect(bs, 7, 6, 2, 10, Color("5a5a6a"))
	_rect(bs, 3, 0, 10, 7, Color("4aa8ff"))
	_rect(bs, 5, 2, 6, 3, Color("ffffff"))
	tiles["bus_sign"] = _t(bs)
	# lamp post
	var lp := _img()
	_rect(lp, 7, 3, 2, 13, Color("3a3a48"))
	_rect(lp, 5, 0, 6, 4, Color("ffe066"))
	tiles["lamp"] = _t(lp)
	# turret (peppermint cannon)
	var tu := _img()
	_noise(tu, Color("c8a070"), [Color("b89060")], 0.2)
	for y in range(2, 15):
		for x in range(1, 15):
			var d3 := Vector2(x - 7.5, y - 8.5).length()
			if d3 < 6:
				var ang2 := atan2(y - 8.5, x - 7.5)
				tu.set_pixel(x, y, Color("e8364f") if int(floor((ang2 + PI) / (PI / 4))) % 2 == 0 else Color("ffffff"))
	_rect(tu, 6, 7, 4, 3, Color("2a2a38"))
	tiles["turret"] = _t(tu)
	# bell (Peppermint Plant)
	var bl := _img()
	_noise(bl, Color("8a8a9a"), [Color("80808f")], 0.2)
	_rect(bl, 7, 0, 2, 3, Color("5a3a2a"))
	for y in range(3, 14):
		var bw := 2 + int((y - 3) * 0.55)
		_rect(bl, 8 - bw, y, bw * 2, 1, Color("ffd030") if y < 12 else Color("c89a20"))
	_rect(bl, 6, 2, 4, 2, Color("ffd030"))
	_rect(bl, 7, 13, 2, 2, Color("8a5a1a"))
	bl.set_pixel(6, 6, Color("fff4b0")); bl.set_pixel(6, 7, Color("fff4b0"))
	tiles["bell"] = _t(bl)
	# chalkboard / desk for school
	var cb := _img()
	_rect(cb, 0, 1, 16, 12, Color("7a4a2a"))
	_rect(cb, 1, 2, 14, 10, Color("2f5a3a"))
	_rect(cb, 3, 4, 5, 1, Color("ffffff")); _rect(cb, 3, 7, 8, 1, Color("ffffff")); _rect(cb, 9, 4, 3, 1, Color("ffffff"))
	tiles["board"] = _t(cb)
	var dk := _img()
	_rect(dk, 2, 5, 12, 6, Color("c8956a"))
	_rect(dk, 2, 5, 12, 2, Color("e0b484"))
	_rect(dk, 3, 11, 2, 4, Color("7a4a2a")); _rect(dk, 11, 11, 2, 4, Color("7a4a2a"))
	_rect(dk, 5, 3, 4, 2, Color("ffffff"))
	tiles["desk"] = _t(dk)
	# conveyor (factory)
	var cv := _img()
	_rect(cv, 0, 3, 16, 10, Color("3a3a48"))
	for x in range(0, 16, 4):
		_rect(cv, x, 4, 2, 8, Color("5a5a6a"))
	_rect(cv, 3, 5, 3, 3, Color("ff5fa2")); _rect(cv, 10, 7, 3, 3, Color("8ef04a"))
	tiles["conveyor"] = _t(cv)
	# stove (grill)
	var sv := _img()
	_rect(sv, 1, 1, 14, 14, Color("c8c8d8"))
	_rect(sv, 3, 3, 4, 4, Color("2a2a38")); _rect(sv, 9, 3, 4, 4, Color("2a2a38"))
	_rect(sv, 4, 4, 2, 2, Color("ff6a3a")); _rect(sv, 10, 4, 2, 2, Color("ff6a3a"))
	_rect(sv, 2, 9, 12, 5, Color("8a8a9a"))
	tiles["stove"] = _t(sv)
	# mailbox (post office)
	var mb := _img()
	_rect(mb, 3, 2, 10, 9, Color("3a5aa8"))
	_rect(mb, 4, 4, 8, 2, Color("1d1424"))
	_rect(mb, 7, 11, 2, 5, Color("5a5a6a"))
	tiles["mailbox"] = _t(mb)
	# museum pieces
	var pd := _img()
	_rect(pd, 1, 6, 14, 10, Color("c8c0d0"))
	_rect(pd, 1, 6, 14, 2, Color("e8e0f0"))
	_rect(pd, 3, 9, 10, 1, Color("a8a0b4"))
	tiles["pedestal"] = _t(pd)
	var pq := _img()
	_rect(pq, 2, 3, 12, 9, Color("8a5a1a"))
	_rect(pq, 3, 4, 10, 7, Color("ffd030"))
	for yy in [5, 7, 9]:
		_rect(pq, 4, yy, 8, 1, Color("8a5a1a"))
	tiles["plaque"] = _t(pq)
	var cs2 := _img()
	_rect(cs2, 1, 8, 14, 8, Color("7a4a2a"))
	_rect(cs2, 2, 1, 12, 8, Color(0.75, 0.9, 1.0, 0.55))
	_rect(cs2, 2, 1, 12, 1, Color("ffffff"))
	_rect(cs2, 3, 2, 2, 5, Color(1, 1, 1, 0.5))
	tiles["case"] = _t(cs2)
	var aq := _img()
	_rect(aq, 0, 0, 16, 16, Color("2a2a38"))
	_rect(aq, 1, 1, 14, 12, Color("4aa8e8"))
	_rect(aq, 1, 11, 14, 2, Color("f0dca0"))
	_rect(aq, 3, 7, 1, 4, Color("3fa85a")); _rect(aq, 12, 6, 1, 5, Color("3fa85a"))
	tiles["aquarium"] = _t(aq)
	var pf := _img()
	_rect(pf, 0, 0, 16, 16, Color("ffd0e0"))
	for x in range(0, 16, 4):
		_rect(pf, x, 0, 2, 12, Color("ffc0d4"))
	_rect(pf, 0, 12, 16, 4, Color("b86a8a"))
	tiles["painting"] = _t(pf)
	for i in 8:
		tex["painting_%d" % i] = _make_painting(i)
	# mailbox/sign generic
	var sg := _img()
	_noise(sg, grass, grass_v, 0.18)
	_rect(sg, 7, 8, 2, 8, Color("7a4a2a"))
	_rect(sg, 1, 1, 14, 8, Color("fffaf0"))
	_rect(sg, 1, 1, 14, 1, Color("c8956a")); _rect(sg, 1, 8, 14, 1, Color("c8956a"))
	tiles["sign"] = _t(sg)
	_build_nature_tiles(grass, grass_v)
	var cool := Image.create_empty(16, 16, false, Image.FORMAT_RGBA8)
	_rect(cool, 2, 5, 12, 10, Color("1d1424"))
	_rect(cool, 3, 6, 10, 8, Color("4aa8ff"))
	_rect(cool, 3, 6, 10, 2, Color("fffaf0"))
	_rect(cool, 6, 9, 4, 2, Color("8fd8ff"))
	tiles["cooler"] = _t(cool)
	_build_region_tiles()
	tiles["furni"] = _t(Image.create_empty(16, 16, false, Image.FORMAT_RGBA8))   # floor shows through; the decoration is drawn as a sprite


func _build_region_tiles() -> void:
	var snow := _img()
	_noise(snow, Color("f4f8ff"), [Color("e8f0fa"), Color("ffffff"), Color("dfe8f4")], 0.2)
	tiles["snow"] = _t(snow)
	var ice := _img()
	_noise(ice, Color("bfe8ff"), [Color("cff0ff"), Color("a8dcf8")], 0.15)
	for i in 3:
		_rect(ice, 2 + i * 5, 3 + i * 4, 5, 1, Color(1, 1, 1, 0.9))
	tiles["ice"] = _t(ice)
	var dune := _img()
	_noise(dune, Color("9a6a3a"), [Color("8a5a2a"), Color("a87848"), Color("b08050")], 0.25)
	_rect(dune, 1, 11, 6, 1, Color("7a4a22"))
	_rect(dune, 9, 5, 5, 1, Color("7a4a22"))
	tiles["dune"] = _t(dune)
	var crop := _img()
	_noise(crop, Color("8a5a3a"), [Color("7a4a2a")], 0.2)
	for x in [2, 7, 12]:
		_rect(crop, x, 6, 2, 8, Color("4a8a2a"))
		_rect(crop, x - 1, 3, 4, 4, Color("ffd030") if x != 7 else Color("ff8f6a"))
		crop.set_pixel(x, 3, Color("fffaf0"))
	tiles["crop"] = _t(crop)
	var cac := _img()
	_noise(cac, Color("9a6a3a"), [Color("8a5a2a"), Color("a87848")], 0.25)
	_rect(cac, 6, 2, 4, 13, Color("1d1424"))
	_rect(cac, 2, 5, 3, 6, Color("1d1424"))
	_rect(cac, 11, 4, 3, 5, Color("1d1424"))
	_rect(cac, 2, 9, 5, 2, Color("1d1424"))
	_rect(cac, 9, 7, 4, 2, Color("1d1424"))
	for y in range(3, 14, 3):
		cac.set_pixel(7, y, Color("d8283c"))
	tiles["cactus"] = _t(cac)
	var ct := _img()
	_noise(ct, Color("f4f8ff"), [Color("e8f0fa"), Color("ffffff")], 0.2)
	for i in 6:
		_rect(ct, 7, 4 + i * 2, 3, 2, Color("e8364f") if i % 2 == 0 else Color("fffaf0"))
	for i in 4:
		_rect(ct, 4 + i * 2, 1, 2, 2, Color("e8364f") if i % 2 == 0 else Color("fffaf0"))
	_rect(ct, 4, 3, 2, 3, Color("e8364f"))
	_rect(ct, 6, 15, 5, 1, Color(0, 0, 0, 0.2))
	tiles["cane_tree"] = _t(ct)
	var sr := _img()
	_noise(sr, Color("f4f8ff"), [Color("e8f0fa"), Color("ffffff")], 0.2)
	for y in range(3, 15):
		for x in range(1, 15):
			var dd := Vector2((x - 7.5) / 6.5, (y - 9.0) / 5.8).length()
			if dd < 1.0:
				sr.set_pixel(x, y, Color("8a90a8") if dd > 0.75 else (Color("a8b0c4") if rng.randf() < 0.7 else Color("9aa2b8")))
	for x in range(4, 12):
		if Vector2((x - 7.5) / 6.5, (4 - 9.0) / 5.8).length() < 1.0:
			sr.set_pixel(x, 4, Color("ffffff"))
			sr.set_pixel(x, 5, Color("f4f8ff"))
	tiles["snowrock"] = _t(sr)
	# decorations
	tex["fountain"] = make_tex(["................", "......kkkk......", ".....kccwck.....", "......kcck......", ".......kk.......",
		"..kkkkkkkkkkkk..", ".kccccwccccccck.", "kcccwcccccwccccc", "kkkkkkkkkkkkkkkk", ".kmmmmmmmmmmmmk.", ".kmmmmmmmmmmmmk.",
		"..kkkkkkkkkkkk..", "................", "................", "................", "................"], {"c": "7fd8ff", "m": "ff9ad0"})
	tex["mirror"] = make_tex(["....kkkkkkkk....", "...kyyyyyyyyk...", "...kyccccccyk...", "...kycwcccccyk..", "...kyccwccccyk..",
		"...kycccccccyk..", "...kycccccccyk..", "...kycccccccyk..", "...kycccccccyk..", "...kyyyyyyyyyk..", ".....kkyykk.....",
		"......kyyk......", "......kyyk......", "....kkkkkkkk....", "................", "................"], {"c": "bfe8ff", "y": "ffd030"})


func _build_nature_tiles(grass: Color, grass_v: Array) -> void:
	# forest trail
	var tr := _img()
	_noise(tr, Color("c89a62"), [Color("b88a54"), Color("d4a870"), Color("a87a48")], 0.3)
	for i in 4:
		tr.set_pixel(rng.randi() % 16, rng.randi() % 16, Color("8a6a40"))
	tiles["trail"] = _t(tr)
	# gumdrop mushroom
	var mu := _img()
	_noise(mu, grass, grass_v, 0.18)
	_rect(mu, 6, 8, 4, 6, Color("fff0e0"))
	for y in range(2, 9):
		for x in range(2, 14):
			if Vector2(x - 7.5, (y - 8) * 1.4).length() < 6.0:
				mu.set_pixel(x, y, Color("e8364f"))
	for p in [[5, 5], [9, 4], [11, 7], [4, 7]]:
		_rect(mu, p[0], p[1], 2, 1, Color("fffaf0"))
	tiles["mushroom"] = _t(mu)
	# log
	var lg := _img()
	_noise(lg, grass, grass_v, 0.18)
	_rect(lg, 1, 7, 14, 6, Color("8a5a3a"))
	_rect(lg, 1, 7, 14, 1, Color("a87048"))
	_rect(lg, 1, 12, 14, 1, Color("6a4020"))
	_rect(lg, 13, 7, 2, 6, Color("e0b080"))
	_rect(lg, 13, 9, 1, 2, Color("a87048"))
	tiles["log"] = _t(lg)
	# stump
	var st := _img()
	_noise(st, grass, grass_v, 0.18)
	_rect(st, 4, 6, 8, 8, Color("8a5a3a"))
	_rect(st, 4, 5, 8, 3, Color("e0b080"))
	_rect(st, 6, 6, 4, 1, Color("a87048"))
	tiles["stump"] = _t(st)
	# campfire (flames drawn live by J)
	var cf := _img()
	_noise(cf, grass, grass_v, 0.18)
	for p in [[3, 12], [6, 13], [9, 13], [12, 12], [4, 10], [11, 10]]:
		_rect(cf, p[0], p[1], 2, 2, Color("8a8090"))
	_rect(cf, 4, 11, 8, 2, Color("6a4020"))
	_rect(cf, 6, 10, 4, 1, Color("ff8f30"))
	tiles["campfire"] = _t(cf)
	# berry bush
	var be := _img()
	_noise(be, grass, grass_v, 0.18)
	for y in range(3, 15):
		for x in range(1, 15):
			if Vector2(x - 7.5, y - 9).length() < 6.4:
				be.set_pixel(x, y, Color("2f8a4a") if rng.randf() < 0.6 else Color("3fa85a"))
	for p in [[4, 7], [9, 6], [11, 10], [6, 11], [8, 9], [3, 11]]:
		_rect(be, p[0], p[1], 2, 2, Color("8a3ad8"))
		be.set_pixel(p[0], p[1], Color("c890ff"))
	tiles["berry"] = _t(be)
	# trail passport stamp post
	var sp := _img()
	_noise(sp, grass, grass_v, 0.18)
	_rect(sp, 7, 6, 2, 10, Color("7a4a2a"))
	_rect(sp, 3, 1, 10, 7, Color("4a8a4a"))
	_rect(sp, 4, 2, 8, 5, Color("ffe066"))
	_rect(sp, 6, 3, 4, 3, Color("e8364f"))
	tiles["stamp"] = _t(sp)
	# telescope
	var te := _img()
	_noise(te, grass, grass_v, 0.18)
	_rect(te, 7, 8, 2, 7, Color("3a3a48"))
	_rect(te, 4, 14, 8, 1, Color("3a3a48"))
	_rect(te, 3, 4, 10, 4, Color("c8954a"))
	_rect(te, 11, 3, 3, 6, Color("ffd030"))
	_rect(te, 2, 5, 1, 2, Color("8fd8ff"))
	tiles["telescope"] = _t(te)
	# waterfall (2 frames)
	var ff := []
	for f in 2:
		var fw := _img()
		_noise(fw, Color("8fd8ff"), [Color("a8e4ff"), Color("c8f0ff")], 0.3)
		for x in range(0, 16, 3):
			_rect(fw, x, (f * 5 + x * 3) % 16, 1, 6, Color("ffffff"))
		ff.append(_t(fw))
	tiles["falls"] = ff


# ------------------------------------------------------------------ text drawing
func draw_text(ci: CanvasItem, pos: Vector2, text: String, col: Color = Color.WHITE, scale: int = 2, shadow: bool = false) -> void:
	if Touch.active:
		text = Touch.keys(text)   # "press Z" -> "tap A" on phones
	var x := pos.x
	var y := pos.y
	for i in text.length():
		var ch := text[i]
		if ch == "\n":
			x = pos.x
			y += (GH + 2) * scale
			continue
		var idx = glyph_index.get(ch, glyph_index.get(ch.to_upper(), glyph_index["?"]))
		var src := Rect2(idx * GW, 0, GW, GH)
		var dst := Rect2(round(x), round(y), GW * scale, GH * scale)
		if shadow:
			ci.draw_texture_rect_region(font_tex, Rect2(dst.position + Vector2(scale, scale), dst.size), src, Color(0, 0, 0, col.a * 0.6))
		ci.draw_texture_rect_region(font_tex, dst, src, col)
		x += ADV * scale


func text_width(text: String, scale: int = 2) -> int:
	if Touch.active:
		text = Touch.keys(text)
	return text.length() * ADV * scale - scale


func draw_text_centered(ci: CanvasItem, cx: float, y: float, text: String, col: Color = Color.WHITE, scale: int = 2, shadow: bool = false) -> void:
	draw_text(ci, Vector2(cx - text_width(text, scale) / 2.0, y), text, col, scale, shadow)


func wrap(text: String, max_chars: int) -> PackedStringArray:
	var out := PackedStringArray()
	for para in text.split("\n"):
		var line := ""
		for word in para.split(" "):
			if line == "":
				line = word
			elif line.length() + 1 + word.length() <= max_chars:
				line += " " + word
			else:
				out.append(line)
				line = word
		out.append(line)
	return out


func tile_tex(name: String, anim_t: float = 0.0, variant: int = 0) -> Texture2D:
	var t = tiles.get(name)
	if t is Array:
		if name == "water" or name == "falls":
			return t[int(anim_t * 2.0) % t.size()]
		return t[variant % t.size()]
	return t



## Procedural candy paintings (14x10 canvases in a gold frame -> 16x12).
func _make_painting(i: int) -> ImageTexture:
	var r := RandomNumberGenerator.new()
	r.seed = 1000 + i * 77
	var img := Image.create_empty(16, 12, false, Image.FORMAT_RGBA8)
	img.fill(Color("c89a20"))
	_rect(img, 0, 0, 16, 1, Color("ffd030"))
	_rect(img, 0, 0, 1, 12, Color("ffd030"))
	var cv := func(x: int, y: int, c: Color) -> void:
		if x >= 0 and y >= 0 and x < 14 and y < 10:
			img.set_pixel(x + 1, y + 1, c)
	for y in 10:
		for x in 14:
			var c := Color.WHITE
			match i:
				0:  # starry night
					c = Color("1a2a6a") if (x + y) % 5 else Color("2a3a8a")
					if r.randf() < 0.12:
						c = Color("ffe066")
					if Vector2(x - 10, y - 2).length() < 2:
						c = Color("fff4b0")
				1:  # lollipop swirl
					var d := Vector2(x - 6.5, y - 4.5)
					c = Color("ff5fa2") if sin(atan2(d.y, d.x) * 2.0 + d.length() * 1.3) > 0 else Color("fff0f6")
				2:  # gumdrop hills
					c = Color("8fd8ff")
					var hill := 6 + int(sin(x * 0.9) * 2)
					if y >= hill:
						c = [Color("8ef04a"), Color("ff8fc8"), Color("ffd030")][(x / 5) % 3]
					if Vector2(x - 11, y - 2).length() < 1.6:
						c = Color("ffe066")
				3:  # candy cane composition
					c = Color("e8364f") if ((x + y * 2) / 3) % 2 == 0 else Color("ffffff")
					if x == 5 or y == 4:
						c = Color("1d1424")
				4:  # portrait of a gummy
					c = Color("4dd9c0")
					if Vector2((x - 6.5) * 0.9, y - 5).length() < 4:
						c = Color("ff4f6d")
					if (x == 5 or x == 8) and y == 4:
						c = Color("1d1424")
					if y == 6 and x >= 6 and x <= 7:
						c = Color("8a1020")
				5:  # the sour scream
					c = Color("ff8f3a") if y < 5 else Color("3a5aa8")
					if Vector2((x - 7) * 1.2, y - 5).length() < 3:
						c = Color("8ef04a")
					if x == 7 and y >= 5 and y <= 6:
						c = Color("1d1424")
				6:  # sprinkles #47
					c = Color("fff8f0")
					if r.randf() < 0.35:
						c = [Color("ff5fa2"), Color("4aa8ff"), Color("ffe066"), Color("8ef04a"), Color("b36bc2")][r.randi() % 5]
				7:  # sunrise over the fizzy pop
					c = Color("ffb06a").lerp(Color("ff5fa2"), y / 10.0)
					if Vector2(x - 7, y - 7).length() < 3:
						c = Color("ffe066")
					if y >= 8:
						c = Color("e8364f")
			cv.call(x, y, c)
	return ImageTexture.create_from_image(img)


# ================================================================== v1.2 art
## Everything new in v1.2: tiles for the new land / reef / space / jungle / big houses, people, enemies,
## spaceships, items, and real cars.
func _build_v12() -> void:
	rng.seed = 1212
	var T := func(name: String, img: Image) -> void:
		tiles[name] = _t(img)
	# ---- ground
	var sg := _img()
	_noise(sg, Color("8a7ad8"), [Color("7a6ac8"), Color("9a8ae8"), Color("8070d0")], 0.22)
	sg.set_pixel(4, 5, Color("fff8c0")); sg.set_pixel(11, 11, Color("fff8c0"))
	T.call("stargrass", sg)
	var jg := _img()
	_noise(jg, Color("2f7a3a"), [Color("286e32"), Color("368a42"), Color("245f2e")], 0.25)
	T.call("jungle", jg)
	var vt := jg.duplicate()
	for y in range(1, 15):
		for x in range(1, 15):
			var d := Vector2((x - 7.5) / 7.0, (y - 6.5) / 6.0).length()
			if d < 1.0:
				vt.set_pixel(x, y, Color("1a4a22") if d > 0.8 else (Color("2a6a2a") if rng.randf() < 0.6 else Color("3a8a3a")))
	_rect(vt, 7, 11, 2, 5, Color("5a3a1a"))
	for i in 4:
		_rect(vt, 3 + i * 3, 9 + i % 2, 1, 5, Color("4aa84a"))   # vines
	T.call("vine_tree", vt)
	var palm := _img()
	_rect(palm, 7, 5, 2, 11, Color("a8743a"))
	for y2 in range(5, 16, 2):
		palm.set_pixel(7, y2, Color("8a5a2a"))
	for leaf in [[1, 3, 7, 2], [8, 2, 7, 2], [3, 1, 4, 2], [9, 4, 6, 2], [0, 5, 4, 2]]:
		_rect(palm, leaf[0], leaf[1], leaf[2], leaf[3], Color("3aa84a"))
	_rect(palm, 6, 4, 4, 2, Color("8a5a2a"))
	T.call("palm", palm)
	var bw := _img()
	_noise(bw, Color("c8884a"), [Color("b8783a"), Color("d8985a")], 0.2)
	for y3 in [3, 7, 11, 15]:
		_rect(bw, 0, y3, 16, 1, Color("8a5a2a"))
	T.call("boardwalk", bw)
	var pad := _img()
	_noise(pad, Color("b8b8c8"), [Color("a8a8b8"), Color("c8c8d8")], 0.15)
	for i in 4:
		_rect(pad, i * 4, 0, 2, 2, Color("ffd030"))
		_rect(pad, i * 4 + 2, 14, 2, 2, Color("1d1424"))
	_rect(pad, 0, 7, 16, 1, Color("8a8a9a"))
	_rect(pad, 7, 0, 1, 16, Color("8a8a9a"))
	T.call("pad", pad)
	var md := _img()
	_noise(md, Color("d8d8e8"), [Color("c8c8d8"), Color("e8e8f4"), Color("bcbccc")], 0.25)
	T.call("moondust", md)
	var cr := _img()
	for y in 16:
		for x in 16:
			var d2 := Vector2((x - 7.5) / 7.0, (y - 8.0) / 6.0).length()
			if d2 < 1.0:
				cr.set_pixel(x, y, Color(0.35, 0.35, 0.45, 0.55 if d2 > 0.7 else 0.35))
	T.call("crater", cr)
	var jf := _img()
	_noise(jf, Color("ff9ad0"), [Color("ffa8d8"), Color("f48ac4")], 0.25)
	for sx in [[3, 4, "8fd8ff"], [11, 9, "ffe066"], [6, 13, "b38aff"]]:
		_rect(jf, sx[0], sx[1], 2, 2, Color(sx[2]))
	T.call("jawfloor", jf)
	# ---- under the sea
	var sb := _img()
	_noise(sb, Color("d8c890"), [Color("c8b880"), Color("e8d8a0"), Color("b8c8a0")], 0.25)
	T.call("seabed", sb)
	var co := _img()
	for b in [[4, 4, 2, 11, "ff5fa2"], [8, 2, 2, 13, "ff8fb0"], [11, 6, 2, 9, "ff5fa2"], [2, 7, 3, 2, "ff8fb0"], [10, 4, 4, 2, "ff8fb0"]]:
		_rect(co, b[0], b[1], b[2], b[3], Color(b[4]))
	co.set_pixel(8, 2, Color("ffffff")); co.set_pixel(4, 4, Color("ffe0f0"))
	T.call("coral", co)
	var kp := _img()
	for kx in [3, 7, 11]:
		for y in range(1, 16):
			kp.set_pixel(kx + int(sin(y * 0.6 + kx) * 1.5), y, Color("2a5a3a"))
			kp.set_pixel(kx + 1 + int(sin(y * 0.6 + kx) * 1.5), y, Color("3a7a4a"))
	T.call("kelp", kp)
	var srk := sb.duplicate()
	for y in range(2, 16):
		for x in range(1, 15):
			var d3 := Vector2((x - 7.5) / 7.0, (y - 9.0) / 6.5).length()
			if d3 < 1.0:
				srk.set_pixel(x, y, Color("4a5a6a") if d3 > 0.75 else (Color("6a7a8a") if rng.randf() < 0.7 else Color("5a6a7a")))
	T.call("searock", srk)
	var wr := _img()
	_noise(wr, Color("5a3a24"), [Color("4a2e1c"), Color("6a4a2e")], 0.2)
	for y4 in [4, 9, 14]:
		_rect(wr, 0, y4, 16, 1, Color("2e1c10"))
	wr.set_pixel(3, 2, Color("8a8a7a")); wr.set_pixel(12, 7, Color("8a8a7a"))
	T.call("wreck", wr)
	var hatch := _img()
	for y in 16:
		for x in 16:
			var d4 := Vector2(x - 7.5, y - 8.5).length()
			if d4 < 7.0:
				hatch.set_pixel(x, y, Color("1d1424") if d4 > 6.0 else (Color("ffd030") if d4 > 4.5 else Color("e8364f")))
	_rect(hatch, 7, 3, 2, 11, Color("fffaf0"))
	_rect(hatch, 3, 8, 10, 1, Color("fffaf0"))
	T.call("hatch", hatch)
	var chest := _img()
	_rect(chest, 2, 6, 12, 8, Color("8a5a2a"))
	_rect(chest, 2, 4, 12, 3, Color("a8743a"))
	_rect(chest, 2, 9, 12, 1, Color("ffd030"))
	_rect(chest, 7, 8, 2, 3, Color("ffd030"))
	for e in [[1, 4, 1, 10], [14, 4, 1, 10], [2, 3, 12, 1], [2, 14, 12, 1]]:
		_rect(chest, e[0], e[1], e[2], e[3], Color("1d1424"))
	T.call("chest", chest)
	# ---- space
	var sp := _img()
	sp.fill(Color("07041a"))
	sp.set_pixel(11, 4, Color(1, 1, 1, 0.35))
	T.call("space", sp)
	T.call("planet", sp.duplicate())
	var mr := _img()
	for y in range(3, 15):
		for x in range(1, 15):
			var d5 := Vector2((x - 7.5) / 7.0, (y - 9.0) / 6.0).length()
			if d5 < 1.0:
				mr.set_pixel(x, y, Color("6a6a7a") if d5 > 0.75 else (Color("9a9aaa") if rng.randf() < 0.65 else Color("8a8a9a")))
	T.call("moonrock", mr)
	var dome := _img()
	_noise(dome, Color("e8f0ff"), [Color("d8e4f8"), Color("f4f8ff")], 0.2)
	_rect(dome, 0, 0, 16, 1, Color("a8b8d8"))
	_rect(dome, 0, 8, 16, 1, Color("a8b8d8"))
	_rect(dome, 5, 3, 6, 3, Color("7fd8ff"))
	T.call("dome", dome)
	var ore := _img()
	for c in [[5, 3, 3, 10, "b38aff"], [8, 1, 3, 12, "ff5fa2"], [11, 5, 2, 8, "7fd8ff"], [3, 7, 2, 6, "ffe066"]]:
		_rect(ore, c[0], c[1], c[2], c[3], Color(c[4]))
		ore.set_pixel(c[0], c[1], Color("ffffff"))
	_rect(ore, 2, 13, 12, 2, Color("6a6a7a"))
	T.call("crystal_ore", ore)
	var st := _img()
	_rect(st, 7, 9, 2, 6, Color("6a4ab8"))
	for c2 in [[4, 2, 8, 8, "b38aff"], [5, 1, 6, 1, "d8c8ff"], [3, 4, 1, 4, "8a6ad8"], [12, 4, 1, 4, "8a6ad8"]]:
		_rect(st, c2[0], c2[1], c2[2], c2[3], Color(c2[4]))
	st.set_pixel(6, 3, Color("ffffff")); st.set_pixel(9, 6, Color("fff8c0"))
	_rect(st, 5, 15, 6, 1, Color(0, 0, 0, 0.2))
	T.call("startree", st)
	tex["pod"] = make_tex(["....kkkkkk....", "..kkwwwwwwkk..", ".kwwccccwwwwk.", "kwwcwcccwwwwwk", "kwwccccwwwwwwk", "kwwwwwwwwwwwyk",
		"kddwwwwwwwwddk", ".kkddddddddkk.", "...kkkkkkkk..."], {"w": "e8ecff", "c": "7fd8ff", "y": "ffe066"})
	# ---- jungle temple
	var ru := _img()
	_noise(ru, Color("8a8a6a"), [Color("7a7a5a"), Color("9a9a7a"), Color("6a7a5a")], 0.3)
	_rect(ru, 0, 7, 16, 1, Color("5a5a42"))
	_rect(ru, 7, 0, 1, 7, Color("5a5a42"))
	_rect(ru, 3, 8, 1, 8, Color("5a5a42"))
	ru.set_pixel(10, 3, Color("4aa84a")); ru.set_pixel(11, 3, Color("4aa84a")); ru.set_pixel(11, 4, Color("4aa84a"))
	T.call("ruin", ru)
	var rf := _img()
	_noise(rf, Color("b0a888"), [Color("a09878"), Color("c0b898")], 0.25)
	_rect(rf, 0, 0, 16, 1, Color("8a8268"))
	_rect(rf, 0, 0, 1, 16, Color("8a8268"))
	T.call("ruin_floor", rf)
	var lv := _img()
	_rect(lv, 4, 11, 8, 4, Color("6a6a5a"))
	_rect(lv, 7, 3, 2, 9, Color("8a5a2a"))
	_rect(lv, 6, 1, 4, 3, Color("e8364f"))
	T.call("lever", lv)
	# ---- big-house furniture
	var sofa := _img()
	_rect(sofa, 1, 5, 14, 5, Color("e8364f"))
	_rect(sofa, 1, 9, 14, 4, Color("c82a40"))
	_rect(sofa, 0, 7, 2, 7, Color("a82034"))
	_rect(sofa, 14, 7, 2, 7, Color("a82034"))
	_rect(sofa, 4, 8, 3, 2, Color("ff8fa8")); _rect(sofa, 9, 8, 3, 2, Color("ff8fa8"))
	_rect(sofa, 1, 13, 1, 2, Color("5a3420")); _rect(sofa, 14, 13, 1, 2, Color("5a3420"))
	T.call("sofa", sofa)
	var bath := _img()
	_rect(bath, 0, 6, 16, 8, Color("fffaf0"))
	_rect(bath, 1, 7, 14, 3, Color("7fd8ff"))
	for bb in [[3, 5], [7, 4], [11, 5], [5, 6], [9, 6]]:
		_rect(bath, bb[0], bb[1], 2, 2, Color("ffffff"))
	_rect(bath, 0, 13, 16, 1, Color("c8c8d8"))
	_rect(bath, 1, 14, 2, 2, Color("ffd030")); _rect(bath, 13, 14, 2, 2, Color("ffd030"))
	T.call("bath", bath)
	var pi := _img()
	_rect(pi, 0, 3, 16, 9, Color("1d1424"))
	_rect(pi, 1, 8, 14, 3, Color("fffaf0"))
	for kx2 in range(2, 15, 2):
		_rect(pi, kx2, 8, 1, 2, Color("1d1424"))
	_rect(pi, 1, 12, 2, 4, Color("1d1424")); _rect(pi, 13, 12, 2, 4, Color("1d1424"))
	pi.set_pixel(5, 5, Color("ffd030"))
	T.call("piano", pi)
	var fp := _img()
	_rect(fp, 0, 2, 16, 14, Color("a84a3a"))
	for y5 in range(2, 16, 3):
		_rect(fp, 0, y5, 16, 1, Color("8a3a2a"))
	_rect(fp, 3, 6, 10, 10, Color("1d1424"))
	_rect(fp, 5, 11, 6, 5, Color("ff8f30"))
	_rect(fp, 6, 9, 4, 4, Color("ffd030"))
	_rect(fp, 7, 8, 2, 2, Color("fff8c0"))
	_rect(fp, 0, 0, 16, 2, Color("c8b8a8"))
	T.call("fireplace", fp)
	var pool := _img()
	_noise(pool, Color("4ac8f0"), [Color("5ad8ff"), Color("3ab8e0")], 0.25)
	_rect(pool, 2, 4, 5, 1, Color(1, 1, 1, 0.7)); _rect(pool, 9, 11, 4, 1, Color(1, 1, 1, 0.7))
	T.call("pool", pool)
	var toilet := _img()
	_rect(toilet, 4, 2, 8, 5, Color("fffaf0"))
	_rect(toilet, 3, 8, 10, 4, Color("fffaf0"))
	_rect(toilet, 5, 9, 6, 2, Color("7fd8ff"))
	_rect(toilet, 6, 12, 4, 4, Color("e8e8f0"))
	_rect(toilet, 10, 3, 2, 1, Color("c8c8d8"))
	T.call("toilet", toilet)
	# ---- items
	tex["pearl"] = make_tex(["........", "..kkkk..", ".kwwwwk.", "kwwcwwwk", "kwwwwwwk", ".kwwwwk.", "..kkkk..", "........"], {"w": "fff0fa", "c": "ffffff"})
	tex["moonrock_item"] = make_tex(["........", "..kkkk..", ".kmmmmk.", "kmmwmmmk", "kmmmmcmk", ".kmmmmk.", "..kkkk..", "........"], {"m": "c8c8e0", "c": "b38aff"})
	tex["jungle_gem"] = make_tex(["........", "...kk...", "..kggk..", ".kgwggk.", "kgggggGk", ".kgggGk.", "..kGGk..", "...kk..."], {"g": "4ae890", "G": "2a9a5a"})
	# ---- creatures + enemies
	var half := func(rows: Array) -> Array:
		return mirror(rows)
	tex["seajelly"] = make_tex(half.call(JELLY), {"g": "7fd8ff"})
	tex["eel"] = make_tex(half.call(LICORICE), {"g": "3a8a5a", "G": "1a5a3a"})
	tex["pirate"] = make_tex(half.call(GUMMY), {"g": "8a3ad8", "G": "5a1a9a"})
	tex["rockbit"] = make_tex(half.call(DONUT), {"g": "bfe8ff", "G": "8fb8d8"})
	tex["monkey"] = make_tex(half.call(KITTEN), {"g": "a0602a"})
	tex["alien"] = make_tex(half.call(GUMMY), {"g": "8ef04a", "G": "4a8a2a"})
	tex["kraken"] = make_tex(KRAKEN, {"g": "ff8fb0", "G": "d8608a"})
	tex["golem"] = make_tex(GOLEM, {"g": "6ac86a", "G": "3a8a4a", "y": "ffe066"})
	tex["cavity"] = make_tex(CAVITY, {"H": "1d1424", "m": "8a5030", "y": "ffd030", "r": "e8364f"})
	# ---- spaceships (side view, facing right)
	tex["ship_skipper"] = _make_ship(false)
	tex["ship_gumball"] = _make_ship(true)
	# ---- real cars!
	tex["car_sedan"] = _make_car({"len": 24, "col": "4a8aff", "cab": [7, 17], "roof": 3})
	tex["car_sports"] = _make_car({"len": 24, "col": "ffd030", "cab": [8, 15], "roof": 5, "low": true, "stripe": "e8364f"})
	tex["car_victory"] = _make_car({"len": 24, "col": "ffc020", "cab": [9, 14], "roof": 5, "convertible": true, "stripe": "fffaf0"})
	tex["car_jeep"] = _make_car({"len": 22, "col": "ff9a2a", "cab": [6, 15], "roof": 2, "spare": true})
	tex["car_racer"] = _make_car({"len": 24, "col": "d8283c", "cab": [10, 15], "roof": 6, "low": true, "convertible": true, "stripe": "fffaf0"})
	tex["car_truck"] = _make_car({"len": 26, "col": "ff9ad0", "cab": [15, 22], "roof": 2, "pickup": true})
	tex["car_limo"] = _make_car({"len": 30, "col": "fff0fa", "cab": [6, 24], "roof": 3, "dark": "d8a8c8"})


## A side-view car, generated from a little recipe (so they look like REAL cars).
func _make_car(cfg: Dictionary) -> ImageTexture:
	var L: int = cfg["len"]
	var W := L + 2
	var H := 16
	var img := Image.create_empty(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var col := Color(cfg["col"])
	var dark := Color(cfg["dark"]) if cfg.has("dark") else col.darkened(0.3)
	var low: bool = cfg.get("low", false)
	var body_y := 8 if not low else 9
	var body_h := 4 if not low else 3
	# body
	_rect(img, 1, body_y, L, body_h, col)
	_rect(img, 1, body_y + body_h - 1, L, 1, dark)
	img.set_pixel(1, body_y, Color(0, 0, 0, 0))
	img.set_pixel(L, body_y, Color(0, 0, 0, 0))
	if cfg.has("stripe"):
		_rect(img, 1, body_y + 1, L, 1, Color(cfg["stripe"]))
	# cabin / roof
	var cab: Array = cfg["cab"]
	var roof: int = cfg["roof"]
	var glass := Color("9ad8ff")
	if cfg.get("convertible", false):
		# windscreen + the driver's head poking out
		for y in range(body_y - 3, body_y):
			img.set_pixel(int(cab[1]) - (body_y - y) + 1, y, glass)
		_rect(img, int(cab[0]) + 1, body_y - 3, 3, 3, Color("ffd2a6"))
		_rect(img, int(cab[0]) + 1, body_y - 4, 3, 1, Color("5a3420"))
		img.set_pixel(int(cab[0]) + 3, body_y - 2, Color("1d1424"))
	else:
		for y in range(roof, body_y):
			var inset := maxi(0, 2 - (y - roof))
			var x0: int = int(cab[0]) + inset
			var x1: int = int(cab[1]) - inset
			_rect(img, x0, y, x1 - x0 + 1, 1, col)
			if y > roof:
				_rect(img, x0 + 1, y, x1 - x0 - 1, 1, glass)
		var mid: int = int((int(cab[0]) + int(cab[1])) / 2)
		_rect(img, mid, roof + 1, 1, body_y - roof - 1, col)
		# a driver in the front window
		var hx: int = int(cab[1]) - 4
		_rect(img, hx, body_y - 3, 2, 2, Color("ffd2a6"))
		_rect(img, hx, body_y - 4, 2, 1, Color("5a3420"))
	if cfg.get("pickup", false):
		_rect(img, 2, body_y - 2, int(cab[0]) - 3, 2, dark)
		_rect(img, 3, body_y - 1, int(cab[0]) - 5, 1, Color(0, 0, 0, 0))
	if cfg.get("spare", false):
		_rect(img, 0, body_y, 2, 3, Color("2a2a34"))
	# lights
	_rect(img, L - 1, body_y + 1, 2, 1, Color("fff8a0"))
	_rect(img, 1, body_y + 1, 1, 1, Color("ff4a5a"))
	# door line + handle
	var dl: int = int((int(cab[0]) + int(cab[1])) / 2)
	_rect(img, dl, body_y + 1, 1, body_h - 1, dark)
	img.set_pixel(dl + 2, body_y + 1, Color("fffaf0"))
	# wheels
	for wx in [5, L - 4]:
		for y in range(body_y + body_h - 2, body_y + body_h + 3):
			for x in range(wx - 3, wx + 4):
				var d := Vector2(x - wx, y - (body_y + body_h)).length()
				if d < 3.2:
					img.set_pixel(x, y, Color("c8c8d8") if d < 1.3 else Color("2a2a34"))
	_outline(img)
	return ImageTexture.create_from_image(img)


## Spaceships: a red-and-white rocket, or a giant gumball machine with rockets.
func _make_ship(gumball: bool) -> ImageTexture:
	var img := Image.create_empty(26, 18, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	if gumball:
		for y in 18:
			for x in 26:
				var d := Vector2((x - 13.0) / 9.0, (y - 7.0) / 7.0).length()
				if d < 1.0:
					img.set_pixel(x, y, Color(0.85, 0.95, 1.0, 1.0) if d > 0.85 else Color("e8f4ff"))
		for g in [[9, 5, "ff5fa2"], [13, 4, "ffe066"], [17, 6, "8ef04a"], [11, 8, "4aa8ff"], [15, 9, "ff8f30"], [8, 9, "b38aff"], [18, 9, "ff5fa2"]]:
			_rect(img, g[0], g[1], 2, 2, Color(g[2]))
		_rect(img, 7, 13, 12, 3, Color("e8364f"))
		_rect(img, 2, 12, 5, 3, Color("c8c8d8"))
		_rect(img, 19, 12, 5, 3, Color("c8c8d8"))
		img.set_pixel(12, 14, Color("ffd030")); img.set_pixel(13, 14, Color("ffd030"))
	else:
		# body
		_rect(img, 4, 6, 16, 6, Color("fffaf0"))
		_rect(img, 4, 10, 16, 2, Color("d8d8e8"))
		for y in range(6, 12):
			var nose := 20 + mini(y - 6, 11 - y)
			_rect(img, 20, y, nose - 19, 1, Color("e8364f"))
		_rect(img, 4, 8, 16, 1, Color("e8364f"))
		# window
		_rect(img, 13, 7, 3, 3, Color("7fd8ff"))
		img.set_pixel(13, 7, Color("ffffff"))
		# fins
		for i in 4:
			_rect(img, 2 + i, 3 + i, 3, 1, Color("e8364f"))
			_rect(img, 2 + i, 14 - i, 3, 1, Color("e8364f"))
		_rect(img, 1, 7, 3, 4, Color("8a8a9a"))
	_outline(img)
	return ImageTexture.create_from_image(img)


func _outline(img: Image) -> void:
	var w := img.get_width()
	var h := img.get_height()
	var edge := []
	for y in h:
		for x in w:
			if img.get_pixel(x, y).a > 0.1:
				continue
			for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
				var n: Vector2i = Vector2i(x, y) + d
				if n.x >= 0 and n.y >= 0 and n.x < w and n.y < h and img.get_pixel(n.x, n.y).a > 0.5:
					edge.append(Vector2i(x, y))
					break
	for p in edge:
		img.set_pixel(p.x, p.y, Color("1d1424"))


const KRAKEN := [
	"................",
	".....kkkkkk.....",
	"....kggggggk....",
	"...kggggggggk...",
	"..kggwkggwkggk..",
	"..kggkkggkkggk..",
	"..kggggggggggk..",
	"..kgggGGGGgggk..",
	"...kggggggggk...",
	"..kgkgkggkgkgk..",
	".kgk.kgkkgk.kgk.",
	".kgk.kgkkgk.kgk.",
	"kgk..kgk.kgk.kgk",
	"kk...kk...kk..kk",
	"................",
	"................",
]
const GOLEM := [
	"................",
	"......kkkk......",
	"....kkggggkk....",
	"...kggggggggk...",
	"..kggyykkyyggk..",
	"..kggggggggggk..",
	".kGgggGGGGgggGk.",
	"kGGkggggggggkGGk",
	"kGGkggggggggkGGk",
	"kGk.kggggggk.kGk",
	".k..kggkkggk..k.",
	"....kGGk.kGGk...",
	"...kGGGk.kGGGk..",
	"...kkkkk.kkkkk..",
	"................",
	"................",
]
const CAVITY := [
	"....kkkkkkkk....",
	"...kHHHHHHHHk...",
	"..kHHHwwwHHHHk..",
	".kkkkkkkkkkkkkk.",
	"...kwwwwwwwwk...",
	"..kwwkwwwwkwwk..",
	"..kwwwwwwwwwwk..",
	"..kwwkkyykkwwk..",
	"..kwwwwwwwwwwk..",
	"..kwmwwwwwwmwk..",
	"...kwwwwwwwwk.r.",
	"...kwwkkkkwwkrr.",
	"...kwk....kwk.r.",
	"...kkk....kkk...",
	"................",
	"................",
]
