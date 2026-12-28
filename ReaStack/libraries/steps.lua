-- @noindex
-- [ReaStack] Steps (26 Dec 2026). Every Apply is kept as a step, so any earlier result can come back.
-- A stack cuts, copies and deletes items, so a step cannot live on one item (as in ReaToolkitM): a step holds a GROUP of
-- items. The items one Apply made carry the group mark (item P_EXT ReaStack_Group); the history of the group is in the
-- project (ProjExtState ReaStack_History, key = the group mark), saved with the project. Each step holds the chunks of
-- all items of the group at that moment, with the stack (its modifier names) and the seed that made it.
-- Back / Forward / the list delete the items of the group and put back the items of that step. Changes made by hand to the
-- group between two Applies become a step of their own ("hand edit"), so going back loses nothing.
-- Selecting items of one group and applying again continues that group's history (an Apply at an earlier step ends the
-- later steps); a selection of other items starts a new group. Stored as plain text lines, chunks in base64.
ReaStackSteps = { CAP = 30, SECTION = 'ReaStack_History', KEY = 'P_EXT:ReaStack_Group', cache = nil }
local S = ReaStackSteps
local r = reaper

do
  local A = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/'
  local rev = {}
  for i = 1, 64 do rev[A:byte(i)] = i - 1 end
  function S.b64enc(s)
    local out = {}
    for i = 1, #s, 3 do
      local a, b, c = s:byte(i, i + 2)
      local n = (a << 16) | ((b or 0) << 8) | (c or 0)
      out[#out + 1] = A:sub((n >> 18) + 1, (n >> 18) + 1) .. A:sub(((n >> 12) & 63) + 1, ((n >> 12) & 63) + 1)
        .. (b and A:sub(((n >> 6) & 63) + 1, ((n >> 6) & 63) + 1) or '=') .. (c and A:sub((n & 63) + 1, (n & 63) + 1) or '=')
    end
    return table.concat(out)
  end
  function S.b64dec(s)
    s = s:gsub('[^%w%+/=]', '')
    local out = {}
    for i = 1, #s, 4 do
      local a, b, c, d = s:byte(i, i + 3)
      local n = ((rev[a] or 0) << 18) | ((rev[b] or 0) << 12) | ((rev[c] or 0) << 6) | (rev[d] or 0)
      out[#out + 1] = string.char((n >> 16) & 255)
      if c and c ~= 61 then out[#out + 1] = string.char((n >> 8) & 255) end
      if d and d ~= 61 then out[#out + 1] = string.char(n & 255) end
    end
    return table.concat(out)
  end
end

local function clean(s) return (tostring(s or ''):gsub('[\t\r\n]', ' ')) end

-- the group mark of an item ('' when none)
function S.group_of(item)
  local ok, g = r.GetSetMediaItemInfo_String(item, S.KEY, '', false)
  return (ok and g) or ''
end

local function new_group_id()
  return string.format('RSG%d_%d', os.time(), math.floor(r.time_precise() * 1000) % 1000000)
end

-- all items of a group in the project
function S.members(gid)
  local t = {}
  if gid == '' then return t end
  for i = 0, r.CountMediaItems(0) - 1 do
    local it = r.GetMediaItem(0, i)
    if S.group_of(it) == gid then t[#t + 1] = it end
  end
  return t
end

-- one item as {track GUID, chunk}
function S.snap_item(item)
  local _, chunk = r.GetItemStateChunk(item, '', false)
  local tr = r.GetMediaItem_Track(item)
  return { tg = r.GetTrackGUID(tr), chunk = chunk }
end

function S.snap_items(items)
  local t = {}
  for _, it in ipairs(items) do
    if r.ValidatePtr(it, 'MediaItem*') then t[#t + 1] = S.snap_item(it) end
  end
  return t
end

-- the same items, apart from GUIDs and selection
local function norm_chunk(c)
  c = c:gsub('{.-}', ''):gsub('\n%s*SEL [^\n]*', ''):gsub('\n%s*I?GUID[^\n]*', ''):gsub('\n%s*IID [^\n]*', '')
  c = c:gsub('\n%s*ReaStack_Group [^\n]*', ''):gsub('\n%s*<EXTI%s*\n%s*>', '') -- the group mark itself is no change
  return c
end
function S.same(a, b)
  if #a ~= #b then return false end
  local x, y = {}, {}
  for i = 1, #a do x[i] = a[i].tg .. '|' .. norm_chunk(a[i].chunk) end
  for i = 1, #b do y[i] = b[i].tg .. '|' .. norm_chunk(b[i].chunk) end
  table.sort(x); table.sort(y)
  for i = 1, #x do if x[i] ~= y[i] then return false end end
  return true
end

local function enc_items(items)
  local parts = {}
  for _, s in ipairs(items) do parts[#parts + 1] = s.tg .. '\31' .. s.chunk end
  return S.b64enc(table.concat(parts, '\30'))
end
local function dec_items(b64)
  local t = {}
  local txt = S.b64dec(b64 or '')
  if txt == '' then return t end
  for part in (txt .. '\30'):gmatch('(.-)\30') do
    local tg, chunk = part:match('^(.-)\31(.*)$')
    if tg then t[#t + 1] = { tg = tg, chunk = chunk } end
  end
  return t
end

function S.read(gid)
  local ok, v = r.GetProjExtState(0, S.SECTION, gid)
  if ok == 0 or v == '' then return nil end
  local lines = {}
  for line in (v .. '\n'):gmatch('(.-)\n') do lines[#lines + 1] = line end
  if lines[1] ~= 'RSH1' then return nil end
  local h = { pos = tonumber(lines[2]) or 1, steps = {} }
  for i = 3, #lines do
    local kind, t, label, seed, stack, items = lines[i]:match('^(%a+)\t(%d+)\t([^\t]*)\t([^\t]*)\t([^\t]*)\t([^\t]*)$')
    if kind then h.steps[#h.steps + 1] = { kind = kind, t = tonumber(t), label = label, seed = seed, stack = stack, items = items } end
  end
  if #h.steps == 0 then return nil end
  h.pos = math.max(1, math.min(#h.steps, math.floor(h.pos)))
  return h
end

function S.write(gid, h)
  local out = { 'RSH1', tostring(h.pos) }
  for _, st in ipairs(h.steps) do
    out[#out + 1] = table.concat({ st.kind, tostring(st.t or 0), clean(st.label), clean(st.seed), st.stack or '', st.items or '' }, '\t')
  end
  r.SetProjExtState(0, S.SECTION, gid, table.concat(out, '\n'))
  S.cache = nil
end

-- step 1 (the items before the first Apply) stays; of the others the oldest go first, never the step the group is at
function S.trim(h)
  local i = 2
  while #h.steps - 1 > S.CAP and i <= #h.steps do
    if i == h.pos then i = i + 1
    else
      table.remove(h.steps, i)
      if i < h.pos then h.pos = h.pos - 1 end
    end
  end
end

local function stack_label(stack)
  local names = {}
  for _, m in ipairs(stack or {}) do names[#names + 1] = (tostring(m.name or ''):gsub('^%s+', ''):gsub('%s+$', '')) end
  local s = table.concat(names, ', ')
  if #s > 60 then s = s:sub(1, 57) .. '...' end
  return s ~= '' and s or 'Apply'
end

-- called by Apply: initial = the items as they were when the preview started ({items, chunks, tracks}),
-- results = the items the stack made, stack and seed = what made them
function S.record(initial, results, stack, seed)
  if not (initial and initial.chunks and #initial.chunks > 0) then return end
  -- the group: the one all the original items belonged to, else a new one
  local gid = nil
  for i = 1, #initial.chunks do
    local g = (initial.groups and initial.groups[i]) or ''
    if gid == nil then gid = g elseif gid ~= g then gid = '' end
  end
  gid = gid or ''
  local h = (gid ~= '') and S.read(gid) or nil
  local before = {}
  for i = 1, #initial.chunks do
    local tr = initial.tracks[i]
    if r.ValidatePtr(tr, 'MediaTrack*') then before[#before + 1] = { tg = r.GetTrackGUID(tr), chunk = initial.chunks[i] } end
  end
  local valid_results = {}
  for _, it in ipairs(results) do if r.ValidatePtr(it, 'MediaItem*') then valid_results[#valid_results + 1] = it end end
  if not h then
    gid = new_group_id()
    for _, it in ipairs(valid_results) do r.GetSetMediaItemInfo_String(it, S.KEY, gid, true) end
    h = { pos = 1, steps = { { kind = 'start', t = os.time(), label = 'start', seed = '', stack = '', items = enc_items(before) } } }
  else
    -- the group before the preview: the original items plus the members that were not in the selection
    local res = {}
    for _, it in ipairs(valid_results) do res[it] = true end
    for _, it in ipairs(S.members(gid)) do if not res[it] then before[#before + 1] = S.snap_item(it) end end
    for k = #h.steps, h.pos + 1, -1 do table.remove(h.steps, k) end -- an Apply at an earlier step ends the later ones
    if not S.same(dec_items(h.steps[h.pos].items), before) then
      h.steps[#h.steps + 1] = { kind = 'edit', t = os.time(), label = 'hand edit', seed = '', stack = '', items = enc_items(before) }
    end
    for _, it in ipairs(valid_results) do r.GetSetMediaItemInfo_String(it, S.KEY, gid, true) end
  end
  -- the take names get " + ReaStack", as with the other tools (once)
  for _, it in ipairs(valid_results) do
    local tk = r.GetActiveTake(it)
    if tk then
      local _, nm = r.GetSetMediaItemTakeInfo_String(tk, 'P_NAME', '', false)
      if not nm:find('+ ReaStack', 1, true) then
        r.GetSetMediaItemTakeInfo_String(tk, 'P_NAME', (nm ~= '' and (nm .. ' ') or '') .. '+ ReaStack', true)
      end
    end
  end
  local stack_txt = ''
  if json and stack then
    local ok, s = pcall(json.encode, stack)
    if ok then stack_txt = S.b64enc(s) end
  end
  -- ReaSnap: the items this Apply made carry what made it (P_EXT ReaStack_ItemSettings, "b64:" + base64 of JSON
  -- {gid, stack, seed}, the format of ReaSnap's other tools), so S on the Launcher can reopen this Apply
  if json and stack then
    local clean_stack = deepcopy and deepcopy(stack) or stack
    if strip_display_id_from_stack and clean_stack ~= stack then strip_display_id_from_stack(clean_stack) end
    local ok, payload = pcall(json.encode, { gid = gid, stack = clean_stack, seed = seed })
    if ok then
      for _, it in ipairs(valid_results) do r.GetSetMediaItemInfo_String(it, 'P_EXT:ReaStack_ItemSettings', 'b64:' .. S.b64enc(payload), true) end
    end
  end
  h.steps[#h.steps + 1] = { kind = 'apply', t = os.time(), label = stack_label(stack), seed = tostring(seed or ''),
                            stack = stack_txt, items = enc_items(S.snap_items(S.members(gid))) }
  h.pos = #h.steps
  S.trim(h)
  S.write(gid, h)
  return gid
end

-- the group the selected items belong to (all of them the same), else nil
function S.target()
  local n = r.CountSelectedMediaItems(0)
  if n == 0 then return nil, 'none' end
  local gid = nil
  for i = 0, n - 1 do
    local g = S.group_of(r.GetSelectedMediaItem(0, i))
    if g == '' then return nil, 'none' end
    if gid == nil then gid = g elseif gid ~= g then return nil, 'mixed' end
  end
  return gid
end

function S.info(gid)
  local now = r.time_precise()
  local c = S.cache
  if c and c.gid == gid and now - c.at < 0.5 then return c.info end
  local h = S.read(gid)
  local info = nil
  if h then
    local labels = {}
    for i, st in ipairs(h.steps) do
      if st.kind == 'start' then labels[i] = '0  start'
      else
        local when = os.date((os.date('%Y%m%d', st.t) == os.date('%Y%m%d')) and '%H:%M' or '%d %b %H:%M', st.t)
        local seed = (st.seed ~= '' and st.kind == 'apply') and ('  seed ' .. st.seed) or ''
        labels[i] = string.format('%d  %s%s  %s', i - 1, st.label, seed, when)
      end
    end
    info = { pos = h.pos, n = #h.steps, labels = labels }
  end
  S.cache = { gid = gid, at = now, info = info }
  return info
end

-- put the group at step i: its present items go, the items of that step come back (and are selected)
function S.go(gid, i)
  local h = S.read(gid)
  if not (h and h.steps[i]) then return end
  local target = h.steps[i]
  local current = S.members(gid)
  local now = S.snap_items(current)
  if not S.same(dec_items(h.steps[h.pos].items), now) then -- hand edits since that step: kept as a step first
    table.insert(h.steps, h.pos + 1, { kind = 'edit', t = os.time(), label = 'hand edit', seed = '', stack = '', items = enc_items(now) })
  end
  S.trim(h)
  for k, st in ipairs(h.steps) do if st == target then h.pos = k end end
  local tracks = {}
  for t = 0, r.CountTracks(0) - 1 do local tr = r.GetTrack(0, t); tracks[r.GetTrackGUID(tr)] = tr end
  r.Undo_BeginBlock2(0)
  r.PreventUIRefresh(1)
  for _, it in ipairs(current) do r.DeleteTrackMediaItem(r.GetMediaItem_Track(it), it) end
  r.Main_OnCommand(40289, 0) -- unselect all items
  for _, s in ipairs(dec_items(target.items)) do
    local tr = tracks[s.tg]
    if tr then
      local it = r.AddMediaItemToTrack(tr)
      r.SetItemStateChunk(it, s.chunk:gsub('{.-}', ''), false)
      r.GetSetMediaItemInfo_String(it, S.KEY, gid, true) -- the items of the start step get the mark too
      r.SetMediaItemSelected(it, true)
    end
  end
  S.write(gid, h)
  r.PreventUIRefresh(-1)
  r.UpdateArrange()
  r.Undo_EndBlock2(0, 'ReaStack: go to step', -1)
end

-- S on the ReaSnap Launcher: put the group back to the step before its last Apply and select its items, so the window
-- can load that Apply's stack and preview it again. Hand edits made since are kept as a step first (by S.go).
-- Returns true when the group is ready for the stack.
function S.reopen_last_apply(gid)
  local h = gid and S.read(gid)
  if not h then return false end
  local k = h.pos
  while k > 1 and h.steps[k].kind ~= 'apply' do k = k - 1 end
  if k <= 1 then return false end
  S.go(gid, k - 1)
  return true
end

-- the number of selected items, in red at the right end of the row (his wish, 28 Dec 2026)
local function selected_count(ctx)
  local n = reaper.CountSelectedMediaItems(0)
  local txt = n .. (n == 1 and ' item' or ' items')
  local w = reaper.ImGui_CalcTextSize(ctx, txt)
  reaper.ImGui_SameLine(ctx)
  local avail = reaper.ImGui_GetContentRegionAvail(ctx)
  if avail > w then reaper.ImGui_SetCursorPosX(ctx, reaper.ImGui_GetCursorPosX(ctx) + avail - w) end
  reaper.ImGui_TextColored(ctx, 0xE05A5AFF, txt)
  if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Selected items in the arrange view') end
end

-- the Steps row; busy = a stack is being previewed (then going to a step would mix with it)
function S.draw_row(ctx, busy)
  reaper.ImGui_AlignTextToFramePadding(ctx)
  if busy then reaper.ImGui_TextDisabled(ctx, 'Steps: Apply or Clear the stack first'); selected_count(ctx) return end
  local gid, why = S.target()
  local info = gid and S.info(gid)
  if why == 'mixed' then reaper.ImGui_TextDisabled(ctx, 'Steps: the selection holds items of several groups'); selected_count(ctx) return end
  if not info then reaper.ImGui_TextDisabled(ctx, 'Steps: none (select items made by an Apply)'); selected_count(ctx) return end
  reaper.ImGui_Text(ctx, 'Steps')
  reaper.ImGui_SameLine(ctx)
  if info.pos <= 1 then reaper.ImGui_BeginDisabled(ctx) end
  if reaper.ImGui_Button(ctx, '<##reastackback') then S.go(gid, info.pos - 1) end
  if info.pos <= 1 then reaper.ImGui_EndDisabled(ctx) end
  if reaper.ImGui_IsItemHovered(ctx, reaper.ImGui_HoveredFlags_AllowWhenDisabled()) then reaper.ImGui_SetTooltip(ctx, 'Back one step: the items as they were at that step') end
  reaper.ImGui_SameLine(ctx, nil, 3)
  if info.pos >= info.n then reaper.ImGui_BeginDisabled(ctx) end
  if reaper.ImGui_Button(ctx, '>##reastackfwd') then S.go(gid, info.pos + 1) end
  if info.pos >= info.n then reaper.ImGui_EndDisabled(ctx) end
  if reaper.ImGui_IsItemHovered(ctx, reaper.ImGui_HoveredFlags_AllowWhenDisabled()) then reaper.ImGui_SetTooltip(ctx, 'Forward one step') end
  reaper.ImGui_SameLine(ctx, nil, 3)
  -- as wide as its text (was the whole row; his wish, 28 Dec 2026); the list opens as wide as its lines
  reaper.ImGui_SetNextItemWidth(ctx, reaper.ImGui_CalcTextSize(ctx, 'step 00 of 00') + reaper.ImGui_GetFrameHeight(ctx) + 12)
  if reaper.ImGui_BeginCombo(ctx, '##reastacksteps', string.format('step %d of %d', info.pos - 1, info.n - 1), reaper.ImGui_ComboFlags_HeightLarge()) then
    for i = info.n, 1, -1 do -- newest first
      if reaper.ImGui_Selectable(ctx, info.labels[i] .. '##reastackstep' .. i, i == info.pos) then S.go(gid, i) end
    end
    reaper.ImGui_EndCombo(ctx)
  end
  selected_count(ctx)
end

return S
