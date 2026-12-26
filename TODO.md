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

## Ideas: actions over the whole selection (to decide together)

- Fade In (Selection): the mirror of Fade Out (Selection).
- Swell: in and out over the selection.
- Volume and Pitch Ramp by TIME over the selection (the present ramps go by item number, not by position).
- Reverse the selection: the order of the items mirrored in time (each item itself unchanged).

## To discuss: automation items (or take envelopes) instead of changing the items

Which actions are better as an automation item (non-destructive, editable, can take a ReaCat shape, ReaNvelopes writes them)?
- Candidates: Fade Out / Fade In (Selection), Swell, Volume Ramp, a pan spread.
- Automation items sit on a TRACK envelope: they work on everything on that track in that time (also MIDI, after the instrument),
  not per item; they move with the items only with REAPER's "envelope points move with items" setting.
- Take envelopes are the per-item alternative: also non-destructive, they move with the item. To test: do take volume/pan
  envelopes work on MIDI takes?
- Pitch has no track envelope of its own (would need an FX such as ReaPitch).
- Note: ReaStack is mostly non-destructive already (volume, fades, pitch, rate are item properties; the sound files are untouched).
  Destructive are the MIDI note edits (velocity, mirrored notes) and the cutting up; Steps (plan step 4) will make those reversible.

## Plan steps still open

4. Steps: built 26 Dec (libraries/steps.lua), his test pending.
5. ReaSnap: done 26 Dec (Launcher row + icon, Close All, numbering, S reopens the last Apply, + ReaStack in take names).
6. Manual and Michaela entry.
