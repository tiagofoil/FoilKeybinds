-- Load smoke test: runs every addon file in TOC order against a stub WoW API, fires ADDON_LOADED,
-- opens the window, clicks a key and checks /fkb is registered, then runs the Guide tab end to end. Catches load-time errors (a nil
-- field, a missing local) that the syntax check and the Core tests cannot see.
-- Run from repo root: luajit tests/smoke.lua
-- ponytail: the stub answers every unknown call with a stub or 0, so it only proves the code runs.

local frames = {}
local function stub(kind)
  local t = { __kind = kind, __scripts = {} }
  frames[#frames + 1] = t
  return setmetatable(t, { __index = function(_, k)
    if k:find("^Create") or k:find("^Get%u%l*Texture$") or k == "GetFontString" or k == "GetParent" then
      return function() return stub(k) end
    elseif k == "SetScript" or k == "HookScript" then
      return function(self, name, fn) self.__scripts[name] = fn end
    elseif k == "SetText" then
      return function(self, v) rawset(self, "__text", v) end
    elseif k == "GetText" then return function(self) return rawget(self, "__text") or "" end
    elseif k == "GetEffectiveScale" or k == "GetScale" then return function() return 1 end
    elseif k:find("^Get") then return function() return 0 end
    elseif k:find("^Is") or k:find("^Has") then return function() return false end
    end
    return function() end
  end })
end

local G = setmetatable({}, { __index = function(_, k) return _G[k] end })
local env = {
  CreateFrame = function(kind, name) local f = stub(kind); if name then G[name] = f end; return f end,
  CreateFont = function() return stub("Font") end, CreateColor = function() return stub("Color") end,
  UIParent = stub("UIParent"), GameTooltip = stub("GameTooltip"), MenuUtil = stub("MenuUtil"),
  Enum = { UITextureSliceMode = { Stretched = 0, Tiled = 1 } },
  UISpecialFrames = {}, SlashCmdList = {}, tinsert = table.insert, wipe = function(t) for k in pairs(t) do t[k] = nil end return t end,
  strtrim = function(s) return (s:gsub("^%s+", ""):gsub("%s+$", "")) end,
  GetCursorPosition = function() return 0, 0 end, InCombatLockdown = function() return false end,
  GetMacroIndexByName = function() return 0 end, UnitClass = function() return "Warlock", "WARLOCK" end,
  UnitName = function() return "Tester" end, GetRealmName = function() return "Realm" end,
  GetLocale = function() return "enUS" end, GameTooltip_Hide = function() end,
  SetCursor = function() end, ResetCursor = function() end, print = function() end, date = os.date,
  GetInventoryItemTexture = function() return nil end, -- empty trinket slots
}
-- Game API namespaces: every function exists and answers nothing.
local function api() return setmetatable({}, { __index = function() return function() end end }) end
for _, n in ipairs({ "C_Container", "C_Spell", "C_SpellBook", "C_Item", "C_Texture", "C_AddOns", "C_Timer" }) do env[n] = api() end
env.C_SpellBook.GetNumSpellBookSkillLines = function() return 0 end -- empty spellbook
env.Enum.SpellBookSpellBank = { Player = 0 }; env.Enum.SpellBookItemType = { Spell = 1 }
for k, v in pairs(env) do G[k] = v end
-- Any other global is nil, like an API this client does not have (the addon guards those).

local ns = {}
local toc = assert(io.open("FoilKeybinds/FoilKeybinds.toc")):read("*a")
for file in toc:gmatch("([%w_]+%.lua)") do
  local chunk = assert(loadfile("FoilKeybinds/" .. file))
  setfenv(chunk, G)
  local ok, err = pcall(chunk, "FoilKeybinds", ns)
  assert(ok, file .. ": " .. tostring(err))
end

-- The guide package is load on demand: nothing of it at login. The stub load API (loadGuides) runs its
-- files in the same world, each file with its own namespace, like the game does.
assert(rawget(G, "FoilKeybindsGuides") == nil, "guide data loaded at login")
local function loadGuides(name)
  assert(name == "FoilKeybinds_Guides", "loads " .. tostring(name))
  local gtoc = assert(io.open("FoilKeybinds_Guides/FoilKeybinds_Guides.toc")):read("*a")
  for file in gtoc:gmatch("([%w_]+%.lua)") do
    local chunk = assert(loadfile("FoilKeybinds_Guides/" .. file))
    setfenv(chunk, G)
    local ok, err = pcall(chunk, "FoilKeybinds_Guides", {})
    assert(ok, file .. ": " .. tostring(err))
  end
  return true
end

local f = assert(rawget(G, "FoilKeybindsFrame"), "main window not created")
f.__scripts.OnEvent(f, "ADDON_LOADED", "FoilKeybinds")
assert(rawget(G, "SlashCmdList").FOILKEYBINDS, "/fkb not registered")
-- A key with a cast-with spell on the plain press and a sequence on Shift.
G.FoilKeybindsDB.keys["3"] = { slots = {
  normal = { spellID = 1, name = "Corruption", kind = "harm", mouseover = true, with = { { spellID = 2, name = "Eureka!" } } },
  shift = { seq = { { spellID = 3, name = "A" }, { spellID = 4, name = "B" } }, reset = { target = true } },
} }
f.__scripts.OnShow(f)
local clicked
for _, t in ipairs(frames) do
  local label = rawget(t, "label")
  if label and rawget(label, "__text") == "3" and t.__scripts.OnClick then t.__scripts.OnClick(t); clicked = true end
end
assert(clicked, "key 3 not found")
G.SlashCmdList.FOILKEYBINDS("")
G.SlashCmdList.FOILKEYBINDS("undo")

-- Guide tab (v4): load, spec guess, picks, preview, cancel, use, undo, level-up line.
local L = ns.L
local said = {}
G.print = function(s) said[#said + 1] = s end
local function lastSaid() return said[#said] or "" end
local function same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do if not same(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end
local function click(text) -- the frame showing text that takes clicks
  for _, t in ipairs(frames) do
    if rawget(t, "__text") == text and t.__scripts.OnClick then return t.__scripts.OnClick(t) end
  end
  error("no button " .. text)
end
local function clickKey(k)
  for _, t in ipairs(frames) do
    local label = rawget(t, "label")
    if label and rawget(label, "__text") == k and t.__scripts.OnClick then return t.__scripts.OnClick(t) end
  end
  error("no key " .. k)
end
assert(same(ns.KEY_ORDER, ns.BOARD), "UI.lua LAYOUT and Core ns.BOARD drifted apart")

-- Column options (v1.2) on key 3: the Normal column's Options menu ticks its three boxes, the card's
-- Start attack box writes the key, the cast with picker offers the trinkets, and the card's pet box
-- no longer reads like the picker's "Pet: attack" row.
clickKey("3")
local rows = {}
G.MenuUtil.CreateContextMenu = function(owner, gen)
  local root = setmetatable({}, { __index = function(_, k)
    return function(_, label, isSel, setSel)
      if k == "CreateCheckbox" then rows[#rows + 1] = label; assert(isSel() == false, label .. " starts on"); setSel() end
      return stub(k)
    end
  end })
  gen(owner, root)
end
click(L.OPTIONS)
local n3 = G.FoilKeybindsDB.keys["3"].slots.normal
assert(#rows == 3 and n3.noclip and n3.keepOn and n3.stopCast, "Options menu did not set the three options")
local function clickCheck(text)
  for _, t in ipairs(frames) do
    local lbl = rawget(t, "text")
    if type(lbl) == "table" and rawget(lbl, "__text") == text and t.__scripts.OnClick then return t.__scripts.OnClick(t) end
  end
  error("no check " .. text)
end
clickCheck(L.START_ATTACK)
assert(G.FoilKeybindsDB.keys["3"].startAttack == true, "Start attack not saved")
assert(L.PET_ATTACK_KEY and L.PET_ATTACK_KEY ~= L.PET_ATTACK, "card pet box shares the picker row text")
clickCheck(L.PET_ATTACK_KEY)
clickCheck(L.WITH_ADD) -- the dashed button keeps its label on a child
local hasTrinket = false
for _, t in ipairs(frames) do if rawget(t, "__text") == L.TRINKET_1 then hasTrinket = true end end
assert(hasTrinket, "no Trinket 1 row in the cast with picker")
-- A trinket in cast with has no spell: the board badge must not ask for a spell icon, and the keycap
-- tooltip must not read its name.
local spellIcon, noSpell = ns.SpellIcon, 0
ns.SpellIcon = function(id, ...) if id == nil then noSpell = noSpell + 1 end return spellIcon(id, ...) end
clickCheck(L.TRINKET_1)
local w3 = G.FoilKeybindsDB.keys["3"].slots.normal.with
assert(w3[#w3].slot == 13, "Trinket 1 not added")
table.insert(w3, 1, table.remove(w3)) -- the board badge shows the first cast with entry
clickKey("3") -- redraws the board (the stub window reads as hidden, so ns.Refresh skips)
assert(noSpell == 0, "trinket drawn with a spell icon")
ns.SpellIcon = spellIcon
local hovered
for _, t in ipairs(frames) do
  local label = rawget(t, "label")
  if label and rawget(label, "__text") == "3" and t.__scripts.OnEnter then t.__scripts.OnEnter(t); hovered = true end
end
assert(hovered, "key 3 has no tooltip")

-- Missing package: a message, no error, tried again on the next open.
G.C_AddOns.LoadAddOn = function() return false, "MISSING" end
G.SlashCmdList.FOILKEYBINDS("guide")
assert(rawget(ns.guidePane.msg, "__text") == L.GUIDE_MISSING, "no missing-package message")
assert(ns.guide.specs == nil)

-- Talent points: Destruction has the most, so it is picked and "yours". Level 25: bracket 20-39.
G.UnitLevel = function() return 25 end
G.C_ClassTalents = { GetActiveConfigID = function() return 7 end }
local POINTS = { [11629] = 5, [11636] = 0, [11637] = 11 }
G.C_Traits = {
  GetConfigInfo = function(c) assert(c == 7); return { treeIDs = { 3 } } end,
  GetGroupDisplayInfoByTreeID = function(t)
    assert(t == 3)
    return { { groupID = 11637, displayName = "Destruction", orderIndex = 2 }, { groupID = 11629, displayName = "Affliction", orderIndex = 0 },
      { groupID = 11636, displayName = "Demonology", orderIndex = 1 } }
  end,
  GetGroupCurrencyInfo = function(c, ids) return { { currencyInfos = { { spent = POINTS[ids[1]] } } } } end,
}
G.C_AddOns.LoadAddOn = loadGuides
G.SlashCmdList.FOILKEYBINDS("guia")
assert(G.FoilKeybindsGuides and G.FoilKeybindsGuides.WARLOCK, "guide data not loaded on open")
assert(ns.guide.spec == 11637 and ns.guide.mine == 11637 and ns.guide.hasPoints, "spec guess")
assert(ns.guide.bracket == 2, "bracket guess")
assert(ns.guide.specs[1].groupID == 11629 and ns.guide.specs[3].groupID == 11637, "game order")

-- Pick Affliction 40-60. A key off the template is selected, so the preview picks its own first key.
click("Affliction")
click("40-60")
assert(ns.guide.spec == 11629 and ns.guide.bracket == 3, "picks")
clickKey("Z")
G.FoilKeybindsDB.keys.E = { slots = { normal = { name = "Life Tap", kind = "other" } } } -- no spell ID yet
local live = ns.Copy(G.FoilKeybindsDB.keys)
local data = ns.Copy(G.FoilKeybindsGuides.WARLOCK)
local liveTable = G.FoilKeybindsDB.keys

-- Preview: draws the template, writes nothing live (the slot view would fill E's ID if it read it).
G.C_Spell.GetSpellInfo = function() return { spellID = 999 } end
click(L.GUIDE_PREVIEW)
assert(ns.InPreview(), "no preview")
f.__scripts.OnShow(f)
for _, t in ipairs(frames) do if rawget(t, "label") and t.__scripts.OnEnter then t.__scripts.OnEnter(t) end end
clickKey("Q") -- read-only: no selection, no edit
assert(G.FoilKeybindsDB.keys == liveTable and same(live, G.FoilKeybindsDB.keys), "preview wrote the live keys")
assert(G.FoilKeybindsDB.keys.BUTTON4 == nil, "preview created a live key")
G.C_Spell.GetSpellInfo = function() end
click(L.PREVIEW_CANCEL)
assert(not ns.InPreview(), "cancel")
assert(same(live, G.FoilKeybindsDB.keys) and G.FoilKeybindsDB.keys.BUTTON4 == nil, "cancel changed the live keys")

-- Leaving the Keys tab cancels.
click(L.GUIDE_PREVIEW)
G.SlashCmdList.FOILKEYBINDS("config")
assert(not ns.InPreview(), "leaving the tab did not cancel")

-- Preview open: master switch and Reset all are off, /fkb apply, undo and reset do nothing.
G.SlashCmdList.FOILKEYBINDS("guide")
click(L.GUIDE_PREVIEW)
local db = G.FoilKeybindsDB
for _, cmd in ipairs({ "apply", "undo", "reset" }) do
  G.SlashCmdList.FOILKEYBINDS(cmd)
  assert(lastSaid() == L.PREVIEW_BUSY or lastSaid():find(L.PREVIEW_BUSY, 1, true), "/fkb " .. cmd .. " ran in a preview")
end
assert(ns.InPreview() and same(live, db.keys), "a slash command changed the preview or the keys")

-- Use with spell names not loaded yet: data requested, nothing saved, the preview stays for the next click.
local asked = {}
G.C_Spell.RequestLoadSpellData = function(id) asked[#asked + 1] = id end
click(L.PREVIEW_USE)
assert(lastSaid():find(L.TEMPLATE_LOADING, 1, true), "no loading line")
assert(#asked > 0 and ns.InPreview() and same(live, db.keys) and db.guide == nil, "used a layout without its names")

-- Names loaded (the client answers them, here upper case): template keys live with the names of now,
-- old keys in the undo slot, used template saved; Undo has its own line.
local names = {}
local function collect(t)
  if t.spellID and t.name then names[t.spellID] = t.name:upper() end
  for _, v in pairs(t) do if type(v) == "table" then collect(v) end end
end
collect(G.FoilKeybindsGuides.WARLOCK)
G.C_Spell.GetSpellName = function(id) return names[id] end
click(L.PREVIEW_USE)
assert(not ns.InPreview())
assert(db.keys.R and db.keys.R.slots.normal.name == "SHADOW BOLT", "template not used with the loaded names")
assert(db.keys.BUTTON4.slots.normal.seq[2].name == "SIPHON LIFE" and db.keys.BUTTON4.slots.normal.reset.combat, "sequence not used")
assert(db.guide.groupID == 11629 and db.guide.bracket == 3 and db.guide.told == 3 and db.guide.name == "Affliction")
assert(lastSaid():find(L.TEMPLATE_USED:format("Affliction", "40-60"), 1, true), "no use line")
assert(same(data, G.FoilKeybindsGuides.WARLOCK), "the guide data changed")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(lastSaid():find(L.TEMPLATE_UNDONE, 1, true), "undo line")
assert(same(live, db.keys) and db.guide == nil and db.copyUndo == nil, "undo did not bring the old keys back")

-- Two layouts used before Apply: Undo still brings the player's own keys back, not the first layout.
click(L.GUIDE_PREVIEW); click(L.PREVIEW_USE)
click("20-39"); click(L.GUIDE_PREVIEW); click(L.PREVIEW_USE)
assert(db.guide.bracket == 2, "second layout not used")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(same(live, db.keys) and db.guide == nil and db.copyUndo == nil, "undo after two layouts lost the own keys")

-- Use, Apply, fight, then Undo (the bug of 2026-11-20): the own keys come back, and they were auto-saved.
click(L.GUIDE_PREVIEW); click(L.PREVIEW_USE)
local tpl = ns.Copy(db.keys)
local function isSaved(keys) for _, s in ipairs(db.saved or {}) do if same(keys, s.keys) then return true end end end
assert(isSaved(live), "own keys not auto-saved before Use")
for _, n in ipairs({ "GetNumMacros", "CreateMacro", "EditMacro", "GetBindingAction", "SetBinding", "SaveBindings",
  "GetCurrentBindingSet", "GetActionInfo", "GetActionText", "PickupAction", "PickupMacro", "PlaceAction", "ClearCursor",
  "GetBindingKey", "GetMacroInfo", "GetBindingName", "DeleteMacro", "GetCursorInfo", "PickupSpell", "PickupItem" }) do
  if not rawget(G, n) then G[n] = function() return 0 end end
end
G.GetNumMacros = function() return 0, 0 end
G.GetBindingAction, G.GetActionInfo, G.GetActionText, G.GetMacroInfo, G.GetCursorInfo = function() return "" end,
  function() end, function() end, function() end, function() end
G.CreateMacro = function() return 1 end
ns.Apply()
click(OKAY or "OK")
assert(db.copyUndoLive, "Apply did not run")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(same(live, db.keys) and db.copyUndo == nil, "undo after Apply lost the own keys")
assert(isSaved(tpl), "keys replaced by Undo not auto-saved")
-- After Apply the next replace starts a fresh backup: Undo goes one step back, not to older keys.
click(L.GUIDE_PREVIEW); click(L.PREVIEW_USE)
db.copyUndoLive = true -- as after an Apply
click("20-39"); click(L.GUIDE_PREVIEW); click(L.PREVIEW_USE)
G.SlashCmdList.FOILKEYBINDS("undo")
assert(same(tpl, db.keys), "undo after Apply then Use did not bring the applied keys back")
G.SlashCmdList.FOILKEYBINDS("undo") -- no backup left: keys stay
assert(same(tpl, db.keys))
-- Save, load, delete.
db.keys = ns.Copy(live)
local n0 = #db.saved
ns.SaveCurrent()
local mineSet = db.saved[1]
assert(#db.saved == n0 + 1 and not mineSet.auto and same(live, mineSet.keys), "save")
db.keys = ns.Copy(tpl)
ns.LoadSaved(mineSet)
assert(same(live, db.keys) and db.keys ~= mineSet.keys, "load")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(same(tpl, db.keys), "undo after load")
-- Named save, rename, overwrite; an empty name falls back to the date name.
ns.SaveCurrent("  Raid keys ")
assert(db.saved[1].name == "Raid keys" and not db.saved[1].auto, "named save")
ns.RenameSaved(db.saved[1], "")
assert(db.saved[1].name:find(L.SAVED_NAME:format(""), 1, true) == 1, "empty rename keeps a name")
ns.DeleteSaved(db.saved[1])
db.keys = ns.Copy(tpl)
ns.OverwriteSaved(mineSet)
assert(same(tpl, mineSet.keys) and mineSet.keys ~= db.keys, "overwrite")
-- A renamed auto set is the player's own: 11 more auto-saves do not drop it.
local auto = { name = "auto", keys = { Q = { slots = { normal = { spellID = 9 } } } }, auto = true }
table.insert(db.saved, 1, auto)
ns.RenameSaved(auto, "Keep me")
for i = 1, ns.MAX_AUTO + 1 do ns.PushSaved(db.saved, { name = "a" .. i, keys = { [tostring(i)] = { slots = { normal = { spellID = i } } } }, auto = true }) end
local kept
for _, s in ipairs(db.saved) do kept = kept or s == auto end
assert(kept and auto.name == "Keep me" and not auto.auto, "renamed auto set dropped")
ns.DeleteSaved(auto)
ns.DeleteSaved(mineSet)
for _, s in ipairs(db.saved) do assert(s ~= mineSet, "delete") end
db.keys, db.guide, db.applied = ns.Copy(live), nil, {} -- the stub Apply's macros are not in this world

-- Respec with the window open: the points are read again on SPELLS_CHANGED, the picks stay.
POINTS[11629], POINTS[11637] = 20, 0
f.__scripts.OnEvent(f, "SPELLS_CHANGED")
click("40-60")
assert(ns.guide.mine == 11629 and ns.guide.spec == 11629 and ns.guide.bracket == 3, "yours did not follow the respec")
-- One group's points failing keeps the list, names and order.
local cur = G.C_Traits.GetGroupCurrencyInfo
G.C_Traits.GetGroupCurrencyInfo = function(c, ids) if ids[1] == 11636 then error("no points") end return cur(c, ids) end
local specs = ns.ReadSpecs(G.FoilKeybindsGuides.WARLOCK)
assert(#specs == 3 and specs[1].groupID == 11629 and specs[1].spent == 20 and specs[2].spent == 0, "one failing group dropped the specs")
G.C_Traits.GetGroupCurrencyInfo = cur

-- Level-up line: 1-19 layout used at level 25 (bracket 2 already reached), told once at 40.
local ev
for _, t in ipairs(frames) do
  local fn = t.__scripts.OnEvent
  if fn and debug.getinfo(fn).source:find("Game.lua", 1, true) then ev = t end
end
click("1-19")
click(L.GUIDE_PREVIEW)
click(L.PREVIEW_USE)
assert(db.guide.bracket == 1 and db.guide.told == 2)
local n = #said
ev.__scripts.OnEvent(ev, "PLAYER_LEVEL_UP", 39)
assert(#said == n, "level-up line inside the bracket")
ev.__scripts.OnEvent(ev, "PLAYER_LEVEL_UP", 40)
assert(#said == n + 1 and lastSaid():find(L.GUIDE_LEVELUP:format(40, "Affliction", "40-60"), 1, true), "no level-up line")
ev.__scripts.OnEvent(ev, "PLAYER_LEVEL_UP", 41)
assert(#said == n + 1, "level-up line twice")

-- Copy from with no pending undo: the level-up line stops,
-- Undo brings the layout's keys and its used template back.
db.copyUndo, db.copyUndoGuide = nil, nil
local used, mine = db.guide, ns.Copy(db.keys)
G.FoilKeybindsAccount.WARLOCK = { ["Other-Realm"] = { V = { slots = {} } } }
ns.CopyFrom("Other-Realm")
assert(db.guide == nil and db.keys.V, "copy kept the used template")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(db.guide == used and same(mine, db.keys) and lastSaid():find(L.COPY_UNDONE, 1, true), "copy undo")

-- Wizard (v5): first-open hint once, Build my layout, pick, swap, Back, Skip, blocked key, Use all
-- suggestions, Use (only a Use that went through saves), Undo, second run preselects, Cancel, cheat once.
local function showing(text) -- a frame was given exactly this text
  for _, t in ipairs(frames) do if rawget(t, "__text") == text then return true end end
end
local function label() return rawget(ns.keyCard.label, "__text") or "" end
local function sameKeys(a, b) -- empty setups do not count (the selected key gets one when the preview ends)
  local function filled(k) local o = {}; for key, s in pairs(k) do if next(s.slots) then o[key] = s end end; return o end
  return same(filled(a), filled(b))
end
local backup0 = ns.Copy(db.backup)
db.keys, db.guide, db.applied, db.wizard, db.copyUndo, db.copyUndoGuide, db.copyUndoLive, db.saved = {}, nil, {}, nil, nil, nil, nil, nil
ns.guide.hint = nil
G.SlashCmdList.FOILKEYBINDS("")
assert(f.tab == "guide" and ns.guide.hint == L.WIZARD_HINT and showing(L.WIZARD_HINT), "first /fkb: no Guide tab with the hint")
assert(db.wizard.seen, "seen flag not saved")
ns.guide.hint = nil -- the window closed (the stub does not run the Guide's OnHide hook)
G.SlashCmdList.FOILKEYBINDS("")
assert(f.tab == "keys" and ns.guide.hint == nil, "the hint came twice")
G.SlashCmdList.FOILKEYBINDS("assistente")
assert(f.tab == "guide" and ns.guide.hint == L.WIZARD_STEP1, "/fkb assistente")

-- Saved picks from before v6 map the old guide keys: dropped once when the wizard starts.
db.wizard.picks = { [11629] = { ["1"] = "R" } }
click("Affliction"); click("20-39")

-- Affliction 20-39: 11 groups, step 1 is the Guide tab. The first step is the main attack on Mouse 4, selected,
-- with the no side buttons line; the wand on Mouse 5 comes next.
db.keys = { Q = { slots = { normal = { spellID = 686, name = "Shadow Bolt", kind = "harm" } } } }
local own = ns.Copy(db.keys)
click(L.WIZARD_BUILD)
local w = ns.WizardState()
local M4, M5 = L.KEY_BUTTON4, L.KEY_BUTTON5
assert(w and ns.InPreview() and f.tab == "keys", "Build my layout did not start the wizard")
assert(db.wizard.picks == nil and not w.saved, "old picks not dropped")
assert(#w.steps == 10 and w.steps[1].key == "BUTTON4" and w.steps[2].key == "BUTTON5" and showing(L.WIZARD_STEP:format(2, 11)), "steps")
assert(showing(L.MEANING_main) and showing(L.WHY_main) and showing(L.WIZARD_ALL), "step bar texts")
assert(showing(L.WIZARD_NO_SIDE:format("1")), "no side buttons line on the main step")
assert(label():find(L.KEY:format(M4), 1, true), "current group not selected")
-- Pick a free key: the group moves, the board shows it, nothing live.
clickKey("Z")
assert(w.map.BUTTON4 == "Z" and showing(L.WIZARD_KEY:format("Z")) and label():find(L.KEY:format("Z"), 1, true), "pick")
assert(sameKeys(own, db.keys), "a pick wrote the live keys")
-- Next: the wand on Mouse 5. A taken key: the two trade, one chat line.
click(L.WIZARD_NEXT)
assert(w.i == 2 and showing(L.MEANING_wand) and showing(L.WIZARD_NO_SIDE:format("2")), "next")
clickKey("Z")
assert(w.map.BUTTON5 == "Z" and w.map.BUTTON4 == "BUTTON5", "swap")
assert(lastSaid():find(L.WIZARD_MOVED:format(L.MEANING_wand, "Z") .. ", " .. L.WIZARD_MOVED:format(L.MEANING_main, M5), 1, true), "swap line")
-- Back shows the main attack on its new key; Skip leaves the wand out.
click(L.WIZARD_BACK)
assert(w.i == 1 and showing(L.WIZARD_KEY:format(M5)), "back")
click(L.WIZARD_NEXT); click(L.WIZARD_SKIP)
assert(w.i == 3 and w.map.BUTTON5 == false, "skip")
click(L.WIZARD_BACK) -- a left-out group: no key selected on the board
assert(w.i == 2 and label() == L.PICK_KEY and showing(L.WIZARD_KEY_OUT), "skipped step highlights a key")
click(L.WIZARD_NEXT)
assert(w.steps[3].key == "E", "crowd control is step 3")
clickKey("W") -- movement keys: blocked, the bar says why
assert(w.map.E == "E" and showing(L.WIZARD_BLOCKED_move), "W not blocked")
-- Plain Space for a group with a plain press: nothing moves, the bar says why.
clickKey(L.KEY_SPACE)
assert(w.map.E == "E" and showing(L.WIZARD_BLOCKED_space), "blocked key")
click(L.WIZARD_ALL)
assert(w.i == 11 and ns.InPreview(), "use all suggestions ended the preview")
-- The done page lists the macros Apply will write, and the left-out group.
local function showingPart(part)
  for _, t in ipairs(frames) do local v = rawget(t, "__text"); if type(v) == "string" and v:find(part, 1, true) then return true end end
end
assert(showing(L.WIZARD_DONE) and showing(L.WIZARD_DONE_STEP) and showingPart("#showtooltip"), "no macros on the done page")
assert(showing(L.WIZARD_LEFT_OUT:format(L.MEANING_wand)), "left-out group not listed")
clickKey("Z") -- past the last step: read only
assert(w.map.X == "X" and w.map.BUTTON4 == "BUTTON5" and sameKeys(own, db.keys))
click(L.WIZARD_BACK); assert(w.i == 10 and showing(L.WIZARD_STEP:format(11, 11)), "back from the done page")
click(L.WIZARD_NEXT); assert(w.i == 11)
-- Use while spell names load: nothing saved, the preview stays.
local nameFn = G.C_Spell.GetSpellName
G.C_Spell.GetSpellName = function() end
click(L.PREVIEW_USE)
assert(ns.InPreview() and sameKeys(own, db.keys) and not db.wizard.picks and not db.wizard.cheatOnce, "a loading Use saved")
G.C_Spell.GetSpellName = nameFn
-- Use: the built layout is live (main attack on Mouse 5, wand out), old keys auto-saved, picks saved.
-- Bars & keybinds is OFF here, so Use asks to turn it ON (without it the keys would not change in game).
local popup0, asked = ns.Popup, nil
ns.Popup = function(title, ...) asked = title; return popup0(title, ...) end
click(L.PREVIEW_USE)
ns.Popup = popup0
assert(asked == L.MANAGE_ON_TITLE and not db.manage, "Use with Bars & keybinds OFF did not ask to turn it ON")
assert(not ns.InPreview() and ns.WizardState() == nil, "Use did not end the wizard")
assert(db.keys.BUTTON5.slots.normal.seq[1].name == "BANE OF AGONY" and db.keys.BUTTON4 == nil
  and sameKeys({}, { Z = db.keys.Z }), "built layout not used")
assert(db.keys.Q.slots.normal.name == "CURSE OF WEAKNESS" and db.keys.V.slots.normal.item == "HSPOT", "a group lost its key")
assert(isSaved(own), "own keys not auto-saved")
assert(db.guide.wizard and db.guide.groupID == 11629 and db.guide.bracket == 2, "used template not marked")
local picks = db.wizard.picks[11629]
assert(picks.BUTTON4 == "BUTTON5" and picks.BUTTON5 == false and picks.R == "R" and db.wizard.cheatOnce, "picks not saved")
assert(db.wizard.picksVersion == ns.PICKS_VERSION, "picks saved without the version")
assert(lastSaid():find(L.TEMPLATE_USED:format("Affliction", "20-39"), 1, true), "no use line")
G.SlashCmdList.FOILKEYBINDS("undo")
assert(sameKeys(own, db.keys), "undo after the wizard")
assert(db.wizard.cheatOnce == nil and ns.guide.hint == nil, "undo kept the cheat sheet flag, or Use kept the step 1 hint")

-- Second run, 40-60: the saved picks preselect every step. Cancel, leaving the tab and closing change nothing.
click("40-60"); click(L.WIZARD_BUILD)
w = ns.WizardState()
assert(w.saved and w.map.BUTTON4 == "BUTTON5" and w.map.BUTTON5 == false and showing(L.WIZARD_ALL_MINE), "no preselected picks")
assert(showing(L.WIZARD_KEY:format(M5)), "first step does not show the saved key")
clickKey("X")
click(L.PREVIEW_CANCEL)
assert(not ns.InPreview() and ns.WizardState() == nil and sameKeys(own, db.keys) and db.wizard.picks[11629].BUTTON4 == "BUTTON5", "cancel")
G.SlashCmdList.FOILKEYBINDS("guide"); click(L.WIZARD_BUILD); G.SlashCmdList.FOILKEYBINDS("config")
assert(ns.WizardState() == nil and not ns.InPreview(), "leaving the tab did not end the wizard")
G.SlashCmdList.FOILKEYBINDS("guide"); click(L.WIZARD_BUILD); f.__scripts.OnHide(f)
assert(ns.WizardState() == nil and not ns.InPreview() and sameKeys(own, db.keys), "closing the window did not end the wizard")

-- Use from the second run, then Apply: the cheat sheet opens once, the flag clears.
local cheat = {}
local toggle = ns.ToggleCheat
ns.ToggleCheat = function(v) cheat[#cheat + 1] = v end
G.SlashCmdList.FOILKEYBINDS("guide"); click(L.WIZARD_BUILD); click(L.WIZARD_ALL_MINE); click(L.PREVIEW_USE)
assert(db.keys.BUTTON5 and db.guide.bracket == 3 and db.wizard.cheatOnce, "second Use")
ns.Apply(); click(OKAY or "OK")
assert(#cheat == 1 and cheat[1] == true and db.wizard.cheatOnce == nil, "cheat sheet not shown once after Apply")
ns.Apply(); click(OKAY or "OK")
assert(#cheat == 1, "cheat sheet shown twice")
ns.ToggleCheat = toggle
-- Level-up line names /fkb wizard for a wizard layout (used 1-19 at level 25, told at 40).
click("1-19"); click(L.WIZARD_BUILD); click(L.WIZARD_ALL_MINE); click(L.PREVIEW_USE)
local n0 = #said
ev.__scripts.OnEvent(ev, "PLAYER_LEVEL_UP", 40) -- the item swap may add its own line after it
assert((said[n0 + 1] or ""):find(L.WIZARD_LEVELUP:format(40, "Affliction", "40-60"), 1, true), "no wizard level-up line")

-- Apply writes a sequence with the steps the character knows (one known: a plain cast); the stored keys
-- keep every step, and a spell learned later comes in on LEARNED_SPELL_IN_SKILL_LINE (the macro rebuilt from the snapshot).
local macros, byName = {}, {}
G.GetMacroIndexByName = function(n) return byName[n] or 0 end
G.CreateMacro = function(n, _, body) macros[#macros + 1] = body; byName[n] = #macros; return #macros end
G.EditMacro = function(i, _, _, body) macros[i] = body end
G.GetMacroBody = function(i) return macros[i] end
local known = { [348] = true }
G.C_SpellBook.IsSpellKnown = function(id) return known[id] == true end
local SEQ = { seq = { { spellID = 348, name = "Immolate", kind = "harm" }, { spellID = 172, name = "Corruption", kind = "harm" },
  { spellID = 980, name = "Bane of Agony", kind = "harm" } }, reset = { target = true, combat = true } }
db.keys, db.applied, db.wizard = { BUTTON4 = { slots = { normal = ns.Copy(SEQ) } } }, {}, nil
ns.Apply(); click(OKAY or "OK")
local body = macros[byName[ns.MacroName("BUTTON4")]]
assert(body and body:find("/cast Immolate", 1, true) and not body:find("castsequence", 1, true), "one known step: " .. tostring(body))
assert(#db.keys.BUTTON4.slots.normal.seq == 3 and #db.applied.BUTTON4.slots.normal.seq == 3, "Apply cut the stored sequence")
known[172] = true
ev.__scripts.OnEvent(ev, "LEARNED_SPELL_IN_SKILL_LINE")
body = macros[byName[ns.MacroName("BUTTON4")]]
assert(body:find("reset=target/combat Immolate, Corruption", 1, true) and not body:find("Agony", 1, true), "learned step not in: " .. body)
G.GetMacroIndexByName, G.C_SpellBook.IsSpellKnown = function() return 0 end, nil

-- Drag key 2 onto key 3: the two keys trade all their slots (3 was empty), Undo trades them back.
local function keyBtn(k)
  for _, t in ipairs(frames) do
    local label = rawget(t, "label")
    if label and rawget(label, "__text") == k and t.__scripts.OnDragStart then return t end
  end
  error("no draggable key " .. k)
end
db.keys = { ["2"] = { slots = { normal = { spellID = 635, name = "Holy Light", kind = "help" } } } }
local k2, k3 = keyBtn("2"), keyBtn("3")
k2.__scripts.OnDragStart(k2)
k3.IsMouseOver = function() return true end
k2.__scripts.OnDragStop(k2)
k3.IsMouseOver = nil
assert(db.keys["3"] and db.keys["3"].slots.normal.name == "Holy Light" and not db.keys["2"], "key drag did not swap")
ns.UndoStep()
assert(db.keys["2"].slots.normal.name == "Holy Light" and not db.keys["3"], "undo did not swap back")
-- Macros tab: a ready macro goes on a key column (menu, popups, Undo); a copy only one opens the copy box.
names[686], names[688] = "SHADOW BOLT", "SUMMON IMP"
G.FoilKeybindsMacros = { WARLOCK = {
  { name = { en = "Test ready", ptBR = "Teste" }, why = { en = "Why", ptBR = "Por que" }, source = "Test",
    slot = { spellID = 686, name = "Shadow Bolt", stopCast = true }, key = { startAttack = true } },
  { name = { en = "Test copy", ptBR = "Copia" }, why = { en = "Why", ptBR = "Por que" }, source = "Test",
    text = "/cast [@pet,dead] {688}", names = { [688] = "Summon Imp" } },
} }
db.keys = {}
ns.OpenWindow("macros")
assert(ns.macros.pick == 1, "first macro not picked")
local copied
local CopyBox = ns.CopyBox
ns.CopyBox = function(_, text) copied = text end
click("Test copy"); click(L.MACROS_COPY_BTN)
assert(copied == "/cast [@pet,dead] SUMMON IMP", "copy text: " .. tostring(copied))
ns.CopyBox = CopyBox
ns.CopyBox(L.COPY_TITLE, copied) -- the real box builds
local menuRows
G.MenuUtil.CreateContextMenu = function(owner, gen)
  menuRows = {}
  local root = setmetatable({}, { __index = function(_, k)
    return function(_, label, fn) if k == "CreateButton" then menuRows[label] = fn end; return stub(k) end
  end })
  gen(owner, root)
end
local popped
local Popup = ns.Popup
ns.Popup = function(title, text, buttons) popped = { title = title, text = text, buttons = buttons } end
local function startPlace() ns.OpenWindow("macros"); click("Test ready"); click(L.MACROS_PLACE); popped = nil end
startPlace(); clickKey("3")
menuRows[L.PLACE_EMPTY:format(L.SLOT_normal)]()
local n = db.keys["3"] and db.keys["3"].slots.normal
assert(not popped and n and n.name == "SHADOW BOLT" and n.stopCast and db.keys["3"].startAttack, "macro not placed on the empty key")
startPlace(); clickKey("3")
menuRows[L.PLACE_FULL:format(L.SLOT_normal, "SHADOW BOLT")]()
assert(popped and popped.title == L.PLACE_TITLE, "no replace popup")
db.keys["4"] = { slots = { shift = { spellID = 2, name = "Heal", kind = "help" } } }
startPlace(); clickKey("4")
menuRows[L.PLACE_EMPTY:format(L.SLOT_normal)]()
assert(popped and popped.title == L.PLACE_FLAG_TITLE, "no key flag popup")
assert(not db.keys["4"].slots.normal, "placed before the answer")
popped.buttons[1][2]()
assert(db.keys["4"].slots.normal and db.keys["4"].startAttack, "not placed after the answer")
ns.UndoStep()
assert(not db.keys["4"].slots.normal and not db.keys["4"].startAttack, "Undo did not take the macro back")
-- A stale question: asked in one pick, answered after a new pick started, places nothing.
startPlace(); clickKey("3")
menuRows[L.PLACE_FULL:format(L.SLOT_normal, "SHADOW BOLT")]()
local stale = popped
startPlace()
db.keys["3"].slots.normal.name = "KEEP"
stale.buttons[1][2]()
assert(db.keys["3"].slots.normal.name == "KEEP", "a stale popup placed the macro")
-- A rank pin with no rank text and spell data not in yet waits instead of using the top rank.
G.FoilKeybindsMacros.WARLOCK[3] = { name = { en = "Test rank", ptBR = "Grau" }, why = { en = "Why", ptBR = "Por que" },
  source = "Test", text = "/cast {686:rank}", names = { [686] = "Shadow Bolt" } }
G.C_Spell.IsSpellDataCached = function() return false end
copied = nil; ns.CopyBox = function(_, text) copied = text end
ns.OpenWindow("macros"); click("Test rank"); click(L.MACROS_COPY_BTN)
assert(copied == nil, "copied a rank macro before its rank text loaded")
G.C_Spell.IsSpellDataCached = nil; ns.CopyBox = CopyBox
startPlace(); ns.OpenWindow("settings"); ns.OpenWindow("keys")
menuRows = nil; clickKey("5")
assert(menuRows == nil, "the pick did not end when the tab changed")
ns.Popup = Popup
-- Target key: groups (quest, near, seen), key capture, board key refused, bound key asks, combat waits,
-- Turn off and Reset all give the old binding back.
local binds = {}
local MacroIndex0 = G.GetMacroIndexByName
G.GetMacroIndexByName = function(n) return byName[n] or 0 end
G.GetBindingAction = function(k) return binds[k] or "" end
G.SetBinding = function(k, v) binds[k] = v end
G.SetBindingMacro = function(k, m) binds[k] = "MACRO " .. m end
G.DeleteMacro = function(i) macros[i] = nil; for n, j in pairs(byName) do if j == i then byName[n] = nil end end end
G.GetBindingName = function(a) return a end
local unitNames = { nameplate1 = "Murloc Raider", mouseover = "Young Wolf" }
G.UnitExists = function(u) return not tostring(u):find("^nameplate") or unitNames[u] ~= nil end
G.UnitIsPlayer = function() return false end
G.UnitCanAttack = function() return true end
local UnitName0 = G.UnitName
G.UnitName = function(u) return unitNames[u] or UnitName0(u) end
G.C_Map = { GetBestMapForUnit = function() return 52 end }
G.C_NamePlate = { GetNamePlates = function() return { {} } end } -- in game the frames gave no token: read the units
G.QUEST_MONSTERS_KILLED = "%s slain: %d/%d"
G.C_QuestLog = { GetNumQuestLogEntries = function() return 2 end,
  GetInfo = function(i) return i == 1 and { isHeader = true } or { questID = 7 } end,
  GetQuestObjectives = function() return { { type = "monster", finished = false, text = "Coyote slain: 2/10" },
    { type = "item", finished = false, text = "Bandana: 1/5" } } end }
ns.TargetEvent("UPDATE_MOUSEOVER_UNIT")
assert(G.FoilKeybindsAccount.seen[52]["Young Wolf"], "mouseover mob not learned")
G.SlashCmdList.FOILKEYBINDS("alvo")
local tg = ns.target.groups
assert(tg[1].id == "quest" and tg[1].names[1] == "Coyote" and tg[2].names[1] == "Murloc Raider"
  and tg[3].names[1] == "Young Wolf", "target groups")
click("Coyote")
assert(ns.target.capturing and ns.target.capturing[1] == "Coyote", "no key step")
ns.TargetKey("G")
assert(not db.target and ns.target.capturing[1] == "Coyote", "board key taken, or the key step ended")
ns.TargetKey("F5")
local function body() return macros[byName["Target FK"] or 0] or "" end
assert(db.target and db.target.key == "F5" and binds.F5 == "MACRO Target FK" and body():find("/targetexact [noexists] Coyote", 1, true), "target key not set")
click("Murloc Raider") -- a key is set: the mob joins the list, after Coyote
assert(binds.F5 == "MACRO Target FK" and body():find("Coyote\n/cleartarget [dead]\n/targetexact [noexists] Murloc Raider", 1, true), "mob not added")
assert(ns.target.groups[1].id == "picked" and #ns.target.groups[1].names == 2, "no picked group")
click("Coyote") -- a picked mob: out of the list
assert(not body():find("Coyote", 1, true) and body():find("Murloc Raider", 1, true), "picked mob not removed")
click("Murloc Raider") -- the last one: the key stays, the list is empty
assert(binds.F5 == "MACRO Target FK" and not body():find("targetexact", 1, true) and db.target.key == "F5", "empty list lost the key")
click("Coyote"); click("Murloc Raider")
assert(body():find("Coyote", 1, true) and body():find("Murloc Raider", 1, true), "the empty key did not take new mobs")
db.target.names = { "Coyote Packleader", "Young Goretusk", "Harvest Watcher", "Defias Bandit" }
click("Young Wolf") -- too long for 255
assert(#db.target.names == 4 and ns.target.msg == L.TARGET_FULL, "a name past the macro limit was added")
db.target.names = { "Murloc Raider" }; ns.target.msg = nil
binds.F6 = "ACTIONBUTTON6"
local tpop
local Popup0 = ns.Popup
ns.Popup = function(_, _, buttons) tpop = buttons end
click(L.TARGET_CHANGE_KEY); ns.TargetKey("F6")
assert(tpop and binds.F6 == "ACTIONBUTTON6", "a bound key did not ask first")
tpop[1][2]()
assert(binds.F6 == "MACRO Target FK" and (binds.F5 or "") == "", "key change did not give F5 back")
G.InCombatLockdown = function() return true end
click("Young Wolf"); click("Coyote") -- two picks in one fight: both wait
assert(not body():find("Young Wolf", 1, true), "macro changed in combat")
G.InCombatLockdown = function() return false end
ns.TargetEvent("PLAYER_REGEN_ENABLED")
assert(body():find("Young Wolf", 1, true) and body():find("Coyote", 1, true), "picks not all done after combat")
click(L.TARGET_OFF_BTN)
assert(not db.target and binds.F6 == "ACTIONBUTTON6" and not byName["Target FK"], "Turn off")
-- Enter: an exact name wins over the first match ("Wolf" seen, "Timber Wolf" in quests).
G.FoilKeybindsAccount.seen[52]["Wolf"] = true
G.C_QuestLog.GetQuestObjectives = function() return { { type = "monster", finished = false, text = "Timber Wolf slain: 0/5" } } end
ns.target.capturing = nil
G.SlashCmdList.FOILKEYBINDS("alvo")
local sbox
for _, t in ipairs(frames) do if t.__scripts.OnEnterPressed and rawget(t, "hint") then sbox = t end end
sbox:SetText("Wolf"); sbox.__scripts.OnTextChanged(sbox); sbox.__scripts.OnEnterPressed(sbox)
assert(ns.target.capturing[1] == "Wolf", "Enter did not take the exact name: " .. tostring(ns.target.capturing[1]))
ns.target.capturing = nil; sbox:SetText("")
-- Enter with a picked name: the typed text adds its match, the picked name stays.
ns.SetTarget({ "Coyote" }, "F5")
sbox:SetText("mur"); G.SlashCmdList.FOILKEYBINDS("alvo"); sbox.__scripts.OnEnterPressed(sbox)
assert(db.target.names[1] == "Coyote" and db.target.names[2] == "Murloc Raider", "Enter took a picked name: " .. table.concat(db.target.names, ","))
sbox:SetText(""); ns.TargetOff()
-- An alt on shared bindings: the key already holds Target FK; its Turn off leaves the key alone.
binds.F7 = "MACRO Target FK"
ns.SetTarget({ "Coyote" }, "F7"); ns.TargetOff()
assert(binds.F7 == "MACRO Target FK", "Turn off on an alt unbound a key another character set")
binds.F7 = nil
db.target = { name = "Coyote", key = "F9" } -- saved by the one-name version
G.SlashCmdList.FOILKEYBINDS("alvo")
assert(ns.target.groups[1].id == "picked" and ns.target.groups[1].names[1] == "Coyote", "old one-name target not read")
db.target = nil
ns.SetTarget({ "Coyote" }, "F5")
local backup0 = db.backup; db.backup = nil
ns.ResetAll()
assert(not db.target and (binds.F5 or "") == "" and not byName["Target FK"], "Reset all kept the target key")
db.backup = backup0; ns.Popup = Popup0; G.UnitName = UnitName0; G.GetMacroIndexByName = MacroIndex0
db.keys, db.guide, db.applied, db.wizard, db.copyUndo, db.copyUndoGuide, db.copyUndoLive, db.saved = ns.Copy(live), nil, {}, nil, nil, nil, nil, nil
db.backup, ns.guide.hint = backup0, nil
print("smoke ok")
