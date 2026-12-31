# ChatGPT art prompts for Spelloop

Start one new chat. Send the **style brief** first and attach `design/app-icon-1024.png` (the stand-in icon) and the SMF Technologies logo. Use the copy button at the top right of each box. Then send the asset prompts one at a time in the same chat, so the style stays the same. Ask for changes until the icon is right before moving on, because everything else copies it.

Check every picture for wrong or invented letters. If text comes out wrong, ask for the picture again without any text and add the words afterwards.

## 1. Style brief (send first)

```text
You are the art director for Spelloop, a word search game for iPhone and iPad that helps UK school children aged 5 to 16 learn their spellings. The name joins "spell" and "loop": players drag across a word and a glossy loop is drawn round it. It is made by SMF Technologies.

Use this style for every picture I ask for in this chat:
- Polished 3D render, like a premium mobile game. Chunky letter tiles like keyboard keys: rounded corners, white glossy faces, a thick coloured bottom edge, soft shadows, light from the top left.
- The signature element is one thick, shiny pink tube bent into a long capsule loop round a row of tiles.
- Colours: navy #0A2A6B and #04102E, electric blue #1FA3FF, pink #E8347A, yellow #FFC61A, green #0F9D58, purple #7B3FE4, orange #E86A10, white. Navy letters on the tiles.
- Heavy, rounded, friendly capital letters.
- Cheerful and energetic, but not babyish: a 14-year-old should not be embarrassed by it. No cartoon mascots, no children's faces, no school crests, no brand logos.
- Uncluttered, with strong shapes that still read when small.

The attached picture shows the idea. Make something much richer than it. Reply "ready" and wait for my first request.
```

## 2. App icon (1024 × 1024)

```text
Create the app icon. Square, 1024 × 1024. A close-up of a 3 by 3 block of glossy 3D letter tiles, tilted slightly back, on a deep navy to electric blue glow. The three tiles from top left to bottom right read S, P, L, and the thick shiny pink tube loops diagonally round those three. The other six tiles are A, E, K, R, B, O.

Fill the whole square edge to edge with an opaque background. Do not round the corners, and do not add a border, a frame, the app name or any other text, because Apple rounds the corners itself. It must still be clear at 60 pixels wide.
```

## 3. Logo (transparent background)

```text
Create the Spelloop logo as a wide picture with a transparent background. The word SPELLOOP on eight 3D letter tiles in one row, each tile with a different coloured bottom edge and tilted a few degrees left or right. The pink tube loops round the last four tiles, LOOP. Spelling, letter by letter: S-P-E-L-L-O-O-P. No tagline and no background.
```

Then:

```text
Now the same logo with a white glow behind it, for dark backgrounds.
```

## 4. Website header (1536 × 1024, then crop)

```text
Create a wide website header, 1536 × 1024. A deep navy to electric blue scene with a floating 3D word search board on the right, seen at a three-quarter angle. Three words are looped in pink, green and yellow tubes: ISLAND, BELIEVE and LEARN. A few loose letter tiles float in the background, out of focus.

Keep the left 45% calm and dark, with nothing in it, because the headline goes there. Keep everything important inside the middle two thirds of the height, because the top and bottom will be cropped. No other text.
```

Done: the original is `design/website-header.png`, cropped for the page as `design/web/header.jpg` (1536 × 806). Headline to place on top: **"Loop the word. Learn the spelling."**

## 5. App Store product page header (final size 3840 × 1646)

```text
Create a wide banner, 1536 × 1024, that will be cropped to a 21:9 strip across the middle. Centre the Spelloop logo tiles with the pink loop, over a navy to electric blue glow, with small colourful letter tiles scattered towards the far left and right. Keep the logo inside the middle third of the height, and leave the top and bottom quarters as plain background. No other text.
```

Crop to 1536 × 658, enlarge to exactly 3840 × 1646, and save over `appstore/header/header-3840x1646.png`.

## 6. The six world backgrounds (in the game)

Send once per world:

```text
Create a tall background, 1024 × 1536, for the [WORLD] world in the game. Same 3D style. It sits behind a letter grid, so keep the middle soft, low in contrast and free of detail, and put the scenery along the top and bottom edges. No letters, no text, no characters.
```

| World | Replace [WORLD] with |
|---|---|
| Meadow | Meadow: sky blue into fresh green, rounded hills, clouds, a few flowers |
| Lagoon | Lagoon: light aqua into deep blue, coral, bubbles, sun rays through water |
| Sunset | Sunset: golden yellow into burnt orange, layered dunes, a low sun |
| Jungle | Jungle: lime into deep green, large glossy leaves, light mist |
| Volcano | Volcano: warm coral into dark crimson, smooth rock, a soft lava glow |
| Galaxy | Galaxy: violet into midnight blue, planets, soft stars |

## 7. Social sharing picture (1200 × 630)

Done: `design/web/social-1200x630.jpg`, made from the website header and the logo. The prompt is here if you want a different one.

```text
Create a wide picture, 1536 × 1024, that will be cropped to 1200 × 630. The app icon's tile block on the left and the Spelloop logo on the right, on the navy to electric blue glow. Keep a clear margin all round. No other text.
```

## Putting the files in the app

| Picture | Goes to |
|---|---|
| Icon, 1024 × 1024 PNG with no transparency | `design/app-icon-1024.png` and `Spelloop/Assets.xcassets/AppIcon.appiconset/icon.png` |
| Product page header, 3840 × 1646 | `appstore/header/header-3840x1646.png` |
| World backgrounds | Not used yet. The game draws colour gradients, and these would replace them in `StageStyle` (`Spelloop/Theme.swift`) |
