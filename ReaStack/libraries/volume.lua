-- @noindex
-- [ReaStack] Volume (27 Dec 2026): the control of the Volume modifier (presets, Item / Whole, a curve from ReaCat).
-- The work itself is volume_shape() in functional_console/basic_commands.lua (command "vol").
-- A modifier can be added per Item or over the Whole selection when one of its controls has iw = true; the mode is
-- control.whole. Item headers are dark green, Whole headers dark red.

-- [ReaStack] round sliders (his wish, 27 Dec 2026): every SliderDouble / SliderInt of ReaStack is drawn with round ends and a
-- round grab; other frames (menus, inputs, buttons) stay square. SLIDER_ROUNDING is also used for the thin border around
-- the sliders of the original modifiers (draw_offset_frame in gui/gui.lua).
SLIDER_ROUNDING = 10
do
  local function rounded(fn)
    if type(fn) ~= 'function' then return fn end
    return function(c, ...)
      reaper.ImGui_PushStyleVar(c, reaper.ImGui_StyleVar_FrameRounding(), SLIDER_ROUNDING)
      reaper.ImGui_PushStyleVar(c, reaper.ImGui_StyleVar_GrabRounding(), SLIDER_ROUNDING)
      local r = table.pack(fn(c, ...))
      reaper.ImGui_PopStyleVar(c, 2)
      return table.unpack(r, 1, r.n)
    end
  end
  if not REASTACK_ROUND_SLIDERS then
    REASTACK_ROUND_SLIDERS = true
    reaper.ImGui_SliderDouble = rounded(reaper.ImGui_SliderDouble)
    reaper.ImGui_SliderInt = rounded(reaper.ImGui_SliderInt)
  end
end

VolumeCtl = {}

local NAMES = { 'Flat', 'Fade In', 'Fade Out', 'Swell', 'Ramp up', 'Ramp down', 'Click guard', 'Curve' }
-- Fast = the level changes early, Slow = late (basic_commands.lua maps them to REAPER's shapes, measured 27 Dec 2026)
local FADE_SHAPES = { 'Linear', 'Fast', 'Slow', 'S-curve', 'S-curve (steep)' }
local SAMPLES = 33

-- ReaCat: the catalogue core and the picker, loaded with the native ImGui functions (ReaStack runs under the 0.6 shim,
-- the picker is written for the current API)
local ReaCatRx = (function()
  local src = debug.getinfo(1, 'S').source
  local dir = (src:match('^@(.*)$') or ''):match('^(.*[/\\])') or ''
  local native = setmetatable({}, { __index = function(_, k)
    if type(k) == 'string' and k:sub(1, 6) == 'ImGui_' then return reaper['__' .. k] or reaper[k] end
    return reaper[k]
  end })
  local env = setmetatable({ reaper = native }, { __index = _G })
  local function load_with_env(file)
    local f = io.open(dir .. file, 'r'); if not f then return nil end
    local code = f:read('*a'); f:close()
    local chunk = load(code, '@' .. dir .. file, 't', env)
    if not chunk then return nil end
    local ok, mod = pcall(chunk)
    if ok and type(mod) == 'table' then return mod end
    return nil
  end
  local Cat = load_with_env('ReaCat.lua')
  if not Cat then return nil end
  package.loaded['ReaCat'] = Cat
  local Picker = load_with_env('ReaCatPicker.lua')
  if not Picker then return nil end
  return { Cat = Cat, Picker = Picker, st = Picker.new() }
end)()

function VolumeCtl.pct_default(preset, whole)
  if whole then return 100 end
  if preset == 2 then return 5 elseif preset == 3 then return 10 end
  return 100
end

function VolumeCtl.new_control()
  return { type = 'volume', label = 'Volume', iw = true, whole = false, preset = 1, db = 0, pct = 10, range = 12, fshape = 0,
           curve = nil, curve_name = nil }
end

function VolumeCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(VolumeCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
  ct.pct = VolumeCtl.pct_default(ct.preset, ct.whole)
end

local function num(v, d) v = tonumber(v); if v == nil then return d end return v end

function VolumeCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s %s %d %s', c.cmd or 'vol', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.3f', num(ct.db, 0)), string.format('%.3f', num(ct.pct, 10)), string.format('%.3f', num(ct.range, 12)),
    num(ct.fshape, 0), curve)
end

-- a ReaCat entry (points t, v, shape 0 line / 1 step / 2 S / 3 fast start / 4 fast end / 5 cubic c1 c2) as SAMPLES values 0..1
local function sample_entry(entry)
  local pts = {}
  for _, p in ipairs(entry and entry.points or {}) do
    if p.t and p.v then pts[#pts + 1] = p end
  end
  if #pts < 2 then return nil end
  table.sort(pts, function(a, b) return a.t < b.t end)
  local t0, t1 = pts[1].t, pts[#pts].t
  if t1 <= t0 then return nil end
  local function at(t)
    if t <= pts[1].t then return pts[1].v end
    for i = 1, #pts - 1 do
      local a, b = pts[i], pts[i + 1]
      if t <= b.t then
        local u = (b.t > a.t) and (t - a.t) / (b.t - a.t) or 1
        local sh = a.shape or 0
        if sh == 1 then return a.v end
        if sh == 2 then u = u * u * (3 - 2 * u)
        elseif sh == 3 then u = 1 - (1 - u) * (1 - u)
        elseif sh == 4 then u = u * u
        elseif sh == 5 and a.c1 and a.c2 then
          local w = 1 - u
          return w * w * w * a.v + 3 * w * w * u * a.c1 + 3 * w * u * u * a.c2 + u * u * u * b.v
        end
        return a.v + (b.v - a.v) * u
      end
    end
    return pts[#pts].v
  end
  local out = {}
  for i = 0, SAMPLES - 1 do
    local v = at(t0 + (t1 - t0) * i / (SAMPLES - 1))
    out[#out + 1] = string.format('%.3f', math.max(0, math.min(1, v)))
  end
  return 'c' .. table.concat(out, ':')
end

local function curve_values(ct)
  local v = {}
  if type(ct.curve) == 'string' and ct.curve:sub(1, 1) == 'c' then
    for f in ct.curve:sub(2):gmatch('[^:]+') do v[#v + 1] = tonumber(f) or 0 end
  end
  return v
end

-- the course of the preset as 0..1 over x (for the small picture)
-- the course of a fade from 0 to 1 over u (0..1) for each fade shape; out = a fade-out (read backwards)
local function fade_course(fs, u, out)
  u = math.max(0, math.min(1, u))
  if fs == 1 then if out then return u * u end return 1 - (1 - u) * (1 - u) end   -- Fast: the change comes early
  if fs == 2 then if out then return 1 - (1 - u) * (1 - u) end return u * u end   -- Slow: the change comes late
  if fs == 3 then return u * u * (3 - 2 * u) end
  if fs == 4 then local v = u * u * (3 - 2 * u); return v * v * (3 - 2 * v) end
  return u
end

local function preview_fn(ct)
  if ct.type == 'playrate' then -- the rate over the passage: 1 in the middle, Range at the top (log)
    local p, R = num(ct.preset, 1), math.max(0.25, num(ct.range, 2))
    local function m(e) if R >= 1 then return 0.5 + 0.5 * e else return 0.5 - 0.5 * e end end -- e: exponent 0..1
    if p == 2 then return function(x) return m(x) end end
    if p == 3 then return function(x) return m(1 - x) end end
    if p == 5 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return m(v[#v]) end
      return m(v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)) end end end
    return nil
  end
  if ct.type == 'crossfade' or ct.type == 'randpitch' or ct.type == 'octscatter' or ct.type == 'thinout' or ct.type == 'mutechance' or ct.type == 'reverse' or ct.type == 'accent' or ct.type == 'gate' or ct.type == 'strum' or ct.type == 'snapscale' then -- the crossfade length / the range over the passage
    local p = num(ct.preset, 1)
    if p == 1 then return function() return 1 end end
    if p == 2 then return function(x) return x end end
    if p == 3 then return function(x) return 1 - x end end
    if p == 4 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return v[#v] end
      return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i) end end end
    return nil
  end
  if ct.type == 'notelength' then -- the length in % over the passage (the top is 200%)
    local p = num(ct.preset, 1)
    local lo, hi = num(ct.lo, 25) / 200, num(ct.hi, 100) / 200
    local function m(v) return lo + (hi - lo) * v end
    if p == 1 then local v = num(ct.pct, 50) / 200; return function() return v end end
    if p == 2 then return function(x) return m(x) end end
    if p == 3 then return function(x) return m(1 - x) end end
    if p == 5 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return m(v[#v]) end
      return m(v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)) end end end
    return nil
  end
  if ct.type == 'takeoffset' then -- the offset over the items (0 at the bottom, Range at the top)
    local p = num(ct.preset, 1)
    if p == 2 then return function(x) return x end end
    if p == 3 then return function(x) return 1 - x end end
    if p == 4 then return function(x) local k = math.floor(x * 12 - 1e-9); return (math.sin(k * 12.9898) * 43758.5453) % 1 end end
    if p == 5 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return v[#v] end
      return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i) end end end
    return nil
  end
  if ct.type == 'timewarp' then -- the speed over the passage (high = fast), around the middle by Strength
    local p, st = num(ct.preset, 1), math.max(0, math.min(100, num(ct.strength, 100))) / 100
    local function w(v) return 0.5 + (v - 0.5) * st end
    if p == 1 then return function(x) return w(x) end end
    if p == 2 then return function(x) return w(1 - x) end end
    if p == 3 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return w(v[#v]) end
      return w(v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)) end end end
    return nil
  end
  if ct.type == 'swing' then -- the swing over the passage (0 = straight, top = the full swing)
    local p = num(ct.preset, 1)
    if p == 1 then return function() return 1 end end
    if p == 2 then return function(x) return x end end
    if p == 3 then return function(x) return 1 - x end end
    if p == 4 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return v[#v] end
      return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i) end end end
    return nil
  end
  if ct.type == 'quantize' then -- the strength over the passage
    local p, st = num(ct.preset, 1), math.max(0, math.min(100, num(ct.strength, 100))) / 100
    if p == 1 then return function() return st end end
    if p == 2 then return function(x) return st * x end end
    if p == 3 then return function(x) return st * (1 - x) end end
    if p == 4 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return st * v[#v] end
      return st * (v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)) end end end
    return nil
  end
  if ct.type == 'pan' then -- bottom = left, top = right
    local p, wd = num(ct.preset, 1), math.max(0, math.min(100, num(ct.width, 100))) / 100
    local function w(v) return 0.5 + (v - 0.5) * wd end
    if p == 1 then local v = (num(ct.pan, 0) + 100) / 200; return function() return v end end
    if p == 2 then return function(x) return w(x) end end
    if p == 3 then return function(x) return w(1 - x) end end
    if p == 4 then return function(x) return w((math.floor(x * 8 - 1e-9) % 2 == 0) and 0 or 1) end end
    if p == 5 then return function(x) local k = math.floor(x * 12 - 1e-9); return w((math.sin(k * 12.9898) * 43758.5453) % 1) end end
    if p == 6 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return w(v[#v]) end
      return w(v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)) end end end
    return nil
  end
  if ct.type == 'humanize' then
    local p = num(ct.preset, 1)
    if p == 1 then return function() return 1 end end
    if p == 2 then return function(x) return x end end
    if p == 3 then return function(x) return 1 - x end end
    if p == 4 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return v[#v] end
      return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i) end end end
    return nil
  end
  if ct.type == 'transpose' then
    local p = num(ct.preset, 1)
    if p == 2 then return function(x) return x end end
    if p == 3 then return function(x) return 1 - x end end
    if p == 4 then local v = curve_values(ct); if #v >= 2 then return function(x)
      local f = x * (#v - 1); local i = math.floor(f)
      if i >= #v - 1 then return v[#v] end
      return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i) end end end
    return nil
  end
  local p, pct = num(ct.preset, 1), math.max(0.001, math.min(100, num(ct.pct, 10)) / 100)
  local fs = ct.whole and 0 or num(ct.fshape, 0)
  if p == 2 then return function(x) return fade_course(fs, x / pct, false) end end
  if p == 3 then return function(x) return fade_course(fs, (1 - x) / pct, true) end end
  if p == 4 then return function(x) return math.min(fade_course(fs, x / (pct / 2), false), fade_course(fs, (1 - x) / (pct / 2), true)) end end
  if p == 5 then return function(x) return x end end
  if p == 6 then return function(x) return 1 - x end end
  if p == 8 then
    local v = curve_values(ct)
    if #v >= 2 then
      return function(x)
        local f = x * (#v - 1); local i = math.floor(f)
        if i >= #v - 1 then return v[#v] end
        return v[i + 1] + (v[i + 2] - v[i + 1]) * (f - i)
      end
    end
  end
  return nil
end

local function draw_preview(ct)
  local fn = preview_fn(ct)
  if not fn then return false end
  local w = reaper.ImGui_CalcItemWidth(ctx) -- as wide as the sliders
  local h = 34
  local x0, y0 = reaper.ImGui_GetCursorScreenPos(ctx)
  local dl = reaper.ImGui_GetWindowDrawList(ctx)
  reaper.ImGui_DrawList_AddRectFilled(dl, x0, y0, x0 + w, y0 + h, 0x00000040)
  local col = ct.whole and 0xC0605AFF or 0x6FB09AFF
  local px, py
  local N = 60
  for i = 0, N do
    local x = i / N
    local y = math.max(0, math.min(1, fn(x)))
    local sx, sy = x0 + 2 + x * (w - 4), y0 + h - 2 - y * (h - 4)
    if px then reaper.ImGui_DrawList_AddLine(dl, px, py, sx, sy, col, 1.5) end
    px, py = sx, sy
  end
  reaper.ImGui_Dummy(ctx, w, h)
  return true
end

-- the small picture with Latest and ReaCat... at its right; a curve taken becomes preset curve_preset. Returns true when taken.
local function curve_row(ct, curve_preset)
  local changed = false
  if draw_preview(ct) then reaper.ImGui_SameLine(ctx, 0, 8) end
  if ReaCatRx then
    local taken
    if reaper.ImGui_Button(ctx, 'Latest') then
      local t, why = ReaCatRx.Picker.takeLatest({ kind = 'curve' })
      if t then taken = t else ct.msg = why end
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'ReaCat...') then reaper.ImGui_OpenPopup(ctx, '##rs_reacat') end
    local t2 = ReaCatRx.Picker.popup(ctx, ReaCatRx.st, '##rs_reacat', { kind = 'curve', width = 680, noRange = true })
    if t2 then taken = t2 end
    if taken then
      local s = sample_entry(taken.entry)
      if s then
        ct.curve = s
        ct.curve_name = tostring(taken.entry.name or 'curve')
        ct.preset = curve_preset
        ct.msg = nil
        changed = true
      else
        ct.msg = 'that curve has fewer than 2 points'
      end
    end
    if ct.msg then reaper.ImGui_SameLine(ctx); reaper.ImGui_TextDisabled(ctx, ct.msg) end
  else
    reaper.ImGui_TextDisabled(ctx, 'ReaCat.lua / ReaCatPicker.lua missing')
  end
  return changed
end

function VolumeCtl.draw(c)
  local ct = c.control
  local changed = false
  ct.preset = num(ct.preset, 1)
  local label = NAMES[ct.preset] or 'Flat'
  if ct.preset == 8 and ct.curve_name then label = 'Curve: ' .. ct.curve_name end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', label) then
    for i = 1, #NAMES do
      if i ~= 8 or ct.curve then
        local name = (i == 8 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or NAMES[i]
        if reaper.ImGui_Selectable(ctx, name, i == ct.preset) then
          if ct.preset ~= i then
            ct.preset = i
            ct.pct = VolumeCtl.pct_default(i, ct.whole)
            changed = true
          end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end

  local p = ct.preset
  local rv
  if p == 1 then
    rv, ct.db = reaper.ImGui_SliderDouble(ctx, 'dB', num(ct.db, 0), -24, 24, '%.1f')
    changed = changed or rv
  elseif p >= 2 and p <= 4 then
    rv, ct.pct = reaper.ImGui_SliderDouble(ctx, ct.whole and 'Length (% of span)' or 'Length (% of item)', num(ct.pct, 10), 0, 100, '%.0f')
    changed = changed or rv
    if not ct.whole then
      reaper.ImGui_SetNextItemWidth(ctx, 180)
      if reaper.ImGui_BeginCombo(ctx, 'Fade shape', FADE_SHAPES[num(ct.fshape, 0) + 1] or 'Linear') then
        for i = 1, #FADE_SHAPES do
          if reaper.ImGui_Selectable(ctx, FADE_SHAPES[i], i - 1 == num(ct.fshape, 0)) then ct.fshape = i - 1; changed = true end
        end
        reaper.ImGui_EndCombo(ctx)
      end
    end
  elseif p == 5 or p == 6 then
    rv, ct.range = reaper.ImGui_SliderDouble(ctx, 'Range (dB)', num(ct.range, 12), 0, 24, '%.1f')
    changed = changed or rv
  elseif p == 7 then
    reaper.ImGui_TextDisabled(ctx, '10 ms fade-out on each audio item')
  elseif p == 8 then
    rv, ct.range = reaper.ImGui_SliderDouble(ctx, 'Range (dB)', num(ct.range, 12), -24, 24, '%.1f')
    changed = changed or rv
  end

  -- the picture, with Latest and ReaCat... at its right (a curve from ReaCat: the newest, or pick one)
  if curve_row(ct, 8) then changed = true end
  return changed
end

-- Item / Whole for any modifier
function mod_iw_control(mod)
  for _, c in ipairs(mod and mod.map or {}) do
    if c.type == 'gui' and type(c.control) == 'table' and c.control.iw then return c.control end
  end
  return nil
end

function mod_is_whole(mod)
  local ct = mod_iw_control(mod)
  return ct ~= nil and ct.whole == true
end

function set_mod_whole(mod, whole)
  local ct = mod_iw_control(mod)
  if not ct or ct.whole == whole then return false end
  ct.whole = whole
  if ct.type == 'volume' then ct.pct = VolumeCtl.pct_default(num(ct.preset, 1), whole) end
  return true
end

-- [ReaStack] Transpose (27 Dec 2026): presets Flat, Ramp up, Ramp down, Curve; per Item or Whole (command "trs",
-- transpose_shape() in basic_commands.lua)
TransposeCtl = {}
local T_NAMES = { 'Flat', 'Ramp up', 'Ramp down', 'Curve' }

function TransposeCtl.new_control()
  return { type = 'transpose', label = 'Transpose', iw = true, whole = false, preset = 1, st = 0, range = 12, rate = false, snap = true,
           unit = 0, factor = '3/2', rfactor = '2', curve = nil, curve_name = nil }
end

function TransposeCtl.reset(ct)
  local whole, curve, name, unit = ct.whole, ct.curve, ct.curve_name, ct.unit
  for k, v in pairs(TransposeCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name, ct.unit = whole, curve, name, unit
end

-- a factor typed as a number or a fraction ("1.5", "3/2"); nil when it is not one
function parse_factor(t)
  t = tostring(t or ''):gsub('%s', '')
  local a, b = t:match('^([%d%.]+)/([%d%.]+)$')
  local v = a and (tonumber(a) and tonumber(b) and tonumber(b) ~= 0 and tonumber(a) / tonumber(b)) or tonumber(t)
  if v and v > 0 then return v end
  return nil
end

function TransposeCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  local ratio = num(ct.unit, 0) == 1
  local st = ratio and (parse_factor(ct.factor) or 1) or num(ct.st, 0)
  local range = ratio and (parse_factor(ct.rfactor) or 1) or num(ct.range, 12)
  return string.format('%s %d %d %s %s %d %d %s %d', c.cmd or 'trs', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.6f', st), string.format('%.6f', range), ct.rate and 1 or 0, (ct.snap ~= false) and 1 or 0, curve, ratio and 1 or 0)
end

function TransposeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or T_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Flat') then
    for i = 1, #T_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  -- Semitones or Ratio (a factor that multiplies the frequencies)
  local ratio = num(ct.unit, 0) == 1
  reaper.ImGui_SameLine(ctx, 0, 12)
  if reaper.ImGui_RadioButton(ctx, 'Semitones', not ratio) then ct.unit = 0; ratio = false; changed = true end
  reaper.ImGui_SameLine(ctx)
  if reaper.ImGui_RadioButton(ctx, 'Ratio', ratio) then ct.unit = 1; ratio = true; changed = true end
  local p = ct.preset
  if ratio then
    local key = (p == 1) and 'factor' or 'rfactor'
    reaper.ImGui_SetNextItemWidth(ctx, 120)
    local r, t = reaper.ImGui_InputText(ctx, (p == 1) and 'Factor (1.5 or 3/2)' or 'Range (factor, 2 or 3/2)', tostring(ct[key] or ''))
    if r then ct[key] = t; if parse_factor(t) then changed = true end end
    local f = parse_factor(ct[key])
    reaper.ImGui_SameLine(ctx)
    reaper.ImGui_TextDisabled(ctx, f and string.format('= %+.2f semitones', 12 * math.log(f, 2)) or 'not a factor')
  else
    if p == 1 then
      rv, ct.st = reaper.ImGui_SliderDouble(ctx, 'Semitones', num(ct.st, 0), -24, 24, (ct.snap ~= false) and '%.0f' or '%.2f')
    elseif p == 2 or p == 3 then
      rv, ct.range = reaper.ImGui_SliderDouble(ctx, 'Range (semitones)', num(ct.range, 12), 0, 24, '%.1f')
    else
      rv, ct.range = reaper.ImGui_SliderDouble(ctx, 'Range (semitones)', num(ct.range, 12), -24, 24, '%.1f')
    end
    changed = changed or rv
    local snap = ct.snap ~= false
    rv, snap = reaper.ImGui_Checkbox(ctx, 'Semitones only', snap)
    if rv then ct.snap = snap; changed = true end
  end
  local glide = (not ct.whole) and p ~= 1 -- per Item, ramps and curves glide (take pitch envelope): rate does not apply
  if not glide then
    if not ratio then reaper.ImGui_SameLine(ctx, 0, 12) end
    rv, ct.rate = reaper.ImGui_Checkbox(ctx, 'Rate (pitch and speed)', ct.rate == true)
    changed = changed or rv
  end
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Humanize (27 Dec 2026): random time (% of a beat) and level, repeatable with the seed; presets Even, Rising, Falling, Curve
-- (the curve is the amount); per Item or Whole (command "hum", humanize_shape() in basic_commands.lua)
HumanizeCtl = {}
local H_NAMES = { 'Even', 'Rising', 'Falling', 'Curve' }

function HumanizeCtl.new_control()
  return { type = 'humanize', label = 'Humanize', iw = true, whole = false, preset = 1, pct = 5, db = 2, curve = nil, curve_name = nil }
end

function HumanizeCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(HumanizeCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function HumanizeCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s %s', c.cmd or 'hum', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.3f', num(ct.pct, 5)), string.format('%.3f', num(ct.db, 2)), curve)
end

function HumanizeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or H_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #H_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  -- the milliseconds at the project tempo inside the slider
  local bpm = reaper.Master_GetTempo()
  local fmt = string.format('%%.1f%%%% (%.0f ms at %.0f BPM)', num(ct.pct, 5) / 100 * 60000 / bpm, bpm)
  rv, ct.pct = reaper.ImGui_SliderDouble(ctx, 'Timing (% of a beat)', num(ct.pct, 5), 0, 50, fmt)
  changed = changed or rv
  rv, ct.db = reaper.ImGui_SliderDouble(ctx, 'Level (dB)', num(ct.db, 2), 0, 12, '%.1f')
  changed = changed or rv
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Pan (27 Dec 2026): presets Flat, Left to right, Right to left, Alternate, Random, Curve (0 = left, 1 = right);
-- per Item or Whole (command "pns", pan_shape() in basic_commands.lua); CC10 on MIDI items
PanCtl = {}
local P_NAMES = { 'Flat', 'Left to right', 'Right to left', 'Alternate', 'Random', 'Curve' }

function PanCtl.new_control()
  return { type = 'pan', label = 'Pan', iw = true, whole = false, preset = 1, pan = 0, width = 100, curve = nil, curve_name = nil }
end

function PanCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(PanCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function PanCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s %s', c.cmd or 'pns', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.3f', num(ct.pan, 0)), string.format('%.3f', num(ct.width, 100)), curve)
end

function PanCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 6 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or P_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Flat') then
    for i = 1, #P_NAMES do
      if i ~= 6 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if ct.preset == 1 then
    local v = num(ct.pan, 0)
    local fmt = (v < -0.5) and string.format('%.0f%%%% L', -v) or (v > 0.5) and string.format('%.0f%%%% R', v) or 'Centre'
    rv, ct.pan = reaper.ImGui_SliderDouble(ctx, 'Pan', v, -100, 100, fmt)
  else
    rv, ct.width = reaper.ImGui_SliderDouble(ctx, 'Width', num(ct.width, 100), 0, 100, '%.0f%%')
  end
  changed = changed or rv
  if curve_row(ct, 6) then changed = true end
  return changed
end

-- [ReaStack] Normalize (27 Dec 2026): Peak or RMS to a target; per Item or Whole (all items of a track as one, the levels
-- between them stay). Command "nrm", normalize_shape() in basic_commands.lua. No curve.
NormalizeCtl = {}
local N_NAMES = { 'Peak', 'RMS' }

function NormalizeCtl.new_control()
  return { type = 'normalize', label = 'Normalize', iw = true, whole = false, preset = 1, db = 0, rdb = -18 }
end

function NormalizeCtl.reset(ct)
  local whole = ct.whole
  for k, v in pairs(NormalizeCtl.new_control()) do ct[k] = v end
  ct.whole = whole
end

function NormalizeCtl.build(c)
  local ct = c.control
  local rms = num(ct.preset, 1) == 2
  return string.format('%s %d %d %s', c.cmd or 'nrm', ct.whole and 1 or 0, rms and 2 or 1,
    string.format('%.3f', rms and num(ct.rdb, -18) or num(ct.db, 0)))
end

function NormalizeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', N_NAMES[ct.preset] or 'Peak') then
    for i = 1, #N_NAMES do
      if reaper.ImGui_Selectable(ctx, N_NAMES[i], i == ct.preset) then
        if ct.preset ~= i then ct.preset = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if ct.preset == 2 then
    rv, ct.rdb = reaper.ImGui_SliderDouble(ctx, 'Target RMS (dB)', num(ct.rdb, -18), -40, 0, '%.1f')
  else
    rv, ct.db = reaper.ImGui_SliderDouble(ctx, 'Target peak (dB)', num(ct.db, 0), -24, 0, '%.1f')
  end
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, ct.whole and 'All items of a track as one: the levels between them stay'
                                          or 'Each item on its own')
  return changed
end

-- [ReaStack] Quantize (27 Dec 2026): towards the grid by Strength; presets Even, Rising, Falling, Curve (curve x strength);
-- per Item or Whole (command "qnt", quantize_shape() in basic_commands.lua). The same events as Humanize.
QuantizeCtl = {}
local Q_NAMES = { 'Even', 'Rising', 'Falling', 'Curve' }
local Q_GRIDS = { 'Project grid', '1/2', '1/4', '1/8', '1/16', '1/32', '1/4T', '1/8T', '1/16T' }

function QuantizeCtl.new_control()
  return { type = 'quantize', label = 'Quantize', iw = true, whole = false, preset = 1, grid = 5, strength = 100, curve = nil, curve_name = nil }
end

function QuantizeCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(QuantizeCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function QuantizeCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %d %s %s', c.cmd or 'qnt', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.grid, 5),
    string.format('%.3f', num(ct.strength, 100)), curve)
end

function QuantizeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or Q_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #Q_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  ct.grid = num(ct.grid, 5)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Grid', Q_GRIDS[ct.grid] or '1/16') then
    for i = 1, #Q_GRIDS do
      if reaper.ImGui_Selectable(ctx, Q_GRIDS[i], i == ct.grid) then
        if ct.grid ~= i then ct.grid = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  rv, ct.strength = reaper.ImGui_SliderDouble(ctx, 'Strength', num(ct.strength, 100), 0, 100, '%.0f%%')
  changed = changed or rv
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Swing (27 Dec 2026): the off-beats later (50% straight, 66.7% triplet feel, up to 80%); presets Even, Rising,
-- Falling, Curve; per Item or Whole (command "swg", swing_shape() in basic_commands.lua). The same events as Humanize.
SwingCtl = {}
local S_NAMES = { 'Even', 'Rising', 'Falling', 'Curve' }
local S_GRIDS = { '1/4', '1/8', '1/16', '1/32' }

function SwingCtl.new_control()
  return { type = 'swing', label = 'Swing', iw = true, whole = false, preset = 1, grid = 2, swing = 62, curve = nil, curve_name = nil }
end

function SwingCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(SwingCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function SwingCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %d %s %s', c.cmd or 'swg', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.grid, 2),
    string.format('%.3f', num(ct.swing, 62)), curve)
end

function SwingCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or S_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #S_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  ct.grid = num(ct.grid, 2)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Grid', S_GRIDS[ct.grid] or '1/8') then
    for i = 1, #S_GRIDS do
      if reaper.ImGui_Selectable(ctx, S_GRIDS[i], i == ct.grid) then
        if ct.grid ~= i then ct.grid = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local v = num(ct.swing, 62)
  local hint = (v < 50.5) and ' (straight)' or (math.abs(v - 66.7) < 0.6) and ' (triplet)' or ''
  rv, ct.swing = reaper.ImGui_SliderDouble(ctx, 'Swing', v, 50, 80, '%.1f%%' .. hint)
  changed = changed or rv
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Time warp (27 Dec 2026): Accelerando, Ritardando, or a ReaCat curve as the speed; Strength; per Item (the notes
-- of each MIDI item) or Whole (the items). Command "twp", timewarp_shape() in basic_commands.lua.
TimewarpCtl = {}
local W_NAMES = { 'Accelerando', 'Ritardando', 'Curve' }

function TimewarpCtl.new_control()
  return { type = 'timewarp', label = 'Time warp', iw = true, whole = false, preset = 1, strength = 50, curve = nil, curve_name = nil }
end

function TimewarpCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(TimewarpCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function TimewarpCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s', c.cmd or 'twp', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.3f', num(ct.strength, 50)), curve)
end

function TimewarpCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 3 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or W_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Accelerando') then
    for i = 1, #W_NAMES do
      if i ~= 3 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local st = num(ct.strength, 50)
  local ratio = 4 ^ (st / 100)
  rv, ct.strength = reaper.ImGui_SliderDouble(ctx, 'Strength', st, 0, 100, string.format('%%.0f%%%% (fastest %.1fx the slowest)', ratio))
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, ct.whole and 'The items move; the first and last stay' or 'The notes inside each MIDI item move; the first and last stay')
  if curve_row(ct, 3) then changed = true end
  return changed
end

-- [ReaStack] Take Offset (27 Dec 2026): Flat, Scan forward, Scan back, Random, Curve; per Item (each source on its own) or
-- Whole (command "tof", takeoffset_shape() in basic_commands.lua)
TakeOffsetCtl = {}
local O_NAMES = { 'Flat', 'Scan forward', 'Scan back', 'Random', 'Curve' }

function TakeOffsetCtl.new_control()
  return { type = 'takeoffset', label = 'Take Offset', iw = true, whole = false, preset = 1, ofs = 0, range = 1, curve = nil, curve_name = nil }
end

function TakeOffsetCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(TakeOffsetCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function TakeOffsetCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s %s', c.cmd or 'tof', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.4f', num(ct.ofs, 0)), string.format('%.4f', num(ct.range, 1)), curve)
end

function TakeOffsetCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 5 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or O_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Flat') then
    for i = 1, #O_NAMES do
      if i ~= 5 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if ct.preset == 1 then
    rv, ct.ofs = reaper.ImGui_SliderDouble(ctx, 'Offset (s)', num(ct.ofs, 0), -2, 2, '%.3f')
  else
    rv, ct.range = reaper.ImGui_SliderDouble(ctx, 'Range (s)', num(ct.range, 1), 0, 10, '%.3f')
    if ct.preset ~= 4 then
      reaper.ImGui_TextDisabled(ctx, ct.whole and 'Steps over all selected items of a track' or 'Steps over the items of each source file')
    end
  end
  changed = changed or rv
  if curve_row(ct, 5) then changed = true end
  return changed
end

-- [ReaStack] Note length (27 Dec 2026): Flat, Rising, Falling, Legato, Curve; per Item or Whole (command "nln",
-- notelength_shape() in basic_commands.lua). MIDI notes; audio items as single events.
NoteLengthCtl = {}
local L_NAMES = { 'Flat', 'Rising', 'Falling', 'Legato', 'Curve' }

function NoteLengthCtl.new_control()
  return { type = 'notelength', label = 'Note length', iw = true, whole = false, preset = 1, pct = 50, lpct = 100, lo = 25, hi = 100,
           curve = nil, curve_name = nil }
end

function NoteLengthCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(NoteLengthCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function NoteLengthCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  local p = num(ct.preset, 1)
  local pct = (p == 4) and num(ct.lpct, 100) or num(ct.pct, 50)
  return string.format('%s %d %d %s %s %s %s', c.cmd or 'nln', ct.whole and 1 or 0, p, string.format('%.2f', pct),
    string.format('%.2f', num(ct.lo, 25)), string.format('%.2f', num(ct.hi, 100)), curve)
end

function NoteLengthCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 5 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or L_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Flat') then
    for i = 1, #L_NAMES do
      if i ~= 5 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local p = ct.preset
  if p == 1 then
    rv, ct.pct = reaper.ImGui_SliderDouble(ctx, 'Length', num(ct.pct, 50), 5, 200, '%.0f%%')
    changed = changed or rv
  elseif p == 4 then
    rv, ct.lpct = reaper.ImGui_SliderDouble(ctx, 'Length', num(ct.lpct, 100), 5, 100, '%.0f%% of the gap')
    changed = changed or rv
    reaper.ImGui_TextDisabled(ctx, 'Each note up to the next note; the last stays')
  else
    rv, ct.lo = reaper.ImGui_SliderDouble(ctx, 'Shortest', num(ct.lo, 25), 5, 200, '%.0f%%')
    changed = changed or rv
    rv, ct.hi = reaper.ImGui_SliderDouble(ctx, 'Longest', num(ct.hi, 100), 5, 200, '%.0f%%')
    changed = changed or rv
  end
  if curve_row(ct, 5) then changed = true end
  return changed
end

-- [ReaStack] Invert (27 Dec 2026): the pitches mirrored around the middle, a note, or the first note; per Item or Whole
-- (command "inv", invert_shape() in basic_commands.lua). No curve.
InvertCtl = {}
local I_NAMES = { 'Middle', 'Around a note', 'First note' }
local NOTE_NAMES = { 'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B' }
local function note_name(n) return NOTE_NAMES[n % 12 + 1] .. tostring(math.floor(n / 12) - 1) end

function InvertCtl.new_control()
  return { type = 'invert', label = 'Invert', iw = true, whole = false, preset = 1, note = 60 }
end

function InvertCtl.reset(ct)
  local whole = ct.whole
  for k, v in pairs(InvertCtl.new_control()) do ct[k] = v end
  ct.whole = whole
end

function InvertCtl.build(c)
  local ct = c.control
  return string.format('%s %d %d %d', c.cmd or 'inv', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.note, 60))
end

function InvertCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', I_NAMES[ct.preset] or 'Middle') then
    for i = 1, #I_NAMES do
      if reaper.ImGui_Selectable(ctx, I_NAMES[i], i == ct.preset) then
        if ct.preset ~= i then ct.preset = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if ct.preset == 2 then
    local n = math.floor(num(ct.note, 60))
    rv, n = reaper.ImGui_SliderInt(ctx, 'Note', n, 24, 96, note_name(n) .. ' (' .. n .. ')')
    if rv then ct.note = n; changed = true end
  end
  local where = ct.whole and 'per track' or 'per MIDI item'
  local hint = (ct.preset == 1) and ('Middle of the notes, ' .. where .. ': the range stays')
            or (ct.preset == 3) and ('First note, ' .. where .. ': it stays')
            or 'Audio: around the original pitch'
  reaper.ImGui_TextDisabled(ctx, hint)
  return changed
end

-- [ReaStack] Split with modes (27 Dec 2026): Even, Grid, Transients, Notes, Random; per Item or Whole (command "spm",
-- split_modes() in basic_commands.lua). Replaces Split in the list (the spl command stays for saved stacks).
SplitCtl = {}
local SP_NAMES = { 'Even', 'Grid', 'Transients', 'Notes', 'Random' }
local SP_GRIDS = { 'Project grid', '1/2', '1/4', '1/8', '1/16', '1/32', '1/4T', '1/8T', '1/16T' }

function SplitCtl.new_control()
  return { type = 'splitm', label = 'Split', iw = true, whole = false, preset = 1, times = 2, grid = 5, sens = 50 }
end

function SplitCtl.reset(ct)
  local whole = ct.whole
  for k, v in pairs(SplitCtl.new_control()) do ct[k] = v end
  ct.whole = whole
end

function SplitCtl.build(c)
  local ct = c.control
  return string.format('%s %d %d %d %d %s', c.cmd or 'spm', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.times, 2), num(ct.grid, 5),
    string.format('%.1f', num(ct.sens, 50)))
end

function SplitCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Mode', SP_NAMES[ct.preset] or 'Even') then
    for i = 1, #SP_NAMES do
      if reaper.ImGui_Selectable(ctx, SP_NAMES[i], i == ct.preset) then
        if ct.preset ~= i then ct.preset = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local p = ct.preset
  if p == 1 or p == 5 then
    local n = math.floor(num(ct.times, 2))
    rv, n = reaper.ImGui_SliderInt(ctx, 'Times', n, 1, 16)
    if rv then ct.times = n; changed = true end
    reaper.ImGui_TextDisabled(ctx, ct.whole and 'The passage of each track into equal parts' or 'Each item into equal parts')
    if p == 5 then reaper.ImGui_SameLine(ctx, 0, 0); reaper.ImGui_TextDisabled(ctx, ', at random places (seed)') end
  elseif p == 2 then
    ct.grid = num(ct.grid, 5)
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    if reaper.ImGui_BeginCombo(ctx, 'Grid', SP_GRIDS[ct.grid] or '1/16') then
      for i = 1, #SP_GRIDS do
        if reaper.ImGui_Selectable(ctx, SP_GRIDS[i], i == ct.grid) then
          if ct.grid ~= i then ct.grid = i; changed = true end
        end
      end
      reaper.ImGui_EndCombo(ctx)
    end
    reaper.ImGui_TextDisabled(ctx, ct.whole and 'On the grid lines of the project' or 'Counted from the start of each item')
  elseif p == 3 then
    rv, ct.sens = reaper.ImGui_SliderDouble(ctx, 'Sensitivity', num(ct.sens, 50), 0, 100, '%.0f%%')
    changed = changed or rv
    reaper.ImGui_TextDisabled(ctx, 'Audio: where a sound starts')
  else
    reaper.ImGui_TextDisabled(ctx, 'MIDI: before each note (a chord counts once)')
  end
  return changed
end

-- [ReaStack] Crossfade (27 Dec 2026): Even, Rising, Falling, Curve (the length over the passage); Length, Fade shape; per Item
-- (items that touch) or Whole (every next item, gaps closed). Command "xfd", crossfade_shape() in basic_commands.lua.
XfadeCtl = {}
local X_NAMES = { 'Even', 'Rising', 'Falling', 'Curve' }

function XfadeCtl.new_control()
  -- 28 Dec 2026 (his wish): the length in beats (Unit: % of a beat or a note value), Place (After, Before, Centered);
  -- command xfb. Old saved cards with only ms get the defaults.
  return { type = 'crossfade', label = 'Crossfade', iw = true, whole = false, preset = 1, unit = 1, pct = 10, note = 2,
           place = 1, fshape = 0, curve = nil, curve_name = nil }
end

function XfadeCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(XfadeCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function XfadeCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('xfb %d %d %d %s %d %d %d %s', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.unit, 1),
    string.format('%.1f', num(ct.pct, 10)), num(ct.note, 2), num(ct.place, 1), num(ct.fshape, 0), curve)
end

function XfadeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or X_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #X_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local units = { '% of a beat', 'Note value' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Unit', units[num(ct.unit, 1)] or units[1]) then
    for i = 1, 2 do if reaper.ImGui_Selectable(ctx, units[i], i == num(ct.unit, 1)) then ct.unit = i; changed = true end end
    reaper.ImGui_EndCombo(ctx)
  end
  local bpm = math.max(1, reaper.Master_GetTempo())
  if num(ct.unit, 1) == 1 then
    local v = num(ct.pct, 10)
    local ms = v / 100 * 60 / bpm * 1000
    rv, v = reaper.ImGui_SliderDouble(ctx, 'Length', v, 1, 200, string.format('%%.0f%%%% of a beat  (%.0f ms at %.0f BPM)', ms, bpm))
    if rv then ct.pct = v; changed = true end
  else
    local notes = XFB_NOTES or {}
    local ni = num(ct.note, 2)
    local function lab(i) local n = notes[i]; if not n then return '?' end
      return string.format('%s  (%.0f ms at %.0f BPM)', n[1], n[2] * 60 / bpm * 1000, bpm) end
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    if reaper.ImGui_BeginCombo(ctx, 'Length', lab(ni)) then
      for i = 1, #notes do if reaper.ImGui_Selectable(ctx, lab(i), i == ni) then ct.note = i; changed = true end end
      reaper.ImGui_EndCombo(ctx)
    end
  end
  local places = { 'After the join', 'Before the join', 'Centered' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Place', places[num(ct.place, 1)] or places[1]) then
    for i = 1, 3 do if reaper.ImGui_Selectable(ctx, places[i], i == num(ct.place, 1)) then ct.place = i; changed = true end end
    reaper.ImGui_EndCombo(ctx)
  end
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Before the join keeps the next attack on the beat, at full strength\n(where the next item has audio before its start)') end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Fade shape', FADE_SHAPES[num(ct.fshape, 0) + 1] or 'Linear') then
    for i = 1, #FADE_SHAPES do
      if reaper.ImGui_Selectable(ctx, FADE_SHAPES[i], i - 1 == num(ct.fshape, 0)) then ct.fshape = i - 1; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_TextDisabled(ctx, 'Joins items that touch or have a gap up to the length')
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Random pitch (27 Dec 2026): Even, Rising, Falling, Curve (the Range over the passage); Range, Direction,
-- Snap (audio: whole semitones or cents), Chords together; per Item or Whole. Command "prn", random_pitch() in basic_commands.lua.
RandPitchCtl = {}
local RP_NAMES = { 'Even', 'Rising', 'Falling', 'Curve' }
local RP_DIRS = { 'Up and down', 'Up only', 'Down only' }

function RandPitchCtl.new_control()
  return { type = 'randpitch', label = 'Random pitch', iw = true, whole = false, preset = 1, range = 7, dir = 1, snap = true, chords = true, curve = nil, curve_name = nil }
end

function RandPitchCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(RandPitchCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function RandPitchCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %d %d %d %d %s', c.cmd or 'prn', ct.whole and 1 or 0, num(ct.preset, 1), math.floor(num(ct.range, 7)),
    num(ct.dir, 1), (ct.snap == false) and 0 or 1, (ct.chords == false) and 0 or 1, curve)
end

function RandPitchCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or RP_NAMES[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #RP_NAMES do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local r = math.floor(num(ct.range, 7))
  rv, r = reaper.ImGui_SliderInt(ctx, 'Range (semitones)', r, 1, 24, '%d')
  if rv then ct.range = r; changed = true end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Direction', RP_DIRS[num(ct.dir, 1)] or RP_DIRS[1]) then
    for i = 1, #RP_DIRS do
      if reaper.ImGui_Selectable(ctx, RP_DIRS[i], i == num(ct.dir, 1)) then ct.dir = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  rv, ct.chords = reaper.ImGui_Checkbox(ctx, 'Chords together', ct.chords ~= false)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 16)
  rv, ct.snap = reaper.ImGui_Checkbox(ctx, 'Audio: whole semitones', ct.snap ~= false)
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, 'New seed: other pitches')
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Octave scatter (27 Dec 2026): Even, Rising, Falling, Curve (the Chance over the passage); Chance, Octaves,
-- Direction, Chords together; per Item or Whole. Command "osc", octave_scatter() in basic_commands.lua.
OctScatterCtl = {}

function OctScatterCtl.new_control()
  return { type = 'octscatter', label = 'Octave scatter', iw = true, whole = false, preset = 1, chance = 50, octs = 1, dir = 1, chords = true, curve = nil, curve_name = nil }
end

function OctScatterCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(OctScatterCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function OctScatterCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %d %d %d %d %s', c.cmd or 'osc', ct.whole and 1 or 0, num(ct.preset, 1), math.floor(num(ct.chance, 50)),
    math.floor(num(ct.octs, 1)), num(ct.dir, 1), (ct.chords == false) and 0 or 1, curve)
end

function OctScatterCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local dirs = { 'Up and down', 'Up only', 'Down only' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local ch = math.floor(num(ct.chance, 50))
  rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
  if rv then ct.chance = ch; changed = true end
  local onames = { '1 octave', 'Up to 2 octaves', 'Up to 3 octaves' }
  local o = math.max(1, math.min(3, math.floor(num(ct.octs, 1))))
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Octaves', onames[o]) then -- a combo: a slider of 1 to 3 gets a very wide handle
    for i = 1, 3 do
      if reaper.ImGui_Selectable(ctx, onames[i], i == o) then ct.octs = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Direction', dirs[num(ct.dir, 1)] or dirs[1]) then
    for i = 1, #dirs do
      if reaper.ImGui_Selectable(ctx, dirs[i], i == num(ct.dir, 1)) then ct.dir = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  rv, ct.chords = reaper.ImGui_Checkbox(ctx, 'Chords together', ct.chords ~= false)
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, 'Whole octaves: the note names stay')
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Thin out (27 Dec 2026): Even, Rising, Falling, Curve (the Chance over the passage); Chance, Keep first,
-- Chords together; per Item or Whole. Command "thn", thin_out() in basic_commands.lua.
ThinOutCtl = {}

function ThinOutCtl.new_control()
  return { type = 'thinout', label = 'Thin out', iw = true, whole = false, preset = 1, chance = 30, keep = true, chords = true, curve = nil, curve_name = nil }
end

function ThinOutCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(ThinOutCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function ThinOutCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %d %d %d %s', c.cmd or 'thn', ct.whole and 1 or 0, num(ct.preset, 1), math.floor(num(ct.chance, 30)),
    (ct.keep == false) and 0 or 1, (ct.chords == false) and 0 or 1, curve)
end

function ThinOutCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local ch = math.floor(num(ct.chance, 30))
  rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
  if rv then ct.chance = ch; changed = true end
  rv, ct.keep = reaper.ImGui_Checkbox(ctx, 'Keep first', ct.keep ~= false)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 16)
  rv, ct.chords = reaper.ImGui_Checkbox(ctx, 'Chords together', ct.chords ~= false)
  changed = changed or rv
  local hint = (ct.preset == 2) and 'Sparser towards the end' or (ct.preset == 3) and 'Sparse at the start, full at the end'
            or 'Deletes notes or items; new seed: other holes'
  reaper.ImGui_TextDisabled(ctx, hint)
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Mute by chance (28 Dec 2026, his choice: the curve is the chance): Even, Rising, Falling, Curve; Chance,
-- Keep first, Chords together, MIDI (Notes / Items); per Item or Whole. Command "mtc", mute_chance() in basic_commands.lua.
MuteCtl = {}

function MuteCtl.new_control()
  return { type = 'mutechance', label = 'Mute', iw = true, whole = false, preset = 1, chance = 30, keep = true, chords = true, midi = 1, curve = nil, curve_name = nil }
end

function MuteCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(MuteCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function MuteCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('mtc %d %d %d %d %d %d %s', ct.whole and 1 or 0, num(ct.preset, 1), math.floor(num(ct.chance, 30)),
    (ct.keep == false) and 0 or 1, (ct.chords == false) and 0 or 1, num(ct.midi, 1), curve)
end

function MuteCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local ch = math.floor(num(ct.chance, 30))
  rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
  if rv then ct.chance = ch; changed = true end
  local modes = { 'Notes', 'Items' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'MIDI', modes[num(ct.midi, 1)] or modes[1]) then
    for i = 1, 2 do if reaper.ImGui_Selectable(ctx, modes[i], i == num(ct.midi, 1)) then ct.midi = i; changed = true end end
    reaper.ImGui_EndCombo(ctx)
  end
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Notes: notes inside MIDI items are muted\nItems: whole MIDI items are muted, as audio items are') end
  rv, ct.keep = reaper.ImGui_Checkbox(ctx, 'Keep first', ct.keep ~= false)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 16)
  rv, ct.chords = reaper.ImGui_Checkbox(ctx, 'Chords together', ct.chords ~= false)
  changed = changed or rv
  local hint = (ct.preset == 2) and 'More muted towards the end' or (ct.preset == 3) and 'More muted at the start'
            or 'Mutes notes or items; new seed: others'
  reaper.ImGui_TextDisabled(ctx, hint)
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Reverse with Item / Whole (28 Dec 2026): which items are reversed (Even, Rising, Falling, Curve: the chance,
-- the seed picks; Every second); Whole mirrors the whole selection in time. Command "rvs", reverse_shape() in basic_commands.lua.
ReverseCtl = {}

function ReverseCtl.new_control()
  return { type = 'reverse', label = 'Reverse', iw = true, whole = false, preset = 1, chance = 100, curve = nil, curve_name = nil }
end

function ReverseCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(ReverseCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function ReverseCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('rvs %d %d %d %s', ct.whole and 1 or 0, num(ct.preset, 1), math.floor(num(ct.chance, 100)), curve)
end

function ReverseCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve', 'Every second' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if ct.preset ~= 5 then
    local ch = math.floor(num(ct.chance, 100))
    rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
    if rv then ct.chance = ch; changed = true end
  end
  local hint
  if ct.whole then
    hint = (ct.preset ~= 5 and num(ct.chance, 100) == 0) and 'Only the order of the items is turned around'
        or 'The whole selection mirrored in time'
  else
    hint = (ct.preset == 5) and 'The 2nd, 4th ... item of each track' or 'Each chosen item plays backwards'
  end
  reaper.ImGui_TextDisabled(ctx, hint)
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Accent with Item / Whole (28 Dec 2026): Pattern (Downbeats, Beats, Off-beats, Every N, Typed, Random),
-- Accent and Others softer (% of +-12 dB / +-64 velocity), presets for the strength over the passage.
-- Command "acc", accent_shape() in basic_commands.lua.
AccentCtl = {}
local ACC_PATTERNS = { 'Downbeats', 'Beats', 'Off-beats', 'Every N', 'Typed', 'Random' }

function AccentCtl.new_control()
  return { type = 'accent', label = 'Accent', iw = true, whole = false, preset = 1, pattern = 1, n = 4, start = 1, chance = 30,
           up = 50, down = 20, typed = 'x..x..x.', curve = nil, curve_name = nil }
end

function AccentCtl.reset(ct)
  local whole, curve, name, typed = ct.whole, ct.curve, ct.curve_name, ct.typed
  for k, v in pairs(AccentCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name, ct.typed = whole, curve, name, typed
end

function AccentCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  local typed = tostring(ct.typed or ''):gsub('[^xX%.%-]', '')
  return string.format('acc %d %d %d %d %d %d %d %d %s %s', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.pattern, 1),
    num(ct.n, 4), num(ct.start, 1), math.floor(num(ct.chance, 30)), math.floor(num(ct.up, 50)), math.floor(num(ct.down, 20)),
    typed ~= '' and typed or 'n', curve)
end

function AccentCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local pat = num(ct.pattern, 1)
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Pattern', ACC_PATTERNS[pat] or ACC_PATTERNS[1]) then
    for i = 1, #ACC_PATTERNS do if reaper.ImGui_Selectable(ctx, ACC_PATTERNS[i], i == pat) then ct.pattern = i; changed = true end end
    reaper.ImGui_EndCombo(ctx)
  end
  pat = num(ct.pattern, 1)
  if pat == 4 then
    local n = num(ct.n, 4)
    reaper.ImGui_SetNextItemWidth(ctx, 80)
    if reaper.ImGui_BeginCombo(ctx, 'Every', tostring(n)) then
      for i = 2, 16 do if reaper.ImGui_Selectable(ctx, tostring(i), i == n) then ct.n = i; if num(ct.start, 1) > i then ct.start = 1 end; changed = true end end
      reaper.ImGui_EndCombo(ctx)
    end
    reaper.ImGui_SameLine(ctx, 0, 16)
    local st = math.min(num(ct.start, 1), num(ct.n, 4))
    reaper.ImGui_SetNextItemWidth(ctx, 80)
    if reaper.ImGui_BeginCombo(ctx, 'Starting at', tostring(st)) then
      for i = 1, num(ct.n, 4) do if reaper.ImGui_Selectable(ctx, tostring(i), i == st) then ct.start = i; changed = true end end
      reaper.ImGui_EndCombo(ctx)
    end
  elseif pat == 5 then
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    local t
    rv, t = reaper.ImGui_InputText(ctx, 'x . -', tostring(ct.typed or ''))
    if rv then ct.typed = t; changed = true end
    if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'x = accent, . = softer, - = as it is\nThe pattern repeats over the notes or items') end
  elseif pat == 6 then
    local ch = math.floor(num(ct.chance, 30))
    rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
    if rv then ct.chance = ch; changed = true end
  end
  local u = math.floor(num(ct.up, 50))
  rv, u = reaper.ImGui_SliderInt(ctx, 'Accent', u, 0, 100, string.format('%%d%%%%  (+%.1f dB / +%d vel)', u * 0.12, math.floor(u * 0.64 + 0.5)))
  if rv then ct.up = u; changed = true end
  local d = math.floor(num(ct.down, 20))
  rv, d = reaper.ImGui_SliderInt(ctx, 'Others', d, 0, 100, string.format('%%d%%%%  (-%.1f dB / -%d vel)', d * 0.12, math.floor(d * 0.64 + 0.5)))
  if rv then ct.down = d; changed = true end
  local hint = (pat <= 3) and 'On the project grid; a chord counts as one' or 'Counted over the notes or items; a chord counts as one'
  reaper.ImGui_TextDisabled(ctx, hint)
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Gate with Item / Whole (28 Dec 2026): the tails cut to a length in beats (% of a beat or a note value),
-- Release (a fade-out on audio, % of the gate length) with a Fade shape. Command "gat", gate_shape() in basic_commands.lua.
GateCtl = {}

function GateCtl.new_control()
  return { type = 'gate', label = 'Gate', iw = true, whole = false, preset = 1, unit = 2, pct = 50, note = 4, release = 10,
           fshape = 0, curve = nil, curve_name = nil }
end

function GateCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(GateCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function GateCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('gat %d %d %d %s %d %d %d %s', ct.whole and 1 or 0, num(ct.preset, 1), num(ct.unit, 2),
    string.format('%.1f', num(ct.pct, 50)), num(ct.note, 4), math.floor(num(ct.release, 10)), num(ct.fshape, 0), curve)
end

function GateCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local units = { '% of a beat', 'Note value' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Unit', units[num(ct.unit, 2)] or units[2]) then
    for i = 1, 2 do if reaper.ImGui_Selectable(ctx, units[i], i == num(ct.unit, 2)) then ct.unit = i; changed = true end end
    reaper.ImGui_EndCombo(ctx)
  end
  local bpm = math.max(1, reaper.Master_GetTempo())
  local gl -- the gate length in ms at the project tempo
  if num(ct.unit, 2) == 1 then
    local v = num(ct.pct, 50)
    gl = v / 100 * 60 / bpm * 1000
    rv, v = reaper.ImGui_SliderDouble(ctx, 'Length', v, 5, 400, string.format('%%.0f%%%% of a beat  (%.0f ms at %.0f BPM)', gl, bpm))
    if rv then ct.pct = v; changed = true end
  else
    local notes = GATE_NOTES or {}
    local ni = num(ct.note, 4)
    local function lab(i) local n = notes[i]; if not n then return '?' end
      return string.format('%s  (%.0f ms at %.0f BPM)', n[1], n[2] * 60 / bpm * 1000, bpm) end
    gl = notes[ni] and notes[ni][2] * 60 / bpm * 1000 or 0
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    if reaper.ImGui_BeginCombo(ctx, 'Length', lab(ni)) then
      for i = 1, #notes do if reaper.ImGui_Selectable(ctx, lab(i), i == ni) then ct.note = i; changed = true end end
      reaper.ImGui_EndCombo(ctx)
    end
  end
  local r = math.floor(num(ct.release, 10))
  rv, r = reaper.ImGui_SliderInt(ctx, 'Release', r, 0, 100, string.format('%%d%%%% of the length  (%.0f ms)', gl * r / 100))
  if rv then ct.release = r; changed = true end
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'The fade-out at the new end of audio items\n(MIDI notes simply end)') end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Fade shape', FADE_SHAPES[num(ct.fshape, 0) + 1] or 'Linear') then
    for i = 1, #FADE_SHAPES do
      if reaper.ImGui_Selectable(ctx, FADE_SHAPES[i], i - 1 == num(ct.fshape, 0)) then ct.fshape = i - 1; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_TextDisabled(ctx, 'Only shortens: shorter items and notes stay')
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Random source (27 Dec 2026): a folder of sound files; Order (Random, Shuffle, In order), Start (Keep,
-- Beginning, Random), Subfolders; per Item (each item a file) or Whole (one file per track, read as one passage).
-- Command "rsrc", random_source() in basic_commands.lua; the folder goes as hex (paths have spaces).
RandSourceCtl = {}

function RandSourceCtl.new_control()
  return { type = 'randsource', label = 'Random source', iw = true, whole = false, order = 1, start = 1, sub = false, folder = '' }
end

function RandSourceCtl.reset(ct)
  local whole, folder = ct.whole, ct.folder
  for k, v in pairs(RandSourceCtl.new_control()) do ct[k] = v end
  ct.whole, ct.folder = whole, folder -- the folder stays: Reset is for the settings
end

local function rs_hex(s) return (s:gsub('.', function(ch) return string.format('%02x', ch:byte()) end)) end

function RandSourceCtl.build(c)
  local ct = c.control
  local f = (type(ct.folder) == 'string' and ct.folder ~= '') and rs_hex(ct.folder) or 'n'
  return string.format('%s %d %d %d %d %s', c.cmd or 'rsrc', ct.whole and 1 or 0, num(ct.order, 1), num(ct.start, 1), ct.sub and 1 or 0, f)
end

local function rs_pick_folder(cur)
  if reaper.JS_Dialog_BrowseForFolder then
    local r, d = reaper.JS_Dialog_BrowseForFolder('Random source: a folder of sound files', cur ~= '' and cur or reaper.GetProjectPath(''))
    if r == 1 and d and d ~= '' then return d end
    return nil
  end
  local r, f = reaper.GetUserFileNameForRead(cur, 'Random source: pick any file in the folder', '')
  if r and f then return f:match('^(.*)[/\\]') end
end

function RandSourceCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  if not ct.folder or ct.folder == '' then -- a new card starts with the folder chosen last
    local last = reaper.GetExtState('ReaStack', 'random_source_folder')
    if last ~= '' then ct.folder = last; changed = true end
  end
  if reaper.ImGui_Button(ctx, 'Folder...') then
    local d = rs_pick_folder(ct.folder or '')
    if d then
      ct.folder = d; if rsrc_forget then rsrc_forget() end; changed = true
      reaper.SetExtState('ReaStack', 'random_source_folder', d, true)
    end
  end
  reaper.ImGui_SameLine(ctx)
  if reaper.ImGui_Button(ctx, 'Scan again') then if rsrc_forget then rsrc_forget() end; changed = true end
  reaper.ImGui_SameLine(ctx)
  rv, ct.sub = reaper.ImGui_Checkbox(ctx, 'Subfolders', ct.sub == true)
  changed = changed or rv
  if ct.folder and ct.folder ~= '' then
    local n = rsrc_list and #rsrc_list(ct.folder, ct.sub == true) or 0
    reaper.ImGui_TextDisabled(ctx, (ct.folder:match('([^/\\]+)[/\\]*$') or ct.folder) .. ': ' .. n .. ' sound files')
    if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, ct.folder) end
  else
    reaper.ImGui_TextDisabled(ctx, 'Choose a folder of sound files')
  end
  local orders = { 'Random', 'Shuffle (each once)', 'In order (by name)' }
  local starts = { 'Keep the offset', 'Beginning of the file', 'Random place' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Order', orders[num(ct.order, 1)] or orders[1]) then
    for i = 1, #orders do
      if reaper.ImGui_Selectable(ctx, orders[i], i == num(ct.order, 1)) then ct.order = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Start', starts[num(ct.start, 1)] or starts[1]) then
    for i = 1, #starts do
      if reaper.ImGui_Selectable(ctx, starts[i], i == num(ct.start, 1)) then ct.start = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_TextDisabled(ctx, ct.whole and 'One file per track, played through the items' or 'Each item its own file')
  return changed
end

-- [ReaStack] Playrate (28 Dec 2026): Flat, Rising, Falling, Random, Curve; Rate, Range (factors), Preserve pitch, Length
-- follows, Semitone steps; per Item (items stay) or Whole (the passage moves like tape). Command "prt", playrate_shape().
PlayrateCtl = {}

function PlayrateCtl.new_control()
  return { type = 'playrate', label = 'Playrate', iw = true, whole = false, preset = 1, rate = 1, range = 2, ppitch = false, follow = true, steps = false, curve = nil, curve_name = nil }
end

function PlayrateCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(PlayrateCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function PlayrateCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %s %d %d %d %s', c.cmd or 'prt', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.4f', num(ct.rate, 1)), string.format('%.4f', num(ct.range, 2)),
    ct.ppitch and 1 or 0, (ct.follow == false) and 0 or 1, ct.steps and 1 or 0, curve)
end

local function pr_fmt(v) return string.format('%.3fx  (%+.1f st)', v, 12 * math.log(v, 2)) end

function PlayrateCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Flat', 'Rising', 'Falling', 'Random', 'Curve' }
  local function name(i) return (i == 5 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Flat') then
    for i = 1, #names do
      if i ~= 5 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local log = reaper.ImGui_SliderFlags_Logarithmic()
  if ct.preset == 1 then
    local v = num(ct.rate, 1)
    rv, v = reaper.ImGui_SliderDouble(ctx, 'Rate', v, 0.25, 4, pr_fmt(v), log)
    if rv then ct.rate = v; changed = true end
  else
    local v = num(ct.range, 2)
    local lab = (ct.preset == 4) and 'Range (1/x to x)' or 'Range (from 1 to x)'
    rv, v = reaper.ImGui_SliderDouble(ctx, lab, v, 0.25, 4, pr_fmt(v), log)
    if rv then ct.range = v; changed = true end
  end
  rv, ct.ppitch = reaper.ImGui_Checkbox(ctx, 'Preserve pitch', ct.ppitch == true)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 12)
  rv, ct.follow = reaper.ImGui_Checkbox(ctx, 'Length follows', ct.follow ~= false)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 12)
  rv, ct.steps = reaper.ImGui_Checkbox(ctx, 'Semitone steps', ct.steps == true)
  changed = changed or rv
  local hint = ct.whole and 'The passage moves along, like tape' or 'Every item stays where it is'
  if ct.preset == 4 then hint = hint .. '; new seed: other rates' end
  reaper.ImGui_TextDisabled(ctx, hint)
  if curve_row(ct, 5) then changed = true end
  return changed
end

-- [ReaStack] Strum (28 Dec 2026): Even, Rising, Falling, Curve (the Spread over the passage); Spread (% of a beat),
-- Direction, Keep ends; per Item or Whole. Command "stm", strum_shape() in basic_commands.lua.
StrumCtl = {}

function StrumCtl.new_control()
  return { type = 'strum', label = 'Strum', iw = true, whole = false, preset = 1, pct = 10, dir = 1, keep = true, curve = nil, curve_name = nil }
end

function StrumCtl.reset(ct)
  local whole, curve, name = ct.whole, ct.curve, ct.curve_name
  for k, v in pairs(StrumCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name = whole, curve, name
end

function StrumCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  return string.format('%s %d %d %s %d %d %s', c.cmd or 'stm', ct.whole and 1 or 0, num(ct.preset, 1),
    string.format('%.1f', num(ct.pct, 10)), num(ct.dir, 1), (ct.keep == false) and 0 or 1, curve)
end

function StrumCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  ct.preset = num(ct.preset, 1)
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local dirs = { 'Down (low to high)', 'Up (high to low)', 'Alternate', 'Random' }
  local function name(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', name(ct.preset) or 'Even') then
    for i = 1, #names do
      if i ~= 4 or ct.curve then
        if reaper.ImGui_Selectable(ctx, name(i), i == ct.preset) then
          if ct.preset ~= i then ct.preset = i; changed = true end
        end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local v = num(ct.pct, 10)
  local ms = v / 100 * 60 / math.max(1, reaper.Master_GetTempo()) * 1000
  rv, v = reaper.ImGui_SliderDouble(ctx, 'Spread (% of a beat)', v, 0, 100, string.format('%%.0f%%%%  (%.0f ms at %.0f BPM)', ms, reaper.Master_GetTempo()))
  if rv then ct.pct = v; changed = true end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Direction', dirs[num(ct.dir, 1)] or dirs[1]) then
    for i = 1, #dirs do
      if reaper.ImGui_Selectable(ctx, dirs[i], i == num(ct.dir, 1)) then ct.dir = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  rv, ct.keep = reaper.ImGui_Checkbox(ctx, 'Keep ends', ct.keep ~= false)
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, 'Chords: notes (or items on several tracks) that start together')
  if curve_row(ct, 4) then changed = true end
  return changed
end

-- [ReaStack] Retrograde (28 Dec 2026): the pitches backwards, the rhythm stays; Velocities too, Lengths too; per Item or
-- Whole. Command "rtg", retrograde_shape() in basic_commands.lua.
RetroCtl = {}

function RetroCtl.new_control()
  return { type = 'retrograde', label = 'Retrograde', iw = true, whole = false, vel = false, len = false }
end

function RetroCtl.reset(ct)
  local whole = ct.whole
  for k, v in pairs(RetroCtl.new_control()) do ct[k] = v end
  ct.whole = whole
end

function RetroCtl.build(c)
  local ct = c.control
  return string.format('%s %d %d %d', c.cmd or 'rtg', ct.whole and 1 or 0, ct.vel and 1 or 0, ct.len and 1 or 0)
end

function RetroCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  rv, ct.vel = reaper.ImGui_Checkbox(ctx, 'Velocities too', ct.vel == true)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 16)
  rv, ct.len = reaper.ImGui_Checkbox(ctx, 'Lengths too', ct.len == true)
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, ct.whole and 'Backwards over the whole selection; rhythm stays'
    or 'Backwards in each item; rhythm stays')
  return changed
end

-- [ReaStack] Row (28 Dec 2026): a typed row of semitones; Offsets or Steps (Fold), Order, Start, Chords together;
-- per Item (the row starts again in each item) or Whole (it runs on). Command "row", row_shape() in basic_commands.lua.
RowCtl = {}

function RowCtl.new_control()
  return { type = 'row', label = 'Row', iw = true, whole = false, row = '0 4 7 12', mode = 1, order = 1, start = 1, chords = true, fold = true }
end

function RowCtl.reset(ct)
  local whole, row = ct.whole, ct.row
  for k, v in pairs(RowCtl.new_control()) do ct[k] = v end
  ct.whole, ct.row = whole, row -- the typed row stays: Reset is for the settings
end

local function row_numbers(str)
  local r = {}
  for v in tostring(str or ''):gmatch('[-+]?%d+%.?%d*') do r[#r + 1] = v end
  return r
end

function RowCtl.build(c)
  local ct = c.control
  local nums = row_numbers(ct.row)
  return string.format('%s %d %d %d %d %d %d %s', c.cmd or 'row', ct.whole and 1 or 0, num(ct.mode, 1), num(ct.order, 1),
    math.floor(num(ct.start, 1)), (ct.chords == false) and 0 or 1, (ct.fold == false) and 0 or 1, #nums > 0 and table.concat(nums, ',') or '0')
end

function RowCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  local t
  rv, t = reaper.ImGui_InputText(ctx, 'Row (semitones)', tostring(ct.row or ''))
  if rv then ct.row = t; changed = true end
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Numbers with spaces or commas, for example 0 4 7 12 or 0 -2 5') end
  local modes = { 'Offsets', 'Steps (intervals add up)' }
  local orders = { 'Forward', 'Backward', 'Pendulum', 'Random' }
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Mode', modes[num(ct.mode, 1)] or modes[1]) then
    for i = 1, #modes do
      if reaper.ImGui_Selectable(ctx, modes[i], i == num(ct.mode, 1)) then ct.mode = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Order', orders[num(ct.order, 1)] or orders[1]) then
    for i = 1, #orders do
      if reaper.ImGui_Selectable(ctx, orders[i], i == num(ct.order, 1)) then ct.order = i; changed = true end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  local nums = row_numbers(ct.row)
  local n = #nums
  if n > 1 and num(ct.order, 1) ~= 4 then -- a list, not a slider: a slider over a few numbers gets a very wide handle
    local st = math.max(1, math.min(n, math.floor(num(ct.start, 1))))
    local function lab(i) return string.format('number %d  (%s)', i, nums[i]) end
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    if reaper.ImGui_BeginCombo(ctx, 'Start at', lab(st)) then
      for i = 1, n do
        if reaper.ImGui_Selectable(ctx, lab(i), i == st) then ct.start = i; changed = true end
      end
      reaper.ImGui_EndCombo(ctx)
    end
  end
  rv, ct.chords = reaper.ImGui_Checkbox(ctx, 'Chords together', ct.chords ~= false)
  changed = changed or rv
  if num(ct.mode, 1) == 2 then
    reaper.ImGui_SameLine(ctx, 0, 16)
    rv, ct.fold = reaper.ImGui_Checkbox(ctx, 'Fold within an octave', ct.fold ~= false)
    changed = changed or rv
  end
  reaper.ImGui_TextDisabled(ctx, ct.whole and 'The row runs on over the whole selection' or 'The row starts again in each item')
  return changed
end

-- [ReaStack] Channel mode (28 Dec 2026): Swap, Mono, Left only, Right only, Polarity on All, Alternate, Every Nth or Random items,
-- or Ping-pong / Random left-right. No Item / Whole. Command "chm", channel_mode() in basic_commands.lua.
ChanModeCtl = {}

function ChanModeCtl.new_control()
  return { type = 'chanmode', label = 'Channel mode', preset = 1, mode = 1, n = 3, chance = 50 }
end

function ChanModeCtl.reset(ct)
  for k, v in pairs(ChanModeCtl.new_control()) do ct[k] = v end
end

function ChanModeCtl.build(c)
  local ct = c.control
  return string.format('%s %d %d %d %d', c.cmd or 'chm', num(ct.preset, 1), num(ct.mode, 1), math.floor(num(ct.n, 3)), math.floor(num(ct.chance, 50)))
end

function ChanModeCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  local presets = { 'All items', 'Alternate', 'Every Nth', 'Random', 'Ping-pong (left, right)', 'Random left/right' }
  local modes = { 'Swap left and right', 'Mono (mix)', 'Left only', 'Right only', 'Polarity (flip)' }
  local p = num(ct.preset, 1)
  local pol = num(ct.mode, 1) == 5
  if pol and p >= 5 then p = 1; ct.preset = 1 end -- Ping-pong and Random left/right are for the channels
  reaper.ImGui_SetNextItemWidth(ctx, 180)
  if reaper.ImGui_BeginCombo(ctx, 'Preset', presets[p] or presets[1]) then
    for i = 1, #presets do
      if not (pol and i >= 5) then
        if reaper.ImGui_Selectable(ctx, presets[i], i == p) then ct.preset = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  if p <= 4 then
    reaper.ImGui_SetNextItemWidth(ctx, 180)
    if reaper.ImGui_BeginCombo(ctx, 'Mode', modes[num(ct.mode, 1)] or modes[1]) then
      for i = 1, #modes do
        if reaper.ImGui_Selectable(ctx, modes[i], i == num(ct.mode, 1)) then ct.mode = i; changed = true end
      end
      reaper.ImGui_EndCombo(ctx)
    end
  end
  if p == 3 then
    local n = math.floor(num(ct.n, 3))
    rv, n = reaper.ImGui_SliderInt(ctx, 'N', n, 2, 16, 'every %d')
    if rv then ct.n = n; changed = true end
  elseif p == 4 then
    local ch = math.floor(num(ct.chance, 50))
    rv, ch = reaper.ImGui_SliderInt(ctx, 'Chance (%)', ch, 0, 100, '%d%%')
    if rv then ct.chance = ch; changed = true end
  end
  local hint = (p == 5 or p == 6) and 'Stereo items: one channel each, on both sides'
            or (pol and 'Heard only where items overlap or layer') or (p == 1) and 'Every audio item' or 'The other items: Normal'
  if p == 4 or p == 6 then hint = hint .. '; new seed: other items' end
  reaper.ImGui_TextDisabled(ctx, hint)
  return changed
end

-- [ReaStack] Position (28 Dec 2026): parallel items move a little by random amounts (Timing as % of a beat), the top
-- track kept fixed if wanted; New seed = new positions. Command "pos", position_shape() in basic_commands.lua.
PositionCtl = {}

function PositionCtl.new_control()
  return { type = 'position', label = 'Position', pct = 2, keep = true }
end

function PositionCtl.reset(ct)
  for k, v in pairs(PositionCtl.new_control()) do ct[k] = v end
end

function PositionCtl.build(c)
  local ct = c.control
  return string.format('%s %s %d', c.cmd or 'pos', string.format('%.2f', num(ct.pct, 2)), (ct.keep == false) and 0 or 1)
end

function PositionCtl.draw(c)
  local ct = c.control
  local changed, rv = false, false
  local v = num(ct.pct, 2)
  local ms = v / 100 * 60 / math.max(1, reaper.Master_GetTempo()) * 1000
  rv, v = reaper.ImGui_SliderDouble(ctx, 'Timing (% of a beat)', v, 0, 25, string.format('%%.1f%%%%  (up to %.0f ms)', ms))
  if rv then ct.pct = v; changed = true end
  rv, ct.keep = reaper.ImGui_Checkbox(ctx, 'Keep the top track fixed', ct.keep ~= false)
  changed = changed or rv
  reaper.ImGui_TextDisabled(ctx, 'Each item a little earlier or later; New seed: new positions')
  return changed
end

-- [ReaStack] Snap to a scale (28 Dec 2026): Key, Scale (or Custom), Direction, Amount with presets and curves, Avoid
-- doubles, Audio note; per Item or Whole. Command "snp", snap_scale() in basic_commands.lua.
SnapScaleCtl = {}
local SNP_KEYS = { 'C', 'C#', 'D', 'D#', 'E', 'F', 'F#', 'G', 'G#', 'A', 'A#', 'B' }

function SnapScaleCtl.new_control()
  return { type = 'snapscale', label = 'Snap to a scale', iw = true, whole = false, preset = 1, amount = 100, key = 0, scale = 1,
           dir = 1, avoid = true, anote = 0, custom = '0 2 4 7 9', curve = nil, curve_name = nil }
end

function SnapScaleCtl.reset(ct)
  local whole, curve, name, key, scale, custom = ct.whole, ct.curve, ct.curve_name, ct.key, ct.scale, ct.custom
  for k, v in pairs(SnapScaleCtl.new_control()) do ct[k] = v end
  ct.whole, ct.curve, ct.curve_name, ct.key, ct.scale, ct.custom = whole, curve, name, key, scale, custom -- Reset keeps the key and scale
end

function SnapScaleCtl.build(c)
  local ct = c.control
  local curve = (ct.curve and ct.curve ~= '') and ct.curve or 'n'
  local cust = {}
  for v in tostring(ct.custom or ''):gmatch('%-?%d+') do cust[#cust + 1] = v end
  return string.format('%s %d %d %d %d %d %d %d %d %s %s', c.cmd or 'snp', ct.whole and 1 or 0, num(ct.preset, 1),
    math.floor(num(ct.amount, 100)), num(ct.key, 0), num(ct.scale, 1), num(ct.dir, 1), (ct.avoid == false) and 0 or 1,
    num(ct.anote, 0), #cust > 0 and table.concat(cust, ',') or 'n', curve)
end

local function combo(label, list, cur, width, skip)
  local changed, val = false, cur
  reaper.ImGui_SetNextItemWidth(ctx, width or 180)
  if reaper.ImGui_BeginCombo(ctx, label, list[cur] or list[1]) then
    for i = 1, #list do
      if not (skip and skip(i)) then
        if reaper.ImGui_Selectable(ctx, list[i], i == cur) then val = i; changed = true end
      end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  return changed, val
end

function SnapScaleCtl.draw(c)
  local ct = c.control
  local changed, rv, v = false, false, nil
  rv, v = combo('Key', SNP_KEYS, num(ct.key, 0) + 1, 70)
  if rv then ct.key = v - 1; changed = true end
  reaper.ImGui_SameLine(ctx, 0, 12)
  local snames = {}
  for i, sc in ipairs(SNP_SCALES or {}) do snames[i] = sc[1] end
  snames[#snames + 1] = 'Custom'
  local si = (num(ct.scale, 1) == 0) and #snames or num(ct.scale, 1)
  rv, v = combo('Scale', snames, si, 190)
  if rv then ct.scale = (v == #snames) and 0 or v; changed = true end
  if num(ct.scale, 1) == 0 then
    local t
    rv, t = reaper.ImGui_InputText(ctx, 'Steps', tostring(ct.custom or ''))
    if rv then ct.custom = t; changed = true end
    if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Semitones above the key, for example 0 2 4 7 9') end
  end
  rv, v = combo('Direction', { 'Nearest', 'Up', 'Down' }, num(ct.dir, 1))
  if rv then ct.dir = v; changed = true end
  local names = { 'Even', 'Rising', 'Falling', 'Curve' }
  local function nm(i) return (i == 4 and ct.curve_name) and ('Curve: ' .. ct.curve_name) or names[i] end
  local nlist = { nm(1), nm(2), nm(3), nm(4) }
  rv, v = combo('Preset', nlist, num(ct.preset, 1), 180, function(i) return i == 4 and not ct.curve end)
  if rv then ct.preset = v; changed = true end
  local a = math.floor(num(ct.amount, 100))
  rv, a = reaper.ImGui_SliderInt(ctx, 'Amount (%)', a, 0, 100, '%d%%')
  if rv then ct.amount = a; changed = true end
  rv, ct.avoid = reaper.ImGui_Checkbox(ctx, 'Avoid doubles in chords', ct.avoid ~= false)
  changed = changed or rv
  reaper.ImGui_SameLine(ctx, 0, 16)
  rv, v = combo('Audio note', SNP_KEYS, num(ct.anote, 0) + 1, 70)
  if rv then ct.anote = v - 1; changed = true end
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'The note an audio item sounds at pitch 0') end
  reaper.ImGui_TextDisabled(ctx, 'Microtonal tuning: snap here, then ReaMicro')
  if curve_row(ct, 4) then changed = true end
  return changed
end
