-- @description ReaStack
-- @version 0.4.4-reastack.1
-- @author BirdBird (Item Modifiers 0.4.4); ReaStack changes: tjingboem
-- ReaStack is tjingboem's copy of BirdBird's Item Modifiers (GPL-3.0), from https://github.com/Bird-Bird/ReaScript_Testing
-- (folder Item Modifiers, version 0.4.4). Same licence. See README.md.
-- @provides
--    [nomain]libraries/functions.lua
--    [nomain]libraries/json.lua
--    [nomain]libraries/modifiers.json
--    [nomain]libraries/settings.lua
--    [nomain]libraries/builder_parser.lua
--    [nomain]libraries/command_table.lua
--    [nomain]libraries/modifiers.lua
--    [nomain]libraries/modifier_stacks.lua
--    [nomain]libraries/gui/gui_main.lua
--    [nomain]libraries/gui/gui.lua
--    [nomain]libraries/gui/gui_common.lua
--    [nomain]libraries/gui/gui_builder.lua
--    [nomain]libraries/drawing/drawlist_API.lua
--    [nomain]libraries/drawing/waveform_peaks.lua
--    [nomain]libraries/user_files/generated_scripts/example.lua
--    [nomain]libraries/user_files/modifier_stacks/Beat Chopper Stutter.modstk
--    [main]ReaStack Builder.lua
--    [nomain]libraries/functional_console/base.lua
--    [nomain]libraries/functional_console/basic_commands.lua
--    [nomain]libraries/functional_console/functions.lua
--    [nomain]libraries/functional_console/item_data.lua
--    [nomain]libraries/functional_console/macro_library.lua
--    [nomain]libraries/functional_console/random.lua
--    [nomain]libraries/functional_console/state.lua
--    [nomain]libraries/functional_console/validation.lua
--    [nomain]libraries/functional_console/user_files/user_files.txt
-- @changelog
--  + Prepare for ReaImGui updates

--LOAD FILES
window_data = {}
window_data.ctx = 'ReaStack'
window_data.style = 'main'
window_data.title = 'ReaStack'

-- [ReaStack] ReaSnap: what the Launcher hands over (instance number, project identity, settings for S), read once and
-- cleared at once, as in the other tools
reasnap_instance_number, reasnap_project_identity, reasnap_pending = nil, nil, nil
reasnap_launch_time, reasnap_closecheck_last = reaper.time_precise(), 0
do
  local ns = 'ReaSculpt_Registry'
  local num = reaper.GetExtState(ns, 'pending_ReaStack_instance_number')
  if num ~= '' then reasnap_instance_number = tonumber(num); reaper.SetExtState(ns, 'pending_ReaStack_instance_number', '', false) end
  local pid = reaper.GetExtState(ns, 'pending_ReaStack_project_identity')
  if pid ~= '' then reasnap_project_identity = pid; reaper.SetExtState(ns, 'pending_ReaStack_project_identity', '', false) end
  local pend = reaper.GetExtState(ns, 'pending_ReaStack_settings')
  if pend ~= '' then reasnap_pending = pend; reaper.SetExtState(ns, 'pending_ReaStack_settings', '', false) end
end
-- One ReaStack window per action: launched again while it runs (as S on the Launcher does), the running window closes
-- and the new one opens with what was handed over (was: REAPER's "ReaScript task control" question, which swallowed S)
if reaper.set_action_options then reaper.set_action_options(1 | 2) end
if reasnap_instance_number then window_data.title = 'ReaStack #' .. reasnap_instance_number end
window_data.imgui_title = window_data.title .. '###ReaStack' -- the same window, whatever the number
function p(msg) reaper.ShowConsoleMsg(tostring(msg)..'\n')end
dofile(reaper.GetResourcePath() .. '/Scripts/ReaTeam Extensions/API/imgui.lua')('0.6')
function debug_print(msg) if settings.debug_mode then reaper.ShowConsoleMsg(tostring(msg)..'\n') end end
function reaper_do_file(file) local info = debug.getinfo(1,'S'); local path = info.source:match[[^@?(.*[\/])[^\/]-$]]; dofile(path .. file); end

reaper_do_file('libraries/functions.lua')
reaper_do_file('libraries/json.lua')
reaper_do_file('libraries/settings.lua')
reaper_do_file('libraries/builder_parser.lua')
reaper_do_file('libraries/command_table.lua')
reaper_do_file('libraries/volume.lua') -- [ReaStack] Volume: presets, Item / Whole, ReaCat curves
reaper_do_file('libraries/modifiers.lua')
reaper_do_file('libraries/am_labels.lua') -- [ReaStack] (A), (M), (A/M) after the names
reaper_do_file('libraries/steps.lua') -- [ReaStack] Steps: every Apply kept, Back/Forward
reaper_do_file('libraries/modifier_stacks.lua')
reaper_do_file('libraries/drawing/drawlist_API.lua')
reaper_do_file('libraries/drawing/waveform_peaks.lua')


reaper_do_file('libraries/gui/gui_main.lua')
reaper_do_file('libraries/gui/gui.lua')
window_data.frame = item_modifiers_frame

-- [ReaStack] S on the ReaSnap Launcher: reopen the last Apply of the selected items' group (decided 26 Dec 2026):
-- the group goes back to the step before that Apply and the stack is loaded with its seed, so the same result is
-- previewed and every slider move changes that Apply. Done at the first frame (reastack_open_pending in gui_main.lua).
if reasnap_pending then
  local ok, st = pcall(json.decode, reasnap_pending)
  if ok and type(st) == 'table' and type(st.stack) == 'table' then reastack_open_pending = st end
end


reaper_do_file('libraries/gui/gui_common.lua')
reaper_do_file('libraries/functional_console/base.lua')
loop()