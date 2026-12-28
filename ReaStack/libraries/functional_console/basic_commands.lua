-- @noindex

function print_example()
  local ex = [[
  dofile(reaper.GetResourcePath() .. '/Scripts/BirdBird ReaScript Testing/Functional Console/functional_console_libraries/base.lua')
  local ret, err = ext_execute("*p1", true)]]
  reaper.ShowConsoleMsg(ex)
end

function grid_is_triplet()
  local ret, division, swingmode, swingamt = reaper.GetSetProjectGrid( 0, false)
  local r_div = 1/division
  if r_div % 3 == 0 then
    return true
  elseif r_div % 2 == 0 then
    return false
  else
    return false
  end
end

function shuffle(t)
  local tbl = {}
  for i = 1, #t do
    tbl[i] = t[i]
  end
  for i = #tbl, 2, -1 do
    local j = math.random(i)
    tbl[i], tbl[j] = tbl[j], tbl[i]
  end
  return tbl
end

function shuffle_item_positions()
  local items = get_selected_items()
  local items_shuffled = shuffle(items)
  local pos = {}
  for i = 1, #items do
    local item_s = items_shuffled[i]
    local item_pos = reaper.GetMediaItemInfo_Value(item_s, 'D_POSITION')
    table.insert(pos, item_pos)
  end
  for i = 1, #pos do
    local pos_sh = pos[i]
    reaper.SetMediaItemInfo_Value(items[i], 'D_POSITION', pos_sh)
  end
end

function stutter_item(item)
  local track = reaper.GetMediaItem_Track(item)
  local item_pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local item_len = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')

  local div = grid_is_triplet() and 3 or 2
  local start_pos = item_pos
  local r_item_len = item_len/div

  reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', r_item_len)
  for i = 1, div-1 do
    local p = start_pos + r_item_len*i
    copy_media_item_to_track(item, track, p)
  end
end

function stutter_item_div(item, div)
  local track = reaper.GetMediaItem_Track(item)
  local item_pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local item_len = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')

  local start_pos = item_pos
  local r_item_len = item_len/div

  reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', r_item_len)
  for i = 1, div-1 do
    local p = start_pos + r_item_len*i
    copy_media_item_to_track(item, track, p)
  end
end

function palette(t)
  local a = {r = 0.5, g = 0.5, b = 0.5}
  local b = {r = 0.5, g = 0.5, b = 0.5}
  local c = {r = 1, g = 1, b = 1}
  local d = {r = 0, g = 0.33, b = 0.67}

  local brightness = 0.2

  local col = {}
  col.r = math.min(a.r + brightness + math.cos((c.r*t + d.r)*6.28318)*b.r,1)
  col.g = math.min(a.g + brightness + math.cos((c.g*t + d.g)*6.28318)*b.g,1)
  col.b = math.min(a.b + brightness + math.cos((c.b*t + d.b)*6.28318)*b.b,1)
  return col
end

function print_random_number()
  p(rand())
end

function random_stutter()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local r = rand()
    if rand() >= 0.5 then
      stutter_item(item)
    end
  end
end

function stutter()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    stutter_item(item)
  end
end

function stutter_div(div)
  local div = math.floor(div + 0.5)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    stutter_item_div(item, div)
  end
end

function random_select()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local r = rand()
    if rand() >= 0.5 then
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function random_select_chance(prob)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local r = rand()
    if rand() >= prob then
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function select_muted()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local muted = reaper.GetMediaItemInfo_Value( item, 'B_MUTE')
    if muted == 0 then
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function mute()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local muted = reaper.SetMediaItemInfo_Value( item, 'B_MUTE', 1)
  end
end

function delete_item()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local track = reaper.GetMediaItem_Track(item)
    reaper.DeleteTrackMediaItem(track, item)
  end
end

function delete_item_at_index(i)
  local items = get_selected_items()
  if i >= 1 and i <= #items then
    local item = items[i]
    local track = reaper.GetMediaItem_Track(item)
    reaper.DeleteTrackMediaItem(track, item)
  end
end

-- [ReaStack] MIDI versions of the modifiers that only worked on audio (Fade Out, Reverse, Pitch Ramp)
local function midi_take(item)
  local take = item and reaper.GetActiveTake(item)
  if take and reaper.TakeIsMIDI(take) then return take end
  return nil
end

-- the part of the take that is heard, in PPQ
local function midi_range(item, take)
  local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local len = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
  return reaper.MIDI_GetPPQPosFromProjTime(take, pos), reaper.MIDI_GetPPQPosFromProjTime(take, pos + len), pos, pos + len
end

-- Fade Out on MIDI: the notes that start in the last len seconds of the item get lower velocities, down to 1 at the end
function midi_fade_out(item, take, len)
  if len <= 0 then return end
  local _, _, _, item_end = midi_range(item, take)
  local _, n = reaper.MIDI_CountEvts(take)
  for i = 0, n - 1 do
    local _, sel, mut, sp, ep, ch, pitch, vel = reaper.MIDI_GetNote(take, i)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    if t < item_end and t > item_end - len then
      local f = (item_end - t) / len
      local nv = math.max(1, math.floor(vel * f + 0.5))
      reaper.MIDI_SetNote(take, i, nil, nil, nil, nil, nil, nil, nv, true)
    end
  end
  reaper.MIDI_Sort(take)
end

-- Reverse on MIDI: the notes and controllers in the heard part are mirrored in time (a note ends where it began)
function midi_reverse(item, take)
  local s, e = midi_range(item, take)
  local sum = s + e
  local _, n, ncc = reaper.MIDI_CountEvts(take)
  for i = 0, n - 1 do
    local _, sel, mut, sp, ep = reaper.MIDI_GetNote(take, i)
    if sp >= s and sp < e then
      local ne = math.min(ep, e)
      reaper.MIDI_SetNote(take, i, nil, nil, sum - ne, sum - sp, nil, nil, nil, true)
    end
  end
  for i = 0, ncc - 1 do
    local _, sel, mut, pp = reaper.MIDI_GetCC(take, i)
    if pp >= s and pp < e then reaper.MIDI_SetCC(take, i, nil, nil, sum - pp, nil, nil, nil, nil, true) end
  end
  reaper.MIDI_Sort(take)
end

-- [ReaStack] Fade Out (Selection): one fade over all selected items together, from the first item's start to the last
-- item's end; pct = how much of that span, counted back from the end (100 = the whole span). Linear, down to silence.
-- Audio: every item that starts inside the fade gets the volume of its middle in the fade (on chopped items that is a
-- smooth fade); the item at the very end also gets its own fade-out, and one long item that holds the whole fade gets just
-- its fade-out. MIDI: every note that starts inside the fade gets the velocity of its moment in the fade (at least 1).
function fade_out_selection(pct)
  pct = math.max(0, math.min(100, tonumber(pct) or 100))
  local items = get_selected_items()
  if #items == 0 or pct <= 0 then return end
  local s, e = math.huge, -math.huge
  for i = 1, #items do
    local p = reaper.GetMediaItemInfo_Value(items[i], 'D_POSITION')
    s = math.min(s, p); e = math.max(e, p + reaper.GetMediaItemInfo_Value(items[i], 'D_LENGTH'))
  end
  local len = (e - s) * pct / 100
  if len <= 0 then return end
  local z = e - len -- where the fade starts
  local function gain(t) return math.max(0, math.min(1, (e - t) / len)) end
  for i = 1, #items do
    local item = items[i]
    local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
    local ie = p + l
    local mt = midi_take(item)
    if mt then
      local _, n = reaper.MIDI_CountEvts(mt)
      for k = 0, n - 1 do
        local _, _, _, sp, _, _, _, vel = reaper.MIDI_GetNote(mt, k)
        local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp)
        if t >= z and t < e and t >= p and t < ie then
          reaper.MIDI_SetNote(mt, k, nil, nil, nil, nil, nil, nil, math.max(1, math.floor(vel * gain(t) + 0.5)), true)
        end
      end
      reaper.MIDI_Sort(mt)
    elseif ie > z then
      if p >= z then
        local g = gain(p + l / 2)
        reaper.SetMediaItemInfo_Value(item, 'D_VOL', reaper.GetMediaItemInfo_Value(item, 'D_VOL') * math.max(g, 0.0001))
        if ie >= e - 1e-9 then reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', l) end
      elseif ie >= e - 1e-9 then -- one item that holds the start of the fade and the end of the selection
        reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', ie - z)
      end
    end
  end
end

function small_fade_out()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', 10/1000)
  end
end

function fade_out(len)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', len/1000)
    local mt = midi_take(item) -- [ReaStack] a fade does nothing on a MIDI item: lower the velocities instead
    if mt then midi_fade_out(item, mt, len/1000) end
  end
end

function transpose(offset)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local take = reaper.GetMediaItemTake(item, 0)

    local pitch = reaper.GetMediaItemTakeInfo_Value(take, 'D_PITCH')
    reaper.SetMediaItemTakeInfo_Value(take, 'D_PITCH', pitch + offset)
  end
end

function pitch_ramp(offset)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local take = reaper.GetMediaItemTake(item, 0)
    if midi_take(item) then -- [ReaStack] a rate change only changes the speed of MIDI: transpose instead (take pitch works on MIDI)
      take = midi_take(item)
      local pitch = reaper.GetMediaItemTakeInfo_Value(take, 'D_PITCH')
      reaper.SetMediaItemTakeInfo_Value(take, 'D_PITCH', pitch + offset * (i-1))
    else
    reaper.SetMediaItemTakeInfo_Value(take,'B_PPITCH', 0)
    local po = 2 ^ ((offset * (i-1))/12)
    local playrate = reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE')
    reaper.SetMediaItemTakeInfo_Value(take, 'D_PLAYRATE', playrate*po)
    end
  end
end

function set_length(length)
  local value
  if length:sub(-1) == 'b' then
    local len_beat =  reaper.TimeMap2_beatsToTime(0, 1)
    value = tonumber(length:sub(1, -2)) * len_beat
  else
    value = tonumber(length)
  end

  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', value)
  end
end

function set_length_beats(length)
  local len_beat =  reaper.TimeMap2_beatsToTime(0, 1)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', len_beat * length)
  end
end

function set_length_ratio(ratio)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local len = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
    reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', len*ratio)
  end
end

function get_item_bounds(items)
  local min_start = math.huge
  local max_end = 0
  for i = 1, #items do
    local item = items[i]
    local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    local length = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
    min_start = math.min(min_start, pos)
    max_end   = math.max(max_end, pos + length)
  end

  return min_start, max_end
end

function repeat_item(times)
  local items = get_selected_items()
  local min_start, max_end = get_item_bounds(items)
  local duration = max_end - min_start
  for j = 1, times do
    for i = 1, #items do
      local item = items[i]
      local track = reaper.GetMediaItem_Track(item)

      local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')

      copy_media_item_to_track(item, track, pos + duration*j)
    end
  end
end

function select_pattern(pattern)
  local pattern = str_split(pattern, '-')
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local m = ((i-1) % #pattern) + 1
    if pattern[m] == '1' then
      reaper.SetMediaItemSelected(item, true)
    else
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function random_col_grad()
  local start_grad = rand()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local take = reaper.GetMediaItemTake(item, 0)
    local t = (i - 1)/(#items-1)
    if t ~= t then t = 0 end

    local col = palette(start_grad + t/3)
    local col_native = reaper.ColorToNative(
    math.floor(col.r*255 + 0.5),
    math.floor(col.g*255 + 0.5),
    math.floor(col.b*255 + 0.5))|0x1000000

    reaper.SetMediaItemInfo_Value(item, 'I_CUSTOMCOLOR', col_native)
  end
end

function nudge(length)
  local value
  if length:sub(-1) == 'b' then
    local len_beat =  reaper.TimeMap2_beatsToTime(0, 1)
    value = tonumber(length:sub(1, -2)) * len_beat
  else
    value = tonumber(length)
  end

  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    reaper.SetMediaItemInfo_Value(item, 'D_POSITION', pos + value)
  end
end

function nudge_beats(value)
  local len_beat =  reaper.TimeMap2_beatsToTime(0, 1)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    reaper.SetMediaItemInfo_Value(item, 'D_POSITION', pos + value*len_beat)
  end
end

function fix_overlaps()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    if i < #items then
      local next_item = items[i+1]
      local next_pos = reaper.GetMediaItemInfo_Value(next_item, 'D_POSITION')

      local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local length = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      if pos + length > next_pos then
        reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', next_pos - pos)
      end
    end
  end
end

function fix_overlaps_extend()
  local items = get_selected_items()
  local min_start, max_end = get_item_bounds(items)
  local last_len = 0
  for i = 1, #items do
    local item = items[i]
    if i < #items then
      local next_item = items[i+1]
      local next_pos = reaper.GetMediaItemInfo_Value(next_item, 'D_POSITION')

      local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local length = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      last_len = next_pos - pos
      reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', last_len)
    else
      local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', max_end - pos)
    end
  end
end

function select_last()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    if i < #items then
      reaper.SetMediaItemSelected(item, false)
    else
      reaper.SetMediaItemSelected(item, true)
    end
  end
end

function select_first()
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    if i == 1 then
      reaper.SetMediaItemSelected(item, true)
    else
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function tension(amt)
  local rt = (amt/10)*-1
  if math.abs(rt) > 1 then
    rt = rt > 0 and 1 or -1
  end
  local items = get_selected_items()

  local min_start, max_end = get_item_bounds(items)
  table.sort(items, function(a,b) return
  reaper.GetMediaItemInfo_Value(a, 'D_POSITION') <
  reaper.GetMediaItemInfo_Value(b, 'D_POSITION')
  end)
  local duration = max_end - min_start

  local pos_list = {}
  for i = 1, #items do
    local item = items[i]
    local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')

    local x = (pos - min_start)/duration
    local new_norm = (rt*x-x)/(2*rt*x-rt-1)
    local new_pos = min_start + duration*new_norm
    local pos = reaper.SetMediaItemInfo_Value(item, 'D_POSITION', new_pos)
  end
end

function volume(nudge)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local item_vol = reaper.GetMediaItemInfo_Value(item, 'D_VOL')
    reaper.SetMediaItemInfo_Value(item, 'D_VOL', item_vol*10^(0.05*nudge))
  end
end

function volume_ramp(nudge)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local item_vol = reaper.GetMediaItemInfo_Value(item, 'D_VOL')
    reaper.SetMediaItemInfo_Value(item, 'D_VOL', item_vol*10^(0.05*nudge*(i-1)))
  end
end

function select_index(index)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    if index == i then
      reaper.SetMediaItemSelected(item, true)
    else
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function deselect_index(index)
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    if index == i then
      reaper.SetMediaItemSelected(item, false)
    end
  end
end

function reverse()
  --REVERSE ENVELOPES
  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    reaper.SetMediaItemSelected(item, true)

    local take = reaper.GetMediaItemTake(item, 0)
    local mt = midi_take(item) -- [ReaStack] REAPER's take reverse does nothing on MIDI: mirror the notes instead
    if mt then midi_reverse(item, mt) end

    --DATA
    local item_pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    local item_length = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
    local play_rate = reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE')
    local item_end = item_pos + item_length

    --FADE
    local fade_in_length =  reaper.GetMediaItemInfo_Value(item, 'D_FADEINLEN')
    local fade_in_dir =     reaper.GetMediaItemInfo_Value(item, 'D_FADEINDIR')
    local fade_in_shape =   reaper.GetMediaItemInfo_Value(item, 'C_FADEINSHAPE')
    local fade_out_length = reaper.GetMediaItemInfo_Value(item, 'D_FADEOUTLEN')
    local fade_out_dir =    reaper.GetMediaItemInfo_Value(item, 'D_FADEOUTDIR')
    local fade_out_shape =  reaper.GetMediaItemInfo_Value(item, 'C_FADEOUTSHAPE')

    reaper.SetMediaItemInfo_Value(item, 'D_FADEINLEN', fade_out_length)
    reaper.SetMediaItemInfo_Value(item, 'D_FADEINDIR', fade_out_dir)
    reaper.SetMediaItemInfo_Value(item, 'C_FADEINSHAPE', fade_out_shape)
    reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', fade_in_length)
    reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTDIR', fade_in_dir)
    reaper.SetMediaItemInfo_Value(item, 'C_FADEOUTSHAPE', fade_in_shape)

    --ENVELOPES
    local takeEnvelopeCount =  reaper.CountTakeEnvelopes(take)
    for j = 0, takeEnvelopeCount - 1 do
      local env =  reaper.GetTakeEnvelope(take, j)
      local point_count =  reaper.CountEnvelopePoints(env)
      local point_buffer = {}

      --FILL, CLEAR
      for k = point_count - 1, 0, -1 do
        local e_retval, e_time, e_value, e_shape, e_tension, e_selected = reaper.GetEnvelopePoint(env, k)
        local e = {time = e_time, tension = e_tension, value = e_value, shape = e_shape, tension = e_tension, selected = e_selected}
        table.insert( point_buffer, e)
        reaper.DeleteEnvelopePointEx( env, -1, k)
      end

      --INSERT
      for k = 1, #point_buffer do
        local p = point_buffer[k]
        local tension = k < #point_buffer and point_buffer[k+1].tension or p.tension
        local shape = k < #point_buffer and point_buffer[k+1].shape or p.shape
        reaper.InsertEnvelopePoint( env, item_length*play_rate - p.time, p.value, shape, tension*-1, p.selected, true )
      end
      reaper.Envelope_SortPoints(env)
    end
  end

  --REVERSE TAKE
  reaper.Main_OnCommand(41051, -1)
end

function offset(length)
  local value
  if length:sub(-1) == 'b' then
    local len_beat =  reaper.TimeMap2_beatsToTime(0, 1)
    value = tonumber(length:sub(1, -2)) * len_beat
  else
    value = tonumber(length)
  end

  local items = get_selected_items()
  for i = 1, #items do
    local item = items[i]
    local take = reaper.GetMediaItemTake(item, 0)
    reaper.SetMediaItemTakeInfo_Value(take, 'D_STARTOFFS', value)
  end
end
-- [ReaStack] Volume (27 Dec 2026): the one level action. Fades, swell, ramps and a ReaCat curve are presets of it, and each
-- works per Item (smooth: REAPER item fades, or a take volume envelope inside each audio item) or over the Whole selection
-- (steps: one value per item, each TRACK its own span; the first item is the reference for ramps and curves). On MIDI items the
-- velocities of the notes are changed (per note), in both modes. Presets: 1 Flat, 2 Fade In, 3 Fade Out, 4 Swell, 5 Ramp up,
-- 6 Ramp down, 7 Click guard, 8 Curve (from ReaCat). Command: vol <whole 0|1> <preset> <dB> <length %> <range dB> <fade shape> <curve>
-- curve = "n" (none) or "c" followed by equally spaced values 0..1 joined by ':' (the ReaCat curve, sampled).
VOL_PRESETS = { 'Flat', 'Fade In', 'Fade Out', 'Swell', 'Ramp up', 'Ramp down', 'Click guard', 'Curve' }

local function vol_decode_curve(s)
  if type(s) ~= 'string' or s:sub(1, 1) ~= 'c' then return nil end
  local v = {}
  for f in s:sub(2):gmatch('[^:]+') do v[#v + 1] = tonumber(f) or 0 end
  if #v < 2 then return nil end
  return v
end

local function vol_curve_at(v, x) -- linear between the samples
  x = math.max(0, math.min(1, x)) * (#v - 1)
  local i = math.floor(x)
  if i >= #v - 1 then return v[#v] end
  local f = x - i
  return v[i + 1] * (1 - f) + v[i + 2] * f
end

-- the shape of a ramp or curve preset as a function 0..1 -> 0..1 (nil for the other presets)
local function vol_shape_fn(preset, curve)
  if preset == 5 then return function(x) return x end end
  if preset == 6 then return function(x) return 1 - x end end
  if preset == 8 then
    local v = vol_decode_curve(curve)
    if v then return function(x) return vol_curve_at(v, x) end end
  end
  return nil
end

local function db_gain(db) return 10 ^ (db / 20) end

local function vol_scale_note_velocities(take, fn_gain, t0, t1) -- fn_gain(project time) -> amplitude factor
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, _, _, _, vel = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    if t >= t0 - 1e-9 and t < t1 then
      local g = fn_gain(t)
      if g then
        local nv = math.max(1, math.min(127, math.floor(vel * g + 0.5)))
        reaper.MIDI_SetNote(take, k, nil, nil, nil, nil, nil, nil, nv, true)
      end
    end
  end
  reaper.MIDI_Sort(take)
end

-- ramps and curves on MIDI: dB as a velocity step (40 dB over the 127 velocities, about 3.2 per dB), so +12 dB does not
-- push every note to 127 at once
local VEL_PER_DB = 127 / 40
local function vol_shift_note_velocities(take, fn_db, t0, t1)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, _, _, _, vel = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    if t >= t0 - 1e-9 and t < t1 then
      local nv = math.max(1, math.min(127, math.floor(vel + fn_db(t) * VEL_PER_DB + 0.5)))
      reaper.MIDI_SetNote(take, k, nil, nil, nil, nil, nil, nil, nv, true)
    end
  end
  reaper.MIDI_Sort(take)
end

-- a take volume envelope inside one audio item, from fn(x) -> dB change over the item (x = 0..1)
local function vol_take_envelope(item, fn_db)
  local take = reaper.GetActiveTake(item)
  if not take then return end
  local env = reaper.GetTakeEnvelopeByName(take, 'Volume')
  if not env then
    local keep = get_selected_items()
    reaper.SelectAllMediaItems(0, false)
    reaper.SetMediaItemSelected(item, true)
    reaper.Main_OnCommand(40693, 0) -- Take: Toggle take volume envelope
    reaper.SelectAllMediaItems(0, false)
    for i = 1, #keep do if reaper.ValidatePtr(keep[i], 'MediaItem*') then reaper.SetMediaItemSelected(keep[i], true) end end
    env = reaper.GetTakeEnvelopeByName(take, 'Volume')
    if not env then return end
  end
  local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
  local rate = reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE')
  if rate <= 0 then rate = 1 end
  local mode = reaper.GetEnvelopeScalingMode(env)
  reaper.DeleteEnvelopePointRange(env, -1, l * rate + 1)
  local N = 32
  for i = 0, N do
    local x = i / N
    local v = reaper.ScaleToEnvelopeMode(mode, db_gain(fn_db(x)))
    reaper.InsertEnvelopePoint(env, x * l * rate, v, 0, 0, false, true)
  end
  reaper.Envelope_SortPoints(env)
end

local function vol_items_by_track(items)
  local order, by = {}, {}
  for i = 1, #items do
    local tr = reaper.GetMediaItem_Track(items[i])
    if not by[tr] then by[tr] = {}; order[#order + 1] = tr end
    table.insert(by[tr], items[i])
  end
  return order, by
end

local function vol_span(items)
  local s, e = math.huge, -math.huge
  for i = 1, #items do
    local p = reaper.GetMediaItemInfo_Value(items[i], 'D_POSITION')
    s = math.min(s, p); e = math.max(e, p + reaper.GetMediaItemInfo_Value(items[i], 'D_LENGTH'))
  end
  return s, e
end

local function mul_vol(item, g)
  reaper.SetMediaItemInfo_Value(item, 'D_VOL', reaper.GetMediaItemInfo_Value(item, 'D_VOL') * math.max(g, 0.0001))
end

-- the fade shapes of the menu (0 Linear, 1 Fast, 2 Slow, 3 S-curve, 4 S-curve steep) as REAPER's shape number and curvature,
-- measured in REAPER 7.86 (27 Dec 2026): shapes 2 to 4 are linear at curvature 0, so Fast and Slow use shape 1 at 0 and
-- shape 2 at +1 or -1. Fast = the level changes early (a fade-in rises fast, a fade-out falls fast); Slow = late.
local FADE_IN  = { {0, 0}, {1, 0}, {2, 1},  {5, 0}, {6, 0} }
local FADE_OUT = { {0, 0}, {2, -1}, {1, 0}, {5, 0}, {6, 0} }
local function set_fade(item, out, len, fshape)
  local t = (out and FADE_OUT or FADE_IN)[fshape + 1] or { 0, 0 }
  if out then
    reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTLEN', len)
    reaper.SetMediaItemInfo_Value(item, 'C_FADEOUTSHAPE', t[1]); reaper.SetMediaItemInfo_Value(item, 'D_FADEOUTDIR', t[2])
  else
    reaper.SetMediaItemInfo_Value(item, 'D_FADEINLEN', len)
    reaper.SetMediaItemInfo_Value(item, 'C_FADEINSHAPE', t[1]); reaper.SetMediaItemInfo_Value(item, 'D_FADEINDIR', t[2])
  end
end

-- a MIDI fade-in starts a little above silence: a note right at the start keeps 15% of its velocity (his wish, 27 Dec 2026)
FADE_IN_FLOOR = 0.15

-- Whole fades on one track: out = true for a fade-out at the end, false for a fade-in at the start; len in seconds
local function vol_whole_fade(items, s, e, len, out)
  if len <= 0 then return end
  local z = out and (e - len) or (s + len) -- the other end of the fade
  local function gain(t)
    if out then return math.max(0, math.min(1, (e - t) / len)) end
    return math.max(0, math.min(1, (t - s) / len))
  end
  for i = 1, #items do
    local item = items[i]
    local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
    local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
    local ie = p + l
    local mt = midi_take(item)
    if mt then
      if out then vol_scale_note_velocities(mt, gain, math.max(p, z), math.min(ie, e))
      else vol_scale_note_velocities(mt, function(t) return math.max(FADE_IN_FLOOR, gain(t)) end, math.max(p, s), math.min(ie, z)) end
    elseif out and ie > z then
      if p >= z then
        mul_vol(item, gain(p + l / 2))
        if ie >= e - 1e-9 then set_fade(item, true, l, 0) end
      elseif ie >= e - 1e-9 then -- one item holds the start of the fade and the end of the span
        set_fade(item, true, ie - z, 0)
      end
    elseif (not out) and p < z then
      if ie <= z then
        mul_vol(item, gain(p + l / 2))
        if p <= s + 1e-9 then set_fade(item, false, l, 0) end
      elseif p <= s + 1e-9 then -- one item holds the start of the span and the end of the fade
        set_fade(item, false, z - p, 0)
      end
    end
  end
end

function volume_shape(whole, preset, db, pct, range, fshape, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  db, pct, range = tonumber(db) or 0, math.max(0, tonumber(pct) or 0), tonumber(range) or 0
  fshape = math.max(0, math.min(4, math.floor(tonumber(fshape) or 0)))
  local items = get_selected_items()
  if #items == 0 then return end

  if preset == 1 then -- Flat: the same in both modes (item volume works on MIDI items too)
    for i = 1, #items do mul_vol(items[i], db_gain(db)) end
    return
  end

  if preset == 7 then -- Click guard: 10 ms fade-out on each audio item
    for i = 1, #items do
      if not midi_take(items[i]) then
        set_fade(items[i], true, 0.01, 0)
      end
    end
    return
  end

  local fn = vol_shape_fn(preset, curve) -- ramps and curves
  if (preset == 8) and not fn then return end -- no curve taken yet

  if not whole then
    for i = 1, #items do
      local item = items[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      local mt = midi_take(item)
      if preset >= 2 and preset <= 4 then
        local fin = (preset == 2) and l * pct / 100 or (preset == 4) and l * pct / 200 or 0
        local fout = (preset == 3) and l * pct / 100 or (preset == 4) and l * pct / 200 or 0
        if mt then
          if fin > 0 then vol_scale_note_velocities(mt, function(t) return math.max(FADE_IN_FLOOR, math.min(1, (t - p) / fin)) end, p, p + fin) end
          if fout > 0 then midi_fade_out(item, mt, fout) end
        else
          if fin > 0 then set_fade(item, false, fin, fshape) end
          if fout > 0 then set_fade(item, true, fout, fshape) end
        end
      elseif fn then
        local c0 = fn(0)
        local function fdb(x) return (fn(x) - c0) * range end
        if mt then
          vol_shift_note_velocities(mt, function(t) return fdb((t - p) / math.max(l, 1e-9)) end, p, p + l)
        else
          vol_take_envelope(item, fdb)
        end
      end
    end
    return
  end

  -- Whole: each track its own span
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = vol_span(its)
    local span = e - s
    if span > 0 then
      if preset == 2 then vol_whole_fade(its, s, e, span * math.min(100, pct) / 100, false)
      elseif preset == 3 then vol_whole_fade(its, s, e, span * math.min(100, pct) / 100, true)
      elseif preset == 4 then
        local half = span * math.min(100, pct) / 200
        vol_whole_fade(its, s, e, half, false)
        vol_whole_fade(its, s, e, half, true)
      elseif fn then
        local c0 = fn(0)
        local function fdb(t) return (fn((t - s) / span) - c0) * range end
        for i = 1, #its do
          local item = its[i]
          local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
          local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
          local mt = midi_take(item)
          if mt then vol_shift_note_velocities(mt, fdb, p, p + l)
          else mul_vol(item, db_gain(fdb(p))) end -- steps: the value at the item start (the first item stays)
        end
      end
    end
  end
end

-- [ReaStack] Transpose (27 Dec 2026): presets 1 Flat, 2 Ramp up, 3 Ramp down, 4 Curve (from ReaCat), per Item or over the
-- Whole selection, like Volume. Command: trs <whole 0|1> <preset> <semitones> <range> <rate 0|1> <snap 0|1> <curve>
-- Flat and Whole change the take pitch (Rate: the playback rate, pitch and speed together, on audio items); Whole gives each
-- item one value from where it starts in its track's passage (the first item stays). Per Item, ramps and curves glide inside
-- each audio item (a take pitch envelope) and move the notes of a MIDI item (whole semitones, by note start).
-- Command since 27 Dec: trs ... <curve> <unit 0 semitones | 1 ratio>
local function trs_apply(item, st, rate)
  local take = reaper.GetActiveTake(item)
  if not take or st == 0 then return end
  if rate and not reaper.TakeIsMIDI(take) then
    reaper.SetMediaItemTakeInfo_Value(take, 'B_PPITCH', 0)
    reaper.SetMediaItemTakeInfo_Value(take, 'D_PLAYRATE', reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE') * 2 ^ (st / 12))
  else
    reaper.SetMediaItemTakeInfo_Value(take, 'D_PITCH', reaper.GetMediaItemTakeInfo_Value(take, 'D_PITCH') + st)
  end
end

local function trs_pitch_envelope(item, fn_st, steps) -- steps: whole semitones, held until the next (square points)
  local take = reaper.GetActiveTake(item)
  if not take then return end
  local env = reaper.GetTakeEnvelopeByName(take, 'Pitch')
  if not env then
    local keep = get_selected_items()
    reaper.SelectAllMediaItems(0, false)
    reaper.SetMediaItemSelected(item, true)
    reaper.Main_OnCommand(41612, 0) -- Take: Toggle take pitch envelope
    reaper.SelectAllMediaItems(0, false)
    for i = 1, #keep do if reaper.ValidatePtr(keep[i], 'MediaItem*') then reaper.SetMediaItemSelected(keep[i], true) end end
    env = reaper.GetTakeEnvelopeByName(take, 'Pitch')
    if not env then return end
  end
  local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
  local rate = reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE')
  if rate <= 0 then rate = 1 end
  local mode = reaper.GetEnvelopeScalingMode(env)
  reaper.DeleteEnvelopePointRange(env, -1, l * rate + 1)
  local N = 32
  for i = 0, N do
    local x = i / N
    reaper.InsertEnvelopePoint(env, x * l * rate, reaper.ScaleToEnvelopeMode(mode, fn_st(x)), steps and 1 or 0, 0, false, true)
  end
  reaper.Envelope_SortPoints(env)
end

local function trs_move_notes(take, fn_st, t0, t1)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    if t >= t0 - 1e-9 and t < t1 then
      local np = math.max(0, math.min(127, pitch + math.floor(fn_st(t) + 0.5)))
      reaper.MIDI_SetNote(take, k, nil, nil, nil, nil, nil, np, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
end

-- unit 1 = Ratio (his wish, 27 Dec 2026: transposing is multiplying the frequencies): Flat takes a factor (1.5 = a fifth up,
-- 0.5 = an octave down); ramps and curves go from 1 to the Range factor in equal steps of frequency (2: 1, 1.25, 1.5, 1.75;
-- 0.5: 1, 0.875, 0.75, 0.625).
function transpose_shape(whole, preset, st, range, rate, snap, curve, unit)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  st, range = tonumber(st) or 0, tonumber(range) or 0
  rate, snap = (tonumber(rate) or 0) == 1, (tonumber(snap) or 0) == 1
  local ratio = (tonumber(unit) or 0) == 1
  if ratio then snap = false end
  local function sn(v) if snap then return math.floor(v + 0.5) end return v end
  local function semis(f) if not f or f <= 0 then return 0 end return 12 * math.log(f, 2) end
  -- d = how far the curve is from its start (-1..1), as semitones. Ratio: towards the Range factor in equal steps of
  -- frequency (1 + d x (Range - 1), also for a Range below 1); the other way (a curve below its start) the mirror image
  -- in ratio, so the factor never reaches 0.
  local function amount(d)
    if not ratio then return d * range end
    local Rg = (range > 0) and range or 1
    local f
    if d >= 0 then f = 1 + d * (Rg - 1)
    elseif Rg >= 1 then f = 1 / (1 - d * (Rg - 1))
    else f = 1 - d * (1 / Rg - 1) end
    return semis(f)
  end
  local items = get_selected_items()
  if #items == 0 then return end

  if preset == 1 then
    local flat = ratio and semis(st) or st
    for i = 1, #items do trs_apply(items[i], sn(flat), rate) end
    return
  end

  local fn = (preset == 2) and function(x) return x end or (preset == 3) and function(x) return 1 - x end
          or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn then return end
  local c0 = fn(0)

  if not whole then
    for i = 1, #items do
      local item = items[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      local mt = midi_take(item)
      if mt then
        trs_move_notes(mt, function(t) return amount(fn((t - p) / math.max(l, 1e-9)) - c0) end, p, p + l)
      else
        trs_pitch_envelope(item, function(x) return sn(amount(fn(x) - c0)) end, snap)
      end
    end
    return
  end

  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = vol_span(its)
    local span = e - s
    if span > 0 then
      for i = 1, #its do
        local p = reaper.GetMediaItemInfo_Value(its[i], 'D_POSITION')
        trs_apply(its[i], sn(amount(fn((p - s) / span) - c0)), rate)
      end
    end
  end
end

-- [ReaStack] Humanize (27 Dec 2026): small random changes of time and level, repeatable with the seed. The events that move
-- are the notes of MIDI items and the audio items themselves. Presets: 1 Even (the full amount everywhere), 2 Rising (from
-- nothing to the full amount), 3 Falling, 4 Curve (from ReaCat: the curve is the amount, 0 = nothing, 1 = full).
-- Item: the shape runs over each MIDI item, so every item rises or falls on its own. Whole: over all selected items of a track.
-- Audio items are single events: they always follow the shape over their track's selection.
-- Command: hum <whole 0|1> <preset> <timing % of a beat> <level dB> <curve>. Timing is a share of one beat at the tempo where
-- the event is (his wish, 27 Dec 2026: % against the BPM, so it follows tempo changes): 10% at 120 BPM = 50 ms.
local HUM_VEL_PER_DB = 127 / 40 -- as Volume on MIDI: about 3.2 velocity per dB
local function hum_beat(t) -- the length of one beat (seconds) at project time t
  local bpm = reaper.TimeMap_GetDividedBpmAtTime(t)
  if not bpm or bpm <= 0 then bpm = reaper.Master_GetTempo() end
  return 60 / bpm
end

local function hum_moves(take, item, fn_amt, pct, db) -- the notes of one MIDI item; fn_amt(project time) -> 0..1
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, p)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local rt, rl = math.random() * 2 - 1, math.random() * 2 - 1 -- always two draws per note: the same seed, the same notes
    local _, _, _, sp, ep, _, _, vel = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    local a = math.max(0, math.min(1, fn_amt(t) or 0))
    if a > 0 then
      local nt = math.max(p, t + rt * a * pct / 100 * hum_beat(t))
      local nsp = math.max(ppq0, math.floor(reaper.MIDI_GetPPQPosFromProjTime(take, nt) + 0.5))
      local nep = nsp + (ep - sp)
      local nv = math.max(1, math.min(127, math.floor(vel + rl * a * db * HUM_VEL_PER_DB + 0.5)))
      reaper.MIDI_SetNote(take, k, nil, nil, nsp, nep, nil, nil, nv, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function humanize_shape(whole, preset, pct, db, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  pct, db = math.max(0, tonumber(pct) or 0), math.max(0, tonumber(db) or 0)
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn then return end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local function whole_amt(t) return fn((t - s) / span) end
    for i = 1, #its do
      local item = its[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      local mt = midi_take(item)
      if mt then
        if whole then hum_moves(mt, item, whole_amt, pct, db)
        else hum_moves(mt, item, function(t) return fn((t - p) / math.max(l, 1e-9)) end, pct, db) end
      else
        local rt, rl = math.random() * 2 - 1, math.random() * 2 - 1
        local a = math.max(0, math.min(1, whole_amt(p) or 0))
        if a > 0 then
          reaper.SetMediaItemInfo_Value(item, 'D_POSITION', math.max(0, p + rt * a * pct / 100 * hum_beat(p)))
          mul_vol(item, db_gain(rl * a * db))
        end
      end
    end
  end
end

-- [ReaStack] Pan (27 Dec 2026): presets 1 Flat, 2 Left to right, 3 Right to left, 4 Alternate, 5 Random (the seed), 6 Curve
-- (from ReaCat: 0 = left, 1 = right). Width (0..100 %) is how far the ramps, Alternate, Random and the curve reach from the
-- middle. Pan is added to what is there, so two Pans in a stack add up (and stay inside hard left / hard right).
-- Audio: Flat and the Whole selection change the take pan (one place per item); per Item, ramps and curves write a take pan
-- envelope inside each item. Alternate and Random give each audio item its own place.
-- MIDI: CC10 (pan) just before each note, from the course at the note start; per Item the course runs over each item,
-- Whole over all selected items of a track; Alternate and Random go note by note.
-- Command: pns <whole 0|1> <preset> <pan -100..100> <width %> <curve>
local function pan_take_envelope(item, fn_pan) -- fn_pan(x 0..1) -> -1..1
  local take = reaper.GetActiveTake(item)
  if not take then return end
  local env = reaper.GetTakeEnvelopeByName(take, 'Pan')
  if not env then
    local keep = get_selected_items()
    reaper.SelectAllMediaItems(0, false)
    reaper.SetMediaItemSelected(item, true)
    reaper.Main_OnCommand(40694, 0) -- Take: Toggle take pan envelope
    reaper.SelectAllMediaItems(0, false)
    for i = 1, #keep do if reaper.ValidatePtr(keep[i], 'MediaItem*') then reaper.SetMediaItemSelected(keep[i], true) end end
    env = reaper.GetTakeEnvelopeByName(take, 'Pan')
    if not env then return end
  end
  local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
  local rate = reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE')
  if rate <= 0 then rate = 1 end
  local mode = reaper.GetEnvelopeScalingMode(env)
  reaper.DeleteEnvelopePointRange(env, -1, l * rate + 1)
  local N = 32
  for i = 0, N do
    local x = i / N
    -- PAN_ENV_SIGN: REAPER's pan envelopes count left as positive
    reaper.InsertEnvelopePoint(env, x * l * rate, reaper.ScaleToEnvelopeMode(mode, PAN_ENV_SIGN * fn_pan(x)), 0, 0, false, true)
  end
  reaper.Envelope_SortPoints(env)
end
PAN_ENV_SIGN = -1

local function pan_add_take(item, d)
  local take = reaper.GetActiveTake(item)
  if not take or d == 0 then return end
  local v = reaper.GetMediaItemTakeInfo_Value(take, 'D_PAN') + d
  reaper.SetMediaItemTakeInfo_Value(take, 'D_PAN', math.max(-1, math.min(1, v)))
end

-- CC10 before each note: fn(project time, note number in the item) -> -1..1, added to the CC10 that was there (64 = middle).
-- A CC10 that already sits at that spot (an earlier Pan in the stack) is changed, not doubled.
local function pan_midi(take, item, fn)
  local _, n, nc = reaper.MIDI_CountEvts(take)
  local old = {} -- per channel: the CC10 events that were there, by ppq
  for k = 0, nc - 1 do
    local _, _, _, ppq, chmsg, chan, msg2, msg3 = reaper.MIDI_GetCC(take, k)
    if chmsg == 0xB0 and msg2 == 10 then old[chan] = old[chan] or {}; table.insert(old[chan], { ppq, msg3, k }) end
  end
  for _, list in pairs(old) do table.sort(list, function(a, b) return a[1] < b[1] end) end
  local function old_at(chan, ppq)
    local v, idx = 64, nil
    for _, e in ipairs(old[chan] or {}) do
      if e[1] <= ppq then v = e[2]; idx = (e[1] == ppq) and e[3] or nil else break end
    end
    return v, idx
  end
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, p)
  local notes = {}
  for k = 0, n - 1 do
    local _, _, _, sp, _, chan = reaper.MIDI_GetNote(take, k)
    notes[#notes + 1] = { sp, chan }
  end
  table.sort(notes, function(a, b) return a[1] < b[1] end)
  local sets, adds = {}, {}
  for i, nt in ipairs(notes) do
    local at = math.max(ppq0, nt[1] - 1)
    local d = fn(reaper.MIDI_GetProjTimeFromPPQPos(take, nt[1]), i) or 0
    local ov, idx = old_at(nt[2], at)
    local v = math.max(0, math.min(127, math.floor(ov + d * 63.5 + 0.5)))
    if idx then sets[#sets + 1] = { idx, v } else adds[#adds + 1] = { at, nt[2], v } end
  end
  for _, e in ipairs(sets) do reaper.MIDI_SetCC(take, e[1], nil, nil, nil, nil, nil, nil, e[2], true) end
  for _, e in ipairs(adds) do reaper.MIDI_InsertCC(take, false, false, e[1], 0xB0, e[2], 10, e[3]) end
  reaper.MIDI_Sort(take)
end

-- the first and last event start of an item: its notes (MIDI) or the item itself (audio)
local function pan_event_range(item)
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local mt = midi_take(item)
  if not mt then return p, p end
  local _, n = reaper.MIDI_CountEvts(mt)
  local a, b = math.huge, -math.huge
  for k = 0, n - 1 do
    local _, _, _, sp = reaper.MIDI_GetNote(mt, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp)
    a, b = math.min(a, t), math.max(b, t)
  end
  if a > b then return p, p end
  return a, b
end

function pan_shape(whole, preset, pan, width, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  pan = math.max(-100, math.min(100, tonumber(pan) or 0)) / 100
  local wd = math.max(0, math.min(100, tonumber(width) or 100)) / 100
  local items = get_selected_items()
  if #items == 0 then return end
  local function place(v) return (2 * v - 1) * wd end -- 0..1 -> left..right within the width

  if preset == 1 then
    for i = 1, #items do
      local mt = midi_take(items[i])
      if mt then pan_midi(mt, items[i], function() return pan end) else pan_add_take(items[i], pan) end
    end
    return
  end

  local fn -- the course 0..1 over x (ramps and curve)
  if preset == 2 then fn = function(x) return x end
  elseif preset == 3 then fn = function(x) return 1 - x end
  elseif preset == 6 then fn = vol_shape_fn(8, curve); if not fn then return end end

  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    -- the course runs from the first event to the last one (so Left to right ends hard right on the last item or note)
    local s, e = math.huge, -math.huge
    for i = 1, #its do local a, b = pan_event_range(its[i]); s, e = math.min(s, a), math.max(e, b) end
    local span = math.max(e - s, 1e-9)
    local count = 0 -- events so far on this track (Alternate over the Whole selection)
    for i = 1, #its do
      local item = its[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = math.max(reaper.GetMediaItemInfo_Value(item, 'D_LENGTH'), 1e-9)
      local mt = midi_take(item)
      if preset == 4 or preset == 5 then -- Alternate, Random: event by event
        local function ev(k)
          if preset == 4 then return ((k % 2 == 1) and -1 or 1) * wd end
          return (math.random() * 2 - 1) * wd
        end
        if mt then
          pan_midi(mt, item, function(_, k) if whole then count = count + 1; return ev(count) end return ev(k) end)
        else
          count = count + 1
          pan_add_take(item, ev(count))
        end
      elseif mt then
        if whole then pan_midi(mt, item, function(t) return place(fn((t - s) / span)) end)
        else
          local a, b = pan_event_range(item)
          pan_midi(mt, item, function(t) return place(fn((t - a) / math.max(b - a, 1e-9))) end)
        end
      elseif whole then
        pan_add_take(item, place(fn((p - s) / span))) -- steps: one place per item, from where it starts
      else
        pan_take_envelope(item, function(x) return place(fn(x)) end)
      end
    end
  end
end

-- [ReaStack] Normalize (27 Dec 2026): presets 1 Peak, 2 RMS, to a target in dB. Item: each item on its own. Whole: all
-- selected items of a track as one long item, one gain for all, so the levels between them stay (each track its own).
-- Audio: the take volume is set (as REAPER's Normalize does), from the source as it is heard in the item; the item volume
-- (Volume, fades) stays on top. MIDI: the velocities are scaled so the loudest note reaches the target (0 dB = 127, about
-- 3.2 velocity per dB lower), in both presets.
-- Command: nrm <whole 0|1> <preset> <target dB>
local nrm_cache = {} -- measured levels by source, offset, length, rate (the stack is run again at every change)

local function nrm_measure(item) -- peak (amplitude) and sum of squares + frames, of the take at take volume 1
  local take = reaper.GetActiveTake(item)
  if not take or reaper.TakeIsMIDI(take) then return nil end
  local src = reaper.GetMediaItemTake_Source(take)
  if not src then return nil end
  local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
  local key = table.concat({ reaper.GetMediaSourceFileName(src, ''), reaper.GetMediaItemTakeInfo_Value(take, 'D_STARTOFFS'), l,
    reaper.GetMediaItemTakeInfo_Value(take, 'D_PLAYRATE'), reaper.GetMediaItemTakeInfo_Value(take, 'I_CHANMODE') }, '|')
  local c = nrm_cache[key]
  if c then return c end
  local vol = reaper.GetMediaItemTakeInfo_Value(take, 'D_VOL')
  reaper.SetMediaItemTakeInfo_Value(take, 'D_VOL', 1)
  local acc = reaper.CreateTakeAudioAccessor(take)
  local sr = 44100
  local nch = math.max(1, math.min(2, reaper.GetMediaSourceNumChannels(src)))
  local t0, t1 = reaper.GetAudioAccessorStartTime(acc), reaper.GetAudioAccessorEndTime(acc)
  local block = 8192
  local buf = reaper.new_array(block * nch)
  local peak, sum, frames = 0, 0, 0
  local t = t0
  while t < t1 do
    local n = math.min(block, math.floor((t1 - t) * sr + 0.5))
    if n <= 0 then break end
    buf.clear()
    reaper.GetAudioAccessorSamples(acc, sr, nch, t, n, buf)
    local v = buf.table(1, n * nch)
    for i = 1, n * nch do
      local x = v[i]
      if x < 0 then x = -x end
      if x > peak then peak = x end
      sum = sum + x * x
    end
    frames = frames + n * nch
    t = t + n / sr
  end
  reaper.DestroyAudioAccessor(acc)
  reaper.SetMediaItemTakeInfo_Value(take, 'D_VOL', vol)
  c = { peak = peak, sum = sum, frames = frames }
  nrm_cache[key] = c
  return c
end

local function nrm_level(list, rms) -- the level of one or more measurements (amplitude)
  local peak, sum, frames = 0, 0, 0
  for _, m in ipairs(list) do peak = math.max(peak, m.peak); sum = sum + m.sum; frames = frames + m.frames end
  if rms then return (frames > 0) and math.sqrt(sum / frames) or 0 end
  return peak
end

local function nrm_midi_max(take)
  local _, n = reaper.MIDI_CountEvts(take)
  local mx = 0
  for k = 0, n - 1 do local _, _, _, _, _, _, _, vel = reaper.MIDI_GetNote(take, k); mx = math.max(mx, vel) end
  return mx
end

local function nrm_midi_scale(take, f)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, _, _, _, _, vel = reaper.MIDI_GetNote(take, k)
    reaper.MIDI_SetNote(take, k, nil, nil, nil, nil, nil, nil, math.max(1, math.min(127, math.floor(vel * f + 0.5))), true)
  end
  reaper.MIDI_Sort(take)
end

function normalize_shape(whole, preset, db)
  whole = (tonumber(whole) or 0) == 1
  local rms = math.floor(tonumber(preset) or 1) == 2
  db = math.min(0, tonumber(db) or 0)
  local target = 10 ^ (db / 20)
  local vtarget = math.max(1, math.min(127, 127 + db * 127 / 40))
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local audio, midi = {}, {}
    for i = 1, #its do
      local mt = midi_take(its[i])
      if mt then midi[#midi + 1] = mt
      else local m = nrm_measure(its[i]); if m then audio[#audio + 1] = { its[i], m } end end
    end
    if whole then
      local list = {}
      for _, a in ipairs(audio) do list[#list + 1] = a[2] end
      local lv = nrm_level(list, rms)
      if lv > 0 then for _, a in ipairs(audio) do reaper.SetMediaItemTakeInfo_Value(reaper.GetActiveTake(a[1]), 'D_VOL', target / lv) end end
      local mx = 0
      for _, mt in ipairs(midi) do mx = math.max(mx, nrm_midi_max(mt)) end
      if mx > 0 then for _, mt in ipairs(midi) do nrm_midi_scale(mt, vtarget / mx) end end
    else
      for _, a in ipairs(audio) do
        local lv = nrm_level({ a[2] }, rms)
        if lv > 0 then reaper.SetMediaItemTakeInfo_Value(reaper.GetActiveTake(a[1]), 'D_VOL', target / lv) end
      end
      for _, mt in ipairs(midi) do
        local mx = nrm_midi_max(mt)
        if mx > 0 then nrm_midi_scale(mt, vtarget / mx) end
      end
    end
  end
end

-- [ReaStack] Quantize (27 Dec 2026): moves events towards the nearest grid line, by Strength %. The events are the same as in
-- Humanize: the notes of MIDI items (they keep their length) and the audio items themselves (their start, or snap offset).
-- Presets: 1 Even, 2 Rising (from free to the full strength), 3 Falling, 4 Curve (from ReaCat: the curve times the strength).
-- Item: the course runs over each MIDI item. Whole: over all selected items of a track. Audio items always follow the course
-- over their track's selection. Grid: 1 the project grid, 2 1/2, 3 1/4, 4 1/8, 5 1/16, 6 1/32, 7 1/4T, 8 1/8T, 9 1/16T.
-- Command: qnt <whole 0|1> <preset> <grid> <strength %> <curve>
local QNT_GRID_QN = { nil, 2, 1, 0.5, 0.25, 0.125, 2 / 3, 1 / 3, 1 / 6 }

local function qnt_grid_qn(g)
  if g == 1 or not QNT_GRID_QN[g] then
    local _, div = reaper.GetSetProjectGrid(0, false)
    if div and div > 0 then return div * 4 end
    return 1
  end
  return QNT_GRID_QN[g]
end

local function qnt_target(t, gqn) -- the nearest grid line to project time t
  local qn = reaper.TimeMap2_timeToQN(0, t)
  return reaper.TimeMap2_QNToTime(0, math.floor(qn / gqn + 0.5) * gqn)
end

local function qnt_notes(take, item, fn_amt, gqn)
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, p)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, ep = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    local a = math.max(0, math.min(1, fn_amt(t) or 0))
    if a > 0 then
      local nt = t + (qnt_target(t, gqn) - t) * a
      local nsp = math.max(ppq0, math.floor(reaper.MIDI_GetPPQPosFromProjTime(take, nt) + 0.5))
      reaper.MIDI_SetNote(take, k, nil, nil, nsp, nsp + (ep - sp), nil, nil, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function quantize_shape(whole, preset, grid, strength, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  local gqn = qnt_grid_qn(math.floor(tonumber(grid) or 1))
  local st = math.max(0, math.min(100, tonumber(strength) or 100)) / 100
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or st <= 0 then return end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local function whole_amt(t) return st * fn((t - s) / span) end
    for i = 1, #its do
      local item = its[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = math.max(reaper.GetMediaItemInfo_Value(item, 'D_LENGTH'), 1e-9)
      local mt = midi_take(item)
      if mt then
        if whole then qnt_notes(mt, item, whole_amt, gqn)
        else qnt_notes(mt, item, function(t) return st * fn((t - p) / l) end, gqn) end
      else
        local so = reaper.GetMediaItemInfo_Value(item, 'D_SNAPOFFSET')
        local t = p + so
        local a = math.max(0, math.min(1, whole_amt(p)))
        if a > 0 then reaper.SetMediaItemInfo_Value(item, 'D_POSITION', math.max(0, t + (qnt_target(t, gqn) - t) * a - so)) end
      end
    end
  end
end

-- [ReaStack] Swing (27 Dec 2026): the off-beats move later. Swing % is where the off-beat lies within a pair of grid units:
-- 50% = straight, 66.7% = triplet feel, up to 80%. Everything between the beats moves along in proportion, so the events on
-- the beat stay and the ones in between keep their order. The events are the same as in Humanize and Quantize (MIDI notes,
-- keeping their length; audio items). Presets: 1 Even, 2 Rising (from straight to the full swing), 3 Falling, 4 Curve (ReaCat:
-- the curve times the swing). Item / Whole as in Quantize. Grid (the off-beat unit): 1 1/4, 2 1/8, 3 1/16, 4 1/32.
-- Command: swg <whole 0|1> <preset> <grid> <swing %> <curve>
local SWG_GRID_QN = { 1, 0.5, 0.25, 0.125 }

local function swg_target(t, uqn, s) -- s = the off-beat place in the pair (0.5 = straight)
  local qn = reaper.TimeMap2_timeToQN(0, t)
  local P = 2 * uqn
  local base = math.floor(qn / P) * P
  local u = (qn - base) / P
  local nu = (u <= 0.5) and (u / 0.5 * s) or (s + (u - 0.5) / 0.5 * (1 - s))
  return reaper.TimeMap2_QNToTime(0, base + nu * P)
end

local function swg_notes(take, item, fn_s, uqn)
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, p)
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, ep = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    local s = fn_s(t)
    if s ~= 0.5 then
      local nsp = math.max(ppq0, math.floor(reaper.MIDI_GetPPQPosFromProjTime(take, swg_target(t, uqn, s)) + 0.5))
      reaper.MIDI_SetNote(take, k, nil, nil, nsp, nsp + (ep - sp), nil, nil, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function swing_shape(whole, preset, grid, swing, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  local uqn = SWG_GRID_QN[math.floor(tonumber(grid) or 2)] or 0.5
  local sw = math.max(0.5, math.min(0.8, (tonumber(swing) or 50) / 100))
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or sw == 0.5 then return end
  local function s_of(a) return 0.5 + (sw - 0.5) * math.max(0, math.min(1, a or 0)) end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local function whole_s(t) return s_of(fn((t - s) / span)) end
    for i = 1, #its do
      local item = its[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = math.max(reaper.GetMediaItemInfo_Value(item, 'D_LENGTH'), 1e-9)
      local mt = midi_take(item)
      if mt then
        if whole then swg_notes(mt, item, whole_s, uqn)
        else swg_notes(mt, item, function(t) return s_of(fn((t - p) / l)) end, uqn) end
      else
        local so = reaper.GetMediaItemInfo_Value(item, 'D_SNAPOFFSET')
        local sv = whole_s(p)
        if sv ~= 0.5 then reaper.SetMediaItemInfo_Value(item, 'D_POSITION', math.max(0, swg_target(p + so, uqn, sv) - so)) end
      end
    end
  end
end

-- [ReaStack] Time warp (27 Dec 2026): the events are moved as if the tempo changed over the passage; the first and the last
-- event stay where they are, everything in between gets closer together where the speed is high and further apart where it
-- is low. Presets: 1 Accelerando (from slow to fast), 2 Ritardando (from fast to slow), 3 Curve (from ReaCat: the speed, high
-- = fast). Strength 0..100%: at 100% the fastest part is 4 times as fast as the slowest (speed 0.5x to 2x).
-- Item: the notes of each MIDI item (they keep their length; the first and last note stay). Whole: the items themselves, MIDI
-- and audio, over all selected items of a track (the first and last item stay): notes cannot leave their item, so over the
-- Whole selection the items move. Audio items in Item mode follow it over their track's selection, as in Humanize.
-- Command: twp <whole 0|1> <preset> <strength %> <curve>
local function twp_map(fn_v, st) -- returns g: 0..1 -> 0..1, the time warp (cumulative 1 / speed, normalized)
  local N = 256
  local cum = { [0] = 0 }
  for i = 1, N do
    local x = (i - 0.5) / N
    local v = math.max(0, math.min(1, fn_v(x) or 0.5))
    cum[i] = cum[i - 1] + 1 / (2 ^ ((2 * v - 1) * st))
  end
  local total = cum[N]
  return function(x)
    x = math.max(0, math.min(1, x)) * N
    local i = math.floor(x)
    if i >= N then return 1 end
    return (cum[i] + (cum[i + 1] - cum[i]) * (x - i)) / total
  end
end

local function twp_notes(take, item, a, b, g)
  local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local ppq0 = reaper.MIDI_GetPPQPosFromProjTime(take, p)
  local span = b - a
  if span <= 0 then return end
  local _, n = reaper.MIDI_CountEvts(take)
  for k = 0, n - 1 do
    local _, _, _, sp, ep = reaper.MIDI_GetNote(take, k)
    local t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp)
    if t >= a - 1e-9 and t <= b + 1e-9 then
      local nt = a + span * g((t - a) / span)
      local nsp = math.max(ppq0, math.floor(reaper.MIDI_GetPPQPosFromProjTime(take, nt) + 0.5))
      reaper.MIDI_SetNote(take, k, nil, nil, nsp, nsp + (ep - sp), nil, nil, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function timewarp_shape(whole, preset, strength, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  local st = math.max(0, math.min(100, tonumber(strength) or 0)) / 100
  local fv = (preset == 1) and function(x) return x end or (preset == 2) and function(x) return 1 - x end
          or (preset == 3) and vol_shape_fn(8, curve) or nil
  if not fv or st <= 0 then return end
  local g = twp_map(fv, st)
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = math.huge, -math.huge
    for i = 1, #its do local p = reaper.GetMediaItemInfo_Value(its[i], 'D_POSITION'); s, e = math.min(s, p), math.max(e, p) end
    local span = e - s
    local moves = {}
    for i = 1, #its do
      local item = its[i]
      local mt = midi_take(item)
      if mt and not whole then
        local a, b = pan_event_range(item)
        twp_notes(mt, item, a, b, g)
      elseif span > 0 then
        local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
        moves[#moves + 1] = { item, s + span * g((p - s) / span) }
      end
    end
    for _, m in ipairs(moves) do reaper.SetMediaItemInfo_Value(m[1], 'D_POSITION', m[2]) end
  end
end

-- [ReaStack] Take Offset (27 Dec 2026, replaces Take Offset (Seconds)): moves the start inside the source, added to the offset
-- that is there. Presets: 1 Flat (Offset, seconds), 2 Scan forward (from 0 to Range over the items: a row of items reads on
-- through the source), 3 Scan back (from Range to 0), 4 Random (0 to Range, the seed), 5 Curve (from ReaCat, times Range).
-- One item has one offset, so the scans and the curve give steps from item to item, from the first item (start of the course)
-- to the last (end), each track on its own. Item: each item on its own, its value from its place among the items of its own
-- source (a sample split into pieces scans through itself); Whole: over all selected items of a track.
-- Command: tof <whole 0|1> <preset> <offset s> <range s> <curve>
local function tof_add(item, d)
  local take = reaper.GetActiveTake(item)
  if not take or d == 0 then return end
  reaper.SetMediaItemTakeInfo_Value(take, 'D_STARTOFFS', reaper.GetMediaItemTakeInfo_Value(take, 'D_STARTOFFS') + d)
end

local function tof_source_key(item)
  local take = reaper.GetActiveTake(item)
  if not take then return '' end
  if reaper.TakeIsMIDI(take) then return 'midi:' .. tostring(item) end
  local src = reaper.GetMediaItemTake_Source(take)
  return src and reaper.GetMediaSourceFileName(src, '') or ''
end

function takeoffset_shape(whole, preset, ofs, range, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  ofs, range = tonumber(ofs) or 0, tonumber(range) or 0
  local items = get_selected_items()
  if #items == 0 then return end
  if preset == 1 then
    for i = 1, #items do tof_add(items[i], ofs) end
    return
  end
  local fn = (preset == 2) and function(x) return x end or (preset == 3) and function(x) return 1 - x end
          or (preset == 5) and vol_shape_fn(8, curve) or nil
  if preset ~= 4 and not fn then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local groups, gorder = {}, {}
    if whole then groups[1] = its; gorder[1] = 1
    else
      for i = 1, #its do
        local k = tof_source_key(its[i])
        if not groups[k] then groups[k] = {}; gorder[#gorder + 1] = k end
        table.insert(groups[k], its[i])
      end
    end
    for _, k in ipairs(gorder) do
      local g = groups[k]
      local s = reaper.GetMediaItemInfo_Value(g[1], 'D_POSITION')
      local e = reaper.GetMediaItemInfo_Value(g[#g], 'D_POSITION')
      for i = 1, #g do
        if preset == 4 then
          tof_add(g[i], math.random() * range)
        else
          local x = (e > s) and (reaper.GetMediaItemInfo_Value(g[i], 'D_POSITION') - s) / (e - s) or 0
          tof_add(g[i], fn(x) * range)
        end
      end
    end
  end
end

-- [ReaStack] Note length (27 Dec 2026): staccato to legato. MIDI: the length of each note; audio: the length of each item (an
-- item is one event, as in Humanize). Presets: 1 Flat (Length % of what it is), 2 Rising (from Shortest % to Longest %),
-- 3 Falling, 4 Legato (each note up to the next note start, times Length %; the last stays), 5 Curve (from ReaCat: low =
-- Shortest, high = Longest). Item: the course runs over the notes of each MIDI item; Whole: over all selected items of a track
-- (first event = start, last event = end). Audio items always follow it over their track's selection.
-- Command: nln <whole 0|1> <preset> <length %> <shortest %> <longest %> <curve>
local function nln_notes(take, fn_pct, legato, lpct)
  local _, n = reaper.MIDI_CountEvts(take)
  local notes = {}
  for k = 0, n - 1 do
    local _, _, _, sp, ep = reaper.MIDI_GetNote(take, k)
    notes[#notes + 1] = { k = k, sp = sp, ep = ep }
  end
  local starts = {}
  if legato then
    for _, nt in ipairs(notes) do starts[#starts + 1] = nt.sp end
    table.sort(starts)
  end
  for _, nt in ipairs(notes) do
    local len = nt.ep - nt.sp
    local nl
    if legato then
      local nxt
      for _, s2 in ipairs(starts) do if s2 > nt.sp then nxt = s2; break end end
      if nxt then nl = (nxt - nt.sp) * lpct end
    else
      local f = fn_pct(reaper.MIDI_GetProjTimeFromPPQPos(take, nt.sp))
      if f then nl = len * f end
    end
    if nl then
      reaper.MIDI_SetNote(take, nt.k, nil, nil, nil, nt.sp + math.max(10, math.floor(nl + 0.5)), nil, nil, nil, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function notelength_shape(whole, preset, pct, lo, hi, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  local lp = math.max(1, tonumber(pct) or 100) / 100
  lo, hi = math.max(1, tonumber(lo) or 25) / 100, math.max(1, tonumber(hi) or 100) / 100
  local fn
  if preset == 2 then fn = function(x) return x end
  elseif preset == 3 then fn = function(x) return 1 - x end
  elseif preset == 5 then fn = vol_shape_fn(8, curve); if not fn then return end end
  local function f_of(x) return lo + (hi - lo) * math.max(0, math.min(1, fn(x))) end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = math.huge, -math.huge
    for i = 1, #its do local a, b = pan_event_range(its[i]); s, e = math.min(s, a), math.max(e, b) end
    local span = e - s
    local function whole_f(t) return f_of(span > 0 and (t - s) / span or 0) end
    for i = 1, #its do
      local item = its[i]
      local mt = midi_take(item)
      if mt then
        if preset == 1 then nln_notes(mt, function() return lp end)
        elseif preset == 4 then nln_notes(mt, nil, true, lp)
        elseif whole then nln_notes(mt, whole_f)
        else
          local a, b = pan_event_range(item)
          nln_notes(mt, function(t) return f_of(b > a and (t - a) / (b - a) or 0) end)
        end
      else
        local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
        local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
        local nl
        if preset == 1 then nl = l * lp
        elseif preset == 4 then
          local nxt = its[i + 1] and reaper.GetMediaItemInfo_Value(its[i + 1], 'D_POSITION')
          if nxt and nxt > p then nl = (nxt - p) * lp end
        else nl = l * whole_f(p) end
        if nl then reaper.SetMediaItemInfo_Value(item, 'D_LENGTH', math.max(0.001, nl)) end
      end
    end
  end
end

-- [ReaStack] Invert (27 Dec 2026): mirrors the pitches, high becomes low. Presets (the axis): 1 Middle (the middle between the
-- lowest and highest note: the range stays the same), 2 Around a note (the Note), 3 First note (the first note stays).
-- MIDI: the notes. Item: the axis is found in each MIDI item; Whole: in all selected items of a track.
-- Audio: the take pitch of the items is mirrored (items are single events, so always over the track's selection); Around a
-- note mirrors around the original pitch (0).
-- Command: inv <whole 0|1> <preset> <note>
local function inv_notes(take)
  local _, n = reaper.MIDI_CountEvts(take)
  local list = {}
  for k = 0, n - 1 do local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(take, k); list[#list + 1] = { k = k, sp = sp, p = pitch } end
  return list
end

local function inv_axis(pitches, firstp, preset, note) -- pitches: list of numbers; firstp: the first one in time
  if #pitches == 0 then return nil end
  if preset == 2 then return note end
  if preset == 3 then return firstp end
  local lo, hi = math.huge, -math.huge
  for _, p in ipairs(pitches) do lo, hi = math.min(lo, p), math.max(hi, p) end
  return (lo + hi) / 2
end

local function inv_apply(take, list, axis)
  for _, nt in ipairs(list) do
    local np = math.max(0, math.min(127, math.floor(2 * axis - nt.p + 0.5)))
    reaper.MIDI_SetNote(take, nt.k, nil, nil, nil, nil, nil, np, nil, true)
  end
  reaper.MIDI_Sort(take)
end

function invert_shape(whole, preset, note)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  note = math.floor(tonumber(note) or 60)
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local midi, audio = {}, {}
    for i = 1, #its do
      local mt = midi_take(its[i])
      if mt then midi[#midi + 1] = { take = mt, list = inv_notes(mt) }
      elseif reaper.GetActiveTake(its[i]) then audio[#audio + 1] = reaper.GetActiveTake(its[i]) end
    end
    local function first_of(list) -- the pitch of the earliest note (the lowest one when several start together)
      local best
      for _, nt in ipairs(list) do if not best or nt.sp < best.sp or (nt.sp == best.sp and nt.p < best.p) then best = nt end end
      return best and best.p
    end
    if whole then
      local all, firstp, firstt = {}, nil, math.huge
      for _, m in ipairs(midi) do
        for _, nt in ipairs(m.list) do all[#all + 1] = nt.p end
        local fp = first_of(m.list)
        if fp then
          local t = reaper.MIDI_GetProjTimeFromPPQPos(m.take, (function() local b; for _, nt in ipairs(m.list) do if not b or nt.sp < b then b = nt.sp end end; return b end)())
          if t < firstt then firstt, firstp = t, fp end
        end
      end
      local axis = inv_axis(all, firstp, preset, note)
      if axis then for _, m in ipairs(midi) do inv_apply(m.take, m.list, axis) end end
    else
      for _, m in ipairs(midi) do
        local ps = {}
        for _, nt in ipairs(m.list) do ps[#ps + 1] = nt.p end
        local axis = inv_axis(ps, first_of(m.list), preset, note)
        if axis then inv_apply(m.take, m.list, axis) end
      end
    end
    if #audio > 0 then -- the take pitch, mirrored (Around a note: around 0)
      local ps = {}
      for _, tk in ipairs(audio) do ps[#ps + 1] = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH') end
      local axis = (preset == 2) and 0 or inv_axis(ps, ps[1], preset, 0)
      for i, tk in ipairs(audio) do reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', 2 * axis - ps[i]) end
    end
  end
end

-- [ReaStack] Split with modes (27 Dec 2026): 1 Even (Times equal parts), 2 Grid, 3 Transients (audio: where the sound starts),
-- 4 Notes (MIDI: before each note start), 5 Random (Times parts at random places, the seed).
-- Item: each item on its own (Even and Random: each item into Times parts; Grid: counted from the start of each item).
-- Whole: all selected items of a track as one passage (Even and Random: the passage into Times parts, the cuts fall where
-- they fall; Grid: the project's grid lines). Transients and Notes are found in each item, in both modes.
-- Command: spm <whole 0|1> <mode> <times> <grid> <sensitivity %>
local function spm_cut(item, times) -- split one item at the project times (sorted), the new pieces into new_items
  local cur = item
  for _, t in ipairs(times) do
    local p = reaper.GetMediaItemInfo_Value(cur, 'D_POSITION')
    local l = reaper.GetMediaItemInfo_Value(cur, 'D_LENGTH')
    if t > p + 0.001 and t < p + l - 0.001 then
      local right = reaper.SplitMediaItem(cur, t)
      if right then fc_add_new_item(right); cur = right end
    end
  end
end

local function spm_transients(item, sens) -- project times where the sound starts (audio items)
  local take = reaper.GetActiveTake(item)
  if not take or reaper.TakeIsMIDI(take) then return {} end
  local src = reaper.GetMediaItemTake_Source(take)
  if not src then return {} end
  local pos = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
  local acc = reaper.CreateTakeAudioAccessor(take)
  local sr, win = 44100, 441 -- 10 ms
  local nch = math.max(1, math.min(2, reaper.GetMediaSourceNumChannels(src)))
  local t0, t1 = reaper.GetAudioAccessorStartTime(acc), reaper.GetAudioAccessorEndTime(acc)
  local buf = reaper.new_array(win * nch)
  local jump = 18 - 0.14 * math.max(0, math.min(100, sens)) -- dB rise that counts as a start: 18 dB (0%) to 4 dB (100%)
  local hist, out, last = {}, {}, -1
  local t = t0
  while t + win / sr <= t1 do
    buf.clear()
    reaper.GetAudioAccessorSamples(acc, sr, nch, t, win, buf)
    local v, sum = buf.table(), 0
    for i = 1, #v do sum = sum + v[i] * v[i] end
    local db = 10 * math.log(sum / #v + 1e-12, 10)
    local avg = -120
    if #hist > 0 then local s = 0; for _, h in ipairs(hist) do s = s + h end; avg = s / #hist end
    if db > -50 and db - avg >= jump and t - last > 0.06 then
      local ct = t - 0.005
      if ct > t0 + 0.01 then out[#out + 1] = pos + (ct - t0) end
      last = t
    end
    hist[#hist + 1] = db
    if #hist > 3 then table.remove(hist, 1) end
    t = t + win / sr
  end
  reaper.DestroyAudioAccessor(acc)
  return out
end

local function spm_notes(item) -- project times of the note starts (MIDI items), each start once
  local mt = midi_take(item)
  if not mt then return {} end
  local _, n = reaper.MIDI_CountEvts(mt)
  local seen, out = {}, {}
  for k = 0, n - 1 do
    local _, _, _, sp = reaper.MIDI_GetNote(mt, k)
    if not seen[sp] then seen[sp] = true; out[#out + 1] = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp) end
  end
  table.sort(out)
  return out
end

local function spm_random(s, e, parts)
  local out = {}
  for i = 1, parts - 1 do out[#out + 1] = s + math.random() * (e - s) end
  table.sort(out)
  return out
end

function split_modes(whole, mode, times, grid, sens)
  whole = (tonumber(whole) or 0) == 1
  mode = math.floor(tonumber(mode) or 1)
  times = math.max(1, math.floor(tonumber(times) or 2))
  local gqn = qnt_grid_qn(math.floor(tonumber(grid) or 5))
  sens = tonumber(sens) or 50
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local shared -- the cuts of the whole passage (Whole: Even, Grid, Random)
    if whole and (mode == 1 or mode == 2 or mode == 5) then
      shared = {}
      if mode == 1 then for i = 1, times - 1 do shared[#shared + 1] = s + (e - s) * i / times end
      elseif mode == 5 then shared = spm_random(s, e, times)
      else
        local q = math.ceil(reaper.TimeMap2_timeToQN(0, s) / gqn - 1e-9) * gqn
        while true do
          local t = reaper.TimeMap2_QNToTime(0, q)
          if t >= e then break end
          shared[#shared + 1] = t
          q = q + gqn
        end
      end
    end
    for i = 1, #its do
      local item = its[i]
      local p = reaper.GetMediaItemInfo_Value(item, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(item, 'D_LENGTH')
      local cuts
      if shared then cuts = shared
      elseif mode == 1 then cuts = {}; for k = 1, times - 1 do cuts[#cuts + 1] = p + l * k / times end
      elseif mode == 5 then cuts = spm_random(p, p + l, times)
      elseif mode == 2 then -- grid counted from the start of the item
        cuts = {}
        local q0 = reaper.TimeMap2_timeToQN(0, p)
        local k = 1
        while true do
          local t = reaper.TimeMap2_QNToTime(0, q0 + k * gqn)
          if t >= p + l then break end
          cuts[#cuts + 1] = t
          k = k + 1
        end
      elseif mode == 3 then cuts = spm_transients(item, sens)
      elseif mode == 4 then cuts = spm_notes(item)
      end
      if cuts and #cuts > 0 then spm_cut(item, cuts) end
    end
  end
end

-- [ReaStack] Crossfade (27 Dec 2026): audio items that follow each other on a track fade into each other. The first item is
-- made longer so it overlaps the next by Length (ms); the overlap gets a fade-out on the first and a fade-in on the next, in
-- the Fade shape. Where items already overlap by more than Length, the whole overlap is the crossfade.
-- Item: only items that touch or overlap (the pieces of a Split, a Stutter). Whole: every next item on the track, gaps closed
-- (the first item is made longer up to the next): one passage without holes.
-- Presets: 1 Even, 2 Rising (from short to Length), 3 Falling, 4 Curve (from ReaCat, times Length), over each track's passage.
-- MIDI items are left alone. Command: xfd <whole 0|1> <preset> <length ms> <fade shape 0..4> <curve>
function crossfade_shape(whole, preset, ms, fshape, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  local L = math.max(0, tonumber(ms) or 20) / 1000
  fshape = math.max(0, math.min(4, math.floor(tonumber(fshape) or 0)))
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or L <= 0 then return end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = {}
    for _, it in ipairs(by[tr]) do if not midi_take(it) then its[#its + 1] = it end end
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    if #its >= 2 then
      local s, e = vol_span(its)
      local span = math.max(e - s, 1e-9)
      for i = 1, #its - 1 do
        local a, b = its[i], its[i + 1]
        local ap = reaper.GetMediaItemInfo_Value(a, 'D_POSITION')
        local ae = ap + reaper.GetMediaItemInfo_Value(a, 'D_LENGTH')
        local bp = reaper.GetMediaItemInfo_Value(b, 'D_POSITION')
        local gap = bp - ae -- below 0: they overlap
        local len = L * math.max(0, math.min(1, fn((bp - s) / span) or 0))
        -- Item: items that touch, overlap, or have a gap no larger than the crossfade length (his wish, 27 Dec 2026)
        if whole or gap <= math.max(len, 0.001) then
          if len > 0 then
            local over = -gap
            if over < len then -- make the first longer, so it reaches len into the next
              reaper.SetMediaItemInfo_Value(a, 'D_LENGTH', (bp + len) - ap)
              over = len
            end
            set_fade(a, true, over, fshape)
            set_fade(b, false, over, fshape)
          end
        end
      end
    end
  end
end

-- [ReaStack] Random pitch (27 Dec 2026): each note (MIDI) or item (audio) a random pitch within the Range, the same again
-- with the same seed. Presets: 1 Even (the full Range everywhere), 2 Rising (from nothing to the full Range), 3 Falling,
-- 4 Curve (from ReaCat: the curve times the Range). Direction: 1 up and down, 2 up only, 3 down only.
-- Item: the course runs over each MIDI item. Whole: over all selected items of a track. Audio items are single events:
-- they always follow the course over their track's selection (the take pitch; Snap off gives cents).
-- Chords: notes that start together move together (one draw per chord).
-- Command: prn <whole 0|1> <preset> <range st> <direction> <snap 0|1> <chords 0|1> <curve>
function random_pitch(whole, preset, range, dir, snap, chords, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  range = math.max(0, tonumber(range) or 0)
  dir = math.floor(tonumber(dir) or 1)
  snap, chords = (tonumber(snap) or 1) == 1, (tonumber(chords) or 1) == 1
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or range <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local function draw() -- always one draw per event: the same seed, the same pitches
    local r = math.random()
    if dir == 2 then return r elseif dir == 3 then return -r end
    return r * 2 - 1
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local audio = {}
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, p = pitch }
        end
        table.sort(notes, function(a, b) if a.sp ~= b.sp then return a.sp < b.sp end return a.p < b.p end)
        local last_sp, last_d
        for _, nt in ipairs(notes) do
          local d
          if chords and last_sp == nt.sp then d = last_d else d = draw() end
          last_sp, last_d = nt.sp, d
          local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, nt.sp)
          local x = whole and (t - s) / span or (t - p) / l
          local np = math.max(0, math.min(127, nt.p + math.floor(d * range * amt(x) + 0.5)))
          reaper.MIDI_SetNote(mt, nt.k, nil, nil, nil, nil, nil, np, nil, true)
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = it
      end
    end
    for _, it in ipairs(audio) do
      local tk = reaper.GetActiveTake(it)
      local x = (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span
      local v = draw() * range * amt(x)
      if snap then v = math.floor(v + 0.5) end
      reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH') + v)
    end
  end
end

-- [ReaStack] Octave scatter (27 Dec 2026): notes (MIDI) or items (audio) jump up or down by whole octaves at random, so the
-- pitch class stays. Chance: how many jump (0-100%). Octaves: the largest jump (1-3). Direction: 1 up and down, 2 up only,
-- 3 down only. Presets: 1 Even, 2 Rising (from no jumps to the full Chance), 3 Falling, 4 Curve (the curve times the Chance).
-- Item: the course runs over each MIDI item. Whole: over all selected items of a track. Audio items always follow the
-- course over their track's selection (the take pitch, 12 per octave). Chords: notes that start together jump together.
-- A note that would leave 0-127 goes the other way. Two draws per event always: the same seed, the same jumps.
-- Command: osc <whole 0|1> <preset> <chance %> <octaves> <direction> <chords 0|1> <curve>
function octave_scatter(whole, preset, chance, octs, dir, chords, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  chance = math.max(0, math.min(100, tonumber(chance) or 50)) / 100
  octs = math.max(1, math.min(3, math.floor(tonumber(octs) or 1)))
  dir = math.floor(tonumber(dir) or 1)
  chords = (tonumber(chords) or 1) == 1
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or chance <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local function jump(x) -- octaves to move (0 = stays)
    local r1, r2 = math.random(), math.random()
    if r1 >= chance * amt(x) then return 0 end
    local up
    if dir == 2 then up = true elseif dir == 3 then up = false else up = r2 < 0.5 end
    local size = (dir == 1) and math.floor((r2 < 0.5 and r2 * 2 or (r2 - 0.5) * 2) * octs) + 1 or math.floor(r2 * octs) + 1
    size = math.min(size, octs)
    return up and size or -size
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local audio = {}
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, p = pitch }
        end
        table.sort(notes, function(a, b) if a.sp ~= b.sp then return a.sp < b.sp end return a.p < b.p end)
        local last_sp, last_j
        for _, nt in ipairs(notes) do
          local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, nt.sp)
          local x = whole and (t - s) / span or (t - p) / l
          local j
          if chords and last_sp == nt.sp then j = last_j else j = jump(x) end
          last_sp, last_j = nt.sp, j
          local np = nt.p + 12 * j
          if np > 127 or np < 0 then np = nt.p - 12 * j end -- out of range: the other way
          while np > 127 do np = np - 12 end
          while np < 0 do np = np + 12 end
          reaper.MIDI_SetNote(mt, nt.k, nil, nil, nil, nil, nil, np, nil, true)
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = it
      end
    end
    for _, it in ipairs(audio) do
      local tk = reaper.GetActiveTake(it)
      local j = jump((reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span)
      if j ~= 0 then reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH') + 12 * j) end
    end
  end
end

-- [ReaStack] Thin out (27 Dec 2026): deletes notes (MIDI) or items (audio) by Chance, the same again with the same seed.
-- Presets: 1 Even, 2 Rising (from none deleted to the full Chance: sparser towards the end), 3 Falling (sparse at the
-- start, full at the end), 4 Curve (the curve times the Chance). Item: the course runs over each MIDI item. Whole: over all
-- selected items of a track. Audio items always follow the course over their track's selection.
-- Keep first: the first note (chord) of each MIDI item (Item) or of the track (Whole) and the first audio item stay.
-- Chords: notes that start together go or stay together. One draw per event always: the same seed, the same holes.
-- Command: thn <whole 0|1> <preset> <chance %> <keep first 0|1> <chords 0|1> <curve>
function thin_out(whole, preset, chance, keep, chords, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  chance = math.max(0, math.min(100, tonumber(chance) or 30)) / 100
  keep, chords = (tonumber(keep) or 1) == 1, (tonumber(chords) or 1) == 1
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or chance <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local audio, first_midi_done = {}, false
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, p = pitch }
        end
        table.sort(notes, function(a, b) if a.sp ~= b.sp then return a.sp < b.sp end return a.p < b.p end)
        local first_sp = notes[1] and notes[1].sp
        local protect = keep and (not whole or not first_midi_done)
        if notes[1] then first_midi_done = true end
        local del, last_sp, last_d = {}, nil, nil
        for _, nt in ipairs(notes) do
          local d
          if chords and last_sp == nt.sp then d = last_d
          else
            local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, nt.sp)
            local x = whole and (t - s) / span or (t - p) / l
            d = math.random() < chance * amt(x)
          end
          last_sp, last_d = nt.sp, d
          if d and not (protect and nt.sp == first_sp) then del[#del + 1] = nt.k end
        end
        table.sort(del, function(a, b) return a > b end)
        for _, k in ipairs(del) do reaper.MIDI_DeleteNote(mt, k) end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = it
      end
    end
    for i, it in ipairs(audio) do
      local x = (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span
      local d = math.random() < chance * amt(x)
      if d and not (keep and i == 1) then reaper.DeleteTrackMediaItem(tr, it) end
    end
  end
end

-- [ReaStack] Random source (27 Dec 2026): audio items get a sound file from a folder, the same again with the same seed.
-- Order: 1 Random (each draw from all files), 2 Shuffle (every file once before one comes again), 3 In order (by name).
-- Start in the new file: 1 Keep (the take offset the item had, wrapped to the file), 2 Beginning, 3 Random.
-- Item: each item its own file. Whole: one file for all selected items of a track, read as one passage: each item plays
-- the part of the file at its distance from the first item (the Start applies to the first item).
-- The folder is passed as hex (paths have spaces); Subfolders 1 also takes the files in folders inside it.
-- MIDI items are left alone. Command: rsrc <whole 0|1> <order> <start> <subfolders 0|1> <folder hex>
local RSRC_EXT = { wav = true, aif = true, aiff = true, flac = true, mp3 = true, ogg = true, opus = true, wv = true }
local rsrc_cache = {}

local function rsrc_unhex(h)
  if type(h) ~= 'string' or h == 'n' then return nil end
  return (h:gsub('%x%x', function(x) return string.char(tonumber(x, 16)) end))
end

function rsrc_list(dir, sub) -- sorted list of sound files (cached per folder; a new scan when asked)
  local key = dir .. '|' .. tostring(sub)
  if rsrc_cache[key] then return rsrc_cache[key] end
  local out = {}
  local function scan(d, depth)
    reaper.EnumerateFiles(d, -1)
    local i = 0
    while true do
      local f = reaper.EnumerateFiles(d, i)
      if not f then break end
      local ext = f:match('%.([%w]+)$')
      if ext and RSRC_EXT[ext:lower()] then out[#out + 1] = d .. '/' .. f end
      i = i + 1
    end
    if sub and depth < 4 then
      reaper.EnumerateSubdirectories(d, -1)
      local j = 0
      while true do
        local s = reaper.EnumerateSubdirectories(d, j)
        if not s then break end
        if s:sub(1, 1) ~= '.' then scan(d .. '/' .. s, depth + 1) end
        j = j + 1
      end
    end
  end
  scan(dir:gsub('[/\\]+$', ''), 0)
  table.sort(out, function(a, b) return a:lower() < b:lower() end)
  rsrc_cache[key] = out
  return out
end

function rsrc_forget() rsrc_cache = {} end

local function rsrc_set(take, path)
  local src = reaper.PCM_Source_CreateFromFile(path)
  if not src then return nil end
  local len = reaper.GetMediaSourceLength(src)
  if not len or len <= 0 then reaper.PCM_Source_Destroy(src); return nil end
  local old = reaper.GetMediaItemTake_Source(take)
  reaper.SetMediaItemTake_Source(take, src)
  if old then reaper.PCM_Source_Destroy(old) end -- REAPER does not destroy the old source itself
  reaper.GetSetMediaItemTakeInfo_String(take, 'P_NAME', path:match('([^/\\]+)$') or path, true)
  return len
end

function random_source(whole, order, start, sub, folder)
  whole = (tonumber(whole) or 0) == 1
  order = math.floor(tonumber(order) or 1)
  start = math.floor(tonumber(start) or 1)
  local dir = rsrc_unhex(folder)
  if not dir or dir == '' then return end
  local files = rsrc_list(dir, (tonumber(sub) or 0) == 1)
  if #files == 0 then return end
  local deck, pos_in_order = {}, 0
  local function next_file()
    if order == 3 then pos_in_order = pos_in_order % #files + 1; return files[pos_in_order] end
    if order == 2 then
      if #deck == 0 then
        for i = 1, #files do deck[i] = files[i] end
        for i = #deck, 2, -1 do local j = math.random(i); deck[i], deck[j] = deck[j], deck[i] end
      end
      return table.remove(deck)
    end
    return files[math.random(#files)]
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order_t, by = vol_items_by_track(items)
  for _, tr in ipairs(order_t) do
    local its = {}
    for _, it in ipairs(by[tr]) do
      local tk = reaper.GetActiveTake(it)
      if tk and not reaper.TakeIsMIDI(tk) then its[#its + 1] = it end
    end
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    if #its > 0 then
      local function offset_for(tk, len, ilen, old)
        local r = math.random() -- always one draw: the same seed, the same files
        if start == 2 then return 0 end
        if start == 3 then return r * math.max(0, len - ilen) end
        return old % len
      end
      if whole then
        local path = next_file()
        local s = reaper.GetMediaItemInfo_Value(its[1], 'D_POSITION')
        local base
        for _, it in ipairs(its) do
          local tk = reaper.GetActiveTake(it)
          local rate = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PLAYRATE'); if rate <= 0 then rate = 1 end
          local old = reaper.GetMediaItemTakeInfo_Value(tk, 'D_STARTOFFS')
          local len = rsrc_set(tk, path)
          if len then
            if not base then
              local _, e = vol_span(its)
              base = offset_for(tk, len, (e - s) * rate, old)
            end
            local o = base + (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) * rate
            reaper.SetMediaItemTakeInfo_Value(tk, 'D_STARTOFFS', o % len)
          end
        end
      else
        for _, it in ipairs(its) do
          local tk = reaper.GetActiveTake(it)
          local rate = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PLAYRATE'); if rate <= 0 then rate = 1 end
          local old = reaper.GetMediaItemTakeInfo_Value(tk, 'D_STARTOFFS')
          local len = rsrc_set(tk, next_file())
          if len then
            reaper.SetMediaItemTakeInfo_Value(tk, 'D_STARTOFFS', offset_for(tk, len, reaper.GetMediaItemInfo_Value(it, 'D_LENGTH') * rate, old))
          end
        end
      end
    end
  end
  reaper.Main_OnCommand(40047, 0) -- Peaks: Build any missing peaks
end

-- [ReaStack] Playrate (28 Dec 2026): the speed of audio items (tape: the pitch goes with it, or Preserve pitch) and MIDI
-- items (the take plays faster or slower). Presets: 1 Flat (Rate), 2 Rising (from 1 to the Range factor), 3 Falling
-- (from the Range factor to 1), 4 Random (between 1/Range and Range, the seed), 5 Curve (Range ^ curve). Ramps go in
-- equal musical steps (geometric). Semitone steps rounds every rate to a semitone (2^(n/12)). The rate is multiplied
-- with what the take has. Length follows: the item gets shorter when faster, so it plays the same part of the source.
-- One rate per item: the course runs over the starts of the selected items of a track (first start 0, last start 1).
-- Item: every item stays where it is. Whole: the passage moves along like tape: the distance from one item to the next
-- is divided by the rate of the first, so the items keep their order and spacing at the new speed.
-- Command: prt <whole 0|1> <preset> <rate> <range> <preserve pitch 0|1> <length follows 0|1> <semitone steps 0|1> <curve>
function playrate_shape(whole, preset, rate, range, ppitch, follow, steps, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  rate = math.max(0.1, math.min(10, tonumber(rate) or 1))
  range = math.max(0.1, math.min(10, tonumber(range) or 2))
  ppitch, follow, steps = (tonumber(ppitch) or 0) == 1, (tonumber(follow) or 1) == 1, (tonumber(steps) or 0) == 1
  local cfn = (preset == 5) and vol_shape_fn(8, curve) or nil
  if preset == 5 and not cfn then return end
  local function rate_at(x)
    local u = math.random() -- always one draw per item: the same seed, the same rates
    local r
    if preset == 1 then r = rate
    elseif preset == 2 then r = range ^ x
    elseif preset == 3 then r = range ^ (1 - x)
    elseif preset == 4 then r = range ^ (u * 2 - 1)
    else r = range ^ math.max(0, math.min(1, cfn(x) or 0)) end
    if steps then r = 2 ^ (math.floor(12 * math.log(r, 2) + 0.5) / 12) end
    return r
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = {}
    for _, it in ipairs(by[tr]) do if reaper.GetActiveTake(it) then its[#its + 1] = it end end
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local n = #its
    local old_pos, rates = {}, {}
    for i, it in ipairs(its) do
      old_pos[i] = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
      rates[i] = 0 -- filled below, once all starts are known
    end
    local span = (n > 1) and (old_pos[n] - old_pos[1]) or 0
    for i = 1, n do
      rates[i] = rate_at(span > 0 and (old_pos[i] - old_pos[1]) / span or 0)
    end
    local new_pos = old_pos[1]
    for i, it in ipairs(its) do
      local tk = reaper.GetActiveTake(it)
      local r = rates[i]
      local old = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PLAYRATE')
      if old <= 0 then old = 1 end
      reaper.SetMediaItemTakeInfo_Value(tk, 'D_PLAYRATE', old * r)
      if not reaper.TakeIsMIDI(tk) then reaper.SetMediaItemTakeInfo_Value(tk, 'B_PPITCH', ppitch and 1 or 0) end
      if follow then
        reaper.SetMediaItemInfo_Value(it, 'D_LENGTH', reaper.GetMediaItemInfo_Value(it, 'D_LENGTH') / r)
      end
      if whole and follow then
        if i > 1 then new_pos = new_pos + (old_pos[i] - old_pos[i - 1]) / rates[i - 1] end
        reaper.SetMediaItemInfo_Value(it, 'D_POSITION', new_pos)
      end
    end
  end
end

-- [ReaStack] Strum (28 Dec 2026): the notes of a chord start one after another, like a strummed guitar. Spread: from the
-- first to the last note of a chord, as % of one beat at the tempo where the chord is (his wish: % against the BPM, so it
-- follows tempo changes; 25% at 120 BPM = 125 ms). Direction: 1 Down (low to high), 2 Up (high to low), 3 Alternate
-- (down, up, ...), 4 Random (the seed). Presets: 1 Even, 2 Rising (from no spread to the full Spread), 3 Falling,
-- 4 Curve (the curve times the Spread). Item: the course runs over each MIDI item. Whole: over all selected items of a track.
-- A chord: notes that start within 20 ms of each other. Keep ends: the notes still end where they did (else they move).
-- Audio: items on several tracks that start together are a chord; Down = from the top track down. They move whole, and
-- follow the course over the whole selection. Command: stm <whole 0|1> <preset> <spread %> <direction> <keep ends 0|1> <curve>
local STM_TOL = 0.02
function strum_shape(whole, preset, pct, dir, keep, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  pct = math.max(0, math.min(100, tonumber(pct) or 10)) / 100
  dir = math.floor(tonumber(dir) or 1)
  keep = (tonumber(keep) or 1) == 1
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or pct <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local function beat(t)
    local bpm = reaper.TimeMap_GetDividedBpmAtTime(t)
    if not bpm or bpm <= 0 then bpm = reaper.Master_GetTempo() end
    return 60 / bpm
  end
  local alt = 0
  local function ordered(list, low_first) -- list sorted low to high (pitch or top track first); gives the play order
    local r = math.random() -- one draw per chord always: the same seed, the same strums
    local d = dir
    if d == 3 then alt = alt + 1; d = (alt % 2 == 1) and 1 or 2 end
    local out = {}
    for i = 1, #list do out[i] = list[i] end
    if d == 2 then for i = 1, math.floor(#out / 2) do out[i], out[#out + 1 - i] = out[#out + 1 - i], out[i] end
    elseif d == 4 then
      local seed = math.floor(r * 2147483646) + 1
      for i = #out, 2, -1 do seed = (seed * 16807) % 2147483647; local j = seed % i + 1; out[i], out[j] = out[j], out[i] end
    end
    return out
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  local audio = {}
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    alt = 0
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        if not whole then alt = 0 end
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, _, sp, ep, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, ep = ep, p = pitch, t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp) }
        end
        table.sort(notes, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.p < b.p end)
        local i = 1
        while i <= #notes do
          local j = i
          while j < #notes and notes[j + 1].t - notes[i].t <= STM_TOL do j = j + 1 end
          if j > i then
            local chord = {}
            for q = i, j do chord[#chord + 1] = notes[q] end
            table.sort(chord, function(a, b) return a.p < b.p end)
            local t0 = notes[i].t
            local x = whole and (t0 - s) / span or (t0 - p) / l
            local spread = pct * beat(t0) * amt(x)
            local seq = ordered(chord)
            for q, nt in ipairs(seq) do
              local nt_t = t0 + spread * (q - 1) / (#seq - 1)
              local nsp = reaper.MIDI_GetPPQPosFromProjTime(mt, nt_t)
              local nep = nt.ep
              if keep then nep = math.max(nep, nsp + 1) else nep = nt.ep + (nsp - nt.sp) end
              reaper.MIDI_SetNote(mt, nt.k, nil, nil, nsp, nep, nil, nil, nil, true)
            end
          end
          i = j + 1
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = { it = it, pos = reaper.GetMediaItemInfo_Value(it, 'D_POSITION'), tn = reaper.GetMediaTrackInfo_Value(tr, 'IP_TRACKNUMBER') }
      end
    end
  end
  if #audio >= 2 then -- chords across tracks
    table.sort(audio, function(a, b) if a.pos ~= b.pos then return a.pos < b.pos end return a.tn < b.tn end)
    local s, e = audio[1].pos, audio[#audio].pos
    local span = math.max(e - s, 1e-9)
    alt = 0
    local i = 1
    while i <= #audio do
      local j = i
      while j < #audio and audio[j + 1].pos - audio[i].pos <= STM_TOL do j = j + 1 end
      if j > i then
        local chord = {}
        for q = i, j do chord[#chord + 1] = audio[q] end
        table.sort(chord, function(a, b) return a.tn < b.tn end)
        local t0 = audio[i].pos
        local spread = pct * beat(t0) * amt((t0 - s) / span)
        local seq = ordered(chord)
        for q, a in ipairs(seq) do reaper.SetMediaItemInfo_Value(a.it, 'D_POSITION', t0 + spread * (q - 1) / (#seq - 1)) end
      end
      i = j + 1
    end
  end
end

-- [ReaStack] Retrograde (28 Dec 2026): the pitches in reverse order while the rhythm stays (Reverse mirrors the time
-- itself). The units are the onsets: a chord counts as one, and the chords move as wholes (a chord of three comes in the
-- place of a single note: that place gets three notes, with the length and velocity of the note that was there).
-- Velocities too / Lengths too: those go backwards with the pitches. Item: each MIDI item on its own. Whole: all
-- selected items of a track as one line. Audio: the take pitches backwards over the items of a track (Velocities too =
-- the take volume, Lengths too = the item lengths); audio items always use their track's selection.
-- Command: rtg <whole 0|1> <velocities 0|1> <lengths 0|1>
local RTG_TOL = 0.02
local function rtg_groups(take) -- the onsets of one take: { t, notes = { {sp, ep, ch, p, v, sel, mute} sorted by pitch } }
  local _, n = reaper.MIDI_CountEvts(take)
  local all = {}
  for k = 0, n - 1 do
    local _, sel, mute, sp, ep, ch, p, v = reaper.MIDI_GetNote(take, k)
    all[#all + 1] = { sp = sp, ep = ep, ch = ch, p = p, v = v, sel = sel, mute = mute, t = reaper.MIDI_GetProjTimeFromPPQPos(take, sp) }
  end
  table.sort(all, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.p < b.p end)
  local groups, i = {}, 1
  while i <= #all do
    local g = { t = all[i].t, notes = {} }
    local j = i
    while j <= #all and all[j].t - all[i].t <= RTG_TOL do g.notes[#g.notes + 1] = all[j]; j = j + 1 end
    groups[#groups + 1] = g
    i = j
  end
  return groups
end

local function rtg_write(take, groups, new_sets, vel, len)
  -- new_sets[i] = { notes of the group whose content comes here }; the timing of group i stays
  local _, n = reaper.MIDI_CountEvts(take)
  for k = n - 1, 0, -1 do reaper.MIDI_DeleteNote(take, k) end
  for i, g in ipairs(groups) do
    local src = new_sets[i]
    for q, sn in ipairs(src) do
      local own = g.notes[math.min(q, #g.notes)] -- the note that was at this place (or the last of the chord)
      local sp, ep = own.sp, own.ep
      if len then local d = sn.ep - sn.sp; ep = sp + math.max(1, d) end
      local v = vel and sn.v or own.v
      reaper.MIDI_InsertNote(take, own.sel, own.mute, sp, ep, own.ch, sn.p, v, true)
    end
  end
  reaper.MIDI_Sort(take)
end

function retrograde_shape(whole, vel, len)
  whole = (tonumber(whole) or 0) == 1
  vel, len = (tonumber(vel) or 0) == 1, (tonumber(len) or 0) == 1
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local midi, audio = {}, {}
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then midi[#midi + 1] = { take = mt, groups = rtg_groups(mt) }
      elseif reaper.GetActiveTake(it) then audio[#audio + 1] = it end
    end
    if whole then
      local line = {}
      for _, m in ipairs(midi) do for _, g in ipairs(m.groups) do line[#line + 1] = g.notes end end
      local k = #line
      for _, m in ipairs(midi) do
        local sets = {}
        for i = 1, #m.groups do sets[i] = line[k]; k = k - 1 end
        rtg_write(m.take, m.groups, sets, vel, len)
      end
    else
      for _, m in ipairs(midi) do
        local sets = {}
        for i = 1, #m.groups do sets[i] = m.groups[#m.groups + 1 - i].notes end
        rtg_write(m.take, m.groups, sets, vel, len)
      end
    end
    if #audio >= 2 then
      local ps, vs, ls = {}, {}, {}
      for i, it in ipairs(audio) do
        local tk = reaper.GetActiveTake(it)
        ps[i] = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH')
        vs[i] = reaper.GetMediaItemTakeInfo_Value(tk, 'D_VOL')
        ls[i] = reaper.GetMediaItemInfo_Value(it, 'D_LENGTH')
      end
      local n = #audio
      for i, it in ipairs(audio) do
        local tk = reaper.GetActiveTake(it)
        reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', ps[n + 1 - i])
        if vel then reaper.SetMediaItemTakeInfo_Value(tk, 'D_VOL', vs[n + 1 - i]) end
        if len then reaper.SetMediaItemInfo_Value(it, 'D_LENGTH', ls[n + 1 - i]) end
      end
    end
  end
end

-- [ReaStack] Row (28 Dec 2026): a typed row of semitones laid over the notes (MIDI) or items (audio), repeating.
-- Mode: 1 Offsets (each event is transposed by the next number of the row), 2 Steps (the numbers are intervals that add
-- up: a melody grows from the first event; Fold keeps it within one octave up or down by octave jumps).
-- Order: 1 Forward, 2 Backward, 3 Pendulum (forward and back), 4 Random (the seed). Start: the number to begin with.
-- Chords: notes that start together count as one event. Item: the row starts again in each MIDI item. Whole: it runs on
-- over all selected items of a track. Audio items always follow the row over their track's selection (take pitch,
-- decimals give cents). Command: row <whole 0|1> <mode> <order> <start> <chords 0|1> <fold 0|1> <row: numbers with commas>
local ROW_TOL = 0.02
local function row_parse(str)
  local r = {}
  for v in tostring(str or ''):gmatch('[-+]?%d+%.?%d*') do r[#r + 1] = tonumber(v) end
  return r
end

function row_shape(whole, mode, order, start, chords, fold, rowstr)
  whole = (tonumber(whole) or 0) == 1
  mode, order = math.floor(tonumber(mode) or 1), math.floor(tonumber(order) or 1)
  start = math.max(1, math.floor(tonumber(start) or 1))
  chords, fold = (tonumber(chords) or 1) == 1, (tonumber(fold) or 1) == 1
  local row = row_parse(rowstr)
  local n = #row
  if n == 0 then return end
  local function new_counter() return { k = 0, sum = 0 } end
  local function next_value(c) -- the transposition (semitones) for the next event
    local r = math.random() -- one draw per event always: the same seed, the same row
    c.k = c.k + 1
    local idx
    local k = c.k + start - 2 -- 0-based position in the sequence
    if order == 2 then idx = n - (k % n)
    elseif order == 3 then
      if n == 1 then idx = 1 else local per = 2 * n - 2; local m = k % per; idx = (m < n) and (m + 1) or (per - m + 1) end
    elseif order == 4 then idx = math.floor(r * n) + 1
    else idx = k % n + 1 end
    local v = row[idx]
    if mode == 2 then -- the first event stays; each next one moves by the number drawn for the event before it
      local s = c.sum
      c.sum = c.sum + v
      if fold then while s > 12 do s = s - 12 end while s < -12 do s = s + 12 end end
      return s
    end
    return v
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order_t, by = vol_items_by_track(items)
  for _, tr in ipairs(order_t) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local c = new_counter()
    local audio = {}
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        if not whole then c = new_counter() end
        local _, cnt = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, cnt - 1 do
          local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, p = pitch, t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp) }
        end
        table.sort(notes, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.p < b.p end)
        local last_t, v
        for _, nt in ipairs(notes) do
          if not (chords and last_t and nt.t - last_t <= ROW_TOL) then v = next_value(c); last_t = nt.t end
          local np = math.max(0, math.min(127, nt.p + math.floor(v + 0.5)))
          reaper.MIDI_SetNote(mt, nt.k, nil, nil, nil, nil, nil, np, nil, true)
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = it
      end
    end
    local ca = new_counter()
    for _, it in ipairs(audio) do
      local tk = reaper.GetActiveTake(it)
      reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH') + next_value(ca))
    end
  end
end

-- [ReaStack] Channel mode (28 Dec 2026): the take channel mode of audio items (REAPER: 0 Normal, 1 Swap (reverse
-- stereo), 2 Mono (mix), 3 Left only, 4 Right only). Presets: 1 All (the Mode on every item), 2 Alternate (every
-- second item, the first one first), 3 Every Nth, 4 Random (each item by Chance, the seed), 5 Ping-pong (Left, Right,
-- Left ...), 6 Random left/right (the seed). Items not chosen are set to Normal. Counted per track, in time order.
-- Mode 5 = Polarity (his wish, 28 Dec 2026): the chosen items get the polarity flipped (REAPER: a negative take volume),
-- the others normal polarity; the channel mode stays as it is.
-- No Item / Whole: one setting per item. MIDI items are left alone.
-- Command: chm <preset> <mode 1-5> <n> <chance %>
function channel_mode(preset, mode, n, chance)
  preset = math.floor(tonumber(preset) or 1)
  mode = math.max(1, math.min(5, math.floor(tonumber(mode) or 1)))
  if mode == 5 and preset >= 5 then preset = 2 end -- Ping-pong / Random left-right are channel presets
  n = math.max(2, math.floor(tonumber(n) or 3))
  chance = math.max(0, math.min(100, tonumber(chance) or 50)) / 100
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = {}
    for _, it in ipairs(by[tr]) do local tk = reaper.GetActiveTake(it); if tk and not reaper.TakeIsMIDI(tk) then its[#its + 1] = it end end
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    for i, it in ipairs(its) do
      local r = math.random() -- one draw per item always: the same seed, the same choice
      local m
      if preset == 1 then m = mode
      elseif preset == 2 then m = (i % 2 == 1) and mode or 0
      elseif preset == 3 then m = ((i - 1) % n == 0) and mode or 0
      elseif preset == 4 then m = (r < chance) and mode or 0
      elseif preset == 5 then m = (i % 2 == 1) and 3 or 4
      else m = (r < 0.5) and 3 or 4 end
      local tk = reaper.GetActiveTake(it)
      if mode == 5 then
        local v = math.abs(reaper.GetMediaItemTakeInfo_Value(tk, 'D_VOL'))
        reaper.SetMediaItemTakeInfo_Value(tk, 'D_VOL', (m == 5) and -v or v)
      else
        reaper.SetMediaItemTakeInfo_Value(tk, 'I_CHANMODE', m)
      end
    end
  end
end

-- [ReaStack] Position (28 Dec 2026, his idea): parallel items (layers on several tracks) each move a little, earlier or
-- later, by their own random amount; New seed gives new positions. Timing: the largest move, as % of one beat at the
-- tempo where the item is (2% at 120 BPM = 10 ms). Keep the top track fixed: the items on the highest selected track stay,
-- so the other layers move around it. Items move whole (audio and MIDI). One draw per item always: the same seed, the
-- same positions. Command: pos <timing %> <keep top 0|1>
function position_shape(pct, keep)
  pct = math.max(0, math.min(100, tonumber(pct) or 2)) / 100
  keep = (tonumber(keep) or 1) == 1
  if pct <= 0 then return end
  local items = get_selected_items()
  if #items == 0 then return end
  local top
  if keep then
    for _, it in ipairs(items) do
      local tn = reaper.GetMediaTrackInfo_Value(reaper.GetMediaItem_Track(it), 'IP_TRACKNUMBER')
      if not top or tn < top then top = tn end
    end
  end
  local list = {}
  for _, it in ipairs(items) do
    list[#list + 1] = { it = it, pos = reaper.GetMediaItemInfo_Value(it, 'D_POSITION'),
      tn = reaper.GetMediaTrackInfo_Value(reaper.GetMediaItem_Track(it), 'IP_TRACKNUMBER') }
  end
  table.sort(list, function(a, b) if a.tn ~= b.tn then return a.tn < b.tn end return a.pos < b.pos end)
  for _, e in ipairs(list) do
    local r = math.random() * 2 - 1
    if not (keep and e.tn == top) then
      local bpm = reaper.TimeMap_GetDividedBpmAtTime(e.pos)
      if not bpm or bpm <= 0 then bpm = reaper.Master_GetTempo() end
      reaper.SetMediaItemInfo_Value(e.it, 'D_POSITION', math.max(0, e.pos + r * pct * 60 / bpm))
    end
  end
end

-- [ReaStack] Snap to a scale (28 Dec 2026): notes (MIDI) or take pitches (audio) move to the nearest note of a 12-tone
-- scale in a key (microtonal tuning is ReaMicro's job: snap here, retune there). Scales: see SNP_SCALES; 0 = Custom
-- (semitones above the key, typed). Direction: 1 Nearest (a tie goes down), 2 Up, 3 Down. Amount: the chance that a note
-- snaps (the seed); presets 1 Even, 2 Rising, 3 Falling, 4 Curve (the curve times the Amount). Avoid doubles: in a chord,
-- a note that would land on a pitch another note already has goes the other way. Item: the course runs over each MIDI
-- item. Whole: over all selected items of a track. Audio: the pitch is the Audio note (the note the sample sounds at
-- pitch 0) plus the take pitch; cents are snapped too. Audio items always follow the course over the selection.
-- Command: snp <whole 0|1> <preset> <amount %> <key 0-11> <scale> <direction> <avoid 0|1> <audio note 0-11> <custom> <curve>
SNP_SCALES = {
  { 'Major', {0, 2, 4, 5, 7, 9, 11} }, { 'Natural minor', {0, 2, 3, 5, 7, 8, 10} },
  { 'Harmonic minor', {0, 2, 3, 5, 7, 8, 11} }, { 'Melodic minor', {0, 2, 3, 5, 7, 9, 11} },
  { 'Dorian', {0, 2, 3, 5, 7, 9, 10} }, { 'Phrygian', {0, 1, 3, 5, 7, 8, 10} }, { 'Lydian', {0, 2, 4, 6, 7, 9, 11} },
  { 'Mixolydian', {0, 2, 4, 5, 7, 9, 10} }, { 'Locrian', {0, 1, 3, 5, 6, 8, 10} },
  { 'Major pentatonic', {0, 2, 4, 7, 9} }, { 'Minor pentatonic', {0, 3, 5, 7, 10} }, { 'Blues', {0, 3, 5, 6, 7, 10} },
  { 'Whole tone', {0, 2, 4, 6, 8, 10} }, { 'Diminished (half-whole)', {0, 1, 3, 4, 6, 7, 9, 10} },
}

local function snp_target(p, key, set, dir, avoid_set)
  -- p: a pitch (may have cents); set: the pitch classes of the scale; returns the scale pitch chosen
  local function pick(avoid)
    local best, bd
    for q = math.floor(p) - 12, math.ceil(p) + 12 do
      if set[(q - key) % 12] and not (avoid and avoid[q]) then
        local ok = (dir == 2 and q >= p - 1e-9) or (dir == 3 and q <= p + 1e-9) or (dir ~= 2 and dir ~= 3)
        if ok then
          local d = math.abs(q - p)
          if not bd or d < bd - 1e-9 then best, bd = q, d end -- q rises, so on a tie the lower one stays
        end
      end
    end
    return best
  end
  return pick(avoid_set) or pick(nil)
end

function snap_scale(whole, preset, amount, key, scale, dir, avoid, anote, custom, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  amount = math.max(0, math.min(100, tonumber(amount) or 100)) / 100
  key = math.floor(tonumber(key) or 0) % 12
  scale = math.floor(tonumber(scale) or 1)
  dir = math.floor(tonumber(dir) or 1)
  avoid = (tonumber(avoid) or 1) == 1
  anote = math.floor(tonumber(anote) or 0) % 12
  local steps
  if scale == 0 then
    steps = {}
    for v in tostring(custom or ''):gmatch('%-?%d+') do steps[#steps + 1] = tonumber(v) % 12 end
  else
    steps = SNP_SCALES[scale] and SNP_SCALES[scale][2]
  end
  if not steps or #steps == 0 then return end
  local set = {}
  for _, s in ipairs(steps) do set[s % 12] = true end
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or amount <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local audio = {}
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        local ip = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local il = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, _, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, p = pitch, t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp) }
        end
        table.sort(notes, function(a, b) if a.t ~= b.t then return a.t < b.t end return a.p < b.p end)
        local chord_t, taken = nil, {}
        for _, nt in ipairs(notes) do
          local r = math.random() -- one draw per note always: the same seed, the same notes
          if not chord_t or nt.t - chord_t > 0.02 then chord_t = nt.t; taken = {} end
          local x = whole and (nt.t - s) / span or (nt.t - ip) / il
          local np = nt.p
          if r < amount * amt(x) then
            np = snp_target(nt.p, key, set, dir, avoid and taken or nil) or nt.p
            np = math.max(0, math.min(127, np))
          end
          taken[np] = true
          if np ~= nt.p then reaper.MIDI_SetNote(mt, nt.k, nil, nil, nil, nil, nil, np, nil, true) end
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        audio[#audio + 1] = it
      end
    end
    for _, it in ipairs(audio) do
      local r = math.random()
      local tk = reaper.GetActiveTake(it)
      local x = (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span
      if r < amount * amt(x) then
        local cur = reaper.GetMediaItemTakeInfo_Value(tk, 'D_PITCH')
        local tgt = snp_target(60 + anote + cur, key, set, dir, nil)
        if tgt then reaper.SetMediaItemTakeInfo_Value(tk, 'D_PITCH', tgt - 60 - anote) end
      end
    end
  end
end

-- [ReaStack] Crossfade in beats (28 Dec 2026, his wish: work with the BPM): replaces xfd in the GUI (xfd stays for saved
-- stacks). Length: Unit 1 = % of one beat (1-200), Unit 2 = a note value (XFB_NOTES, in beats), at the tempo where the join
-- is. Items join when they touch, overlap, or have a gap no larger than the crossfade length there.
-- Place: 1 After the join (the first item runs on into the next; the next attack is faded in), 2 Before the join (the next
-- item starts earlier by the length, reaching back into its source, so the crossfade is over when its attack lands; only
-- as far as the source has audio before the item, the rest goes after), 3 Centered (half before, half after).
-- Presets (the length over the passage): 1 Even, 2 Rising, 3 Falling, 4 Curve. Item: the course runs over each track's
-- selection. Whole: once over the whole selection, across tracks. No gaps are closed. MIDI items are left alone.
-- Command: xfb <whole 0|1> <preset> <unit> <pct> <note idx> <place> <fade shape> <curve>
XFB_NOTES = { {'1/64', 1/16}, {'1/32', 1/8}, {'1/16', 1/4}, {'1/8', 1/2}, {'1/4', 1}, {'1/2', 2},
              {'1/32T', 1/12}, {'1/16T', 1/6}, {'1/8T', 1/3}, {'1/4T', 2/3} }
function crossfade_beat(whole, preset, unit, pct, note, place, fshape, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  unit = math.floor(tonumber(unit) or 1)
  pct = math.max(0, math.min(200, tonumber(pct) or 10))
  note = math.floor(tonumber(note) or 2)
  place = math.floor(tonumber(place) or 1)
  fshape = math.max(0, math.min(4, math.floor(tonumber(fshape) or 0)))
  local beats = (unit == 2) and (XFB_NOTES[note] and XFB_NOTES[note][2] or 1/8) or pct / 100
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or beats <= 0 then return end
  local function beat(t)
    local bpm = reaper.TimeMap_GetDividedBpmAtTime(t)
    if not bpm or bpm <= 0 then bpm = reaper.Master_GetTempo() end
    return 60 / bpm
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  local gs, ge = math.huge, -math.huge -- the span of the whole selection (Whole)
  local tracks = {}
  for _, tr in ipairs(order) do
    local its = {}
    for _, it in ipairs(by[tr]) do if not midi_take(it) and reaper.GetActiveTake(it) then its[#its + 1] = it end end
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    if #its >= 1 then
      local s, e = vol_span(its)
      gs, ge = math.min(gs, s), math.max(ge, e)
      tracks[#tracks + 1] = { its = its, s = s, e = e }
    end
  end
  local share = (place == 2) and 1 or (place == 3) and 0.5 or 0
  for _, T in ipairs(tracks) do
    local its = T.its
    local s, span = whole and gs or T.s, math.max((whole and ge or T.e) - (whole and gs or T.s), 1e-9)
    for i = 1, #its - 1 do
      local a, b = its[i], its[i + 1]
      local ap = reaper.GetMediaItemInfo_Value(a, 'D_POSITION')
      local ae = ap + reaper.GetMediaItemInfo_Value(a, 'D_LENGTH')
      local bp = reaper.GetMediaItemInfo_Value(b, 'D_POSITION')
      local len = beats * beat(bp) * math.max(0, math.min(1, fn((bp - s) / span) or 0))
      local gap = bp - ae
      if len > 0 and gap <= math.max(len, 0.001) then
        local btk = reaper.GetActiveTake(b)
        local rate = reaper.GetMediaItemTakeInfo_Value(btk, 'D_PLAYRATE'); if rate <= 0 then rate = 1 end
        local offs = reaper.GetMediaItemTakeInfo_Value(btk, 'D_STARTOFFS')
        local before = math.min(len * share, math.max(0, offs / rate)) -- only as far as the source has audio before b
        local after = len - before
        if before > 0 then
          reaper.SetMediaItemInfo_Value(b, 'D_POSITION', bp - before)
          reaper.SetMediaItemInfo_Value(b, 'D_LENGTH', reaper.GetMediaItemInfo_Value(b, 'D_LENGTH') + before)
          reaper.SetMediaItemTakeInfo_Value(btk, 'D_STARTOFFS', offs - before * rate)
        end
        local nbp = bp - before
        local aend = math.max(ae, bp + after)
        if aend > ae then reaper.SetMediaItemInfo_Value(a, 'D_LENGTH', aend - ap) end
        local over = aend - nbp
        set_fade(a, true, over, fshape)
        set_fade(b, false, over, fshape)
      end
    end
  end
end

-- [ReaStack] Mute by chance (28 Dec 2026, his idea of 26 Dec: a ReaCat shape decides which items are muted; his choice:
-- the curve is the chance, the seed picks). Like Thin out, but nothing is deleted: muted notes and items stay visible.
-- Presets: 1 Even, 2 Rising, 3 Falling, 4 Curve (the curve times the Chance). Keep first: the first note or item is never
-- muted. Chords together: notes that start together are muted together. MIDI: 1 the notes inside (muted notes),
-- 2 the MIDI items themselves. Item: the course over each MIDI item (notes); Whole: over all selected items of a track.
-- Audio items (and MIDI items in mode 2) always follow the course over their track's selection.
-- Command: mtc <whole 0|1> <preset> <chance 0-100> <keep 0|1> <chords 0|1> <midi 1|2> <curve>
function mute_chance(whole, preset, chance, keep, chords, midi, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  chance = math.max(0, math.min(100, tonumber(chance) or 30)) / 100
  keep, chords = (tonumber(keep) or 1) == 1, (tonumber(chords) or 1) == 1
  local notes_mode = math.floor(tonumber(midi) or 1) ~= 2
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or chance <= 0 then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local whole_items, first_midi_done = {}, false
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt and notes_mode then
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        local _, n = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, n - 1 do
          local _, _, muted, sp, _, _, pitch = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, p = pitch, m = muted }
        end
        table.sort(notes, function(a, b) if a.sp ~= b.sp then return a.sp < b.sp end return a.p < b.p end)
        local first_sp = notes[1] and notes[1].sp
        local protect = keep and (not whole or not first_midi_done)
        if notes[1] then first_midi_done = true end
        local last_sp, last_d = nil, nil
        for _, nt in ipairs(notes) do
          local d
          if chords and last_sp == nt.sp then d = last_d
          else
            local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, nt.sp)
            local x = whole and (t - s) / span or (t - p) / l
            d = math.random() < chance * amt(x)
          end
          last_sp, last_d = nt.sp, d
          if d and not nt.m and not (protect and nt.sp == first_sp) then
            reaper.MIDI_SetNote(mt, nt.k, nil, true, nil, nil, nil, nil, nil, true)
          end
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        whole_items[#whole_items + 1] = it
      end
    end
    for i, it in ipairs(whole_items) do
      local x = (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span
      local d = math.random() < chance * amt(x)
      if d and not (keep and i == 1) then reaper.SetMediaItemInfo_Value(it, 'B_MUTE', 1) end
    end
  end
  reaper.UpdateArrange()
end

-- [ReaStack] Reverse with Item / Whole (28 Dec 2026): audio and MIDI alike (audio: the take plays backwards; MIDI: the
-- notes and controllers mirrored, both through reverse()). Which items are reversed: presets 1 Even, 2 Rising, 3 Falling,
-- 4 Curve (the curve times the Chance, the seed picks), 5 Every second. Item: each chosen item is reversed where it is;
-- the course runs over each track's selection. Whole: the whole selection is mirrored in time as one block, across tracks
-- (the last item comes first, layers stay together); the chosen items are reversed too, so with Even 100% the passage
-- plays backwards and with Chance 0 only the order of the items is turned around.
-- Command: rvs <whole 0|1> <preset> <chance 0-100> <curve>
function reverse_shape(whole, preset, chance, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  chance = math.max(0, math.min(100, tonumber(chance) or 100)) / 100
  local fn = (preset == 1 or preset == 5) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn then return end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  local gs, ge = vol_span(items)
  local chosen = {}
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    if whole then s, e = gs, ge end
    local span = math.max(e - s, 1e-9)
    for i, it in ipairs(its) do
      local d
      if preset == 5 then d = (i % 2 == 0)
      else
        local x = math.max(0, math.min(1, (reaper.GetMediaItemInfo_Value(it, 'D_POSITION') - s) / span))
        local a = math.max(0, math.min(1, fn(x) or 0)) * chance
        d = a >= 1 or (a > 0 and math.random() < a)
      end
      if d then chosen[#chosen + 1] = it end
    end
  end
  if whole then
    for _, it in ipairs(items) do
      local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(it, 'D_LENGTH')
      reaper.SetMediaItemInfo_Value(it, 'D_POSITION', gs + ge - (p + l))
    end
  end
  if #chosen > 0 then
    reaper.SelectAllMediaItems(0, false)
    for _, it in ipairs(chosen) do reaper.SetMediaItemSelected(it, true) end
    reverse()
    reaper.SelectAllMediaItems(0, false)
    for _, it in ipairs(items) do reaper.SetMediaItemSelected(it, true) end
  end
  reaper.UpdateArrange()
end

-- [ReaStack] Accent with Item / Whole (28 Dec 2026): some notes or items louder, the others a little softer.
-- Pattern: 1 Downbeats (beat 1 of each bar), 2 Beats, 3 Off-beats (the "and" between beats), 4 Every N (from Start),
-- 5 Typed (x = accent, . = softer, - = as it is; repeats), 6 Random (Chance, the seed). Beat patterns look at the project
-- grid with a small tolerance (0.08 beat), so slightly humanized notes still count. Notes that start together (a chord)
-- count as one place. Up: 0-100% = up to +12 dB (audio items) or +64 velocity (MIDI); Down: the others, up to -12 dB /
-- -64 velocity. Presets: 1 Even, 2 Rising, 3 Falling, 4 Curve: the strength over the passage.
-- Item: counted and coursed over each MIDI item; Whole: over all selected items of a track. Audio items always over their
-- track's selection.
-- Command: acc <whole> <preset> <pattern> <n> <start> <chance> <up> <down> <typed> <curve>
function accent_shape(whole, preset, pattern, n, start, chance, up, down, typed, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  pattern = math.floor(tonumber(pattern) or 1)
  n = math.max(1, math.floor(tonumber(n) or 4))
  start = math.max(1, math.min(n, math.floor(tonumber(start) or 1)))
  chance = math.max(0, math.min(100, tonumber(chance) or 30)) / 100
  up = math.max(0, math.min(100, tonumber(up) or 50)) / 100
  down = math.max(0, math.min(100, tonumber(down) or 20)) / 100
  local tp = {}
  for ch in tostring(typed or ''):gmatch('[xX%.%-]') do tp[#tp + 1] = (ch == 'x' or ch == 'X') and 1 or (ch == '.') and -1 or 0 end
  if pattern == 5 and #tp == 0 then return end
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn or (up <= 0 and down <= 0) then return end
  local function amt(x) return math.max(0, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local TOL = 0.08
  local function near(f, target) local d = math.abs(f - target); return d <= TOL or math.abs(d - 1) <= TOL end
  -- which: 1 accent, -1 softer, 0 as it is; idx counts from 1
  local function which(t, idx)
    if pattern <= 3 then
      local bim, _, cml = reaper.TimeMap2_timeToBeats(0, t)
      local fr = bim - math.floor(bim)
      local on
      if pattern == 1 then on = bim <= TOL or (cml and cml - bim <= TOL)
      elseif pattern == 2 then on = near(fr, 0)
      else on = near(fr, 0.5) end
      return on and 1 or -1
    elseif pattern == 4 then return ((idx - start) % n == 0) and 1 or -1
    elseif pattern == 5 then return tp[(idx - 1) % #tp + 1]
    else return (math.random() < chance) and 1 or -1 end
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    table.sort(its, function(a, b) return reaper.GetMediaItemInfo_Value(a, 'D_POSITION') < reaper.GetMediaItemInfo_Value(b, 'D_POSITION') end)
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    local midx, aidx = 0, 0 -- the note-place count (Whole: over the track) and the audio item count
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      if mt then
        local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local l = math.max(reaper.GetMediaItemInfo_Value(it, 'D_LENGTH'), 1e-9)
        if not whole then midx = 0 end
        local _, cnt = reaper.MIDI_CountEvts(mt)
        local notes = {}
        for k = 0, cnt - 1 do
          local _, _, _, sp, _, _, pitch, vel = reaper.MIDI_GetNote(mt, k)
          notes[#notes + 1] = { k = k, sp = sp, p = pitch, v = vel }
        end
        table.sort(notes, function(a, b) if a.sp ~= b.sp then return a.sp < b.sp end return a.p < b.p end)
        local last_sp, w = nil, 0
        for _, nt in ipairs(notes) do
          local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, nt.sp)
          if nt.sp ~= last_sp then midx = midx + 1; w = which(t, midx) end
          last_sp = nt.sp
          if w ~= 0 then
            local a = amt(whole and (t - s) / span or (t - p) / l)
            local dv = (w == 1) and up * 64 * a or -down * 64 * a
            local nv = math.max(1, math.min(127, math.floor(nt.v + dv + 0.5)))
            if nv ~= nt.v then reaper.MIDI_SetNote(mt, nt.k, nil, nil, nil, nil, nil, nil, nv, true) end
          end
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        aidx = aidx + 1
        local t = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
        local w = which(t, aidx)
        if w ~= 0 then
          local a = amt((t - s) / span)
          local db = (w == 1) and up * 12 * a or -down * 12 * a
          reaper.SetMediaItemInfo_Value(it, 'D_VOL', reaper.GetMediaItemInfo_Value(it, 'D_VOL') * 10 ^ (db / 20))
        end
      end
    end
  end
  reaper.UpdateArrange()
end

-- [ReaStack] Gate with Item / Whole (28 Dec 2026): cuts the tails to a length in beats, so sounds stop on time.
-- Length: Unit 1 = % of a beat (5-400), Unit 2 = a note value (GATE_NOTES), at the tempo where the item or note starts.
-- Only shortens: items and notes that are already shorter stay. Audio items get a fade-out (Release, % of the gate
-- length, with a Fade shape) at the new end; MIDI notes end at the gate length. Presets: 1 Even, 2 Rising, 3 Falling,
-- 4 Curve: the length over the passage (never below 2% of it). Item: the course over each MIDI item; Whole: over all
-- selected items of a track. Audio items always follow the course over their track's selection.
-- Command: gat <whole> <preset> <unit> <pct> <note> <release> <fshape> <curve>
GATE_NOTES = { {'1/64', 1/16}, {'1/32', 1/8}, {'1/16', 1/4}, {'1/8', 1/2}, {'1/4', 1}, {'1/2', 2}, {'1/1', 4},
               {'1/32T', 1/12}, {'1/16T', 1/6}, {'1/8T', 1/3}, {'1/4T', 2/3} }
function gate_shape(whole, preset, unit, pct, note, release, fshape, curve)
  whole = (tonumber(whole) or 0) == 1
  preset = math.floor(tonumber(preset) or 1)
  unit = math.floor(tonumber(unit) or 1)
  pct = math.max(1, math.min(400, tonumber(pct) or 50))
  note = math.floor(tonumber(note) or 4)
  release = math.max(0, math.min(100, tonumber(release) or 10)) / 100
  fshape = math.max(0, math.min(4, math.floor(tonumber(fshape) or 0)))
  local beats = (unit == 2) and (GATE_NOTES[note] and GATE_NOTES[note][2] or 1/2) or pct / 100
  local fn = (preset == 1) and function() return 1 end or (preset == 2) and function(x) return x end
          or (preset == 3) and function(x) return 1 - x end or (preset == 4) and vol_shape_fn(8, curve) or nil
  if not fn then return end
  local function amt(x) return math.max(0.02, math.min(1, fn(math.max(0, math.min(1, x))) or 0)) end
  local function beat(t)
    local bpm = reaper.TimeMap_GetDividedBpmAtTime(t)
    if not bpm or bpm <= 0 then bpm = reaper.Master_GetTempo() end
    return 60 / bpm
  end
  local items = get_selected_items()
  if #items == 0 then return end
  local order, by = vol_items_by_track(items)
  for _, tr in ipairs(order) do
    local its = by[tr]
    local s, e = vol_span(its)
    local span = math.max(e - s, 1e-9)
    for _, it in ipairs(its) do
      local mt = midi_take(it)
      local p = reaper.GetMediaItemInfo_Value(it, 'D_POSITION')
      local l = reaper.GetMediaItemInfo_Value(it, 'D_LENGTH')
      if mt then
        local _, cnt = reaper.MIDI_CountEvts(mt)
        for k = 0, cnt - 1 do
          local _, _, _, sp, ep = reaper.MIDI_GetNote(mt, k)
          local t = reaper.MIDI_GetProjTimeFromPPQPos(mt, sp)
          local x = whole and (t - s) / span or (t - p) / math.max(l, 1e-9)
          local g = beats * beat(t) * amt(x)
          local nep = reaper.MIDI_GetPPQPosFromProjTime(mt, t + g)
          if nep < ep then reaper.MIDI_SetNote(mt, k, nil, nil, nil, math.max(sp + 1, math.floor(nep + 0.5)), nil, nil, nil, true) end
        end
        reaper.MIDI_Sort(mt)
      elseif reaper.GetActiveTake(it) then
        local g = beats * beat(p) * amt((p - s) / span)
        if g < l then
          reaper.SetMediaItemInfo_Value(it, 'D_LENGTH', g)
          local rel = g * release
          set_fade(it, true, rel, fshape)
          local fin = reaper.GetMediaItemInfo_Value(it, 'D_FADEINLEN')
          if fin + rel > g then reaper.SetMediaItemInfo_Value(it, 'D_FADEINLEN', math.max(0, g - rel)) end
        end
      end
    end
  end
  reaper.UpdateArrange()
end
