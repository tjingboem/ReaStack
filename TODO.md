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
| Basic | Fade Out | | |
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
| Basic | Small Fade Out | | |
| Basic | Split | | |
| Basic | Stutter | | |
| Basic | Take Offset (Seconds) | | |
| Basic | Tension | | |
| Basic | Transpose | | |
| Basic | Volume | | |
| Basic | Volume Ramp | | |
| Selection | Delete At | | |
| Selection | Deselect At | | |
| Selection | Fade Out (Selection) | | |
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
  (Whole: item volumes in steps, as Fade Out (Selection) now), the fades on MIDI (Whole: velocities by item, Item: by note time)
  and the ramps.
- Pan on MIDI: CC10.
- Reverse [whole] on MIDI: mirror the item positions and the notes inside each item.
- Split [whole]: notes that cross a cut are cut too.
- Rate or Pitch for audio: optional (a choice in the modifier).
- Reference (his answer, 26 Dec): the first selected item is the reference and stays as it is; the curve STARTS ON THE 2ND ITEM.
  "My rule is a starting point" (his words): the START of the shape can be dragged to the 2nd, 3rd ... item, and the shape
  is scaled to fit (his idea, 26 Dec). Proposal: draw the curve over the item strip in the window, with a start handle that
  snaps to item starts; items before the start stay as they are. The END is fixed: the end of the last selected item (his
  answer, 26 Dec); no end handle.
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
6. Manual: doc/ReaStack_Manual.md + doc/ReaStack.odt written 26 Dec (PDF export his). Michaela entry still to do.
7. Item / Whole (design above).
