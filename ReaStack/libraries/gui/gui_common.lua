-- @noindex

local FLT_MIN, FLT_MAX = reaper.ImGui_NumericLimits_Float()
local window_resize_flag = reaper.ImGui_Cond_Appearing()
local show_style_editor = false

settings = get_settings()
function settings_menu()
  reaper.ImGui_SetNextWindowSize(ctx, 154, 205, window_resize_flag)
  if reaper.ImGui_BeginPopupModal(ctx, 'Settings', nil) then
    if reaper.ImGui_Button(ctx, 'Close') then
      reaper.ImGui_CloseCurrentPopup(ctx)
    end
    reaper.ImGui_EndPopup(ctx)
  end
end

function close_context(window_is_docked)
  reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_WindowPadding(), 4, 5)
  if reaper.ImGui_BeginPopupContextItem(ctx) then
    if reaper.ImGui_MenuItem(ctx, 'Settings') then
      open_settings = true
    end
    if reaper.ImGui_MenuItem(ctx, window_is_docked and 'Undock' or 'Dock') then
      if window_is_docked then
        dock = 0
      else
        dock = settings.dock_id
      end
    end
    reaper.ImGui_EndPopup(ctx)
  end
  if open_settings then
    open_settings = false
    reaper.ImGui_OpenPopup(ctx, 'Settings')
  end
end

if show_style_editor then 
  demo = dofile(reaper.GetResourcePath() .. '/Scripts/ReaTeam Extensions/API/ReaImGui_Demo.lua')
end

function push_themes_common()
  reaper.ImGui_PushFont(ctx, font)
  push_theme()
  if show_style_editor then         
    demo.PushStyle(ctx)
    demo.ShowDemoWindow(ctx)
  end
  push_builder_theme()
end

function pop_themes_common()
  pop_builder_theme()
  if show_style_editor then
    demo.PopStyle(ctx)
  end
  pop_theme()
  reaper.ImGui_PopFont(ctx)
end

REASTACK_TITLE_PAD = 1 -- [ReaStack] vertical padding of the title bar (ImGui's default is 3)
function loop()
  push_themes_common()
    
  --WINDOW
  if dock then 
    reaper.ImGui_SetNextWindowDockID(ctx, dock)
    dock = nil 
  end
  if window_data.style == 'main' then -- [ReaStack] wider (was 568) for the wider modifier list; the stack keeps its room
    reaper.ImGui_SetNextWindowSize(ctx, 630, 775, reaper.ImGui_Cond_FirstUseEver())
    reaper.ImGui_SetNextWindowSizeConstraints(ctx, 630, 300, 10000, 10000)
  else
    reaper.ImGui_SetNextWindowSize(ctx, 568, 775, reaper.ImGui_Cond_FirstUseEver())
  end
  -- [ReaStack] the title bar can collapse the window (was NoCollapse) and has REAPER's own close button (was a custom 'x').
  -- A collapsed window returns visible = false, and then nothing may be drawn into it, so everything is inside "if visible".
  -- [ReaStack] a lower title bar: its height is the font size plus twice the vertical frame padding at Begin
  local fpx = reaper.ImGui_GetStyleVar(ctx, reaper.ImGui_StyleVar_FramePadding())
  reaper.ImGui_PushStyleVar(ctx, reaper.ImGui_StyleVar_FramePadding(), fpx, REASTACK_TITLE_PAD)
  visible, open = reaper.ImGui_Begin(ctx, window_data.imgui_title or window_data.title, true)
  reaper.ImGui_PopStyleVar(ctx)
  if reasnap_project_identity then -- [ReaStack] ReaSnap Close All
    local now = reaper.time_precise()
    if now - reasnap_closecheck_last >= 0.25 then
      reasnap_closecheck_last = now
      local raw = reaper.GetExtState('ReaSculpt_Registry', 'close_ReaStack_signal')
      if raw ~= '' then
        local sp, st = raw:match('^(.-)|([%d%.]+)$')
        st = tonumber(st)
        if sp == reasnap_project_identity and st and st > reasnap_launch_time then open = false end
      end
    end
  end
  if visible then
    window_is_docked = reaper.ImGui_IsWindowDocked(ctx)
    local dock_id = reaper.ImGui_GetWindowDockID(ctx)
    if not window_is_docked then -- "tjingboem productions", small and grey, at the right of the title bar, like his other tools
      local label = 'tjingboem productions'
      local wx, wy = reaper.ImGui_GetWindowPos(ctx)
      local ww = reaper.ImGui_GetWindowWidth(ctx)
      reaper.ImGui_PushFont(ctx, reastack_small_font)
      local lw, lh = reaper.ImGui_CalcTextSize(ctx, label)
      reaper.ImGui_PopFont(ctx)
      local th = reaper.ImGui_GetFontSize(ctx) + 2 * REASTACK_TITLE_PAD -- the height of the title bar
      reaper.ImGui_DrawList_AddTextEx(reaper.ImGui_GetForegroundDrawList(ctx), reastack_small_font, reastack_small_size,
        wx + ww - lw - 28, wy + (th - lh) * 0.5 + 1, 0x8C8C8CFF, label)
    end

    reset_scroll()
    auto_save_dock(dock_id)
    if window_is_docked then top_frame() end
    close_context(window_is_docked)
    settings_menu()

    reaper.ImGui_PopStyleVar(ctx)
    window_data.frame()
    reaper.ImGui_End(ctx)
  end
  
  pop_themes_common()
  
  if open then
    reaper.defer(loop)
  else
    reaper.ImGui_DestroyContext(ctx)
  end
end