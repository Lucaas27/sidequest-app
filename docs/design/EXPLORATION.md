# Sidequest visual exploration

**Proposed.** [Compare the interactive prototypes](../../design/prototypes/index.html). All three use the same quests. The extension screens show how each system would carry into the rest of the experience.

## Editorial lifestyle

- **Moodboard and inspiration** — A weekend culture supplement, warm paper, painted travel covers and the rhythm of a print feature. The serif headline and invitation do the work before any setup.
- **System** — Georgia headlines and system sans controls. Parchment `#FBF2E6`, espresso `#492722`, oxblood `#6D302C` and apricot `#DA8C63`. A 24 px margin, thin rules and tall arches frame a split cover. The Reveal reads as a feature with a full-width illustration above the title.
- **Interaction** — Surprise Me is immediate. Set the scene expands inline, with a separate Find action for the selected mood. The open state stays put when the user comes back.
- **Extensions** — Saved reads as a reading list, Active as an open feature, Completion as an illustrated closing page and Quest Log as a dated column.
- **Scale and effort** — Medium Flutter effort. Two illustration families can use a small palette rotation and crops across hundreds of quests. Custom text rhythm and arches need checks at larger text sizes. The style is warm and expressive, though a reused scene can feel less specific to the activity.

## Urban adventure

- **Moodboard and inspiration** — Photocopied gig posters, transit diagrams and perforated tickets. A mission card makes the choice feel immediate and playful.
- **System** — Heavy italic system sans wordmark, uppercase system sans display and compact supporting labels. Newsprint `#F7F4E7`, ink `#151719`, acid lime `#E0FA61`, ultraviolet `#3734A0` and coral `#FF815B`. A 16 px grid, hard borders, skewed headline panel and flat graphics.
- **Interaction** — Filters stay visible and Find leads. Reveal starts with the mission title and keeps the next mission within one tap.
- **Extensions** — Saved is a stack of mission slips, Active is an open ticket, Completion is a bold sign-off and Quest Log is a dated mission archive.
- **Scale and effort** — Low to medium Flutter effort. Two vector motifs and simple geometry scale cheaply, with standard controls for the filters. Energetic and legible at a glance. Heavy typography and visible controls can make it feel louder and closer to a game.

## Modern discovery

- **Moodboard and inspiration** — Travel photo essays and location-led discovery products such as Airbnb. A quiet frame puts the scene first. An overlapping content panel carries the decision.
- **System** — System sans throughout, with a bold display and compact metadata. Mist `#F5F6EF`, evergreen `#194B3C`, white and moss tones in the scene. An 18 px margin, rounded cards, pale chips and a bottom sheet.
- **Interaction** — Surprise Me starts from the cover. Optional filters open in a sheet with an explicit close and Find. Reveal uses a single reading column and a clear Accept action.
- **Extensions** — Saved uses soft collection cards, Active pairs a large image with the mission, Completion uses a quiet framed image and Quest Log groups compact cards by month.
- **Scale and effort** — Medium Flutter effort for layout and sheets. Higher ongoing effort for photography. Start with a reusable, locally bundled library of portrait-friendly images covering indoor activities and outdoor or venue types. Tag by activity family and prefer imagery without identifiable locations. Commission originals or license a curated library, and record permitted app distribution, cropping, attribution and any required model or property releases. The format is inviting and familiar. Photo quality and repetition would shape how premium it feels.

The lead visual area in each design could later carry a contextual recommendation. The prototypes use the bundled mock catalogue.

## Fonts and assets

- **Georgia** uses the device-installed font, with generic serif fallback. Georgia is proprietary and no font files are distributed. Check embedding rights before bundling it for production, or choose an appropriately licensed alternative.
- **System UI sans** and generic sans use the platform’s installed fonts, typically San Francisco on iPhone. OS font terms apply. Use platform rendering and check terms separately before redistributing any font files.
- **Original prototype artwork** in `shared/art.js` and concept CSS includes the Editorial sun and hills and record, the Urban routes and stamp and geometric diagonals, and the Modern dusk landscape and indoor still life. These repository-authored compositions have no third-party asset licence or attribution requirement. Screenshots depict only prototype content. Quest copy is original mock text.
- **Production photography** needs separate rights clearance per image. The Modern scenes use local SVG and CSS placeholders during review.

## Recommendation

Start with **Editorial lifestyle**. It gives the reveal a recognisable voice and preserves the one-tap invitation without taking on a photo library. Review the split cover and longer titles on the smallest iPhone. Urban is the strongest option if the priority is momentum and graphic energy. Modern is the strongest option if Sidequest can sustain a curated photography library.
