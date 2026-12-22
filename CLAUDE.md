# The House Beyond Midnight: project memory

Read this first in every session. Plans for the next updates are in `docs/ROADMAP.md`.
**Update 2 is in progress** (the user said to do everything we can). Done so far: lip sync from the
voice synth's vowels, character foley, dust motes in the lantern beam; from 2.0, swept period
mouldings (`src/world/mouldings.gd` + `MeshKit.sweep`), wear decals (Now state only), faceted
chandelier crystals, story clutter (trunk, luggage, pigeonholes, hat boxes), Grand Clock case, piano
interior, harp, clipped hedges, woven costume patterns (runtime detail albedo, `Character.PATTERNS`).
Released as 0.3.1 (hook-7 soft-lock fix), 0.3.2 (cinematic cameras), 0.4.0 (spoken English
voice-over for every line, narrator, gilt UI frames). Next in 2.0: character models (hair,
hands, topology), exterior (terrain, trees, fountain), LightmapGI, LOD/budgets; then 2.1–2.3. Log progress in `CHANGELOG.md` under "Unreleased".

## What this is

A cosy-spooky 3D mystery game, native **Godot 4.7.2** (Forward+, Mobile renderer on Android, Jolt
physics). Vertical slice: Prologue, Chapter One "The Stopped Clocks", Chapter Two "The Last Waltz"
with the three-phase Forgotten Host encounter, ending at the Grand Clock's second chime. Targets:
Windows, macOS, Linux, Android. Console (Switch Lite, PS4) = profiles and notes only, see
`docs/CONSOLE_PORTING.md`. The web version was dropped on purpose.

## What the user wants (keep to these)

- The best possible quality, and nothing that feels like generic "AI slop": specific,
  story-grounded details in characters, writing and art. Explain changes plainly; no fluff.
- Characters: chunky cartoon proportions (big heads, small bodies, ~2¼ heads tall), each with
  their own silhouette, head shape and story props. Original designs only: never imitate Nintendo
  characters (no Luigi/Mario/Wario/Waluigi lookalikes: watch purple+yellow+moustache combos).
- A vibrant world: saturated per-room colour, warm lamplight against cool moonlight.
- Voices: the user chose spoken English for every line and instruction (December 2026), generated
  offline with Kokoro by `tools/audio/vo.py`; the formant-synth invented language stays as a
  setting and as the fallback for lines built at runtime. Cast voices to the bios (Avery is
  they/them: keep their voice between registers) and keep the ghosts' room treatment.
- Big downloads are fine; quality over size.
- Next update priority (user's words): "improve models, environments and everything that we can".
  That's `docs/ROADMAP.md` section 2.0, then animation and sound.
- Keep the GitHub page professional: screenshots in `docs/media/` (JPEGs, stored in LFS like all images; GitHub renders them) and the
  README gallery updated when visuals change.

## Layout

- `src/autoload/`: Events, Settings (presets incl. console profiles), Controls, Save (slots,
  export/import, restore codes), Audio (stems, sfx, voices), Game (flags, objectives, hints).
- `src/world/`: World, rooms (`rooms/*.gd` build the estate procedurally from CC0 materials),
  props, graphics (grades, dynamic resolution).
- `src/chars/`: `cast.gd` (costumes, NPCs, bios), `character.gd` (model loader + procedural
  animator; poses are authored in character space and mapped onto rigs).
- `src/player/`: player, camera rig, lantern.
- `src/game/`: `story.gd` (Prologue, Ch1), `chapter2.gd` (Ch2 + Host encounter), dialogue,
  game screen (loading, pause, saving, cards), `data.gd` (all authored content).
- `src/ui/`: HUD, menus (journal, map, wardrobe, collection, extras, settings, saves, help),
  title, loading, touch controls, `ui_kit.gd` theme.
- `tools/`: Blender character/prop/car generators, texture tools, audio (compose, sfx, voices).
- `src/dev/`: test harnesses (not exported).

## Commands

```bash
godot --headless --path . --import
# full automated playthrough (must end "DONE objective=slice_end", no "!!" lines, 0 SCRIPT ERROR)
xvfb-run -a godot --path . --rendering-driver vulkan --resolution 960x540 res://src/dev/playtest.tscn -- --out=/tmp/pt --preset=low
# start at the Host encounter
... res://src/dev/playtest.tscn -- --out=/tmp/pt --from=encounter
# menu/title screenshots, in-game beauty shots, character line-up
... res://src/dev/ui_shots.tscn -- --out=/tmp/ui
... res://src/dev/beauty.tscn -- --out=/tmp/beauty --preset=high
... res://src/dev/char_test.tscn -- --set=a
python3 tools/blender/characters.py [--only a,b] [--preview]
python3 tools/audio/compose.py | sfx.py | voices.py
python3 tools/audio/vo.py [--list] [--only avery,host]   # voice-over; re-run after editing any line
python3 tools/textures/ui_frames.py                      # gilt UI frames -> assets/ui/frames
tools/export_all.sh
```

## Gotchas learned the hard way

- New `class_name` scripts need `godot --headless --path . --editor --quit` to refresh the class
  cache before running scenes.
- Full-screen Controls: use `set_anchors_and_offsets_preset(PRESET_FULL_RECT)`.
  `set_anchors_preset` keeps a zero size once in the tree (this broke every menu once).
- Settings round-trip through JSON as floats: compare numbers with `GameMenu.same_value`.
- Player control: `player.lock()` / `player.unlock()` are reference-counted per key. Every
  sequence must unlock exactly what it locked. Exception by design: `_to_phase3` locks and
  `_end_encounter` releases.
- `queue_free()` doesn't remove a child immediately: never loop on `get_child_count()` after it.
- The container renders with lavapipe (software Vulkan): High preset is slow (~5 min per beauty
  shot) and two heavy Godot instances at once run out of memory (15 GB). Run them one at a time.
- Blender mesh coordinates in `prim()` objects are local to the object: test vertices with
  `v.co`, not `v.co - centre`.
- Loops with rubato: loop length comes from the tempo map (`Song.seconds()`).
- Godot front faces wind *opposite* the right-hand rule: a triangle is front-facing toward n when
  `(b - a).cross(c - a).dot(n) < 0`. Use `MeshKit._tri/_quad`, which orient triangles by normal.
- `SurfaceTool.append_from` drops non-indexed meshes merged with indexed ones (boxes, quads): every
  generated mesh must call `st.index()` before commit. Mirrored (negative-scale) parts in a batch
  need flipped winding; `RoomBuilder.add_static` does this.
- Physics interpolation is on: anything moved in `_process` (the camera rig) must set
  `physics_interpolation_mode = OFF`, or the renderer draws its physics-tick pose instead.
  (This hid every cinematic camera until 0.3.2.) Reading a transform right after
  `await process_frame` gives the pre-`_process` value, so don't debug cameras that way.
- Voice-over files are keyed by the md5 of the line's displayed text
  (`assets/audio/vo/<voice>/<md5[:16]>.ogg`): change a line and re-run `vo.py`, or it falls back to
  the invented language. Toasts that splice in a control name get a spoken twin via
  `Audio.narrate("device-neutral text")`; a ghost's one-off line uses `Audio.line(voice, text)`.
- Characters render on visual layer 2 (`Character.VISUAL_LAYER`); world decals use cull mask 1.
- `beauty.tscn -- --arch=1` renders joinery close-ups with a fill lamp (avatar hidden).

## Git and releases

- Push to `main` of `sadirhossain0/the-house-beyond-midnight`. Binaries go through Git LFS
  (`.gitattributes`); the environment allows `lfs.github.com`. README images live in `docs/media/`
  (LFS-tracked JPEGs; GitHub renders them on the page).
- This cloud session **cannot** create GitHub releases or change repository settings (description,
  topics, social preview): the GitHub proxy returns 403. Releases are made by the
  **"Build and release"** workflow (`.github/workflows/release.yml`); start it with
  `gh api -X POST repos/sadirhossain0/the-house-beyond-midnight/actions/workflows/release.yml/dispatches -f ref=main -f "inputs[version]=X.Y.Z"`
  (the `gh workflow run` shortcut fails: GraphQL is blocked). Put release notes in
  `docs/releases/X.Y.Z.md`.
- Desktop builds embed the data pack (one file each) and ship only the 2K texture tier, to stay
  under GitHub's 2 GB release-asset limit. The Claude app can't send files over 500 MB.
- Deleting the user's GitHub workflow files is blocked by a safety check: leave the six Pages
  workflows for the user to remove (or ask first).
- `build/`, `dist/` and `.godot/` are ignored.
