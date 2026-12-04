# Sidequest visual exploration

**Proposed.** [Compare the interactive prototypes](../../design/prototypes/index.html). All four use the same quests. The extension screens show how each system would carry into the rest of the experience.

## Review round 1

The iPhone review left all three directions Proposed.

- **Editorial lifestyle** had tasteful colour and composition. It felt traditional and subdued, like a magazine or boutique hotel site.
- **Urban adventure** had the strongest identity. “Go off script” and the confidence resonated. Neon, heavy borders, large uppercase type and graphics felt closer to streetwear or a festival.
- **Modern discovery** had the strongest usability foundation. Rounded cards, optional filters and clear actions worked, while the muted identity could fit wellness or hiking.
- **Across all three**, Discover felt like a landing page. Tight type, uneven empty space and abstract art pulled attention away from the quests. The next concept needs an anchored, clearly selected icon tab bar, a single place for Saved and more natural app interactions.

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

## Contemporary Adventure

- **Moodboard and system.** Illustrated field notes, warm cream `#FFF9EF`, ink `#2B2434`, vivid violet `#5831A5` and lavender `#EDE3FF`. System type uses sentence case, comfortable leading and a compact wordmark. An 18 px gutter, compact controls and rounded scene cards give the screens a steady rhythm.
- **Discover and Reveal.** Surprise Me leads. Seven mood shortcuts set the mood directly, and a dismissible sheet handles time, budget and mood. Two illustrated quest examples make the range tangible. Continue Quest appears only in an active state. The scene-card section gives future contextual recommendations a natural place. Reveal temporarily replaces the tab bar with Accept, a bookmark and Show Me Another, so Back handles navigation and the lower controls stay focused on the quest.
- **Native references.** Apple Clock keeps destinations stable with a symbol and label per tab. iOS sheets keep the parent screen in context and support a downward dismissal. Sidequest borrows these conventions for navigation and filters. [Apple tab bars](https://developer.apple.com/design/human-interface-guidelines/tab-bars) · [Apple sheets](https://developer.apple.com/design/human-interface-guidelines/sheets)
- **Discovery references.** Airbnb’s Rooms Filters use imagery to make choices open to interpretation more concrete. Spotify’s Your Library gives filters a compact entry point near the content. Sidequest uses concrete scene previews and one small filter entry beside the decision. [Airbnb Rooms media guide](https://news.airbnb.com/wp-content/uploads/sites/4/2023/05/Airbnb-Summer-Release-Media-Guide.pdf#page=8) · [Spotify Your Library](https://newsroom.spotify.com/2025-09-05/new-user-controls-personalize-listening/)
- **Extensions.** Saved is a thumbnail collection, Active keeps the illustrated mission and an anchored completion action, Completion is a brief illustrated confirmation, and Log groups small illustrated memories by month.
- **Strengths and trade-offs.** Stronger identity through violet and “Go off script,” with concrete art and reachable controls. Short screens scroll, especially after showing Continue Quest. Flutter effort is medium for a safe-area shell, scroll preservation, pushed routes and a draggable sheet. Art needs upfront direction and coverage. Catalogue growth can reuse indoor and Explore scenes by activity family, such as food, making and walking, then vary crop and props. If photography replaces the illustrations, source portrait-friendly CC0 scenes of hands and activities with clean room for cropping, and retain provenance and any required releases.

## Fonts and assets

- **Georgia** uses the device-installed font, with generic serif fallback. Georgia is proprietary and no font files are distributed. Check embedding rights before bundling it for production, or choose an appropriately licensed alternative.
- **System UI sans** and generic sans use the platform’s installed fonts, typically San Francisco on iPhone. OS font terms apply. Use platform rendering and check terms separately before redistributing any font files.
- **Original prototype artwork** in `shared/art.js` and concept CSS includes the Editorial sun and hills and record, the Urban routes and stamp and geometric diagonals, and the Modern dusk landscape and indoor still life. These repository-authored compositions have no third-party asset licence or attribution requirement. Screenshots depict only prototype content. Quest copy is original mock text.
- **Contemporary Adventure artwork** in `scenes.js` and `app.js` is original repository-authored SVG artwork: a dusk walk, turntable, pastry, zine, bookshop, dance, climbing wall, tasting plates, gallery, wordmark symbol and interface icons. No third-party asset licence or attribution is required. The concept uses the system font stack above.
- **Production photography** needs separate rights clearance per image. The Modern scenes use local SVG and CSS placeholders during review.

## Recommendation

**Review Contemporary Adventure next.** It brings Urban’s confidence into the clearer navigation and optional setup that worked in Modern. The trade-off is more illustration work up front and an extra scroll on the smallest screen. On iPhone, check how quickly Surprise Me leads to a choice, whether each illustration reads at thumbnail size, and how the quest actions feel above the home indicator.
