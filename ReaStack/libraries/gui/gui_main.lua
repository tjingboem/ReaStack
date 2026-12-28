-- @noindex
local modifier_filter = ''
local modifier_stack = {}
local focus_filter = true
local auto_focus_filter = false
local exec = false
local group_keep_open -- [ReaStack] the group just opened; the others close
local load_stack = false
local has_js_API = reaper.APIExists('JS_ReaScriptAPI_Version')

function filter_auto_focus()
  if auto_focus_filter then
    focus_filter = true
  end
end

function mod_context(mod)
  if reaper.ImGui_BeginPopupContextItem(ctx) then
    local is_tagged = mod_is_favourited(mod)
    if not is_tagged then
      if reaper.ImGui_MenuItem(ctx, 'Favourite') then
        add_modifier_to_favourites(mod)
      end
    else
      if reaper.ImGui_MenuItem(ctx, 'Delete from Favourites') then
        remove_modifier_from_favourites(mod)
      end
    end
    reaper.ImGui_EndPopup(ctx)
  end
end

function copy_context()
  if reaper.ImGui_MenuItem(ctx, 'Copy as preset to clipboard') then
    local tbl = deepcopy(modifier_stack)
    local n_tbl = {stack = tbl, is_modstk = true, seed = get_seed()}
    local tstr = json.encode(n_tbl)
    reaper.ImGui_SetClipboardText(ctx, tstr)
  end
  if reaper.ImGui_MenuItem(ctx, 'Copy as command to clipboard') then
    local compile_str = compile_modifier_stack(modifier_stack)
    reaper.ImGui_SetClipboardText(ctx, compile_str)
  end
  
  if not has_js_API then reaper.ImGui_BeginDisabled(ctx) end
  if reaper.ImGui_MenuItem(ctx, 'Generate lua script') then
    generate_lua_script_from_stack(modifier_stack)
  end
  if not has_js_API then reaper.ImGui_EndDisabled(ctx) end
end

function load_context()
  if reaper.ImGui_MenuItem(ctx, 'Load from file') then
    local r, stack, stack_seed = load_modifier_stack()
    if r then
      if stack_seed then ext_set_seed(stack_seed) end
      if #modifier_stack ~= 0 then
        unselect_all_items()
      end
      ext_clear()
      ext_reset()
      modifier_stack = stack
      exec = true
      focus_filter = true
    end    
  end
  if reaper.ImGui_MenuItem(ctx, 'Load from clipboard') then
    local ret, stack, stack_seed = get_modifier_stack_from_clipboard()
    if ret then
      if stack_seed then ext_set_seed(stack_seed) end
      if #modifier_stack ~= 0 then
        unselect_all_items()
      end
      ext_clear()
      ext_reset()
      modifier_stack = stack
      exec = true
    end
  end
end

-- [ReaStack] saved stacks under Favourites (28 Dec 2026): click loads the stack (with its seed), right-click deletes the file
function draw_saved_stacks()
  if not saved_stacks then return false end
  local proj, all = saved_stacks()
  local load_exec = false
  local function rows(list, title, key)
    if #list == 0 then return end
    reaper.ImGui_Dummy(ctx, 1, 2)
    reaper.ImGui_TextDisabled(ctx, title)
    for i, st in ipairs(list) do
      reaper.ImGui_PushID(ctx, key .. i)
      if reaper.ImGui_Selectable(ctx, st.name, false) then
        local r, stack, stack_seed = read_saved_stack(st.path)
        if r and stack then
          if stack_seed then ext_set_seed(stack_seed) end
          if #modifier_stack ~= 0 then unselect_all_items() end
          ext_clear()
          ext_reset()
          modifier_stack = stack
          load_exec = true
        end
      end
      if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Click: load this stack (with its seed). Right-click: delete.\n' .. st.path) end
      if reaper.ImGui_BeginPopupContextItem(ctx) then
        if reaper.ImGui_MenuItem(ctx, 'Delete saved stack') then
          if reaper.ShowMessageBox('Delete the saved stack "' .. st.name .. '"?', 'ReaStack', 4) == 6 then delete_saved_stack(st.path) end
        end
        reaper.ImGui_EndPopup(ctx)
      end
      reaper.ImGui_PopID(ctx)
    end
  end
  rows(proj, 'Saved stacks: this project', 'p')
  rows(all, 'Saved stacks: all projects', 'a')
  return load_exec
end

local id = 0
function draw_mods(mods, filter)
  local exec = false
  id = 0
  for i = 1, #mods do 
    id = id + 1
    reaper.ImGui_PushID(ctx, id) 
    
    --Selectable
    local mod = mods[i]
    local show = filter and
    reaper.ImGui_TextFilter_PassFilter(filter, mod_label(mod)) or not filter -- [ReaStack] the label, so (A) or (M) can be searched
    if show then
      local iw = mod_iw_control(mod) -- [ReaStack] Item / Whole: a green I and a red W at the right of the row
      local r, v
      local add_whole = false
      if iw then
        local aw = reaper.ImGui_GetContentRegionAvail(ctx)
        -- the name is not clickable (his wish, 27 Dec 2026): I or W has to be chosen. It stays a Selectable without a
        -- highlight, for the tooltip and the right-click menu.
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderHovered(), 0x00000000)
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderActive(), 0x00000000)
        reaper.ImGui_Selectable(ctx, mod_label(mod), false, 0, aw - 44)
        reaper.ImGui_PopStyleColor(ctx, 2)
        mod_am_tooltip(mod)
        mod_context(mod) -- [ReaStack] right-click on the name too (28 Dec 2026)
        r = false
        reaper.ImGui_SameLine(ctx, aw - 38)
        -- I and W the same size (his wish, 27 Dec 2026): both as wide as the W
        local bw = reaper.ImGui_CalcTextSize(ctx, 'W') + 8
        reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FramePadding(), 4, 0)
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Button(), 0x2F5A48FF)
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonHovered(), 0x3D7560FF)
        if reaper.ImGui_Button(ctx, 'I##iwI', bw, 0) then r = true end
        if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Add per Item: each item on its own') end
        mod_context(mod) -- [ReaStack] right-click on I gives the same menu as on W (Favourite)
        reaper.ImGui_PopStyleColor(ctx, 2)
        reaper.ImGui_SameLine(ctx, 0, 3)
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Button(), 0x6B2A2AFF)
        reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_ButtonHovered(), 0x8A3838FF)
        if reaper.ImGui_Button(ctx, 'W##iwW', bw, 0) then r = true; add_whole = true end
        if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Add over the Whole selection (each track its own span)') end
        reaper.ImGui_PopStyleColor(ctx, 2)
        reaper.ImGui_PopStyleVar(ctx)
      else
        r, v = reaper.ImGui_Selectable(ctx, mod_label(mod), false) -- [ReaStack] with (A), (M) or (A/M)
        mod_am_tooltip(mod)
      end
      if r then 
        local new_mod = deepcopy(mod)
        if iw then set_mod_whole(new_mod, add_whole) end
        table.insert(modifier_stack, new_mod)
        --Set selection
        if #modifier_stack == 1 then
          ext_reset()
        end
        modifier_filter = ''
        filter_auto_focus()
        exec = true
      end
      --Context Menu
      mod_context(mod)
    end
    reaper.ImGui_PopID(ctx)
  end
  return exec
end

function buttons()
    local button_spacing = 14 -- [ReaStack] was 25; with Seed on its own row the buttons fit the window
    reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FramePadding(), 5, 4)
    if reaper.ImGui_Button(ctx, 'Apply') then
      local initial = fc_initial_state and fc_initial_state() -- [ReaStack] for Steps
      ext_select_all()
      if ReaStackSteps and initial and #modifier_stack > 0 then
        local ok, err = pcall(ReaStackSteps.record, initial, get_selected_items(), modifier_stack, get_seed())
        if not ok then reaper.ShowConsoleMsg('ReaStack Steps: ' .. tostring(err) .. '\n') end
      end
      fc_clear_state(false, true)
      modifier_stack = {}
      focus_filter = true
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Reset') then
      reset_modifier_stack(modifier_stack)
      exec = true
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Clear') then
      ext_clear()
      modifier_stack = {}
      focus_filter = true
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx, 0, button_spacing)
    if reaper.ImGui_Button(ctx, 'Select') then
      ext_clear(true)
      ext_reset()
      focus_filter = true
      exec = true
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx, 0, button_spacing)
    if reaper.ImGui_Button(ctx, 'Save') then
      local r, nm = reaper.GetUserInputs( "Enter name", "1", ',extrawidth=200', '')
      if r then
        local _, in_project = save_modifier_stack(modifier_stack, nm)
        if in_project == false then
          reaper.ShowMessageBox('The project is not saved yet, so the stack went to the ReaStack folder (all projects).\nSave the project first to keep stacks with it.', 'ReaStack', 0)
        end
        focus_filter = true
      end
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Load') then
      reaper.ImGui_OpenPopup(ctx, 'Load Menu')
    end
    colored_frame(0xFFFFFF20)
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'Copy') then
      reaper.ImGui_OpenPopup(ctx, 'Copy Menu')
    end
    colored_frame(0xFFFFFF20)

    -- [ReaStack] Seed: the number is shown and can be typed; New draws another one. Same stack + same seed = same result.
    reaper.ImGui_AlignTextToFramePadding(ctx)
    reaper.ImGui_Text(ctx, 'Seed')
    reaper.ImGui_SameLine(ctx)
    reaper.ImGui_SetNextItemWidth(ctx, 70)
    local changed, typed = reaper.ImGui_InputInt(ctx, '##seed', get_seed(), 0, 0)
    colored_frame(0xFFFFFF20)
    if reaper.ImGui_IsItemHovered(ctx) then
      reaper.ImGui_SetTooltip(ctx, 'The seed of everything random in the stack (1 to ' .. SEED_MAX .. ').\nThe same stack with the same seed gives the same result.\nSaved with a stack, and kept for the next time.')
    end
    if changed then seed_typing = typed end -- while typing: kept aside; used when the box is left (Enter, Tab or a click elsewhere)
    if seed_typing and reaper.ImGui_IsItemDeactivated(ctx) then
      if seed_typing ~= get_seed() then ext_set_seed(seed_typing); exec = true end
      seed_typing = nil
    end
    reaper.ImGui_SameLine(ctx)
    if reaper.ImGui_Button(ctx, 'New') then
      ext_reset_seed()
      exec = true
    end
    colored_frame(0xFFFFFF20)
    if reaper.ImGui_IsItemHovered(ctx) then reaper.ImGui_SetTooltip(ctx, 'Draw a new seed') end

    if ReaStackSteps then ReaStackSteps.draw_row(ctx, #modifier_stack > 0) end -- [ReaStack] Steps

    reaper.ImGui_Separator(ctx)
    reaper.ImGui_PopStyleVar(ctx)
end

local display_id = 0
local active_item_peaks = {}
local last_sel_items = {}
local last_sel_tracks = {}
function item_modifiers_frame()
  load_stack = false
  exec = false 

  -- [ReaStack] S from the ReaSnap Launcher: reopen the last Apply (see ReaStack.lua)
  if reastack_open_pending then
    local st = reastack_open_pending
    reastack_open_pending = nil
    if ReaStackSteps and ReaStackSteps.reopen_last_apply(st.gid) then
      if st.seed then ext_set_seed(st.seed) end
      ext_clear()
      ext_reset()
      modifier_stack = st.stack
      exec = true
      focus_filter = true
    end
  end
  
  
  local modifier_menu_size = 212 -- [ReaStack] was 154: room for (A), (M), (A/M) after the names
  local w = get_window()
  local cx, cy = get_cur()
  local h = w.h - cy - w.pd_y - 1
  local stack_width = w.w - cx - w.pd_x - modifier_menu_size - 4

  
  
  --PEAKS
  if #modifier_stack == 0 then
    local items, total_len, tracks = get_selected_items_tracks()
    if not shallow_table_equals_items(items, last_sel_items, tracks, last_sel_tracks) then
      local peak_data = fetch_item_peak_data(items, stack_width, total_len, peak_display_padding)
      active_item_peaks = peak_data
    end
    last_sel_items = items
    last_sel_tracks = tracks
  end
  
  --Keyboard focus
  local ctrl = get_ctrl()
  if reaper.ImGui_IsKeyPressed(ctx, 0x46, false) then
    focus_filter = true
  end
  

  --Modifiers
  if reaper.ImGui_BeginChild(ctx, 'Modifier List', modifier_menu_size, h, true) then
    
    
    --Filter
    if focus_filter then
      focus_filter = false
      reaper.ImGui_SetKeyboardFocusHere(ctx)
    end
    local r, s = reaper.ImGui_InputText(ctx, 'Filter', modifier_filter, reaper.ImGui_InputTextFlags_AutoSelectAll())
    if s then modifier_filter = s end
    
    -- [ReaStack] spaces alone are no search (28 Dec 2026): after Apply the cursor sits in Filter, and Space to play REAPER
    -- typed a space there, which hid the groups
    local filter_text = modifier_filter:match('^%s*(.-)%s*$') or ''
    local filter = reaper.ImGui_CreateTextFilter(filter_text)
    local modifier_table = chunk_modifiers_by_tag(modifiers)
    
    
    --Modifier Listbox
    push_listbox_theme()
    local cx, cy = get_cur()
    if reaper.ImGui_BeginListBox(ctx, '##Mods', -FLT_MIN, h - cy - w.pd_y) then
      if filter_text == '' then
        --Draw tags
        -- [ReaStack] one group open at a time (28 Dec 2026): opening one closes the others in the next frame
        local opened_now
        for j = 1, #modifier_table do
          reaper.ImGui_PushID(ctx, j)
          local tag = modifier_table[j].tag
          local mods = modifier_table[j].mods
          if group_keep_open and group_keep_open ~= tag then reaper.ImGui_SetNextItemOpen(ctx, false, reaper.ImGui_Cond_Always()) end
          local open = reaper.ImGui_CollapsingHeader(ctx, tag, false)
          if open and reaper.ImGui_IsItemToggledOpen(ctx) then opened_now = tag end
          if open then
            exec = draw_mods(mods) or exec
            if tag == 'Favourites' then exec = draw_saved_stacks() or exec end
          end
          reaper.ImGui_PopID(ctx)
        end
        group_keep_open = opened_now
      else
        --Draw search query
        local mods = modifier_table.all -- [ReaStack] the group All (was [5])
        exec = draw_mods(mods, filter) or exec
      end
      reaper.ImGui_EndListBox(ctx)
    end
    pop_listbox_theme()


    reaper.ImGui_EndChild(ctx)
  end
  reaper.ImGui_SameLine(ctx)


  --Stack
  if reaper.ImGui_BeginChild(ctx, 'Command Builder', stack_width, h, true) then
    
    
    --Stack buttons
    buttons()

    
    --Button popups
    if reaper.ImGui_BeginPopupContextItem(ctx, 'Copy Menu') then
      copy_context()
      reaper.ImGui_EndPopup(ctx)
    end
    if reaper.ImGui_BeginPopupContextItem(ctx, 'Load Menu') then
      load_context()
      reaper.ImGui_EndPopup(ctx)
    end   
    

    --Item peaks
    local curx, cury = dl_get_cursor()
    local peak_h = 50
    draw_items_batch(active_item_peaks, curx, cury, stack_width - 2*w.pd_x, peak_h, peak_display_padding, false)
    reaper.ImGui_SetCursorPosY(ctx, cury + peak_h + 3)
    reaper.ImGui_Separator(ctx)
    
    
    --Stack
    local pending_removal = {}
    local pending_swap = {}
    local cx, cy = get_cur()
    push_listbox_theme()
    if reaper.ImGui_BeginListBox(ctx, '##Stack', -FLT_MIN, h - cy - w.pd_y) then
      push_mod_stack_theme()   
      local active_n = 0 -- [ReaStack] the active cards are counted; a bypassed one shows '-' (his wish, 28 Dec 2026)
      for i = 1, #modifier_stack do
        local mod = modifier_stack[i]
        if not mod.display_id then
          mod.display_id = display_id
          display_id = display_id + 1
        end
        reaper.ImGui_PushID(ctx, mod.display_id)
        
        
        --Header
        reaper.ImGui_SetNextItemOpen(ctx, true,  reaper.ImGui_Cond_Appearing())       
        local iw = mod_iw_control(mod) -- [ReaStack] Item / Whole: dark green or dark red header, right-click switches
        local whole = iw and iw.whole
        local byp = mod.bypass == true -- [ReaStack] Bypass (28 Dec 2026): grey card, '-' in the circle, left out of the run
        if byp then
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Header(), 0x3A3A3AFF)
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderHovered(), 0x454545FF)
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderActive(), 0x505050FF)
        elseif whole then
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_Header(), 0x6B2A2AFF)
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderHovered(), 0x7E3333FF)
          reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_HeaderActive(), 0x8E3B3BFF)
        end
        -- [ReaStack] the header text is drawn by hand (his wish, 27 Dec 2026): [item] or [whole] at the left after the arrow,
        -- the name with (A), (M) or (A/M) in the middle
        local hr, hb = reaper.ImGui_CollapsingHeader(ctx, '##hdr', true)
        local card_x1, card_y1 = reaper.ImGui_GetItemRectMin(ctx) -- [ReaStack] for the border around an Item / Whole card
        local card_x2 = select(1, reaper.ImGui_GetItemRectMax(ctx))
        do
          local x1, y1 = reaper.ImGui_GetItemRectMin(ctx)
          local x2, y2 = reaper.ImGui_GetItemRectMax(ctx)
          local dl = reaper.ImGui_GetWindowDrawList(ctx)
          local col = reaper.ImGui_GetColor(ctx, byp and reaper.ImGui_Col_TextDisabled() or reaper.ImGui_Col_Text())
          local name = mod_label(mod)
          local fh = y2 - y1
          local left = x1 + fh + 2
          if iw then -- [item] / [whole] in the normal font
            local tag = whole and '[whole]' or '[item]'
            local gw, gh = reaper.ImGui_CalcTextSize(ctx, tag)
            reaper.ImGui_DrawList_AddText(dl, left, y1 + (fh - gh) / 2, col, tag)
            left = left + gw + 8
          end
          if reastack_bold_font then reaper.ImGui_PushFont(ctx, reastack_bold_font) end -- the name in bold
          local tw, th = reaper.ImGui_CalcTextSize(ctx, name)
          local right = x2 - 2 * fh - 10 -- keep clear of the order number and the x
          local nx = math.max(left, math.min((x1 + x2 - tw) / 2, right - tw))
          reaper.ImGui_DrawList_AddText(dl, nx, y1 + (fh - th) / 2, col, name)
          if reastack_bold_font then reaper.ImGui_PopFont(ctx) end
        end
        if byp or whole then reaper.ImGui_PopStyleColor(ctx, 3) end
        if reaper.ImGui_BeginPopupContextItem(ctx, '##iwctx') then
          if iw then
            if reaper.ImGui_MenuItem(ctx, 'Per Item', nil, not whole) then if set_mod_whole(mod, false) then exec = true end end
            if reaper.ImGui_MenuItem(ctx, 'Whole selection', nil, whole) then if set_mod_whole(mod, true) then exec = true end end
            reaper.ImGui_Separator(ctx)
          end
          if reaper.ImGui_MenuItem(ctx, 'Bypass', nil, byp) then mod.bypass = not byp or nil; exec = true end
          reaper.ImGui_EndPopup(ctx)
        end
        do -- [ReaStack] the order number, at the right end of the header, left of the x
          local x1, y1 = reaper.ImGui_GetItemRectMin(ctx)
          local x2, y2 = reaper.ImGui_GetItemRectMax(ctx)
          if not byp then active_n = active_n + 1 end
          local num = byp and '-' or tostring(active_n)
          local tw, th = reaper.ImGui_CalcTextSize(ctx, num)
          local fh = y2 - y1
          local r = math.max(fh * 0.42, tw / 2 + 3) -- [ReaStack] in a round circle
          local cx, cy = x2 - fh - r - 4, y1 + fh / 2
          local dl = reaper.ImGui_GetWindowDrawList(ctx)
          reaper.ImGui_DrawList_AddCircleFilled(dl, cx, cy, r, byp and 0x5A5A5AFF or 0x4A7A6CFF)
          reaper.ImGui_DrawList_AddText(dl, cx - tw / 2, cy - th / 2, reaper.ImGui_GetColor(ctx, reaper.ImGui_Col_Text()), num)
        end
        mod_am_tooltip(mod)

        
        --DRAG/DROP
        local flags = reaper.ImGui_DragDropFlags_AcceptBeforeDelivery() | 
        reaper.ImGui_DragDropFlags_SourceNoHoldToOpenOthers()
        if reaper.ImGui_BeginDragDropSource(ctx, flags) then
          reaper.ImGui_SetDragDropPayload(ctx, 'MODIFIER', i)
          reaper.ImGui_Text(ctx, mod_label(mod))
          reaper.ImGui_EndDragDropSource(ctx)
        end
        if reaper.ImGui_BeginDragDropTarget(ctx) then
          local _, _, m_id = reaper.ImGui_GetDragDropPayload(ctx)
          
          local sp_offs = -24
          if tonumber(m_id) < i then
            sp_offs = -4
          end
          custom_separator(sp_offs)
          
          local r, payload = reaper.ImGui_AcceptDragDropPayload(ctx, 'MODIFIER')
          if r then
            table.insert(pending_swap, {tonumber(payload), i})
          end
          reaper.ImGui_EndDragDropTarget(ctx)
        end
        
        
        if hr then
          -- [ReaStack] the slider handles in the colour of the header (his wish, 27 Dec 2026): green for Item, red for Whole,
          -- a little lighter than the header so they stand out on the slider
          if iw then
            reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_SliderGrab(), whole and 0x8A3838FF or 0x3D7560FF)
            reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_SliderGrabActive(), whole and 0xA54545FF or 0x4C9076FF)
          end
          if byp then reaper.ImGui_BeginDisabled(ctx) end
          local r = draw_cmd(mod.map)
          if byp then reaper.ImGui_EndDisabled(ctx); r = false end
          if iw then reaper.ImGui_PopStyleColor(ctx, 2) end
          exec = exec or r
        end
        if iw then -- [ReaStack] a thin border around the card in its colour (his wish, 27 Dec 2026)
          local _, y2 = reaper.ImGui_GetCursorScreenPos(ctx) -- the start of the next line: below everything of this card
          local dl = reaper.ImGui_GetWindowDrawList(ctx)
          reaper.ImGui_DrawList_AddRect(dl, card_x1 - 1, card_y1 - 1, card_x2 + 1, y2 - 1, byp and 0x5A5A5AFF or whole and 0x8A3838FF or 0x3D7560FF, 3)
        end
        if i < #modifier_stack then reaper.ImGui_Dummy(ctx, 1, 6) end -- [ReaStack] a little space between the cards
        if hb == false then 
          table.insert(pending_removal, i) 
          exec = true
        end
        
        
        reaper.ImGui_PopID(ctx)
      end
      pop_mod_stack_theme()
      reaper.ImGui_EndListBox(ctx)
    end
    pop_listbox_theme()

    
    --Delete and reorder
    for i = 1, #pending_removal do
      table.remove(modifier_stack, pending_removal[i])
      exec = true
      focus_filter = true
    end
    for i = 1, #pending_swap do
      local swap = pending_swap[i]
      local mod = table.remove(modifier_stack, swap[1])
      table.insert(modifier_stack, swap[2], mod)
      exec = true
      focus_filter = true
    end
    

    --Execute
    if exec then
      unselect_all_items()
      local cmd_str = compile_modifier_stack(modifier_stack)
      ext_execute(cmd_str, false, true)
    end
    reaper.ImGui_EndChild(ctx)
  end
end