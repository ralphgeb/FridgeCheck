# Amble (LongwayApp/)

Shown to people as **Amble** (renamed from Longway; the folder, Xcode target and scheme are still called Longway).

Walk the long way, still arrive on time. London only. SwiftUI, iOS 17+, iPhone (incl. the foldable iPhone Duo).
Owner: Ralph. Lives in the FridgeCheck repo on branch `claude/loving-carson-pfwq6a` (also the default branch).

- **App Store**: reuses the old FridgeCheck → Halo → Numuu → Chris record, bundle `com.ralphgeb.halo`, version 4.0,
  build numbers 300 + run number (`.github/workflows/longway-testflight.yml`, manual run).
- **Project**: XcodeGen `project.yml` (never commit the .xcodeproj). Google Maps SDK via SPM.
- **Google Maps key**: never in git. Locally `Config/Secrets.xcconfig` (`GMS_API_KEY = …`, made from
  `Config/GoogleMapsKey.txt`, both git-ignored); in CI from the `GMS_API_KEY` secret. Without a key the app draws its own map.
  Map loads on iOS are free and unlimited; don't add Places/Routes/Street View (paid).
- **Routing**: TfL Journey Planner (free, no key at low volume). `Planner.swift` samples hop-on points along the walking route
  (0–90 %, then squeezes past the best one) and asks TfL for the latest transport that still arrives on time.
  Car time is an estimate (TfL has no car routing). Address search uses Apple's MKLocalSearchCompleter (free).
- **Look**: soft warm-grey pages, white 30 pt cards, big rounded numbers, sunset gradient (`Theme.sunset`) for actions,
  vermilion `Theme.walk` for anything on foot. No mascot (Ralph found the fox tacky): pictures are footsteps and a walking figure (`Art.swift`: `Walker`, `FootTrail`).
  Landmark drawings in `Landmarks.swift`. Inspired by health apps like Gentler Streak, never copied.
- **Layout** (`Root.swift`, same rule as Jero and Scout): phone = floating pill tab bar; window that isn't phone-shaped
  (h/w < 1.7) or ≥ 640 pt wide = iPhone Duo → tabs in a rail on the right (inside the closed Duo's camera strip when iOS
  reserves one, trailing inset > 40). Plan tab: map + panel side by side when the page is ≥ 760 pt wide.
- **Screenshots**: `.github/workflows/longway.yml` builds on GitHub's macos-26 runner on every push to LongwayApp/ and commits
  `LongwayApp/screens/` (phone + the Duo's three shapes via `-duo outside|portrait|landscape`, which hosts the app at the Duo's
  point sizes inside an iPhone simulator). Locally on the Mac: `tools/shots.sh [names]`.
  Launch arguments: `-demo`, `-demoForm`, `-demoLive`, `-demoPlanning`, `-demoWalks`, `-tab N`, `-scrollResult`,
  `-scrollProgress`, `-liveTest [minutes]` (real TfL journey), `-intro N` (welcome page N), `-demoSearch`.
- **Upload from the Mac**: `tools/upload.sh <build>` (last uploaded: 311). Team 6VSC2LH9Q7.
- Icon: drawn by `tools/make_icon.swift` (white walking figure on the sunset gradient) before every build; the PNG is git-ignored.
- First launch shows `Welcome.swift` (landing + pace, step goal, location). Search opens full screen (`SearchSheet`), so the keyboard never hides it.
- Results always list the quickest way last (`AppModel.choices`), and every walk is redrawn along streets (`Planner.streetPaths`).
