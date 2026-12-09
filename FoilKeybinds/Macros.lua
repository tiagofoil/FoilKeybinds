-- Macros tab: the Forever guide macros for the player's class (FoilKeybindsMacros, in the guide package).
-- Ready ones go on a key column (ns.StartPlace, UI.lua); copy only ones show their text with the client's
-- spell names and open ns.CopyBox. Redraws on clicks and spell data events only.
local _, ns = ...
local L, T = ns.L, ns.T
local pane = ns.macrosPane
local PT = GetLocale() == "ptBR"
local FLAGS = { startAttack = "START_ATTACK", petAttack = "PET_ATTACK_KEY", targetEnemy = "TARGET_ENEMY" }
ns.MACRO_FLAG_LABEL = FLAGS

local function known(id) return IsPlayerSpell and IsPlayerSpell(id) or IsSpellKnown and IsSpellKnown(id) or false end
local function subtext(id)
  local r = C_Spell and C_Spell.GetSpellSubtext and C_Spell.GetSpellSubtext(id) or GetSpellSubtext and GetSpellSubtext(id)
  return r ~= "" and r or nil
end
-- The entry with the client's names: slot (ready) or text (copy only), and the IDs not loaded yet.
-- A rank pin whose spell data is not in yet counts as missing too: else it would quietly cast the top rank.
function ns.MacroResolve(e)
  local made, missing
  if e.slot then made, missing = ns.MacroSlot(e, ns.SpellLookup, known, subtext)
  else made, missing = ns.MacroCopyText(e.text, ns.SpellLookup, subtext, e.names) end
  local ranks = {}
  if e.slot and e.slot.rank then ranks[1] = e.slot.spellID end
  for n in (e.text or ""):gmatch("{(%d+):rank}") do ranks[#ranks + 1] = tonumber(n) end
  for _, id in ipairs(ranks) do
    if not subtext(id) and C_Spell and C_Spell.IsSpellDataCached and not C_Spell.IsSpellDataCached(id) then
      missing[#missing + 1] = id
    end
  end
  return made, missing
end
-- Asks the client for the spells it has not loaded; true when one is still on the way.
function ns.MacroWaiting(missing)
  local waiting
  for _, id in ipairs(missing) do
    if not (C_Spell and C_Spell.DoesSpellExist and C_Spell.DoesSpellExist(id) == false) then
      waiting = true
      if C_Spell and C_Spell.RequestLoadSpellData then C_Spell.RequestLoadSpellData(id) end
    end
  end
  return waiting
end

local state = {} -- the picked entry index; kept while the window stays open
ns.macros = state
pane:GetParent():HookScript("OnHide", function() wipe(state) end)

pane.msg = ns.Text(pane, "body", 15, T.muted)
pane.msg:SetPoint("CENTER", 0, 40); pane.msg:SetWidth(520)

-- Left: the list. ponytail: no scroll, 18 rows fit (Priest has 18); add a scroll frame if a class gets more.
local left = CreateFrame("Frame", nil, pane)
left:SetPoint("TOPLEFT", 12, -10); left:SetPoint("BOTTOMLEFT", 12, 12); left:SetWidth(320)
ns.RoundSkin(left, T.panel, T.line)
left.title = ns.Text(left, "display", 20, T.brass); left.title:SetPoint("TOPLEFT", 14, -14)

local draw
local rows = {}
local function row(i)
  if rows[i] then return rows[i] end
  local b = ns.Button(left, 292, 31)
  b:SetPoint("TOPLEFT", 14, -48 - (i - 1) * 34)
  b.icon = ns.IconFrame(b, 22); b.icon:SetPoint("LEFT", 6, 0)
  local fs = b:GetFontString(); fs:ClearAllPoints(); fs:SetPoint("LEFT", b.icon, "RIGHT", 8, 0); fs:SetPoint("RIGHT", -64, 0)
  fs:SetJustifyH("LEFT"); fs:SetWordWrap(false)
  b.kind = ns.Chip(b, "mono", 9); b.kind:SetPoint("RIGHT", -8, 0)
  b.mark = b:CreateTexture(nil, "OVERLAY"); b.mark:SetColorTexture(unpack(T.brass))
  b.mark:SetPoint("TOPLEFT", 1, -1); b.mark:SetPoint("BOTTOMLEFT", 1, 1); b.mark:SetWidth(3)
  b:SetScript("OnClick", function(self) state.pick = self.i; draw() end)
  rows[i] = b
  return b
end

-- Right: the picked macro.
local detail = CreateFrame("Frame", nil, pane)
detail:SetPoint("TOPLEFT", left, "TOPRIGHT", 12, 0); detail:SetPoint("BOTTOMRIGHT", -12, 12)
ns.RoundSkin(detail, T.panel, T.line)
detail.icon = ns.IconFrame(detail, 40); detail.icon:SetPoint("TOPLEFT", 16, -16)
detail.title = ns.Text(detail, "display", 18, T.ink); detail.title:SetPoint("TOPLEFT", detail.icon, "TOPRIGHT", 12, -2)
detail.kind = ns.Chip(detail, "mono", 10); detail.kind:SetPoint("LEFT", detail.title, "RIGHT", 10, 0)
detail.spec = ns.Chip(detail, "mono", 10, T.void); detail.spec:SetPoint("LEFT", detail.kind, "RIGHT", 6, 0)
detail.source = ns.Text(detail, "mono", 10, T.muted); detail.source:SetPoint("TOPLEFT", detail.title, "BOTTOMLEFT", 0, -6)
local function eyebrow(text, anchor, y)
  local t = ns.Text(detail, "mono", 10, T.brass); t:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, y); t:SetText(text)
  return t
end
local whyHead = eyebrow(L.MACROS_WHY, detail.icon, -22)
detail.why = ns.Text(detail, "body", 14, T.ink)
detail.why:SetPoint("TOPLEFT", whyHead, "BOTTOMLEFT", 0, -6); detail.why:SetPoint("RIGHT", -16, 0)
detail.why:SetJustifyH("LEFT"); detail.why:SetSpacing(2)
local textHead = eyebrow(L.MACROS_TEXT, detail.why, -22)
local well = CreateFrame("Frame", nil, detail, "BackdropTemplate")
well:SetPoint("TOPLEFT", textHead, "BOTTOMLEFT", 0, -6); well:SetPoint("RIGHT", -16, 0); well:SetHeight(132)
ns.Skin(well, T.well, T.line)
detail.text = ns.Text(well, "mono", 12, T.code)
detail.text:SetPoint("TOPLEFT", 10, -10); detail.text:SetPoint("RIGHT", -10, 0)
detail.text:SetJustifyH("LEFT"); detail.text:SetJustifyV("TOP"); detail.text:SetSpacing(3)
detail.hint = ns.Text(detail, "body", 12, T.muted)
detail.hint:SetPoint("TOPLEFT", well, "BOTTOMLEFT", 0, -12); detail.hint:SetPoint("RIGHT", -16, 0); detail.hint:SetJustifyH("LEFT")
detail.btn = ns.Button(detail, 170, 28, "", T.fel)
detail.btn:SetPoint("TOPRIGHT", detail.hint, "BOTTOMRIGHT", 0, -12)

local function iconOf(e)
  local id = e.slot and e.slot.spellID or tonumber(e.text:match("{(%d+)"))
  return id and ns.SpellIcon(id) or "Interface\\Icons\\INV_Misc_QuestionMark"
end
local function specName(class, gid)
  for _, s in ipairs(ns.ReadSpecs(class) or {}) do if s.groupID == gid then return s.name end end
end

draw = function()
  local ok = ns.LoadGuides()
  local list = ok and FoilKeybindsMacros and FoilKeybindsMacros[ns.playerClass]
  local msg = (not ok and L.GUIDE_MISSING) or ((not list or #list == 0) and L.MACROS_EMPTY) or nil
  pane.msg:SetText(msg or ""); pane.msg:SetShown(msg ~= nil)
  left:SetShown(msg == nil); detail:SetShown(msg == nil)
  if msg then return end
  if not list[state.pick or 0] then state.pick = 1 end
  left.title:SetText((UnitClass("player")))
  for i, e in ipairs(list) do
    local b = row(i)
    b.i = i; b:SetText(PT and e.name.ptBR or e.name.en)
    b.icon.tex:SetTexture(iconOf(e))
    b.kind:Set(e.slot and L.MACROS_READY or L.MACROS_COPY, 8)
    b.kind.text:SetTextColor(unpack(e.slot and T.fel or T.muted))
    b.mark:SetShown(i == state.pick)
    b:GetFontString():SetTextColor(unpack(i == state.pick and T.brass or T.ink))
    b:Show()
  end
  for i = #list + 1, #rows do rows[i]:Hide() end
  local e = list[state.pick]
  detail.icon.tex:SetTexture(iconOf(e))
  detail.title:SetText(PT and e.name.ptBR or e.name.en)
  detail.kind:Set(e.slot and L.MACROS_READY or L.MACROS_COPY, 8)
  detail.kind.text:SetTextColor(unpack(e.slot and T.fel or T.muted))
  local spec = e.spec and FoilKeybindsGuides[ns.playerClass] and specName(FoilKeybindsGuides[ns.playerClass], e.spec)
  detail.spec:SetShown(spec ~= nil); if spec then detail.spec:Set(spec, 8) end
  detail.source:SetText(L.MACROS_SOURCE:format(e.source))
  detail.why:SetText(PT and e.why.ptBR or e.why.en)
  local made, missing = ns.MacroResolve(e)
  if e.slot then
    local setup = { slots = { normal = made } }
    for f in pairs(FLAGS) do setup[f] = e.key and e.key[f] end
    made = ns.MacroText(setup, ns.best)
  end
  if ns.MacroWaiting(missing) then made = L.MACROS_LOADING end -- MacrosSpellLoaded redraws
  detail.text:SetText(made)
  detail.hint:SetText(e.slot and L.MACROS_PLACE_HINT or L.MACROS_COPY_HINT)
  detail.btn:SetText(e.slot and L.MACROS_PLACE or L.MACROS_COPY_BTN)
  detail.btn:SetScript("OnClick", function()
    local text, miss = ns.MacroResolve(e)
    if ns.MacroWaiting(miss) then detail.text:SetText(L.MACROS_LOADING); return end
    if e.slot then ns.StartPlace(e, text) else ns.CopyBox(L.COPY_TITLE, text) end
  end)
end

ns.ShowMacros = draw
function ns.MacrosSpellLoaded() if pane:IsShown() then draw() end end

-- Copy box: a read only multi line text, selected, for Ctrl+C. One box, reused.
local box
function ns.CopyBox(title, text)
  if not box then
    box = ns.Panel("FoilKeybindsCopy", UIParent, "")
    box:SetSize(460, 250); box:SetPoint("CENTER"); box:SetFrameStrata("DIALOG"); box:SetClampedToScreen(true)
    box:SetMovable(true); box:EnableMouse(true); box:RegisterForDrag("LeftButton")
    box:SetScript("OnDragStart", box.StartMoving); box:SetScript("OnDragStop", box.StopMovingOrSizing)
    tinsert(UISpecialFrames, "FoilKeybindsCopy")
    local w = CreateFrame("Frame", nil, box, "BackdropTemplate")
    w:SetPoint("TOPLEFT", 16, -38); w:SetPoint("BOTTOMRIGHT", -16, 76); ns.Skin(w, T.well, T.line)
    box.edit = CreateFrame("EditBox", nil, w)
    box.edit:SetPoint("TOPLEFT", 8, -8); box.edit:SetPoint("BOTTOMRIGHT", -8, 8)
    box.edit:SetMultiLine(true); box.edit:SetAutoFocus(false); box.edit:SetFontObject(ns.Font("mono", 12))
    box.edit:SetScript("OnEscapePressed", function() box:Hide() end)
    box.edit:SetScript("OnTextChanged", function(self, user) -- read only: typing puts the text back
      if user then self:SetText(box.text); self:HighlightText() end
    end)
    box.hint = ns.Text(box, "body", 13, T.muted)
    box.hint:SetPoint("BOTTOMLEFT", 16, 48); box.hint:SetPoint("RIGHT", -16, 0); box.hint:SetJustifyH("LEFT")
    box.hint:SetText(L.COPY_TEXT)
    local close = ns.Button(box, 90, 24, L.CLOSE)
    close:SetPoint("BOTTOMRIGHT", -14, 12); close:SetScript("OnClick", function() box:Hide() end)
  end
  box.title:SetText(title)
  box.text = text; box.edit:SetText(text)
  box:Show(); box.edit:SetFocus(); box.edit:HighlightText()
end
