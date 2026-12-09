# Recommended macros tab Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** A Macros tab that lists the Forever guide macros for the player's class, places ready ones on a key column (with replace warnings) and copies the rest as localized text.

**Architecture:** Data in the load on demand guide package (`FoilKeybinds_Guides/Macros.lua`). Pure conversion and placement checks in Core (luajit tests). The tab and the copy box in a new `FoilKeybinds/Macros.lua`; the key pick (banner, menu, popup, commit) in UI.lua next to the board.

**Tech Stack:** Lua 5.1, WoW Forever (retail 12.x API), luajit tests.

**Spec:** `docs/superpowers/specs/2026-12-09-macros-tab-design.md`

## Global Constraints

- Tabs in this order: Keys | Guide | Macros | Settings. Locale: en "Macros", ptBR "Macros".
- Entry: `name = { en, ptBR }`, `why = { en, ptBR }` in our own words, `source` (site and author), and exactly one of `slot` (ready) or `text` (copy only, `{id}` and `{id:rank}` placeholders, with `names = { [id] = "English name" }` for every ID in it). Optional `key` (flags `startAttack`, `petAttack`, `targetEnemy`), optional `spec` (talent group ID).
- Key flags change every column: placing a macro that turns one on asks first when the key holds another slot.
- Never replace a slot without a popup naming the old spell and the new one.
- Copy text: spell names from `ns.SpellLookup`, rank from `C_Spell.GetSpellSubtext`; no rank text gives the plain name.
- Placing a macro says nothing in chat and never applies.
- Commit messages carry no AI attribution lines.

## Review Focus

1. Placing while a Keys tab preview or the wizard runs: placement is refused (or the preview cancelled first) so no preview keys are edited.
2. A spell not loaded yet (`SpellLookup` answers nil): the click waits and requests the data, as `ns.UseTemplate` does; it never saves the English name silently.
3. Placing a macro that does not fit 255 with the key's other columns: the normal TOO_LONG message, nothing changes, Undo history stays clean.
4. The player leaves the Keys tab or presses Esc during the pick: the pick mode ends, the banner goes away, the next key click edits normally.
5. A class with no guide macros, or the guide package failing to load: the tab shows the empty state, no error.

---

### Task 1: Core conversion and placement checks

**Files:** Modify `FoilKeybinds/Core.lua`. Test `tests/run.lua`.

**Interfaces (produces):**
- `ns.MacroSlot(entry, lookup, known, subtext) -> slot, missing` : `ns.NewSlot(id, name, kind)` from `entry.slot` (name from `lookup`, else the English name and the ID in `missing`), copies `noclip`, `keepOn`, `stopCast`; `with` entries copied, those marked `racial = true` kept only when `known(id)`; empty `with` becomes nil; `rankText = subtext(id)` when `entry.slot.rank` is true and `subtext` answers.
- `ns.MacroCopyText(text, lookup, subtext, names) -> text, missing` : `{id}` becomes the client's name, `{id:rank}` becomes `Name(Rank)` or `Name` when no rank text; an ID `lookup` cannot name uses `names[id]` (the entry's English names) and goes to `missing`.
- `ns.PlaceInfo(setup, column, flags) -> info` : `info.old` = the slot now in `column` (nil if empty), `info.newFlags` = flag names in `flags` not on yet (sorted), `info.others` = the key has a slot in another column.
- `ns.PlaceMacro(setup, column, slot, flags)` : sets the slot and turns the flags on.

- [ ] **Step 1: Write the failing tests** (names and assertions):
  - `macro slot: options and racials` : entry `{ slot = { spellID = 3045, name = "Rapid Fire", stopCast = true, with = { { spellID = 20572, name = "Blood Fury", racial = true }, { spellID = 26297, name = "Berserking", racial = true } } } }`, `known` true only for 26297 → `slot.name == "Rapid Fire"`, `slot.stopCast == true`, `#slot.with == 1`, `slot.with[1].spellID == 26297`.
  - `macro slot: no racial known drops with` → `slot.with == nil`.
  - `macro slot: rank pin` : `slot.rank = true`, `subtext` answers "Rank 1" → `slot.rankText == "Rank 1"`; `subtext` nil → `slot.rankText == nil`.
  - `macro slot: unknown name is missing` : `lookup` nil → `slot.name` is the English name, `missing[1]` is the ID.
  - `copy text: names and ranks` : `"/cast [@pet,dead] {982}; {136:rank}"` with lookup names "Reviver Ajudante", "Curar Ajudante" and subtext "Grau 1" → `"/cast [@pet,dead] Reviver Ajudante; Curar Ajudante(Grau 1)"`; with subtext nil → `"...; Curar Ajudante"`; with lookup nil and `names = { [982] = "Revive Pet", [136] = "Mend Pet" }` → English names and `#missing == 2`.
  - `place info: old slot, new flags, others` : setup with Shift filled and `startAttack` off; `PlaceInfo(setup, "normal", { startAttack = true })` → `old == nil`, `newFlags[1] == "startAttack"`, `others == true`; on `"shift"` → `old` is the Shift slot.
  - `place macro sets slot and flags`.
- [ ] **Step 2: Run** `luajit tests/run.lua`. Expected: the new tests FAIL (nil functions), the rest pass.
- [ ] **Step 3: Implement** the four functions near `ns.TemplateKeys`.
- [ ] **Step 4: Run** `luajit tests/run.lua`. Expected: 0 failed.
- [ ] **Step 5: Commit** `git commit -am "Core: recommended macro slot, copy text and placement checks"`.

### Task 2: Macro data and its data test

**Files:** Create `FoilKeybinds_Guides/Macros.lua` (listed in `FoilKeybinds_Guides.toc`). Modify `tests/run.lua`.

**Interfaces:**
- Consumes: Task 1 `ns.MacroSlot`, `ns.MacroCopyText`.
- Produces: global `FoilKeybindsMacros[CLASS] = { entry, ... }` (entry shape in Global Constraints).

- [ ] **Step 1: Write the failing data test** `macro data: shape and spell IDs`: loads the guide TOC files, asserts `FoilKeybindsMacros` exists; for each class and entry: `name.en`, `name.ptBR`, `why.en`, `why.ptBR`, `source` non empty; exactly one of `slot`/`text`; every `spellID` in `slot` (and in `slot.with`) and every `{id}` / `{id:rank}` in `text` is in the class's trainer fixture (`levels` or `granted`), or `GENERAL`, or a new `RACIAL_PET` allow list (racials and pet abilities, by ID, with a comment naming each); `MacroSlot` with a name lookup builds every ready entry and every ID in a `text` has an entry in `names`, and `MacroCopyText` with a nil lookup leaves no `{` in any text.
- [ ] **Step 2: Run** `luajit tests/run.lua`. Expected: FAIL, `FoilKeybindsMacros` is nil.
- [ ] **Step 3: Write the data** from `C:\Projetos\wow-keybinds\research_notes\mobalytics_macros_A.md`, `mobalytics_macros_B.md`, `forever_macros_C.md`: one entry per distinct macro with full text; ready when the column model builds it (one spell, options from project A, `with`, key flags), else copy only; spell IDs taken from the class guide files where they exist, else from the trainer fixture by name (wowhead.com/classic for racials and pet abilities); drops (retail only commands, English item names) listed in a comment at the top of the file with the reason; purposes rewritten, never copied.
- [ ] **Step 4: Run** `luajit tests/run.lua`. Expected: 0 failed.
- [ ] **Step 5: Commit** `git commit -am "Guides: recommended macros data"`.

### Task 3: Macros tab and copy box

**Files:** Create `FoilKeybinds/Macros.lua` (in `FoilKeybinds.toc` after `Guide.lua`). Modify `FoilKeybinds/UI.lua` (tab list), `FoilKeybinds/Locale.lua`, `FoilKeybinds/Theme.lua` (copy box). Test `tests/smoke.lua`.

**Interfaces:**
- Consumes: `FoilKeybindsMacros`, Task 1 functions, the guide package loader (Guide.lua `LoadAddOn` path).
- Produces: `ns.macrosPane`, `ns.ShowMacros()`, `ns.CopyBox(title, text)`; `ns.StartPlace(entry)` is called by the tab's button (Task 4 defines it).

- [ ] **Step 1: Write the failing smoke checks:** the smoke stub loads `FoilKeybinds_Guides/Macros.lua` with the other guide files; `ns.OpenWindow("macros")` runs; a row button with the first WARLOCK entry's name exists; clicking a copy only row's Copy button calls `ns.CopyBox` (wrap it to record the text and assert it has no `{`).
- [ ] **Step 2: Run** `luajit tests/smoke.lua`. Expected: FAIL.
- [ ] **Step 3: Implement** the tab (left list, right detail, chips "Ready"/"Copy" and spec, empty state with the Guide tab's issues line), the fourth tab button (tabs 90 wide, 96 apart, the spec chip of project B is not on this branch), and `ns.CopyBox`: a popup with a multi line EditBox (no letter cap), text selected, hint "Press Ctrl+C, then paste it in the game's macro window (/macro)." Locale keys for every new string, en and ptBR.
- [ ] **Step 4: Run** `luajit tests/run.lua && luajit tests/smoke.lua`. Expected: 0 failed, smoke ok.
- [ ] **Step 5: Commit** `git commit -am "Macros tab and copy box"`.

### Task 4: Put on a key

**Files:** Modify `FoilKeybinds/UI.lua`, `FoilKeybinds/Locale.lua`. Test `tests/smoke.lua`.

**Interfaces:**
- Consumes: `ns.MacroSlot`, `ns.PlaceInfo`, `ns.PlaceMacro`, `commit()`, `selectKey`, `MenuUtil`, `ns.Popup`.
- Produces: `ns.StartPlace(entry)`.

- [ ] **Step 1: Write the failing smoke checks:** `ns.StartPlace(entry)` with a ready Warlock entry; a key click on an empty key opens the menu (wrap `MenuUtil.CreateContextMenu` to capture the builder and call it with a fake root that records rows); calling the "Normal" row places the slot (`db.keys[key].slots.normal.name` is the entry's spell); a second placement on the same column calls `ns.Popup` (wrap it, assert the title is the replace title) and changes nothing until its first button runs; a flag macro on a key with another column also calls `ns.Popup`.
- [ ] **Step 2: Run** `luajit tests/smoke.lua`. Expected: FAIL.
- [ ] **Step 3: Implement** `ns.StartPlace(entry)`: refuse during a preview or the wizard (say why in the banner); switch to the Keys tab; banner "Click a key for <name>. Esc cancels." (the preview banner style); a key click opens the menu with one row per column ("Shift: empty" / "Normal: Arcane Shot (replace)"); a row resolves the slot with `ns.MacroSlot` (spell data not loaded: request it, say "Loading spell data, click again." in the banner, stay in pick mode); then `ns.PlaceInfo`: popup when `old` or (`newFlags` and `others`), else place at once; placing goes through `ns.PlaceMacro` inside a `commit()` with an undo that restores the old setup; the key ends selected; pick mode ends on place, on Esc, on leaving the Keys tab.
- [ ] **Step 4: Run** `luajit tests/run.lua && luajit tests/smoke.lua`. Expected: 0 failed, smoke ok.
- [ ] **Step 5: Commit** `git commit -am "Put a recommended macro on a key"`, then `sh install.sh`.

### Task 5: In-game check (Tiago)

Open the Macros tab; place a ready macro on an empty column and on a filled one (popup), Undo, Apply; copy a copy only macro into `/macro` and run it; check the texts read in Portuguese.
