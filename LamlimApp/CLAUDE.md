# Lamlim (لملم)

An Arabic tidy-up puzzle game for kids in the Gulf. Tap things in a messy room. Each one flies to a box asking for that kind of thing, or to the 7-space tray. If the tray fills up, you lose.

The genre is like Tidy Room, but the art, name, rooms and items are our own. Ralph approved fictional stars only (no real celebrities or look-alikes).

## Basics
- SwiftUI, iOS 17, right-to-left Arabic. Fonts: Lalezar (titles) and Baloo Bhaijaan 2 (body), both OFL, in `Sources/Fonts`.
- It ships on the old Halo App Store record (`com.ralphgeb.halo`), version 4.1. Build numbers continue from Amble: 314 was the first Lamlim build. Last uploaded: 316 (real-proportion rooms and items).
- Numbers use Arabic-Indic digits via `ar(n)`.

## How it looks
Rooms and items are drawn as tilted 3D (isometric) vector art in Python (`art/`), rendered to images in `Sources/ArtOut`.
Everything is in real centimetres: rooms draw at `ZOOM` points per cm (`art/rooms.py`), items are scaled to their real size (`SIZE` in `art/render.py`) and shown at `GameModel.itemScale` (1.3) times life size. Outlines are thin (about 1.2 points) everywhere.
- `art/iso.py`: the drawing toolkit (boxes, cylinders, flat pictures on walls and floors, dark outlines).
- `art/items.py` and `art/items_soft.py`: every item. Each category has 4–5 different designs. `python3 art/render.py` renders them and writes `items.json` (size and resting point of each).
- `art/rooms.py`: each room picture plus the surfaces items can rest on (`room_<id>.json`). `python3 art/rooms.py`.
Needs `pip install resvg-py pillow`. Run the renderers in the cloud container, commit the images; the Mac only builds.

## Files
- `Levels.swift`: rooms (and which categories each uses), the seeded level generator that scatters items over surfaces, the board rules.
- `ArtStore.swift`: loads pictures, and the pixel masks used so taps hit exactly what you see; Arabic category names.
- `Game.swift`: `GameModel` (taps, flights, boxes, boosters, win and lose).
- `GameView.swift`: the game screen (sideways-panning room, boxes, tray). `HomeView.swift`: home.
- `Sound.swift`: synthesised sounds and haptics. `Store.swift`: progress, coins and boosters.

## Tools (run on the Mac)
- `zsh tools/shots.sh home level7 win lose`: builds and screenshots in the simulator into `screens/`.
- `zsh tools/upload.sh <build>`: archives and uploads to TestFlight.

## Launch arguments
`-reset`, `-setLevel N`, `-level N`, `-autoplay K`, `-win`, `-lose`.
