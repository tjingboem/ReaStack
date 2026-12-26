-- @noindex
-- [ReaStack] (A), (M) or (A/M) after the name of each modifier: does it work on audio items, MIDI items, or both.
-- Tested in REAPER 7.86 on 26 Dec 2026: the doubtful ones rendered on an audio item (a sine) and on a MIDI item through
-- ReaSynth, and measured (pitch from zero crossings, level per eighth); the item and selection modifiers run on MIDI items.
-- Fade Out, Reverse and Pitch Ramp got MIDI versions the same day (basic_commands.lua), so they are A/M now.
-- Only the label shown changes: the names in modifiers.json, in saved stacks and in favourites stay as they were.
local AUDIO_ONLY = {
  ['Small Fade Out'] = 'Audio only: a 10 ms fade against clicks; a MIDI item has no clicks to remove.',
}
local PARTLY = { -- A/M, with a note on what happens on MIDI items
  ['Fade Out (Selection)'] = 'One fade over all selected items together, from the first start to the last end (Fade Out fades each item on its own).\nAudio: the items get lower volumes along the fade. MIDI: the notes get lower velocities along the fade.',
  ['Fade Out'] = 'Each item gets its own fade (for one fade over all selected items: Fade Out (Selection)).\nOn a MIDI item (where an item fade does nothing) the notes in the fade get lower velocities, down to 1 at the end.',
  ['Reverse'] = 'On a MIDI item the notes and controllers are mirrored in time.',
  ['Pitch Ramp (Rate)'] = 'Audio: the playback rate goes up or down from item to item (pitch and speed).\nMIDI: each next item is transposed a little further (the speed stays).',
  ['Beat Chopper'] = 'On MIDI items its Fade Out lowers the velocities.',
  ['Snare Roll Builder'] = 'On MIDI items its Pitch transposes; its small Fade works on audio only.',
  ['Delay Builder'] = 'On MIDI items its Pitch transposes (the speed stays).',
}
local TESTED = { -- the factory modifiers checked on MIDI items; user modifiers get no label
  ['Color']=1, ['Delete']=1, ['Delete At']=1, ['Deselect At']=1, ['Fix Overlaps']=1, ['Fix Overlaps (Extend)']=1, ['Get Tag']=1,
  ['Invert Selection']=1, ['Mute']=1, ['Nudge (Beats)']=1, ['Nudge (Seconds)']=1, ['Pattern Selection']=1, ['Repeat']=1,
  ['Select All']=1, ['Select First']=1, ['Select Last']=1, ['Select Muted Items']=1, ['Select Only At']=1, ['Select Random']=1,
  ['Select at']=1, ['Set Length (Beats)']=1, ['Set Length (Ratio)']=1, ['Set Length (Seconds)']=1, ['Shuffle Items']=1,
  ['Split']=1, ['Stutter']=1, ['Tag']=1, ['Take Offset (Seconds)']=1, ['Tension']=1, ['Transpose']=1, ['Volume']=1,
  ['Volume Ramp']=1,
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
