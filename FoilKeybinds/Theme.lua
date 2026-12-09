local _, ns = ...

-- Color tokens and fonts from the web page (wow-keybinds/index.html), plus small widget
-- builders so every window shares the same dark warlock look.
local function hex(h, a)
  return { tonumber(h:sub(1, 2), 16) / 255, tonumber(h:sub(3, 4), 16) / 255, tonumber(h:sub(5, 6), 16) / 255, a or 1 }
end
local T = {
  -- EllesmereUI (Forever) look: warm near-black surfaces, quiet lines, one bronze accent.
  -- Each name keeps its job: brass = accent and selection, fel = on / ok / go, void = a spell
  -- (second data color), blood = destructive or over the limit.
  bg = hex("120f0c"), panel = hex("1a1714"), panel2 = hex("231f1b"), line = hex("38322b"),
  ink = hex("f2eee8"), muted = hex("9e978e"), fel = hex("7fd1a0"), void = hex("93a9c4"),
  blood = hex("e5675c"), brass = hex("dca77f"), keyTop = hex("29241f"), keyBot = hex("1c1915"),
  keyEdge = hex("070605"), well = hex("0d0b09"), code = hex("e9dcc9"),
  moveTop = hex("1d1a17"), moveBot = hex("171411"), -- movement keys: flat and dim, not editable
}
ns.T = T
ns.WHITE = "Interface\\Buttons\\WHITE8X8"

local DIR = "Interface\\AddOns\\FoilKeybinds\\Media\\Fonts\\"
local FILES = {
  display = DIR .. "AlegreyaSans-Bold.ttf", body = DIR .. "AlegreyaSans-Medium.ttf",
  bold = DIR .. "AlegreyaSans-Bold.ttf", mono = DIR .. "JetBrainsMono-Bold.ttf",
}
local fonts, offset = {}, 0
local function setFont(o, kind, size)
  local ok = o:SetFont(FILES[kind], size + offset, "")
  if ok == false or not o:GetFont() then o:SetFont(STANDARD_TEXT_FONT or "Fonts\\FRIZQT__.TTF", size + offset, "") end
end
-- ns.Font("mono", 11) -> a shared Font object. Falls back to the game font if the file fails.
function ns.Font(kind, size)
  local id = kind .. size
  if fonts[id] then return fonts[id].o end
  local o = CreateFont("FoilKeybindsFont_" .. id)
  setFont(o, kind, size)
  o:SetTextColor(unpack(T.ink))
  fonts[id] = { o = o, kind = kind, size = size }
  return o
end

-- Text size setting: every font of the addon grows or shrinks by the same points, live (font
-- strings follow their Font object). Widths measured at build time (chips, check labels) stay.
ns.TEXT_OFFSET = { small = -2, normal = 0, large = 2 }
function ns.SetTextSize(choice)
  local o = ns.TEXT_OFFSET[choice] or 0
  if o == offset then return end
  offset = o
  for _, f in pairs(fonts) do setFont(f.o, f.kind, f.size) end
end

function ns.Text(parent, kind, size, color, layer)
  local fs = parent:CreateFontString(nil, layer or "OVERLAY")
  fs:SetFontObject(ns.Font(kind, size)); fs:SetTextColor(unpack(color or T.ink))
  return fs
end

-- Flat backdrop: 1px border. frame must inherit BackdropTemplate.
function ns.Skin(frame, bg, border, edge)
  frame:SetBackdrop({ bgFile = ns.WHITE, edgeFile = ns.WHITE, edgeSize = edge or 1 })
  frame:SetBackdropColor(unpack(bg or T.panel)); frame:SetBackdropBorderColor(unpack(border or T.line))
end

-- Vertical gradient texture, top color first.
function ns.Gradient(parent, top, bottom, layer, sub)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub or 1)
  t:SetTexture(ns.WHITE)
  t:SetGradient("VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top)))
  return t
end

-- White shape textures from Media (tools/make_media.py), tinted with SetVertexColor.
-- Round and Dash are sliced (8 px margins) so the corners keep their shape at any size; Dash
-- tiles its edges so the dashes keep their length. A client without slicing gets a flat square box,
-- and the dashed line stretched as one picture.
-- ponytail: no fixed-size variants; add them if a client without slicing ever matters.
local MEDIA = "Interface\\AddOns\\FoilKeybinds\\Media\\"
local SLICE = Enum and Enum.UITextureSliceMode
local warned -- say once in chat when the client cannot slice, so square shapes are not mistaken for the design
function ns.Shape(parent, file, layer, sub)
  local t = parent:CreateTexture(nil, layer or "BACKGROUND", nil, sub)
  local sliced = file == "Round" or file == "Dash"
  if sliced and not (SLICE and t.SetTextureSliceMargins and t.SetTextureSliceMode) then
    t:SetTexture(file == "Dash" and MEDIA .. file or ns.WHITE)
    if not warned and ns.Say then warned = true; ns.Say(ns.L.NO_SLICE) end
    return t
  end
  t:SetTexture(MEDIA .. file)
  if sliced then
    t:SetTextureSliceMargins(8, 8, 8, 8)
    t:SetTextureSliceMode(file == "Dash" and SLICE.Tiled or SLICE.Stretched)
  end
  return t
end

-- Rounded box behind a frame: outline at full size, face 1px inside. Recolor with
-- f.rLine:SetVertexColor / f.rFace:SetVertexColor.
function ns.RoundSkin(f, bg, border)
  f.rLine = ns.Shape(f, "Round", "BACKGROUND", -7); f.rLine:SetAllPoints()
  f.rFace = ns.Shape(f, "Round", "BACKGROUND", -6)
  f.rFace:SetPoint("TOPLEFT", 1, -1); f.rFace:SetPoint("BOTTOMRIGHT", -1, 1)
  f.rLine:SetVertexColor(unpack(border or T.line)); f.rFace:SetVertexColor(unpack(bg or T.panel))
end

-- Dark window: gradient body, title bar with the display font, close button.
function ns.Panel(name, parent, title)
  local p = CreateFrame("Frame", name, parent, "BackdropTemplate")
  ns.Skin(p, T.bg, T.line)
  local wash = ns.Gradient(p, { T.brass[1], T.brass[2], T.brass[3], 0.04 }, { T.bg[1], T.bg[2], T.bg[3], 0 })
  wash:SetPoint("TOPLEFT", 1, -1); wash:SetPoint("TOPRIGHT", -1, -1); wash:SetHeight(180)
  local bar = p:CreateTexture(nil, "BORDER"); bar:SetColorTexture(unpack(T.panel))
  bar:SetPoint("TOPLEFT", 1, -1); bar:SetPoint("TOPRIGHT", -1, -1); bar:SetHeight(26)
  local rule = p:CreateTexture(nil, "BORDER", nil, 2); rule:SetColorTexture(unpack(T.line))
  rule:SetPoint("TOPLEFT", bar, "BOTTOMLEFT"); rule:SetPoint("TOPRIGHT", bar, "BOTTOMRIGHT"); rule:SetHeight(1)
  p.wash, p.bar, p.rule = wash, bar, rule -- the cheat sheet fades these with its background opacity
  p.title = ns.Text(p, "display", 17, T.ink)
  p.title:SetPoint("LEFT", bar, "LEFT", 10, 0); p.title:SetText(title or "")
  local x = CreateFrame("Button", nil, p)
  x:SetSize(26, 26); x:SetPoint("TOPRIGHT", -1, -1)
  x.t = ns.Text(x, "mono", 13, T.muted); x.t:SetPoint("CENTER"); x.t:SetText("x")
  x.hl = x:CreateTexture(nil, "BACKGROUND"); x.hl:SetAllPoints(); x.hl:SetColorTexture(T.blood[1], T.blood[2], T.blood[3], 0.25); x.hl:Hide()
  x:SetScript("OnEnter", function(s) s.hl:Show(); s.t:SetTextColor(unpack(T.ink)) end)
  x:SetScript("OnLeave", function(s) s.hl:Hide(); s.t:SetTextColor(unpack(T.muted)) end)
  x:SetScript("OnClick", function() p:Hide() end)
  p.close = x
  return p
end

-- Flat button with hover and pressed states. Three looks, picked by accent:
--   none     = quiet: line border, light text.
--   T.fel    = main action: filled green, dark text (Apply, OK, Save, Use, Next).
--   T.blood  = destructive, quiet: red text, plain border, red only on hover (bars, columns).
-- b:SetFill(color) makes any button filled (the popup uses it so a Delete confirm stays the loudest).
-- Hover and press read the button's own colors, so a look survives the mouse.
local function paint(b, state)
  local p = b.look
  b:SetBackdropColor(unpack(state == "down" and p.down or state == "over" and p.over or p.bg))
  b:SetBackdropBorderColor(unpack(state == "idle" and p.edge or p.edgeOver))
end
local function look(b, accent, filled)
  local c = accent
  if filled then
    b.look = { bg = { c[1], c[2], c[3], 0.85 }, over = { c[1], c[2], c[3], 1 }, down = { c[1] * 0.8, c[2] * 0.8, c[3] * 0.8, 1 },
      edge = c, edgeOver = T.ink }
    b:GetFontString():SetTextColor(unpack(T.bg))
  elseif c then
    b.look = { bg = T.panel2, over = { c[1], c[2], c[3], 0.15 }, down = T.well, edge = T.line, edgeOver = c }
    b:GetFontString():SetTextColor(unpack(c))
  else
    b.look = { bg = T.panel2, over = T.keyTop, down = T.well, edge = T.line, edgeOver = T.brass }
    b:GetFontString():SetTextColor(unpack(T.ink))
  end
  paint(b, b:IsMouseOver() and "over" or "idle")
end
function ns.Button(parent, w, h, text, accent)
  local b = CreateFrame("Button", nil, parent, "BackdropTemplate")
  b:SetSize(w, h)
  ns.Skin(b, T.panel2, T.line)
  local fs = ns.Text(b, "bold", 12, T.ink); fs:SetPoint("CENTER") -- sans, measured no wider than the old mono 11
  b:SetFontString(fs)
  if text then b:SetText(text) end
  look(b, accent, accent == T.fel)
  function b:SetFill(color) look(self, color, true) end
  b:HookScript("OnEnter", function(s) paint(s, "over") end)
  b:HookScript("OnLeave", function(s) paint(s, "idle") end)
  b:HookScript("OnMouseDown", function(s) paint(s, "down") end)
  b:HookScript("OnMouseUp", function(s) paint(s, s:IsMouseOver() and "over" or "idle") end)
  return b
end

-- Small square check with a bronze fill when on, label to the right; keeps CheckButton API (.text).
function ns.Check(parent, text)
  local c = CreateFrame("CheckButton", nil, parent, "BackdropTemplate")
  c:SetSize(14, 14); ns.Skin(c, T.well, T.line)
  local on = c:CreateTexture(nil, "ARTWORK"); on:SetColorTexture(unpack(T.brass))
  on:SetPoint("TOPLEFT", 3, -3); on:SetPoint("BOTTOMRIGHT", -3, 3); c:SetCheckedTexture(on)
  c.text = ns.Text(c, "body", 13, T.ink); c.text:SetPoint("LEFT", c, "RIGHT", 6, 0)
  c.text:SetText(text or "")
  c:SetHitRectInsets(0, -(c.text:GetStringWidth() + 8), -4, -4) -- label is clickable too
  c:HookScript("OnEnter", function(s) s:SetBackdropBorderColor(unpack(T.muted)) end)
  c:HookScript("OnLeave", function(s) s:SetBackdropBorderColor(unpack(T.line)) end)
  c:SetScript("OnDisable", function(s) s:SetAlpha(0.35) end)
  c:SetScript("OnEnable", function(s) s:SetAlpha(1) end)
  return c
end

-- Keyboard-key style chip (modifier combos, level, key caps).
function ns.Chip(parent, kind, size, color)
  local c = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  ns.Skin(c, T.keyBot, T.line)
  local edge = c:CreateTexture(nil, "BORDER"); edge:SetColorTexture(unpack(T.keyEdge))
  edge:SetPoint("BOTTOMLEFT", 1, 1); edge:SetPoint("BOTTOMRIGHT", -1, 1); edge:SetHeight(2)
  c.text = ns.Text(c, kind or "mono", size or 10, color or T.ink); c.text:SetPoint("CENTER", 0, 1)
  function c:Set(s, pad) self.text:SetText(s); self:SetSize(math.max(self.text:GetStringWidth() + (pad or 10), 18), (size or 10) + 8) end
  return c
end

-- 1px dark + brass frame around an icon texture, like the page's .ico.
function ns.IconFrame(parent, sz)
  local f = CreateFrame("Frame", nil, parent, "BackdropTemplate")
  f:SetSize(sz, sz); ns.Skin(f, T.keyEdge, T.line)
  f.tex = f:CreateTexture(nil, "ARTWORK"); f.tex:SetPoint("TOPLEFT", 1, -1); f.tex:SetPoint("BOTTOMRIGHT", -1, 1)
  f.tex:SetTexCoord(0.08, 0.92, 0.08, 0.92) -- crop the baked-in icon border
  return f
end

-- Labeled slider: label left, value text right (fmt(v)), flat track with a bronze fill and thumb.
-- Values snap to r = { min, max, step }. f:Set(v) moves it without calling f.onChange (no write back).
function ns.Slider(parent, w, label, r, fmt)
  local f = CreateFrame("Frame", nil, parent)
  f:SetSize(w, 34)
  f.label = ns.Text(f, "body", 13); f.label:SetPoint("TOPLEFT"); f.label:SetText(label)
  f.value = ns.Text(f, "mono", 11, T.brass); f.value:SetPoint("TOPRIGHT")
  local s = CreateFrame("Slider", nil, f, "BackdropTemplate")
  s:SetPoint("BOTTOMLEFT", 0, 2); s:SetPoint("BOTTOMRIGHT", 0, 2); s:SetHeight(10)
  ns.Skin(s, T.well, T.line)
  s:SetOrientation("HORIZONTAL"); s:SetMinMaxValues(r[1], r[2]); s:SetValueStep(r[3]); s:SetObeyStepOnDrag(true)
  local thumb = s:CreateTexture(nil, "OVERLAY"); thumb:SetColorTexture(unpack(T.brass)); thumb:SetSize(8, 16)
  s:SetThumbTexture(thumb)
  local fill = s:CreateTexture(nil, "ARTWORK"); fill:SetColorTexture(T.brass[1], T.brass[2], T.brass[3], 0.55)
  fill:SetPoint("TOPLEFT", 1, -1); fill:SetPoint("BOTTOMLEFT", 1, 1); fill:SetPoint("RIGHT", thumb, "CENTER")
  s:SetHitRectInsets(0, 0, -6, -6)
  s:EnableMouseWheel(true)
  s:SetScript("OnMouseWheel", function(self, d) self:SetValue(self:GetValue() + d * r[3]) end)
  s:SetScript("OnValueChanged", function(_, v)
    v = ns.Snap(v, r); f.value:SetText(fmt(v))
    if not f.quiet and f.onChange and v ~= f.last then f.last = v; f.onChange(v) end
  end)
  s:HookScript("OnEnter", function(self) self:SetBackdropBorderColor(unpack(T.brass)) end)
  s:HookScript("OnLeave", function(self) self:SetBackdropBorderColor(unpack(T.line)) end)
  function f:Set(v) self.quiet, self.last = true, v; s:SetValue(v); self.value:SetText(fmt(v)); self.quiet = false end
  return f
end

-- Dropdown: a flat button showing the current choice; click opens the game menu with radio rows.
-- choices = { { value, label }, ... }. b:Set(v) shows v; picking a row calls b.onChange(value).
function ns.Dropdown(parent, w, choices)
  local b = ns.Button(parent, w, 22)
  b:GetFontString():ClearAllPoints(); b:GetFontString():SetPoint("LEFT", 8, 0)
  local arrow = b:CreateTexture(nil, "OVERLAY"); arrow:SetSize(12, 12); arrow:SetPoint("RIGHT", -6, 0)
  arrow:SetTexture("Interface\\Buttons\\Arrow-Down-Up"); arrow:SetVertexColor(unpack(T.muted))
  function b:Set(v)
    self.current = v
    for _, c in ipairs(choices) do if c[1] == v then self:SetText(c[2]) end end
  end
  b:SetScript("OnClick", function(self)
    MenuUtil.CreateContextMenu(self, function(_, root)
      for _, c in ipairs(choices) do
        local function pick() if self.onChange then self.onChange(c[1]) end end
        if root.CreateRadio then root:CreateRadio(c[2], function() return self.current == c[1] end, pick)
        else root:CreateButton(c[2], pick) end
      end
    end)
  end)
  return b
end

-- One dialog for every popup (repair, Apply preview, master switch). buttons, right to left:
-- { { label, fn, accent }, ... }. A click closes it unless fn returns true (stay open, e.g. in combat).
-- combat: close when combat starts. Esc and x close it with no action (cancel).
-- edit: a text box with this text (selected); each fn gets the box text, Enter clicks the first button.
local dlg
function ns.Popup(title, text, buttons, combat, edit)
  if not dlg then
    dlg = ns.Panel("FoilKeybindsPopup", UIParent, "")
    dlg:SetPoint("CENTER"); dlg:SetFrameStrata("DIALOG"); dlg:SetClampedToScreen(true)
    dlg:SetMovable(true); dlg:EnableMouse(true); dlg:RegisterForDrag("LeftButton")
    dlg:SetScript("OnDragStart", dlg.StartMoving); dlg:SetScript("OnDragStop", dlg.StopMovingOrSizing)
    dlg.scroll = CreateFrame("ScrollFrame", nil, dlg, "UIPanelScrollFrameTemplate") -- long Apply previews
    dlg.scroll:SetPoint("TOPLEFT", 16, -38); dlg.scroll:SetPoint("BOTTOMRIGHT", -32, 46)
    dlg.body = CreateFrame("Frame", nil, dlg.scroll); dlg.body:SetSize(452, 10); dlg.scroll:SetScrollChild(dlg.body)
    dlg.text = ns.Text(dlg.body, "body", 13); dlg.text:SetPoint("TOPLEFT"); dlg.text:SetWidth(452)
    dlg.text:SetJustifyH("LEFT"); dlg.text:SetSpacing(2)
    dlg.cache = {} -- one button per label and colour: accents are set at creation
    dlg:SetScript("OnEvent", dlg.Hide)
    dlg:SetScript("OnHide", function(self) self:UnregisterEvent("PLAYER_REGEN_DISABLED") end)
    tinsert(UISpecialFrames, "FoilKeybindsPopup")
    dlg.edit = CreateFrame("EditBox", nil, dlg, "BackdropTemplate")
    dlg.edit:SetSize(240, 22); dlg.edit:SetPoint("BOTTOMLEFT", 16, 13)
    ns.Skin(dlg.edit, T.well, T.line); dlg.edit:SetFontObject(ns.Font("body", 13)); dlg.edit:SetTextInsets(6, 6, 0, 0)
    dlg.edit:SetAutoFocus(false); dlg.edit:SetMaxLetters(40)
    dlg.edit:SetScript("OnEscapePressed", function() dlg:Hide() end)
    dlg.edit:SetScript("OnEnterPressed", function() dlg.first:Click() end)
  end
  dlg:Hide()
  dlg.title:SetText(title); dlg.text:SetText(text)
  for _, b in pairs(dlg.cache) do b:Hide() end
  local prev
  dlg.first = nil
  for _, spec in ipairs(buttons) do
    local id = spec[1] .. tostring(spec[3])
    local b = dlg.cache[id]
    if not b then
      b = ns.Button(dlg, 90, 24, spec[1], spec[3])
      if spec[3] == T.blood then b:SetFill(T.blood) end -- the confirm of a destructive popup stays loud
      b:SetWidth(math.max(90, b:GetFontString():GetStringWidth() + 24))
      dlg.cache[id] = b
    end
    b:ClearAllPoints()
    if prev then b:SetPoint("RIGHT", prev, "LEFT", -8, 0) else b:SetPoint("BOTTOMRIGHT", -14, 12) end
    b:SetScript("OnClick", function()
      if not (spec[2] and spec[2](edit and dlg.edit:GetText())) then dlg:Hide() end
    end)
    b:Show(); dlg.first = dlg.first or b; prev = b
  end
  dlg.edit:SetShown(edit ~= nil); dlg.edit:SetText(edit or "")
  local h = dlg.text:GetStringHeight()
  dlg.body:SetHeight(h); dlg.scroll:SetVerticalScroll(0)
  dlg:SetSize(500, math.min(h, 420) + 90)
  if combat then dlg:RegisterEvent("PLAYER_REGEN_DISABLED") end
  dlg:Show()
  if edit then dlg.edit:SetFocus(); dlg.edit:HighlightText() end
end
