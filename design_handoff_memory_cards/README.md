# Handoff: Memory Match — Card Designs (Flutter)

## Overview
Five card design explorations for a memory-match game targeting **Flutter on Android and iOS**, for all ages, with a playful & colorful direction. Each card has a themed **back** (shown face-down) and a **front** (revealed word), and flips with a 3D Y-axis rotation when tapped. The five designs vary in color palette, pattern style, and border/frame treatment. The intent is for the user to pick one direction (or mix elements) for the final game.

## About the Design Files
The file in this bundle (`Memory Cards.dc.html`) is a **design reference created in HTML** — a prototype showing intended look and flip behavior, not production code. The task is to **recreate these card designs in Flutter** using standard Flutter widgets (`Container`, `BoxDecoration`, `CustomPainter` for patterns, `AnimationController` + `Transform` for the flip). Do not port the HTML/CSS directly.

## Fidelity
**High-fidelity.** Colors, typography, spacing, radii, and the flip animation are final as specified. Recreate pixel-perfectly.

## Shared Card Specs (all 5 designs)
- Card size: **220 × 300** logical px (aspect ratio 11:15 — scale to fit the game grid, preserve ratio)
- Corner radius: **16** (exception: design 1E, see below)
- Both faces: drop shadow ≈ `0 12px 26px` at ~20–40% opacity of the design's darkest color
- Back face center emblem: **76 × 76** badge containing a **"?"** — Fredoka Bold 40, shape/colors themed per design
- Front face: centered word — **Fredoka Bold (w700), 44px, letter-spacing 2** — plus a small themed ornament ~16px below
- Fonts (Google Fonts, via `google_fonts` package):
  - **Fredoka** w500–w700 — card words, emblems, headings
  - **Nunito** w400–w800 — UI/labels around the game

## The 5 Designs

### 1A — Sunny Dots
- **Frame**: 6px solid `#F08C00`, radius 16
- **Back**: bg `#FFB627`, white polka dots (`rgba(255,255,255,0.4)`, 8px radius dots on a 30px grid). Emblem: circle, bg `#F08C00`, 4px border `#FFF3D6`, "?" in `#FFF3D6`
- **Front**: bg `#FFF6E3`, word **SUN** in `#E8590C`. Ornament: three 10px circles (`#FFB627`, `#F08C00`, `#E8590C`), 8px gap
- **Shadow color**: `rgba(122,84,0,0.22)`

### 1B — Berry Stripes
- **Frame**: double-line — 3px solid `#C2255C` outer border + inner rings: inset 6px `#FFF0F6`, then 2px `#F783AC`
- **Back**: 45° candy stripes, 16px each, `#F06595` / `#E64980`. Emblem: rounded square (radius 22), bg `#FFF0F6`, 3px border `#C2255C`, "?" in `#C2255C`, rotated −8°
- **Front**: bg `#FFFFFF`, word **POP** in `#D6336C`. Ornament: 56×6 pill, striped `#F06595`/`#FFDEEB` (8px steps)
- **Shadow color**: `rgba(166,30,77,0.22)`

### 1C — Ocean Scales
- **Frame**: no border; inset rings — 5px `#A5D8FF` + 4px `rgba(255,255,255,0.25)` (back), 5px `#1C7ED6` + 4px `#A5D8FF` (front)
- **Back**: bg `#1C7ED6` with fish-scale/wave pattern: overlapping semicircle rows, tile 52×26, whites at 28% and 16% opacity (use `CustomPainter`). Emblem: circle, bg `#E7F5FF`, "?" in `#1971C2`, soft 5px halo `rgba(231,245,255,0.35)`
- **Front**: bg `#E7F5FF`, word **WAVE** in `#1971C2`. Ornament: 64×8 pill striped `#74C0FC`/`#1C7ED6` (10px steps)
- **Shadow color**: `rgba(24,100,171,0.28)`

### 1D — Moonlight
- **Frame**: 3px **dashed** `#FFD43B`, radius 16 (Flutter: use `dotted_border` package or a `CustomPainter` dashed rounded rect)
- **Back**: bg `#322B5F` with a starfield of two dot layers: white 55% dots (3px, 34px grid) + gold `rgba(255,212,59,0.5)` dots (5px, 74px grid, offset 18,26). Emblem: circle, bg `#FFD43B`, "?" in `#322B5F`, glow `0 0 24px rgba(255,212,59,0.5)`
- **Front**: bg `#3B3470`, word **MOON** in `#FFD43B` with glow `0 0 18px rgba(255,212,59,0.45)`. Ornament: three dots 6/9/6px in `#FFF3BF`/`#FFD43B`/`#FFF3BF`, 10px gap
- **Shadow color**: `rgba(26,21,64,0.4)`

### 1E — Garden Gingham
- **Frame**: 4px solid `#66A80F`, **uneven "leaf" radius: 28 / 10 / 28 / 10** (topLeft/topRight/bottomRight/bottomLeft)
- **Back**: bg `#EBFBEE` with gingham check: horizontal + vertical stripes `rgba(102,168,15,0.28)`, 12px bands on a 26px period. Emblem: leaf-radius square (24/8/24/8), bg `#66A80F`, "?" in `#F4FCE3`
- **Front**: bg `#F8FDF0`, word **LEAF** in `#5C940D`. Ornament: 56×6 pill striped `#94C748`/`#D8F5A2` (8px steps)
- **Shadow color**: `rgba(54,88,8,0.2)`

## Interactions & Behavior
- **Tap to flip**: whole card is tappable (well above 44px target). Face-down shows the back; tap reveals the front; tapping again flips back (in the real game, flip-back is game-logic driven).
- **Flip animation**: 3D rotation around Y axis, 0° → 180°.
  - Duration: **550ms** (user tested 750ms and liked it — expose as a constant)
  - Easing: springy overshoot, `cubic-bezier(0.35, 1.3, 0.4, 1)` — in Flutter use `Curves.easeOutBack` or a custom `Cubic(0.35, 1.3, 0.4, 1)`
  - Perspective: apply `Matrix4.identity()..setEntry(3, 2, 0.0008)` before rotation
  - Swap face at 90° (show front widget when animation value ≥ 0.5, pre-rotated 180° so text isn't mirrored)
- **Hover/press**: (web/desktop hover) card lifts 4px; on mobile a subtle scale-down on press is an acceptable equivalent.

## State Management
- Per card: `bool isFaceUp` driving an `AnimationController` (forward = reveal, reverse = hide)
- Game-level (future): list of card models `{id, word, isFaceUp, isMatched}`, standard memory-match rules (max 2 face-up, match check, flip-back delay)

## Design Tokens
- Board/page background: `#FBF6EC` (warm off-white); heading text `#3E3628`; secondary text `#8A7F6B`
- Palettes: orange `#FFB627/#F08C00/#E8590C` · berry `#F06595/#E64980/#C2255C/#D6336C` · blue `#A5D8FF/#74C0FC/#1C7ED6/#1971C2` · indigo+gold `#322B5F/#3B3470/#FFD43B/#FFF3BF` · green `#EBFBEE/#94C748/#66A80F/#5C940D`
- Radius: 16 (cards), 999 (pills), 28/10 leaf shape (1E)
- Card shadow: `0 12px 26px` themed color at 20–40% opacity

## Assets
None — all patterns are procedural (dots, stripes, scales, stars, gingham). In Flutter, implement them with `CustomPainter` or `DecorationImage`-free gradient decorations; no image assets required. Fonts from Google Fonts (Fredoka, Nunito).

## Files
- `Memory Cards.dc.html` — interactive design reference: all 5 cards, tap-to-flip, front + back for each. Open in a browser to inspect.
