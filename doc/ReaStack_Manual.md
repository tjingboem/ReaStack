# ReaStack

## What ReaStack does

ReaStack changes the selected items in the arrange by a stack of modifiers. A modifier is one simple operation: split the items, shuffle them, select some at random, stutter them, fade them out. Put several in a row and they work one after the other, each on what the one before left behind. The result is shown at once and changes while you move a slider. A drum loop becomes a new beat; a phrase becomes a stutter or a delay line of its own copies.

ReaStack is tjingboem's copy of **Item Modifiers 0.4.4 by BirdBird** (GPL-3.0). The stack, the modifiers, the command language and the Builder are his work. ReaStack adds:

- **A/M labels.** Every modifier says whether it works on audio items (A) or on audio and MIDI items (A/M). Reverse got a MIDI version.
- **Seed.** Everything random in the stack follows one seed number. The same stack with the same seed gives the same result.
- **Per Item or over the Whole selection.** Volume, Transpose, Humanize, Quantize, Swing, Time warp, Playrate, Strum, Take Offset, Note length, Gate, Invert, Retrograde, Reverse, Row, Snap to a scale, Random pitch, Octave scatter, Split, Thin out, Mute, Accent, Crossfade, Random source, Pan and Normalize can work on each item on its own or on all selected items together, with presets (fades, swell, ramps) and curves from ReaCat (chapters "Volume", "Transpose", "Humanize", "Quantize", "Swing", "Time warp", "Playrate", "Strum", "Take Offset", "Note length", "Gate", "Invert", "Retrograde", "Reverse", "Row", "Snap to a scale", "Random pitch", "Octave scatter", "Split", "Thin out", "Mute", "Accent", "Crossfade", "Random source", "Pan" and "Normalize").
- **Steps.** Every Apply is kept as a step; Back, Forward and a list take the items back to any step (chapter "Steps").
- **New modifiers.** Accent, Channel mode (with Polarity), Crossfade, Gate, Invert, Mute by chance, Normalize, Note length, Octave scatter, Pan, Playrate, Position, Quantize, Random pitch, Random source, Retrograde, Row, Snap to a scale, Strum, Swing, Thin out, Time warp and more (chapter "The modifiers").
- **Bypass.** A card can be left out of the stack without removing it (chapter "Bypass").
- **Favourites and saved stacks.** Right-click to add or delete a favourite; saved stacks go into a ReaStack folder beside the project, so they travel with it (chapter "Saving a stack").
- **ReaSnap.** Launch, Close All, a number in the window title, and S on the Launcher row, which reopens the last Apply of the selected items.

Needs: ReaImGui and the ReaTeam Extensions (imgui.lua), like the original. Generate lua script needs js_ReaScriptAPI. It is an action in the Main section and works on the selected items in the arrange.

![The ReaStack window: the modifier list on the left with the Level group open (the I and W buttons at the right of the rows), the stack on the right: Split, Volume per Item (Fade Out, dark green) and Volume over the Whole selection (a curve from ReaCat, dark red), with the buttons, the seed and the Steps row (the number of selected items in red at its right) above it.](images/window.png)

![What that stack made of one bar of a drum loop: eight pieces, each with a short fade-out, and their volumes following the curve.](images/result.png)

## The window

| Part | What it does |
|---|---|
| Filter | Type to find a modifier by name; (A) or (M) can be typed too. F puts the cursor in the box. |
| Favourites, Level, Pitch, Cut, Time, Selection, Specials, All | The modifiers in groups, by what they do. Click a header to open it; the group that was open closes. Click a modifier (or its I or W) to add it to the stack. Right-click a modifier for Favourite or Delete from Favourites. Favourites also lists your saved stacks (chapter "Saving a stack"). |
| Apply | Keeps the result and makes a step. |
| Reset | Sets every modifier in the stack back to its default values. |
| Clear | Takes the items back to how they were and empties the stack. |
| Select | Starts the stack again on the items selected now. |
| Save, Load, Copy | Stacks as files and on the clipboard (chapter "Saving a stack"). |
| Seed, New | The seed number (chapter "Seed"). |
| Steps | Back, Forward and the list of steps (chapter "Steps"). |
| The stack | The modifiers in the order they work, numbered in the circle at the right of each header. Drag a header to move it, x removes it, the triangle folds it. |

The title bar can be folded to a single line; the cross closes the window. Right-click the window for Dock and Undock. The title reads ReaStack, with a number when ReaSnap opened the window (ReaStack #1).

## Working with a stack

1. Select items in the arrange: one long item, or a row of items.
2. Click a modifier in the list. The items change at once.
3. Add more modifiers and move the sliders. Every change runs the whole stack again from the items as they were, so nothing piles up.
4. Apply to keep the result, or Clear to go back.

After Apply the stack stays in the window. The items made by Apply are selected; the next modifier starts from them.

Every Apply adds " + ReaStack" to the take names, and keeps the stack and the seed on the items for ReaSnap.

### The order of the stack

The modifiers work from top to bottom, in the order of their numbers (the circle at the right of each header), and the order changes the result. Split and then Volume with Fade Out gives every piece a fade; Volume with Fade Out and then Split leaves the fade on the last piece of each item only.

To change the order, drag a modifier by its header (the bar with its name) and drop it on another header. The numbers in the circles follow, and the stack runs again at once in the new order.

### Bypass

Right-click the header of a modifier and choose Bypass to leave it out without removing it. The card turns grey, its circle shows "-" instead of its number, its settings stay as they were, and the stack runs again without it. Choose Bypass once more to bring it back. Only the active modifiers are counted: with the second and third of four bypassed, the circles read 1, -, -, 2. A bypassed modifier is saved with the stack and stays bypassed when the stack is loaded.

The selection modifiers matter: a modifier works on the items that are selected at that point in the stack. Select Random followed by Stutter stutters only the chosen items; Select All after it selects every item the stack made, so the next modifier works on all of them again.

## Seed

Everything random in the stack follows the seed: which items Select Random takes, the order of Shuffle Items, the colours of Color, the choices inside Beat Chopper.

- **The number** can be typed (1 to 99999). The stack runs again when the box is left (Enter, Tab or a click elsewhere).
- **New** draws another seed.
- The seed is saved with a stack (Save, Copy as preset, Generate lua script), kept on the items with every Apply, and kept for the next time ReaStack opens.

A result you like can be made again: the same items, the same stack, the same seed.

## Steps

Every Apply is kept as a step. The steps belong to the items an Apply made, are saved with the project and come back when such items are selected.

- **< and >** go back and forward one step. The items of that step come back.
- **At the right end of the row** the number of selected items, in red.
- **The list** shows every step: its number, the modifiers that made it, the seed and the time. Choose a step to go there. Step 0 is the items before the first Apply.
- **Hand edits** made in the arrange between two Applies become a step of their own, "hand edit", so going back loses nothing.
- **An Apply made at an earlier step** ends the steps after it.
- A group of items keeps 30 steps besides step 0; the oldest go first.

The row says "Steps: Apply or Clear the stack first" while a stack is being tried, "Steps: none (select items made by an Apply)" when the selection has no steps, and "Steps: the selection holds items of several groups" when the selection mixes items of different Applies.

## ReaSnap

ReaStack is one of the scripts of ReaSnap.

- **Launch** opens ReaStack; the window title gets a number (ReaStack #1).
- **Close All** closes it.
- **S** on the ReaStack row, with items selected that an Apply made: ReaStack opens with the stack and the seed of their last Apply, and the items go back to how they were just before it. The result is shown again, ready to change and Apply once more. If a ReaStack window is open, the new one takes its place.

## Saving a stack

- **Save** writes the stack with its seed to a .modstk file in the folder ReaStack next to the project file, so the stacks travel with the project (on a USB stick, to another computer). While the project is not saved yet, the stack goes to libraries/user_files/modifier_stacks, for all projects, and ReaStack says so.
- **Load** has Load from file and Load from clipboard.
- **Saved stacks** are listed under Favourites, below the favourite modifiers, by name: first those of this project, then those for all projects. Click one to load it with its seed; right-click it to delete the file (REAPER asks first). Hover to see where the file is.
- **Load from file** opens in the project's ReaStack folder.
- **Copy** has three choices:
  - Copy as preset to clipboard: the stack as text, to paste in a message or load elsewhere.
  - Copy as command to clipboard: the stack in the command language (chapter "The Builder").
  - Generate lua script: asks for a file name and writes a script that runs the stack with its seed on the selected items (in libraries/user_files/generated_scripts by default). Load it in the Action list to give it a shortcut. Needs js_ReaScriptAPI.

## Volume

Volume is the one modifier for level. The fades, the swell and the ramps are presets of it.

### Per Item or over the Whole selection

Volume can be added in two ways. In the list, the row of Volume has two small buttons at the right:

- **I** (green) adds it **per Item**: each item gets the change on its own.
- **W** (red) adds it over the **Whole selection**: all selected items of a track are treated as one passage, from the first start to the last end, and each item gets one value from where it lies in that passage (steps). Every track has its own passage.

The name itself does not add it: the choice between I and W is always made on purpose. The same goes for every modifier with I and W (Volume, Transpose, Humanize, Quantize, Swing, Time warp, Playrate, Strum, Take Offset, Note length, Gate, Invert, Retrograde, Reverse, Row, Snap to a scale, Random pitch, Octave scatter, Split, Thin out, Mute, Accent, Crossfade, Random source, Pan, Normalize).

In the stack, the header of a Volume per Item is dark green and says [item] at the left; a Volume over the Whole selection is dark red and says [whole]. The name of the modifier stands in the middle of every header. Right-click the header to switch between Per Item and Whole selection, or to Bypass it (chapter "Working with a stack").

Two Volumes can be stacked: one per Item and one over the Whole selection. For example a short fade-out on every piece, and the passage as a whole dying away.

### The presets

| Preset | Per Item | Whole selection |
|---|---|---|
| Flat | The same change in dB on every item. | The same. |
| Fade In | A fade-in on each item, as a part of its length (5% by default), with a fade shape: Linear, Fast (the level changes early), Slow (late), S-curve or S-curve (steep). | One fade-in from silence over the start of the passage (100% = the whole passage); the first item gets a real fade-in. |
| Fade Out | A fade-out on each item (10% by default), with a fade shape. | One fade-out to silence over the end of the passage; the last item gets a real fade-out. |
| Swell | A fade-in and a fade-out on each item. | Up and down over the passage. |
| Ramp up, Ramp down | A rise or fall of the Range (dB) inside each item. | A rise or fall from item to item: the first item stays as it is, the next ones change step by step. |
| Click guard | A 10 ms fade-out on each audio item, against clicks after a cut. | The same. |
| Curve | A curve from ReaCat inside each item. | A curve from ReaCat over the passage, in steps; the first item stays as it is. |

The fades per Item are ordinary REAPER item fades: they can be dragged afterwards. Ramps and curves per Item write a take volume envelope on each audio item.

The small picture under the controls shows the course of the preset.

### A curve from ReaCat

Latest and ReaCat... sit at the right of the small picture.

- **Latest** takes the newest curve of the catalogue: the curve another tool just sent (a ReaAC module, ReaNvelopes, MinervaCL) or the one sent with Send To Script in the ReaCat window.
- **ReaCat...** opens the catalogue as thumbnails; click a curve to take it.

The curve becomes the preset Curve. Range (dB, also negative) sets how far it goes. The curve is kept in the stack, so a saved stack, a step and S keep it, also when it is gone from the catalogue.

### On MIDI items

The velocities of the notes change, note by note, in both modes. A Fade Out goes down to velocity 1; a Fade In starts a little above silence (a note right at the start keeps 15% of its velocity). For ramps and curves one dB is about 3 velocity steps. Flat changes the item volume; Click guard works on audio only.

## Transpose

Transpose works like Volume: added per Item (I, dark green) or over the Whole selection (W, dark red), switched with a right-click on its header, with presets and curves from ReaCat.

| Preset | Per Item | Whole selection |
|---|---|---|
| Flat | The same number of semitones on every item. | The same. |
| Ramp up, Ramp down | A glide up or down by the Range inside each item. | A rise or fall from item to item: the first item stays as it is, the next ones change step by step. |
| Curve | A curve from ReaCat inside each item. | A curve from ReaCat over the passage, in steps; the first item stays as it is. |

- **Semitones or Ratio.** With Ratio the amount is a factor that multiplies the frequencies, typed as a number or a fraction: 3/2 is a fifth up, 2 an octave up, 0.5 an octave down, 5/4 a pure major third. The grey text beside it gives the same amount in semitones. Ramps and curves then go from 1 to the Range factor in equal steps of frequency: with 2 over four items the factors are 1, 1.25, 1.5 and 1.75 (in Hz: 1000, 1250, 1500, 1750 for a 1000 Hz tone), so the steps get smaller in semitones as the pitch rises, as in the harmonic series. A Range below 1 goes down the same way (0.5: 1, 0.875, 0.75, 0.625).
- **Semitones only** (on by default, Semitones mode): every value is rounded to whole semitones. A glide per Item then moves in semitone steps.
- **Rate (pitch and speed)**: on audio items the playback rate changes instead of the pitch, so the sound gets faster when it goes up, as on tape. Offered for Flat and for the Whole selection; a glide per Item always changes the pitch only.
- Per Item, ramps and curves write a take pitch envelope on each audio item. On MIDI items they move the notes, by whole semitones, from where each note starts.
- Flat and the Whole selection change the take pitch, also on MIDI items.

## Invert

Invert mirrors the pitches: what went up goes down, high becomes low. Invert twice and the notes are back.

| Preset | The mirror (axis) |
|---|---|
| Middle | The middle between the lowest and the highest note: the notes keep the same range. |
| Around a note | The Note (C1 to C7; C4 = 60). |
| First note | The first note: it stays, the others mirror around it, as in a melodic inversion. |

- **Per Item** (I, dark green): the axis is found in each MIDI item, so each item is mirrored in its own range.
- **Whole selection** (W, dark red): one axis for all selected items of a track.
- Audio: the take pitch of the items is mirrored (items transposed 0, +3, +5, +7 become +7, +4, +2, 0 with Middle). Around a note mirrors around the original pitch. Audio items always use their track's selection.

## Retrograde

Retrograde plays the pitches in reverse order while the rhythm stays: the last pitch comes first, on the first note's time. Reverse (Time) mirrors the time itself; Retrograde keeps the rhythm and turns only the line around. Retrograde twice and the notes are back.

- A chord counts as one: chords move as wholes. When a chord of three comes in the place of a single note, that place gets three notes, with the length and velocity of the note that was there.
- **Velocities too**: the velocities go backwards with the pitches. Off: every place keeps its velocity (the dynamics stay, the melody turns).
- **Lengths too**: the note lengths go backwards with the pitches. Off: every place keeps its length.
- **Per Item** (I, dark green): each MIDI item is turned around on its own.
- **Whole selection** (W, dark red): all selected items of a track are one line: the last pitch of the last item comes to the start of the first item.
- Audio: the take pitches of the items go backwards over the items of a track (Velocities too = the take volume, Lengths too = the item lengths). Audio items always use their track's selection.

## Reverse

Reverse makes items play backwards: audio items get a reversed take, on MIDI items the notes and controllers are mirrored in time. Fades and take envelopes are turned around with them. The presets choose which items are reversed.

- **Chance** (0 to 100%, 100 to start): how many items are reversed. The seed picks; the same seed reverses the same items again.

| Preset | Which items |
|---|---|
| Even | The full Chance everywhere (at 100% every item). |
| Rising | From none at the start to the full Chance at the end. |
| Falling | The full Chance at the start, none at the end. |
| Curve | A curve from ReaCat times the Chance. |
| Every second | The 2nd, 4th, 6th ... item of each track (no Chance). |

- **Per Item** (I, dark green): each chosen item is reversed where it is; the course runs over each track's selection.
- **Whole selection** (W, dark red): the whole selection is mirrored in time as one block, across all tracks: the last item comes first, and layers on several tracks stay together. The chosen items are reversed as well, so with Even at 100% the passage plays backwards; with Chance 0 only the order of the items is turned around and every sound plays forwards.

Retrograde (chapter "Retrograde") turns only the pitches around and keeps the rhythm; Reverse turns the time itself.

## Row

Row lays a row of numbers you type over the notes (MIDI) or items (audio), one number per event, and starts again at the end of the row. The numbers are semitones; a chord counts as one event.

- **Row (semitones)**: numbers with spaces or commas, for example 0 4 7 12 or 0 -2 5. Decimals give cents on audio (MIDI rounds them).
- **Mode**:
  - Offsets: each event is transposed by the next number. 0 4 7 over a row of equal notes gives an arpeggio.
  - Steps (intervals add up): the first event stays and every next one moves by the number before it, added up, so a melody grows (2 2 -1 gives +0, +2, +4, +3, +5, +7 ...). **Fold within an octave** keeps it within one octave up or down by octave jumps.
- **Order**: Forward, Backward, Pendulum (forward and back), Random (a number from the row for each event, from the seed).
- **Start at**: the number of the row to begin with.
- **Chords together** (on): notes that start together get the same number. Off: each note of a chord takes the next number.
- **Per Item** (I, dark green): the row starts again in each MIDI item.
- **Whole selection** (W, dark red): the row runs on over all selected items of a track.
- Audio: the take pitch of the items, always over their track's selection.

## Snap to a scale

Snap to a scale moves notes (MIDI) and take pitches (audio) to the nearest note of a 12-tone scale in a key. It brings the results of Random pitch, Row or Octave scatter into a key. Microtonal tuning is ReaMicro's job: snap here into the 12-tone scale, then let ReaMicro retune it.

- **Key** (C to B) and **Scale**: Major, Natural minor, Harmonic minor, Melodic minor, Dorian, Phrygian, Lydian, Mixolydian, Locrian, Major pentatonic, Minor pentatonic, Blues, Whole tone, Diminished (half-whole), or **Custom**: type the steps as semitones above the key (0 2 4 7 9 is a major pentatonic).
- **Direction**: Nearest (halfway goes down), Up, Down. A note that is already in the scale stays.
- **Amount** (0 to 100%): the chance that a note snaps; the seed decides which. 100% snaps every note.
- **Avoid doubles in chords** (on): when two notes of a chord would land on the same pitch, the second goes the other way.
- **Audio note**: the note an audio item sounds at pitch 0; the take pitch (cents too) is snapped from there.

| Preset | The amount over the passage |
|---|---|
| Even | The full Amount everywhere. |
| Rising | From nothing snapped at the start to the full Amount at the end: the music grows into the key. |
| Falling | From the full Amount to nothing: it slides out of the key. |
| Curve | A curve from ReaCat times the Amount. |

- **Per Item** (I, dark green): the course runs over each MIDI item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio items always follow the course over their track's selection.

## Random pitch

Random pitch gives each note (MIDI) or each item (audio) a random pitch within the Range. The same seed gives the same pitches again; press New next to Seed for other ones.

- **Range** (1 to 24 semitones): how far a pitch can move.
- **Direction**: Up and down, Up only, Down only.
- **Chords together** (on): notes that start at the same time move by the same amount, so a chord keeps its shape. Off: each note on its own.
- **Audio: whole semitones** (on): the take pitch moves in whole semitones. Off: in cents as well, for a detuned, out-of-tune colour.

| Preset | How far the pitches move |
|---|---|
| Even | The full Range everywhere. |
| Rising | From no change at the start to the full Range at the end. |
| Falling | From the full Range to no change. |
| Curve | A curve from ReaCat times the Range. |

- **Per Item** (I, dark green): the course (Rising, Falling, Curve) runs over each MIDI item, so each item starts again.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio items always follow the course over their track's selection.

With Even, I and W give the same result.

## Octave scatter

Octave scatter lets notes (MIDI) or items (audio) jump up or down by whole octaves at random. The note names stay, so a melody keeps its notes but spreads over the registers. The same seed gives the same jumps again; New gives other ones.

- **Chance** (0 to 100%): how many notes jump.
- **Octaves**: 1 octave, up to 2, or up to 3.
- **Direction**: Up and down, Up only, Down only.
- **Chords together** (on): notes that start at the same time jump together, so a chord keeps its shape.
- A note that would go above 127 or below 0 jumps the other way.

| Preset | The chance over the passage |
|---|---|
| Even | The full Chance everywhere. |
| Rising | From no jumps at the start to the full Chance at the end. |
| Falling | From the full Chance to no jumps. |
| Curve | A curve from ReaCat times the Chance. |

- **Per Item** (I, dark green): the course runs over each MIDI item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio: the take pitch moves by 12 semitones per octave. Audio items always follow the course over their track's selection.

## Humanize

Humanize makes small random changes in time and level, as a player would. It follows the seed: the same seed gives the same result, and New gives another one. Like Volume and Transpose it can be added per Item (I, dark green) or over the Whole selection (W, dark red).

- **Timing (% of a beat)**: how far an event may move, earlier or later, as a share of one beat at the tempo where the event is (0 to 50%). 10% is 50 ms at 120 BPM and 100 ms at 60 BPM, so the looseness follows the tempo and its changes. The slider also shows the milliseconds at the project tempo.
- **Level (dB)**: how much it may get louder or softer (0 to 12 dB; on MIDI about 3 velocity steps per dB).

What moves: on MIDI items the notes (they keep their length), on audio items the items themselves. A note at the very start of its item does not move earlier than the item start.

| Preset | What it does |
|---|---|
| Even | The full amount everywhere. |
| Rising | From nothing to the full amount: tight at the start, loose at the end. |
| Falling | From loose to tight. |
| Curve | A curve from ReaCat is the amount: low = tight, high = loose. |

Per Item the preset runs over each MIDI item, so every item gets tighter or looser on its own. Over the Whole selection it runs once over all selected items of a track. Audio items are single events, so they always follow the preset over their track's selection.

Humanize works with the stack: put it after Split or Stutter to loosen the pieces, and follow it with Fix Overlaps when moved items overlap.

## Quantize

Quantize moves events towards the nearest grid line. It is the counterpart of Humanize and moves the same things: the notes of MIDI items (they keep their length) and the audio items themselves (their start, or their snap offset when they have one). Added per Item (I, dark green) or over the Whole selection (W, dark red).

- **Grid**: the project grid, or 1/2, 1/4, 1/8, 1/16, 1/32, 1/4T, 1/8T, 1/16T. The grid follows the tempo map.
- **Strength** (0 to 100%): how far the events go. 100% puts them on the grid, 50% halfway.

| Preset | What it does |
|---|---|
| Even | The full strength everywhere. |
| Rising | From free to the full strength: loose at the start, on the grid at the end. |
| Falling | From on the grid to free. |
| Curve | A curve from ReaCat times the strength: low = free, high = on the grid. |

Per Item the preset runs over each MIDI item; over the Whole selection once over all selected items of a track. Audio items always follow the preset over their track's selection.

In a stack, Humanize followed by Quantize at 50% gives a looseness that still leans on the grid; Quantize followed by Humanize starts from a clean grid.

## Swing

Swing moves the off-beats later, as in a shuffle. It moves the same things as Humanize and Quantize: the notes of MIDI items (they keep their length) and the audio items. Added per Item (I, dark green) or over the Whole selection (W, dark red).

- **Grid**: the unit of the off-beats: 1/4, 1/8 (default), 1/16 or 1/32. With 1/8, every second eighth note moves.
- **Swing** (50 to 80%): where the off-beat lies within a pair of grid units. 50% is straight, 66.7% is a triplet feel, higher is harder. At 120 BPM with 1/8, 60% moves the off-beats 50 ms later, 66.7% 83 ms.

Events on the beat stay where they are; events in between move along in proportion, so nothing changes order.

| Preset | What it does |
|---|---|
| Even | The full swing everywhere. |
| Rising | From straight to the full swing. |
| Falling | From swing to straight. |
| Curve | A curve from ReaCat times the swing: low = straight, high = the full swing. |

Per Item the preset runs over each MIDI item; over the Whole selection once over all selected items of a track. Audio items always follow the preset over their track's selection. Quantize at 100% after Swing makes it straight again.

## Time warp

Time warp moves events as if the tempo changed over the passage. The first and the last event stay where they are; in between, events come closer together where the speed is high and further apart where it is low.

| Preset | What it does |
|---|---|
| Accelerando | From slow to fast: the gaps get shorter towards the end. |
| Ritardando | From fast to slow: the gaps get longer towards the end. |
| Curve | A curve from ReaCat is the speed: high = fast (close together), low = slow (far apart). |

- **Strength** (0 to 100%): how much the speed changes. At 100% the fastest part is 4 times as fast as the slowest; the slider shows the ratio.
- **Per Item** (I, dark green): the notes inside each MIDI item move; they keep their length, and the first and last note of each item stay.
- **Whole selection** (W, dark red): the items themselves move, MIDI and audio, over all selected items of a track; the first and last item stay. Notes cannot leave their item, so over the Whole selection the items move as blocks.
- Audio items have nothing inside to move: per Item they follow the warp over their track's selection.
- With Ritardando items can come to overlap; Fix Overlaps afterwards shortens them.

Tension does something related (it pushes the items towards the start or the end); Time warp adds the curve, the notes inside MIDI items, and Item / Whole.

## Playrate

Playrate changes the speed of the items. On audio it works like tape: faster is higher, slower is lower, unless Preserve pitch is on. On MIDI items the take plays faster or slower.

- **Rate** (Flat): 0.25x to 4x; the slider also shows the change in semitones (2x = +12).
- **Range** (the other presets): the factor the course goes to (Rising, Falling, Curve), or the outer limits 1/x to x (Random).
- **Preserve pitch** (audio, off): the speed changes, the pitch stays.
- **Length follows** (on): an item gets shorter when it plays faster, so it plays the same part of its source. Off: the item keeps its length and plays more or less of the source.
- **Semitone steps** (off): every rate is rounded to a semitone, so tape pitches stay in tune with each other.
- The rate is multiplied with what the item had: two Playrates of 2x make 4x.

| Preset | The rate of each item |
|---|---|
| Flat | The Rate for every item. |
| Rising | From 1x at the first item to the Range at the last, in equal musical steps. |
| Falling | From the Range back to 1x. |
| Random | Between 1/Range and Range, from the seed. |
| Curve | A curve from ReaCat: low = 1x, high = the Range. |

- **Per Item** (I, dark green): every item stays where it is; only its speed (and length) changes.
- **Whole selection** (W, dark red): the passage moves along like tape: the distance from one item to the next is divided by the rate, so a faster passage gets closer together and a slower one spreads out. Works with Length follows on.
- One rate per item: the course runs over the starts of the selected items of a track.

## Strum

Strum lets the notes of a chord start one after another, as on a strummed guitar or a rolled piano chord.

- **Spread** (% of a beat): the time from the first to the last note of a chord, as a share of one beat at the tempo where the chord is, so it follows tempo changes. 20% at 120 BPM = 100 ms, at 60 BPM = 200 ms. The slider shows the milliseconds at the project tempo.
- **Direction**: Down (low to high), Up (high to low), Alternate (down, up, down ...), Random (an order from the seed).
- **Keep ends** (on): the notes still end where they did, so the later notes get shorter. Off: the notes move whole.
- A chord is a group of notes that start within 20 ms of each other. Single notes stay.

| Preset | The spread over the passage |
|---|---|
| Even | The full Spread for every chord. |
| Rising | From no spread at the start to the full Spread at the end. |
| Falling | From the full Spread to none. |
| Curve | A curve from ReaCat times the Spread. |

- **Per Item** (I, dark green): the course runs over each MIDI item; Alternate starts again with Down in each item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track, Alternate goes on from item to item.
- Audio: audio items on several tracks that start together are a chord. Down = from the top track down. The items move whole and follow the course over the whole selection.

## Take Offset

Take Offset moves the start inside the source: the item stays where it is, but plays a later part of its sound. The offset is added to what is there, so two Take Offsets add up.

| Preset | What it does |
|---|---|
| Flat | The same offset for every item (-2 to 2 seconds). |
| Scan forward | From 0 to the Range: a row of items reads on through the source, the first from its start, the last from the Range. |
| Scan back | From the Range to 0. |
| Random | Each item a place of its own between 0 and the Range, from the seed. |
| Curve | A curve from ReaCat times the Range. |

One item has one offset, so the scans and the curve go in steps from item to item, from the first item to the last.

- **Per Item** (I, dark green): each source file on its own. On a track with pieces of two different samples, the pieces of each sample scan through their own sample.
- **Whole selection** (W, dark red): all selected items of a track as one row, whatever their source.
- On MIDI items the content of the item moves.

Split followed by Take Offset (Scan forward) turns one sound into a row of pieces that read on through a longer sample; Stutter followed by Random gives every repeat a different part.

## Note length

Note length goes from staccato to legato. On MIDI items it changes the length of each note (the start stays); on audio items the length of each item, since an item is one event.

| Preset | What it does |
|---|---|
| Flat | Every note gets Length % of what it is (5 to 200%): 50% halves them, 150% makes them half as long again. |
| Rising | From Shortest % to Longest %: short at the start, long at the end. |
| Falling | From Longest % to Shortest %. |
| Legato | Each note lasts up to the start of the next note, times Length % of the gap (90% leaves a small breath). Notes of a chord count as one start. The last note stays as it is. On audio: each item up to the next item. |
| Curve | A curve from ReaCat between Shortest (low) and Longest (high). |

- **Per Item** (I, dark green): the course runs over the notes of each MIDI item.
- **Whole selection** (W, dark red): it runs once over all selected items of a track, from the first note to the last.
- Audio items always follow it over their track's selection.

## Gate

Gate cuts the tails off, so sounds stop on time: every audio item and every MIDI note longer than the Length is shortened to it. The Length is measured in beats and follows the tempo. Items and notes that are already shorter stay as they are. Where Note length sets lengths as a share of each note, Gate sets one length for all, like a gate on a mixing desk that closes after a fixed time.

- **Unit**: **% of a beat** (the Length slider from 5 to 400 %, showing the ms at the project tempo) or **Note value** (1/64 to 1/1 and the triplets 1/32T, 1/16T, 1/8T, 1/4T; 1/8 to start). The tempo where each item or note starts is used.
- **Release** (0 to 100 % of the Length, 10 to start): the fade-out at the new end of audio items, so the cut does not click; the slider shows the ms. A fade-in that no longer fits is made shorter. MIDI notes simply end.
- **Fade shape** of the release (Linear, Fast, Slow, S-curve, S-curve steep, as in Volume).

| Preset | The length over the passage |
|---|---|
| Even | The Length everywhere. |
| Rising | From very short at the start to the Length at the end. |
| Falling | From the Length to very short. |
| Curve | A curve from ReaCat times the Length. |

- **Per Item** (I, dark green): the course runs over each MIDI item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio items always follow the course over their track's selection.

## Split

Split cuts items into pieces. The pieces are new items that the next modifiers work on.

| Mode | Per Item | Whole selection |
|---|---|---|
| Even | Each item into Times equal parts (1 to 16), as before. | The passage of each track (first start to last end) into Times equal parts; the cuts fall where they fall, also inside items. |
| Grid | On the grid, counted from the start of each item. | On the grid lines of the project. |
| Transients | Audio: where a sound starts. Sensitivity (0 to 100%) sets how small a rise counts as a start. | The same. |
| Notes | MIDI: before each note; the notes of a chord count as one start. | The same. |
| Random | Each item into Times parts at random places, from the seed. | The passage into Times parts at random places. |

- Grid offers the project grid, 1/2, 1/4, 1/8, 1/16, 1/32 and the triplets 1/4T, 1/8T, 1/16T.
- Random can make very short pieces; a new seed gives other places.
- Beat Chopper and saved stacks with the old Split still work as before.

## Thin out

Thin out deletes notes (MIDI) or items (audio) at random, so a passage gets holes. The same seed gives the same holes again; New gives other ones. After Split it turns a sound into a broken pattern.

- **Chance** (0 to 100%, 30 to start): how many notes or items are deleted.
- **Keep first** (on): the first note (or chord) stays, per MIDI item with I, once per track with W; the first audio item of the track stays too. So a passage never disappears completely.
- **Chords together** (on): notes that start at the same time go or stay together. Off: single notes can drop out of a chord.

| Preset | The chance over the passage |
|---|---|
| Even | The full Chance everywhere. |
| Rising | From nothing deleted at the start to the full Chance at the end: sparser towards the end. |
| Falling | Sparse at the start, full at the end. |
| Curve | A curve from ReaCat times the Chance. |

- **Per Item** (I, dark green): the course runs over each MIDI item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio items always follow the course over their track's selection.

## Accent

Accent makes some notes or items louder and the others a little softer, so a flat passage gets a pulse. On MIDI items it changes the velocities, on audio items the item volume.

- **Pattern**: which places are accented.
  - **Downbeats**: beat 1 of every bar. **Beats**: every beat. **Off-beats**: the "and" between the beats. These three look at the project grid (tempo and time signature), with a small tolerance, so slightly humanized notes still count.
  - **Every N**: every 2nd to 16th note or item, **Starting at** the 1st, 2nd ... (Every 3 starting at 2: the 2nd, 5th, 8th ...).
  - **Typed**: a row of x (accent), . (softer) and - (as it is) that repeats, such as x..x..x. for a 3+3+2 feel.
  - **Random**: by Chance; the seed picks, and the same seed gives the same accents again.
- **Accent** (0 to 100%, 50 to start): how much louder: 100% is +12 dB on audio items, +64 velocity on MIDI notes. The slider shows both.
- **Others** (0 to 100%, 20 to start): how much softer the rest gets: 100% is -12 dB or -64 velocity. At 0 the others stay as they are.
- A chord (notes that start together) counts as one place and is accented as a whole.

| Preset | The strength over the passage |
|---|---|
| Even | The full Accent and Others everywhere. |
| Rising | From nothing at the start to full strength at the end. |
| Falling | Full strength at the start, nothing at the end. |
| Curve | A curve from ReaCat times the strength. |

- **Per Item** (I, dark green): Every N, Typed and the course count from the start of each MIDI item.
- **Whole selection** (W, dark red): they count on over all selected items of a track, so a pattern runs on across item borders.
- Audio items always count and follow the course over their track's selection.

## Mute

Mute silences notes (MIDI) or items at random, by a Chance. Nothing is deleted: muted notes and items stay where they are, greyed, and can be unmuted by hand. The same seed mutes the same ones again; New picks others. A curve from ReaCat decides how the chance runs over the passage.

- **Chance** (0 to 100%, 30 to start): how many notes or items are muted.
- **MIDI**: **Notes** (the notes inside MIDI items are muted) or **Items** (whole MIDI items are muted, as audio items are).
- **Keep first** (on): the first note (or chord) stays, per MIDI item with I, once per track with W; the first item of the track stays too.
- **Chords together** (on): notes that start at the same time are muted together. Off: single notes of a chord can fall silent.

| Preset | The chance over the passage |
|---|---|
| Even | The full Chance everywhere. |
| Rising | From nothing muted at the start to the full Chance at the end. |
| Falling | The full Chance at the start, nothing muted at the end. |
| Curve | A curve from ReaCat times the Chance. |

- **Per Item** (I, dark green): the course runs over each MIDI item.
- **Whole selection** (W, dark red): the course runs once over all selected items of a track.
- Audio items, and MIDI items with MIDI set to Items, always follow the course over their track's selection.

The difference with Thin out: Thin out deletes, Mute keeps everything in place, so you can see what fell silent.

## Crossfade

Crossfade lets audio items that follow each other on a track fade into each other. The length follows the tempo of the project: it is measured in beats, so at a slower tempo the crossfade gets longer. The overlap gets a fade-out on the first item and a fade-in on the next. Where items already overlap by more than the Length, the whole overlap becomes the crossfade.

- **Unit**: **% of a beat** (the Length slider runs from 1 to 200 %; the slider shows the ms at the project tempo, at 120 BPM 10 % is 50 ms) or **Note value** (1/64, 1/32, 1/16, 1/8, 1/4, 1/2 and the triplets 1/32T, 1/16T, 1/8T, 1/4T). The tempo where the join lies is used, so a tempo change in the project is followed.
- **Place**: **After the join** (the first item runs on into the next one; the attack of the next item is faded in, so it is softer), **Before the join** (the next item starts earlier by the Length, reaching back into its source, so its attack still lands on its place at full strength), **Centered** (half before, half after). Before only reaches as far as the next item has audio before its start; the rest goes after the join.
- **Fade shape** (Linear, Fast, Slow, S-curve, S-curve steep, as in Volume).
- Items are joined when they touch or overlap, such as the pieces of a Split or a Stutter, and also when the gap between them is no larger than the Length at that place. Items further apart stay as they are; no gaps are closed.
- **Per Item** (I, dark green): the preset runs over each track's selection on its own.
- **Whole selection** (W, dark red): the preset runs once over the whole selection, across all tracks, by time.

| Preset | The crossfade length |
|---|---|
| Even | The Length everywhere. |
| Rising | From short to the Length over the passage. |
| Falling | From the Length to short. |
| Curve | A curve from ReaCat times the Length. |

MIDI items are left alone (A). Split followed by Shuffle Items and Crossfade gives a reordered passage without clicks.

## Channel mode

Channel mode sets how REAPER plays the channels of audio items, or flips their polarity, on all items or on a pattern of them. One setting per item, so there is no Item / Whole.

| Mode | What you hear |
|---|---|
| Swap left and right | The stereo image turned around. |
| Mono (mix) | Both channels mixed, in the middle. |
| Left only / Right only | One channel of a stereo recording, on both sides. |
| Polarity (flip) | The waveform upside down. On its own you hear no difference; where items overlap or are layered (Crossfade, Repeat, Delay Builder, the same sound on two tracks) flipped and normal copies partly cancel: thin, hollow, comb-like. |

| Preset | Which items |
|---|---|
| All items | Every item gets the Mode. |
| Alternate | The first, third, fifth ... item; the others Normal. |
| Every Nth | The first item and every Nth after it (N = 2 to 16); the others Normal. |
| Random | Each item by Chance, from the seed; the others Normal. |
| Ping-pong (left, right) | Left only, Right only, Left only ... (channels only). |
| Random left/right | Left only or Right only for each item, from the seed (channels only). |

- The items are counted per track, in time order.
- Polarity leaves the channel mode as it is, so Ping-pong followed by a Channel mode with Polarity gives both.
- MIDI items are left alone (A).

## Random source

Random source gives audio items a sound file from a folder: the items keep their place and length, the sound inside changes. The same seed gives the same files again; New gives other ones. After Split, every piece can become another sound.

- **Folder...**: choose the folder. The line under it shows how many sound files it holds (wav, aif, flac, mp3, ogg, opus, wv); hover for the full path. A new Random source starts with the folder chosen last.
- **Subfolders**: also the files in the folders inside it (four levels deep).
- **Scan again**: after you have added or removed files.

| Order | Which file comes |
|---|---|
| Random | Each item any file; a file can come twice in a row. |
| Shuffle (each once) | Every file once before one comes again. |
| In order (by name) | The files by name, from the first item on; after the last file the first comes again. |

| Start | Where the item starts in the new file |
|---|---|
| Keep the offset | The offset the item had (when the new file is shorter, it counts round from the beginning). |
| Beginning of the file | Every item starts at the beginning. |
| Random place | A random place where the item still fits. |

- **Per Item** (I, dark green): each item its own file.
- **Whole selection** (W, dark red): one file per track, played through the items as one passage: each item plays the part of the file at its distance from the first item. The Start applies to the first item.
- MIDI items are left alone (A).

## Position

Position is for parallel items: layers of a sound on several tracks. Each item moves a little earlier or later by its own random amount, so the layers drift slightly apart. Every click on New next to Seed gives new positions; the same seed brings the same positions back.

- **Timing** (% of a beat, 0 to 25%): the largest move, at the tempo where the item is. 2% at 120 BPM = up to 10 ms (a slight smear), 10% = up to 50 ms (loose layers, flams). The slider shows the milliseconds at the project tempo.
- **Keep the top track fixed** (on): the items on the highest selected track stay where they are, as the reference; the other layers move around them.
- Audio and MIDI items move whole. Humanize does the same per item (with Level 0), but moves the top track too and works on notes inside MIDI items.

## Pan

Pan places the items, or the notes, between left and right. Like Volume it is added per Item (I, dark green) or over the Whole selection (W, dark red).

| Preset | Per Item | Whole selection |
|---|---|---|
| Flat | The same place for every item: the Pan slider. | The same. |
| Left to right, Right to left | A sweep inside each item. | From item to item: the first item at one side, the last at the other. |
| Alternate | Left, right, left, right ... | The same, counted over the whole selection. |
| Random | A place of its own for each item or note, from the seed. | The same. |
| Curve | A curve from ReaCat inside each item: low = left, high = right. | The curve over the passage, one place per item. |

- **Width** (0 to 100%): how far the presets other than Flat reach from the middle. 100% is hard left to hard right, 50% half-way.
- Pan is added to what is there. Two Pans in a stack add up, and a place never goes past hard left or hard right.
- Audio: Flat and the Whole selection change the take pan, one place per item. Per Item, the sweeps and curves write a take pan envelope inside each item. Alternate and Random give each audio item its own place.
- MIDI: a pan controller (CC10) just before each note. Sweeps and curves run from the first note to the last, so the last note gets the far side. A synth must follow CC10 to be heard moving.

## Normalize

Normalize brings the level to a target. Added per Item (I, dark green) each item gets there on its own; over the Whole selection (W, dark red) all selected items of a track are measured as one long item and get one gain together, so the differences between them stay (every track on its own).

| Preset | Target |
|---|---|
| Peak | The loudest sample reaches the target (-24 to 0 dB, 0 dB by default). |
| RMS | The average level reaches the target (-40 to 0 dB, -18 dB by default). |

- Audio: the take volume is set, as REAPER's own Normalize does. The item volume stays on top, so a Volume before or after Normalize still counts: Volume -6 dB and Normalize to 0 dB peak give -6 dB.
- MIDI: the velocities are scaled so the loudest note reaches the target (0 dB = 127, about 3 velocity steps lower per dB). Both presets use the loudest note.
- Normalize sets a level, it does not add to one: a second Normalize replaces the take volume of the first.

## The modifiers

A modifier says (A) when it works on audio items only and (A/M) when it works on audio and MIDI items. Hover over a modifier for a note on what it does on MIDI. Modifiers of your own (Builder) have no label.

### Level

| Modifier | What it does |
|---|---|
| Channel mode (A) | Swap, Mono, Left only, Right only or the Polarity flipped, on all items, every second, every Nth or at random; Ping-pong (chapter "Channel mode"). |
| Crossfade (A) | Lets items fade into each other: Length in % of a beat or as a note value, Place (after, before, centered), Fade shape, presets and curves; items that touch, or a gap up to the Length; the course per track (Item) or over the Whole selection (chapter "Crossfade"). |
| Accent (A/M) | Some notes or items louder, the others softer: Downbeats, Beats, Off-beats, Every N, Typed or Random; presets and curves; per Item or over the Whole selection (chapter "Accent"). |
| Mute (A/M) | Mutes notes or items by Chance (the seed), with presets and curves, per Item or over the Whole selection (chapter "Mute"). |
| Normalize (A/M) | Peak or RMS to a target, per Item or over the Whole selection (chapter "Normalize"). |
| Pan (A/M) | Places between left and right with presets (Flat, sweeps, Alternate, Random) and curves, per Item or over the Whole selection (chapter "Pan"). |
| Volume (A/M) | Level, fades, swell, ramps and curves, per Item or over the Whole selection (chapter "Volume"). |

### Pitch

| Modifier | What it does |
|---|---|
| Invert (A/M) | Mirrors the pitches around the middle, a note or the first note, per Item or over the Whole selection (chapter "Invert"). |
| Octave scatter (A/M) | Notes or items jump whole octaves at random (Chance, up to 3 octaves, up and down or one way), with presets and curves, per Item or over the Whole selection (chapter "Octave scatter"). |
| Random pitch (A/M) | A random pitch for each note or item within the Range, up and down or one way, with presets and curves, per Item or over the Whole selection (chapter "Random pitch"). |
| Retrograde (A/M) | The pitches in reverse order while the rhythm stays (chords as wholes), velocities and lengths optional, per Item or over the Whole selection (chapter "Retrograde"). |
| Row (A/M) | A typed row of semitones over the notes or items: Offsets or Steps, Forward, Backward, Pendulum, Random, per Item or over the Whole selection (chapter "Row"). |
| Snap to a scale (A/M) | Notes and take pitches to the nearest note of a 12-tone scale in a key (or your own steps), Nearest, Up or Down, an Amount with presets and curves, per Item or over the Whole selection (chapter "Snap to a scale"). |
| Transpose (A/M) | Pitch with presets (Flat, Ramp up, Ramp down) and curves, per Item or over the Whole selection (chapter "Transpose"). |

### Cut

| Modifier | What it does |
|---|---|
| Delete (A/M) | Deletes the selected items. |
| Delete At (A/M) | Deletes the item at the index (1 = the first item). |
| Repeat (A/M) | Copies the selection after itself, up to 31 times. |
| Split (A/M) | Cuts items into pieces: Even, Grid, Transients, Notes, Random, per Item or over the Whole selection (chapter "Split"). |
| Stutter (A/M) | Cuts each item into 1 to 20 equal parts that all play its beginning. |
| Thin out (A/M) | Deletes notes or items at random (Chance, Keep first, Chords together), with presets and curves, per Item or over the Whole selection (chapter "Thin out"). |

### Time

| Modifier | What it does |
|---|---|
| Fix Overlaps (A/M) | Shortens each item so it ends where the next one starts. |
| Fix Overlaps (Extend) (A/M) | Lengthens each item up to the next one; the last up to the end of the selection. |
| Humanize (A/M) | Random timing and level, following the seed, with presets and curves, per Item or over the Whole selection (chapter "Humanize"). |
| Note length (A/M) | Staccato to legato: Flat, Rising, Falling, Legato, Curve, per Item or over the Whole selection (chapter "Note length"). |
| Gate (A/M) | Cuts tails to a length in beats (% of a beat or a note value) with a release fade on audio; only shortens; presets and curves; per Item or over the Whole selection (chapter "Gate"). |
| Nudge (Beats), Nudge (Seconds) (A/M) | Moves the items later or earlier. |
| Playrate (A/M) | The speed of the items (tape, or Preserve pitch), Flat, ramps, Random and curves; per Item (items stay) or over the Whole selection (the passage moves like tape) (chapter "Playrate"). |
| Quantize (A/M) | Towards the grid by Strength, with presets and curves, per Item or over the Whole selection (chapter "Quantize"). |
| Reverse (A/M) | Items play backwards (MIDI: notes and controllers mirrored), chosen by Chance, presets and curves or every second; per Item, or the Whole selection mirrored in time (chapter "Reverse"). |
| Set Length (Beats), (Ratio), (Seconds) (A/M) | Sets the length of each item: in beats, as a part of its length, or in seconds. |
| Shuffle Items (A/M) | Puts the items in a random order; Fix Overlaps on by default. |
| Strum (A/M) | The notes of a chord one after another: Spread as % of a beat, Down, Up, Alternate, Random, with presets and curves, per Item or over the Whole selection (chapter "Strum"). |
| Swing (A/M) | The off-beats later (50% straight, 66.7% triplet feel), with presets and curves, per Item or over the Whole selection (chapter "Swing"). |
| Time warp (A/M) | As if the tempo changed: Accelerando, Ritardando or a curve, per Item (notes) or over the Whole selection (items) (chapter "Time warp"). |
| Take Offset (A/M) | Moves the start inside the source: Flat, Scan forward, Scan back, Random, Curve, per Item or over the Whole selection (chapter "Take Offset"). |
| Tension (A/M) | Pushes the items towards the start or the end of the selection (-9.9 to 9.9). Fix Overlaps and Extend Gaps tidy up afterwards. |

### Selection

These change which items the next modifiers work on. Index 1 is the first item.

| Modifier | What it does |
|---|---|
| Deselect At (A/M) | Deselects the item at the index. |
| Get Tag (A/M) | Selects the items kept under a tag name. |
| Invert Selection (A/M) | Selects the items the stack made that were not selected, and the other way round. |
| Pattern Selection (A/M) | Selects by a pattern of 1s and 0s that repeats over the items (1-0-1-0 takes every other item). |
| Select All (A/M) | Selects every item the stack made. |
| Select at (A/M) | Adds the item at the index to the selection. |
| Select First, Select Last (A/M) | Keeps only the first or the last item selected. |
| Select Muted Items (A/M) | Keeps only the muted items selected. |
| Select Only At (A/M) | Selects only the item at the index. |
| Select Random (A/M) | Keeps each item selected by the probability (0 to 1). Follows the seed. |
| Tag (A/M) | Keeps the selected items under a tag name, for Get Tag later in the stack. |

### Specials

Ready-made stacks of their own, each with a few sliders, and the modifiers that fit no group.

| Modifier | What it does |
|---|---|
| Beat Chopper (A/M) | Splits into sixteenths, shuffles, and picks some for stutters, tuplets and an octave up; with a fade out and an extra shuffle. On MIDI items its fade lowers the velocities. |
| Delay Builder (A/M) | Repeats the item as delay taps: time, number of taps, feedback (dB per tap), pitch per tap, and Pogo to bend the timing. On MIDI items its pitch transposes. |
| Color (A/M) | Gives the selected items colours from a random gradient. |
| Position (A/M) | Parallel items each move a little, earlier or later, by a random amount (Timing as % of a beat), the top track fixed if wanted; New seed gives new positions (chapter "Position"). |
| Random source (A) | Gives audio items a sound file from a folder (Random, Shuffle, In order; Start keep, beginning or random), per Item or one file over the Whole selection (chapter "Random source"). |
| Snare Roll Builder (A/M) | Builds a roll from the item: repeats, swing, pitch and tension, with a small fade. On MIDI items its pitch transposes; the small fade works on audio only. |

## The Builder

ReaStack Builder is a second action for making modifiers of your own. It first asks for a library file: modifiers.json (the factory modifiers) or user_modifiers.json (your own, in libraries/user_files). Choose user_modifiers.json to keep the factory list as it is.

A modifier is a name, a tag (its group) and lines in the command language. Each line is a command, and after > a control and its label:

- `spl > si 2 1 16 > Times` – Split, with an integer slider from 1 to 16 that starts at 2.
- `nud > sd 0 -10 10 > Amount` – Nudge (Seconds), with a slider for decimals.
- `rev > cb 1 > Enabled` – the plain Reverse of every selected item, with a checkbox that is on.

The controls: si (integer slider), sd (decimal slider), cb (checkbox), inpi, inpd and inps (a box for an integer, a decimal or a text), and selp (the steps of a pattern). A line without a control runs as it is, so a modifier can hold a whole stack: look at Beat Chopper in modifiers.json for an example. Copy as command to clipboard gives the command line of a stack, a good start for a modifier of your own.

## Credits

- **Item Modifiers** by BirdBird, GPL-3.0: the stack, the modifiers, the command language, the Builder. Forum thread: https://forum.cockos.com/showthread.php?t=266975
- **ReaStack** changes by tjingboem productions: A/M labels and the MIDI versions, Seed, Volume per Item or Whole, Steps, ReaSnap, the window. ReaStack is free software under the GPL-3.0, like the original.
