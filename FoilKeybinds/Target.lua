-- Target key: one key that targets the mobs the player picks (macro "Target FK": /targetexact per name, in order).
-- The picker lists quest kill objectives, hostile nameplates now, and names seen on this map before
-- (FoilKeybindsAccount.seen, learned from nameplates, target and mouseover). State: FoilKeybindsDB.target =
-- { names, key, old } (old = the key's action before; it goes back on a key change, Turn off or Reset all).
-- Outside the "Bars & keybinds" switch: the player picks the key by hand. No Apply step.
local _, ns = ...
local L, T = ns.L, ns.T
local MACRO = "Target FK"
local ICON = 134400
local MAXROWS = 14

local state = {} -- groups (last drawn), capturing (the names waiting for a key), msg
ns.target = state
local pending -- { names, key } picked in combat, done when combat ends

-- The saved target, with a one-name save (name) read as a list.
local function cur()
  local t = FoilKeybindsDB and FoilKeybindsDB.target
  if t and not t.names then t.names, t.name = { t.name }, nil end
  return t
end
local function copy(list) local out = {} for i, v in ipairs(list) do out[i] = v end return out end
local function joined(names) return #names > 0 and table.concat(names, ", ") or "-" end

-- A unit name the addon may keep: a plain string (12.x can hand out secret values).
local function clean(v)
  if issecretvalue and issecretvalue(v) then return nil end
  return type(v) == "string" and v ~= "" and v or nil
end
local function hostileName(unit)
  local ok, name = pcall(function()
    if UnitExists(unit) and not UnitIsPlayer(unit) and UnitCanAttack("player", unit) then return clean(UnitName(unit)) end
  end)
  return ok and name or nil
end
local function mapID() return C_Map and C_Map.GetBestMapForUnit and C_Map.GetBestMapForUnit("player") end

function ns.TargetSeen(unit)
  local name, map = hostileName(unit), mapID()
  if not (name and map) then return end
  FoilKeybindsAccount.seen = FoilKeybindsAccount.seen or {}
  ns.AddSeen(FoilKeybindsAccount.seen, map, name)
end

-- The unit tokens, not the plate frames: in game the frames gave no namePlateUnitToken.
local function nearNames()
  local out = {}
  for i = 1, 40 do
    local name = hostileName("nameplate" .. i)
    if name then out[#out + 1] = name end
  end
  return out
end
local function questNames()
  local out, Q = {}, C_QuestLog
  if not (Q and Q.GetNumQuestLogEntries and Q.GetInfo and Q.GetQuestObjectives) then return out end
  for i = 1, (Q.GetNumQuestLogEntries()) do
    local info = Q.GetInfo(i)
    if info and not info.isHeader and info.questID then
      for _, o in ipairs(Q.GetQuestObjectives(info.questID) or {}) do
        local name = o.type == "monster" and not o.finished and ns.ObjectiveMob(clean(o.text), QUEST_MONSTERS_KILLED or "%s slain: %d/%d")
        if name then out[#out + 1] = name end
      end
    end
  end
  return out
end

-- Writes the macro and moves the binding. Returns false when the macro could not be made (nothing changed).
local draw, win
local function redraw() if win:IsShown() then draw() end end
local function apply(names, key)
  names = copy(names)
  if InCombatLockdown() then pending = { names, key }; ns.Say(L.TARGET_AFTER_COMBAT); return end
  pending = nil
  local body, i = ns.TargetMacro(names), GetMacroIndexByName(MACRO)
  if i > 0 then EditMacro(i, MACRO, ICON, body)
  else
    local _, nChar = GetNumMacros()
    if nChar >= (MAX_CHARACTER_MACROS or 18) then ns.Say(L.MACRO_LIMIT:format(MACRO)); return false end
    local ok, idx = pcall(CreateMacro, MACRO, ICON, body, true)
    if not ok or not idx or idx == 0 then ns.Say(L.CREATE_FAILED:format(MACRO, tostring(idx))); return false end
  end
  local db, t = FoilKeybindsDB, cur()
  if not (t and t.key == key) then
    if t and t.key and t.old then ns.SetBind(t.key, t.old) end
    local old = GetBindingAction(key) or ""
    -- Already Target FK: another character set it on shared bindings. old = nil: Turn off leaves the key alone.
    t = { key = key, old = old ~= "MACRO " .. MACRO and old or nil }
    SetBindingMacro(key, MACRO)
    SaveBindings(GetCurrentBindingSet())
  end
  t.names = names
  db.target = t
  ns.Info(L.TARGET_SET:format(key, joined(names)))
  redraw()
end
ns.SetTarget = apply

-- A key from the capture: board keys are refused, a key bound to something else asks first.
local function choose(names, key)
  if ns.TargetKeyRefused(key) then state.msg = L.TARGET_REFUSED:format(key); return draw() end -- still waiting
  state.capturing, state.msg = nil, nil
  local t, now = cur(), GetBindingAction(key) or ""
  if now ~= "" and now ~= "MACRO " .. MACRO and not (t and t.key == key) then
    draw()
    return ns.Popup(L.TARGET_ASK_TITLE, L.TARGET_ASK:format(key, GetBindingName and GetBindingName(now) or now),
      { { L.TARGET_USE, function() apply(names, key) end, T.fel }, { CANCEL or "Cancel" } })
  end
  apply(names, key)
end
ns.TargetKey = function(key) if state.capturing then choose(state.capturing, key) end end

function ns.TargetOff()
  local t = FoilKeybindsDB and FoilKeybindsDB.target
  if not t then return end
  if InCombatLockdown() then return ns.Say(L.IN_COMBAT) end
  if t.key and t.old then ns.SetBind(t.key, t.old) end
  local i = GetMacroIndexByName(MACRO)
  if i > 0 then DeleteMacro(i) end
  FoilKeybindsDB.target, pending = nil, nil
  SaveBindings(GetCurrentBindingSet())
  redraw()
  return true
end

-- A click on a name: a picked one leaves the list, another joins it at the end. With no key yet the key step starts.
local function pick(name)
  state.msg = nil
  local t = cur()
  if not (t and t.key) then state.capturing = { name }; return draw() end
  local names, found = {}, false
  -- Picks in a fight build on the waiting list.
  for _, n in ipairs(pending and pending[1] or t.names) do if n == name then found = true else names[#names + 1] = n end end
  if not found then
    names[#names + 1] = name
    if not ns.TargetFits(names) then state.msg = L.TARGET_FULL; return draw() end
  end
  apply(names, t.key)
  draw() -- a click in the window: show the new list
end

-- The window.
win = ns.Panel("FoilKeybindsTarget", UIParent, L.TARGET_TITLE)
win:SetSize(340, 520); win:SetPoint("CENTER", 300, 0); win:SetFrameStrata("HIGH"); win:SetClampedToScreen(true)
win:SetMovable(true); win:EnableMouse(true); win:RegisterForDrag("LeftButton")
win:SetScript("OnDragStart", win.StartMoving); win:SetScript("OnDragStop", win.StopMovingOrSizing)
win:Hide()
tinsert(UISpecialFrames, "FoilKeybindsTarget")

local status = ns.Text(win, "bold", 14, T.ink)
status:SetPoint("TOPLEFT", 14, -40); status:SetPoint("RIGHT", -14, 0); status:SetJustifyH("LEFT")
local changeBtn = ns.Button(win, 120, 24, L.TARGET_CHANGE_KEY)
changeBtn:SetPoint("TOPLEFT", status, "BOTTOMLEFT", 0, -10)
local offBtn = ns.Button(win, 100, 24, L.TARGET_OFF_BTN, T.blood)
offBtn:SetPoint("LEFT", changeBtn, "RIGHT", 8, 0)
offBtn:SetScript("OnClick", ns.TargetOff)

local search = CreateFrame("EditBox", nil, win, "BackdropTemplate")
search:SetSize(312, 24); search:SetPoint("TOPLEFT", changeBtn, "BOTTOMLEFT", 0, -14)
ns.Skin(search, T.well, T.line); search:SetFontObject(ns.Font("body", 13)); search:SetTextInsets(8, 8, 0, 0)
search:SetAutoFocus(false)
search.hint = ns.Text(search, "body", 13, T.muted); search.hint:SetPoint("LEFT", 8, 0); search.hint:SetText(L.TARGET_SEARCH)
search:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
search:SetScript("OnTextChanged", redraw)
search:SetScript("OnEnterPressed", function(self)
  local text = strtrim(self:GetText() or "")
  self:ClearFocus()
  if text == "" then return end
  local want, first = ns.Fold(text), nil
  for _, g in ipairs(state.groups or {}) do
    for _, name in ipairs(g.id ~= "picked" and g.names or {}) do -- picked names ignore the search
      if ns.Fold(name) == want then return pick(name) end -- an exact name wins
      first = first or name
    end
  end
  pick(first or text) -- no match: the typed name as is
end)

local note = ns.Text(win, "body", 12, T.muted)
note:SetPoint("BOTTOMLEFT", 14, 12); note:SetPoint("RIGHT", -14, 0); note:SetJustifyH("LEFT")

local LABEL = { picked = "TARGET_PICKED", quest = "TARGET_QUEST", near = "TARGET_NEAR", seen = "TARGET_SEEN" }
local lines = {}
local function line(i)
  if lines[i] then return lines[i] end
  local b = ns.Button(win, 312, 24)
  b:SetPoint("TOPLEFT", search, "BOTTOMLEFT", 0, -10 - (i - 1) * 26)
  local fs = b:GetFontString(); fs:ClearAllPoints(); fs:SetPoint("LEFT", 10, 0); fs:SetPoint("RIGHT", -10, 0); fs:SetJustifyH("LEFT")
  b.head = ns.Text(b, "mono", 10, T.brass); b.head:SetPoint("LEFT", 2, 0)
  b.x = ns.Text(b, "mono", 12, T.blood); b.x:SetPoint("RIGHT", -10, 0); b.x:SetText("x")
  b:SetScript("OnClick", function(self) if self.name then pick(self.name) end end)
  lines[i] = b
  return b
end

-- Key capture: covers the window while it waits; any key with its modifiers, Esc cancels.
local cap = CreateFrame("Frame", nil, win, "BackdropTemplate")
cap:SetAllPoints(); cap:SetFrameLevel(win:GetFrameLevel() + 40); cap:EnableMouse(true); cap:Hide()
ns.Skin(cap, { T.bg[1], T.bg[2], T.bg[3], 0.94 }, T.brass)
cap.text = ns.Text(cap, "display", 17, T.brass)
cap.text:SetPoint("CENTER", 0, 20); cap.text:SetWidth(300)
cap.sub = ns.Text(cap, "body", 13, T.muted); cap.sub:SetPoint("TOP", cap.text, "BOTTOM", 0, -10); cap.sub:SetWidth(300)
local MODKEYS = { LSHIFT = true, RSHIFT = true, LCTRL = true, RCTRL = true, LALT = true, RALT = true }
cap:SetScript("OnKeyDown", function(self, key)
  if MODKEYS[key] then return end
  if key == "ESCAPE" then state.capturing = nil; return draw() end
  local mods = (IsAltKeyDown() and "ALT-" or "") .. (IsControlKeyDown() and "CTRL-" or "") .. (IsShiftKeyDown() and "SHIFT-" or "")
  ns.TargetKey(mods .. key)
end)

changeBtn:SetScript("OnClick", function()
  local t = cur()
  if t then state.capturing = copy(t.names); state.msg = nil; draw() end
end)

draw = function()
  local t = cur()
  status:SetText(not t and L.TARGET_NONE or #t.names == 0 and L.TARGET_STATUS_EMPTY:format(t.key)
    or L.TARGET_STATUS:format(t.key, joined(t.names)))
  changeBtn:SetEnabled(t ~= nil); offBtn:SetEnabled(t ~= nil)
  search.hint:SetShown((search:GetText() or "") == "")
  local map = mapID()
  state.groups = ns.TargetGroups(questNames(), nearNames(), map and (FoilKeybindsAccount.seen or {})[map], search:GetText(), t and t.names)
  local n, cut = 0, false
  for _, g in ipairs(state.groups) do
    for k = 0, #g.names do
      if n >= MAXROWS then cut = true; break end
      n = n + 1
      local b = line(n)
      b.name = k > 0 and g.names[k] or nil
      b:SetText(b.name or ""); b.head:SetText(k == 0 and L[LABEL[g.id]] or "")
      b:SetEnabled(b.name ~= nil); b.x:SetShown(g.id == "picked" and k > 0); b:Show()
    end
  end
  for i = n + 1, #lines do lines[i]:Hide() end
  note:SetText(state.msg or (cut and L.TARGET_MORE) or (#state.groups == 0 and L.TARGET_EMPTY) or L.TARGET_HINT)
  note:SetTextColor(unpack(state.msg and T.blood or T.muted))
  cap:SetShown(state.capturing ~= nil)
  if state.capturing then
    search:ClearFocus()
    cap.text:SetText(L.TARGET_PRESS:format(joined(state.capturing)))
    cap.sub:SetText(state.msg or L.TARGET_PRESS_SUB); cap.sub:SetTextColor(unpack(state.msg and T.blood or T.muted))
    cap:EnableKeyboard(true)
  else cap:EnableKeyboard(false) end
end
win:SetScript("OnHide", function() state.capturing, state.msg = nil, nil end)

function ns.OpenTarget() win:Show(); draw() end
FoilKeybinds_OpenTarget = ns.OpenTarget -- Bindings.xml
BINDING_HEADER_FOILKEYBINDS = "Foil Keybinds"
BINDING_NAME_FOILKEYBINDS_TARGET = L.TARGET_BINDING

-- Learning and the combat queue.
function ns.TargetEvent(event, arg)
  if event == "NAME_PLATE_UNIT_ADDED" then ns.TargetSeen(arg)
  elseif event == "PLAYER_TARGET_CHANGED" then ns.TargetSeen("target")
  elseif event == "UPDATE_MOUSEOVER_UNIT" then ns.TargetSeen("mouseover")
  elseif event == "PLAYER_REGEN_ENABLED" then if pending then apply(pending[1], pending[2]) end
  end
  -- Not while the cursor is on the window: a new nameplate would move the row about to be clicked.
  if event ~= "PLAYER_REGEN_ENABLED" and not state.capturing and not win:IsMouseOver() then redraw() end
end
local ev = CreateFrame("Frame")
for _, e in ipairs({ "NAME_PLATE_UNIT_ADDED", "PLAYER_TARGET_CHANGED", "UPDATE_MOUSEOVER_UNIT", "PLAYER_REGEN_ENABLED", "QUEST_LOG_UPDATE" }) do
  pcall(ev.RegisterEvent, ev, e)
end
ev:SetScript("OnEvent", function(_, event, arg) if FoilKeybindsDB and FoilKeybindsAccount then ns.TargetEvent(event, arg) end end)
