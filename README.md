# ReaStack

A REAPER script for beat manipulation on items: stack modifiers (split, stutter, repeat, shuffle, nudge,
tension, select by chance or pattern, ...) on the selected items, hear the result while you move the
sliders, apply it when it is right.

ReaStack is tjingboem's copy of **Item Modifiers by BirdBird** (version 0.4.4), from
https://github.com/Bird-Bird/ReaScript_Testing (folder `Item Modifiers`, GPL-3.0; copied from commit
ae0c0d7, 26 Nov 2025; the Item Modifiers files themselves were last changed there on 28 Nov 2022).
The modifiers, the stack, the live preview and the Builder are BirdBird's work. Forum thread:
https://forum.cockos.com/showthread.php?t=266975

## What is changed

- Name and window: `ReaStack.lua` and `ReaStack Builder.lua` (were `BirdBird_Item Modifiers.lua` and
  `BirdBird_Item Modifier Builder.lua`), window titles ReaStack and ReaStack Builder, "tjingboem productions"
  in grey in the title bar.
- A generated script (Copy > as script) loads ReaStack from wherever it is installed (was a fixed BirdBird path).

- Seed: every random choice follows one number that can be typed and is kept (also in saved stacks and generated scripts).
- (A) or (A/M) after the names; a MIDI version of Reverse.
- Order numbers in a circle on the stack headers.
- Steps: every Apply is kept on the group of items it made; Back, Forward and a list go to any step.
- ReaSnap: Launcher, Close All, window number, S reopens the last Apply; " + ReaStack" in the take names.
- Volume: the one level modifier, with presets (Flat, Fade In, Fade Out, Swell, Ramp up, Ramp down, Click guard)
  and curves from ReaCat (Latest or the picker; `ReaCat.lua` and `ReaCatPicker.lua` from tjingboem/ReaCat),
  per Item or over the Whole selection (green I / red W in the list, dark green / dark red headers, right-click
  a header to switch). Fade Out, Volume Ramp, Small Fade Out, Fade Out (Selection) and (with Transpose) Pitch Ramp left the list; saved stacks
  that hold them still run.
- Transpose the same way: presets Flat, Ramp up, Ramp down and ReaCat curves, per Item (a glide: take pitch envelope;
  MIDI notes move) or over the Whole selection (steps), Semitones only, Rate (pitch and speed); amounts in semitones or as a Ratio (a factor such as 3/2;
  ramps in equal steps of frequency).
- Humanize: random timing (% of a beat, follows the tempo) and level (dB) following the seed, presets Even, Rising, Falling and ReaCat curves
  (the curve is the amount), per Item or over the Whole selection; MIDI notes move, audio items move.
- Pan: presets Flat, Left to right, Right to left, Alternate, Random (seed) and ReaCat curves, Width, per Item (take pan
  envelope) or over the Whole selection (take pan per item); CC10 before each note on MIDI items; two Pans add up.
- Normalize: Peak or RMS to a target, per Item or over the Whole selection (all items of a track as one, the levels
  between them stay); take volume on audio, velocities on MIDI.
- Quantize: towards the grid (project grid or 1/2 to 1/32, triplets) by Strength, presets Even, Rising, Falling and
  ReaCat curves, per Item or over the Whole selection; the same events as Humanize.
- Swing: the off-beats later (grid 1/4 to 1/32, 50% straight to 80%), presets Even, Rising, Falling and ReaCat curves,
  per Item or over the Whole selection; the same events as Humanize.
- Time warp: as if the tempo changed (Accelerando, Ritardando, ReaCat curve as the speed), Strength; per Item the notes
  inside each MIDI item move, over the Whole selection the items move; first and last stay.
- Take Offset (replaces Take Offset (Seconds)): Flat, Scan forward, Scan back, Random, ReaCat curve; steps from item
  to item, per Item (each source file) or over the Whole selection; adds to the offset that is there.
- Note length: staccato to legato (Flat %, Rising, Falling between Shortest and Longest, Legato up to the next note,
  ReaCat curve), per Item or over the Whole selection; MIDI notes, audio item lengths.
- Invert: mirrors the pitches around the middle, a note or the first note, per Item or over the Whole selection; MIDI
  notes, audio take pitch.
- Random pitch: a random pitch per note or item within a Range (up and down, up or down only), chords together,
  audio in semitones or cents; presets Even, Rising, Falling and ReaCat curves; per Item or over the Whole selection.
- Thin out: deletes notes or items by Chance (Keep first, Chords together); presets Even, Rising, Falling and ReaCat
  curves; per Item or over the Whole selection.
- Random source (audio): a sound file from a folder per item (Random, Shuffle, In order; Start keep, beginning,
  random; Subfolders), or one file per track played through the items (Whole).
- Playrate: speed of audio (tape or Preserve pitch) and MIDI items; Flat, Rising, Falling, Random, ReaCat curves;
  Length follows, Semitone steps; per Item (items stay) or Whole (the passage moves like tape).
- Strum: chord notes one after another, Spread as % of a beat (follows tempo), Down/Up/Alternate/Random, Keep ends;
  presets and ReaCat curves; per Item or Whole; audio: items on several tracks that start together.
- Retrograde: pitches in reverse order, rhythm stays, chords as wholes; Velocities too, Lengths too; per Item or
  Whole; audio: take pitches.
- Row: a typed row of semitones over notes or items (Offsets or Steps with Fold; Forward, Backward, Pendulum,
  Random; Start at; Chords together); per Item (starts again) or Whole (runs on).
- Channel mode (audio): Swap, Mono, Left only, Right only, Polarity on All, Alternate, Every Nth, Random items;
  Ping-pong and Random left/right. No Item / Whole.
- Position (Specials): parallel items move a little by random amounts (% of a beat), Keep the top track fixed.
- Snap to a scale: notes and take pitches to a 12-tone scale in a key (14 scales or Custom), Nearest/Up/Down,
  Amount with presets and curves, Avoid doubles; per Item or Whole. Microtonal stays with ReaMicro.
- Octave scatter: notes or items jump whole octaves at random (Chance, up to 3 octaves, direction), chords together;
  presets Even, Rising, Falling and ReaCat curves; per Item or over the Whole selection.
- Split with modes: Even, Grid, Transients (audio), Notes (MIDI), Random (seed), per Item or over the Whole selection
  (the passage of a track); the old spl command stays for Beat Chopper and saved stacks.
- Reverse (A/M): which items play backwards by Chance (presets, ReaCat curves) or every second; Whole mirrors the whole
  selection in time across tracks (Chance 0: only the order turned around); the old rev command stays for saved stacks.
- Gate (A/M): tails cut to a length in beats (% of a beat or a note value), only shortens; Release fade on audio with a
  Fade shape; presets and ReaCat curves; per Item or Whole.
- Accent (A/M): some notes or items louder, the others softer (up to +-12 dB / +-64 velocity); Pattern Downbeats, Beats,
  Off-beats (project grid), Every N, Typed (x . -), Random (seed); presets and ReaCat curves; per Item or Whole.
- Mute (A/M): mutes notes or items by Chance (the seed), nothing deleted; presets Even, Rising, Falling and ReaCat curves;
  Keep first, Chords together, MIDI Notes or Items; per Item or Whole; the old m command stays for saved stacks.
- Crossfade (audio): Length in % of a beat or as a note value (follows the tempo), Place After / Before / Centered, Fade shape,
  presets Even, Rising, Falling and ReaCat curves; joins items that touch or have a gap up to the Length (no gaps closed);
  the course per track (Item) or over the Whole selection; the old xfd command stays for saved stacks.
- Favourites: right-click Delete from Favourites (also on the name of I/W rows); saved stacks listed there (click
  loads, right-click deletes); Save writes to <project>/ReaStack (portable), unsaved project: user_files; one group open at a time.
- Bypass: right-click a stack header; the card turns grey, the circle shows -, the stack runs without it.
- Stack headers: [item] / [whole] at the left, the name in bold in the middle; smaller slider handles, green for Item
  and red for Whole.
- The list in groups by what a modifier does: Level, Pitch, Cut, Time, Selection, Specials (were Special, Basic, Selection).
- Manual: `doc/ReaStack.odt` (source `doc/ReaStack_Manual.md`, built with `tools/make_manual.py`).

## Install

Copy the folder `ReaStack` to `Scripts/tjingboem/ReaStack` in REAPER's resource folder and load
`ReaStack.lua` as an action. Needs ReaImGui (with the ReaTeam Extensions `imgui.lua` shim) and
js_ReaScriptAPI, like the original.

## Licence

GPL-3.0, as the original (see LICENSE). Original code: BirdBird. Changes: tjingboem.
