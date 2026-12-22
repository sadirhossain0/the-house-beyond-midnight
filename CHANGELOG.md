# Changelog

## Unreleased (Update 2, in progress)

Released so far as 0.3.1, 0.3.2 and 0.4.0 (spoken voices and the gilt interface).

- **Spoken English, for everyone.** Every line of dialogue is now voiced:
  - Each character has a voice of their own. Avery's is British and pitched between a woman's and a
    man's; Mara is a warm British performer.
  - The ghosts sound like they're in the house: the Night Porter old and slow with a cloakroom echo,
    the Host theatrical in a ballroom's ring, and Pip small and young.
  - A narrator reads the scene-setting lines, your objectives, the Field Guide's hints and the
    how-to tips, and waits for anyone talking to finish first.
  - The voices are generated offline with Kokoro, an open text-to-speech model, and every line is a
    file in the game, so nothing needs an internet connection.
  - Mouths follow the recorded audio: they open with the sound, round for "oh", widen for "ee".
  - Settings → Audio has **Character voices** (Spoken English, or the original invented language)
    and **Narrator reads instructions**.
- **Gilt and lacquer frames.** Every panel, button, toast and box is redrawn in the house's own
  style:
  - Menus and the dialogue box: a double gilt rule with filigree corners and a small gem.
  - The speaker's name: an engraved brass plate. A little clock stopped at 11:59 sits on the
    dialogue box's top edge.
  - Toasts: bracketed cards with a coloured bar for the kind (clue, hint, objective).
  - The objective: a dark ribbon over a fading gilt rule. The interaction prompt: a lozenge with
    gem ends.
  - Documents: aged laid paper with deckled, darkened edges.
  - Cinematic letterbox bars: a gilt rule along their inner edge.

- **Lip sync.** Mouths now take the shape of the vowel being spoken (open for "ah", round for "oo",
  wide for "ee", closed between words), driven by the voice synthesiser's own syllable data.
- **Foley.**
  - Avery's coat rustles and Mara's gown swishes as they walk.
  - The lantern creaks when it swings, and the Midnight Watch ticks quietly while it's in hand.
  - The Porter's key ring jangles as he drifts, and Pip's button-covered jacket rattles when he
    flees.
  - The Host's cane taps when he appears, and the Field Journal turns a page when opened.
- **Dust motes** drift and glint in the raised lantern beam.
- **Joinery and plasterwork.** Walls are no longer trimmed with flat boxes. Skirting, chair rails,
  picture rails and crown cornices are swept from period profiles (torus-topped skirting, an ogee
  cornice over a corona and bed mould), so lamplight runs along their edges.
  - Wainscots have raised-and-fielded panels framed by bolection mouldings.
  - Doors have beaded architraves on plinth blocks under a small cornice, and their leaves have
    raised panels on both faces.
  - Windows have arched plaster surrounds with a keystone; portraits and mirrors have moulded
    gilt frames; stair treads have rounded nosings.
- **Thirty years of wear**, only in the present-day house (the 1891 ballroom stays pristine):
  - candle soot above every sconce and over the fireplace;
  - rain streaks running down from the cornices, and tide-marked water rings on the ceilings;
  - rising damp along the skirting, and boot scuffs either side of each door.
  The stains are projected decals, and characters are on their own render layer so they never
  pick a stain up as they walk past.
- **Chandeliers** hang faceted cut-glass drops and swags of beads between their arms.
- **The Grand Clock** is rebuilt as a glazed case. You can now see the trembling pendulum, the
  brass weights on their chains and the escapement wheel behind the glass; before, the pendulum
  was hidden inside a solid trunk. The hood has a moulded cornice and a swan-neck pediment.
- **The grand piano** has a gilt bead round its lacquered rim, and under the lid a spruce
  soundboard, a gilt frame and strings that follow the curve of the case (copper in the bass).
  Its lyre has three brass pedals.
- **The harp** has a crowned capital and thirty strings, coloured the way a harpist finds their
  place: every C red, every F dark blue.
- **Hedges** along the drive are clipped yew, with shoulders rounded by the shears and faces
  lumpy with thirty years' growth, where before they were flat boxes.
- **Woven costumes.** Patterns are woven over each costume's own colour:
  - Avery's field coat is herringbone tweed, and the nightcap outfit is striped pyjamas.
  - The Host and Edmund Ashcombe wear waistcoats cut from the house's own damask.
  - The Porter's and Pip's trims are gold braid, and the ladies' gowns are crushed velvet.
- **Story clutter.**
  - The missing guest's steamer trunk stands half packed in Guest Room 3.
  - Luggage waits by the reception desk for carriages that never came, under the Porter's
    pigeonholes of uncollected letters.
  - Hat boxes sit unclaimed in the cloakroom, and a white opera glove hangs over its counter.
- **Downloads.** Windows and Linux ship as single executables, and releases are built by a
  one-click GitHub Actions workflow.

**Fixes**
- **Story camera shots now play.** The intro on the drive, the front door opening, the ballroom
  reveal and every framed conversation were meant to cut to composed camera angles. With physics
  interpolation on, the renderer kept drawing the spring arm's follow camera instead, so those
  shots never appeared. The camera rig now drives itself every frame outside interpolation.
- Arched tops of windows and mirrors, the ballroom's ceiling mural, puddles and several other
  flat shapes were facing the wrong way and didn't render; they now do.
- Chandelier arms, sconce arms and garlands were inside out (lit from within); fixed.
- Shapes merged into a room's geometry could silently vanish when mixed with boxes; every
  generated mesh is now indexed so the merge keeps it.
- The stone angel's mirrored wing is now wound correctly.

## 0.3.0: the vertical slice

The first playable release: the Prologue, Chapter One (*The Stopped Clocks*) and Chapter Two (*The Last Waltz*), ending at the Grand Clock's second chime.

**Game**
- Ashcombe House: the drive in a storm, the entrance hall, the guest wing, a hidden cloakroom, a guest room, the Grand Ballroom in the present and on the sealed night of 1891, and its balcony.
- The Gloam Lantern (reveal, flare, a flame that leans toward the uncanny) and the Midnight Watch (echoes, and shifting rooms between Now and Then).
- The Field Journal with clues, deductions, documents and ghost cards, plus a three-tier hint system.
- The Forgotten Host: mirrors, chairs on the stars, and the last dance on the beat.
- Mara Bell becomes playable after the balcony scene.
- A wardrobe of outfits, cheat codes written in lantern light, collectibles and achievements.

**Look and sound**
- 23 characters with cartoon proportions, their own head shapes and story props, and procedural animation (gait, posture, gaze, blinking, expressions, lip flaps).
- Vibrant per-room colour grading, volumetric fog and lightning.
- "The Ashcombe Waltz" arranged for every room with adaptive layers; synthesised sound effects, ambience and character voices.

**Systems**
- Three save slots with backups, file export/import, a full restore code and short Midnight Codes.
- Graphics presets from Low to Ultra, console-style hardware profiles, dynamic resolution and FSR.
- Accessibility options, full rebinding, Xbox/PlayStation/Nintendo prompts and touch controls.

**Fixes found in testing**
- Menus could open collapsed and empty because of a layout call that kept a zero size.
- Settings dropdowns showed the wrong value for numbers (for example "30 fps" on High).
- The field-of-view setting wasn't applied to the camera.
- Saving during the Forgotten Host encounter could leave the chapter unfinishable after loading.
- Two story scenes overlapping could hand control back mid-cutscene.
