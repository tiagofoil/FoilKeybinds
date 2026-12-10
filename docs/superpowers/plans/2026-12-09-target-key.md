# Target key Implementation Plan

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** One key that targets a mob the player picks from quest, nearby and seen-on-this-map lists, set from a small picker window, no Apply.

**Architecture:** Pure helpers in Core (objective parsing, search fold, groups, macro text, key refusal, seen cap). Game layer and picker window in a new `FoilKeybinds/Target.lua` (events, quest read, nameplates, key capture, bind and macro, combat queue, off). Wiring: slash words, a Keys tab button, `Bindings.xml`, Reset all.

**Tech Stack:** Lua 5.1, WoW Forever (retail 12.x API), luajit tests.

**Spec:** `docs/superpowers/specs/2026-12-09-target-key-design.md`

## Global Constraints

- Macro name `Target FK`, body `/cleartarget [dead]\n/targetexact <name>`.
- State `FoilKeybindsDB.target = { name, key, old }`; seen names `FoilKeybindsAccount.seen[mapID][name] = true`, cap 300 per map.
- Board keys (`ns.BOARD` plus W A S D), with any modifier, are refused. A key bound to anything else asks first.
- Outside the "Bars & keybinds" switch. Reset all always removes it; Undo them does not.
- In combat: the pick waits for `PLAYER_REGEN_ENABLED`.
- Slash: `/fkb alvo`, `/fkb target`. Commit messages carry no AI attribution lines.

## Review Focus

1. A name that is a secret value or not a string (12.x): skipped, never saved or put in a macro.
2. The key step while the editor's search box or the picker's search has focus: the key goes to the capture, not typed.
3. Changing the key twice: `old` stays the first key's original action for that key, and each key gets its own action back.
4. No free macro slot: no binding is set, the state is not saved, the message shows.
5. Reset all with no `db.backup` (only a target key set): the target key is still removed.

---

### Task 1: Core helpers

**Files:** Modify `FoilKeybinds/Core.lua`. Test `tests/run.lua`.

**Produces:**
- `ns.ObjectiveMob(text, fmt) -> name|nil`: `fmt` like `"%s slain: %d/%d"`; the words around `%s` are stripped with the `%d+/%d+` count and colons; works for "Coyote slain: 3/10" and "3/10 Coyote slain"; nil when the words are not in the text.
- `ns.Fold(s) -> s`: lower case, accents of the Latin-1 range folded (á à â ã ä é ê í ó ô õ ú ü ç).
- `ns.TargetGroups(quest, near, seen, query) -> { { id = "quest"|"near"|"seen", names = {...} }, ... }`: names sorted, a name shows only in its first group, empty groups left out, `query` filters by `Fold` substring.
- `ns.TargetMacro(name) -> body`.
- `ns.TargetKeyRefused(key) -> true|nil`: the key without its `SHIFT-`/`CTRL-`/`ALT-` prefixes is in `ns.BOARD` or W A S D.
- `ns.AddSeen(seen, mapID, name) -> added`: false when the map already has 300 names or the name is not a non-empty string.

- [ ] Tests: objective both orders, pt-BR fmt `"%s morto: %d/%d"`, no match → nil; fold "Coiote" matches "coio" and "Água" matches "agua"; groups order, dedupe, query, empty groups gone; macro text; refused `G`, `SHIFT-G`, `ALT-W`, not `F5`/`SHIFT-F5`; seen cap at 300 and non-string refused.
- [ ] Run `luajit tests/run.lua`: new tests FAIL.
- [ ] Implement.
- [ ] Run: 0 failed. Commit "Core: target key helpers".

### Task 2: Target picker and target key

**Files:** Create `FoilKeybinds/Target.lua` (TOC after `Macros.lua`), `FoilKeybinds/Bindings.xml`. Modify `Locale.lua`, `UI.lua` (slash words, Keys tab button), `Game.lua` (Reset all). Test `tests/smoke.lua`.

**Produces:** `ns.OpenTarget()`, `ns.SetTarget(name, key)`, `ns.TargetOff()`, `ns.TargetSeen(unit)`.

- [ ] Smoke checks (written first): stub nameplates and quest log; `/fkb alvo` opens; the three groups show their names; clicking a name with no key enters the key step; a capture of `F5` (bound to nothing) sets macro `Target FK` and `F5` bound to it, `db.target.key == "F5"`; a capture of `G` is refused; a capture of `F6` bound to an action asks first (popup), and after OK `F5` gets its old action back; in combat a pick does nothing until `PLAYER_REGEN_ENABLED`; Turn off deletes the macro and restores `F6`; Reset all with no backup removes the target key.
- [ ] Run `luajit tests/smoke.lua`: FAIL.
- [ ] Implement: picker window (search box, three group headers, name rows, "<key> targets <name>", Change key, Turn off); key capture frame (`EnableKeyboard`, `OnKeyDown`, modifiers, Esc cancels, `SetPropagateKeyboardInput(false)`); learning events registered at login (`NAME_PLATE_UNIT_ADDED`, `PLAYER_TARGET_CHANGED`, `UPDATE_MOUSEOVER_UNIT`, `type(name) == "string"`); quest names via `ns.ObjectiveMob(o.text, QUEST_MONSTERS_KILLED)`; bind with `SetBindingMacro`, `SaveBindings(GetCurrentBindingSet())`; `Bindings.xml` binding `FOILKEYBINDS_TARGET` calling `ns.OpenTarget` (global `BINDING_NAME_FOILKEYBINDS_TARGET`, `BINDING_HEADER_FOILKEYBINDS`).
- [ ] Run `luajit tests/run.lua && luajit tests/smoke.lua`: 0 failed, smoke ok.
- [ ] Commit "Target key: picker window, learned mobs, one key that targets them", `sh install.sh`.

### Task 3: In-game check (Tiago)

Westfall kill quest: quest mob first, nearby mobs, the key targets the nearest; dead target replaced on the next press; new zone, new mob, same key; Turn off gives the key back. Full game restart (new files).
