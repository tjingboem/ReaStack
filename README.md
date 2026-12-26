# ReaStack

A REAPER script for beat manipulation on items: stack modifiers (split, stutter, repeat, shuffle, nudge,
tension, select by chance or pattern, ...) on the selected items, hear the result while you move the
sliders, apply it when it is right.

ReaStack is tjingboem's copy of **Item Modifiers by BirdBird** (version 0.4.4), from
https://github.com/Bird-Bird/ReaScript_Testing (folder `Item Modifiers`, GPL-3.0; copied from commit
ae0c0d7, 26 Nov 2025; the Item Modifiers files themselves were last changed there on 28 Nov 2022).
The modifiers, the stack, the live preview and the Builder are BirdBird's work. Forum thread:
https://forum.cockos.com/showthread.php?t=266975

## What is changed

- Name and window: `ReaStack.lua` and `ReaStack Builder.lua` (were `BirdBird_Item Modifiers.lua` and
  `BirdBird_Item Modifier Builder.lua`), window titles ReaStack and ReaStack Builder, "tjingboem productions"
  in grey in the title bar.
- A generated script (Copy > as script) loads ReaStack from wherever it is installed (was a fixed BirdBird path).

Planned, one step at a time: a Seed number that can be typed and is kept; (A), (M) or (A/M) in the names of
the modifiers, after a check in REAPER, with MIDI versions where a modifier does nothing on MIDI items;
Steps (every Apply kept, Back/Forward to any earlier result); ReaSnap (Launcher, Close All, S).

## Install

Copy the folder `ReaStack` to `Scripts/tjingboem/ReaStack` in REAPER's resource folder and load
`ReaStack.lua` as an action. Needs ReaImGui (with the ReaTeam Extensions `imgui.lua` shim) and
js_ReaScriptAPI, like the original.

## Licence

GPL-3.0, as the original (see LICENSE). Original code: BirdBird. Changes: tjingboem.
