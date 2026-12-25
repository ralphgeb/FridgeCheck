# Numuu: Small investor (نُمُوّ: المستثمر الصغير)

Learn to invest with pretend money. An iPhone and iPad app for 12 to 16 year olds, in English and Arabic.

Think "Duolingo for investing" with a teen-bank look:

- **Learn**: 8 chapters, 32 three-minute lessons (cards, pictures, quizzes, true or false), a winding path,
  and homework at the end of each chapter that happens in the market over a few mornings.
- **Market**: 10 made-up companies, the Numuu 10 Index and Safe Saver. A new market day starts every
  morning at 6:00 with news that explains each big move. Prices come from a fixed-seed engine, so every
  phone (and a whole class) sees the same market.
- **Portfolio**: N$10,000 of practice money, more earned by finishing chapters and homework, a value
  chart against the index, an allocation donut, and a journal of every trade with its reason.
- **Today**: the morning brief, your biggest mover, a daily up-or-down prediction, a daily review quiz,
  homework progress, and results coming tomorrow.
- **Me**: levels (Rookie to Mogul), XP, streaks with freezes, 18 badges, 8 trophies, stats, and classes
  (the start of Numuu for schools; `NAMI-DEMO` opens a sample class).
- **Settings**: language, theme, daily goal, morning notification time, haptics, notes for parents, start over.

No real money, no accounts, no ads. Everything stays on the device.

## Building

`xcodegen generate`, then open `Nami.xcodeproj`. CI (`.github/workflows/nami.yml`) builds it, takes
screenshots in `screens/`, and publishes a simulator build to Appetize.

Launch arguments for screenshots: `-namiDemo` (a six-week-old sample account), `-namiLang en|ar`,
`-namiTab 0…4`, `-namiOnboarding <page>`, `-namiCompany PXL`, `-namiLesson 2.3 -namiCard 1`.

## Where things are

- `Sources/Market`: companies, the price engine, news stories.
- `Sources/Learn`: lesson model and the curriculum (`Curriculum1.swift`, `Curriculum2.swift`).
- `Sources/Model`: saved state, the ledger, badges and levels, notifications, demo data.
- `Sources/Features`: one folder per tab, plus onboarding, settings and classroom.
- `Sources/Design`: colours, components, charts, lesson drawings.

The project, folder and launch arguments keep the working name
"Nami"; everything a user sees says Numuu. The icon is drawn by `tools/make_icon.py`: two solid
"u"s side by side, like two front teeth.
The bundle id is `com.ralphgeb.halo`: Numuu reuses Halo's App Store Connect record (Halo itself is
archived in `.archive/halo`). Numuu builds are version 2.0, numbered from 101, so they come after
Halo's 1.0 builds.

## TestFlight

`.github/workflows/numuu-testflight.yml` (run it from the Actions tab) archives, signs and uploads
the build to the existing record. It uses
the same `ASC_*` and `APPLE_TEAM_ID` secrets as Halo did.
