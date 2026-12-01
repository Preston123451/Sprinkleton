extends Node
## Static game data: gear, items, enemies, friends.

const WEAPONS := {
	"fists": {"name": "Pillow Punches", "atk": 0, "price": 0, "desc": "Soft. Very soft."},
	"lollipop": {"name": "Lollipop", "atk": 2, "price": 0, "desc": "Your trusty swirl. Sticky."},
	"licorice": {"name": "Licorice Whip", "atk": 4, "price": 60, "desc": "Snappy and chewy. ATK 4."},
	"yoyo": {"name": "Jawbreaker Yo-Yo", "atk": 7, "price": 150, "desc": "Walks the dog. Bonks the frog. ATK 7."},
	"hammer": {"name": "Rock Candy Hammer", "atk": 11, "price": 300, "desc": "Sparkly and heavy. ATK 11."},
	"cannon": {"name": "Cotton Candy Cannon", "atk": 16, "price": 520, "desc": "Fluffy artillery. ATK 16."},
	# v1.0 bubble guns (sold at the Candy Range)
	"bubble_gun": {"name": "Bubble Gun", "atk": 9, "price": 250, "desc": "Pew pew! Sticky gumball bubbles. ATK 9."},
	"bubble_blaster": {"name": "Bubble Blaster", "atk": 15, "price": 700, "desc": "Rapid-fire bubbles! ATK 15."},
	"mega_bubbler": {"name": "Mega Bubbler 3000", "atk": 22, "price": 2000, "desc": "Bubbles the size of a beach ball. ATK 22."},
}
const WEAPON_ORDER := ["licorice", "yoyo", "hammer", "cannon"]

const ARMORS := {
	"none": {"name": "T-Shirt", "def": 0, "price": 0, "desc": "Says 'I <3 Sprinkleton'."},
	"wrapper": {"name": "Wrapper Jacket", "def": 1, "price": 40, "desc": "Crinkly. DEF 1."},
	"helmet": {"name": "Marshmallow Helmet", "def": 2, "price": 110, "desc": "Bouncy head safety. DEF 2."},
	"choco": {"name": "Chocolate Armor", "def": 4, "price": 260, "desc": "Don't wear it in the sun. DEF 4."},
	"crystal": {"name": "Rock Candy Suit", "def": 6, "price": 450, "desc": "Shiny and tough. DEF 6."},
}
const ARMOR_ORDER := ["wrapper", "helmet", "choco", "crystal"]

# kind: heal / battle / car / key
const ITEMS := {
	"gummy_worm": {"name": "Gummy Worm", "kind": "heal", "heal": 10, "price": 8, "desc": "Heals 10 HP. Wiggly."},
	"choco_bar": {"name": "Chocolate Bar", "kind": "heal", "heal": 25, "price": 20, "desc": "Heals 25 HP."},
	"candy_floss": {"name": "Candy Floss", "kind": "heal", "heal": 999, "price": 60, "desc": "Heals ALL HP. Like eating a cloud."},
	"gas_can": {"name": "Gas Can", "kind": "car", "fuel": 30, "price": 12, "desc": "Adds 30 fuel to your kart."},
	"gumberry": {"name": "Gumberry", "kind": "heal", "heal": 8, "price": 4, "desc": "Heals 8 HP. Picked fresh in Gumdrop Woods."},
	"toasty": {"name": "Toasty Marshmallow", "kind": "heal", "heal": 35, "price": 15, "desc": "Heals 35 HP. Golden and gooey."},
	"fizz_cola": {"name": "Fizz Cola", "kind": "heal", "heal": 15, "price": 12, "desc": "Heals 15 HP. Bubbly!"},
	"burp_blaster": {"name": "Burp Blaster", "kind": "battle", "price": 25, "desc": "Battle: an epic burp makes the enemy skip its attack."},
	"rocket_root": {"name": "Rocket Root Beer", "kind": "battle", "price": 20, "desc": "Battle: your next BONK does double damage."},
	"bubble_tea": {"name": "Bubble Tea", "kind": "battle", "price": 22, "desc": "Battle: a bubble shield halves damage this turn."},
	"chill_soda": {"name": "Chill Soda", "kind": "battle", "price": 18, "desc": "Battle: share it with the enemy. +40 Chill."},
	"old_poster": {"name": "Old Poster", "kind": "key", "price": 0, "desc": "'PEPPERMINT DAY! Starring General Grumblecane!' It's from 10 years ago."},
	"apology": {"name": "Mayor's Letter", "kind": "key", "price": 0, "desc": "A sincere apology from Mayor Mallow, sealed with sprinkles."},
	"gate_pass": {"name": "Plant Gate Pass", "kind": "key", "price": 0, "desc": "Opens the gate at the Peppermint Plant."},
	"golden_sprinkles": {"name": "Golden Sprinkles", "kind": "key", "price": 0, "desc": "Chef Gumbo's secret ingredient. Shiny!"},
	"gear": {"name": "Big Gear", "kind": "key", "price": 0, "desc": "A huge gear from Gina's garage, for the Candy Factory machine."},
	"diploma": {"name": "Diploma", "kind": "key", "price": 0, "desc": "Sprinkleton School graduate! Unlocks better jobs."},
	"lunchbox": {"name": "Lunchbox", "kind": "key", "price": 0, "desc": "Somebody's lost lunchbox. It has a name tag: 'TILT'."},
	"shovel": {"name": "Shovel", "kind": "key", "price": 0, "desc": "For digging up fossils at sparkly spots in the Sugar Flats and on the beach."},
	"rod": {"name": "Fishing Rod", "kind": "key", "price": 0, "desc": "Face any water and press Z to fish!"},
	"fossil_0": {"name": "Gummysaurus Skull", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fossil_1": {"name": "Taffy-dactyl Wing", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fossil_2": {"name": "Jawbreaker Egg", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fossil_3": {"name": "Licorice Trilobite", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fossil_4": {"name": "The First Lollipop", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fossil_5": {"name": "Sugar Mammoth Tusk", "kind": "key", "price": 0, "desc": "A fossil! Donate it to Dr. Dig at the Candy History Museum."},
	"fish_0": {"name": "Gumfish", "kind": "fish", "price": 10, "desc": "A fish! Sell it to Finn or Captain Salt for 10 coins."},
	"fish_1": {"name": "Licorice Eel", "kind": "fish", "price": 15, "desc": "A fish! Sell it to Finn or Captain Salt for 15 coins."},
	"fish_2": {"name": "Swedish Fish", "kind": "fish", "price": 25, "desc": "A fish! Sell it to Finn or Captain Salt for 25 coins."},
	"fish_3": {"name": "Jelly-fish", "kind": "fish", "price": 30, "desc": "A fish! Sell it to Finn or Captain Salt for 30 coins."},
	"fish_4": {"name": "Cotton Candy Puffer", "kind": "fish", "price": 45, "desc": "A fish! Sell it to Finn or Captain Salt for 45 coins."},
	"fish_5": {"name": "Rock Candy Crab", "kind": "fish", "price": 60, "desc": "A fish! Sell it to Finn or Captain Salt for 60 coins."},
	"fish_6": {"name": "Golden Gummy Shark", "kind": "fish", "price": 150, "desc": "A fish! Sell it to Finn or Captain Salt for 150 coins."},
	"fish_7": {"name": "Peppermint Whale", "kind": "fish", "price": 400, "desc": "A fish! Sell it to Finn or Captain Salt for 400 coins."},
	"fish_8": {"name": "Gumdrop Trout", "kind": "fish", "price": 22, "desc": "A lake fish! Worth 22 coins."},
	"fish_9": {"name": "Caramel Catfish", "kind": "fish", "price": 40, "desc": "A lake fish! Worth 40 coins."},
	"fish_10": {"name": "Toffee Pike", "kind": "fish", "price": 70, "desc": "A big lake fish! Worth 70 coins."},
	"fish_11": {"name": "Golden Lollipop Carp", "kind": "fish", "price": 300, "desc": "THE legendary lake fish! Worth 300 coins."},
	"wallet": {"name": "Fancy Wallet", "kind": "key", "price": 0, "desc": "A wallet with initials 'T.T.' It's stuffed with coins."},
	# v1.2
	"saltwater_taffy": {"name": "Saltwater Taffy", "kind": "heal", "heal": 60, "price": 35, "desc": "Heals 60 HP. Stretchy and a little salty."},
	"moon_cheese": {"name": "Moon Cheese", "kind": "heal", "heal": 999, "price": 80, "desc": "Heals ALL HP. The moon IS made of cheese! (Candy cheese.)"},
	"banana_taffy": {"name": "Banana Taffy", "kind": "heal", "heal": 30, "price": 15, "desc": "Heals 30 HP. Grown in the Gummy Jungle."},
	"mer_bubble": {"name": "Mer-Bubble", "kind": "battle", "price": 40, "desc": "Battle: a bubble shield halves damage this turn. Made by mer-folk!"},
	"scuba": {"name": "Scuba Gear", "kind": "key", "price": 0, "desc": "Lets you dive into the Sugar Deep from the pier on the Sugar Coast."},
	"big_tank": {"name": "Big Air Tank", "kind": "key", "price": 0, "desc": "Twice as much air when you dive!"},
	"space_pick": {"name": "Space Pick", "kind": "key", "price": 0, "desc": "Breaks jawbreaker crystals on Planet Jawbreaker. Clink!"},
	"pearl": {"name": "Soda Pearl", "kind": "key", "price": 0, "desc": "A fizzy pearl from the Sugar Deep. Pearl the merchant buys them (250)."},
	"moon_rock": {"name": "Moon Rock", "kind": "key", "price": 0, "desc": "A sparkly rock from the Candy Moon. Luna Lou buys them (600)."},
	"jungle_gem": {"name": "Jungle Gem", "kind": "key", "price": 0, "desc": "A shiny gem from the Gummy Jungle. Bongo buys them (400)."},
	"star_core": {"name": "Star Core", "kind": "key", "price": 0, "desc": "The glowing heart of Nova's star pod. It hums a little tune."},
	"comet_fin": {"name": "Comet Fin", "kind": "key", "price": 0, "desc": "A sparkly fin from Nova's star pod. Found in the Jungle Temple."},
	"nav_chip": {"name": "Nav Chip", "kind": "key", "price": 0, "desc": "A star map chip from Professor Orbit. It knows the way to the Candy Moon."},
	"star_badge": {"name": "Star Hero Badge", "kind": "key", "price": 0, "desc": "For the kid who saved the Candy Moon. It twinkles."},
}

const HATS := {
	"party": {"name": "Party Hat", "price": 50, "desc": "Every day is a party. Especially today."},
	"propeller": {"name": "Propeller Cap", "price": 120, "desc": "Spins when you run. Does not make you fly. Probably."},
	"chef": {"name": "Chef Hat", "price": 200, "desc": "Instantly 20% more fancy. Chef Gumbo approves."},
	"top": {"name": "Top Hat", "price": 400, "desc": "Very fancy. Mayor Mallow is jealous."},
	"crown": {"name": "Golden Crown", "price": 5000, "desc": "For true candy royalty. Shiny. VERY shiny."},
}
const HAT_ORDER := ["party", "propeller", "chef", "top", "crown"]

const SNACK_SHOP := ["gummy_worm", "choco_bar", "candy_floss", "gas_can"]
const SODA_MENU := ["fizz_cola", "burp_blaster", "rocket_root", "bubble_tea", "chill_soda"]

# Friends you can team up with at the Fizzy Pop.
const FRIENDS := {
	"pip": {"name": "Pip", "sprite": "pip", "need_lv": 2, "fee": 30,
		"desc": "Gumball kid. BONK: tosses gumballs. CHAT: cheers (+Chill).",
		"bonk": 4, "chill": 12},
	"taffy": {"name": "Taffy", "sprite": "taffy", "need_lv": 4, "fee": 80,
		"desc": "Super stretchy. BONK: taffy slap. CHAT: stretchy hug (+lots of Chill).",
		"bonk": 3, "chill": 22},
	"choco": {"name": "Sir Choco", "sprite": "choco", "need_lv": 6, "fee": 150,
		"desc": "Chocolate knight. Blocks half the candy that hits you.",
		"bonk": 5, "chill": 8},
	"fizz": {"name": "Fizz", "sprite": "fizz", "need_lv": 8, "fee": 250,
		"desc": "Soda robot. Heals you a bit every turn.",
		"bonk": 6, "chill": 10},
}

# Enemy patterns: rain, bounce, homing, sweep, rings, puff, hooks, spiral, stripes, canerain
const ENEMIES := {
	"gummy": {
		"name": "Gummy Grumbler", "sprite": "gummy", "hp": 14, "atk": 3, "coins": [6, 10],
		"jolly_bonk": 4, "jolly_friend": 7, "patterns": ["rain", "bounce"],
		"intro": "A Gummy Grumbler wobbles up, waving a gummy worm like a sword!",
		"flavor": ["Gummy Grumbler jiggles menacingly.", "Gummy Grumbler is chewing loudly.", "Smells like strawberries."],
		"acts": [
			{"name": "Compliment", "text": "You tell Gummy their squish is top tier. They turn even redder.", "chill": 35},
			{"name": "Wobble Dance", "text": "You wobble. Gummy wobbles back. It's a wobble-off!", "chill": 30},
			{"name": "Poke", "text": "You poke Gummy. BOING. They do NOT like that.", "chill": -10},
		],
		"chill_text": "Gummy Grumbler seems pretty chill now.",
		"friend_text": "Gummy Grumbler gives you a squishy hug and bounces home.",
		"bonk_text": "Gummy Grumbler gets a tummy ache and waddles home.",
	},
	"sour": {
		"name": "Sour Sam", "sprite": "sour", "hp": 18, "atk": 4, "coins": [8, 12],
		"jolly_bonk": 5, "jolly_friend": 9, "patterns": ["rain", "homing"],
		"intro": "Sour Sam puckers up! 'First I'm sour... then I'm ANGRY!'",
		"flavor": ["Sour Sam's face is scrunched.", "Sugar crystals fall off Sour Sam.", "Sour Sam: 'Pucker up, buttercup!'"],
		"acts": [
			{"name": "Make a Sour Face", "text": "You make the sourest face ever. Sam is impressed!", "chill": 35},
			{"name": "Tell a Joke", "text": "'Why did the lemon stop? It ran out of juice!' Sam giggles.", "chill": 30},
			{"name": "Say 'Too Sour'", "text": "'You're too sour, dude.' Sam gets MORE sour.", "chill": -15},
		],
		"chill_text": "Sour Sam is more sweet than sour now.",
		"friend_text": "Sour Sam: 'You're alright, kid. Sweet AND sour.'",
		"bonk_text": "Sour Sam puckers so hard he rolls away.",
	},
	"jelly": {
		"name": "Jellybean Bandit", "sprite": "jelly", "hp": 16, "atk": 4, "coins": [10, 15],
		"jolly_bonk": 5, "jolly_friend": 9, "patterns": ["homing", "bounce"],
		"intro": "A Jellybean Bandit leaps out! 'Hand over your flavors!'",
		"flavor": ["The Bandit's mask is a bit crooked.", "Jellybean Bandit counts their beans.", "You hear a tiny 'yeehaw'."],
		"acts": [
			{"name": "Guess Flavor", "text": "'Grape?' The Bandit gasps. 'How did you know?!' They're flattered.", "chill": 35},
			{"name": "Offer a Bean", "text": "You offer an imaginary bean. The Bandit pretends to eat it. Cute.", "chill": 30},
			{"name": "Call them Lima", "text": "'Hey, Lima Bean.' The Bandit is DEEPLY offended.", "chill": -20},
		],
		"chill_text": "The Jellybean Bandit lowers their bean shooter.",
		"friend_text": "Jellybean Bandit tips their hat. 'Partners, then.'",
		"bonk_text": "The Bandit spills their beans and scrambles away.",
	},
	"licorice": {
		"name": "Licorice Larry", "sprite": "licorice", "hp": 24, "atk": 5, "coins": [12, 18],
		"jolly_bonk": 7, "jolly_friend": 12, "patterns": ["sweep", "rain"],
		"intro": "Licorice Larry stretches up tall. 'I'm the TWISTIEST guy in town!'",
		"flavor": ["Larry twists and untwists.", "Larry is very proud of his length.", "Smells like anise. Hm."],
		"acts": [
			{"name": "Admire Twist", "text": "You admire Larry's twist. He spins happily.", "chill": 30},
			{"name": "Play Jump Rope", "text": "You use Larry as a jump rope. He's thrilled!", "chill": 35},
			{"name": "Ask if Black or Red", "text": "'Are you the black kind?' Larry is FURIOUS. 'I'm RED!'", "chill": -20},
		],
		"chill_text": "Licorice Larry has unwound. Totally relaxed.",
		"friend_text": "Larry ties himself into a bow for you. Aww.",
		"bonk_text": "Larry gets tangled up and hops home.",
	},
	"marsh": {
		"name": "Marshmallow Mike", "sprite": "marsh", "hp": 32, "atk": 4, "coins": [14, 20],
		"jolly_bonk": 8, "jolly_friend": 14, "patterns": ["puff", "bounce"],
		"intro": "Marshmallow Mike plops down in front of you. 'You shall not... pass. Probably.'",
		"flavor": ["Mike is very soft.", "Mike yawns. Fluffily.", "Mike looks like he wants a nap."],
		"acts": [
			{"name": "Tell Campfire Story", "text": "You tell a campfire story. Mike is... toasty. In a good way!", "chill": 30},
			{"name": "Fluff Pillow", "text": "You fluff Mike like a pillow. He purrs?", "chill": 35},
			{"name": "Mention S'mores", "text": "'Ever been in a s'more?' Mike panics!", "chill": -15},
		],
		"chill_text": "Marshmallow Mike is about to fall asleep.",
		"friend_text": "Mike gives you a big soft high-five. Floof.",
		"bonk_text": "Mike deflates a little and rolls home to puff back up.",
	},
	"donut": {
		"name": "Donut Roller", "sprite": "donut", "hp": 28, "atk": 6, "coins": [16, 24],
		"jolly_bonk": 9, "jolly_friend": 14, "patterns": ["rings", "rain"],
		"intro": "A Donut Roller screeches to a stop. 'This is OUR highway, kid!'",
		"flavor": ["The Donut Roller revs. With its mouth.", "Sprinkles fly off as it spins.", "There's a hole in its plan. Literally."],
		"acts": [
			{"name": "Rate Sprinkles", "text": "'10 out of 10 sprinkles.' The Donut Roller glows.", "chill": 30},
			{"name": "Race Noises", "text": "You make VROOM noises together. Best friends?", "chill": 35},
			{"name": "Dunk Joke", "text": "'Wanna get dunked in coffee?' The donut screams.", "chill": -20},
		],
		"chill_text": "The Donut Roller is rolling slow and easy.",
		"friend_text": "The Donut Roller does a happy little spin and rolls off.",
		"bonk_text": "The Donut Roller wobbles away like a dropped coin.",
	},
	"pete": {
		"name": "Sour Patch Pete", "sprite": "pete", "hp": 30, "atk": 5, "coins": [25, 30],
		"jolly_bonk": 10, "jolly_friend": 20, "patterns": ["homing", "sweep", "rain"],
		"intro": "Sour Patch Pete blocks the road! 'The General said nobody snoops around!'",
		"flavor": ["Pete keeps looking east, toward the old Peppermint Plant.", "Pete mutters: 'The General is gonna be mad...'", "Pete is holding a crumpled note."],
		"acts": [
			{"name": "Ask about General", "text": "'Who's the General?' Pete sweats. 'I... I can't say!' But he's softening.", "chill": 25},
			{"name": "Make a Sour Face", "text": "Your sour face is legendary. Pete respects it.", "chill": 30},
			{"name": "Promise Not to Tell", "text": "'I won't tell anyone it was you.' Pete relaxes a LOT.", "chill": 35},
		],
		"chill_text": "Pete looks ready to spill the beans.",
		"friend_text": "Pete: 'Okay... okay. I'll tell you everything.'",
		"bonk_text": "Pete tumbles away, dropping a crumpled note!",
	},
	"sour_champ": {
		"name": "Sir Sourgrape", "sprite": "jelly", "hp": 70, "atk": 9, "coins": [80, 120],
		"jolly_bonk": 25, "jolly_friend": 35, "patterns": ["homing", "sweep", "rain", "bounce"],
		"intro": "SIR SOURGRAPE, CHAMPION OF SOURVILLE, puckers up! 'Prepare to be... SOURED!'",
		"flavor": ["Sir Sourgrape flexes his grape muscles.", "Sir Sourgrape sucks on a lemon for strength.", "Sourville fans chant: 'PUCKER! PUCKER!'"],
		"acts": [
			{"name": "Compliment His Pucker", "text": "'That's the best pucker I've ever seen.' Sir Sourgrape blushes purple.", "chill": 30},
			{"name": "Offer Something Sweet", "text": "You offer a gumdrop. He's never tasted sweet before! His eyes go WIDE.", "chill": 35},
			{"name": "Talk About Grapes", "text": "You talk about grape juice. He gets a little emotional.", "chill": 25},
		],
		"chill_text": "Sir Sourgrape seems to like you, actually.",
		"friend_text": "Sir Sourgrape: 'You fight well, sweet one. A draw... as friends!'",
		"bonk_text": "Sir Sourgrape rolls away like a grape! The champion is beaten!",
	},
	"thief": {
		"name": "The Sprinkle Thief", "sprite": "thief", "hp": 110, "atk": 10, "coins": [0, 0],
		"jolly_bonk": 40, "jolly_friend": 55, "patterns": ["sweep", "homing", "rain", "spiral"],
		"intro": "THE SPRINKLE THIEF swings a giant bag of stolen sprinkles!",
		"flavor": ["The Thief is juggling three bags of sprinkles.", "The Thief whispers: 'The Sour King will be SO mad...'", "Sprinkles keep spilling out of the Thief's pockets."],
		"acts": [
			{"name": "Ask Why", "text": "'Why steal sprinkles?' The Thief looks down. 'Sourville doesn't HAVE any. It's so... gray there.'", "chill": 30},
			{"name": "Share a Cupcake", "text": "You share a cupcake WITH sprinkles. The Thief's eyes fill with happy tears.", "chill": 40},
			{"name": "Offer to Help", "text": "'We could share our sprinkles with Sourville!' The Thief lowers the bag.", "chill": 35},
		],
		"chill_text": "The Thief looks ready to give up the sprinkles.",
		"friend_text": "",
		"bonk_text": "",
	},
	"sourking": {
		"name": "The Sour King", "sprite": "sourking", "hp": 260, "atk": 12, "coins": [0, 0],
		"jolly_bonk": 90, "jolly_friend": 120, "patterns": ["spiral", "homing", "stripes", "sweep"],
		"intro": "THE SOUR KING rises from his Sour Blimp throne! 'ALL WILL BE SOUR!'",
		"flavor": ["The Sour King's crown is made of lemon drops.", "The Sour Blimp hums above the mountain.", "The Sour King mutters: 'Sprinkles... so... colorful... disgusting!'"],
		"acts": [
			{"name": "Offer Sprinkles", "text": "You hold out a handful of rainbow sprinkles. The Sour King... hesitates.", "chill": 25},
			{"name": "Sweet and Sour Idea", "text": "'What if Sprinkleton AND Sourville were friends? Sweet AND sour!' He's thinking about it.", "chill": 30},
			{"name": "Tell a Joke", "text": "Why did the lemon stop? It ran out of juice! The Sour King tries SO hard not to laugh.", "chill": 20},
		],
		"chill_text": "The Sour King's frown is... wobbling.",
		"friend_text": "",
		"bonk_text": "",
	},
	"scorch": {
		"name": "Sir Scorchalot", "sprite": "scorch", "hp": 320, "atk": 13, "coins": [0, 0],
		"jolly_bonk": 120, "jolly_friend": 150, "patterns": ["rain", "spiral", "homing", "canerain"],
		"intro": "SIR SCORCHALOT blazes up the mountain! 'EVERYTHING... MUST... MELT!'",
		"flavor": ["The snow around Sir Scorchalot turns into slush.", "The Frost Engine blasts icy wind. Sir Scorchalot sizzles!", "Sir Scorchalot is sweating. Is that possible? For fire?"],
		"acts": [
			{"name": "Roast a Marshmallow", "text": "You roast a marshmallow on Sir Scorchalot. It's PERFECT. He's... flattered.", "chill": 30},
			{"name": "Ask Him to Chill", "text": "'Have you tried... chilling?' Sir Scorchalot has never been asked that.", "chill": 25},
			{"name": "Offer Ice Cream", "text": "You offer him ice cream. It melts instantly. He looks sad. It's the thought that counts.", "chill": 30},
		],
		"chill_text": "Sir Scorchalot's flames are a cozy campfire glow now.",
		"friend_text": "",
		"bonk_text": "",
	},
	"cloud": {
		"name": "Cotton Candy Cloud", "sprite": "cloud", "hp": 26, "atk": 5, "coins": [14, 20],
		"jolly_bonk": 8, "jolly_friend": 13, "patterns": ["puff", "rain"],
		"intro": "A Cotton Candy Cloud floats down. 'I'm gonna RAIN on your parade! Literally! Sprinkles!'",
		"flavor": ["The cloud drifts a little to the left.", "It smells like a carnival.", "The cloud is raining tiny sprinkles on itself."],
		"acts": [
			{"name": "Find Shapes", "text": "'That part looks like a bunny!' The cloud is DELIGHTED.", "chill": 35},
			{"name": "Blow Gently", "text": "You blow on the cloud. It spins happily like a pinwheel.", "chill": 30},
			{"name": "Take a Bite", "text": "You take a bite of the cloud. It is NOT okay with that.", "chill": -20},
		],
		"chill_text": "The Cotton Candy Cloud is fluffy and calm.",
		"friend_text": "The cloud gives you a fluffy hug. Your hair is sticky now. Worth it.",
		"bonk_text": "The cloud puffs apart and floats home to re-fluff.",
	},
	"jock": {
		"name": "Jawbreaker Jock", "sprite": "jock", "hp": 34, "atk": 6, "coins": [16, 24],
		"jolly_bonk": 9, "jolly_friend": 15, "patterns": ["bounce", "rings"],
		"intro": "Jawbreaker Jock flexes. 'Nobody breaks a jawbreaker! Wanna arm wrestle? Wait, I don't have arms.'",
		"flavor": ["The Jock is doing push-ups. Somehow.", "Jawbreaker Jock: 'Gotta stay HARD, bro.'", "The Jock's headband is VERY sweaty."],
		"acts": [
			{"name": "Spot His Workout", "text": "You count his push-ups. '...47! 48!' He feels SO supported.", "chill": 35},
			{"name": "Talk Sports", "text": "'Did you see the big game?' 'BRO. YES.' Instant friends.", "chill": 30},
			{"name": "Lick Him", "text": "You lick the Jawbreaker Jock. Why would you do that?", "chill": -20},
		],
		"chill_text": "The Jock is relaxed. Cool-down stretches.",
		"friend_text": "Jawbreaker Jock fist-bumps you. Ow. Very hard fist.",
		"bonk_text": "The Jock rolls away. 'I'm not crying, I'm just shiny!'",
	},
	"cop": {
		"name": "Candy Cop", "sprite": "cop", "hp": 30, "atk": 6, "coins": [10, 16],
		"jolly_bonk": 6, "jolly_friend": 10, "patterns": ["homing", "sweep"],
		"intro": "A Candy Cop blows a whistle! 'FREEZE, Rumble boss! You're under a-REST for pranking!'",
		"flavor": ["The Candy Cop is writing you a ticket. With frosting.", "The Candy Cop's whistle is a candy whistle. It whistles AND it's tasty.", "'This is a no-pranking zone!'"],
		"acts": [
			{"name": "Offer a Donut", "text": "You offer the cop a donut. Classic. The cop can't resist.", "chill": 35},
			{"name": "Act Innocent", "text": "'Who, me? I'm just a regular citizen!' You whistle. The cop is fooled. Mostly.", "chill": 30},
			{"name": "Run in Circles", "text": "You run in circles. The cop gets dizzy AND annoyed.", "chill": -15},
		],
		"chill_text": "The Candy Cop is looking the other way. Wink.",
		"friend_text": "The Candy Cop tears up your ticket. 'I didn't see nothin'.'",
		"bonk_text": "The Candy Cop wobbles back to the station for more sprinkles.",
	},
	"hero": {
		"name": "Captain Gus", "sprite": "gus_teen", "hp": 150, "atk": 9, "coins": [0, 0],
		"jolly_bonk": 60, "jolly_friend": 90, "patterns": ["rain", "homing", "sweep", "bounce"],
		"intro": "CAPTAIN GUS: 'I won't let ANYONE ruin Sprinkleton! Not even... YOU!'",
		"flavor": ["Captain Gus adjusts his cape. It's a towel.", "Gus: 'You were my hero! What HAPPENED to you?!'", "Gus is holding an old lollipop stick for luck."],
		"acts": [
			{"name": "Remember the Lollipop", "text": "", "chill": 0},
			{"name": "Say Sorry", "text": "'I'm sorry, Gus. I just missed the excitement.' Gus lowers his towel-cape.", "chill": 25},
			{"name": "Offer a Parade", "text": "'What if we made it a PARADE instead? Together?' Gus's eyes sparkle.", "chill": 25},
			{"name": "Laugh at His Cape", "text": "'Nice towel.' Gus is FURIOUS. 'It's a CAPE!'", "chill": -20},
		],
		"chill_text": "Captain Gus is smiling. Like the old days.",
		"friend_text": "",
		"bonk_text": "",
	},
	"boss": {
		"name": "General Grumblecane", "sprite": "boss", "hp": 180, "atk": 8, "coins": [0, 0],
		"jolly_bonk": 80, "jolly_friend": 120, "patterns": ["hooks", "spiral", "stripes", "canerain"],
		"intro": "GENERAL GRUMBLECANE: 'SO! The new kid finally found me! PREPARE TO BE... HOOKED!'",
		"flavor": ["Grumblecane's stripes are spinning with rage.", "Grumblecane: 'NOBODY REMEMBERS PEPPERMINT DAY!'", "Grumblecane is grumbling. Grumbly-ly.", "Grumblecane's hat is slightly crooked. He fixes it angrily."],
		"acts": [],
		"chill_text": "General Grumblecane... is smiling? Just a little?",
		"friend_text": "",
		"bonk_text": "",
	},
	# ---- v1.2: the Sugar Deep, the Jungle Temple, space
	"seajelly": {
		"name": "Soda Jelly", "sprite": "seajelly", "hp": 40, "atk": 7, "coins": [40, 70],
		"jolly_bonk": 10, "jolly_friend": 14, "patterns": ["rings", "bounce"],
		"intro": "A Soda Jelly floats up, fizzing angrily!",
		"flavor": ["The Soda Jelly glows a soft blue.", "Fizzy bubbles drift up from the Soda Jelly.", "The Soda Jelly wiggles its tentacles. All twelve of them."],
		"acts": [
			{"name": "Float Together", "text": "You float gently next to the jelly. It seems to like the company.", "chill": 35},
			{"name": "Blow Bubbles", "text": "You blow a stream of bubbles. The jelly blows some back! Bubble party!", "chill": 30},
			{"name": "Poke", "text": "You poke the jelly. ZAP! Fizzy sting!", "chill": -15},
		],
		"chill_text": "The Soda Jelly is gently bobbing now.",
		"friend_text": "The Soda Jelly gives you a soft, glowy wave and drifts away.",
		"bonk_text": "The Soda Jelly fizzes flat and floats off.",
	},
	"eel": {
		"name": "Licorice Eel", "sprite": "eel", "hp": 55, "atk": 9, "coins": [60, 100],
		"jolly_bonk": 12, "jolly_friend": 16, "patterns": ["sweep", "homing"],
		"intro": "A Licorice Eel whips out of the kelp! It's LONG!",
		"flavor": ["The Licorice Eel is very long. And very twisty.", "The eel smells like black licorice. Some kids love that.", "The eel tries to look scary. It mostly looks twisty."],
		"acts": [
			{"name": "Compliment Length", "text": "'Wow, you're SO long!' The eel stretches proudly.", "chill": 35},
			{"name": "Untangle", "text": "You help untangle the eel from itself. It's grateful. Embarrassed, but grateful.", "chill": 30},
			{"name": "Say 'Yuck, Licorice'", "text": "You say licorice is yucky. The eel is DEEPLY offended.", "chill": -20},
		],
		"chill_text": "The Licorice Eel has relaxed into a loose spiral.",
		"friend_text": "The Licorice Eel ties itself into a heart shape and swims away.",
		"bonk_text": "The Licorice Eel untwists and zooms back into the kelp.",
	},
	"kraken": {
		"name": "Kraken Jr.", "sprite": "kraken", "hp": 240, "atk": 12, "coins": [800, 1200],
		"jolly_bonk": 70, "jolly_friend": 90, "patterns": ["spiral", "rings", "sweep"],
		"intro": "KRAKEN JR. wakes up and wraps eight gummy tentacles around the treasure! 'MINE! MY SHINY!'",
		"flavor": ["Kraken Jr. hugs the chest tighter.", "Kraken Jr. squirts a cloud of chocolate ink!", "Kraken Jr. is only a baby kraken. A very big baby."],
		"acts": [
			{"name": "Trade a Shiny", "text": "You offer Kraken Jr. a shiny coin. It looks at the coin... then at the chest... hmm.", "chill": 30},
			{"name": "Sing a Sea Shanty", "text": "'YO HO, a gummy we go!' Kraken Jr. sways its tentacles to the beat.", "chill": 30},
			{"name": "Tickle a Tentacle", "text": "You tickle a tentacle. Kraken Jr. giggles... and squeezes the chest even harder.", "chill": 10},
		],
		"chill_text": "Kraken Jr. is humming the sea shanty.",
		"friend_text": "",
		"bonk_text": "",
	},
	"golem": {
		"name": "Gumdrop Golem", "sprite": "golem", "hp": 280, "atk": 13, "coins": [900, 1300],
		"jolly_bonk": 80, "jolly_friend": 100, "patterns": ["stripes", "puff", "homing"],
		"intro": "The GUMDROP GOLEM rumbles to life! 'NONE... SHALL... PASS... without saying please.'",
		"flavor": ["The Gumdrop Golem's eyes glow green.", "Ancient sugar dust falls off the Golem.", "The Golem has been guarding this room for 1,000 years. It's a little bored."],
		"acts": [
			{"name": "Say Please", "text": "'Please may I pass?' The Golem pauses. Nobody has said please in 1,000 years.", "chill": 35},
			{"name": "Dust It Off", "text": "You brush the dust off the Golem's shoulders. It makes a happy grinding noise.", "chill": 30},
			{"name": "Knock Knock Joke", "text": "'Knock knock!' ...The Golem doesn't know what a door is. Confusing.", "chill": 5},
		],
		"chill_text": "The Gumdrop Golem is very calm. Like a rock. Because it is one.",
		"friend_text": "",
		"bonk_text": "",
	},
	"pirate": {
		"name": "Space Pirate", "sprite": "pirate", "hp": 70, "atk": 11, "coins": [120, 200],
		"jolly_bonk": 14, "jolly_friend": 18, "patterns": ["homing", "rain"],
		"intro": "A Space Pirate moonwalks up! 'ARR! Hand over yer sugar, landlubber... er, moonlubber!'",
		"flavor": ["The Space Pirate's eyepatch is on the wrong eye.", "The Space Pirate's parrot is a little robot.", "'Arr' echoes weirdly in a space helmet."],
		"acts": [
			{"name": "Talk Like a Pirate", "text": "'ARR, matey!' The pirate is THRILLED. A fellow pirate!", "chill": 35},
			{"name": "Fix Eyepatch", "text": "You move the eyepatch to the right eye. 'Oh! I can see now!'", "chill": 30},
			{"name": "Walk the Plank", "text": "You tell the pirate to walk the plank. There's no plank. In space. Awkward.", "chill": -10},
		],
		"chill_text": "The Space Pirate is humming a sea... space shanty.",
		"friend_text": "The Space Pirate salutes and moonwalks back to their ship.",
		"bonk_text": "The Space Pirate's jetpack sputters and they float away.",
	},
	"rockbit": {
		"name": "Rock Candy Critter", "sprite": "rockbit", "hp": 80, "atk": 12, "coins": [150, 260],
		"jolly_bonk": 15, "jolly_friend": 20, "patterns": ["bounce", "puff"],
		"intro": "A Rock Candy Critter crunches out of the ground! It guards the crystals!",
		"flavor": ["The Rock Candy Critter sparkles. Crunchy AND pretty.", "The Critter's crystals hum in the starlight.", "It's chewing on a jawbreaker. Show-off."],
		"acts": [
			{"name": "Polish Crystals", "text": "You polish the Critter's crystals. It sparkles extra bright!", "chill": 35},
			{"name": "Share a Jawbreaker", "text": "You share a jawbreaker. CRUNCH. Best friends.", "chill": 30},
			{"name": "Try to Mine It", "text": "You tap it with your pick. It is NOT ore. It is offended.", "chill": -20},
		],
		"chill_text": "The Rock Candy Critter is glittering happily.",
		"friend_text": "The Rock Candy Critter rolls away, sparkling.",
		"bonk_text": "The Rock Candy Critter crumbles into sugar and reforms somewhere else.",
	},
	"cavity": {
		"name": "Captain Cavity", "sprite": "cavity", "hp": 380, "atk": 15, "coins": [0, 0],
		"jolly_bonk": 150, "jolly_friend": 180, "patterns": ["spiral", "homing", "canerain", "rings"],
		"intro": "CAPTAIN CAVITY: 'HAR HAR! The Sugar Reactor is MINE! With all this sugar, I'll give the WHOLE GALAXY cavities!'",
		"flavor": ["Captain Cavity's gold tooth glints.", "The Sugar Reactor hums dangerously.", "Captain Cavity: 'Nobody EVER brushes in space! HAR!'", "Captain Cavity's hook is a giant candy cane."],
		"acts": [
			{"name": "Offer a Toothbrush", "text": "You hold out a toothbrush. Captain Cavity GASPS. 'Is that... minty?'", "chill": 25},
			{"name": "Ask About His Teeth", "text": "'Do your teeth hurt?' The Captain's lip wobbles. 'They ache SO much...'", "chill": 30},
			{"name": "Sing the Brushing Song", "text": "'Brush, brush, brush your teeth...' The Captain hums along without meaning to.", "chill": 20},
		],
		"chill_text": "Captain Cavity is quietly rubbing his sore tooth.",
		"friend_text": "",
		"bonk_text": "",
	},
}

# Which enemies roam on which night.
func night_pool(night_num: int, highway: bool) -> Array:
	if highway:
		return ["donut", "donut", "licorice"]
	var pool := ["gummy"]
	if night_num >= 2:
		pool.append("sour")
	if night_num >= 3:
		pool.append("jelly")
	if night_num >= 4:
		pool.append("licorice")
	if night_num >= 5:
		pool.append("marsh")
	if night_num >= 6:
		pool.append("cloud")
	if night_num >= 7:
		pool.append("jock")
	return pool
