# SwiftUI Animations 🎲🌪️

[![License: PolyForm Noncommercial 1.0.0](https://img.shields.io/badge/license-PolyForm%20Noncommercial%201.0.0-orange)](LICENSE.md) ![iOS 17+](https://img.shields.io/badge/iOS-17%2B-blue) ![SwiftUI](https://img.shields.io/badge/SwiftUI-Canvas-purple)

Satisfying animations made **100% in SwiftUI code**. No videos, no images, no 3D engine. Just `TimelineView`, `Canvas` and a bit of math.

Every animation here was shown in a TikTok video. Each one is a single Swift file: drop it into any iOS 17+ project and run it.

Made by the developer of **[Randomaker](https://apps.apple.com/lv/app/randomaker/id6811426551)**, 12 random generators in one iPhone app.

---

## Animations

| # | Animation | File | What it shows |
|---|-----------|------|---------------|
| 1 | 🌪️ **Rainbow Tornado** | [`RainbowTornado/RainbowTornadoView.swift`](RainbowTornado/RainbowTornadoView.swift) | 1,800 glowing particles in a swaying funnel, plus 3D dice tumbling around it |
| 2 | 🎲 **Dice Explosion** | [`DiceExplosion/DiceExplosionView.swift`](DiceExplosion/DiceExplosionView.swift) | 50 3D dice explode, bounce on a table, settle on a face and add up to a total. Want chaos? `DiceExplosionView(diceCount: 200)` |
| 3 | 📟 **Retro Displays** | [`RetroDisplays/RetroDisplaysView.swift`](RetroDisplays/RetroDisplaysView.swift) | Three monochrome screens that react to taps: a green pixel LCD that rolls a die, an amber LED board that picks a number, a green CRT terminal that runs a command on every tap. Swipe between them in `RetroDisplaysGallery` |
| 4 | ⛈️ **Storm Sky** | [`StormSky/StormSkyView.swift`](StormSky/StormSkyView.swift) | Grey thunderstorm with drifting clouds and rain. Tap anywhere and 1 to 3 random lightning bolts strike, light up the clouds and fade out |
| 5 | 🎃 **Haunted House** | [`HauntedHouse/HauntedHouseView.swift`](HauntedHouse/HauntedHouseView.swift) | Stormy night, full moon, bats and fog. Tap and a random window of the apartment block opens with one of 6 monsters inside (ghost, pumpkin, skull, horned shadow, zombie, black cat) |
| 6 | 📊 **Galton Board** | [`GaltonBoard/GaltonBoardView.swift`](GaltonBoard/GaltonBoardView.swift) | Tap to drop 150 balls through 12 rows of pegs. Every bounce is a random 50/50, yet the bins always fill into the same bell curve |
| 7 | 🎰 **Slot Machine** | [`SlotMachine/SlotMachineView.swift`](SlotMachine/SlotMachineView.swift) | Retro slot machine with chasing bulbs and a lever. Tap to spin, the reels stop one by one. Near misses tease you, a jackpot makes it rain coins |
| 8 | 🪟 **Cracked Glass** | [`CrackedGlass/CrackedGlassView.swift`](CrackedGlass/CrackedGlassView.swift) | Every tap cracks the screen with a random spider-web crack. Tap too many times and the glass shatters and falls off |
| 9 | 🪙 **Decision Coin** | [`DecisionCoin/DecisionCoinView.swift`](DecisionCoin/DecisionCoinView.swift) | A 3D coin with your two options on it, like `DecisionCoinView(sideA: "PIZZA", sideB: "SUSHI")`. Tap to flip, the side that lands up wins the argument |
| 10 | ❄️ **Snowflakes** | [`Snowflakes/SnowflakeView.swift`](Snowflakes/SnowflakeView.swift) | Winter night. Tap and a brand new snowflake grows under your finger: 6 identical arms, but a random design every time. Then it drifts down and melts into the snow |
| 11 | 🔦 **Sky Beam** | [`SkyBeam/SkyBeamView.swift`](SkyBeam/SkyBeamView.swift) | Snowy forest at night from above. Touch and a beam of light hits from the sky, drag and it follows your finger while the tree shadows swing away from it |
| 12 | 🎄 **Advent Calendar** | [`AdventCalendar/AdventCalendarView.swift`](AdventCalendar/AdventCalendarView.swift) | 24 doors with shuffled numbers and a twinkling garland. Today's door glows. Tap a door, it swings open and one of 8 surprises pops out |
| 13 | ❄️ **Snow Globe** | [`SnowGlobe/SnowGlobeView.swift`](SnowGlobe/SnowGlobeView.swift) | A tiny snowy village in a glass globe. Shake your iPhone (or tap) and the snow swirls up, then slowly settles. CoreMotion + haptics |
| 14 | 🎄 **Tree Lights** | [`TreeLights/TreeLightsView.swift`](TreeLights/TreeLightsView.swift) | A Christmas tree with a garland of ~80 glowing bulbs. Tap to switch between 4 modes: cozy, classic, chase and rainbow party. The new mode runs down from the star |
| 15 | 🥾 **Mikołajki Window** | [`MikolajkiWindow/MikolajkiWindowView.swift`](MikolajkiWindow/MikolajkiWindowView.swift) | A frozen window for Mikołajki (6 December). Wipe the frost with your finger and it slowly grows back. Wipe enough and Mikołaj fills the boot on the windowsill |
| 16 | 🎁 **Gift Wheel** | [`GiftWheel/GiftWheelView.swift`](GiftWheel/GiftWheelView.swift) | Can't decide on a gift? Tap to spin. The pointer flaps on every peg, you feel each tick, and the pick pops up when it stops |
| 17 | 🌌 **Northern Lights** | [`NorthernLights/NorthernLightsView.swift`](NorthernLights/NorthernLightsView.swift) | Aurora curtains over a frozen lake with a reflection. Drag across the sky to turn them from green to pink and make them flare up |
| 18 | 🎅 **Secret Santa** | [`SecretSanta/SecretSantaView.swift`](SecretSanta/SecretSantaView.swift) | Envelopes spin like a carousel, get dealt onto the table and flip one by one. Nobody gets themselves (Sattolo's shuffle). Tap to draw again |
| 19 | 🔥 **Fireplace** | [`Fireplace/FireplaceView.swift`](Fireplace/FireplaceView.swift) | A cosy fireplace and a marshmallow on a stick. Drag it over the fire: white, golden, brown... and then it catches fire. Tap for a fresh one |
| 20 | 🎁 **Surprise Box** | [`SurpriseBox/SurpriseBoxView.swift`](SurpriseBox/SurpriseBoxView.swift) | A gift box that shakes harder with every tap. On the third tap the lid flies off, confetti bursts out and the gift rises in a glow |
| 21 | 🎄 **LED Countdown** | [`LEDCountdown/LEDCountdownView.swift`](LEDCountdown/LEDCountdownView.swift) | An LED dot-matrix board counting the real days to Christmas, with chase lights and scrolling text. Tap for the gift tracker and PANIC MODE |
| 22 | 🎁 **Gift Wrap** | [`GiftWrap/GiftWrapView.swift`](GiftWrap/GiftWrapView.swift) | Wrapping a gift in my head vs in real life: neat folds and a popping bow, or crumpled paper, tape everywhere and a bow that slides off. Tap to switch |
| 23 | 🎄 **Tree Decorate** | [`TreeDecorate/TreeDecorateView.swift`](TreeDecorate/TreeDecorateView.swift) | Tap to drop baubles onto the tree, they land and swing on their hooks. Garlands and a crooked star appear as you go. Press and hold to shake it all off |
| 24 | 🦌 **Santa Sleigh** | [`SantaSleigh/SantaSleighView.swift`](SantaSleigh/SantaSleighView.swift) | Santa's sleigh flies across the full moon with Rudolph's glowing nose. Tap and he swoops low, drops gifts down the chimneys and the windows light up |
| 25 | ☃️ **Snowball Window** | [`SnowballWindow/SnowballWindowView.swift`](SnowballWindow/SnowballWindowView.swift) | A kid behind the snowman throws snowballs at your window. Tap where it should hit, it splats and slides down. Double-tap for the giant one |
| 26 | 🐱 **Cat Box** | [`CatBox/CatBoxView.swift`](CatBox/CatBoxView.swift) | A fancy new cat bed and an empty cardboard box. Tap the bed: the cat sniffs it and jumps into the box. Tap the box to make it peek out |
| 27 | 🏠 **Gingerbread** | [`Gingerbread/GingerbreadView.swift`](Gingerbread/GingerbreadView.swift) | Building a gingerbread house, Pinterest vs mine: neat icing and gumdrops, or blobs, a sliding roof and a total collapse. Tap to switch |
| 28 | 🎯 **Resolution Picker** | [`ResolutionPicker/ResolutionPickerView.swift`](ResolutionPicker/ResolutionPickerView.swift) | Let the app pick your New Year's resolution: a highlight runs across a fan of cards, ticks, slows down and the pick flies to the centre with confetti. Tap to reroll |
| 29 | 📅 **Tear-off Calendar** | [`TearOffCalendar/TearOffCalendarView.swift`](TearOffCalendar/TearOffCalendarView.swift) | A tear-off wall calendar starting on 1 January. Tap to tear off a day, hold and the pages fly off faster and faster while the clock spins |
| 30 | ✨ **Sparkler** | [`Sparkler/SparklerView.swift`](Sparkler/SparklerView.swift) | Write with a sparkler: drag your finger and a glowing light trail follows the burning tip and its sparks, then fades out like a long exposure photo |
| 31 | 🎆 **Fireworks** | [`Fireworks/FireworksView.swift`](Fireworks/FireworksView.swift) | New Year fireworks over a city: tap the sky to launch peonies, rings and crackling bursts. Shows the real countdown to midnight, big digits in the last 10 seconds and a finale |

---

## How to run

1. Create a new iOS App project in Xcode (SwiftUI, iOS 17 or later).
2. Drag the `.swift` file into the project.
3. Make it the root view in your `App` file:

```swift
@main
struct MyApp: App {
    var body: some Scene {
        WindowGroup {
            DiceExplosionView()      // or RainbowTornadoView(), RetroDisplaysGallery(), StormSkyView(), HauntedHouseView(), GaltonBoardView(), SlotMachineView(), CrackedGlassView(), DecisionCoinView(), SnowflakeView(), SkyBeamView(), AdventCalendarView(), SnowGlobeView(), TreeLightsView(), MikolajkiWindowView(), GiftWheelView(), NorthernLightsView(), SecretSantaView(), FireplaceView(), SurpriseBoxView(), LEDCountdownView(), GiftWrapView(), TreeDecorateView(), SantaSleighView(), SnowballWindowView(), CatBoxView(), GingerbreadView(), ResolutionPickerView(), TearOffCalendarView(), SparklerView(), FireworksView()
        }
    }
}
```

4. Press **Cmd + R**.

> **Xcode preview:** switch the preview to **Live** mode (▶︎ under the canvas). In "Selectable" mode it shows a static frame.

---

## How it works

- **`TimelineView(.animation)`** redraws every frame (60–120 fps).
- **`Canvas`** draws thousands of shapes in one pass, which is much faster than one SwiftUI view per particle.
- **3D dice without a 3D engine:** each face is rotated in 3D, back faces are hidden, and the visible ones are mapped to the screen with a `CGAffineTransform`. Opposite faces add up to 7, like a real die.
- **Glow:** particles are drawn twice: once blurred and larger, once sharp, with `.plusLighter` blending.
- **Retro Displays:** a tiny framebuffer with a hand-made 5×7 pixel font; each pixel fades on and off with a short delay, like real LCD crystals and LEDs. The CRT adds scanlines, a rolling band, flicker and a vignette.
- **Lightning (Storm Sky):** each bolt is built with midpoint displacement: split the line, push the middle sideways, repeat, and sometimes fork. Every tap makes new bolts, so no two are the same.
- **Physics (Dice Explosion):** simple gravity, bounces with energy loss, table friction. Each die then rolls onto its nearest face, and the top face is the number it rolled.

Every file has its tunable numbers (speed, count, gravity, colors) at the top.

---

## Follow

- 📱 Randomaker on the App Store: https://apps.apple.com/lv/app/randomaker/id6811426551
- 🎬 TikTok: https://www.tiktok.com/@artdome.cc

New animations are added as new TikTok videos come out. ⭐ Star the repo to keep up!

## License

[PolyForm Noncommercial 1.0.0](LICENSE.md).

- ✅ Free for personal projects, learning, experiments and non-profit use. Fork it, change it, share it, but keep the license and the copyright notice.
- ❌ **Commercial use is not allowed**: no paid apps, client work or company products.

Want to use something from here in a commercial project? Contact me on GitHub ([@artdome](https://github.com/artdome)) and we can talk about a license.
