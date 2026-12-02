<p align="center"><img src="logo.png" alt="Sprinkleton: the Candy Rumble" width="720"></p>

# Sprinkleton — the Candy Rumble

A kid-friendly 2D candy-city RPG made in Godot 4.7. You're a kid who got off the bus in the
wrong town. Every night at 9 PM the **Candy Rumble** starts. Survive, make friends, and find
out who's behind it.

## Download & play
Grab the latest version from the **[Releases page](https://github.com/Preston123451/Sprinkleton/releases/latest)**,
no install needed:
- **Mac:** download `Sprinkleton-v1.4.0-Mac.zip`, unzip it, then **right-click Sprinkleton > Open** the
  first time (the game isn't signed by Apple, so a normal double-click is blocked once). Mac doesn't
  auto-update yet: grab the new zip from this page when there's an update.
- **Windows:** download `Sprinkleton-v1.4.0-Windows.zip`, unzip it, double-click `Sprinkleton.exe`.
  (If Windows SmartScreen pops up, click *More info* then *Run anyway*. The game just isn't code-signed.)
- **Linux:** download **`install.sh`** from the release and run `sh install.sh`. It adds Sprinkleton
  to your app menu (no sudo). Or use one command:

      curl -fsSL https://raw.githubusercontent.com/Preston123451/Sprinkleton/main/install.sh | sh

  Or download `Sprinkleton-v1.4.0-Linux.tar.gz`, extract it and run `./install.sh`
  (or just run `Sprinkleton.x86_64` without installing). Uninstall: `./install.sh --uninstall`.

### Updates
From v0.6 on, the game **updates itself**. When a new version is out, the title screen shows
"NEW VERSION!" and installs it in a few seconds (press X to skip).
- Your save is never edited by the updater. It's **backed up first** (last 5 kept in a `backups` folder next to
  your save), and the new version is downloaded, size-checked and test-launched before anything is replaced.
  If anything goes wrong, you keep playing the version you had.
- Saves work across versions: a newer game reads older saves, and an older game keeps (doesn't delete) data
  it doesn't understand from a newer one.
- Save folder: Linux `~/.local/share/godot/app_userdata/Sprinkleton`, Windows `%APPDATA%\Godot\app_userdata\Sprinkleton`.
- Coming from v0.5 or earlier? Install v0.6 once by hand (re-run `install.sh` or download the zip). After that it's automatic.

### Run from source
Install [Godot 4.7](https://godotengine.org), then open this folder in Godot and press Play
(or run `./play.sh`).

### Play in a browser, on a phone, or on a Chromebook
**Play now: https://preston123451.github.io/Sprinkleton/** (everything except online multiplayer and auto-updates).
- **iPhone / iPad / Android:** open that link, turn the phone sideways, and play with the
  on-screen D-pad and A / B buttons. For a full-screen app icon that also works offline, tap
  Share → **Add to Home Screen** (Safari). Names are typed in a pop-up box.
  **Tap menus to pick things**, tap to skip talking, drag to scroll, tap the minimap for the big map
  (drag it around, pinch to zoom). Two-finger tap = B, three-finger tap = MENU, and the phone's Back
  button / swipe-back is B too, so you don't leave the game by accident.
  **Settings > Mobile settings** has three control styles (D-pad, **Slide & tap**, **Floating D-pad**),
  and lots more: button see-through, size, height, left-handed, notch space, a RUN button, fade when idle,
  vibration, slide speed, screen detail (Fast / Balanced / Sharpest), keep the screen on, battery saver,
  phone tips and a sound test. The pause menu's "Mobile Settings" goes straight there.
- **No sound on iPhone?** Turn the volume up. The game now plays even in Silent mode (iOS 17 or newer).
- **Chromebook (or any computer, offline):** download [`Sprinkleton.html`](https://preston123451.github.io/Sprinkleton/Sprinkleton.html) (one file), then open it
  from the Files app. Nothing to install.
- Saves stay in that browser. The Home Screen app and the Safari tab keep **separate** saves, so pick one.

Building it: `godot --headless --export-release Web build/web/index.html`, then
`python3 tools/make_single_html.py` for the one-file version. `./play_web.sh` serves it on your Wi-Fi
(it prints the address to type on your phone), and `sh tools/deploy_pages.sh` publishes it to GitHub Pages.

## Controls
| Action | Keys | Touch |
|---|---|---|
| Move | Arrows / WASD | D-pad |
| Talk / OK | Z, Enter, Space | A |
| Back / Run (hold) | X, Shift | B |
| Menu | C, Esc | MENU |
| Kart in / out | F | CAR |
| Map | M  (+ / - to zoom) | MAP (+ / -) |
| Chat / emote (online) | T / Q | — |
Gamepads work too. On a touchscreen the buttons appear as soon as you touch the screen, and vanish when you press a key.

## How it works
- A day is 5 real minutes. Night (9 PM–6 AM) is the Candy Rumble, every night.
- Inside your own house nobody can get you. The Gumdrop Inn works too, for 15 coins.
- Fights are turn-based: BONK (timing bar), CHAT (fill the Chill bar, then CHILL > Befriend),
  SNACK, CHILL. On enemy turns, dodge candy with your gumdrop.
- Befriend vs bonk matters: friends cheer for you later; bonking a lot makes the city nervous
  (prices +25%, some people won't help you), and changes the ending.
- Earn coins at the Fizzy Pop (soda job), buy gear, a house, and a go-kart.
- Kart upgrades all matter: **Gas Tank** to reach the far highway, **Speed Lv 3** to jump the
  canyon, **Armor** to survive candy cannons and rumblers.
- Survive a couple of nights, then collect 4 clues, get the gate pass, and face the final boss.

## After the ending: Life Mode
- You become a citizen and grow up: Kid -> Teen (life day 4) -> Adult (life day 9).
- **School** (Bubblegum Bay, 7 AM-3 PM): Candy Math, Spelling Bee, Gym Dodgeball. 40 Smarts as a Teen = Diploma.
- **Jobs:** Fizzy Pop, Mail carrier (Post Office), Candy Factory, Food delivery and Chef (Gumdrop Grill),
  Taxi driver (Teen+, needs a kart), your own Corner Shop (Adult). Jobs rank up and pay more.
- **Houses:** 6 homes. You live in your nicest one and the others pay rent every morning.
- **Rumble Boss:** after a few days, ring the bell in the Peppermint Plant to start YOUR OWN Candy Rumble.
  Prank the pink buildings at night, dodge Candy Cops, and face Captain Gus. Ring the bell again to stop.

## v0.3: Money, museums & more
- **Gumdrop Bank** (west side): savings with 1.5% daily interest (safe from Sugar Crashes), a **stock market**
  with 5 candy companies and daily news, and **Mr. Bigsby's businesses**: Gumball Machines, Bakery, Arcade,
  Hotel, the Candy Factory, and the Peppermint Theme Park. Businesses pay every morning and can be upgraded.
  Goal: **1,000,000 coins** (wallet + bank).
- **Sugar Speedway** (Bubblegum Bay): bet on 6 candy racers with daily odds, then watch the race.
- **Museums:** Art Museum (8 candy masterpieces), Candy History Museum (dig up fossils with a shovel, donate them,
  and fill the aquarium by fishing), and the **Candy Rumble Museum** (opens after the Rumble) with a golden
  statue of YOU, the hero, plus Grumblecane, Captain Gus, the Wall of Friends and more.
- **Fishing:** get a rod from Finn (after his quest) or Captain Salt; face any water and press Z. 8 fish, sell them.
- **Pet kitten:** after finding Sprinkles, Grandma Fudge offers you a kitten that follows you everywhere.
- **Sticker Book** (35 achievements now), **Daily Requests** from Clerk Kandy at City Hall, **hats** at the Bonk
  Boutique (Menu > Wardrobe), sprinkle-shower weather, a Morning Report, autosave every morning, museum music.

## v0.4: Kart Grand Prix
Talk to **Marshal Checkers** at the Sugar Speedway to drive in real top-down kart races against the six
Speedway racers.
- **3 cups, 3 races each:** Gumdrop Cup (easy), Sprinkle Cup (medium) and Grumble Cup (hard, and after the
  Rumble a certain candy cane races too). Points after every race; top 3 win coins and a trophy for the
  Speedway trophy case.
- **5 tracks:** Gumdrop Loop, Frosting Circuit, Licorice Twist, Chocolate Canyon (sticky puddles) and
  Peppermint Peak.
- **Your kart upgrades matter:** Speed is your top speed, Armor keeps you steady when bumped or hit, and every
  Gas Tank level gives one Sugar Boost per race. No kart yet? Borrow the Rental Rocket.
- **Items from ? boxes:** Sugar Rush, Jawbreaker (rolls ahead and bonks), Taffy Puddle (drop behind you).
  Arrow pads give free boosts.
- **Time Trial** on any track with saved best times and lap records, 3 new stickers, a new Daily Request,
  and its own race music.

| Race controls | Keys |
|---|---|
| Gas / Brake | Up / Down |
| Steer | Left / Right |
| Use item | Z |
| Sugar Boost | X |

## v1.4: phone mini games + auto-update
Phones and tablets only:
- **Touch mini games** (Mobile settings > Touch & feel, OFF by default): play work and fun mini games
  right on the screen. Tap quiz answers, shelves, teeth, swimmers, targets, ingredients and soda flavors;
  drag to dodge in Gym and to move the Candy Factory basket. The D-pad still works too.
- **Auto-update on phones:** the website version now switches to a new version as soon as it's downloaded.
  If you're on the title screen it reloads by itself; mid-game you get a note and it updates next time.

## v1.3: the phone update
Phones and tablets only (the PC version plays the same as before):
- **Tap menus:** tap a row to pick it, tap anywhere to skip talking, drag to scroll, tap battle buttons.
- **Gestures:** two-finger tap = B, three-finger tap = MENU. Big map: drag to look around, pinch to zoom; tap the minimap to open it.
- **Floating D-pad** control style: the D-pad pops up wherever your left thumb lands.
- **New Mobile settings** (sorted into Buttons / Touch & feel / Screen & battery): button height, notch space,
  RUN button, fade when idle, slide speed, vibration, Back button = B, screen detail, keep screen on, phone tips.
- **Faster on phones:** "Balanced" screen detail draws up to 2x the pixels instead of 3x on iPhones (same look,
  much less work), and the game skips drawing people and pickups that are off screen.
- Vibrates a little when you press buttons or get hit (Android, and iPhones on iOS 18).

## v1.2: THE BIGGEST UPDATE YET
- **A bigger map** (360 x 340, up from 260 x 280). New land in the east and the south:
  - **Starfall Heights** (north-east): the Space Center, Space Academy, Cosmo's Rockets, the Observatory, and
    the **Starlight Estate**, the biggest house in town.
  - **Sugar Coast** (east): a beach town on the Soda Sea, with a Dive Shop, a pier, a Lighthouse, Saltwater Taffy,
    an aquarium, and the **Coral Villa** (it has its own pool).
  - **Gummy Jungle** (south): the Jungle Temple, an Explorer Camp, the Banana Hut, and jungle gems to find.
- **Underwater:** buy scuba gear and dive into the **Sugar Deep**: coral reefs, mer-folk, treasure chests, Soda Jellies
  and a sunken galleon with Kraken Jr. inside. Watch your air! Got a submarine? It can dive anywhere, with no time limit.
- **SPACE:** get a **Space License** (25,000), a **spaceship** (250,000) and a **Launch Pass** (500,000), then blast off.
  Fly your rocket to the **Candy Moon** and **Planet Jawbreaker**, where you can mine crystals for big money.
- **New story: THE STAR KID.** After the Candy Rumble a shooting star crashes, with a kid from the Candy Moon inside. Fix
  her star pod (sunken galleon, Jungle Temple, Space Academy), then follow her to space and stop **Captain Cavity**.
- **Much bigger houses:** every home now has real rooms (bedrooms, bathrooms, kitchens, living rooms, game rooms,
  theaters, music rooms, pools) and new furniture you can use: sofas, bubble baths, pianos, fireplaces, pools.
- **A butler in every good house** (Mint Mansion and up): free snacks, they'll bring your car around, a **limo ride to
  anywhere** in town, tips, and saving.
- **Real cars:** cars look like actual cars now. New ones: the Sugar Sedan and the Sprinkle Sports Car. Beat the Candy Rumble
  boss and Gina gives you the **Victory Roadster for FREE**.
- **More settings:** auto-run, minimap size (or off), 12/24-hour clock, battery saver (30 FPS), show FPS, window size,
  sharp pixels, and save-when-you-leave (phones).
- **PC:** the mouse works in menus and dialogs (hover, click, right-click = back, wheel = scroll). F11 = fullscreen,
  F12 = screenshot.
- **Phones:** Slide & tap controls, see-through and resizable buttons, left-handed mode, a sound fix for iPhone, and saving
  when you switch apps.
- 11 new stickers, 7 new enemies, and lots of new people to meet.

## v1.1: Play on your phone, in a browser, or on a Chromebook
- **Web version:** https://preston123451.github.io/Sprinkleton/ runs the whole game in a browser.
- **Touch controls:** on-screen D-pad, A / B, MENU, MAP, CAR and zoom buttons. On wide phones they sit
  beside the game, so nothing covers it. Hints switch to the buttons ("Tap A" instead of "Press Z").
- **Home Screen app:** add it to an iPhone/iPad Home Screen to play full-screen and offline.
- **Chromebook:** one `Sprinkleton.html` file that runs offline from the Files app.

## v1.0: A MUCH bigger world, a new story, and lots more
- **The map is 3x bigger.** New areas: **Gingerbread Village** (south of the lake), **Frosting Fields**
  (a farm with a Farmhand job), the **Chocolate Desert** (dig up daily treasure with a shovel, find the
  oasis), and the snowy **Peppermint Peaks** across the giant canyon bridge (Ski Lodge, frozen pond).
  **More gas stations** everywhere.
- **New story (after the Rumble):** Sourville sends the **Sprinkle Thief** to steal every sprinkle in
  town. Follow the sour footprints, beat Sourville's contests, catch the Thief and face the **Sour King**.
  Then, once you're an adult, **The Melting**: find 5 Frost Crystals and stop **Sir Scorchalot**.
- **Candy Range:** a bubble-gun shooting gallery (pop gummies, avoid sours), a Range Attendant job, and
  **bubble guns** you can use as weapons in battle.
- **Candy Crazy:** a rage room. Smash candy vases, chocolate TVs and lollipop lamps!
- **Character creator:** boy or girl, 5 hairstyles, skin / hair / shirt / pants colors. Change it later at
  the **Sugar Salon** or with a **Magic Mirror** in your house.
- **Rebirth:** the **Fountain of Youth** (50,000-coin house decoration) turns an adult back into a kid.
  You keep everything, get +25 Smarts, earn Smarts 50% faster and +25% job pay for every rebirth.
- **Journal** (Menu > Journal): what to do next, a checklist of everything to find, and hints.
- **Zoomable maps:** + / - zooms the minimap; on the big map (M) arrows scroll and + / - (or Z) zoom.
- **Settings:** music & sound volume, fullscreen, text speed, and key rebinding.
- **Online:** chat (T), emotes (Q), and give coins or items to friends.
- **New homes:** the Gingerbread House and the Snow Globe Cabin. **Mac version!**

## v0.9: Lake Lollipop, boats, house pets & going home
- **Lake Lollipop**, a huge new lake south of Bubblegum Bay (take any bay road south), with islands,
  fishing docks and 4 new lake fish (catch the legendary **Golden Lollipop Carp**!).
- **The Marina:** Captain Coral sells **6 boats** (Rowboat, Canoe, Speedboat, Party Pontoon, Cotton Candy
  Yacht and a Gummy Submarine that finds rare fish). Face the lake from any shore or dock and press Z to set
  sail. **Every boat has a bed** (sleep + save on the water) and a **fish cooler** (sell your catch anywhere).
- **Fisherman job that never closes:** bring Old Man Pike 3+ fish any time, day or night, for better-than-
  market pay and promotions. Fishmonger Flo buys fish too.
- **Lake Houseboat:** a home that floats on the lake, with a bed and its own fish cooler. Buy it at
  Doughnut Homes.
- **House pets** at the Pet Palace: hamster, bunny, kitten, puppy, turtle, parrot and a Gummy Dragon. They
  live in the home you choose (they don't follow you), wander around, and love being petted. Pets make
  homes cozier.
- **Going home:** once you're a millionaire, the Hometown Express at the bus stop takes you back to your
  family (Mom, Dad and your little sib!). The bus brings you back to Sprinkleton any time.
- The city is roomier (buildings moved apart) and **every door has a path** to the road.
- 4 new stickers.

## v0.8: Decorate your home
- **Interior Iris** at Doughnut Homes sells 20 pieces of furniture and decorations: plants, rugs, sofas,
  bookshelves, a study desk, TVs, fridges, an arcade cabinet, an aquarium, a soda fountain, a mini kitchen,
  a gumball machine, a Marshmallow Sculpture, a Giant Gold Trophy, a Mini Gummysaurus and a solid-gold
  Grumblecane statue.
- Inside a home you own, open the Menu and pick **Decorate Home**: move the cursor, press Z to place
  (green = OK, red = not allowed), or pick pieces back up to move them. You can't block your own way.
- Lots of it **does something**: the desk and bookshelf give +1 Smarts a day, the soda fountain heals you
  fully, the mini kitchen cooks a Choco Bar, the candy display and gumball machine give daily treats, the
  arcade cabinet plays at home.
- Every piece makes your home **cozier**, and a cozy home gives you bonus Jolly every morning.
- 2 new stickers. In multiplayer your furniture is your own.

## v0.7: Online multiplayer, save slots & new cars
- **Online multiplayer (up to 4 players).** Title screen > Multiplayer. One player **hosts** a world and
  friends **join** with the host's address.
  - Every player has their own screen; friends show up in the world with their name above them, and as
    named dots on the minimap and the big map (M).
  - **Shared:** story progress, clues, time of day and a brand new **Team Sticker Book** (shows who earned
    each sticker).
  - **Your own:** money, items, kart, smarts, age and job experience. Homes too, but you can ask a friend
    to **share their home** at Doughnut Homes.
  - **Harder:** more rumblers at night, tougher enemies that scale with the team, and friends near a
    fight **jump in** (everyone picks a move, everyone dodges). The final boss has a **second stage:
    MEGA GRUMBLECANE!**
  - To skip the night, everyone has to go to bed.
  - Multiplayer worlds are new saves kept on the host's computer (5 world slots).
  - Same Wi-Fi: join with the address on the host's screen. Over the internet the game tries to open
    the host's router port automatically (UPnP); otherwise forward **UDP port 24565** or use a free app like
    Tailscale or ZeroTier. Everyone needs the same version (the auto-updater handles that).
- **5 save slots** for single player (your old save is copied into Slot 1).
- **New cars** at Gina's garage ("Car Dealership"): Gumdrop Jeep, Licorice Racer, Taffy Truck,
  Cotton Candy Limo and the hovering **Sugar Saucer** (after the Rumble). Your upgrades work in every car.
- **Jobs pay 60% more** (and promotions are worth more), and **gas is half price**.

## v0.5: Jobs, nature trails & more
- **Gumdrop Woods** (east of Bubblegum Bay, drive down the bay road): a forest full of winding trails.
  - **Ranger Station** with Ranger Rosie, plus a **Trail Passport** with 6 stamp posts: Berry Patch, Mushroom Grove,
    Lollipop Lookout (with a telescope), Soda Falls (make a wish!), Campfire Clearing (roast marshmallows to
    heal, hear campfire stories) and the Ancient Gumdrop Tree.
  - Bunnies and squirrels you can pet, birds, berry bushes that regrow daily, fishing at the falls pond,
    fireflies at night, its own calm music, and a north trail up to the Sugar Flats.
- **New paths:** a riverside greenway across the whole city and trail signs everywhere.
- **9 new jobs** (16 in all). Check the **Job Board** in City Hall:
  Paper Route (Sprinkle Times), Gardener, Dog Walker (Biscuit follows you!), Library Helper (book sorting,
  makes you smarter), Dentist Helper (brush away Sugar Bugs at the Smile Clinic), Park Ranger (Trail Patrol),
  Lifeguard (Teen+), Ice Cream Truck (Teen+, needs a kart) and Crystal Miner (Teen+).
- **Gas lasts about 2.5x longer.**
- 4 new stickers (35 total), new Daily Requests, new items (Gumberries, Toasty Marshmallows), TV news.

## Developer notes
- All art, music, and sound are generated in code (`scripts/art.gd`, `scripts/sfx.gd`).
- The logo and app icon are generated too: `python3 tools/make_logo.py` (needs Pillow) rewrites `logo.png` and `icon.png`.
- Automated tests: `godot --headless --path . -- --autotest` (also `--boss`, `--map`, `--life`, `--hero`, `--v3`, `--gp`, `--jobs`, `--cars`, `--decor`, `--lake`, `--settings`, `--v1`, `--savecompat`, `--touch`, `--v12`;
  multiplayer: run `-- --autotest --mp-host --mp-port=24611` and `-- --autotest --mp-join=127.0.0.1 --mp-port=24611` together;
  `--gpsim` prints a Grand Prix balance sweep).
  Tests use their own TEST_ONLY save file and never touch the real save.
