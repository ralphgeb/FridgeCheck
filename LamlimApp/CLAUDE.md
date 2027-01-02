# Lamlim (لملم)

An Arabic tidy-up puzzle game for kids in the Gulf. Tap things in a messy room. Each one flies to a box asking for that kind of thing, or to the 7-space tray. If the tray fills up, you lose.

The genre is like Tidy Room, but the art, name, rooms and items are our own. Ralph approved fictional stars only (no real celebrities or look-alikes).

## Basics
- SwiftUI, iOS 17, right-to-left Arabic. Fonts: Lalezar (titles) and Baloo Bhaijaan 2 (body), both OFL, in `Sources/Fonts`.
- It ships on the old Halo App Store record (`com.ralphgeb.halo`), version 1.0 (first Lamlim release; Halo never shipped). Build numbers continue from Amble: 314 was the first Lamlim build. Last uploaded: 324 (iPad version, landscape only: the room beside a side panel with the tray and baskets at 1.35×, zoom from the whole room to 2.4×; home shows the whole room over a blurred copy); before that 323 (version 1.0: packed rooms with heaps (second boxes for most kinds, 60–110 things, things land in front of what they overlap so heaps come apart in box order), more spots in every room, things 1.4× again, rooms change every level, liwan room, 15 new kinds (soaps to juices), Arabic/English setting, real AdMob rewarded ads (test ads in TestFlight), anonymous analytics, next level built ahead); before that 322 (English version when the phone is in English, new offline-rendered music and effects, fuller levels (48–66 things, smaller at ITEM_SCALE 1.4, more kinds), bubble logo on a majlis cushion, gift as a round button; also the diwan is now the first room, harder start (level 2 has ten kinds), native UIKit pinch zoom, flights start where the thing lies, a thing counts as covered from a clear overlap (6%), power-ups cost 200 coins once the free ones are used (price tag on the button), new home logo; before that 321: Ralph's painted rooms for all nine, lighter text with no heavy shadows, the LAMLIM/لملم title plate, TestFlight-only level picker in settings; coin packs set up in App Store Connect; before that 320: three new rooms, 2 open baskets + a third by ad, 4 tray spaces + more by ad, the rescue screen, coin store, new music, pinch zoom; before that 319: Ralph's painted rooms, TestFlight-only restart in settings; before that 318: only hand-painted items, 17 kinds; one box of six per kind; curated, tilted, overlapping mess; level 1 tutorial then a hard start).
- Numbers use Arabic-Indic digits via `ar(n)` (Latin digits in English).
- English: every piece of text is `t("عربي", "English")` (`Theme.swift`). `Lang.english` comes from the Settings choice (see Language). Rooms have `nameAr/nameEn`, categories `Names.categoryAr/En`. The app name is لملم / Lamlim (`ar.lproj`, `en.lproj` InfoPlist.strings).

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
Ten rooms, all painted by Ralph (`art/sheets/room_<id>.jpg`). Every level is in a different room, in the order `Rooms.order` (`Levels.swift`): liwan, kitchen, diwan, bedroom, bathroom, sister, brother, beach, living, courtyard; then round again, so levels go on for ever (the TestFlight picker shows 100).
- الليوان `liwan` (id 9): Ralph's painting, spots set from his red markup in `art/room_liwan.py` (writes `room_liwan.json`).
- The diwan, bathroom and courtyard paintings were tidied by Ralph (plants and glasses removed); their blocks were edited by hand in `Sources/ArtOut/room_*.json`, which are now newer than `art/rooms.py`: edit the JSON directly, don't regenerate them from `rooms.py`.
- `room_<id>.json` lists `blocks`: furniture boxes `{x0,x1,y0,y1,top}`. A thing is never placed where any of its solid pixels would fall behind a block in front of it (cubbies excepted), so nothing is drawn over furniture. Things must also sit inside the band between the top bar and the tray (`bandTop` 0.15, `bandBottom` 0.77).
- Each room has `cats`, `late` (harder kinds) and `own`: kinds that always come in that room after the tutorial (pyjamas in the kids' rooms, soap in the bathroom, appliances and utensils in the kitchen, socks in the bedroom...).
- A smaller room holds fewer kinds: `Level.make` tries the full number of kinds, then fewer, until the solver can win. Something counts as covering another when it hides at least 6% of it (`Blockers`). `itemScale` is 1.4 (Ralph: not smaller).

## Icon and title
`art/logo_options.py` draws three icon directions (A: the word لملم in white on turquoise with a Sadu band; B: one painted object; C: the word among painted things) and, with `TITLE=1`, the home-screen title `Sources/ArtOut/title.png` in style A. `art/icon.png` is the icon (now A); `tools/make_icon.swift` copies it into the app before each build. Ralph disliked the earlier bubble-letter title and the basket icons.

## iPad
iPhone is portrait only, iPad landscape only (`UISupportedInterfaceOrientations~ipad`, `UIRequiresFullScreen`). `GameScreen` picks `wide` when the screen is wider than tall: the room on one side (filling its height and width; pinch out to the whole room, in to 2.4×) and a 470-point side panel with the tray and baskets scaled 1.2×. Simulator screenshots of a landscape iPad come out sideways: `SIM=<iPad> OUT=screens/ipad ROTATE=270 zsh tools/shots.sh ...` turns them upright.

## App Store listing
`tools/appstore/listing.json` holds the Arabic (ar-SA) and English (en-US, also written to the record's primary en-GB) name, subtitle, description, keywords, promo text, URLs (support page `halopro.xyz/lamlim/`), category (Games › Puzzle, Family), review notes and build. `tools/appstore/asc.py show|apply` writes it through the API; `pages.swift` makes the App Store pages (6 per language, iPhone 1320×2868 and with `--ipad` 2752×2064) from simulator shots. The "Lamlim – App Store listing" workflow runs it (input step: show, pages or apply). It never submits for review. Still done by hand in App Store Connect: App Privacy answers, age rating questionnaire, price (free) and availability, agreements, tax and banking.

## Language
Arabic or English, chosen in Settings (`LanguageRow`; `Lang.set(english:)` stores `lang` in UserDefaults and `LangRoot` rebuilds the app). The first time, phones in an Arab country (`Lang.arabicRegions`) start in Arabic, everywhere else in English. `-lang en|ar` forces it.

## Analytics
`Analytics.swift` sends anonymous events (a random id per install, no names or ads ids) in batches to the `lamlim-stats` Cloudflare Worker (`stats-worker/`, D1 database). Events: first_open, session_start/end, level_start/win/lose, tray_full, rescue, booster, ad_start/ad_done, store_open, purchase, language. Off in the simulator and with `-check`, `-dump`, `-autoplay`, `-noanalytics`; TestFlight copies are flagged as test.
Deploy with the "Lamlim – stats service" workflow (by hand; needs `LAMLIM_STATS_KEY` and a Cloudflare token with D1 rights). The dashboard is `halopro.xyz/lamlim/stats/` (`/lamlim/stats/index.html` at the repo root); its password is LAMLIM_STATS_KEY.

## Money, ads and rescue
- Only 2 baskets start open; the third opens by watching an ad. The tray has 4 open spaces (`Level.trayCap`), and each ad opens one more, up to 7 (`trayMax`).
- When the tray fills, `RescuePanel` ("الصينية امتلت!") offers 3 things back for 900 coins, 1 for an ad, or give up.
- `Ads.swift`: a 5-second stand-in ad (`-noads` skips it). There is no real ad SDK yet: put AdMob behind `Ads.shared.rewarded(placement)` (placements: tray_space, basket, rescue, coins). AdMob app and four rewarded units (one per placement) are in `Ads.swift`; Xcode/TestFlight copies use Google's test unit. Audience 12+ (`Ads.forKids = false`): UMP consent form where required, a "Privacy choices" row in settings, G-rated, non-personalised (`npa`). `app-ads.txt` and `lamlim/privacy/` are at the site root (halopro.xyz).
- `Shop.swift`: StoreKit 2 coin store, 4 consumables `com.ralphgeb.halo.coins500/1200/3500/8000` ($0.99/1.99/4.99/9.99), plus +50 coins for an ad. The products are created in App Store Connect by the "Lamlim – set up the coin packs" workflow (`tools/asc_coins_setup.py`, run by hand with input CREATE). All four are Ready to Submit: send them for review with the next app version (the first IAPs must go with a version), and the Paid Apps Agreement must be active.
- `art/coins.py` draws the coin, the four coin heaps and the ad badge.
- Music and effects are rendered offline by `art/audio.py` (numpy + ffmpeg) into `Sources/Audio`: an 80 s seamless loop at 96 BPM (marimba/kalimba/bells, soft bass, pad, maqsum on darbuka, shaker, reverb; C major then a Hijaz-coloured A minor bridge) and `sfx_*.wav`. `Sound.swift` loads them (the old in-code synth is only a fallback for effects).
- The room can be pinched to zoom (1–1.7×): `ZoomRoom` is a UIScrollView hosting the SwiftUI room, and it reports where the room sits on screen (`pileOrigin`, `pileScale`) so things fly from where they lie.
- Boosters (undo, magnet, extra space): a few free, then `Progress.boosterPrice` (200) coins each; with too few coins the store opens.

## Painted items
Most categories now use hand-painted sheets from Ralph (`art/sheets/*.png`, transparent, a 5×2 grid). `art/painted.py` cuts them using their own transparency, scales each to its real size and replaces the drawn designs in that category (`SHEETS` lists names, sizes, flat ones and logo boxes to paint out: no real brand logos). `render.py` runs it at the end. Video games keep the drawn consoles too; girls' tees are their own kind (`tees`) for the girl's room.
Newer sheets: soaps, candles, pencils, socks, kitchen (appliance), pastries, mugs, bowls, pjgirl/pjboy (the superhero-shield pyjamas are left out), pants, hoodies, teatowels (towel), remotes, utensils, juices.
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
