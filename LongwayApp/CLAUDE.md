# Amble (LongwayApp/)

Shown to people as **Amble** (renamed from Longway; the folder, Xcode target and scheme are still called Longway).

Walk the long way, still arrive on time. Works worldwide wherever there are public timetables. SwiftUI, iOS 17+, iPhone (incl. the foldable iPhone Duo).
Owner: Ralph. Lives in the FridgeCheck repo on branch `claude/loving-carson-pfwq6a` (also the default branch).

- **App Store**: reuses the old FridgeCheck → Halo → Numuu → Chris record, bundle `com.ralphgeb.halo`, version 4.0,
  build numbers 300 + run number (`.github/workflows/longway-testflight.yml`, manual run).
- **Project**: XcodeGen `project.yml` (never commit the .xcodeproj). Google Maps SDK via SPM.
- **Google Maps key**: never in git. Locally `Config/Secrets.xcconfig` (`GMS_API_KEY = …`, made from
  `Config/GoogleMapsKey.txt`, both git-ignored); in CI from the `GMS_API_KEY` secret. Without a key the app draws its own map.
  Map loads on iOS are free and unlimited; don't add Places/Routes/Street View (paid).
- **Routing**: Transitous (`Transit.swift`, api.transitous.org, free, open data, worldwide; walking routes along streets too).
  It allows only ~3 requests at once (429 beyond that), so `Transit.Gate` keeps 2 in flight and retries when busy.
  `Planner.swift` samples hop-on points along the walking route (0–90 %, then squeezes past the best one) and asks for the
  latest transport that still arrives on time; it rejects plans that walk past the boarding station and back.
  `Plan.summary` names every ride in order, the same as the map and the step list. Car time is an estimate.
  Address search uses Apple's MKLocalSearchCompleter (free), biased to where you are.
- **Look**: warm cream pages, rounded type everywhere, "chunky" cards and buttons (flat fill, 2 pt border, solid edge below that
  presses down: `.chunky()`, `ChunkyButtonStyle` in `Support.swift`), flat orange `Theme.walk` for anything on foot.
  Mascot **Pip** (`Pip.swift`): a fox simplified to one soft bean shape (two ears, cream mask, small dark eyes, tail),
  three oranges + cream, no outlines; moods happy/cheer/walking/sleepy. Ralph found the detailed fox tacky and the round
  orange "too many eyes"; keep Pip this simple. Preview without the app: `tools/pip_preview.swift` (command inside).
  Welcome picture is `HillScene` (Art.swift); Ralph didn't like the footsteps there.
- **Map**: walks are a plain orange line with a thin white edge (no glow). While walking the map follows you close up
  (zoom 17, heading up, tilted); moving the map pauses it and shows "Follow me". `-demoFollow` starts a real walk to test it.
  Route bars (`JourneyStrip`) are labelled pieces of the trip, no empty grey track.
  Landmark drawings in `Landmarks.swift`. Inspired by health apps like Gentler Streak, never copied.
- **Layout** (`Root.swift`, same rule as Jero and Scout): phone = floating pill tab bar; window that isn't phone-shaped
  (h/w < 1.7) or ≥ 640 pt wide = iPhone Duo → tabs in a rail on the right (inside the closed Duo's camera strip when iOS
  reserves one, trailing inset > 40). Plan tab: map + panel side by side when the page is ≥ 760 pt wide.
- **Screenshots**: `.github/workflows/longway.yml` builds on GitHub's macos-26 runner on every push to LongwayApp/ and commits
  `LongwayApp/screens/` (phone + the Duo's three shapes via `-duo outside|portrait|landscape`, which hosts the app at the Duo's
  point sizes inside an iPhone simulator). Locally on the Mac: `tools/shots.sh [names]`.
  Launch arguments: `-demo`, `-demoForm`, `-demoLive`, `-demoPlanning`, `-demoWalks`, `-tab N`, `-scrollResult`,
  `-scrollProgress`, `-liveTest [minutes]` (real journey; add `-liveCity paris|nyc|tokyo|berlin`), `-intro N` (welcome page N), `-demoSearch`.
- **Upload from the Mac**: `tools/upload.sh <build>` (last uploaded: 313). Team 6VSC2LH9Q7.
- Icon: drawn by `tools/make_icon.swift` (white walking figure on the sunset gradient) before every build; the PNG is git-ignored.
- First launch shows `Welcome.swift` (landing + pace, step goal, location). Search opens full screen (`SearchSheet`), so the keyboard never hides it.
- Results always list the quickest way last (`AppModel.choices`), and every walk is redrawn along streets (`Planner.streetPaths`).
