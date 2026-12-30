# Spelloop

A word search game for iPhone and iPad (SwiftUI, iOS 17+) that uses UK school spelling lists, Years 1 to 11. Drag across a word to draw a 3D loop round it, and it is crossed off the list. After each puzzle, three of the words are spelt from memory.

- **30 levels in 6 worlds**, each with a timer and three stars. The third level of each world hides the vowels. The fifth reads the words aloud instead of showing them.
- **Progress:** week-by-week trend, struggling words with the mistakes made, words mastered, spelling patterns, and plain-English findings. Struggling words come up more often.
- **Practice rounds** with no timer, from the struggling words or from a list a parent types in.
- **Parent area:** school year, school list, timer, sounds, letter case, a text report to share. Parent code **2222**, as in Spelling Check.

Everything is saved on the device in `Application Support/Spelloop/progress.json`. The word lists are the ones Spelling Check uses, read from <https://smftech.co.uk/spelling/words.json> and bundled as `Spelloop/Words.json`. Words under 3 or over 14 letters are left out.

Why it works this way: [docs/RESEARCH.md](docs/RESEARCH.md). Artwork prompts: [design/CHATGPT-ART-PROMPTS.md](design/CHATGPT-ART-PROMPTS.md).

Website pages: [website/](website/README.md).

## Build

```bash
xcodegen generate      # only after changing project.yml or adding files
xcodebuild -project Spelloop.xcodeproj -scheme Spelloop -destination 'generic/platform=iOS Simulator' -derivedDataPath ~/Library/Developer/Xcode/DerivedData/Spelloop-smf build
swift test --parallel  # game logic only, no simulator needed
```

Optional: `scripts/import_speech.sh /path/to/spelling` copies in Spelling Check's recorded words. They are not in git because this repository is public. Without them, the phone's British voice reads the words.

Debug builds: `SMF_NO_SPLASH=1` skips the splash, `SPELLOOP_SEED=1` fills in made-up progress, and `SPELLOOP_SCREEN` opens `game`, `listen`, `galaxy`, `memory`, `results` or `progress`. GitHub Actions builds the app and takes these screenshots on every push.

## First TestFlight build (on the Mac)

`asc.py` is in the `smf-appstore` plugin. Run it from this folder.

1. `scripts/import_speech.sh /path/to/spelling`, so the build has the recorded words.
2. `asc.py setup` registers the bundle ID and makes the signing profile.
3. In App Store Connect: Apps, +, New App. iOS, name Spelloop, English (U.K.), bundle ID `com.samforster.spelloop`, SKU `spelloop-ios`, Full Access.
4. `asc.py build`, then `asc.py wait`, then `asc.py testflight`.
5. Open Apple's invitation email on the iPhone and tap View in TestFlight.

Use these separate steps the first time. `asc.py beta` runs the App Store preflight first, and that fails until the website pages and all the screenshots exist. TestFlight does not need them.

Bundle ID `com.samforster.spelloop`, team 42JXJKB678.
