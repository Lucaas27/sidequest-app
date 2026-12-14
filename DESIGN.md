# Sidequest — Design System

> Go Off Script.

Logo: the **Loop** mark (`design/brand/sidequest-loop.svg`) is a cobalt tile with a winding route and an orange sun. It sits beside the "Sidequest" wordmark in the header. The mark's trademark clearance is still open (see Open decisions).

Status: **Approved (2026-12-04, by the user).** The visual source of truth is the Stitch project `14598455322806612663` ("Activity Finder Mobile App", design system "VibeSpot"). The app must match these screens exactly. The Stitch tokens and rules are kept as `design/stitch/vibespot_design_system.md`. The project record is `design/stitch.json`. Prototype HTML was removed on 2026-12-04: Stitch is the only design tool. Stitch HTML is a reference, not production code.

Owner: the user. Changes go through Stitch first, then this file. Documentation index: `docs/README.md`.

Warm, editorial, photography-led cards with tactile pill filters. Light and dark themes; the app follows the device setting.

## Principles

1. **Photography-led cards.** Activity cards lead with an image, then a short factual line.
2. **Pills for filters, rounded cards for content.** Filters, chips and CTAs are full pills; cards use 20 px radii.
3. **Tonal layering, not shadows.** Surfaces separate with tone and 1 px hairlines, never heavy shadows.
4. **Factual and warm.** Show price, distance, time and spots left plainly.
5. **One primary action per screen.** Terracotta is reserved for the main action and active selections.

## Colour (light)

| Token | Hex | Use |
|---|---|---|
| `primary` | `#B6201B` | Primary CTAs, active mood/filter selections, key highlights |
| `primary-container` | `#D93B30` | Pressed states and the primary gradient end (solid in app) |
| `secondary` | `#006A63` | Distance and location tags, verified host badges, "Free / under £20" |
| `secondary-container` | `#99EFE5` | Filter chips that are on (e.g. "Within 2 km") |
| `tertiary` | `#006583` | Informational accents |
| `background` / `surface` | `#FFF8F7` | Page background |
| `surface-container-lowest` | `#FFFFFF` | Elevated cards |
| `surface-container-low` | `#FFF0EE` | Filter sheets, quiet panels |
| `surface-container` | `#FFE9E6` | Chips and tiles on tonal surfaces |
| `on-surface` | `#271816` | Body and headline text |
| `on-surface-variant` | `#5B403D` | Secondary text |
| `outline` | `#8F706B` | Icons and secondary borders |
| `outline-variant` | `#E3BEB9` | 1 px hairlines |
| `error` | `#BA1A1A` | Errors |

## Colour (dark)

From the Stitch "Discovery Feed (Dark)" screen and the `dark` tokens in `design/stitch/vibespot_design_system.md`. The app follows the device setting: dark when the system is dark, light otherwise (issue #67).

| Token | Hex | Use |
|---|---|---|
| `primary` | `#FFB4AA` | Primary CTAs, active selections, key highlights |
| `on-primary` | `#690003` | Text and icons on `primary` |
| `primary-container` | `#D93B30` | Pressed states |
| `secondary` | `#80D5CB` | Distance and location tags, "Free / under £20", spots left |
| `secondary-container` | `#007068` | Filter chips that are on |
| `on-secondary-container` | `#9AF0E5` | Text on `secondary-container` |
| `tertiary` | `#77D2F9` | Informational accents |
| `background` / `surface` | `#1E100E` | Page background |
| `surface-container-low` | `#271816` | Activity cards, search bar, bottom bar, unselected chips |
| `surface-container` | `#2B1C1A` | Quiz prompt card, image placeholders, quiet tiles |
| `surface-container-high` | `#372624` | Icon buttons on cards |
| `surface-container-highest` | `#42302E` | Highest tonal layer |
| `on-surface` | `#F9DCD8` | Body and headline text |
| `on-surface-variant` | `#E3BEB9` | Secondary text |
| `outline` | `#AA8984` | Icons and secondary borders |
| `outline-variant` | `#5B403D` | 1 px hairlines |
| `inverse-surface` | `#F9DCD8` | Selected category chip fill |
| `inverse-on-surface` | `#3D2C2A` | Selected category chip text |
| `error` | `#FFB4AB` | Errors |

Mapping: the light theme draws elevated cards on `surface-container-lowest` (white). In dark, Stitch's `surface-container-lowest` (`#180B09`) is darker than the page, and the dark screen draws cards on `surface-container-low`. So the app's dark `surfaceContainerLowest` role uses `#271816`.

Dark rules:
- Text on `primary` uses `on-primary` (`#690003`), never white.
- The Loop mark keeps its brand colours in both themes.

Rules:
- Primary text on white and on `#FFF8F7` is AA. Do not put white text on `secondary-container` or on pale tints.
- Terracotta is not used for body text.

## Typography

Three families, as in Stitch:

| Role | Family | Sizes (px / line height / weight) |
|---|---|---|
| Display and section headings | DM Sans | 36/42/700 (display-lg), 28/34/700 (mobile), 24/30/700, 20/26/700, 18/24/600, 16/22/600 |
| Body, metadata, filter labels | Hanken Grotesk | 16/24/400, 14/20/400, 12/16/400; labels 14/20/600, 12/16/600, 11/14/600 |
| Times, prices, counts | DM Mono | 13/18/500 |

Fonts are bundled in `assets/fonts/` and declared in `pubspec.yaml` (family names `DMSans`, `HankenGrotesk`, `DMMono`). Licence: SIL OFL 1.1, texts in `assets/fonts/OFL-*.txt`. Approved by the user on 2026-12-04.

## Layout and spacing

- Target viewport: 390 px. Page margins 20 px. Vertical gaps between cards 20 px.
- Spacing scale: 4, 8, 16, 20, 24, 32 px.
- On wide windows, the app stays in a centred phone column (430 px max) on a neutral surface.

## Shapes

| Token | Radius |
|---|---|
| sm | 8 px |
| default | 12 px |
| md | 16 px |
| lg | 20 px (activity cards) |
| xl | 24 px |
| full | 9999 px (search bar, filter chips, primary CTAs) |

## Components (from the Stitch screens)

- **Search bar:** full pill, leading search icon, trailing filter icon button. Text: "London · Under £50 · Any mood" (location, budget, mood summary).
- **Category chips:** full pill, icon plus label. "All spots" is selected (dark brown fill). The feed offers four: All spots, Creative, Outdoors, Food and drink. "Creative" is not a data category: it matches activities in the Craft and Music categories.
- **Filter summary chips:** teal `secondary-container` fill, e.g. "Within 2 km", "Under £45".
- **Quiz prompt card:** tonal card with a short prompt and a red "Take quiz" pill button.
- **Activity card:** 20 px radius, image on top with a category tag (pill, top-left) and a favourite button (white circle, top-right); below: title (title-lg), meta line (distance, neighbourhood, group size), price (`£42 / person`) and a status line (spots left, time, open until).
- **Map pill:** floating dark pill "Map" above the bottom bar.
- **Bottom navigation:** four items with icon and label: Explore, Mood Quiz, Saved, Profile. The active item uses the primary colour.
- **Detail header:** back, share and favourite circle buttons over the hero image; image counter pill "1 / 5".
- **Detail facts:** three columns of Duration, Group size, Skill level in a tonal card.
- **Host row:** avatar (initials, not a photo), "Hosted by …", a verified badge.
- **Booking bar:** price, host domain, and the primary CTA "Visit host site" with an external-link icon. It opens the host's own page (see PRODUCT.md "Approved activity discovery MVP").
- **Time slots:** selectable tiles with time and spots left; the selected tile has a primary border.
- **Header lockup:** Loop mark, "Sidequest" wordmark and the motto "Go Off Script." (the Stitch screens do not show it; the app adds it).

## Screens (Stitch project `14598455322806612663`)

| Screen | Stitch title | Notes |
|---|---|---|
| Discovery feed | Discovery Feed | Search, category chips, filter chips, quiz prompt, activity list |
| Dark discovery feed | Discovery Feed (Dark) | In build: dark theme, follows the system setting (issue #67) |
| Filters | Filters | Sheet to refine time, budget, mood, distance |
| Activity detail | Activity Detail | Hero, facts, host, what you'll do, time slots, "Visit host site" |
| Map explorer | Map Explorer | Map with activity pins on MapLibre with free OpenFreeMap tiles, no key; the OpenFreeMap credit line stays visible (issue #66) |
| Mood and vibe quiz | Mood & Vibe Quiz | Implemented as three steps (mood, budget, distance) with Skip in place of Reset; answers map to the shared filters and Discover's summary shows them |
| Saved spots | Saved Spots | Saved activities |
| Profile | Profile | Account and preferences |

## Imagery and assets

- Stitch screens use photos hosted on Google's image CDN with no licence on record. They are **not used** in the app.
- Replacement photos from Unsplash are bundled in `assets/images/`: pottery wheel, listening bar, pour-over, and two kayaks on a lake shore for the kayak card. Credits and checks are in `docs/design/ASSET_RIGHTS.md`. Until more are checked, activity cards use these four and placeholder blocks.
- Host avatars are initials, not portraits.
- Icons: one outline set, Lucide (`lucide_icons_flutter`, MIT, already a dependency). No `Icons.*` from Material.

## Decisions (2026-12-04, by the user)

1. **Fonts:** bundled (above).
2. **Imagery:** Unsplash replacements. Four are accepted (above), including a kayak photo without people or brands (#73).
3. **Redirect:** approved. "Visit host site" opens the host URL externally, which needs a URL-launch dependency.
4. **Map:** ~~approved as Google Maps (`google_maps_flutter`) for Map Explorer.~~ _Superseded 2026-12-14 (owner request): MapLibre (`maplibre_gl`) with the OpenFreeMap "liberty" style, no key. The app's own price pins are drawn over the map, and the credit line "OpenFreeMap © OpenMapTiles Data from OpenStreetMap" stays visible._
5. **Dark theme:** built in #67. It follows the system setting; there is no in-app toggle yet.
6. **Brand:** the app is "Sidequest", with the Loop mark, the wordmark and the motto "Go Off Script."; VibeSpot text in the Stitch screens is not used.

## Open decisions and follow-up

- Trademark clearance for the name "Sidequest" and the Loop mark.
- Live backend and account setup remain tracked in #170, #171 and #112; the approved services are documented in PRODUCT.md.
