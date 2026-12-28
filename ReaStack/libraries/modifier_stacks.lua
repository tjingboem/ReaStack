-- @noindex

local info = debug.getinfo(1,'S')
local path = info.source:match[[^@?(.*[\/])[^\/]-$]]
local stack_path = path .. 'user_files/modifier_stacks/'
local scripts_path = path .. 'user_files/generated_scripts/'
local format = '.modstk'
function get_files_in_path(path, filter) 
  local files = {}
  local count = 1
  local str = ""
  if path:sub(-1,-1) ~= "/" and path:sub(-1,-1) ~= "\\" then path = path.."/" end
  reaper.EnumerateFiles(path, -1)
  local filename = ""
  while str ~= nil do
    str = reaper.EnumerateFiles(path, count-1)
    if str ~= nil and filter ~= nil then
      if str:match(filter) then
        filename = str
      end
    else
      filename = str
    end
    if filename ~= nil then files[#files+1] = filename end
    filename = nil
    count = count+1
  end
  if files[1] == '' then
    table.remove(files, 1)
  end
  return files
end

function strip_display_id_from_stack(stack)
  for i = 1, #stack do
    if stack[i].display_id then
      stack[i].display_id = nil
    end
  end
end

-- [ReaStack] a stack is saved in <project folder>/ReaStack (28 Dec 2026, his wish: it travels with the project on the USB
-- stick). While the project is not saved yet, it goes to user_files/modifier_stacks (for all projects), as before.
function project_stack_dir()
  local _, fn = reaper.EnumProjects(-1)
  if not fn or fn == '' then return nil end
  local dir = fn:match('^(.*)[/\\]')
  if not dir then return nil end
  return dir .. '/ReaStack/'
end

function save_modifier_stack(stack, name)
  local stack_new = deepcopy(stack)
  strip_display_id_from_stack(stack_new)
  name = (name or ''):gsub('[/\\:]', '-')
  if name == '' then name = 'stack' end
  local dir = project_stack_dir()
  if dir then reaper.RecursiveCreateDirectory(dir, 0) else dir = stack_path end
  local full_path = dir .. name .. format
  local new_file = io.open(full_path, 'w')
  if not new_file then reaper.ShowMessageBox('Could not write ' .. full_path, 'ReaStack', 0); return nil end
  local d = json.encode({stack = stack_new, seed = get_seed()}) -- [ReaStack] the seed goes with the stack (was: the stack alone)
  new_file:write(d)
  new_file:close()
  if forget_saved_stacks then forget_saved_stacks() end
  return full_path, dir ~= stack_path
end

function get_modifier_stacks()
  local t = {}
  local files = get_files_in_path(stack_path, format)
  for i = 1, #files do
    local f = files[i]
    local full_path = path .. f
    local trimmed_name = f:gsub('%..+', '')
    table.insert(t, {
      full_path = full_path,
      file_name = f,
      trimmed_name = trimmed_name}
    )
  end
  return t
end

function reload_stacks()
  modifier_stacks = get_modifier_stacks()
end

function reset_modifier_stack(stack)
  for i = 1, #stack do
    local mod = stack[i]
    local map = mod.map
    reset_command(map)
  end
end

function compile_modifier_stack(modifier_stack)
  local cmd_buf = {}
  for i = 1, #modifier_stack do
    if not modifier_stack[i].bypass then -- [ReaStack] a bypassed modifier stays in the stack but does nothing (28 Dec 2026)
      local mod = modifier_stack[i].map
      local cmd_str = build_command(mod)
      table.insert(cmd_buf, cmd_str)
    end
  end
  local cmd_str = table.concat(cmd_buf, ' bs ')
  if cmd_str == '' then cmd_str = 'osa' end -- all bypassed: the items as they were, selected
  return cmd_str
end

function load_modifier_stack()
  local r, file_name = reaper.GetUserFileNameForRead(project_stack_dir() or stack_path, "Load Modifier Stack", format)
  if r then
    local stack = io.open(file_name, 'r')
    if not stack then
      return false, nil
    else
      local st = stack:read("*all")
      st_json = json.decode(st)
      -- [ReaStack] a stack with its seed ({stack, seed}), or an older file with the stack alone
      if type(st_json) == 'table' and st_json.stack then return true, st_json.stack, st_json.seed end
      return true, st_json
    end
  else
    return false, nil
  end
end

local preset_invalid_error = 'No valid modifier stack preset found in clipboard.'
function get_modifier_stack_from_clipboard()
  local str = reaper.ImGui_GetClipboardText(ctx)
  local status, ret = pcall(json.decode, str)
  if not status then
    reaper.ShowMessageBox(preset_invalid_error, 'ReaStack - Error', 0)
  else
    if not ret.is_modstk then
      reaper.ShowMessageBox(preset_invalid_error, 'ReaStack - Error', 0)
    else
      return true, ret.stack, ret.seed
    end
  end
  return false, nil
end

-- [ReaStack] the generated script loads base.lua from wherever ReaStack is installed (was a fixed BirdBird path)
local function base_lua_expr()
  local base = path .. 'functional_console/base.lua'
  local res = reaper.GetResourcePath()
  if base:sub(1, #res) == res then
    return "reaper.GetResourcePath() .. " .. string.format('%q', base:sub(#res + 1))
  end
  return string.format('%q', base)
end
local script_lines = [[dofile(BASEBASE)
ext_set_seed(SEEDSEED)
local ret, err = ext_execute("CMDCMD", true)]]
function generate_lua_script_from_stack(stack)
  local cmd_str = compile_modifier_stack(stack)
  local script_str = script_lines:gsub("BASEBASE", function() return base_lua_expr() end):gsub("SEEDSEED", tostring(get_seed())):gsub("%C%M%D%C%M%D", function() return cmd_str end)
  local r, file_name = reaper.JS_Dialog_BrowseForSaveFile('Save generated script file', scripts_path, '', '.lua')
  if r == 1 then
    file_name = file_name .. '.lua'
    local new_file = io.open(file_name, 'w')
    new_file:write(script_str)
    new_file:close()
  end
end


-- [ReaStack] saved stacks under Favourites (28 Dec 2026): the .modstk files in user_files/modifier_stacks, by name.
-- Read again once a second, so a stack just saved shows at once.
local saved_cache, saved_time, saved_proj = nil, 0, nil
local function stacks_in(dir)
  local t = {}
  if not dir then return t end
  reaper.EnumerateFiles(dir, -1)
  local i = 0
  while true do
    local f = reaper.EnumerateFiles(dir, i)
    if not f then break end
    if f:sub(-#format) == format then t[#t + 1] = { name = f:sub(1, -#format - 1), path = dir .. f } end
    i = i + 1
  end
  table.sort(t, function(a, b) return a.name:lower() < b.name:lower() end)
  return t
end

-- two lists: the stacks of this project (<project>/ReaStack) and those for all projects (user_files/modifier_stacks)
function saved_stacks()
  local now = reaper.time_precise()
  local pdir = project_stack_dir()
  if saved_cache and pdir == saved_proj and now - saved_time < 1 then return saved_cache.project, saved_cache.all end
  saved_cache = { project = stacks_in(pdir), all = stacks_in(stack_path) }
  saved_time, saved_proj = now, pdir
  return saved_cache.project, saved_cache.all
end

function forget_saved_stacks() saved_cache = nil end

function read_saved_stack(file_name) -- the stack and its seed from a .modstk file
  local fh = io.open(file_name, 'r')
  if not fh then return false end
  local ok, st = pcall(json.decode, fh:read('*all'))
  fh:close()
  if not ok or type(st) ~= 'table' then return false end
  if st.stack then return true, st.stack, st.seed end
  return true, st
end

function delete_saved_stack(file_name)
  os.remove(file_name)
  saved_cache = nil
end
