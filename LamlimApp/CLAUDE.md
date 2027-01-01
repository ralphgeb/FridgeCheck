# Lamlim (لملم)

An Arabic tidy-up puzzle game for kids in the Gulf. Tap things in a messy room. Each one flies to a box asking for that kind of thing, or to the 7-space tray. If the tray fills up, you lose.

The genre is like Tidy Room, but the art, name, rooms and items are our own. Ralph approved fictional stars only (no real celebrities or look-alikes).

## Basics
- SwiftUI, iOS 17, right-to-left Arabic. Fonts: Lalezar (titles) and Baloo Bhaijaan 2 (body), both OFL, in `Sources/Fonts`.
- It ships on the old Halo App Store record (`com.ralphgeb.halo`), version 4.1. Build numbers continue from Amble: 314 was the first Lamlim build. Last uploaded: 322 (English version when the phone is in English, new offline-rendered music and effects, fuller levels (48–66 things, smaller at ITEM_SCALE 1.4, more kinds), bubble logo on a majlis cushion, gift as a round button; also the diwan is now the first room, harder start (level 2 has ten kinds), native UIKit pinch zoom, flights start where the thing lies, a thing counts as covered from a clear overlap (6%), power-ups cost 200 coins once the free ones are used (price tag on the button), new home logo; before that 321: Ralph's painted rooms for all nine, lighter text with no heavy shadows, the LAMLIM/لملم title plate, TestFlight-only level picker in settings; coin packs set up in App Store Connect; before that 320: three new rooms, 2 open baskets + a third by ad, 4 tray spaces + more by ad, the rescue screen, coin store, new music, pinch zoom; before that 319: Ralph's painted rooms, TestFlight-only restart in settings; before that 318: only hand-painted items, 17 kinds; one box of six per kind; curated, tilted, overlapping mess; level 1 tutorial then a hard start).
- Numbers use Arabic-Indic digits via `ar(n)` (Latin digits in English).
- English: every piece of text is `t("عربي", "English")` (`Theme.swift`). `Lang.english` is true when the phone's first language is English; Arabic is the original and the default. Rooms have `nameAr/nameEn`, categories `Names.categoryAr/En`. The app name is لملم / Lamlim (`ar.lproj`, `en.lproj` InfoPlist.strings).

## How it looks
Rooms and items are drawn as tilted 3D (isometric) vector art in Python (`art/`), rendered to images in `Sources/ArtOut`.
Everything is in real centimetres: rooms draw at `ZOOM` points per cm (`art/rooms.py`). Items are scaled to their real size (`SIZE` in `art/render.py`, never under 10.5 cm so they stay tappable) and shown `ITEM_SCALE` (1.6) times larger than life, like toys in a doll's house. Outlines are thin (about 1.2 points) everywhere.
- `art/iso.py`: the drawing toolkit (boxes, cylinders, flat pictures on walls and floors, dark outlines).
- `art/catalog.py`: every item the game uses: 22 kinds, about 10 designs each, all lined up with the room's walls (never at odd angles). The game mirrors some of them so they line up with the other wall. It reuses drawing helpers from `art/items.py` and `art/items_soft.py`. `python3 art/render.py` renders them and writes `items.json` (size, resting point, and `th`, how thick the flat soft things are, so others can be piled on them).
- `art/rooms.py`: the rooms (المجلس living room, the boy's room, the girl's room) plus their spots (`room_<id>.json`). A spot is a strip on a surface where things get left, lined up with one wall, with an optional size limit (cubbies) or "small things only" (sofa arms, stools). Spots must be where nothing stands in front of them, and inside the band between the top bar and the tray. `python3 art/rooms.py [ids]`.
- `art/ui.py`: the three woven baskets (with a Sadu cloth over the rim) the boxes are drawn as.
Needs `pip install resvg-py pillow`. Run the renderers in the cloud container, commit the images; the Mac only builds.

## How a level is made (`Levels.swift`)
Boxes first (a few kinds, more boxes as levels go on), then the items, placed like a set dresser, not tipped out of a bag:
every thing goes to the most open place across all spots (best of 28 random tries, weighted by spot area), just touching its neighbours, so every surface gets a few.
Then the top layer (things for the first boxes): one small thing resting on one bigger flat thing (`th` > 0), or tucked partly behind a neighbour. Never more than two high. Things that don't fit are left out and the boxes ask only for what's there.
`Blockers` works out what lies over what from the pictures' pixels: you can only pick something with nothing lying over it (tapping a buried thing shows "فيه شي فوقه" and a sad face). Every level is played through by `Solver` when it is made, and re-rolled if it can't be won without boosters. Check with the `-check 1 -to 80` launch arguments (prints which levels are won).

## Rooms
Nine rooms, five levels each, then they repeat: الديوانية `diwan` 1–5 (floor jalsa, dallah, brass tray; first so the game opens with an Arabic room), living 6–10, brother 11–15, sister 16–20 (all nine are painted by Ralph, `art/sheets/room_<id>.jpg`; the glasses in his diwan painting were painted out), المطبخ `kitchen` 21–25 (zellige, fridge, counter, table and stools), الحوش `courtyard` 26–30 (fountain, palm, Sadu rug, bougainvillea). Then غرفة النوم `bedroom` 31–35 (carved double bed, mandoos), البحر `beach` 36–40 (sea all round, lifeguard tower, umbrella, sandcastle), الحمّام `bathroom` 41–45 (zellige, bubble bath, double vanity, toilet).
`room_<id>.json` also lists `blocks`: furniture boxes `{x0,x1,y0,y1,top}`. A thing whose picture would sit mostly behind or under a block is never placed there (cubbies excepted). Split furniture into a seat-height block and a taller back block so things on seats count as visible.
A smaller room holds fewer kinds: `Level.make` tries the full number of kinds (24 seeds), then one fewer (16 seeds each), and so on, up to seven fewer, until the solver can win. Something counts as covering another when it hides at least 6% of it (`Blockers`).

## Money, ads and rescue
- Only 2 baskets start open; the third opens by watching an ad. The tray has 4 open spaces (`Level.trayCap`), and each ad opens one more, up to 7 (`trayMax`).
- When the tray fills, `RescuePanel` ("الصينية امتلت!") offers 3 things back for 900 coins, 1 for an ad, or give up.
- `Ads.swift`: a 5-second stand-in ad (`-noads` skips it). There is no real ad SDK yet: put AdMob behind `Ads.shared.rewarded`.
- `Shop.swift`: StoreKit 2 coin store, 4 consumables `com.ralphgeb.halo.coins500/1200/3500/8000` ($0.99/1.99/4.99/9.99), plus +50 coins for an ad. The products are created in App Store Connect by the "Lamlim – set up the coin packs" workflow (`tools/asc_coins_setup.py`, run by hand with input CREATE). All four are Ready to Submit: send them for review with the next app version (the first IAPs must go with a version), and the Paid Apps Agreement must be active.
- `art/coins.py` draws the coin, the four coin heaps and the ad badge.
- Music and effects are rendered offline by `art/audio.py` (numpy + ffmpeg) into `Sources/Audio`: an 80 s seamless loop at 96 BPM (marimba/kalimba/bells, soft bass, pad, maqsum on darbuka, shaker, reverb; C major then a Hijaz-coloured A minor bridge) and `sfx_*.wav`. `Sound.swift` loads them (the old in-code synth is only a fallback for effects).
- The room can be pinched to zoom (1–1.7×): `ZoomRoom` is a UIScrollView hosting the SwiftUI room, and it reports where the room sits on screen (`pileOrigin`, `pileScale`) so things fly from where they lie.
- Boosters (undo, magnet, extra space): a few free, then `Progress.boosterPrice` (200) coins each; with too few coins the store opens.

## Painted items
Most categories now use hand-painted sheets from Ralph (`art/sheets/*.png`, transparent, a 5×2 grid). `art/painted.py` cuts them using their own transparency, scales each to its real size and replaces the drawn designs in that category (`SHEETS` lists names, sizes, flat ones and logo boxes to paint out: no real brand logos). `render.py` runs it at the end. Video games keep the drawn consoles too; girls' tees are their own kind (`tees`) for the girl's room.
Later kinds (sheets `bottles`, `beach` (its palm is left out: a `None` entry skips a design), `food`, `cleaning`, `icecream`) are each room's `late` list in `Levels.swift`: they replace ordinary kinds as the game gets harder, one from level 16, two from 31, three from 46, plus one more on each room's hard level.

## Files
- `Levels.swift`: rooms (and which categories each uses), the seeded level generator that scatters items over surfaces, the board rules.
- `ArtStore.swift`: loads pictures, and the pixel masks used so taps hit exactly what you see; Arabic category names.
- `Game.swift`: `GameModel` (taps, flights, boxes, boosters, win and lose).
- `GameView.swift`: the game screen (sideways-panning room, boxes, tray). `HomeView.swift`: home.
- `Sound.swift`: synthesised sounds and haptics. `Store.swift`: progress, coins and boosters.

## Tools (run on the Mac)
- `zsh tools/shots.sh home level7 win lose`: builds and screenshots in the simulator into `screens/` (any `levelN` works).
- `swift tools/sheet.swift out.jpg 4 a.png b.png ...`: tiles screenshots into one sheet.
- `zsh tools/upload.sh <build>`: archives and uploads to TestFlight (needs the Mac's keychain unlocked). If it fails with "Failed to Use Accounts", run the "Lamlim – upload to TestFlight" workflow instead (input: build number); it signs with the App Store Connect API key from the repo secrets.

## Launch arguments
`-reset`, `-setLevel N`, `-level N`, `-autoplay K`, `-win`, `-lose`, `-blocked` (tap something buried), `-check A -to B` (play levels A to B without the screen and print the results), `-dump A -to B` (print layouts), `-store`, `-ad`, `-unlock`, `-noads`, `-zoom N`, `-settings`, `-pause`, `-lang en|ar`, `-slowfly` (flights take 3 s, to check their path).
The "Lamlim – screenshots of every level" workflow builds in CI, photographs levels 1–30 and the store/rescue screens, and commits contact sheets to `LamlimApp/screens/ci/` (run it by hand, or push a change to `tools/shots-ci.txt`).
