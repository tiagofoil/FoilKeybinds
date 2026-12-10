# Target key design

Branch `target-key`, from `main` after v1.2.0.

## Intent

When Tiago farms or does a kill quest ("kill 10 Coyotes" in Westfall), he wants one key that targets
that mob. He picks the mob from a short list (quest mobs, mobs near him, mobs already seen on this map)
or types its name, picks any key of the keyboard, and the key works at once. In a new zone he opens the
picker again, picks the new mob, and the same key now targets it. The quest guide addon he uses
(Polestar) has a similar step for kill objectives; this one works for any mob, quest or not.

## Goals

- A small window of its own, the "target picker", separate from the editor. Opens from `/fkb alvo`
  (also `/fkb target`), a button on the Keys tab, and a key in the game's Key Bindings menu
  (Bindings.xml, "Open the target picker").
- Three groups in the list, in this order, each one only when it has names:
  1. **Your quests:** mob names from the kill objectives of the active quests (not finished ones).
  2. **Near you:** hostile NPCs with a nameplate now.
  3. **Seen on this map:** every hostile NPC name the player saw on this map before (learned, below).
- A search box on top: typing filters all three groups (case and accent insensitive, substring).
  Enter with a name that matches nothing uses the typed text as is (the player may know a name the
  addon never saw).
- Clicking a name: if no key is set yet, the next step asks for the key; if a key is set, it is used at
  once (the window shows "F5 targets Coyote" and a "Change key" button).
- Key step: "Press the key you want (Esc cancels)." Any key, with Shift, Ctrl or Alt if held
  (for example `F5`, `SHIFT-F5`, `NUMPAD7`, `6`). Mouse buttons are not offered.
- One target key at a time (Tiago's choice, 2026-12-09): one macro, one binding.
- The macro, named `Target FK`:
  ```
  /cleartarget [dead]
  /targetexact <name>
  ```
  The key works right after the pick: no Apply step.

## Non goals

- No mob database shipped with the addon (Tiago chose "learn while playing", 2026-12-09).
- Not several target keys at once.
- No target key inside the board's columns (the Keys tab key setups stay as they are).
- No automatic switch of the mob on zone change: the player opens the picker.

## Anti goals

- Never replace an existing binding without asking: a key bound to anything else asks first, naming
  what it does now ("F5 now does: Action Button 5. Use it for the target key?"). Keys the addon manages
  on the board are refused with a message (pick another key).
- Never lose the player's old binding: when the target key moves to another key or is turned off, the
  old key gets back the action it had before.
- Never put an English name in the macro on a pt-BR client: every name in the lists comes from the
  client (nameplates, target, quest text), so it is already in the client's language.
- No chat line per seen mob, no work in combat beyond what is needed.

## Learned names ("Seen on this map")

- Saved account wide in `FoilKeybindsAccount.seen[mapID] = { [name] = true }` (alts reuse them).
- Sources: `NAME_PLATE_UNIT_ADDED`, `PLAYER_TARGET_CHANGED`, `UPDATE_MOUSEOVER_UNIT`. A unit counts when
  it is an NPC the player can attack (`UnitCanAttack("player", u)`, not `UnitIsPlayer(u)`).
- Map: `C_Map.GetBestMapForUnit("player")` at the time of seeing. Cap 300 names per map (stop adding).
- Retail 12.x may return secret values for unit names in some places: any name that is not a plain
  string is skipped.

## Quest mobs

- `C_QuestLog.GetNumQuestLogEntries()` / `GetInfo(i)` (skip headers), then
  `C_QuestLog.GetQuestObjectives(questID)`: objectives with `type == "monster"` and not `finished`.
- The name comes from the objective text through the client's own format string
  (`QUEST_MONSTERS_KILLED`, "%s slain: %d/%d"), turned into a match pattern, so it works in every
  language. A text that does not match is skipped.

## Combat and limits

- Macro and binding changes are blocked in combat: a pick in combat is kept and done when combat ends
  (one chat line: "Target key set after combat.").
- No free macro slot: the pick fails with the existing "macro slots full" message.
- The target macro and its binding are part of the addon's state: "Reset all" removes them and gives the
  old binding back; the binding follows the game's binding mode, like Apply.

## Approaches

1. **Own small window (picked):** fast to reach in the field, any key, no Apply.
2. A slot type "Target: <name>" in the board's columns: reuses the editor, but only board keys, and each
   switch goes through the big window and Apply. Declined.

Mob list: learning while playing (picked) versus a shipped mob database (bigger addon, English only
names that `/targetexact` would not find on a pt-BR client, license unclear). Keys: one key that swaps
(picked) versus several keys.

## Calls made after the builder check (builder's calls, marked)

- **Board keys are refused, with every modifier.** Any key in the board layout (`ns.BOARD` plus W A S D),
  alone or with Shift, Ctrl or Alt, is refused whether it has a setup or not. So Apply (which clears the
  modifier bindings of applied keys) and the target key can never meet on one key, and the target state
  needs no guard in `plan()`.
- **The target key lives on its own, outside the "Bars & keybinds" switch.** The player picks the key
  by hand, which is the consent. State: `FoilKeybindsDB.target = { name, key, old }` (old = the key's
  action before, restored on change or off), not in `db.backup`. Reset all always removes it (macro and
  binding, old action back); turning the switch off or "Undo them" does not touch it.
- **A "Turn off" button** in the picker: the old action goes back on the key and the `Target FK` macro
  is deleted.
- **Objective text in both orders.** The parser takes the words of `QUEST_MONSTERS_KILLED` around `%s`
  (for example " slain") and accepts "Coyote slain: 3/10" and "3/10 Coyote slain" alike: strip the
  `%d+/%d+` count, the colon and those words. Tests cover both orders and a pt-BR format string; the in
  game check confirms on Forever.
- **Account wide bindings: same as Apply.** The binding follows the game's binding mode; `old` is kept
  in the character's data. On an alt with the shared binding the key targets nothing until that alt
  picks a mob (accepted, as Apply does today).

## Left to the builder

- Window layout (follow the restyle tokens and the Macros tab list rows), size, where it opens.
- How the Keys tab button looks and where it sits.
- Where the target state lives in the character data (`FoilKeybindsDB.target = { name, key, old }`
  or similar) and how Reset all reaches it.
- Whether the same name in two groups shows once (in the first group) or in both.

## Verification

- Core tests: the objective text to name match (English and a pt-BR format string), the search filter
  (case and accents), the macro text, the group order and the per map cap.
- Smoke: open by slash; quest, nameplate and seen groups show; a click with no key goes to the key step;
  a key bound to something asks first; a board key is refused; changing the key gives the old key its
  action back; a pick in combat waits for the end of combat; Reset all removes the macro and binding.
- In game (Tiago): Westfall, a kill quest: the quest mob shows first, nearby mobs show, the key targets
  the nearest one, a dead target is replaced by a live one on the next press; a new zone, new mob, same key.
