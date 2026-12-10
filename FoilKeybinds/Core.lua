-- Pure core: no WoW API. Loads in game (addon namespace) and in plain Lua 5.1 (returns ns).
local ns = select(2, ...) or {}

-- Most specific first: WoW takes the first matching clause, so Alt+Shift must come
-- before the plain Alt and Shift clauses. Ctrl+Shift / Ctrl+Alt hit the Ctrl slot (out of scope).
ns.SLOTS = { "altshift", "ctrl", "shift", "alt", "normal" }
-- Display order of the Keys tab columns (the plain press first). Macro order stays ns.SLOTS.
ns.COLUMNS = { "normal", "shift", "ctrl", "alt", "altshift" }
-- Cheat sheet column for the held modifiers, in the order the macro checks its clauses
-- (ns.SLOTS): Alt+Shift first (so Ctrl+Alt+Shift fires it too), then Ctrl with anything, Shift, Alt.
function ns.ModColumn(shift, alt, ctrl)
  if alt and shift then return "altshift" end
  if ctrl then return "ctrl" end
  if shift then return "shift" end
  if alt then return "alt" end
  return "normal"
end
local COND = { altshift = "mod:alt,mod:shift", ctrl = "mod:ctrl", shift = "mod:shift", alt = "mod:alt" }

-- Items, best first: the first one in the bags (and usable) wins. Same lists as GrimorioSetup.
-- HEAL, EAT and HSPOT are virtual (no list of their own, see BestItems); FOOD and DRINK feed EAT only.
ns.ITEMS = { "HS", "POT", "BAND", "BOMB", "HEAL", "EAT", "HSPOT" }
ns.RANKS = {
  HS = { "Major Healthstone", "Greater Healthstone", "Healthstone", "Lesser Healthstone", "Minor Healthstone" },
  POT = { "Major Healing Potion", "Superior Healing Potion", "Greater Healing Potion", "Healing Potion",
    "Lesser Healing Potion", "Minor Healing Potion", "Major Discolored Healing Potion", "Superior Discolored Healing Potion",
    "Greater Discolored Healing Potion", "Discolored Healing Potion", "Lesser Discolored Healing Potion",
    "Minor Discolored Healing Potion" },
  BAND = { "Dense Runecloth Bandage", "Crystal Infused Bandage", "Heavy Runecloth Bandage", "Runecloth Bandage",
    "Heavy Mageweave Bandage", "Mageweave Bandage", "Heavy Silk Bandage", "Silk Bandage", "Heavy Wool Bandage",
    "Wool Bandage", "Heavy Linen Bandage", "Linen Bandage" },
  BOMB = { "Dark Iron Bomb", "EZ-Thro Dark Bomb", "Thorium Grenade", "EZ-Thro Thorium Grenade", "Hi-Explosive Bomb",
    "Mithril Frag Bomb", "Tru-Trigger Frag Bomb", "Big Iron Bomb", "SAF-T Bomb", "Iron Grenade", "Big Bronze Bomb",
    "Small Bronze Bomb", "SAF-T Bronze Bomb", "Large Copper Bomb", "EZ-Thro Copper Bomb XL", "Rough Copper Bomb",
    "SAF-T Copper Bomb" },
  FOOD = { "Conjured Cinnamon Roll", "Conjured Sweet Roll", "Homemade Cherry Pie", "Roasted Quail", "Alterac Swiss",
    "Deep Fried Plantains", "Dried King Bolete", "Conjured Sourdough", "Soft Banana Bread", "Cured Ham Steak",
    "Fine Aged Cheddar", "Moon Harvest Pumpkin", "Striped Yellowtail", "Spinefin Halibut", "Raw Black Truffle",
    "Conjured Pumpernickel", "Mulgore Spice Bread", "Wild Hog Shank", "Stormwind Brie", "Goldenbark Apple", "Rockscale Cod",
    "Delicious Cave Mold", "Conjured Rye", "Moist Cornbread", "Mutton Chop", "Dwarven Mild", "Snapvine Watermelon",
    "Bristle Whisker Catfish", "Longjaw Mud Snapper", "Spongy Morel", "Conjured Bread", "Freshly Baked Bread",
    "Haunch of Meat", "Dalaran Sharp", "Tel'Abim Banana", "Slitherskin Mackerel", "Red-speckled Mushroom",
    "Conjured Muffin", "Tough Hunk of Bread", "Tough Jerky", "Darnassian Bleu", "Shiny Red Apple", "Forest Mushroom Cap" },
  DRINK = { "Conjured Crystal Water", "Conjured Sparkling Water", "Morning Glory Dew", "Conjured Mineral Water",
    "Moonberry Juice", "Bottled Winterspring Water", "Conjured Spring Water", "Sweet Nectar", "Conjured Purified Water",
    "Melon Juice", "Conjured Fresh Water", "Ice Cold Milk", "Conjured Water", "Refreshing Spring Water" },
}
-- Same order by itemID, checked on wowhead.com/forever (2026-11-18). Bags match by ID first, so
-- non-English clients work; the names above stay as a fallback for IDs not listed here.
-- HS: on Forever each base stone heals like its best talented one, the middle one is lower.
-- POT: plain first; a Discolored potion deals 75% of its heal back over time.
-- BOMB: each Classic bomb (needs Engineering) next to its Forever copy anyone can use (EZ-Thro, SAF-T, Tru-Trigger).
-- FOOD, DRINK (2026-11-20): vendor and conjured, no buff food, by amount restored on Forever (fish heals
-- more than its level band), conjured first on a tie (free, gone at logout).
ns.RANK_IDS = {
  HS = { 19013, 9421, 19012, 19011, 5510, 19010, 19009, 5509, 19008, 19007, 5511, 19006, 19005, 5512, 19004 },
  POT = { 13446, 3928, 1710, 929, 858, 118, 241650, 247242, 247241, 247240, 247239, 4596 },
  BAND = { 232433, 23684, 14530, 14529, 8545, 8544, 6451, 6450, 3531, 3530, 2581, 1251 },
  BOMB = { 16005, 260817, 15993, 260816, 10562, 10514, 260809, 4394, 260805, 4390, 4380, 4374, 260797, 4370, 260795,
    4360, 260793 },
  FOOD = { 22895, 8076, 8950, 8952, 8932, 8953, 8948, 8075, 4601, 4599, 3927, 4602, 21552, 8957, 4608, 1487, 4544, 3771,
    1707, 4539, 4594, 4607, 1114, 4542, 3770, 422, 4538, 4593, 4592, 4606, 1113, 4541, 2287, 414, 4537, 787, 4605, 5349,
    4540, 117, 2070, 4536, 4604 },
  DRINK = { 8079, 8078, 8766, 8077, 1645, 19300, 3772, 1708, 2136, 1205, 2288, 1179, 5350, 159 },
}
-- Shown with no item in the bags. ponytail: English names, so a non-English client gets a /use that fails until an item is in the bags.
ns.ITEM_DEFAULT = { HS = "Healthstone", POT = "Healing Potion", BAND = "Linen Bandage", BOMB = "Rough Copper Bomb",
  FOOD = "Tough Jerky", DRINK = "Ice Cold Milk", HSPOT = "Healing Potion" }

-- Two-item virtual entry (HEAL, EAT) for icons, labels and change lines: icon of the first one held,
-- both names, sig = both IDs (ItemChanges compares it). The macro reads the two parts itself.
local function pair(a, b)
  if not (a or b) then return end
  return { id = (a or b).id, name = a and b and (a.name .. " / " .. b.name) or (a or b).name,
    sig = (a and a.id or 0) .. "/" .. (b and b.id or 0) }
end

-- owned = bag contents itemID -> name ("" when not loaded), usable(id) -> bool (nil = all usable).
-- Returns category -> { id, name } for categories with something in the bags.
function ns.BestItems(owned, usable)
  local best, byName = {}, {}
  for id, n in pairs(owned) do byName[n] = id end
  local function ok(id) return id and owned[id] and (not usable or usable(id)) end
  for cat, list in pairs(ns.RANK_IDS) do
    local names = #ns.RANKS[cat] == #list and ns.RANKS[cat] -- FOOD, DRINK: one name per ID, same order
    for i, id in ipairs(list) do
      if ok(id) then best[cat] = { id = id, name = owned[id] ~= "" and owned[id] or names and names[i] or ns.ITEM_DEFAULT[cat] }; break end
    end
    if not best[cat] then
      for _, n in ipairs(ns.RANKS[cat]) do
        if ok(byName[n]) then best[cat] = { id = byName[n], name = n }; break end
      end
    end
  end
  -- One item per click, the stone when the bags hold one. ponytail: after the Healthstone is used in combat,
  -- HSPOT keeps pointing at it until combat ends and the bags are scanned again.
  best.HSPOT = best.HS or best.POT
  best.HEAL, best.EAT = pair(best.POT, best.BAND), pair(best.FOOD, best.DRINK)
  return best
end

-- A spell pinned to a lower rank keeps the spellbook's rank text (localized, e.g. "Rank 1") in rankText;
-- name stays plain (Repair, KeyOf, Known match on it). No rankText = highest known rank, upgrades on training.
function ns.CastName(x) return x.rankText and (x.name .. "(" .. x.rankText .. ")") or x.name end

-- New spell slot. Mouseover: kept from a replaced spell, on by default for harm/help when the slot was empty.
function ns.NewSlot(spellID, name, kind, old, rankText)
  local mo = kind == "harm" or kind == "help"
  local keep = old and old.name and old or {} -- options stay when a spell replaces a spell, like mouseover
  if old and old.name then mo = old.mouseover or false end
  return { spellID = spellID, name = name, kind = kind, mouseover = mo, with = old and ns.Copy(old.with), rankText = rankText,
    noclip = keep.noclip, keepOn = keep.keepOn, stopCast = keep.stopCast }
end
-- Cast with entry for an equipped trinket: { slot = 13 } or { slot = 14 } (/use 13), no name or spellID.
function ns.IsTrinket(w) return w.slot ~= nil end

-- With an item (or a sequence) on the key, /use, /castsequence and /cast all run on one press,
-- so every clause gets a condition that excludes the other slots (and normal loses its bare fallback).
local EXCL = { altshift = "mod:alt,mod:shift", ctrl = "mod:ctrl,nomod:alt", shift = "mod:shift,nomod:alt,nomod:ctrl",
  alt = "mod:alt,nomod:shift,nomod:ctrl", normal = "nomod" }

-- Pet command slots: { pet = "follow" } -> "/petfollow [cond]". moveto always goes to the cursor.
ns.PET_CMDS = { "follow", "moveto", "stay", "attack", "passive", "defensive" }
-- Pet special ability slot ({ petSpecial = true }): one /cast clause per pet, by class.
-- ponytail: no Felguard entry, its Intercept is not in Classic Era or retail; add a pair if a version has it.
ns.PET_SPECIAL = {
  WARLOCK = { { "Felhunter", "Spell Lock" }, { "Succubus/Incubus", "Seduction" }, { "Voidwalker", "Sacrifice" } },
}

-- One /castsequence line: s = { seq = { { spellID, name, kind }, ... }, reset = { target, combat, secs } }.
-- ponytail: syntax with conditions and reset= unverified on Forever, check in game.
local function seqLine(s, cond, compact)
  local r, list = {}, {}
  local reset = s.reset or {}
  if reset.target then r[#r + 1] = "target" end
  if reset.combat then r[#r + 1] = "combat" end
  if reset.secs then r[#r + 1] = tostring(reset.secs) end
  for i, x in ipairs(s.seq) do list[i] = ns.CastName(x) end
  local head = "/castsequence [" .. cond .. "]" .. (compact and "" or " ")
  if #r > 0 then head = head .. "reset=" .. table.concat(r, "/") .. " " end
  return head .. table.concat(list, compact and "," or ", ")
end

-- setup = { slots = { normal = { spellID, name, mouseover, kind } or { item = "HS" } or a sequence, ... }, targetEnemy, petAttack }
-- best = BestItems() output; an item missing from the bags falls back to its default name.
-- class picks the PET_SPECIAL table (default ns.playerClass, set in game).
function ns.MacroText(setup, best, class)
  best = best or {}
  local special = ns.PET_SPECIAL[class or ns.playerClass] or {}
  local lines, casts, uses, pets, seqs, drinks = { "#showtooltip" }, {}, {}, {}, {}, {}
  local function use(cat) local b = best[cat]; return b and ("item:" .. b.id) or ns.ITEM_DEFAULT[cat] end
  if setup.targetEnemy then lines[#lines + 1] = "/targetenemy [noharm][dead]" end
  if setup.petAttack then lines[#lines + 1] = "/petattack [harm,nodead]" end
  if setup.startAttack then lines[#lines + 1] = "/startattack [harm,nodead]" end
  -- No clip: a modifier pressed while channeling must not fall through to the bare normal clause.
  local hasItem = false
  for _, s in pairs(setup.slots) do if s.item or s.pet or s.petSpecial or s.seq or s.noclip then hasItem = true end end
  local conds = hasItem and EXCL or COND
  local sl, sep, sp = setup.slots, "; ", " "
  if setup.compact then sep, sp = ";", "" end
  -- Cast with: extra spells (racials, no global cooldown) on their own line before the rest, so they
  -- fire on the same press. Exclusive conditions: the line must not fire on another modifier.
  -- ponytail: #showtooltip shows the first castable spell, so the bar icon may show the extra; a
  -- conditional #showtooltip copying the main clauses would fix it at the cost of macro length.
  local function excl(id)
    local cond = EXCL[id]
    if setup.compact then
      if not sl.ctrl then cond = cond:gsub(",nomod:ctrl", "") end
      if not sl.altshift then cond = cond:gsub(",nomod:shift", ""):gsub(",nomod:alt", "") end
    end
    return cond
  end
  for _, id in ipairs(ns.SLOTS) do
    local s = sl[id]
    -- with no clip, stopping must not cancel this slot's own channel
    if s and s.stopCast then lines[#lines + 1] = "/stopcasting [" .. excl(id) .. (s.noclip and (",nochanneling:" .. s.name) or "") .. "]" end
  end
  for _, id in ipairs(ns.SLOTS) do
    local s = sl[id]
    for _, w in ipairs(s and s.with or {}) do
      lines[#lines + 1] = ns.IsTrinket(w) and ("/use [" .. excl(id) .. "]" .. sp .. w.slot)
        or ("/cast [" .. excl(id) .. "]" .. sp .. ns.CastName(w))
    end
  end
  for _, id in ipairs(ns.SLOTS) do
    local s = setup.slots[id]
    local cond = conds[id]
    if setup.compact and hasItem and cond then -- drop exclusions no filled slot needs
      if not sl.ctrl then cond = cond:gsub(",nomod:ctrl", "") end
      if not sl.altshift then cond = cond:gsub(",nomod:shift", ""):gsub(",nomod:alt", "") end
    end
    if s and s.seq then
      seqs[#seqs + 1] = seqLine(s, cond, setup.compact)
    elseif s and s.pet then
      pets[#pets + 1] = "/pet" .. s.pet .. " [" .. cond .. (s.pet == "moveto" and ",@cursor" or "") .. "]"
    elseif s and s.petSpecial then
      for _, p in ipairs(special) do casts[#casts + 1] = "[" .. cond .. ",pet:" .. p[1] .. "]" .. sp .. p[2] end
    elseif s and s.item == "HEAL" then -- potion in combat, bandage out
      uses[#uses + 1] = "[" .. cond .. ",combat]" .. sp .. use("POT") .. sep .. "[" .. cond .. "]" .. sp .. use("BAND")
    elseif s and s.item == "EAT" then -- one /use line uses one item: the drink gets its own line
      uses[#uses + 1] = "[" .. cond .. ",nocombat]" .. sp .. use("FOOD")
      drinks[#drinks + 1] = "/use [" .. cond .. ",nocombat]" .. sp .. use("DRINK")
    elseif s and s.item then
      uses[#uses + 1] = "[" .. cond .. "]" .. sp .. use(s.item)
    elseif s and s.name then
      local mo = s.mouseover and (s.kind == "harm" or s.kind == "help")
      local nc = s.noclip and (",nochanneling:" .. s.name) or "" -- noclip implies exclusive conds, so cond is set
      local c
      if mo then
        c = "[" .. (cond and cond .. "," or "") .. "@mouseover," .. s.kind .. ",nodead" .. nc .. "][" .. (cond or "") .. nc .. "]" .. sp
      elseif cond then c = "[" .. cond .. nc .. "]" .. sp
      else c = "" end
      casts[#casts + 1] = c .. (s.keepOn and "!" or "") .. ns.CastName(s)
    end
  end
  for _, l in ipairs(pets) do lines[#lines + 1] = l end
  if #uses > 0 then lines[#lines + 1] = "/use " .. table.concat(uses, sep) end
  for _, l in ipairs(drinks) do lines[#lines + 1] = l end
  for _, l in ipairs(seqs) do lines[#lines + 1] = l end
  if #casts > 0 or (#uses == 0 and #pets == 0 and #seqs == 0) then lines[#lines + 1] = "/cast " .. table.concat(casts, sep) end
  return table.concat(lines, "\n")
end

ns.MAX = 255

-- Name of the macro Apply writes for a key. Key first: macro window and bars show ~4 chars.
local SHORT = { SPACE = "Spc", BUTTON3 = "M3", BUTTON4 = "M4", BUTTON5 = "M5" }
function ns.ShortKey(key) return SHORT[key] or key end
function ns.MacroName(key) return (SHORT[key] or key) .. " FK" end
function ns.OldMacroName(key) return "FKB " .. key end

-- The game hands macro bodies back with its own line endings and trailing whitespace,
-- so a plain ~= reports a change that is not there.
local function norm(s) return ((s or ""):gsub("\r\n?", "\n"):gsub("[ \t]+\n", "\n"):gsub("%s+$", "")) end
function ns.SameMacro(a, b) return norm(a) == norm(b) end

-- Plan to move macros from old names to new ones. keys: list of keys; exists: set of macro
-- names in game; macros: backup.macros. Returns renames {from,to}, old names to delete, new backup map.
function ns.RenamePlan(keys, exists, macros)
  local renames, deletes, out = {}, {}, ns.Copy(macros or {})
  for _, key in ipairs(keys) do
    local old, new = ns.OldMacroName(key), ns.MacroName(key)
    if exists[old] and not exists[new] then renames[#renames + 1] = { from = old, to = new }
    elseif exists[old] and out[old] == false then deletes[#deletes + 1] = old end
    local keepOld = exists[old] and exists[new] and out[old] ~= false -- player's own macro stays
    if out[old] ~= nil and not keepOld then
      if out[new] == nil then out[new] = out[old] end
      out[old] = nil
    end
  end
  return renames, deletes, out
end

-- Light color for the macro preview: command words gold, [conditions] blue, the rest as is.
function ns.ColorMacro(text)
  local out = {}
  for line in (text .. "\n"):gmatch("(.-)\n") do
    local cmd, rest = line:match("^([/#]%S+)(.*)$")
    rest = (rest or line):gsub("%[[^%]]*%]", "|cff7fb8ff%0|r")
    out[#out + 1] = (cmd and ("|cffffd100" .. cmd .. "|r") or "") .. rest
  end
  return table.concat(out, "\n")
end

-- Macro text that fits in 255 chars. Over the limit: first the compact form (no spaces
-- after ";" and "]", exclusions only for filled slots; ponytail: spacing trick unverified in game), then drop mouseover from the slot whose
-- removal saves the most chars (ties: SLOTS order), repeat until it fits.
-- max: the limit (default ns.MAX; the guide data check uses less, as headroom for longer localized names).
-- Returns text, length, trimmed (slot ids that lost mouseover, apply them to saved data).
-- Still over with no mouseover left: returns nil, length, trimmed, errSlot, where errSlot
-- is the slot with the longest text (the one most worth changing; item slots never are).
-- A sequence counts with its whole spell list.
local function textLen(s)
  if s.seq then local n = 0; for _, x in ipairs(s.seq) do n = n + #ns.CastName(x) + 2 end; return n end
  local n = s.name and #ns.CastName(s)
  for _, w in ipairs(s.with or {}) do n = (n or 0) + (ns.IsTrinket(w) and 22 or #ns.CastName(w) + 20) end -- "/cast [cond] " per extra
  return n
end
function ns.FitMacro(setup, best, class, max)
  max = max or ns.MAX
  local slots = {}
  for id, s in pairs(setup.slots) do slots[id] = ns.Copy(s) end
  local copy = { slots = slots, targetEnemy = setup.targetEnemy, petAttack = setup.petAttack, startAttack = setup.startAttack }
  local trimmed, text = {}, ns.MacroText(copy, best, class)
  if #text > max then copy.compact = true; text = ns.MacroText(copy, best, class) end
  while #text > max do
    local pick, pickText
    for _, id in ipairs(ns.SLOTS) do
      local s = slots[id]
      if s and s.mouseover and s.name then
        s.mouseover = false
        local t = ns.MacroText(copy, best, class)
        s.mouseover = true
        if t ~= text and (not pickText or #t < #pickText) then pick, pickText = id, t end
      end
    end
    if not pick then
      local errSlot
      for _, id in ipairs(ns.SLOTS) do
        local n = slots[id] and textLen(slots[id])
        if n and (not errSlot or n > textLen(slots[errSlot])) then errSlot = id end
      end
      return nil, #text, trimmed, errSlot
    end
    slots[pick].mouseover = false
    trimmed[#trimmed + 1] = pick
    text = pickText
  end
  return text, #text, trimmed
end

-- Binding command -> first action slot - 1 (native commands EllesmereUI bars use too).
ns.BAR_BASE = { ACTIONBUTTON = 0, MULTIACTIONBAR3BUTTON = 24, MULTIACTIONBAR4BUTTON = 36,
  MULTIACTIONBAR2BUTTON = 48, MULTIACTIONBAR1BUTTON = 60, MULTIACTIONBAR5BUTTON = 144,
  MULTIACTIONBAR6BUTTON = 156, MULTIACTIONBAR7BUTTON = 168 }
local BAR_ORDER = { "ACTIONBUTTON", "MULTIACTIONBAR1BUTTON", "MULTIACTIONBAR2BUTTON", "MULTIACTIONBAR3BUTTON",
  "MULTIACTIONBAR4BUTTON", "MULTIACTIONBAR5BUTTON", "MULTIACTIONBAR6BUTTON", "MULTIACTIONBAR7BUTTON" }

function ns.SlotOf(cmd)
  if not cmd then return end
  local bar, n = cmd:match("^(%u+%d*BUTTON)(%d+)$")
  if bar and ns.BAR_BASE[bar] then return ns.BAR_BASE[bar] + tonumber(n) end
end

-- Action slot -> binding command (inverse of SlotOf), nil for slots off the known bars.
function ns.CommandOf(slot)
  for bar, base in pairs(ns.BAR_BASE) do
    if slot > base and slot <= base + 12 then return bar .. (slot - base) end
  end
end

-- First slot, bar by bar, for which used(slot, command) is false. Returns slot, command.
function ns.FirstEmptySlot(used)
  for _, bar in ipairs(BAR_ORDER) do
    for n = 1, 12 do
      local slot, cmd = ns.BAR_BASE[bar] + n, bar .. n
      if not used(slot, cmd) then return slot, cmd end
    end
  end
end

-- Account-wide settings (FoilKeybindsAccount.settings). Numbers have a range { min, max, step },
-- strings a list of choices. Defaults match the look before settings existed.
ns.SETTING_DEFAULTS = {
  scale = 1, textSize = "normal", keyIcon = 26,
  cheatLayout = "rows", cheatScale = 1, cheatIcon = 24, cheatBg = 100, cheatBorder = true,
  cheatLabels = true, cheatHideEmpty = false, cheatHighlight = true, cheatLock = false,
  compartment = true, chat = true,
}
ns.SETTING_RANGES = {
  scale = { 0.7, 1.5, 0.05 }, keyIcon = { 18, 34, 2 },
  cheatScale = { 0.6, 1.6, 0.05 }, cheatIcon = { 16, 40, 2 }, cheatBg = { 0, 100, 5 },
}
ns.SETTING_CHOICES = { textSize = { "small", "normal", "large" }, cheatLayout = { "rows", "cols", "keyboard" } }

-- Clamps a number into r = { min, max, step } and snaps it to the step without float noise
-- (1.1 stays 1.1, never 1.1000000001).
function ns.Snap(v, r)
  local lo, hi, step = r[1], r[2], r[3]
  v = lo + math.floor((v - lo) / step + 0.5) * step
  return tonumber(("%.4f"):format(math.max(lo, math.min(hi, v))))
end

-- One setting checked against its default: wrong type or unknown choice gives the default.
function ns.CheckSetting(key, v)
  local d = ns.SETTING_DEFAULTS[key]
  if type(v) ~= type(d) then return d end
  if ns.SETTING_RANGES[key] then return ns.Snap(v, ns.SETTING_RANGES[key]) end
  if ns.SETTING_CHOICES[key] then
    for _, c in ipairs(ns.SETTING_CHOICES[key]) do if c == v then return v end end
    return d
  end
  return v
end

-- New table with every known key: saved values kept (checked), new keys get defaults, unknown keys dropped.
function ns.MergeSettings(saved)
  local out = {}
  for k in pairs(ns.SETTING_DEFAULTS) do out[k] = ns.CheckSetting(k, (saved or {})[k]) end
  return out
end

-- Deep copy of plain tables (setups, snapshots).
function ns.Copy(t)
  if type(t) ~= "table" then return t end
  local c = {}
  for k, v in pairs(t) do c[k] = ns.Copy(v) end
  return c
end

-- Deep equality of plain tables.
function ns.Same(a, b)
  if type(a) ~= "table" or type(b) ~= "table" then return a == b end
  for k, v in pairs(a) do if not ns.Same(v, b[k]) then return false end end
  for k in pairs(b) do if a[k] == nil then return false end end
  return true
end

-- Saved key sets (FoilKeybindsDB.saved), newest first: { name, keys, auto }. Auto sets come before
-- anything replaces the keys; one is skipped when those keys are already saved, and only the newest
-- MAX_AUTO stay. Manual sets stay until deleted. Returns true when the set went in.
ns.MAX_AUTO = 10
function ns.PushSaved(list, set)
  if not next(set.keys) then return false end
  if set.auto then for _, s in ipairs(list) do if ns.Same(s.keys, set.keys) then return false end end end
  table.insert(list, 1, set)
  local autos = 0
  for _, s in ipairs(list) do if s.auto then autos = autos + 1 end end
  for i = #list, 1, -1 do
    if autos <= ns.MAX_AUTO then break end
    if list[i].auto then table.remove(list, i); autos = autos - 1 end
  end
  return true
end

-- index = class -> { "Name-Realm" = keys }. Other characters of that class, sorted, without me.
function ns.SameClass(index, class, me)
  local out = {}
  for name in pairs(index[class] or {}) do if name ~= me then out[#out + 1] = name end end
  table.sort(out)
  return out
end

-- Spellbooks list every rank; macros cast by name (highest known rank), so keep one entry
-- per name. list = { name, spellID, rank (number or nil), sub }. Higher rank wins; without
-- ranks the later entry wins (spellbooks list ranks in ascending order). Sorted by name.
function ns.DedupeSpells(list)
  local byName, out = {}, {}
  for _, s in ipairs(list) do
    local old = byName[s.name]
    if not old or not (old.rank and s.rank and old.rank > s.rank) then byName[s.name] = s end
  end
  for _, s in pairs(byName) do out[#out + 1] = s end
  table.sort(out, function(a, b) return a.name < b.name end)
  return out
end

-- What's Training catalog -> future spells. Keeps trainer/quest spells (no pet tomes, weapon
-- skills or pet abilities) with a name not in learned (name -> true). One entry per name:
-- level of the first rank, spellID and icon of the highest rank (rank from subText, else level).
-- Returns { spellID, name, level, icon, future = true }, sorted by level then name.
function ns.FutureFrom(catalog, learned)
  local byName, out = {}, {}
  for _, e in ipairs(catalog or {}) do
    if (e.kind == "trainer" or e.kind == "quest") and not e.petAbility and e.name and type(e.id) == "number"
      and not learned[e.name] then
      local r = tonumber(e.subText and e.subText:match("(%d+)")) or e.level
      local o = byName[e.name]
      if not o then byName[e.name] = { spellID = e.id, name = e.name, level = e.level, icon = e.icon, r = r, future = true }
      else
        if r > o.r then o.spellID, o.icon, o.r = e.id, e.icon, r end
        o.level = math.min(o.level, e.level)
      end
    end
  end
  for _, s in pairs(byName) do s.r = nil; out[#out + 1] = s end
  table.sort(out, function(a, b) if a.level ~= b.level then return a.level < b.level end return a.name < b.name end)
  return out
end

-- What a slot rebuilt from a sequence keeps from the slot it replaces: cast with and stop casting.
local function carry(from, to) to.with, to.stopCast = from.with, from.stopCast; return to end

-- keys = key -> setup; lookup(spellID) -> current name, false (spell is gone) or nil (not loaded
-- yet: left as it is). byName(name) -> spellID or nil, fills slots stored without an ID (silent).
-- Returns a repaired copy and a change list { key, slot, kind = "renamed"|"removed", old, new, pos },
-- pos = place in a sequence. A sequence left with one spell becomes a plain slot, with none it is cleared.
-- Item and pet slots are never touched.
function ns.Repair(keys, lookup, byName)
  local out, changes = ns.Copy(keys), {}
  local function fix(key, slot, s, pos) -- false when the spell is gone
    if not s.spellID and byName then s.spellID = byName(s.name) end
    if not s.spellID then return true end
    local now = lookup(s.spellID)
    if now == false then
      changes[#changes + 1] = { key = key, slot = slot, kind = "removed", old = s.name, pos = pos }
      return false
    end
    if now and now ~= s.name then
      changes[#changes + 1] = { key = key, slot = slot, kind = "renamed", old = s.name, new = now, pos = pos }
      s.name = now
    end
    return true
  end
  for key, setup in pairs(out) do
    for _, id in ipairs(ns.SLOTS) do
      local s = setup.slots and setup.slots[id]
      if s and s.seq then
        local kept = {}
        for i, x in ipairs(s.seq) do if fix(key, id, x, i) then kept[#kept + 1] = x end end
        if #kept == 0 then setup.slots[id] = nil
        elseif #kept == 1 then setup.slots[id] = carry(s, ns.Unseq(kept[1]))
        else s.seq = kept end
      elseif s and s.name and not fix(key, id, s) then
        setup.slots[id] = nil
      end
      local left = setup.slots and setup.slots[id]
      if left and left.with then -- cast with spells: renamed or dropped, the slot stays
        local kept = {}
        for _, w in ipairs(left.with) do if ns.IsTrinket(w) or fix(key, id, w) then kept[#kept + 1] = w end end
        left.with = #kept > 0 and kept or nil
      end
    end
  end
  return out, changes
end

-- Sequence spell back to a plain slot (one spell left), mouseover off.
function ns.Unseq(x) return { spellID = x.spellID, name = x.name, kind = x.kind, mouseover = false, rankText = x.rankText } end

-- Sequence edits. Each returns a new slot value and never changes its input (the caller keeps it for undo).
-- entry = { spellID, name, kind }. A plain spell plus one entry becomes a sequence, reset on target and combat.
ns.MAXSEQ = 9
-- A step can be added to a plain spell or to a sequence with room; never to items or pet commands.
function ns.CanAddStep(s)
  return s ~= nil and (s.seq or s.name) ~= nil and not (s.seq and #s.seq >= ns.MAXSEQ)
end
function ns.AddStep(s, entry)
  if not ns.CanAddStep(s) then return ns.Copy(s) end
  if s.seq then
    local new = ns.Copy(s); new.seq[#new.seq + 1] = ns.Copy(entry); return new
  end
  return { seq = { { spellID = s.spellID, name = s.name, kind = s.kind, rankText = s.rankText }, ns.Copy(entry) }, reset = { target = true, combat = true },
    with = ns.Copy(s.with), stopCast = s.stopCast } -- no clip and keep on are plain-spell only
end
-- Swaps step i with step i + delta (delta -1 = up, 1 = down) when both exist.
function ns.MoveStep(s, i, delta)
  local new, j = ns.Copy(s), i + delta
  if new.seq[i] and new.seq[j] then new.seq[i], new.seq[j] = new.seq[j], new.seq[i] end
  return new
end
-- Removes step i; one step left gives the plain spell back.
function ns.RemoveStep(s, i)
  local new = ns.Copy(s)
  table.remove(new.seq, i)
  if #new.seq > 1 then return new end
  return carry(new, ns.Unseq(new.seq[1]))
end

-- Cast with: spells that fire first on the same press (racials with no global cooldown), up to 2,
-- on a plain spell or a sequence. entry = { spellID, name }.
ns.MAXWITH = 3
function ns.CanAddWith(s)
  return s ~= nil and (s.seq or s.name) ~= nil and #(s.with or {}) < ns.MAXWITH
end
function ns.AddWith(s, entry)
  local new = ns.Copy(s)
  if ns.CanAddWith(s) then new.with = new.with or {}; new.with[#new.with + 1] = ns.Copy(entry) end
  return new
end
function ns.RemoveWith(s, i)
  local new = ns.Copy(s)
  table.remove(new.with, i)
  if #new.with == 0 then new.with = nil end
  return new
end

-- A stored spell counts as known when its ID is known or any spell with its name is learned
-- (picker stores the highest rank; the macro casts by name, so the learned rank fires).
-- knownID(spellID) -> bool, learned = name -> true.
function ns.Known(spellID, name, knownID, learned)
  return (spellID ~= nil and knownID(spellID)) or (name ~= nil and learned[name]) or false
end

-- The setup a macro is written from: sequence steps the player does not know yet are left out
-- (known(step) -> bool), one known step left is a plain cast, none known keeps the whole sequence
-- (an empty slot would write a bare /cast). Returns a copy; the stored keys keep every step.
function ns.KnownSteps(setup, known)
  local out = ns.Copy(setup)
  for id, s in pairs(out.slots) do
    if s.seq then
      local kept = {}
      for _, x in ipairs(s.seq) do if known(x) then kept[#kept + 1] = x end end
      if #kept == 1 then out.slots[id] = carry(s, ns.Unseq(kept[1]))
      elseif #kept > 1 then s.seq = kept end
    end
  end
  return out
end

-- Item swap chat lines: one entry per applied key and item slot whose best item changed.
-- old/new = BestItems() output. Returns { key, slot, from, to } (names, nil = none), sorted.
function ns.ItemChanges(old, new, applied)
  local out = {}
  for key, setup in pairs(applied or {}) do
    for _, id in ipairs(ns.SLOTS) do
      local s = setup.slots[id]
      local a, b = s and s.item and old[s.item], s and s.item and new[s.item]
      if s and s.item and (a and (a.sig or a.id)) ~= (b and (b.sig or b.id)) then
        out[#out + 1] = { key = key, slot = id, from = a and a.name, to = b and b.name }
      end
    end
  end
  table.sort(out, function(x, y) if x.key ~= y.key then return x.key < y.key end return x.slot < y.slot end)
  return out
end

-- Master switch start state: a saved value wins; first time, ON only for a character that
-- already has applied keys (an existing setup keeps working), OFF on a fresh install.
function ns.ManageStart(saved, applied)
  if saved ~= nil then return saved end
  return applied ~= nil and next(applied) ~= nil
end

-- GrimorioSetup import. data = GrimorioSetupData; lookup(name) -> spellID, kind (both may be nil).
-- Returns keys (key -> setup) and lost = list of { key, text } (macro parts not kept) or
-- { key, skipped = true } (whole macro left out).
local MODSLOT = { [""] = "normal", Shift = "shift", Alt = "alt", ["Alt+Shift"] = "altshift" }
function ns.ImportGrimorio(data, lookup)
  local keys, lost = {}, {}
  for _, m in ipairs(data) do
    local key
    for _, k in ipairs(m.keys) do
      local base = k:match("[^-]+$")
      if key and base ~= key then key = false; break end
      key = key == nil and base or key
    end
    local pet = false
    for line in m.body:gmatch("[^\n]+") do if line:find("^/pet") and not line:find("^/petattack") then pet = true end end
    if not key or pet then lost[#lost + 1] = { key = m.name, skipped = true }
    else
      local setup, byName, items = { slots = {} }, {}, {}
      for _, s in ipairs(m.spells) do
        local slot = MODSLOT[s.mod]
        if s.item then setup.slots[slot] = { item = s.item }; items[s.item] = true
        else
          local id, kind = lookup(s.name)
          setup.slots[slot] = { spellID = id, name = s.name, kind = kind or "other", mouseover = false }
          byName[s.name] = setup.slots[slot]
        end
      end
      local function lose(t) lost[#lost + 1] = { key = key, text = t } end
      for line in m.body:gmatch("[^\n]+") do
        if line:find("^#showtooltip") then -- same tooltip either way
        elseif line:find("^/targetenemy") then setup.targetEnemy = true
        elseif line:find("^/petattack") then setup.petAttack = true
        elseif line:find("^/use") then
          -- kept only as the item slot itself: no token, unknown token or conditions are lost
          local keep = line:find("{%u+}") and not line:find("%[")
          for tok in line:gmatch("{(%u+)}") do if not items[tok] then keep = false end end
          if not keep then lose(line) end
        elseif line:find("^/cast") then
          for seg in line:sub(6):gmatch("[^;]+") do
            seg = seg:match("^%s*(.-)%s*$")
            local name = seg:match("%]%s*([^%]]+)$") or seg
            local bang = name:sub(1, 1) == "!"
            if bang then name = name:sub(2) end
            local s = byName[name]
            if not s and not seg:find("%[") and not setup.slots.normal then -- bare fallback, e.g. R Shadow Bolt
              local id, kind = lookup(name)
              s = { spellID = id, name = name, kind = kind or "other", mouseover = false }
              setup.slots.normal, byName[name] = s, s
            end
            if not s or bang or seg:find("@cursor") or seg:find("pet:") then lose(seg) end
            if s and seg:find("@mouseover") then s.mouseover, s.kind = true, seg:find(",help") and "help" or "harm" end
          end
        else lose(line) end
      end
      keys[key] = setup
    end
  end
  return keys, lost
end

-- Guide (v4). Level brackets, one template each: index = bracket number.
ns.BRACKETS = { { 1, 19 }, { 20, 39 }, { 40, 60 } }
function ns.BracketOf(level)
  for i, b in ipairs(ns.BRACKETS) do if level <= b[2] then return i end end
  return #ns.BRACKETS
end
function ns.BracketRange(b) return ns.BRACKETS[b][1] .. "-" .. ns.BRACKETS[b][2] end
-- used = the saved used template { bracket, told } (nil: never used one). Returns the bracket of level
-- when it is above both the used and the told bracket (time for the one chat line), else nil.
function ns.LevelUpBracket(used, level)
  if not used then return end
  local b = ns.BracketOf(level)
  if b > used.bracket and b > (used.told or 0) then return b end
end

-- groups = { { groupID, spent }, ... } in the game's order (nil when the talent API answered nothing).
-- Returns the group with the most points (first one on a tie) and true, or suggested and false.
function ns.GuessSpec(groups, suggested)
  local best, most = suggested, 0
  for _, grp in ipairs(groups or {}) do
    if (grp.spent or 0) > most then best, most = grp.groupID, grp.spent end
  end
  return best, most > 0
end

-- template = key -> slot -> { spellID, name (English), talent }, { item = "HS" } or a sequence
-- { seq = { spell, ... }, reset }; lookup(spellID) -> localized name, kind (nil when unknown). Returns a new
-- keys table (key -> { slots }), stored shape, and the spell IDs the lookup had no name for. Those keep ID
-- and English name (they show faded); no kind means "other".
function ns.TemplateKeys(template, lookup)
  local keys, missing = {}, {}
  local function named(s)
    local name, kind = lookup(s.spellID)
    if not name then missing[#missing + 1] = s.spellID end
    return name or s.name, kind or "other"
  end
  for key, slots in pairs(template) do
    local setup = { slots = {} }
    for id, s in pairs(slots) do
      if s.item then setup.slots[id] = { item = s.item }
      elseif s.seq then
        local seq = {}
        for i, x in ipairs(s.seq) do local name, kind = named(x); seq[i] = { spellID = x.spellID, name = name, kind = kind } end
        setup.slots[id] = { seq = seq, reset = ns.Copy(s.reset) }
      else
        setup.slots[id] = ns.NewSlot(s.spellID, named(s))
      end
    end
    keys[key] = setup
  end
  return keys, missing
end

-- Use safety: fits every key of keys (fresh TemplateKeys output, changed in place) in 255 with the real
-- names: mouseover off where it had to go, a key that still does not fit is removed. Returns the removed keys, sorted.
function ns.FitKeys(keys, best)
  local dropped = {}
  for key, setup in pairs(keys) do
    local text, _, trimmed = ns.FitMacro(setup, best)
    if text then for _, id in ipairs(trimmed) do setup.slots[id].mouseover = false end
    else dropped[#dropped + 1] = key end
  end
  for _, key in ipairs(dropped) do keys[key] = nil end
  table.sort(dropped)
  return dropped
end

-- Board keys a layout may use, in board order (UI.lua LAYOUT without W A S D).
ns.BOARD = { "1", "2", "3", "4", "5", "Q", "E", "R", "T", "F", "G", "Z", "X", "C", "V", "SPACE", "BUTTON3", "BUTTON4", "BUTTON5" }

-- Key and slot a spell is on in keys: first a plain press on any key, then Shift, Ctrl, Alt, Alt+Shift
-- (ns.COLUMNS), board order inside each. Any rank: the player's keys hold the picker's rank, the guide
-- the first one, so pass the localized name (from the spell lookup, not the English fallback) as well.
-- Spells inside a sequence or cast with count. Nil when the spell is on no key.
function ns.KeyOf(keys, spellID, name)
  local function hit(x) return (spellID ~= nil and x.spellID == spellID) or (name ~= nil and x.name == name) end
  for _, slot in ipairs(ns.COLUMNS) do
    for _, key in ipairs(ns.BOARD) do
      local s = keys[key] and keys[key].slots[slot]
      if s then
        for _, x in ipairs(s.seq or { s }) do if x.name and hit(x) then return key, slot end end
        for _, x in ipairs(s.with or {}) do if hit(x) then return key, slot end end
      end
    end
  end
end

-- "Shift+Q" for a key and slot (KeyOf's answer); labels = the locale table (SLOT_*, KEY_*).
function ns.KeyLabel(key, slot, labels)
  local k = labels["KEY_" .. key] or key
  return slot == "normal" and k or labels["SLOT_" .. slot] .. "+" .. k
end

-- class = FoilKeybindsGuides[CLASS]. The spec's own template for the bracket, else for bracket 1 the
-- class's shared template (class.shared), else nil.
function ns.TemplateFor(class, groupID, bracket)
  local spec = class.specs[groupID]
  if not spec then return end
  return (spec.templates or {})[bracket] or (bracket == 1 and class.shared or nil)
end

-- Recommended macros (Macros tab, data in FoilKeybinds_Guides/Macros.lua).
-- lookup(id) -> client name, kind (nil: not loaded); known(id) -> the player has the spell;
-- subtext(id) -> the client's rank text ("Rank 1") or nil. Returns the slot and the IDs lookup could not name.
function ns.MacroSlot(entry, lookup, known, subtext)
  local e, missing = entry.slot, {}
  local function named(id, english)
    local name, kind = lookup(id)
    if not name then missing[#missing + 1] = id end
    return name or english, kind or "other"
  end
  local name, kind = named(e.spellID, e.name)
  local slot = ns.NewSlot(e.spellID, name, kind, nil, e.rank and subtext(e.spellID) or nil)
  slot.noclip, slot.keepOn, slot.stopCast = e.noclip, e.keepOn, e.stopCast
  for _, w in ipairs(e.with or {}) do
    if not w.racial or known(w.spellID) then -- racials: only the one this character has
      slot.with = slot.with or {}
      slot.with[#slot.with + 1] = { spellID = w.spellID, name = (named(w.spellID, w.name)) }
    end
  end
  -- Spells cast first (with) and /petattack go to the target: the main spell must too, not to a mouseover.
  if slot.with or (entry.key and entry.key.petAttack) then slot.mouseover = false end
  return slot, missing
end

-- Copy only text: {id} -> the client's name, {id:rank} -> Name(Rank) or Name with no rank text.
-- An ID lookup cannot name uses names[id] (English) and is reported in missing.
function ns.MacroCopyText(text, lookup, subtext, names)
  local missing = {}
  local out = text:gsub("{(%d+)(:?%a*)}", function(n, rank)
    local id = tonumber(n)
    local name = lookup(id)
    if not name then missing[#missing + 1] = id; name = names and names[id] or n end
    local r = rank == ":rank" and subtext(id)
    return r and (name .. "(" .. r .. ")") or name
  end)
  return out, missing
end

-- What placing a slot in column would do: old = the slot there now, newFlags = key flags it turns on
-- (sorted), others = another column of the key holds a slot (key flags change those too).
function ns.PlaceInfo(setup, column, flags)
  local info = { old = setup.slots[column], newFlags = {}, others = false }
  for f, on in pairs(flags or {}) do if on and not setup[f] then info.newFlags[#info.newFlags + 1] = f end end
  table.sort(info.newFlags)
  for id in pairs(setup.slots) do if id ~= column then info.others = true end end
  return info
end

function ns.PlaceMacro(setup, column, slot, flags)
  setup.slots[column] = slot
  for f, on in pairs(flags or {}) do if on then setup[f] = true end end
end

-- groups = what the talent API gave ({ groupID, displayName, orderIndex, spent }, nil when it answered
-- nothing); class = FoilKeybindsGuides[CLASS]. Returns the specs the guide knows in the game's order:
-- { groupID, name (game name, else the data's English one), spent }. No known group: the data's specs by
-- group ID with no points. ponytail: group ID order is not the game order for every class (Hunter, Druid).
function ns.GuideSpecs(groups, class)
  local l = {}
  for _, g in ipairs(groups or {}) do
    local spec = class.specs[g.groupID]
    if spec then l[#l + 1] = { groupID = g.groupID, name = g.displayName or spec.name, spent = g.spent or 0, order = g.orderIndex or 0 } end
  end
  if #l == 0 then
    for gid, spec in pairs(class.specs) do l[#l + 1] = { groupID = gid, name = spec.name, spent = 0, order = gid } end
  end
  table.sort(l, function(a, b) return a.order < b.order end)
  return l
end

-- Home keys (v6): each guide key has one meaning (kind of spell), the same for every class except BUTTON5:
-- Wand Shoot for the casters, the second attack for the others. Meanings in wizard step order; names and
-- why lines: Locale MEANING_<id>, WHY_<id>. Keys off this table (5, SPACE, BUTTON3) stay free in guide layouts.
ns.MEANINGS = { "main", "wand", "second", "cc", "dot", "burst", "items", "interrupt", "defense", "heal", "buff", "form", "pet", "utility" }
local HOME = { BUTTON4 = "main", BUTTON5 = "second", E = "cc", F = "dot", Q = "dot", R = "burst", V = "items",
  ["1"] = "interrupt", ["2"] = "defense", ["3"] = "heal", ["4"] = "buff", T = "buff", G = "pet", C = "form", X = "utility", Z = "utility" }
local CASTER = { MAGE = true, PRIEST = true, WARLOCK = true }
ns.WAND = 5019 -- Wand Shoot
-- Meaning of a guide key for a class token ("WARLOCK"); nil off the home table.
function ns.MeaningOf(key, class)
  if key == "BUTTON5" and CASTER[class] then return "wand" end
  return HOME[key]
end

-- Guide data check: every problem in one class table (FoilKeybindsGuides[token]), as text, sorted.
-- Empty list = good. Templates use home keys only and must fit GUIDE_MAX with English names, mouseover on,
-- no items in bags. A caster has Wand Shoot on BUTTON5 in every range.
ns.GUIDE_MAX = 230
local MOVE, ITEM, SLOT = { W = true, A = true, S = true, D = true }, {}, {}
for _, c in ipairs(ns.ITEMS) do ITEM[c] = true end
for _, id in ipairs(ns.SLOTS) do SLOT[id] = true end
function ns.CheckGuide(class, token)
  local p = {}
  local function bad(where, what) p[#p + 1] = where .. ": " .. what end
  local function text(v) return type(v) == "string" and v ~= "" end
  local function checkTemplate(where, t)
    local before = #p
    for key, slots in pairs(t) do
      local at = where .. " key " .. key
      if MOVE[key] then bad(at, "movement key")
      elseif not HOME[key] then bad(at, "not a home key") end
      for id, s in pairs(slots) do
        local sat = at .. " " .. tostring(id)
        if not SLOT[id] then bad(sat, "unknown slot")
        elseif s.with then bad(sat, "cast with not allowed in templates")
        elseif s.pet or s.petSpecial then bad(sat, "pet command not allowed in templates")
        elseif s.item then if not ITEM[s.item] then bad(sat, "unknown item category " .. tostring(s.item)) end
        elseif s.seq then
          for i, x in ipairs(s.seq) do
            if not (x.spellID and text(x.name)) then bad(sat .. " step " .. i, "needs a spell ID and a name") end
          end
        elseif not (s.spellID and text(s.name)) then bad(sat, "needs a spell ID and a name") end
      end
    end
    if #p > before then return end -- fit only a template that is well formed (bad slots break MacroText)
    for key, setup in pairs(ns.TemplateKeys(t, function() return nil, "harm" end)) do
      local fit, len = ns.FitMacro(setup, {}, nil, ns.GUIDE_MAX)
      if not fit then bad(where .. " key " .. key, "macro over 230 characters (" .. len .. ")") end
    end
  end
  if not class.specs[class.suggested] then bad("class", "suggested spec is not one of its specs") end
  if class.shared then checkTemplate("shared bracket 1", class.shared) end
  for gid, spec in pairs(class.specs) do
    local where = "spec " .. gid
    if not text(spec.name) then bad(where, "no English name") end
    if #(spec.priority or {}) == 0 then bad(where, "no priority list") end
    for i, r in ipairs(spec.priority or {}) do
      local at = where .. " row " .. i
      if not r.spellID then bad(at, "no spell ID") end
      if type(r.level) ~= "number" then bad(at, "no learn level") end
      if not text(r.en) then bad(at, "no en text") end
      if not text(r.ptBR) then bad(at, "no ptBR text") end
    end
    for b in ipairs(ns.BRACKETS) do
      local t = (spec.templates or {})[b]
      if t then checkTemplate(where .. " bracket " .. b, t)
      elseif not ns.TemplateFor(class, gid, b) then bad(where, "no template for bracket " .. b) end
      local used = CASTER[token] and ns.TemplateFor(class, gid, b)
      local wand = used and used.BUTTON5 and used.BUTTON5.normal
      if used and not (wand and wand.spellID == ns.WAND) then bad(where .. " bracket " .. b, "no Wand Shoot on BUTTON5") end
    end
  end
  table.sort(p)
  return p
end

-- Wizard steps: the template's guide keys that have a meaning (ns.MeaningOf for the class token), in meaning
-- order, board order inside one. Each step: { key = guide key, meaning, n, of } (n of the meaning's keys: "1 of 2").
function ns.WizardSteps(template, class)
  local steps = {}
  for _, m in ipairs(ns.MEANINGS) do
    local group = {}
    for _, k in ipairs(ns.BOARD) do if template[k] and ns.MeaningOf(k, class) == m then group[#group + 1] = k end end
    for i, k in ipairs(group) do steps[#steps + 1] = { key = k, meaning = m, n = i, of = #group } end
  end
  return steps
end

-- Can a group (slots = the guide key's template slots) go on key? False and why ("move", "space", "board").
local BOARDKEY = {}
for _, k in ipairs(ns.BOARD) do BOARDKEY[k] = true end
function ns.Allowed(key, slots)
  if MOVE[key] then return false, "move" end
  if key == "SPACE" and slots.normal then return false, "space" end
  if not BOARDKEY[key] then return false, "board" end
  return true
end

-- A pick map: guide key -> chosen key, false = left out. Pick puts guideKey's group on key; a group
-- already there takes guideKey's old key (the two trade; a group picked back from "left out" leaves the
-- holder out). Returns what moved, { { guideKey, key or false }, ... }, or nil and why when either group
-- may not go where it would land (map unchanged).
function ns.Pick(map, template, guideKey, key)
  local old = map[guideKey]
  if old == key then return {} end
  local ok, why = ns.Allowed(key, template[guideKey])
  if not ok then return nil, why end
  local holder
  for gk, k in pairs(map) do if k == key and gk ~= guideKey then holder = gk end end
  if holder and old then
    ok, why = ns.Allowed(old, template[holder])
    if not ok then return nil, why end
  end
  map[guideKey] = key
  local moved = { { guideKey, key } }
  if holder then map[holder] = old; moved[2] = { holder, old } end
  return moved
end
function ns.Skip(map, guideKey) map[guideKey] = false end

-- First pick map: every guide key on itself, then the saved picks (guide key -> key | false) replayed
-- through Pick in board order, so it is always one group per key. Saved keys not in the template, and
-- picks that no longer fit the group (a plain press on Space), are dropped.
function ns.WizardMap(template, saved)
  local map = {}
  for gk in pairs(template) do map[gk] = gk end
  for _, gk in ipairs(ns.BOARD) do
    local k = saved and saved[gk]
    if map[gk] ~= nil and k == false then ns.Skip(map, gk)
    elseif map[gk] ~= nil and k then ns.Pick(map, template, gk, k) end
  end
  return map
end

-- Saved picks map guide keys, so they are dropped once when the guide layouts move (a version next to them).
-- wizard = FoilKeybindsDB.wizard (nil: never ran). Returns the picks that still hold (nil: none).
ns.PICKS_VERSION = 6
function ns.WizardPicks(wizard)
  if wizard and wizard.picksVersion ~= ns.PICKS_VERSION then wizard.picks, wizard.picksVersion = nil, ns.PICKS_VERSION end
  return wizard and wizard.picks
end

-- Picks to save after a Use: this run's map, plus older picks of guide keys this template lacks
-- (another range) whose key this run does not use.
function ns.MergePicks(old, map)
  local out, taken = ns.Copy(map), {}
  for _, k in pairs(map) do if k then taken[k] = true end end
  for gk, k in pairs(old or {}) do if out[gk] == nil and not (k and taken[k]) then out[gk] = k end end
  return out
end

-- A new template with each group (all its slots) on its chosen key, left-out groups gone. The slot
-- tables are the template's (TemplateKeys copies them), so the guide data never changes.
function ns.BuildTemplate(template, map)
  local out = {}
  for gk, slots in pairs(template) do
    local k = map[gk]
    if k == nil then k = gk end
    if k then out[k] = slots end
  end
  return out
end

-- Target key (Target.lua): one key that targets a mob picked from quest, nearby and seen names.
local function cut(text, word) -- removes the first plain occurrence of word; nil when it is not there
  local i, j = text:find(word, 1, true)
  if i then return text:sub(1, i - 1) .. text:sub(j + 1) end
end
-- fmt = the client's QUEST_MONSTERS_KILLED ("%s slain: %d/%d", or "%2$d/%3$d %1$s slain" on WoW Forever). The words around %s must be in the text;
-- the count and colons go, in either order ("Coyote slain: 3/10" or "3/10 Coyote slain").
function ns.ObjectiveMob(text, fmt)
  if type(fmt) == "string" then fmt = fmt:gsub("%%%d+%$", "%%") end -- "%2$d/%3$d %1$s slain" -> "%d/%d %s slain"
  if type(text) ~= "string" or type(fmt) ~= "string" or not fmt:find("%s", 1, true) then return end
  text = text:gsub("%d+%s*/%s*%d+", "")
  for part in (fmt .. "%s"):gmatch("(.-)%%s") do
    local word = part:gsub("%%d", ""):gsub("[/:]", ""):match("^%s*(.-)%s*$")
    if word ~= "" then text = cut(text, word); if not text then return end end
  end
  local name = text:gsub(":", ""):match("^%s*(.-)%s*$")
  return name ~= "" and name or nil
end

-- Lower case with the Latin accents folded (UTF-8 C3 xx), for the search box.
local FOLD = {}
for b, c in pairs({ [0x80] = "a", [0x81] = "a", [0x82] = "a", [0x83] = "a", [0x84] = "a", [0x87] = "c", [0x88] = "e",
  [0x89] = "e", [0x8A] = "e", [0x8B] = "e", [0x8C] = "i", [0x8D] = "i", [0x8E] = "i", [0x8F] = "i", [0x91] = "n",
  [0x92] = "o", [0x93] = "o", [0x94] = "o", [0x95] = "o", [0x96] = "o", [0x99] = "u", [0x9A] = "u", [0x9B] = "u", [0x9C] = "u" }) do
  FOLD["\195" .. string.char(b)], FOLD["\195" .. string.char(b + 0x20)] = c, c
end
function ns.Fold(s) return (s:gsub("\195[\128-\191]", FOLD):lower()) end

-- quest, near = name lists; seen = set. A name shows in its first group only; empty groups are left out.
function ns.TargetGroups(quest, near, seen, query, picked)
  local q, shown, out = ns.Fold(query or ""), {}, {}
  -- The key's names: first, in click order, whatever the search says.
  if picked and #picked > 0 then
    for _, name in ipairs(picked) do shown[name] = true end
    out[1] = { id = "picked", names = picked }
  end
  local seenList = {}
  for name in pairs(seen or {}) do seenList[#seenList + 1] = name end
  for _, g in ipairs({ { "quest", quest or {} }, { "near", near or {} }, { "seen", seenList } }) do
    local names = {}
    for _, name in ipairs(g[2]) do
      if not shown[name] and ns.Fold(name):find(q, 1, true) then shown[name] = true; names[#names + 1] = name end
    end
    table.sort(names)
    if #names > 0 then out[#out + 1] = { id = g[1], names = names } end
  end
  return out
end

-- Names in order: /targetexact takes the nearest of one name; a later name is tried only while nothing is
-- targeted. The opening clear drops a corpse or a friend, and out of combat any target (a mob clicked by hand
-- must not block the key); in a fight a live target stays. Same as Polestar's Buttons.TargetMacro.
function ns.TargetMacro(names)
  local lines = { "/cleartarget [nocombat][dead][noharm]" }
  for i, name in ipairs(names) do
    if i > 1 then lines[#lines + 1] = "/cleartarget [dead]" end
    lines[#lines + 1] = "/targetexact [noexists] " .. name
  end
  return table.concat(lines, "\n")
end
function ns.TargetFits(names) return #ns.TargetMacro(names) <= 255 end

local MOVE = { W = true, A = true, S = true, D = true }
-- The board's keys (and W A S D), with any modifier, belong to Apply: the target key may not take them.
function ns.TargetKeyRefused(key)
  local base = key:gsub("^%u+%-", ""):gsub("^%u+%-", ""):gsub("^%u+%-", "")
  if MOVE[base] then return true end
  for _, k in ipairs(ns.BOARD) do if k == base then return true end end
end

ns.SEEN_CAP = 300
function ns.AddSeen(seen, mapID, name)
  if type(name) ~= "string" or name == "" or not mapID then return false end
  local map = seen[mapID] or {}
  if map[name] then return true end
  local n = 0
  for _ in pairs(map) do n = n + 1 end
  if n >= ns.SEEN_CAP then return false end
  map[name] = true; seen[mapID] = map
  return true
end

return ns
