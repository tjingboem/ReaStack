-- @noindex

function get_slider_double(label, val, vmin, vmax)
  return {
    type = 'slider_double', 
    label = label,
    val = val, vmin = vmin, vmax = vmax,
    default_value = val
  }
end

function get_slider_int(label, val, vmin, vmax)
  return {
    type = 'slider_int', 
    label = label,
    val = val, vmin = vmin, vmax = vmax,
    default_value = val
  }
end

function get_checkbox(label, val)
  return {
    type = 'checkbox', 
    label = label,
    val = val,
    default_value = val
  }
end

function get_selector_pattern(label, inputs)
  return {
    type = 'selector',
    label = label,
    values = inputs,
    default_values = table.shallow_copy(inputs)
  }
end

function get_string_input(label, val)
  return {
    type = 'string_input', 
    label = label,
    val = val,
    default_value = val
  }
end

function get_int_input(label, val)
  return {
    type = 'int_input', 
    label = label,
    val = val,
    default_value = val
  }
end

function get_double_input(label, val)
  return {
    type = 'double_input', 
    label = label,
    val = val,
    default_value = val
  }
end

function get_empty_command()
  return {type = 'str', cmd = ''}
end

function command_is_empty(cmd)
  if cmd == nil then return true end
end

function build_command(tb)
  local t = {}
  for i = 1, #tb do
    local c = tb[i]
    if c.type == 'str' then
      table.insert(t, c.cmd)
    elseif c.type == 'gui' then
      local ctype = c.control.type
      if ctype == 'volume' then -- [ReaStack] Volume with presets, Item / Whole (volume.lua)
        table.insert(t, VolumeCtl.build(c))
      elseif ctype == 'transpose' then
        table.insert(t, TransposeCtl.build(c))
      elseif ctype == 'humanize' then
        table.insert(t, HumanizeCtl.build(c))
      elseif ctype == 'pan' then
        table.insert(t, PanCtl.build(c))
      elseif ctype == 'normalize' then
        table.insert(t, NormalizeCtl.build(c))
      elseif ctype == 'quantize' then
        table.insert(t, QuantizeCtl.build(c))
      elseif ctype == 'swing' then
        table.insert(t, SwingCtl.build(c))
      elseif ctype == 'timewarp' then
        table.insert(t, TimewarpCtl.build(c))
      elseif ctype == 'takeoffset' then
        table.insert(t, TakeOffsetCtl.build(c))
      elseif ctype == 'notelength' then
        table.insert(t, NoteLengthCtl.build(c))
      elseif ctype == 'invert' then
        table.insert(t, InvertCtl.build(c))
      elseif ctype == 'splitm' then
        table.insert(t, SplitCtl.build(c))
      elseif ctype == 'crossfade' then
        table.insert(t, XfadeCtl.build(c))
      elseif ctype == 'randpitch' then
        table.insert(t, RandPitchCtl.build(c))
      elseif ctype == 'octscatter' then
        table.insert(t, OctScatterCtl.build(c))
      elseif ctype == 'thinout' then
        table.insert(t, ThinOutCtl.build(c))
      elseif ctype == 'mutechance' then
        table.insert(t, MuteCtl.build(c))
      elseif ctype == 'reverse' then
        table.insert(t, ReverseCtl.build(c))
      elseif ctype == 'accent' then
        table.insert(t, AccentCtl.build(c))
      elseif ctype == 'gate' then
        table.insert(t, GateCtl.build(c))
      elseif ctype == 'randsource' then
        table.insert(t, RandSourceCtl.build(c))
      elseif ctype == 'playrate' then
        table.insert(t, PlayrateCtl.build(c))
      elseif ctype == 'strum' then
        table.insert(t, StrumCtl.build(c))
      elseif ctype == 'retrograde' then
        table.insert(t, RetroCtl.build(c))
      elseif ctype == 'row' then
        table.insert(t, RowCtl.build(c))
      elseif ctype == 'chanmode' then
        table.insert(t, ChanModeCtl.build(c))
      elseif ctype == 'position' then
        table.insert(t, PositionCtl.build(c))
      elseif ctype == 'snapscale' then
        table.insert(t, SnapScaleCtl.build(c))
      elseif ctype == 'checkbox' then
        if c.control.val == true then
          table.insert(t, c.cmd)
        end
      elseif ctype == 'selector' then
        local vals = c.control.values
        local str = 'sel ' .. table.concat(vals, '-')
        table.insert(t, str)
      elseif ctype == 'string_input' or ctype == 'int_input' or ctype == 'double_input' then
        table.insert(t, c.cmd .. ' ' .. c.control.val)
      else
        table.insert(t, c.cmd .. ' ' .. c.control.val)
      end
    end
  end
  return table.concat(t, ' ')
end

function reset_command(cmd)
  for i = 1, #cmd do
    local c = cmd[i]
    if c.type == 'gui' then
      if c.control.type == 'volume' then -- [ReaStack]
        VolumeCtl.reset(c.control)
      elseif c.control.type == 'transpose' then
        TransposeCtl.reset(c.control)
      elseif c.control.type == 'humanize' then
        HumanizeCtl.reset(c.control)
      elseif c.control.type == 'pan' then
        PanCtl.reset(c.control)
      elseif c.control.type == 'normalize' then
        NormalizeCtl.reset(c.control)
      elseif c.control.type == 'quantize' then
        QuantizeCtl.reset(c.control)
      elseif c.control.type == 'swing' then
        SwingCtl.reset(c.control)
      elseif c.control.type == 'timewarp' then
        TimewarpCtl.reset(c.control)
      elseif c.control.type == 'takeoffset' then
        TakeOffsetCtl.reset(c.control)
      elseif c.control.type == 'notelength' then
        NoteLengthCtl.reset(c.control)
      elseif c.control.type == 'invert' then
        InvertCtl.reset(c.control)
      elseif c.control.type == 'splitm' then
        SplitCtl.reset(c.control)
      elseif c.control.type == 'crossfade' then
        XfadeCtl.reset(c.control)
      elseif c.control.type == 'randpitch' then
        RandPitchCtl.reset(c.control)
      elseif c.control.type == 'octscatter' then
        OctScatterCtl.reset(c.control)
      elseif c.control.type == 'thinout' then
        ThinOutCtl.reset(c.control)
      elseif c.control.type == 'mutechance' then
        MuteCtl.reset(c.control)
      elseif c.control.type == 'reverse' then
        ReverseCtl.reset(c.control)
      elseif c.control.type == 'accent' then
        AccentCtl.reset(c.control)
      elseif c.control.type == 'gate' then
        GateCtl.reset(c.control)
      elseif c.control.type == 'randsource' then
        RandSourceCtl.reset(c.control)
      elseif c.control.type == 'playrate' then
        PlayrateCtl.reset(c.control)
      elseif c.control.type == 'strum' then
        StrumCtl.reset(c.control)
      elseif c.control.type == 'retrograde' then
        RetroCtl.reset(c.control)
      elseif c.control.type == 'row' then
        RowCtl.reset(c.control)
      elseif c.control.type == 'chanmode' then
        ChanModeCtl.reset(c.control)
      elseif c.control.type == 'position' then
        PositionCtl.reset(c.control)
      elseif c.control.type == 'snapscale' then
        SnapScaleCtl.reset(c.control)
      elseif c.control.type ~= 'selector' then
        c.control.val = c.control.default_value
      else
        c.control.values = c.control.default_values
      end
    end
  end
end

local input_flags =  reaper.ImGui_InputTextFlags_CharsNoBlank()
local num_flag = reaper.ImGui_InputTextFlags_CharsDecimal()
local border_color = 0xFFFFFF18
function draw_gui_from_command(c)
  local ct = c.control
  local ctype = ct.type
  if ctype == 'volume' then -- [ReaStack]
    rv = VolumeCtl.draw(c)
  elseif ctype == 'transpose' then
    rv = TransposeCtl.draw(c)
  elseif ctype == 'humanize' then
    rv = HumanizeCtl.draw(c)
  elseif ctype == 'pan' then
    rv = PanCtl.draw(c)
  elseif ctype == 'normalize' then
    rv = NormalizeCtl.draw(c)
  elseif ctype == 'quantize' then
    rv = QuantizeCtl.draw(c)
  elseif ctype == 'swing' then
    rv = SwingCtl.draw(c)
  elseif ctype == 'timewarp' then
    rv = TimewarpCtl.draw(c)
  elseif ctype == 'takeoffset' then
    rv = TakeOffsetCtl.draw(c)
  elseif ctype == 'notelength' then
    rv = NoteLengthCtl.draw(c)
  elseif ctype == 'invert' then
    rv = InvertCtl.draw(c)
  elseif ctype == 'splitm' then
    rv = SplitCtl.draw(c)
  elseif ctype == 'crossfade' then
    rv = XfadeCtl.draw(c)
  elseif ctype == 'randpitch' then
    rv = RandPitchCtl.draw(c)
  elseif ctype == 'octscatter' then
    rv = OctScatterCtl.draw(c)
  elseif ctype == 'thinout' then
    rv = ThinOutCtl.draw(c)
  elseif ctype == 'mutechance' then
    rv = MuteCtl.draw(c)
  elseif ctype == 'reverse' then
    rv = ReverseCtl.draw(c)
  elseif ctype == 'accent' then
    rv = AccentCtl.draw(c)
  elseif ctype == 'gate' then
    rv = GateCtl.draw(c)
  elseif ctype == 'randsource' then
    rv = RandSourceCtl.draw(c)
  elseif ctype == 'playrate' then
    rv = PlayrateCtl.draw(c)
  elseif ctype == 'strum' then
    rv = StrumCtl.draw(c)
  elseif ctype == 'retrograde' then
    rv = RetroCtl.draw(c)
  elseif ctype == 'row' then
    rv = RowCtl.draw(c)
  elseif ctype == 'chanmode' then
    rv = ChanModeCtl.draw(c)
  elseif ctype == 'position' then
    rv = PositionCtl.draw(c)
  elseif ctype == 'snapscale' then
    rv = SnapScaleCtl.draw(c)
  elseif ctype == 'slider_int' then
    rv, ct.val = reaper.ImGui_SliderInt(ctx, ct.label, ct.val, ct.vmin, ct.vmax)
    draw_offset_frame(border_color, ct.label, nil, SLIDER_ROUNDING)
  elseif ctype == 'slider_double' then
    rv, ct.val = reaper.ImGui_SliderDouble(ctx, ct.label, ct.val, ct.vmin, ct.vmax)
    draw_offset_frame(border_color, ct.label, nil, SLIDER_ROUNDING)
  elseif ctype == 'checkbox' then
    rv, ct.val = reaper.ImGui_Checkbox(ctx, ct.label, ct.val)
    draw_offset_frame(border_color, ct.label)
  elseif ctype == 'selector' then
    local ex = false
    
    
    --NUM INPUTS
    local r, num_inputs = reaper.ImGui_SliderInt(ctx, 'Steps', #ct.values, 1, 10)
    draw_offset_frame(border_color, ct.label, nil, SLIDER_ROUNDING)
    if r then
      if num_inputs < #ct.values then
        for i = num_inputs + 1, #ct.values do
          table.remove(ct.values, num_inputs + 1)
        end
      else
        for i = 1, num_inputs - #ct.values do
          table.insert(ct.values, 1)
        end
      end
      ex = true
    end

    
    --TOGGLES
    reaper.ImGui_PushStyleColor(ctx, reaper.ImGui_Col_FrameBg(), 0x3A3A3A8A)
    for i = 1, #ct.values do
      if i > 1 then reaper.ImGui_SameLine(ctx) end
      reaper.ImGui_PushID(ctx, i)
      local bool = ct.values[i] == 1 and true or false
      rv, bool = reaper.ImGui_Checkbox(ctx, '##sel', bool)
      draw_offset_frame_checkbox(border_color, ct.label)
      if rv then ct.values[i] = bool == true and 1 or 0 end
      ex = ex or rv
      reaper.ImGui_PopID(ctx)
    end
    reaper.ImGui_PopStyleColor(ctx)
    rv = ex
  elseif ctype == 'string_input' then
    rv, txt_inp = reaper.ImGui_InputText(ctx, ct.label, ct.val, input_flags)
    if rv then ct.val = txt_inp end
    draw_offset_frame(border_color, ct.label)
  elseif ctype == 'int_input' then
    rv, txt_inp = reaper.ImGui_InputInt(ctx, ct.label, ct.val)
    if rv then ct.val = txt_inp end
    draw_offset_frame(border_color, ct.label)
  elseif ctype == 'double_input' then
    rv, txt_inp = reaper.ImGui_InputDouble(ctx, ct.label, ct.val, 0, 0, "%.2f")
    if rv then ct.val = txt_inp end
    draw_offset_frame(border_color, ct.label)
  end
  return rv
end

function draw_cmd(cmd)
  local exec = false
  for i = 1, #cmd do
    local c = cmd[i]
    if c.type == 'gui' then
      reaper.ImGui_PushID(ctx, i)
      local r = draw_gui_from_command(c, i)
      exec = exec or r
      reaper.ImGui_PopID(ctx)
    end
  end
  return exec
end