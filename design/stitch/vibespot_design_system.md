---
name: "VibeSpot"
description: "Warm, editorial-card mobile design system for discovering local activities by location, price, and mood."
---

## Overview

VibeSpot is a modern mobile activity discovery app built for spontaneous locals and weekend explorers. Inspired by Airbnb's airy, photography-led cards and tactile pill filters, the system pairs warm terracotta-coral primary actions with a crisp off-white canvas and deep teal accents. The UI feels inviting, scannable, and effortless—putting real local experiences front and center without clutter.

## Colors

The palette pairs a warm **Terracotta Coral** primary (`#B6201B` / `#D93B30`) with a **Deep Teal** secondary (`#006A63`) on a sunlit warm surface (`#FFF8F7`) and pure white elevated cards (`#FFFFFF`).

- **Primary:** Reserved for primary booking CTAs, active mood/filter selections, and key interactive highlights.
- **Secondary:** Used for location/distance tags, verified host badges, and "Free / Under $20" value indicators.
- **Surfaces:** Tonal container steps (`surface-container-lowest` `#FFFFFF` over `surface` `#FFF8F7` and `surface-container-low` `#FFF0EE`) separate cards and filter sheets without heavy borders.

```yaml
colors:
  accent: "#0F766E"
  light:
    primary: "#B6201B"
    on-primary: "#FFFFFF"
    primary-container: "#D93B30"
    on-primary-container: "#FFFFFF"
    secondary: "#006A63"
    on-secondary: "#FFFFFF"
    secondary-container: "#99EFE5"
    on-secondary-container: "#006F67"
    tertiary: "#006583"
    on-tertiary: "#FFFFFF"
    error: "#BA1A1A"
    on-error: "#FFFFFF"
    background: "#FFF8F7"
    on-background: "#271816"
    surface: "#FFF8F7"
    surface-dim: "#F0D4D0"
    surface-bright: "#FFF8F7"
    surface-container-lowest: "#FFFFFF"
    surface-container-low: "#FFF0EE"
    surface-container: "#FFE9E6"
    surface-container-high: "#FFE2DE"
    surface-container-highest: "#F9DCD8"
    on-surface: "#271816"
    surface-variant: "#FFDAD5"
    on-surface-variant: "#5B403D"
    outline: "#8F706B"
    outline-variant: "#E3BEB9"
    inverse-surface: "#3D2C2A"
    inverse-on-surface: "#FFEDEA"
    inverse-primary: "#FFB4AA"
  dark:
    primary: "#FFB4AA"
    on-primary: "#690003"
    primary-container: "#D93B30"
    on-primary-container: "#FFFFFF"
    secondary: "#80D5CB"
    on-secondary: "#003733"
    secondary-container: "#007068"
    on-secondary-container: "#9AF0E5"
    tertiary: "#77D2F9"
    on-tertiary: "#003546"
    error: "#FFB4AB"
    on-error: "#690005"
    background: "#1E100E"
    on-background: "#F9DCD8"
    surface: "#1E100E"
    surface-dim: "#1E100E"
    surface-bright: "#473532"
    surface-container-lowest: "#180B09"
    surface-container-low: "#271816"
    surface-container: "#2B1C1A"
    surface-container-high: "#372624"
    surface-container-highest: "#42302E"
    on-surface: "#F9DCD8"
    surface-variant: "#5B403D"
    on-surface-variant: "#E3BEB9"
    outline: "#AA8984"
    outline-variant: "#5B403D"
    inverse-surface: "#F9DCD8"
    inverse-on-surface: "#3D2C2A"
    inverse-primary: "#B7211B"
```

## Typography

**DM Sans** leads display and section headings with friendly geometric clarity, **Hanken Grotesk** handles body copy, metadata, and filter labels with open legibility on 390px mobile screens, and **DM Mono** formats tabular prices and distance metrics cleanly.

```yaml
typography:
  display-lg:
    fontFamily: "DM Sans"
    fontSize: 36px
    fontWeight: 700
    lineHeight: 42px
    letterSpacing: -0.5px
  display-lg-mobile:
    fontFamily: "DM Sans"
    fontSize: 28px
    fontWeight: 700
    lineHeight: 34px
    letterSpacing: -0.4px
  headline-lg:
    fontFamily: "DM Sans"
    fontSize: 24px
    fontWeight: 700
    lineHeight: 30px
    letterSpacing: -0.3px
  headline-md:
    fontFamily: "DM Sans"
    fontSize: 20px
    fontWeight: 700
    lineHeight: 26px
    letterSpacing: -0.2px
  title-lg:
    fontFamily: "DM Sans"
    fontSize: 18px
    fontWeight: 600
    lineHeight: 24px
    letterSpacing: -0.1px
  title-md:
    fontFamily: "DM Sans"
    fontSize: 16px
    fontWeight: 600
    lineHeight: 22px
    letterSpacing: 0px
  body-lg:
    fontFamily: "Hanken Grotesk"
    fontSize: 16px
    fontWeight: 400
    lineHeight: 24px
    letterSpacing: 0px
  body-md:
    fontFamily: "Hanken Grotesk"
    fontSize: 14px
    fontWeight: 400
    lineHeight: 20px
    letterSpacing: 0px
  body-sm:
    fontFamily: "Hanken Grotesk"
    fontSize: 12px
    fontWeight: 400
    lineHeight: 16px
    letterSpacing: 0px
  label-lg:
    fontFamily: "Hanken Grotesk"
    fontSize: 14px
    fontWeight: 600
    lineHeight: 20px
    letterSpacing: 0.1px
  label-md:
    fontFamily: "Hanken Grotesk"
    fontSize: 12px
    fontWeight: 600
    lineHeight: 16px
    letterSpacing: 0.2px
  label-sm:
    fontFamily: "Hanken Grotesk"
    fontSize: 11px
    fontWeight: 600
    lineHeight: 14px
    letterSpacing: 0.3px
  mono-md:
    fontFamily: "DM Mono"
    fontSize: 13px
    fontWeight: 500
    lineHeight: 18px
    letterSpacing: 0px
```

## Layout & Spacing

Mobile-first fluid layout targeting a `390px` viewport with `20px` horizontal page margins and a strict `4px` / `8px` spacing rhythm. Cards stack in a single column on mobile with `20px` vertical gaps so photography has room to breathe.

```yaml
spacing:
  gutter-xs: 4px
  gutter-sm: 8px
  gutter-md: 16px
  gutter-lg: 20px
  gutter-xl: 24px
  section: 32px
  page-margin: 20px
```

## Elevation & Depth

Tactile tonal layering replaces heavy drop shadows. Elevated cards sit on `surface-container-lowest` (`#FFFFFF`) over the warm `surface` (`#FFF8F7`) ground, paired with soft `outline-variant` (`1px`) hairlines only where interactive affordance (such as the floating search pill or bottom dock) needs crisp separation.

## Shapes

Generous, tactile pill and rounded-card geometry creates an approachable consumer feel. Search bars, filter chips, and primary CTAs use full pill radii (`9999px`), while activity photo cards use `20px` (`lg`) outer corners with `12px` (`md`) inner badges.

```yaml
rounded:
  sm: 8px
  DEFAULT: 12px
  md: 16px
  lg: 20px
  xl: 24px
  full: 9999px
```

## Motion & Micro-interaction

Interactions feel snappy and tactile. Filter chip selection and heart/save toggles respond in `120ms`, while bottom sheets and quiz step transitions decelerate smoothly over `240ms`.

```yaml
motion:
  state-change:
    duration: 120ms
    delay: 0ms
    timingFunction: ease-out
  surface-enter:
    duration: 240ms
    delay: 0ms
    timingFunction: cubic-bezier(0.2, 0, 0, 1)
  surface-exit:
    duration: 160ms
    delay: 0ms
    timingFunction: cubic-bezier(0.3, 0, 1, 1)
```

## Voice & Content Strategy

- **Tone of voice:** Warm, local-savvy, and concise—like a well-connected friend recommending a spot tonight. No marketing fluff or buzzwords.
- **Capitalisation:** Sentence case for headings, filter chips, and button labels (`"Explore nearby"`, `"Book spot · $38"`).
- **Terminology:** Use `"Activities"` or `"Spots"` (not `"Experiences"` or `"Listings"`), `"Mood"` for vibe tags, and `"Neighborhood"` for local areas.
- **Numbers & units:** Tabular numerals for all prices (`$38`, `Free`, `$$`), distances (`0.4 mi`, `12 min walk`), and ratings (`4.92 (128)`).

## Components

Component implementations live as individual HTML sticker sheet files in
`components/`. Each file contains the canonical, styled HTML components with
`<!-- COMPONENT: name -->` comment markers. Read each file before use.

- **Button** → `@components/button.html` — `button-primary`, `button-icon`, `button-with-icon`
- **Card** → `@components/card.html` — `card-elevated`, `card-action`, `card-interactive`, `card-interactive-2`
- **Chip** → `@components/chip.html` — `chip-action`, `chip-input`, `chip-with-icon`
- **Searchbar** → `@components/searchbar.html` — `searchbar-standard`, `searchbar-with-suggestions`
- **Typography** → `@components/typography.html` — `typography-display`, `typography-body`, `typography-label`
