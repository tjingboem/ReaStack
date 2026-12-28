-- @noindex
-- [ReaStack] (A), (M) or (A/M) after the name of each modifier: does it work on audio items, MIDI items, or both.
-- Tested in REAPER 7.86 on 26 Dec 2026: the doubtful ones rendered on an audio item (a sine) and on a MIDI item through
-- ReaSynth, and measured (pitch from zero crossings, level per eighth); the item and selection modifiers run on MIDI items.
-- Fade Out, Reverse and Pitch Ramp got MIDI versions the same day (basic_commands.lua), so they are A/M now.
-- Only the label shown changes: the names in modifiers.json, in saved stacks and in favourites stay as they were.
local AUDIO_ONLY = {
  ['Channel mode'] = 'The channel mode of audio items: Swap left and right, Mono, Left only, Right only, or the Polarity flipped, on all items, every second, every Nth or at random (the seed); or Ping-pong and Random left/right.\nMIDI items are left alone.',
  ['Random source'] = 'Audio items get a sound file from a folder, the same again with the same seed. Order: Random, Shuffle (each once), In order. Start: keep the offset, the beginning, or a random place.\nItem: each item its own file. Whole: one file per track, played through the items as one passage.\nRight-click the header to switch.\nMIDI items are left alone.',
  ['Crossfade'] = 'Audio items fade into each other. Length in % of a beat or as a note value (follows the tempo). Place: after the join, before it (the next attack stays on the beat), or centered. Presets: Even, Rising, Falling, or a curve from ReaCat.\nItem: the course runs over each track. Whole: over the whole selection. Items join when they touch or the gap is no larger than the length.\nRight-click the header to switch.\nMIDI items are left alone.',
}
local PARTLY = { -- A/M, with a note on what happens on MIDI items
  ['Volume'] = 'Presets: Flat, Fade In, Fade Out, Swell, Ramp up, Ramp down, Click guard, or a curve from ReaCat.\nItem: each item on its own (smooth). Whole: over all selected items of a track (steps).\nRight-click the header to switch.\nMIDI: the velocities of the notes change (Flat: the item volume; Click guard: audio only).',
  ['Transpose'] = 'Presets: Flat, Ramp up, Ramp down, or a curve from ReaCat.\nItem: each item on its own (ramps and curves glide inside each audio item). Whole: over all selected items of a track (steps).\nRight-click the header to switch.\nMIDI: the take pitch (Flat, Whole); per Item ramps and curves move the notes.',
  ['Humanize'] = 'Random time and level, the same again with the same seed. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve is the amount).\nItem: the shape runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes move and change velocity. Audio: the items move and change volume (always over the selection).',
  ['Pan'] = 'Presets: Flat, Left to right, Right to left, Alternate, Random (the seed), or a curve from ReaCat (low = left, high = right).\nItem: each item on its own (a take pan envelope inside audio items). Whole: over all selected items of a track (one place per item).\nRight-click the header to switch.\nMIDI: CC10 before each note.',
  ['Normalize'] = 'Presets: Peak or RMS, to a target in dB.\nItem: each item on its own. Whole: all selected items of a track as one long item, so the levels between them stay.\nRight-click the header to switch.\nAudio: the take volume. MIDI: the velocities, so the loudest note reaches the target (both presets).',
  ['Quantize'] = 'Moves towards the nearest grid line by Strength. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the strength).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes move (they keep their length). Audio: the items move (always over the selection).',
  ['Swing'] = 'The off-beats later: 50% straight, 66.7% triplet feel, up to 80%. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the swing).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes move (they keep their length). Audio: the items move (always over the selection).',
  ['Time warp'] = 'As if the tempo changed: Accelerando, Ritardando, or a curve from ReaCat (the speed, high = fast). The first and last event stay.\nItem: the notes inside each MIDI item. Whole: the items themselves (MIDI and audio).\nRight-click the header to switch.\nAudio items in Item mode move over the selection.',
  ['Take Offset'] = 'Moves the start inside the source (added to what is there). Presets: Flat, Scan forward, Scan back, Random (the seed), or a curve from ReaCat.\nItem: steps over the items of each source file. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the content of the item moves.',
  ['Note length'] = 'Staccato to legato. Presets: Flat (% of the length), Rising, Falling (from Shortest to Longest), Legato (up to the next note), or a curve from ReaCat.\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes. Audio: the item lengths (always over the selection).',
  ['Invert'] = 'Mirrors the pitches, high becomes low. Presets: Middle (the range stays), Around a note, First note (it stays).\nItem: the axis from each MIDI item. Whole: from all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes. Audio: the take pitch of the items (always over the selection).',
  ['Random pitch'] = 'A random pitch for each note or item within the Range, the same again with the same seed. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the Range).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes (chords can move together). Audio: the take pitch of the items (always over the selection).',
  ['Octave scatter'] = 'Notes or items jump up or down whole octaves at random (Chance, up to 3 Octaves), so the note names stay; the same again with the same seed. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the Chance).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes (chords can jump together). Audio: the take pitch of the items (always over the selection).',
  ['Gate'] = 'Cuts the tails to a length in beats (% of a beat or a note value, follows the tempo), so sounds stop on time; only shortens. Audio: a fade-out at the new end (Release, % of the length). MIDI: the notes end at the length. Presets: Even, Rising, Falling, or a curve from ReaCat (the length over the passage).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nAudio items always follow the course over the selection.',
  ['Accent'] = 'Some notes or items louder, the others a little softer. Pattern: Downbeats, Beats, Off-beats (on the project grid), Every N, Typed (x accent, . softer, - as it is), Random (Chance, the seed). A chord counts as one. Accent and Others: up to 12 dB (audio) or 64 velocity (MIDI). Presets: Even, Rising, Falling, or a curve from ReaCat (the strength over the passage).\nItem: counted over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the velocities. Audio: the item volume (always over the selection).',
  ['Mute'] = 'Mutes notes or items by Chance, the same again with the same seed; nothing is deleted. Presets: Even, Rising (more muted towards the end), Falling, or a curve from ReaCat (the curve times the Chance).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes (chords go together) or the whole MIDI items. Audio: the items (always over the selection).',
  ['Thin out'] = 'Deletes notes or items by Chance, the same again with the same seed. Presets: Even, Rising (sparser towards the end), Falling, or a curve from ReaCat (the curve times the Chance).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes (chords go together). Audio: the items (always over the selection).',
  ['Playrate'] = 'The speed of the items. Presets: Flat, Rising, Falling (from 1 to the Range factor), Random (the seed), or a curve from ReaCat.\nItem: every item stays where it is. Whole: the passage moves along like tape.\nRight-click the header to switch.\nAudio: tape (pitch goes with it) or Preserve pitch. MIDI: the take plays faster or slower.',
  ['Strum'] = 'The notes of a chord start one after another. Spread as % of a beat (follows the tempo). Direction: Down, Up, Alternate, Random (the seed). Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the Spread).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes of each chord. Audio: items on several tracks that start together (Down = top track first; always over the selection).',
  ['Retrograde'] = 'The pitches in reverse order, the rhythm stays (Reverse mirrors the time itself). A chord counts as one. Velocities too, Lengths too.\nItem: each MIDI item on its own. Whole: all selected items of a track as one line.\nRight-click the header to switch.\nMIDI: the notes. Audio: the take pitches of the items (always over the selection).',
  ['Row'] = 'A typed row of semitones over the notes or items, repeating. Offsets, or Steps (intervals that add up). Order: Forward, Backward, Pendulum, Random (the seed). Start at any number.\nItem: the row starts again in each MIDI item. Whole: it runs on over all selected items of a track.\nRight-click the header to switch.\nMIDI: the notes (chords as one). Audio: the take pitch (always over the selection).',
  ['Position'] = 'Parallel items (layers on several tracks) each move a little, earlier or later, by their own random amount. Timing as % of a beat. New seed: new positions.\nKeep the top track fixed: the highest selected track stays as the reference.\nAudio and MIDI items move whole.',
  ['Snap to a scale'] = 'Moves notes (and audio take pitches) to the nearest note of a 12-tone scale in a key: major, minor, modes, pentatonic, blues, whole tone, diminished, or your own. Nearest, Up or Down. Amount with presets and curves (the seed decides which notes).\nItem: the course runs over each MIDI item. Whole: over all selected items of a track.\nRight-click the header to switch.\nMicrotonal: snap here, then ReaMicro.',
  ['Split'] = 'Modes: Even (Times parts), Grid, Transients (audio), Notes (MIDI), Random (the seed).\nItem: each item on its own (Grid counted from each item start). Whole: all selected items of a track as one passage (Grid: the project grid).\nRight-click the header to switch.',
  ['Reverse'] = 'Items play backwards: audio takes reversed, on MIDI items the notes and controllers mirrored in time. Presets: Even, Rising, Falling, or a curve from ReaCat (the curve times the Chance, the seed picks), Every second.\nItem: each chosen item where it is. Whole: the whole selection mirrored in time, across tracks (Chance 0: only the order of the items turned around).\nRight-click the header to switch.',
  ['Beat Chopper'] = 'On MIDI items its Fade Out lowers the velocities.',
  ['Snare Roll Builder'] = 'On MIDI items its Pitch transposes; its small Fade works on audio only.',
  ['Delay Builder'] = 'On MIDI items its Pitch transposes (the speed stays).',
}
local TESTED = { -- the factory modifiers checked on MIDI items; user modifiers get no label
  ['Color']=1, ['Delete']=1, ['Delete At']=1, ['Deselect At']=1, ['Fix Overlaps']=1, ['Fix Overlaps (Extend)']=1, ['Get Tag']=1,
  ['Invert Selection']=1, ['Nudge (Beats)']=1, ['Nudge (Seconds)']=1, ['Pattern Selection']=1, ['Repeat']=1,
  ['Select All']=1, ['Select First']=1, ['Select Last']=1, ['Select Muted Items']=1, ['Select Only At']=1, ['Select Random']=1,
  ['Select at']=1, ['Set Length (Beats)']=1, ['Set Length (Ratio)']=1, ['Set Length (Seconds)']=1, ['Shuffle Items']=1,
  ['Stutter']=1, ['Tag']=1, ['Tension']=1,
  
}
local function trim(s) return (tostring(s or ''):gsub('^%s+', ''):gsub('%s+$', '')) end

function mod_am(mod)
  local n = trim(mod.name)
  if AUDIO_ONLY[n] then return 'A', AUDIO_ONLY[n] end
  if PARTLY[n] then return 'A/M', PARTLY[n] end
  if TESTED[n] then return 'A/M', nil end
  return nil, nil
end

function mod_label(mod)
  local am = mod_am(mod)
  return am and (trim(mod.name) .. ' (' .. am .. ')') or mod.name
end

function mod_am_tooltip(mod)
  local am, note = mod_am(mod)
  if not am then return end
  if reaper.ImGui_IsItemHovered(ctx) then
    local what = (am == 'A') and 'Audio items.' or 'Audio and MIDI items.'
    reaper.ImGui_SetTooltip(ctx, note and (what .. '\n' .. note) or what)
  end
end
