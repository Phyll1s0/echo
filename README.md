# ECHO

Every step you take moves your past selves, too.

**[Play in your browser](https://phyll1s0.com/echo/)** — on desktop or phone.

ECHO is a minimalist, turn-based puzzle game built with Godot 4.8. Record a route, leave an echo, and work alongside your previous selves through forty-four rooms across eleven chapters and five optional Extra challenges. Take your time. The world advances only when you move.

Paper-white backgrounds, dark ink, and sparse dots frame the interface. The first four chapters explore pale green forests, blue seas, sandy hills, and a violet eclipse. Chapter V, **Nocturne**, shifts to black backgrounds and bright pieces. Chapter VI, **Wonderland**, adds coral-pink paper, a playable Ferris wheel with a switch at the axle, and a carousel controlled from another branch. Chapter VII, **Inferno**, pairs charcoal and ember orange with four groups of sinking lava tiles. The interface defaults to English, with Simplified Chinese available in Settings.

Chapter VIII, **Slipstream**, uses cool jade paper, broken orbits, and flowing lines. Paired portals and arrow currents change how far one beat can carry you. Start with [**29 Fold**](https://phyll1s0.com/echo/?room=26), or try the combined mechanisms in **31 Crossfade** and **32 Event Horizon**. These four rooms are directly accessible.

Each chapter has four rooms. [**05 Cloister**](https://phyll1s0.com/echo/?room=30) introduces the two-echo harmonies of Resonance. In Wonderland, [**21 Ferris Wheel**](https://phyll1s0.com/echo/?room=32) sends one rider through the axle and the other up the rim. **Chapter IX · Prism** opens with [**33 Kaleidoscope**](https://phyll1s0.com/echo/?room=31). In [**34 Rose Window**](https://phyll1s0.com/echo/?room=33), two echoes separate into the side petals, then meet at the central lens. **36 Triptych** closes the gallery.

[**07 Cloudbreak**](https://phyll1s0.com/echo/?room=36) follows two cloud banks. In [**18 Afterglow**](https://phyll1s0.com/echo/?room=35), both arms of a star lead through a three-beat sequence of doors. [**22 Sugar Spiral**](https://phyll1s0.com/echo/?room=34) curls two candy ribbons around a shared centre.

**Chapter X · Orbit** opens with [**37 Satellite**](https://phyll1s0.com/echo/?room=37). One solar wing opens the other before their signals reunite, a crescent bends around an empty sky, and paired stars exchange routes through portals. **40 Periapsis** closes the chapter with two intersecting rings and a signal that must fade at the right moment.

**Chapter XI · Nexus** opens with [**41 Aperture**](https://phyll1s0.com/echo/?room=41). In this pale laboratory, porcelain platforms surround coloured holographic bridges. An echo on the matching projector makes a bridge solid; as it leaves, the bridge dissolves. Use one recording to reach the next projector, untangle a reversed supply order in **42 Hologram**, power the two rings of **43 Reactor**, and cross between the portal docks of **44 Warp**. All eight new rooms are directly accessible; their opening rooms include animated guides.

Orbit uses a violet night sky and ivory pieces; Nexus uses pale mint paper, porcelain platforms, and dark graphite pieces. The light and dark palettes share the same signal meanings, with separate colours tuned for their backgrounds. A is amber, B is ice blue, and C is lavender. Plate letters and bridge labels remain visible, so colour is an additional cue. Powered spans brighten; ordinary floors stay quiet.

Four earlier rooms have also been recomposed: **03 Refrain** grows into paired leaves, **04 Relay Line** branches into a flower, **06 Two Voices** curls into two waves, and **15 Confluence** surrounds an inner chamber with an eclipse ring. Their layouts keep the required return visits, signal handoffs, and two-echo meetings. The two opening lessons remain compact.

Four more rooms now turn their chapter motifs into playable routes: [**08 Interlace**](https://phyll1s0.com/echo/?room=06) links two eddies through a shared channel; [**10 Tidal Shift**](https://phyll1s0.com/echo/?room=08) pours through an hourglass; [**14 Borrowed Light**](https://phyll1s0.com/echo/?room=12) meets at the top of a lantern; and [**19 Negative Space**](https://phyll1s0.com/echo/?room=16) spreads into a night moth. The lantern combines a lens, a reversing gate, and two bridge banks. The moth asks for both signals, then B alone, then A alone: each wing needs a different return route. Completed rooms stay completed; an incompatible unfinished route restarts with an explanation.

![Four playable compositions: tidal eddies, a sandglass, a lantern, and a night moth](docs/images/themed-rooms.png)

![Contrasting Orbit and Nexus palettes, with four redesigned early rooms below](docs/images/renewal.png)

![Eight playable boards: the four orbital compositions above and four holographic puzzles below](docs/images/orbit-nexus.png)

![Cloudbreak, Afterglow and Sugar Spiral as played in their chapter colours](docs/images/cloud-star-candy.png)

![The playable pink Ferris Wheel and four-petal Rose Window](docs/images/wheel-and-window.png)

![The paper-white home screen](docs/images/home.png)

![Four chapter landscapes: forest, ocean, desert, and eclipse](docs/images/landscapes.png)

## Run

Open `project.godot` in Godot 4.8 and press **F5**. On macOS and Linux, the launcher checks the engine version before opening the project. It uses the executable in `GODOT` if set, then `~/Applications/Godot 4.8.app`, then Godot on your PATH. On Windows run the Godot 4.8 executable directly.

```sh
./tools/godot --path .
```

To build the macOS app, install the Godot 4.8 export templates, then run these commands from the project directory. Extract `ECHO.zip` to get `ECHO.app`.

```sh
mkdir -p builds/macos
./tools/godot --headless --path . --export-release macOS builds/macos/ECHO.zip
```

## Web and mobile

The Web build uses the same Godot puzzle rules and includes both the campaign and Extra. It has a paper-white loading screen, download progress, retry handling, and a reduced-rendering fallback after graphics context loss. No download or account is required.

```sh
mkdir -p builds/web
./tools/godot --headless --path . --export-release Web builds/web/index.html
python3 tools/serve_web.py
```

Open the local URL printed by the server. Web export uses the single-threaded Compatibility renderer, so it works on GitHub Pages without cross-origin isolation headers. `web/shell.html` keeps safe-area insets and bounds the rendering resolution independently of layout size.

On touch devices, a four-way direction pad appears below the board in portrait, or beside it in landscape. Each press moves exactly one tile; holding never repeats. **Leave an Echo** and **Undo** sit beside the pad. On desktop, the pad is hidden and keyboard/mouse input remains available. Detection uses the browser's primary pointer, hover capability, and touch support; screen dimensions choose the layout, rather than treating every narrow window as a phone.

Each room remembers its own unfinished route, including pending edits. **Continue** opens the most recent campaign draft. The address follows the current room so refreshing a shared link returns to the puzzle you are playing. The browser uses IndexedDB and a per-room local storage copy to coordinate tabs. Clearing site data removes those saves.

The release is deployed at `/echo/` through the existing [personal-site repository](https://github.com/Phyll1s0/Phyll1s0.com), which verifies the exported files and their hashes before publishing.

![ECHO on a phone](docs/images/web-phone.png)

## Controls

| Action | Input |
| --- | --- |
| Choose a movement direction | Arrow keys, WASD, the touch direction pad, or an adjacent tile |
| Leave an echo | Enter or **Leave an Echo** |
| Undo one beat | Z, Backspace, or **Undo** |
| Open or close the timeline | Select the **Beat** counter or press Space |
| Inspect a mechanism | Select it on the timeline board, or press I to cycle through mechanisms |
| Preview a beat | Drag a track, or use Left and Right to scrub and Up and Down to change tracks |
| Restart the room, clearing all echoes and the current route | R or Pause → **Restart Room** |
| Edit the latest recording | Pause → **Edit Last Echo**, then undo steps or continue walking |
| Show recorded routes / reveal a hint | T / H |
| Pause / toggle fullscreen | Esc / F11 |
| Return to the page you entered from | The **←** in the upper-left corner; your current progress is saved |

The small GitHub mark in the upper-right corner of the home screen opens this repository in your browser. The gear beside it opens Settings. During play, use the pause icon or press Esc to open the sidebar. Settings has **Audio**, **Display**, and **Puzzle** tabs for music and effects levels, footsteps, fullscreen, motion, movement animation speed, room title duration, echo paths, and path contrast. Preferences save automatically. **How to Play** is available in Settings; room hints are available with H or **Hint** in the pause sidebar.

Choose **English** or **Simplified Chinese** in the language row at the top of Settings. Changes apply immediately and persist after restarting. Menus, chapter and room names, hints, instructions, and completion messages all follow the selected language. Switching languages preserves the current puzzle, pending echo edits, and undo history.

**Hint** starts with a nudge. **Example Route** shows separate arrows for each recording and the final walk. It highlights the next input while your route matches. After revealing the example, open Hint again to check your place. On small boards the counter also shows nearby door conditions. The question mark in **10 Tidal Shift** opens the bridge demonstration.

### Change one beat

Open **Timeline** to see when each echo reaches a plate, crosses a gate, takes a portal, or hits a switch. A ride through several tiles still takes one beat. Beyond your last move, the preview shows only recorded echoes. Your next move can still change what happens. Close the preview to return to the exact board you left.

**When does the gate open?** Select the door on the timeline board. The dots below the beat numbers mark when the door is open for your next move. Scrub across them to see which plates are still missing, whether a lens has both occupants, or which plate needs to clear. Select the same door again to release it. If you inspect a gate in the room first, the timeline will remember your selection.

Try a projection, a switch or a lava tile, too. A switch reveals the directions of its linked arrows. Lava marks the beats when a step onto that group would land safely. The preview only uses your own routes.

Select **You** to rewind your current route. Select an echo and a beat to edit that recording. After confirmation the game keeps the steps up to that beat and drops the later routes that depended on it. **Pause → Cancel Edit** restores your original plan, even after a reload, until you seal a new route or complete the room.

![Both echoes reach their plates together on beat 13 in Warp](docs/images/timeline.png)

The scenery responds briefly to your actions. A recording stirs the forest, a plate sends a ripple across the water, and a projector lights the edges of Nexus. Turn off **Motion** in Display to keep the scenery still.

![Settings with language, audio, display, and puzzle controls](docs/images/settings.png)

A small, unframed **?** in each chapter’s opening room explains its mechanics with short text and a looping miniature board. The guides follow your language setting, can be paused or advanced one step at a time, and start paused when Motion is off. Carousel also offers the new direction-switch guide.

Each room opens with its chapter and title, fading into the board over 1.5 seconds by default. Moving dismisses the title and takes your first step immediately.

Click a distant plate or hover over it to highlight its linked gates. Matching mechanisms receive local highlights, without wires crossing the board. Tap or click a door edge to read its complete conditions. In Nexus, inspect a distant holographic tile to reveal its projectors, or inspect a projector to highlight its matching spans. A door's small labels show its required plates; a minus still means that plate must be empty. Equivalent entrances share one condition above their exit. On the smallest landscape layouts, compact pips replace tiny gate and projection labels; their complete conditions remain inspectable. Hints progress from a nudge to a complete example route.

## Rules

- Every successful input starts with an orthogonally adjacent tile and advances one beat. Portals and currents can extend that move. Backtracking is allowed. Waiting, diagonal movement, and walking through walls are not. Invalid input does not advance time.
- There is no real-time limit. When you stop moving, the world stops.
- Leaving an echo records your current route and resets the room to beat zero. Every route starts at the same position, and actors can share a tile.
- An echo can still activate a plate on its final recorded beat. It disappears on the next beat; recordings do not loop or remain at their endpoints.
- Gates sit between tiles. Whether you can cross is determined by occupancy **before the move**, then the actors move and devices update.
- **L** is a lens, drawn as two overlapping circles. At least two selves must occupy it to open an L gate. That can be you and an echo, or two echoes elsewhere on the board. An echo's final recorded beat counts.
- In Nocturne, a minus sign marks an empty-plate condition. **−A** needs A empty before the move. **−L** needs a completely empty lens; even one echo keeps it shut. **B −A** requires B occupied and A empty at the same time. An echo can satisfy an empty-plate condition by leaving or fading, and undo restores the previous occupancy.
- Gates with multiple plate requirements need all of them active at once. Only the current player can finish a room by entering the outlined square.
- Arrow gates allow passage only in the indicated direction, then reverse when crossed. Multiple actors crossing the same gate on one beat reverse it only once.
- In Inferno, lava rotates through four groups, one per successful move. Dot counts identify each tile’s group, and the cycle above the board marks the current group and the next one to sink. A move must land on a tile that is safe **after** the rotation. A submerged tile can rise as you enter it. Invalid input costs no beat; undo, recordings, and saves restore the exact phase.
- Round arrow switches reverse their linked one-way doors. These doors keep their direction when crossed; only a switch visit changes them. Echoes can operate a switch remotely, and simultaneous visits flip it once. Inspect a switch to see which doors it controls.
- Stepping onto a diamond swaps the raised and folded bridge banks. You can enter a raised bridge and leave a folded bridge beneath you. Movement uses the bank state at the start of the beat. Multiple actors triggering the shared switch bank on one beat swap it only once.
- In Nexus, coloured broken corners mark **holographic bridges**. Their labelled projectors must all be occupied before you enter. A lens projector requires two occupants. When power disappears beneath you, you may still step onto another passable tile. A row of connected tiles shares one label, and the light fades with the move.
- Echoes follow their original recorded routes even after gates or bridges change, and still trigger devices. Each round starts with the initial device state. Undo restores the arrow directions and bridge banks for that beat.
- Matching broken rings labelled **I** or **II** are paired portals. Enter one to appear at the other end on the same beat. Arriving at the exit does not bounce you back. Hover over or inspect a ring to highlight its partner. An overlaid lens or current sits inside the outer portal arcs.
- **Arrow currents** carry you in their indicated directions until an ordinary tile. You cannot stop or steer halfway through. A portal exit can feed into a current and another portal; the whole chain is still one beat, and each echo advances only once. Hovering over an adjacent entry previews the path and final landing.
- Every intermediate tile and edge must be passable before a transported move commits. Gates use occupancy and bridge/arrow state from before the input; lava uses the next beat's phase. Any obstruction cancels the whole move. Crossed devices update once at the end, and transported echoes retain the exact recorded path and device visits. Forced loops and routes ending back at the starting tile are rejected.
- Undo restores actors, echoes, and gates. At the start of a round, it takes back the latest recording. The timeline can reopen any recording directly.
- Campaign progress, the current round, and preferences are stored in Godot's `user://progress.json`. Saved routes are validated by replaying every step. Restarting a room keeps completed campaign progress.

## Chapters and rooms

In **Chapters**, swipe vertically, use the mouse wheel, or press ↑/↓ to browse. The reel follows your finger directly. Long swipes travel across chapters; a quick release adds a short glide. The mouse wheel and trackpad accumulate travel and snap when you stop. The centred chapter stays large while its neighbours fade into the surrounding space. Tap a chapter or press Enter to see its rooms; returning restores the same selection. **09 Turnabout**, **13 First Contact**, and **17 Hush** are available as direct chapter entries. Subsequent rooms unlock in order. Wonderland and Inferno rooms are directly accessible.

![The chapter index](docs/images/chapters.png)

| Chapter | Room | What to discover |
| --- | --- | --- |
| I · Afterimage | 01 First Trace | Let your past self open a gate for you |
|  | 02 Scenic Route | Take a two-step detour to arrive at the right beat |
|  | 03 Refrain | Circle one leaf to send the second signal while your other self crosses the next |
|  | 04 Relay Line | Open the flower stem with A, then circle its centre while the echo travels to B |
| II · Resonance | 05 Cloister | Give two echoes the outer posts and choose a path through four mirrored courtyards |
|  | 06 Two Voices | Let A admit you to the crest, then return A while B arrives from the other wave |
|  | 07 Cloudbreak | Synchronise the high crest and the low cloud shelf |
|  | 08 Interlace | Open the far eddy with an earlier recording, then light both crests together |
| III · Flux | 09 Turnabout | Cross a reversed arrow gate to activate two plates in order |
|  | 10 Tidal Shift | Circle the switch to open the hourglass waist, then restore its lower fan |
|  | 11 Crosscurrent | Offset two routes by two beats and share a single device trigger |
|  | 12 Counterpoint | Alternate bridge banks, then bring both echoes to the exit plates |
| IV · Penumbra | 13 First Contact | Meet your past self at a lens from the opposite branch |
|  | 14 Borrowed Light | Turn the lantern gate, meet at its lens, then send the echo back to switch the bridges |
|  | 15 Confluence | Split around the eclipse, enter its inner chamber, then reunite both echoes on the upper lens |
|  | 16 Totality | Record crossings on raised bridges, then replay them across folded bridges to reach separate plates |
| V · Nocturne | 17 Hush | Open one gate with an echo, then let it fade before an empty-plate gate |
|  | 18 Afterglow | Thread three doors on either arm of the star as A lights, B lights, then A stays dark |
|  | 19 Negative Space | Use the moth wings to supply A + B, then B without A, then A without B |
|  | 20 Coda | Separate, meet, and disappear to satisfy three gates in sequence |
| VI · Wonderland | 21 Ferris Wheel | Send one rider to the axle and opposite cabin while the other climbs the rim |
|  | 22 Sugar Spiral | Send an echo around the rim while you take the inner spiral to the candy centre |
|  | 23 Carousel | Enter a ring, then let an outside echo reverse its exit door |
|  | 24 Escapement | Combine a lens meeting, arrow reversal, and bridge swaps |
| VII · Inferno | 25 Cinder Walk | Read the next sinking group and choose between crossings |
|  | 26 Afterburn | Meet on a lens, then time a safe echo return to A |
|  | 27 Furnace | Coordinate a remote switch, four exit doors, two plates, and the lava cycle |
|  | 28 Damnation | Occupy both plates to enter, then let A fade while B returns |
| VIII · Slipstream | 29 Fold | Cross between islands in one beat, then let an echo hold the distant plate |
|  | 30 Short Circuit | Ride two currents around a bend as your echo crosses from A to B |
|  | 31 Crossfade | Meet at a portal lens, raise b for the second recording, then switch the bridge back yourself |
|  | 32 Event Horizon | Chain two portal pairs, record a causal visit to B, then end A while B returns |
| IX · Prism | 33 Kaleidoscope | Read the clockwise frame, fold across the inner ring, and choose either approach to the central exit |
|  | 34 Rose Window | Split the reflections between two petals, then reunite them on the central lens |
|  | 35 Understudy | Let one echo fade while the other returns to a plate |
|  | 36 Triptych | Coordinate three recordings across the upper gallery and a remote switch |
| X · Orbit | 37 Satellite | Use A to record the right wing, then return A for the final two-signal rendezvous |
|  | 38 Crescent | Let A admit you to the inner curve, then revisit B as you reach the far tip |
|  | 39 Binary | Cross isolated orbits through portals to power both approaches to the shared exit |
|  | 40 Periapsis | Enter the rings with both signals present, then let one disappear |
| XI · Nexus | 41 Aperture | Record A to reach B, then replay B to light the central iris |
|  | 42 Hologram | Supply B, then A, then C by revisiting earlier projectors and adjusting on the landing rows |
|  | 43 Reactor | Enter the outer ring under one signal, then power the core with two |
|  | 44 Warp | Cross both portals, light the far dock, then bring both signals back together at the core |

![Chapter V · Nocturne](docs/images/room-17.png)

The former Extra rooms X01–X03 are now **24 Escapement**, **35 Understudy**, and **36 Triptych**. Triptych now closes Prism. Existing completion records transfer automatically, and opening a moved room resumes its old unfinished draft. [**23 Carousel**](https://phyll1s0.com/echo/?room=21) adds a remote direction switch and two routes around its central ring. An echo must change the doors after you enter, then both recordings must reach the exit plates.

[**Chapter VII · Inferno**](https://phyll1s0.com/echo/?room=22) adds four standalone entries. Furnace has four playable approaches to its central exit. Damnation offers a shorter upper crossing and a longer lower ring, with different recording plans. Its first room includes an animated lava guide.

### Extra

Open **Chapters → Extra** to play any challenge immediately. Each saves its own unfinished routes. **Home → Continue** takes you back to the campaign.

![Pendulum's clock face, Caldera's lava rim and Astrolabe's concentric arcs](docs/images/extra-challenges.png)

The three newest challenges combine mechanics from the later chapters. Each has at least two verified solutions.

- [**X06 Pendulum**](https://phyll1s0.com/echo/?room=X06) · One echo swings between two brass weights. Send the other up a current and bring it back through the portal. Which way around the clock will you go?
- [**X07 Caldera**](https://phyll1s0.com/echo/?room=X07) · Three echoes can light a path into the crater. Time the switch so you can slip past the first arrow just as the others reverse.
- [**X08 Astrolabe**](https://phyll1s0.com/echo/?room=X08) · Two echoes meet at a lens across the dial from the third. Once you reach the inner ring, the echo that leaves decides which exit opens.

In [**X04 Switchyard**](https://phyll1s0.com/echo/?room=X04), two recordings can support three distinct approaches to a central exit, each requiring a different pair of plates.

[**X05 Paradox**](https://phyll1s0.com/echo/?room=X05) builds a chain of three recordings. A opens the route to B. Together they open the C chamber. Two echoes meet on L while the third visits C to let you through. Each of the three exit doors needs two plates occupied and the remaining plate empty. Three verified plans each enable only one exit, even with unlimited extra moves.

Campaign numbers follow play order. Share permanent room links from this guide. Original `?room=` links and saves still use permanent IDs. The catalog order sets the chapter menus and the next room. Room data and example solutions live in `data/levels.json` and `data/extra.json`. These routes verify that each room is solvable; players can find their own solutions. To launch a specific room during development, use `godot --path . -- --number=6`.

In map data, `*` marks switches belonging to the shared bridge bank. Tiles `a` and `b` represent initially raised and folded bridges. Each coordinate pair in `turnstiles` defines an arrow gate's initial direction.

A gate's `requires` array lists plates that must be active, while `vacant` lists plates that must be empty. Both sets of conditions apply together. A lens in `requires` needs at least two occupants; a lens in `vacant` needs zero.

In Slipstream maps, `^`, `v`, `<`, and `>` are currents. A `portals` entry has an `id`, `a`, and `b`; its endpoints can overlay a lens or current. Session format 2 stores the original direction inputs alongside each beat's landing coordinates so replay reconstructs chains without guessing. Format 1 saves from earlier versions still load.

In Nexus maps, `projections` contains groups of `cells` and `requires`. Coordinates refer to existing floor tiles; requirements use the same plate IDs as gates. Each landing in a transport chain checks its projector occupancy before the move. Projection power is derived from actors, so it needs no separate save state.

## Validation

```sh
python3 tools/check.py
python3 tools/check.py --visual
```

An independent Python model checks maps and example solutions, then searches for the shortest final route with the supplied recordings. It verifies that every room requires an echo and that every two-echo room has no one-echo solution. Godot tests check chapter guides, remote direction switches, migrated Extra saves, and replay all solutions through both the rules model and actual keyboard and pointer input, covering fading, simultaneous crossings, empty-plate gates, missed timing, undo, editing, pause, saves, and window layouts. Empty-plate checks include delayed departures, a lens with one remaining occupant, and gates closing again after undo. Visual captures are written to `builds/`; test saves are isolated from player progress.

Phone checks exercise every room at 320×568, 390×664, 844×390, 844×300, 750×279 (landscape safe area), and 768×1024. Browser tests use real touch and keyboard events, verify echo completion and undo, rotate during a round, switch languages, reload saved progress, and check loading failure handling.

```sh
./tools/godot --headless --path . --script tests/test_mobile.gd
./tools/godot --headless --path . --script tests/test_timeline.gd
# With Playwright installed and the preview server running:
node tools/check_web.cjs
BROWSER=webkit node tools/check_web.cjs
node tools/check_transport_web.cjs
ECHO_ROOMS=X06,X07,X08 node tools/check_transport_web.cjs
node tools/check_timeline_web.cjs
```

Set `ECHO_ROOMS=37,38,39,40,41,42,43,44` to run the browser route check on both new chapters. Design checks also prevent the old central shortcut in Binary, require earlier recordings to reach B in Satellite and Aperture, and reject the straight projector route in Hologram. When a redesigned room cannot replay an older draft, it starts a new route with an explanation; completed progress is retained. Projection-specific tests cover extinguishing beneath a player, lens power, portal landings, blocked currents, restart, undo, and reload.

Use `ECHO_ROOMS=35,34,22,27,28,44` to test the revised rooms 18, 22, 25, 30, 31 and 44. The oracle checks that a late return to A blocks Afterglow, that both signals matter in Sugar Spiral and Short Circuit, and that Warp needs both portals and a second visit to A.

Use `ECHO_ROOMS=06,08,12,16` for rooms 08, 10, 14 and 19. The oracle verifies a second complete plan through Interlace's lower loops, rejects a single switch visit in Tidal Shift, and freezes each device family separately to prove that Borrowed Light needs both bridge switching and arrow reversal. Negative Space rejects an early-ending A and a late-ending B. Removing its empty-B condition admits the latter, demonstrating that the final handoff matters.

Set `BROWSER_EXECUTABLE` if using a locally installed browser, and `ECHO_URL` to test a deployed build. `--touch` enables the pad in the native game for layout inspection.

The browser check completes the four Slipstream rooms and the composed rooms (05, 21, 33 and 34) with touch input and the last selected room with keyboard input, including undo and reload after a move. Rule tests also check blocked intermediate edges, lava, folded bridges, forced loops, portal animations, and device events along recorded currents. Composition checks cover condition placement across window sizes, inspection without changing a recording, and alternate routes through Kaleidoscope, Ferris Wheel, and Rose Window.

English and Chinese interface checks cover saved language preferences, every room's text, minimum window layouts, and undo or cancellation after changing language during an echo edit. Chinese translations live in `i18n/zh_CN.po`; internal room identifiers and saves are language-independent.

For rooms with devices, search states include arrow directions and bridge banks. Rooms 09–11 are checked in separate recording and playback worlds, including searches with either device type frozen. Room 12 checks the three required exit positions and the areas that become inaccessible or trap the first switch user when devices cannot change. Room 16 also checks whether the active bridge bank allows live actors to return from the lens to the plates, establishing why replaying recorded crossings over folded bridges is necessary.

## Audio

**Stillwater** is an original 96-second stereo loop of soft piano, slow strings, and distant answering phrases. It plays continuously across the home screen, rooms, and pause menus. In **Settings → Audio**, adjust **Music** and **Effects** independently. Set Music to zero to mute it, or toggle **Footsteps** to control movement sounds separately.

## Assets

Godot draws the geometric marks and landscapes. Short effects are synthesized by `tools/make_assets.py`, with three subtle movement sounds played in rotation. The score is bundled with the game and can be regenerated from its notation with `uv run tools/make_music.py`.

Poppins is distributed under the SIL Open Font License in `assets/fonts/poppins-OFL.txt`. The bundled Chinese subset is preferred, with a system fallback on native platforms.

The bundled Noto Sans SC subset provides Chinese text in browsers, where system fonts are unavailable. It is licensed under the SIL Open Font License in `assets/fonts/noto-OFL.txt`. After adding translations, run `uv run tools/subset_font.py` to refresh its glyphs.
