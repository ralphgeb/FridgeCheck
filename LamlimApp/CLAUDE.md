# Lamlim (لملم)

An Arabic tidy-up puzzle game for kids in the Gulf. Tap things in a messy room. Each one flies to a basket asking for it, or to the brass tray (صينية). If the tray's 7 spaces fill up, you lose.

The genre is like Tidy Room, but the art, name, rooms and items are our own. Ralph approved fictional stars only (no real celebrities or look-alikes).

## Basics
- SwiftUI, iOS 17, right-to-left Arabic. Fonts: Lalezar (titles) and Baloo Bhaijaan 2 (body), both OFL, in `Sources/Fonts`.
- It ships on the old Halo App Store record (`com.ralphgeb.halo`), version 4.1. Build numbers continue from Amble: 314 was the first Lamlim build. Last uploaded: 314.
- Numbers use Arabic-Indic digits via `ar(n)`.

## Files
- `Levels.swift`: rooms, the seeded level generator (every level is checked solvable) and the board rules.
- `Game.swift`: `GameModel` (taps, flights, baskets, boosters, win and lose).
- `GameView.swift`: the game screen. `HomeView.swift`: home. `RoomArt.swift`: room backgrounds drawn in code.
- `Items.swift` and `CustomArt.swift`: the item catalogue (emoji plus hand-drawn Gulf items). `Sticker.swift` turns them into white-outlined stickers.
- `Sound.swift`: all sounds are synthesised (Hijaz plucks, pops), plus haptics. `Store.swift`: progress, coins and boosters.

## Tools (run on the Mac)
- `zsh tools/shots.sh home level7 win lose`: builds and screenshots in the simulator into `screens/`.
- `zsh tools/upload.sh <build>`: archives and uploads to TestFlight.
- `swiftc -O -parse-as-library -o /tmp/lvl Sources/Levels.swift tools/levelcheck.swift && /tmp/lvl 60`: level stats.

## Launch arguments
`-reset`, `-setLevel N`, `-level N`, `-autoplay K`, `-win`, `-lose`.
