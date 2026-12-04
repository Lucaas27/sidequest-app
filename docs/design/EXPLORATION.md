# Sidequest visual exploration

**Proposed.** [Compare the interactive prototypes](../../design/prototypes/index.html). All four use the same quests. The extension screens show how each system would carry into the rest of the experience.

## Review round 1

The iPhone review left all three directions Proposed.

- **Editorial lifestyle** had tasteful colour and composition. It felt traditional and subdued, like a magazine or boutique hotel site.
- **Urban adventure** had the strongest identity. “Go off script” and the confidence resonated. Neon, heavy borders, large uppercase type and graphics felt closer to streetwear or a festival.
- **Modern discovery** had the strongest usability foundation. Rounded cards, optional filters and clear actions worked, while the muted identity could fit wellness or hiking.
- **Across all three**, Discover felt like a landing page. Tight type, uneven empty space and abstract art pulled attention away from the quests. The next concept needs an anchored, clearly selected icon tab bar, a single place for Saved and more natural app interactions.

## Review round 2

**Concept 4 is the preferred foundation for refinement, not approved.** The user found its look too close to wellness, habit tracking or children’s learning products. Keep its navigation, discovery and Reveal flow. This round explores a stronger wordmark, adult editorial art and a warmer, more deliberate use of colour.

### Same layout, three visual treatments

- **A · Tangerine.** Warm sand, burnt tangerine `#B84221`, Manrope display and the Detour mark. Warm-graded photos bring the featured moments into focus. This is the most balanced expression of the brand.
- **B · Cobalt & orange.** The original cobalt `#3548EB`, tangerine `#FF7846` and off-white `#F4F1E9`, with Space Grotesk and the Detour mark. Cobalt leads on actions and orange sits on the edge of the invitation. Contrast in the photos is a little stronger.
- **C · Oxblood.** Oxblood `#7E273A` and natural paper, with Instrument Serif headlines, the Open Door mark and layered illustrations. Fine grain, warm light and material details give the walk, bakery and zine scenes a print quality. The other six scenes use the same light and texture over their activity illustrations.

Typography, marks and art direction change while content, controls and layout stay shared. The two original symbols are [Detour](../../design/prototypes/concept-4-refined/assets/detour.svg), a branching path, and [Open Door](../../design/prototypes/concept-4-refined/assets/door.svg), a threshold with an arrow.

### References and asset strategy

- **Airbnb Experiences, the app’s Experiences tab.** Use a concrete scene to make the activity imaginable before the supporting details. Sidequest applies that principle to two small invitations and one larger Reveal image. [Airbnb Experiences](https://news.airbnb.com/en-uk/2025-summer-release-now-you-can-airbnb-more-than-an-airbnb)
- **Spotify, playlist cover art on mobile.** Give different moods an individual image while keeping the surrounding controls consistent. [Spotify cover art](https://newsroom.spotify.com/2024-10-22/create-cover-art-playlists-custom-beta/)
- **Rapha, beginner ride photography.** Show the social moment and the people participating, with action and gesture in the frame. Use that approach for locally plausible, small-scale adventures. [Rapha ride photography](https://media.rapha.cc/image/upload/v1764774884/graphics/Rapha_Impact_Report_2025.pdf#page=21)

**Proposed production approach.** Build a local library by activity family first, such as food, making, walking, sport and culture. Tag by mood, indoor/outdoor setting and crop safe region. Grade for warm highlights and natural skin tones, carry a focal position per image, and use a restrained edge shade where needed. Pick a small set of photos per family and reuse across quests only where the activity still reads correctly. Use a layered illustration as the fallback for families with limited photo coverage. These prototypes use three photos in A and B, and illustration for the other six quests and for all of C. Flutter layout effort stays close to Concept 4. Photography increases the effort to curate, crop and clear rights. Illustration increases the effort to set and maintain a visual standard.

## Review round 3

**B · Cobalt & orange is the preferred visual foundation, not approved production design.** Tangerine came second. Oxblood felt too traditional and serious. B v2 keeps the Concept 4 flow and changes the brand treatment. Cobalt fills the invitation, orange carries the main Discover action, and warm paper gives the rest of the screen room. Soft mood tiles, borderless photo cards and quiet metadata give each component a distinct role.

The [Loop](../../design/prototypes/concept-4-cobalt-v2/assets/loop.svg) is now a cobalt app tile holding a winding route and an orange sun, so it no longer reads as a road sign. The wordmark is a lighter slanted Space Grotesk with a cobalt initial and an orange full stop. The [Side Door](../../design/prototypes/concept-4-cobalt-v2/assets/side-door.svg) uses overlapping shapes to suggest a way in. Switch Loop and Side Door in the dark prototype toolbar. The slanted Space Grotesk wordmark is the same in both. Loop is the proposed default.

**Photo direction.** All nine quests have a local photo used across Discover, Reveal and supporting screens where the quest appears. One contrast grade and a cobalt edge shade tie the set together. Each image has a focal position to protect the activity in narrow cards and wide crops. For production, tag by activity family (walks, food, making, music, movement and culture), mood and setting. Reuse a photo only when it depicts the relevant activity, or use a text-led card until suitable imagery is cleared. Keep source, author, licence, crop and releases with each asset. The dance photo is stylised and the tasting photo shows a full table. For production, look for candid dancing in everyday clothes and two small plates being assembled at home.

**Round 3 refinement (Proposed).** The Reveal is now an expressive cobalt panel with a full-bleed photo, an orange category chip, cream type and an orange Accept action. Discover keeps the cobalt hero with the orange Surprise action. The navigation bar and action area use a soft shadow instead of a border, and the active tab is a solid cobalt pill. Featured cards use peach and periwinkle surfaces, and mood tiles are soft coloured surfaces with one outline icon set and no emoji. Layout and flow are unchanged.

- **Strengths.** Orange reads as a deliberate partner to cobalt. Controls, featured quests, primary actions and metadata sit on distinct surfaces. Photos lead.
- **Weaknesses.** The cobalt panel is heavy for long descriptions. Photo quality and variety decide how well it holds up.
- **Build effort.** Medium Flutter effort. Tokens for two colours plus tints, one icon family, one photo grade, and a reusable cobalt hero panel.
- **Imagery and category strategy.** One photo per quest, a shared grade and cobalt edge shade, and a focal point per image. Photos are tagged by activity family and mood, so hundreds of quests can reuse a family image where it depicts the activity, with a text-led card as the fallback.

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
- **Refinement fonts.** Manrope by the Manrope Project Authors, Space Grotesk by the Space Grotesk Project Authors and Instrument Serif by the Instrument Serif Project Authors. Each is locally bundled from [Google Fonts](https://github.com/google/fonts/tree/main/ofl) under SIL OFL 1.1, with its licence in the asset folder.
- **Original refinement assets.** The Sidequest wordmark treatments, Detour and Open Door symbols, mood icons, and scene layers are repository-authored. They have no third-party asset licence or attribution requirement. Clear the chosen mark for production trademark use.
- **Refinement photos.** All are locally stored JPEGs under the [Unsplash License](https://unsplash.com/license). `bakery.jpg` is by [hello aesthe](https://unsplash.com/photos/a-croissant-and-coffee-with-a-city-view-gVD_rHpXEdE), `blue-hour.jpg` by [MAK](https://unsplash.com/photos/two-people-walk-on-a-city-street-at-dusk-pTzwnVM6Id8), and `zine.jpg` by [Darien Attridge](https://unsplash.com/photos/person-working-on-a-craft-project-with-paper-and-tools-fPRQPKPZmlE).
- **Cobalt v2 photos.** All nine 960 px JPEGs are stored under `concept-4-cobalt-v2/assets/` and use the [Unsplash License](https://unsplash.com/license). The names below link to their source pages.
  - `blue-hour.jpg` — [MAK](https://unsplash.com/photos/two-people-walk-on-a-city-street-at-dusk-pTzwnVM6Id8)
  - `listening-bar.jpg` — [Alice Kotlyarenko](https://unsplash.com/photos/a-turntable-sitting-on-top-of-a-table-next-to-a-lamp-nOyJzEmlRz4)
  - `bakery.jpg` — [hello aesthe](https://unsplash.com/photos/a-croissant-and-coffee-with-a-city-view-gVD_rHpXEdE)
  - `zine.jpg` — [Darien Attridge](https://unsplash.com/photos/person-working-on-a-craft-project-with-paper-and-tools-fPRQPKPZmlE)
  - `shelves.jpg` — [Uran Wang](https://unsplash.com/photos/person-browsing-books-on-a-shelf-rOuaYXkvM6E)
  - `dance.jpg` — [Carrie Borden](https://unsplash.com/photos/a-person-dancing-in-a-room-CXGw8qj3alU)
  - `climb.jpg` — [Beta Boulders](https://unsplash.com/photos/young-woman-bouldering-on-an-indoor-climbing-wall-7luvAhiLVLc)
  - `tasting.jpg` — [Zac Cain](https://unsplash.com/photos/a-table-is-set-with-candles-plates-and-food-X-LuIwDPeIo)
  - `gallery.jpg` — [Sou Jest](https://unsplash.com/photos/person-viewing-gallery-artwork-vSmLpJij-AM/)
- **Cobalt v2 marks.** Loop (redrawn this round) and Side Door are original repository-authored SVGs with no third-party asset licence. Clear the chosen mark for production. Cobalt v2 reuses the local OFL Manrope and Space Grotesk fonts.
- **Production photo clearance.** Keep a rights record for each file and check recognisable people, property, artworks and marks before shipping. Use commissioned or cleared replacements where releases are uncertain. Crop the dusk image to the walkers for the prototype, and favour a regional, sign-free scene for production.

## Recommendation

**Review B v2 with Loop first.** Compare it with the original B on the same Discover and Reveal screens. Focus on whether orange carries the invitation and whether the photo set feels consistent. Try Side Door in the same header before choosing a mark.

## App implementation notes

- The Flutter app's quest imagery is original illustration drawn in code (`QuestIllustration`, a `CustomPainter` per quest category). It is a repository-authored fallback: no photographs and no image assets.
- Wide windows hold the app in one centred 430 px column on a neutral surface. Below 430 px the layout fills the width.
- The third bottom-nav tab is labelled "Log".
