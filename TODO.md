# ReaStack TODO

## Go through every modifier, one by one (his plan, 26 Dec 2026)

For each: what it does, whether the slider range and direction make sense, A/M behaviour, whether a
"whole selection" version is wanted. Done so far: Fade Out (slider 0-2000 ms, was 500-0), Fade Out (Selection) (new),
MIDI versions of Fade Out, Reverse, Pitch Ramp.

| Group | Modifier | Checked | Notes |
|---|---|---|---|
| Special | Beat Chopper | | |
| Special | Delay Builder | | |
| Special | Snare Roll Builder | | |
| Basic | Color | | |
| Basic | Delete | | |
| Level | Fade Out | 26 Dec | GOES (his word): a fade is a special case of Volume; old stacks load as Volume with shape Fade Out. |
| Level | Fade In | 26 Dec | Not made: Volume with shape Fade In. |
| Basic | Fix Overlaps | | |
| Basic | Fix Overlaps (Extend) | | |
| Basic | Mute | | |
| Basic | Nudge (Beats) | | |
| Basic | Nudge (Seconds) | | |
| Basic | Pitch Ramp (Rate) | | |
| Basic | Repeat | | |
| Basic | Reverse | | |
| Basic | Set Length (Beats) | | |
| Basic | Set Length (Ratio) | | |
| Basic | Set Length (Seconds) | | |
| Basic | Shuffle Items | | |
| Level | Small Fade Out | 26 Dec | GOES: preset Click guard of Volume. |
| Basic | Split | | |
| Basic | Stutter | | |
| Basic | Take Offset (Seconds) | | |
| Basic | Tension | | |
| Basic | Transpose | | |
| Level | Volume I/W | 26 Dec | THE level action (fades are shapes of it). Shape row: built-in Flat (default), Fade In, Fade Out, Swell, Ramp (no catalogue needed) + Latest / ReaCat... Range in dB; fades always reach silence. Item (smooth): Flat = item volume; Fade In/Out/Swell = REAPER item fades in % of each item (REAPER fade shapes, defaults Fade In 5%, Fade Out 10%, may overlap); Ramp/ReaCat = take volume envelope inside each audio item. Whole (steps): item volumes in steps over the span (% of the span, default 100%), real fade on the first item (Fade In) or last item (Fade Out). MIDI (both modes): velocities per note. Old stacks: Fade Out / Volume Ramp / Fade Out (Selection) load as Volume with that shape. PRESETS (his wish), each in Item and Whole: Flat, Fade In, Fade Out, Swell, Ramp up, Ramp down, Click guard (10 ms fade-out, Item only; replaces Small Fade Out); a preset sets shape + default length/range, the sliders stay free. Two Volumes can be stacked: one per Item, one over the Whole (item volumes multiply; item fades and the whole-steps add up). |
| Level | Volume Ramp | 26 Dec | GOES: Volume with shape Ramp. |
| Selection | Delete At | | |
| Selection | Deselect At | | |
| Selection | Fade Out (Selection) | 26 Dec | GOES: Volume [whole] with shape Fade Out. |
| Selection | Get Tag | | |
| Selection | Invert Selection | | |
| Selection | Pattern Selection | | |
| Selection | Select All | | |
| Selection | Select at | | |
| Selection | Select First | | |
| Selection | Select Last | | |
| Selection | Select Muted Items | | |
| Selection | Select Only At | | |
| Selection | Select Random | | |
| Selection | Tag | | |

## Design: Item / Whole per modifier (decided with him 26 Dec 2026, not built)

Every modifier where it makes sense gets a switch Item / Whole in its header, Item by default (old stacks and presets give the same
result). The header colour shows the mode: the dark green of now for Item, dark red for Whole. A modifier with a value over time
also gets a Shape row: Latest / ReaCat... (ReaCatPicker.receiver, copies of ReaCatPicker.lua and ReaCat.lua); no shape = a straight line.
The curve is stored in the stack as points (Save, presets, Steps, S and generated scripts keep working without the catalogue).

His answers (26 Dec 2026):
- Span: each TRACK gets its own span (first start to last end of the selected items on that track).
- Gaps in the selection: optional (a checkbox: the curve runs through the gaps by time, or skips them).
- Whole = STEPS (one value per item); Item = SMOOTH (a real fade, a course inside each item). Holds for the fades on audio
  (Whole: item volumes in steps, as Fade Out (Selection) now), the fades on MIDI (both modes: velocities per note, his answer to Q4 of Fade Out)
  and the ramps.
- Pan on MIDI: CC10.
- Reverse [whole] on MIDI: mirror the item positions and the notes inside each item.
  28 Dec: BUILT for audio and MIDI (ReverseCtl, reverse_shape / command rvs; Time group, A/M): Chance + presets, Every second; W mirrors the whole selection across tracks. Tested by script (all, every second, seed repeat, Rising, Whole backwards, Whole order only), screenshot. Old rev stays.
- Split [whole]: notes that cross a cut are cut too.
- Rate or Pitch for audio: optional (a choice in the modifier).
- Reference (his answer, 26 Dec): the first selected item is the reference and stays as it is; the curve STARTS ON THE 2ND ITEM.
  "My rule is a starting point" (his words): the START of the shape can be dragged to the 2nd, 3rd ... item, and the shape
  is scaled to fit (his idea, 26 Dec). Proposal: draw the curve over the item strip in the window, with a start handle that
  snaps to item starts; items before the start stay as they are. The END is fixed: the end of the last selected item (his
  answer, 26 Dec); no end handle.
  28 Dec: start handle DROPPED (his word: no use for it). Layer (copies on new tracks) DROPPED too.
  Exception (his yes, 26 Dec): for the FADES the first item is part of the curve (Fade In [whole] starts silent on item 1).
- Shape in Item mode works inside each item (smooth); in Whole mode it works in steps, one value per item, beginning on the 2nd item.
- Builder: no Item / Whole switch for modifiers of your own.
- Order of work: Fade Out and Fade In first, then Volume and Transpose with Shape, then Reverse, Split and Stutter [whole].

- Fade Out (Selection): REMOVE (old stacks load as Fade Out [whole]).
- The groups: RE-ORGANIZE. One list in which an action can be added per Item (dark green) or Whole (dark red); actions that fit
  no category go to Specials. Accepted as a START (he goes through all actions one by one for the details):
  Level (Fade In I/W, Fade Out I/W, Volume I/W, Volume Ramp I/W, Pan I/W, Mute, Small Fade Out), Pitch (Transpose I/W,
  Pitch Ramp I/W), Cut (Split I/W, Stutter I/W, Repeat, Delete, Delete At), Time (Reverse I/W, Set Length (Ratio) I/W,
  Set Length (Beats/Seconds), Take Offset I/W, Nudge, Shuffle, Tension, Fix Overlaps x2), Selection (Select Random I/W, the
  select commands, Tag, Get Tag), Specials (Beat Chopper, Delay Builder, Snare Roll Builder, Color); Favourites and All stay.
  In the list: a green I and a red W at the right of an I/W row; click on the name = Item; right-click a stack header switches.
- Mute: no extra button to go through muted items; instead a ReaCat shape decides which items are muted (his idea, 26 Dec).
  To decide in the one-by-one review: curve above a threshold = muted, or the curve as the chance (follows the seed).
  28 Dec: his choice = the curve as the chance. BUILT (MuteCtl, mute_chance / command mtc; Level group, A/M; MIDI Notes or Items); tested by script (seed repeat, other seed, Rising/Falling Item and Whole, keep, chords on/off, Items mode, chance 0), screenshot. Old m stays for saved stacks.

| Action | Item | Whole | Controls |
|---|---|---|---|
| Fade In (A/M), new | each item fades in | one fade-in from the first start | Length (ms / % of span), Shape |
| Fade Out (A/M) | each item fades out | one fade-out to the last end (replaces Fade Out (Selection)) | Length (ms / %), Shape |
| Volume (A/M) | same dB for every item | dB from a curve over the span | dB / Range, Shape |
| Transpose (A/M) | same semitones for every item | semitones from a curve over the span | Semitones / Range, Shape, Rate/Pitch |
| Pan (A/M), new | same pan (MIDI: CC10) | pan from a curve over the span | Pan / Range, Shape |
| Pitch Ramp (A/M) | step per item in the row | by time over the span | Offset, Rate/Pitch |
| Volume Ramp (A/M) | step per item in the row | by time over the span | Offset dB |
| Reverse (A/M) | each item backwards, in place | the passage backwards: order mirrored, each item reversed | - |
| Split (A/M) | each item into N parts | the span cut at N equal points | Times |
| Stutter (A/M) | each item repeats its beginning | the first 1/N of the passage, N times | Times |
| Set Length (Ratio) (A/M) | each item shorter, positions stay | the passage squeezed or stretched, positions move too | Ratio |
| Take Offset (A/M) | same offset for every item | offset from a curve (a scan through the source) | Seconds / Range, Shape |
| Select Random (A/M) | same chance for every item | chance from a curve (where the choices fall) | Probability, Shape |

No switch: Shuffle Items, Repeat, Tension, Fix Overlaps (Extend), Color (already whole); Mute, Delete, Nudge, Set Length
(Beats/Seconds), Small Fade Out (no difference); the Selection group (chooses items); the Specials.

Checked against the other Michaela tools (26 Dec): curves over a span exist for NOTES (ReaNvelopes Note value, ReaShapeM,
ReaTransM ramps) and for ENVELOPES (ReaNvelopes, also take envelopes, one take at a time); ReaVariator varies items at random per
item. Nobody sets item properties from a curve over the selection, and nobody does Reverse / Split / Stutter over the whole passage.
REAPER's own fade actions work per item only.

## To discuss: automation items (or take envelopes) instead of changing the items

ReaNvelopes already writes curves as automation items (track and take envelopes): the manual can point there for
the non-destructive route. Which actions are better as an automation item (non-destructive, editable, can take a ReaCat shape, ReaNvelopes writes them)?
- Candidates: Fade Out / Fade In (Selection), Swell, Volume Ramp, a pan spread.
- Automation items sit on a TRACK envelope: they work on everything on that track in that time (also MIDI, after the instrument),
  not per item; they move with the items only with REAPER's "envelope points move with items" setting.
- Take envelopes are the per-item alternative: also non-destructive, they move with the item. To test: do take volume/pan
  envelopes work on MIDI takes?
- Pitch has no track envelope of its own (would need an FX such as ReaPitch).
- Note: ReaStack is mostly non-destructive already (volume, fades, pitch, rate are item properties; the sound files are untouched).
  Destructive are the MIDI note edits (velocity, mirrored notes) and the cutting up; Steps (plan step 4) will make those reversible.

## Plan steps still open

4. Steps: done 26 Dec (libraries/steps.lua), tested by him.
5. ReaSnap: done 26 Dec (Launcher row + icon, Close All, numbering, S reopens the last Apply, + ReaStack in take names).
6. Manual: doc/ReaStack_Manual.md + doc/ReaStack.odt written 26 Dec (PDF export his). Michaela entry: see 8.
7. Item / Whole (design above). Volume BUILT 27 Dec (libraries/volume.lua + volume_shape in basic_commands.lua, command vol; ReaCat.lua/ReaCatPicker.lua copies loaded with the native ImGui functions); engine tested by script in a test REAPER, his test pending. Not built yet: gaps checkbox, draggable shape start.
   27 Dec: list REGROUPED (Level, Pitch, Cut, Time, Selection, Specials; Color in Specials); fade shapes measured in REAPER and the menu reduced to the five distinct ones (Linear, Fast, Slow, S-curve, S-curve steep; shapes 2-4 are linear at curvature 0).
   27 Dec: Transpose BUILT (TransposeCtl in volume.lua, transpose_shape / command trs); tested by script (pitch measured) and screenshot. Pitch Ramp (Rate) GOES (his word, 27 Dec): Transpose Whole + Ramp + Rate does it by time.
   27 Dec: Humanize BUILT (HumanizeCtl in volume.lua, humanize_shape / command hum; Time group); engine tested by script (seed repeat, Rising/Falling/Curve, Item vs Whole), screenshot; his test pending. Timing as % of a beat at the local tempo (his wish), tested with a tempo change.
   27 Dec: Pan BUILT (PanCtl in volume.lua, pan_shape / command pns; Level group); tested by script (left/right levels measured on a tone, CC10 values, seed repeat, two Pans add up), screenshot. I and W buttons the same width.
   27 Dec: Normalize BUILT (NormalizeCtl, normalize_shape / command nrm; Level group; measurements cached per source/offset/length/rate); tested by script (peaks measured, Whole keeps differences, RMS, Volume on top), screenshot.
   27 Dec: Quantize BUILT (QuantizeCtl, quantize_shape / command qnt; Time group); tested by script (100%/50%, Rising Item/Whole, 1/8T, project grid, Humanize then Quantize back on the grid, lengths kept), screenshot.
   27 Dec: Swing BUILT (SwingCtl, swing_shape / command swg; Time group); tested by script (66.7% = +83 ms at 120 BPM 1/8, 60% = +50 ms, Rising Item/Whole, Quantize undoes it), screenshot.
   27 Dec: Time warp BUILT (TimewarpCtl, timewarp_shape / command twp; Time group). Whole moves the ITEMS (notes would leave their item: first try clamped them at the item edge), Item moves the notes. Tested by script, screenshot.
   27 Dec: Take Offset BUILT (TakeOffsetCtl, takeoffset_shape / command tof; replaces Take Offset (Seconds), old ofs command stays for saved stacks). Item = steps per source file, Whole = per track. Headers: [item]/[whole] left, bold name centred; slider handle 11 px. Tested by script, screenshot.
   27 Dec: Note length BUILT (NoteLengthCtl, notelength_shape / command nln; Time group); tested by script (Flat, Rising Item/Whole, Falling, Legato with a chord, Curve), screenshot.
   27 Dec: Invert BUILT (InvertCtl, invert_shape / command inv; Pitch group); tested by script (Middle/First/Around, Item/Whole, audio take pitch, twice = back), screenshot.
   27 Dec: Split with modes BUILT (SplitCtl, split_modes / command spm, fc_add_new_item in state.lua; replaces Split in the list, name kept 'Split ' for favourites). Tested by script (Even/Grid Item and Whole, transients of a click file, notes with a chord, Random with seed), screenshot.
   27 Dec: Crossfade BUILT (XfadeCtl, crossfade_shape / command xfd; Level group, A); tested by script (touching pieces, gap closed in Whole, existing overlap kept, Rising lengths, shape), screenshot.
   27 Dec: Random pitch BUILT (RandPitchCtl, random_pitch / command prn; Pitch group, A/M); tested by script (seed repeats, other seed, up/down only, chords together/apart, Rising Item vs Whole, audio cents), screenshot.
   27 Dec: Octave scatter BUILT (OctScatterCtl, octave_scatter / command osc; Pitch group, A/M); tested by script (seed repeats, up/down only, folds at 0/127, chords, Rising Item vs Whole, 0%), screenshot.
   27 Dec: Thin out BUILT (ThinOutCtl, thin_out / command thn; Cut group, A/M); tested by script (seed repeats, Keep first Item/Whole, 100%, Rising, chords apart, stack goes on after), screenshot.
   27 Dec: Random source BUILT (RandSourceCtl, random_source / command rsrc, folder as hex; Specials group, A); tested by script (seed repeats, Shuffle, In order, subfolders, Random place, Whole passage, keep wraps, MIDI untouched, no folder), screenshot. Last folder kept in ExtState ReaStack/random_source_folder.
   28 Dec: Favourites: Delete from Favourites (right-click on the name too), saved stacks under Favourites (click loads, right-click deletes with a question), one group open at a time. Screenshot only (clicks not testable here). Save goes to <project>/ReaStack (his wish: portable on the USB stick); unsaved project: user_files/modifier_stacks with a message; tested by script (file lands in proj/ReaStack, listed under "this project").
   28 Dec: Steps row: the step list as wide as its text; the number of selected items in red at the right. Empty items (no take) no longer stop ReaStack (waveform_peaks.lua).
   28 Dec: Playrate BUILT (PlayrateCtl, playrate_shape / command prt; Time group, A/M); tested by script (Flat Item/Whole tape positions, Rising geometric, semitone steps, Random seed, preserve pitch, length stays, twice = 4x), screenshot.
   28 Dec: Strum BUILT (StrumCtl, strum_shape / command stm; Time group, A/M; spread % of a beat, his wish); tested by script (Down/Up/Alternate/Random seed, Rising Item vs Whole, ends move, 60 BPM doubles, audio across tracks), screenshot.
   28 Dec: Retrograde BUILT (RetroCtl, retrograde_shape / command rtg; Pitch group, A/M); tested by script (Item, Whole over two items, chord as a whole, velocities + lengths, twice = back, audio), screenshot.
   28 Dec: Bypass in the header right-click (mod.bypass; compile skips it, all bypassed = osa; grey card, '-' in the circle, settings disabled; the active cards counted 1, -, -, 2, his wish); screenshot + compiled command checked.
   28 Dec: Row BUILT (RowCtl, row_shape / command row, numbers with commas; Pitch group, A/M); tested by script (Offsets, Backward, Pendulum, Start, Random seed, Steps with and without Fold, chords, audio cents), screenshot.
   28 Dec: Channel mode BUILT with Polarity (ChanModeCtl, channel_mode / command chm; Level group, A, no I/W); tested by script (all presets, seed repeat, polarity Alternate, Ping-pong + Polarity, MIDI untouched), screenshot.
   28 Dec: Position BUILT in Specials (PositionCtl, position_shape / command pos; Timing % of a beat, Keep the top track fixed, his choice); tested by script (seed repeat, other seed, top fixed or moving, 2% within 10 ms, 10% within 50 ms, MIDI item moves), screenshot.
   28 Dec: Accent BUILT (AccentCtl, accent_shape / command acc; Level group, A/M): Downbeats, Beats, Off-beats, Every N, Typed, Random; Accent/Others %; tested by script (grid patterns incl. a humanized item, Every N Item vs Whole, Typed with -, seed repeat, Rising Whole), screenshot.
   28 Dec: Gate BUILT (GateCtl, gate_shape / command gat; Time group, A/M): Unit % of a beat / note value, Release % + Fade shape, only shortens; tested by script (note value, %, release shortening the fade-in, Rising Item/Whole, 60 BPM), screenshot.
   28 Dec: Snap to a scale BUILT, 12-tone only (his choice; microtonal = ReaMicro) (SnapScaleCtl, snap_scale / command snp; Pitch group, A/M); tested by script (major nearest/up/down, ties down, pentatonic with avoid doubles, custom, Amount seed, Rising Item vs Whole, audio cents), screenshot.
   RESOLVED 28 Dec (his choice, all of the proposal): command xfb; Length in % of a beat or a note value, gap rule follows the length, Place After / Before / Centered, W = the course over the whole selection, no gap closing; xfd stays for saved stacks. Was: how Crossfade W should work. Now W closes gaps by lengthening the item before; a full sample has no audio left, so with loop source on it starts again in the gap. Options: W = the course over the whole selection, no gap closing; gap closing only where the source has audio left; or no W for Crossfade.
8. Michaela entry: michaela_tools.txt + Michaela.md rows written 27 Dec.
