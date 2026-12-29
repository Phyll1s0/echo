# ECHO

**[Play in your browser](https://phyll1s0.com/echo/)** · [How I designed the rooms](docs/blog/echo.md) · [24-second demo](docs/demo/ECHO-en.mp4) · [中文演示](docs/demo/ECHO-zh.mp4)

Every step you take moves your past selves, too.

Walk up to a pressure plate and leave an echo. This time, head for the gate. Your echo takes the old route and opens it for you.

![In First Trace, the ring retraces two steps up to plate A while the dot walks right through the gate.](docs/blog/media/first-echo.gif)

ECHO is a turn-based puzzle game made in Godot 4.8. Play 44 rooms across 11 chapters, plus five optional Extra challenges. Take as long as you like between moves. The game starts in English. Choose **中文** in Settings to play in Simplified Chinese.

## What changed in 0.28

- Get stuck at the gate in [Scenic Route](https://phyll1s0.com/echo/?room=02) after your echo leaves A? [Look back in the timeline](docs/demo/scenic-en.gif) to see when it was lit. You can inspect the missed beat without losing your place.
- Step through the **?** guides in either language. In [Satellite](https://phyll1s0.com/echo/?room=37), the example shows how the first echo helps you record the second.
- **Understudy** now comes before **Rose Window** in Prism. Existing links, progress and recordings follow the room.
- An open circle marks an unfinished Extra. After clearing [Pendulum](https://phyll1s0.com/echo/?room=X06) or [Astrolabe](https://phyll1s0.com/echo/?room=X08), try reaching the same exit from the other side. Either entrance earns the full win.

## Play

| Action | Keyboard | Mouse or touch |
| --- | --- | --- |
| Move | Arrow keys or WASD | Choose a neighbouring tile or tap the direction pad |
| Save a route and return to the start | Enter | **Leave an Echo** |
| Undo one move | Z or Backspace | **Undo** |
| Open the timeline | Space | Select **Beat** |
| Preview a beat or another recording | Left / Right or Up / Down | Drag across a track or tap it |
| Inspect a gate, plate or other device | I cycles through them | Select it on the board or in the timeline |
| Get a hint | H | Pause → **Hint** |
| Show recorded paths | T | Settings → **Puzzle** |
| Restart and clear every recording in this room | R | Pause → **Restart Room** |
| Pause or go back from a dialog | Esc | Pause icon or back arrow |
| Toggle fullscreen | F11 | Settings → **Display** |

The **←** in the upper left of a room returns to the page you came from. The **?** in a chapter’s opening room plays a short demonstration. Pause it or choose **Next Step** to see what changes. With **Motion** off, guides start paused.

**Hint** gives you a clue. Ask again for more detail. **Example Route** shows the inputs for each echo and the final walk, with your next move marked while your route matches. Other solutions count too.

### Change one beat

Tap **Beat** or press **Space**. Choose a gate and look for dots under the beat numbers. A dot means the plates are ready for the move leaving that beat. On a one-way gate, check the arrow as well. Select the gate again to clear the marks.

![In First Contact, the timeline shows one occupant on L at beat four and both at beat six. Closing it returns to the same position.](docs/demo/timeline-en.gif)

- **Look back.** Scrub a track to see the board at that beat. Past the end of your own route, the preview shows only recorded echoes. Exit with the back arrow, Space or Esc to return without changing a move.
- **Rewind.** Choose **You** and an earlier beat to cut the current walk there.
- **Change a recording.** Choose an echo and a beat. Confirm to keep the route through that beat and remove later routes that may have depended on it. For the latest echo you can also use **Pause → Edit Last Echo**.
- **Change your mind.** Use **Pause → Cancel Edit** before you save a new recording or finish the room. Even after a reload, it restores the original plan.

## How the board works

A successful move takes one beat. Every beat you must move up, down, left or right. You can double back. A blocked move costs nothing. Only the solid dot can finish a room by entering the outlined square.

Leaving an echo resets the beat and devices. Each echo follows its recording, even if a gate closes or a bridge folds. It can still trigger switches. It stays on the board for its last step and fades on the next beat.

**Gates check the board before you move.** If your echo reaches A on beat two, cross its gate on your third move. That still works if the echo fades as you cross.

<details>
<summary>Plates, lenses, arrows, bridges, lava and transport</summary>

| Mark | Rule |
| --- | --- |
| A, B, C | A plate stays lit while someone stands on it. A + B needs both at once. |
| L | Two overlapping circles mark a lens. At least two of you must stand there together. Two echoes count. |
| −A, −L | Leave the plate or lens completely empty. Even one echo on L keeps −L shut. |
| Arrow gate | Cross in the arrow’s direction. The arrow reverses after you cross. |
| Round arrow switch | A visit reverses linked one-way doors. Crossing one of those doors leaves its direction alone. |
| Diamond | Swaps the raised and folded bridges. You can step off a bridge that folds beneath you. |
| Broken corners | A holographic bridge needs its projectors lit before you enter. You can leave if it goes dark under you. |
| Numbered dots | Lava groups take turns sinking. The triangle marks the next group. Your landing must be safe **after** the cycle advances. |
| Broken rings | Matching portal numbers connect distant tiles. Arriving at the far ring doesn’t send you straight back. |
| Current | Arrows carry you to the next ordinary tile. You can’t steer midway. A whole chain of currents and portals takes one beat. |

Every edge of a ride must be passable. A blocked segment, a forced loop or a return to the starting tile cancels the whole move. If several actors trigger the same device on one beat, it changes once. Undo restores the previous positions and device states. At beat zero, Undo takes back the most recent recording.

</details>

## Chapters and rooms

Swipe, scroll or use ↑ and ↓ to browse chapters. Select a name or press Enter to see its rooms. Room numbers reflect the order in the menu. The links below use permanent IDs so they keep working when rooms move.

![Six puzzle layouts, including the star in Nocturne, the Ferris wheel in Wonderland and the satellite in Orbit.](docs/blog/media/chapters.png)

<details>
<summary>All 44 campaign rooms and a clue for each</summary>

| Chapter | Room | What to discover |
| --- | --- | --- |
| I · Afterimage | [01 First Trace](https://phyll1s0.com/echo/?room=01) | Let your past self open a gate for you |
|  | [02 Scenic Route](https://phyll1s0.com/echo/?room=02) | Take a two-step detour to arrive at the right beat |
|  | [03 Refrain](https://phyll1s0.com/echo/?room=03) | Loop around one leaf while your other self crosses the next |
|  | [04 Relay Line](https://phyll1s0.com/echo/?room=04) | Open the stem with A, then loop through the flower as your echo travels to B |
| II · Resonance | [05 Cloister](https://phyll1s0.com/echo/?room=30) | Send an echo to each end of the cloister |
|  | [06 Two Voices](https://phyll1s0.com/echo/?room=05) | Return to A just as another echo reaches B |
|  | [07 Cloudbreak](https://phyll1s0.com/echo/?room=36) | Synchronise the high crest and the low cloud shelf |
|  | [08 Interlace](https://phyll1s0.com/echo/?room=06) | Open the far eddy with an earlier recording, then light both crests together |
| III · Flux | [09 Turnabout](https://phyll1s0.com/echo/?room=07) | Reverse the arrow on a crossing, then use it on the way back |
|  | [10 Tidal Shift](https://phyll1s0.com/echo/?room=08) | Circle the switch to open the hourglass waist, then restore its lower fan |
|  | [11 Crosscurrent](https://phyll1s0.com/echo/?room=09) | Offset two routes by two beats and share a single device trigger |
|  | [12 Counterpoint](https://phyll1s0.com/echo/?room=10) | Alternate bridge banks, then bring both echoes to the exit plates |
| IV · Penumbra | [13 First Contact](https://phyll1s0.com/echo/?room=11) | Meet your past self at a lens from the opposite branch |
|  | [14 Borrowed Light](https://phyll1s0.com/echo/?room=12) | Turn the lantern gate, meet at its lens, then send the echo back to switch the bridges |
|  | [15 Confluence](https://phyll1s0.com/echo/?room=13) | Split around the eclipse, enter its inner chamber, then reunite both echoes on the upper lens |
|  | [16 Totality](https://phyll1s0.com/echo/?room=14) | Record crossings on raised bridges, then replay them across folded bridges to reach separate plates |
| V · Nocturne | [17 Hush](https://phyll1s0.com/echo/?room=15) | Open one gate with an echo, then let it fade before an empty-plate gate |
|  | [18 Afterglow](https://phyll1s0.com/echo/?room=35) | Thread three doors on either arm of the star as A lights, B lights, then A stays dark |
|  | [19 Negative Space](https://phyll1s0.com/echo/?room=16) | Light both wings, then B alone, then A alone |
|  | [20 Coda](https://phyll1s0.com/echo/?room=17) | Separate, meet, and disappear to satisfy three gates in sequence |
| VI · Wonderland | [21 Ferris Wheel](https://phyll1s0.com/echo/?room=32) | Send one rider to the axle and opposite cabin while the other climbs the rim |
|  | [22 Sugar Spiral](https://phyll1s0.com/echo/?room=34) | Send an echo around the rim while you take the inner spiral to the candy centre |
|  | [23 Carousel](https://phyll1s0.com/echo/?room=21) | Enter a ring, then let an outside echo reverse its exit door |
|  | [24 Escapement](https://phyll1s0.com/echo/?room=18) | Combine a lens meeting, arrow reversal, and bridge swaps |
| VII · Inferno | [25 Cinder Walk](https://phyll1s0.com/echo/?room=22) | Read the next sinking group and choose between crossings |
|  | [26 Afterburn](https://phyll1s0.com/echo/?room=23) | Meet on a lens, then time a safe echo return to A |
|  | [27 Furnace](https://phyll1s0.com/echo/?room=24) | Meet your second echo on L while the first takes care of the switch |
|  | [28 Damnation](https://phyll1s0.com/echo/?room=25) | Occupy both plates to enter, then let A fade while B returns |
| VIII · Slipstream | [29 Fold](https://phyll1s0.com/echo/?room=26) | Cross between islands in one beat, then let an echo hold the distant plate |
|  | [30 Short Circuit](https://phyll1s0.com/echo/?room=27) | Ride two currents around a bend as your echo crosses from A to B |
|  | [31 Crossfade](https://phyll1s0.com/echo/?room=28) | Meet at a portal lens, raise b for the second recording, then switch the bridge back yourself |
|  | [32 Event Horizon](https://phyll1s0.com/echo/?room=29) | Link two portal pairs and let A go dark before the last crossing |
| IX · Prism | [33 Kaleidoscope](https://phyll1s0.com/echo/?room=31) | Follow the frame or take the inner ring to the centre |
|  | [34 Understudy](https://phyll1s0.com/echo/?room=19) | Meet on the lens while recording the second route |
|  | [35 Rose Window](https://phyll1s0.com/echo/?room=33) | Split between two petals, then bring both echoes to the central lens |
|  | [36 Triptych](https://phyll1s0.com/echo/?room=20) | Coordinate three recordings across the upper gallery and a remote switch |
| X · Orbit | [37 Satellite](https://phyll1s0.com/echo/?room=37) | Visit A to help record B, then return to A to open the exit |
|  | [38 Crescent](https://phyll1s0.com/echo/?room=38) | Let A admit you to the inner curve, then revisit B as you reach the far tip |
|  | [39 Binary](https://phyll1s0.com/echo/?room=39) | Cross isolated orbits through portals to power both approaches to the shared exit |
|  | [40 Periapsis](https://phyll1s0.com/echo/?room=40) | Enter the rings with both signals present, then let one disappear |
| XI · Nexus | [41 Aperture](https://phyll1s0.com/echo/?room=41) | Light the upper bridge so you can record a path to B |
|  | [42 Hologram](https://phyll1s0.com/echo/?room=42) | Cross the bridges in the order B, A, C. Use the landings to adjust your timing |
|  | [43 Reactor](https://phyll1s0.com/echo/?room=43) | Enter the outer ring under one signal, then power the core with two |
|  | [44 Warp](https://phyll1s0.com/echo/?room=44) | Cross both portals, light the far dock, then bring both signals back together at the core |

</details>

The old X01, X02 and X03 links lead to **24 Escapement**, **34 Understudy** and **36 Triptych**. Their completions and unfinished routes move with them. **Rose Window** is now room 35.

### Extra

Choose **Chapters → Extra** to open any of these five rooms. They save separately from the campaign.

| Room | The puzzle |
| --- | --- |
| [X04 Switchyard](https://phyll1s0.com/echo/?room=X04) | Three doors lead to the same square. Which pair of plates will you leave lit? |
| [X05 Paradox](https://phyll1s0.com/echo/?room=X05) | Make a recording that lets you make the next one. At the end, one plate must be empty. |
| [X06 Pendulum](https://phyll1s0.com/echo/?room=X06) | Send one echo swinging between two weights. Bring the other back through a portal. |
| [X07 Caldera](https://phyll1s0.com/echo/?room=X07) | Cross the first arrow just as an echo turns the others. Watch the lava. |
| [X08 Astrolabe](https://phyll1s0.com/echo/?room=X08) | Meet on the lens across the dial. Which echo will you let fade? |

![Pendulum’s clock face, Caldera’s lava rim and Astrolabe’s concentric arcs](docs/images/extra-challenges.png)

**A second way in.** Finish Pendulum from the left or right, or Astrolabe from above or below. The completion screen offers the other entrance. Start a fresh attempt with that option or choose **Undo** to revisit your plan. Either way, the hints and example route point to the remaining entrance. The room still counts once. Earlier versions saved the win without the side, so the game starts tracking entrances on your next clear.

<details>
<summary>Gallery and demo materials</summary>

[24-second videos, timeline GIFs and a live walkthrough](docs/demo/README.md) · [Design notes](docs/blog/echo.md)

![The main menu with Settings and GitHub links](docs/images/home.png)
![Chapter selection](docs/images/chapters.png)
![Ferris Wheel and Rose Window](docs/images/wheel-and-window.png)
![All eight boards in Orbit and Nexus](docs/images/orbit-nexus.png)
![Room 17, Hush. The echo has faded and the last gate is open.](docs/images/room-17.png)
![Timeline view in Warp at beat 13](docs/images/timeline.png)
![Display settings and language selection](docs/images/settings.png)
![Portrait controls on a phone](docs/images/web-phone.png)

</details>

## Saves and settings

**Continue** opens the most recent campaign draft. Each room keeps its own recordings, including pending edits. The browser address follows the current room. Sharing it shares the puzzle. Your solution stays on your device.

Native builds store progress at `user://progress.json`. Web builds use `user://echo/progress.json` in IndexedDB and a per-room copy in local storage to coordinate tabs. If two tabs edit the same room, reload the older one when prompted. Clearing site data removes browser saves.

The gear opens Settings. Switch language without losing a move, choose how long titles stay on screen, or adjust motion, path contrast and sound. **Stillwater**, the original 96-second piano and strings loop, continues through the menus. Music, effects and footsteps have separate controls.

## Run and export

Open `project.godot` in Godot 4.8 and press **F5**. On macOS and Linux, `./tools/godot` checks `GODOT`, then `~/Applications/Godot 4.8.app`, then the system path. On Windows, use the Godot 4.8 executable directly.

```sh
./tools/godot --path .
./tools/godot --path . -- --number=34  # Current menu number
./tools/godot --path . -- --level=19   # Permanent ID of the same room
./tools/godot --path . -- --extra-room=X08
```

Install the matching export templates before building.

```sh
mkdir -p builds/macos builds/web
./tools/godot --headless --path . --export-release macOS builds/macos/ECHO.zip
./tools/godot --headless --path . --export-release Web builds/web/index.html
python3 tools/serve_web.py --port 8789
```

Unzip `ECHO.zip` for the macOS app. Open the URL printed by the preview server for the Web build. It uses Godot’s single-threaded Compatibility renderer. The [site repository](https://github.com/Phyll1s0/Phyll1s0.com) verifies the export and file hashes before publishing at `/echo/`.

`web/shell.html` checks the primary pointer, hover capability and touch support. On phones the direction pad sits below the board in portrait and beside it in landscape. A narrow desktop window keeps its keyboard and mouse controls. To preview the pad in a native build, add `-- --touch`.

<details>
<summary>Room data and replay format</summary>

`data/levels.json` and `data/extra.json` contain the maps and example inputs. The campaign array sets the menu order. A room’s `id` is permanent. The hint sheet reads `recordings` and `final` directly. An optional `alternate` pairs a second entrance with its own clues and inputs.

- `*` swaps the bridge banks. Tiles `a` and `b` start raised and folded, respectively. The order of each coordinate pair in `turnstiles` sets its initial direction.
- `requires` lists active plates and `vacant` lists empty ones. A lens in `requires` needs at least two occupants. In `vacant` it needs zero.
- `^`, `v`, `<` and `>` carry actors along currents. Each entry in `portals` has an `id` and endpoints `a` and `b`. A portal may share a tile with a lens or a current.
- `projections` groups existing `cells` by required projectors. Occupancy determines power, including at intermediate landings.
- Route format 2 stores each input and its landing. The game replays the inputs to validate a draft and recover intermediate paths. Compatible format 1 saves still load. If an older route no longer fits its room, the game explains the reset and keeps past completions.

</details>

## Validation

```sh
python3 tools/check.py
python3 tools/check.py --visual
```

The independent Python model replays each solution and searches for the shortest finish **with those recordings**. It also checks the two entrances in Pendulum and Astrolabe. `tools/verify_copy.py` checks the translation catalogue, format arguments, export versions, room links and local media. Godot tests exercise play, undo, route edits, chapter guides, saved progress and responsive layouts. Test saves are isolated. Visual captures go to `builds/`.

With Playwright installed and the preview server running, generate the input coordinates and check the export.

```sh
./tools/godot --headless --path . --script tests/test_mobile.gd
./tools/godot --headless --path . --script tests/test_timeline.gd
./tools/godot --headless --path . --script tests/test_entrances.gd
node tools/check_web.cjs
BROWSER=webkit node tools/check_web.cjs
node tools/check_timeline_web.cjs
node tools/check_transport_web.cjs
ECHO_ROOMS=X06,X07,X08 node tools/check_transport_web.cjs
```

`ECHO_ROOMS` takes permanent IDs. For instance, use `ECHO_ROOMS=37,38,39,40,41,42,43,44` for Orbit and Nexus. Set `BROWSER_EXECUTABLE` for a local browser and `ECHO_URL` to test another deployment.

## Assets and credits

Godot draws the geometric pieces and landscapes. `tools/make_assets.py` generates the short sound effects. The bundled score can be regenerated with `uv run tools/make_music.py`.

[Poppins](assets/fonts/poppins-OFL.txt) and [Noto Sans SC](assets/fonts/noto-OFL.txt) use the SIL Open Font License. After editing `i18n/zh_CN.po`, run `uv run tools/subset_font.py` to refresh the Chinese glyphs bundled with the game.
