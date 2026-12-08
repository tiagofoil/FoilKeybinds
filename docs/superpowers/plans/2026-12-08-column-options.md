# Column Options Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** Build the common guide macros with clicks: no clip, keep on (`!`), stop casting first, start attack, trinkets in cast with.

**Architecture:** New flags on the slot table (like `mouseover`) and on the key setup (like `petAttack`), read by `ns.MacroText` in `Core.lua`. The UI adds an Options menu per column (MenuUtil context menu, same widget as the Layouts menu), a Start attack checkbox on the key card, and two trinket rows in the Cast with picker.

**Tech Stack:** Lua 5.1 (WoW 12.x API on WoW Forever), luajit for tests.

**Spec:** `docs/superpowers/specs/2026-12-08-column-options-design.md`

## Global Constraints

- Slot fields: `noclip = true`, `keepOn = true`, `stopCast = true`. Key field: `startAttack = true`. Cast with trinket entry: `{ slot = 13 }` or `{ slot = 14 }`.
- Macro text, exact: `[nochanneling:<plain name>]` appended inside each bracket of the slot's clause; `!` before the cast name; `/stopcasting [<exclusive cond>]`; `/startattack [harm,nodead]`; `/use [<exclusive cond>] 13`.
- Any slot with `noclip` switches the whole macro to the exclusive conditions (`EXCL`), like items.
- `ns.MAXWITH = 3`.
- Every label and tooltip in English and pt-BR (`Locale.lua`), pt-BR from Brazil.
- Commit messages carry no AI attribution lines (public repo).
- Run `luajit tests/run.lua` and `luajit tests/smoke.lua` from the repo root before each commit.

## Review Focus

1. Shift pressed while the normal slot channels with no clip: Shift's spell casts, the normal spell never recasts (Task 1, test "no clip forces exclusive conditions").
2. Old saved keys without the new fields write byte-identical macros (Task 1: the existing 142 tests must stay green, no expected string edited).
3. FitMacro builds a copy of the setup and drops unknown key fields: `startAttack` must survive it (Task 1, test "FitMacro keeps start attack").
4. A trinket entry has no `name` and no `spellID`: Repair, textLen and KeyOf must not error on it (Task 1, tests "trinket survives Repair" and "over-limit macro with trinkets returns errSlot").
5. A no clip slot that becomes a sequence (+ Add spell) loses `noclip` and `keepOn` but keeps `stopCast`, and gets it back after RemoveStep (Task 1, test "options through AddStep and RemoveStep").

---

### Task 1: Core macro text for the new options

**Files:**
- Modify: `FoilKeybinds/Core.lua` (`NewSlot` ~line 107, `MacroText` 139-202, `textLen`/`FitMacro` 253-290, `Repair` 446-483, `Unseq`/`AddStep`/`RemoveStep` 486-516, `MAXWITH` 520, `KnownSteps` 546-557)
- Test: `tests/run.lua` (new tests before the runner loop)

**Interfaces:**
- Consumes: `ns.CastName(x)` (v1.1.0), `EXCL`, `COND`.
- Produces: slot fields `noclip`, `keepOn`, `stopCast`; setup field `startAttack`; with entry `{ slot = 13|14 }`; `ns.MAXWITH = 3`; `ns.IsTrinket(w) -> bool` (true when `w.slot`).

- [ ] **Step 1: Write the failing tests** in `tests/run.lua`, using the file's `eq`, `sp` and `T`:

```lua
local function opt(s, t) for k, v in pairs(t) do s[k] = v end return s end
test("no clip alone", function()
  eq(core.MacroText({ slots = { normal = opt(sp("Drain Life"), { noclip = true }) } }),
    T .. "/cast [nomod,nochanneling:Drain Life] Drain Life")
end)
test("no clip forces exclusive conditions", function()
  eq(core.MacroText({ slots = { normal = opt(sp("Drain Life"), { noclip = true }), shift = sp("Fear") } }),
    T .. "/cast [mod:shift,nomod:alt,nomod:ctrl] Fear; [nomod,nochanneling:Drain Life] Drain Life")
end)
test("no clip with mouseover", function()
  eq(core.MacroText({ slots = { shift = opt(sp("Drain Life", true), { noclip = true }) } }),
    T .. "/cast [mod:shift,nomod:alt,nomod:ctrl,@mouseover,harm,nodead,nochanneling:Drain Life][mod:shift,nomod:alt,nomod:ctrl,nochanneling:Drain Life] Drain Life")
end)
test("keep on", function()
  eq(core.MacroText({ slots = { normal = opt(sp("Shoot", false, "other"), { keepOn = true }) } }), T .. "/cast !Shoot")
end)
test("stop casting first", function()
  eq(core.MacroText({ slots = { shift = opt(sp("Earth Shock"), { stopCast = true }), normal = sp("Lightning Bolt") } }),
    T .. "/stopcasting [mod:shift,nomod:alt,nomod:ctrl]\n/cast [mod:shift] Earth Shock; Lightning Bolt")
end)
test("stop casting on a sequence", function()
  local s = opt(core.AddStep(sp("A"), { spellID = 2, name = "B", kind = "harm" }), { stopCast = true })
  eq(core.MacroText({ slots = { normal = s } }), T .. "/stopcasting [nomod]\n/castsequence [nomod] reset=target/combat A, B")
end)
test("start attack after pet attack", function()
  eq(core.MacroText({ slots = { normal = sp("Sinister Strike") }, petAttack = true, startAttack = true }),
    T .. "/petattack [harm,nodead]\n/startattack [harm,nodead]\n/cast Sinister Strike")
end)
test("trinkets in cast with", function()
  eq(core.MacroText({ slots = { shift = opt(sp("Corruption"), { with = { { slot = 13 }, { slot = 14 } } }) } }),
    T .. "/use [mod:shift,nomod:alt,nomod:ctrl] 13\n/use [mod:shift,nomod:alt,nomod:ctrl] 14\n/cast [mod:shift] Corruption")
end)
test("cast with holds 3", function()
  local s = sp("X")
  for i = 1, 3 do assert(core.CanAddWith(s)); s = core.AddWith(s, { slot = 12 + i }) end
  assert(not core.CanAddWith(s))
end)
test("FitMacro keeps start attack", function()
  assert(core.FitMacro({ slots = { normal = sp("X") }, startAttack = true }):find("/startattack", 1, true))
end)
test("options through AddStep and RemoveStep", function()
  local s = opt(sp("A"), { noclip = true, keepOn = true, stopCast = true })
  local seq = core.AddStep(s, { spellID = 2, name = "B", kind = "harm" })
  eq(seq.noclip, nil); eq(seq.keepOn, nil); eq(seq.stopCast, true)
  eq(core.RemoveStep(seq, 2).stopCast, true)
end)
test("replacing a spell keeps its options", function()
  local new = core.NewSlot(5, "Wrack", "harm", opt(sp("Drain Life"), { noclip = true, stopCast = true }))
  eq(new.noclip, true); eq(new.stopCast, true)
end)
test("trinket survives Repair", function()
  local keys = { R = { slots = { normal = opt(sp("X"), { with = { { slot = 13 } } }) } } }
  local fixed = core.Repair(keys, function() return "X" end, function() return nil end)
  eq(fixed.R.slots.normal.with[1].slot, 13)
end)
test("over-limit macro with trinkets returns errSlot", function()
  local long = string.rep("x", 120)
  local text, _, _, errSlot = core.FitMacro({ slots = { normal = opt(sp(long), { with = { { slot = 13 } } }), shift = sp(long) } })
  eq(text, nil); assert(errSlot)
end)
```

- [ ] **Step 2: Run** `luajit tests/run.lua`. Expected: the new tests FAIL, the 142 old ones pass.

- [ ] **Step 3: Implement in `FoilKeybinds/Core.lua`:**
  - `ns.IsTrinket(w)`: `w.slot ~= nil`.
  - `ns.NewSlot`: when `old and old.name`, copy `old.noclip`, `old.keepOn`, `old.stopCast` (same rule as mouseover).
  - `ns.MacroText`: `hasItem` also true when any slot has `noclip`. After the `/petattack` line, `if setup.startAttack then "/startattack [harm,nodead]"`. Before the cast with loop, one `/stopcasting [<cond>]` line per slot with `stopCast`, in `ns.SLOTS` order, `cond` built exactly like the cast with `cond` (EXCL plus the compact trims). Cast with loop: a trinket entry writes `"/use [" .. cond .. "]" .. sp .. w.slot`. Plain cast: `nc = s.noclip and (",nochanneling:" .. s.name) or ""` appended inside each bracket, cast name `(s.keepOn and "!" or "") .. ns.CastName(s)`.
  - `FitMacro`: the copy carries `startAttack`.
  - `textLen`: a trinket entry counts 22; spell entries keep `#ns.CastName(w) + 20`.
  - `Repair`: skip `fix` for with entries where `ns.IsTrinket(w)` (kept as they are).
  - One local `carry(from, to)` that copies `with` and `stopCast` onto a rebuilt slot; use it in `RemoveStep`, `KnownSteps` and `Repair` wherever they now do `x.with = s.with` after `ns.Unseq`. `AddStep` (plain to sequence) copies `with` and `stopCast` only, so `noclip` and `keepOn` drop.
  - `ns.MAXWITH = 3`.

- [ ] **Step 4: Run** `luajit tests/run.lua`. Expected: `156 tests, 0 failed`.

- [ ] **Step 5: Commit**

```bash
git add FoilKeybinds/Core.lua tests/run.lua
git commit -m "Macro text for no clip, keep on, stop casting, start attack and trinkets in cast with"
```

### Task 2: UI: Options menu, Start attack, trinket rows, labels

**Files:**
- Modify: `FoilKeybinds/UI.lua` (card toggles 364-365, column build 547-583, `drawColumn` 671-722, `card:Refresh` 765-766, `picker:Open` 815-828, `picker:Choose` 866-884)
- Modify: `FoilKeybinds/Game.lua` (`ns.SlotView` area: add `ns.WithIcon(w)`, `ns.WithLabel(w)`)
- Modify: `FoilKeybinds/Locale.lua` (en and ptBR tables)
- Test: `tests/smoke.lua`

**Interfaces:**
- Consumes: Task 1 fields and `ns.IsTrinket(w)`, `ns.MAXWITH = 3`.
- Produces: `ns.WithIcon(w) -> texture` (trinket: `GetInventoryItemTexture("player", w.slot)` or `"Interface\\PaperDoll\\UI-PaperDoll-Slot-Trinket"`; spell: `ns.SpellIcon(w.spellID)`), `ns.WithLabel(w) -> string` (trinket: `L.TRINKET_1`/`L.TRINKET_2`; spell: `ns.CastName(w)`).

- [ ] **Step 1: Locale.** Fix the duplicate key: the `en` table defines `PET_ATTACK` twice (the card label "Pet attacks" at line 29 is overwritten by the picker's "Pet: attack" at line 70; same in ptBR at 233/273), so the card checkbox reads like the picker row. Rename the card one to `PET_ATTACK_KEY` ("Pet attacks" / "Pet ataca") and use it at `UI.lua:365`. Add, en / ptBR:
  - `OPTIONS = "Options"` / `"Opções"`, `OPTIONS_N = "Options (%d)"` / `"Opções (%d)"`
  - `NOCLIP = "Don't clip the channel"` / `"Não cortar o canal"`, tip `NOCLIP_HINT = "Pressing again while channeling does nothing."` / `"Apertar de novo durante o canal não faz nada."`
  - `KEEPON = "Don't toggle off (!)"` / `"Não desligar (!)"`, tip `KEEPON_HINT = "For Shoot, Stealth and similar: pressing again keeps it on."` / `"Para Shoot, Stealth e parecidos: apertar de novo mantém ligado."`
  - `STOPCAST = "Stop casting first"` / `"Parar o cast antes"`, tip `STOPCAST_HINT = "Cancels your current cast, for interrupts."` / `"Cancela o cast atual, para interromper."`
  - `START_ATTACK = "Start attack"` / `"Ligar ataque"`
  - `TRINKET_1 = "Trinket 1"` / `"Berloque 1"`, `TRINKET_2 = "Trinket 2"` / `"Berloque 2"`

- [ ] **Step 2: Key card.** `card.start = toggle("startAttack", L.START_ATTACK, -74)` anchored `TOPLEFT` at x = 190 (same row as Pet attacks); add it to the `SetShown` list in `card:Refresh` and `self.start:SetChecked(setup.startAttack or false)`.

- [ ] **Step 3: Options button per column.** `c.opt = ns.Button(c, 78, 18)` at `TOPRIGHT, -8, -58` (row of Mouseover). OnClick: `MenuUtil.CreateContextMenu(self, function(_, root) ... end)` with three `root:CreateCheckbox(label, isSelected, setSelected)` rows for `noclip`, `keepOn`, `stopCast`; each setter goes through `changeSlot(id, function(x) x.<field> = not x.<field> or nil; return x end)`. On a sequence only the `stopCast` row is created. Tooltips from the `_HINT` strings via `SetTooltip` on each element (skip if the menu API has no tooltip on this client). In `drawColumn`: `c.opt:SetShown(s ~= nil)`, enabled only when `s.name or s.seq` (not items, not pet slots), text `L.OPTIONS_N:format(n)` when n > 0 options are on, else `L.OPTIONS`.

- [ ] **Step 4: Trinket rows.** In `picker:Open` with `append == "with"`, add two rows first: `{ trinket = 13, name = L.TRINKET_1 }`, `{ trinket = 14, name = L.TRINKET_2 }`, icon from `ns.WithIcon({ slot = n })` in `Render`. In `picker:Choose`, `append == "with"` and `s.trinket` gives `ns.AddWith(old, { slot = s.trinket })`. In `drawColumn` the with icons use `ns.WithIcon(x)` and the tooltip `ns.WithLabel(x)`. `c.withAdd` stays hidden when `not ns.CanAddWith(s)`, so three icons fit the 180 px column.

- [ ] **Step 5: Smoke test.** In `tests/smoke.lua`, after the existing key click: open the Options menu of the Normal column on a spell slot and assert no error; tick Start attack and assert `FoilKeybindsDB.keys[<that key>].startAttack == true`. Stub `MenuUtil.CreateContextMenu` and `GetInventoryItemTexture` if the stub API lacks them.

- [ ] **Step 6: Run** `luajit tests/run.lua` and `luajit tests/smoke.lua`. Expected: `156 tests, 0 failed` and `smoke ok`.

- [ ] **Step 7: Commit**

```bash
git add FoilKeybinds/UI.lua FoilKeybinds/Game.lua FoilKeybinds/Locale.lua tests/smoke.lua
git commit -m "Options menu per column, Start attack on the key card, trinkets in cast with; card Pet attacks label no longer shares the picker's text"
```

### Task 3: In-game check (Tiago)

- [ ] `sh install.sh`, `/reload`. Checks: Drain Life with "Don't clip" is not restarted by a second press; Shift+key while channeling casts the Shift spell; `!Shoot` keeps the wand on; Earth Shock with "Stop casting first" interrupts a Lightning Bolt cast; Trinket 1 in cast with fires the trinket. Then tag a release only when Tiago asks.
