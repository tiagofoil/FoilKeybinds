# Recommended macros tab design

Project C of the roadmap (A column options, B keys per spec, C recommended macros tab). Built on
branch `macros-tab` from `restyle` (B waits on its own branch until someone with dual spec tests it).

## Intent

The WoW Forever class guides (Mobalytics, read 2026-12-08) recommend about 80 macros across the
classes. Tiago wants them inside the addon: see the macros for his class, put one on a key in a few
clicks, then adjust it like any other key. A warning comes before anything gets replaced.

## Goals

- A new top tab, "Macros": Keys | Guide | Macros | Settings.
- It lists the guide macros for the player's class, each with its purpose in our own words (en and
  pt-BR) and its source (site and author).
- **Ready macros** (the addon can build them with columns and options): a "Put on a key" button places
  one as a normal slot, editable afterwards in the columns.
- **Copy only macros** (they need commands the addon does not build, such as `/cancelaura`,
  `/stopattack`, `[@pet,dead]`): the full text, with spell names in the client's language, and a
  "Copy text" button so the player can make it in the game's macro window.
- Before anything is replaced, a popup names what goes away.

## Non goals

- No free text key type (Tiago chose the mixed mode on 2026-12-09).
- No macros invented by us; only macros the guides recommend. A class with none shows an empty state.
- No automatic Apply: placing a macro edits the key like a manual edit; Apply stays the player's step.
- No editing of copy only texts inside the addon.

## Anti goals

- Never replace a slot without a popup that names the old spell and the new one.
- Never show English spell names in a copy text on a pt-BR client.
- Never copy the guides' prose: purposes are rewritten; the macro text itself is the shared recipe.
- No new chat spam: placing a macro says nothing in chat; the Keys tab shows the result.

## Constraints (from the code)

- Guide data lives in the load on demand package `FoilKeybinds_Guides` (one file per class, spells as
  `{ spellID, name }` with English names, texts as `{ en, ptBR }`). The Guide tab loads it on open.
- Key setups use `ns.NewSlot(spellID, name, kind)` plus the slot options from project A (`noclip`,
  `keepOn`, `stopCast`, `with`, `rankText`) and the key flags (`startAttack`, `petAttack`, target enemy).
- `ns.SpellLookup(id)` gives the client's name and kind; a spell not loaded yet is requested
  (`C_Spell.RequestLoadSpellData`) and the click waits, as `ns.UseTemplate` does.
- Every key edit goes through `commit()` in UI.lua: 255 limit check, undo history, card redraw.
- A data test checks guide spell IDs against the Forever trainer fixture (`tests/trainer_fixture.lua`).

## Approaches

1. **Mixed (picked):** ready macros become real slots; the rest are copy only. Covers everything,
   medium work, the core stays as it is.
2. Free text key type: every macro becomes a key, editable only as text. Covers everything too, but
   touches MacroText, FitMacro, Repair and the column UI. Tiago declined it.
3. Ready macros only: least work, but about half the guide macros would be missing.

Place: a new tab (picked) instead of a switch inside the Guide tab, for room and to be easy to find.

## Design

### Data (`FoilKeybinds_Guides/Macros.lua`, loaded with the package)

`FoilKeybindsMacros[CLASS] = { entry, ... }`, entry:

- `name` = `{ en, ptBR }`, `why` = `{ en, ptBR }` (our words), `source` = "Mobalytics, Feor".
- Ready: `slot` = a template slot (`spellID`, `name`, options like `stopCast = true`, `with = {...}`),
  optional `key` = key flags (`{ startAttack = true }`).
- Copy only: `text` with `{id}` placeholders for spell names, for example
  `"/cast [@pet,dead] {982}; [@pet,exists] {136}; {982}"`.
- Optional `spec` (talent group ID, as in the guide data) shows a spec chip; the list is not filtered.

Curated from `research_notes/mobalytics_macros_A.md`, `_B.md`, `forever_macros_C.md`: duplicates merged,
macros that only work on retail or name items by English text dropped (each drop listed in a comment).

### Tab (UI, new file `FoilKeybinds/Macros.lua`)

- Left: the list (icon, name, a chip "Ready" or "Copy", spec chip, source in small text). Right: the
  selected macro: purpose, the text it makes (ready: what the addon writes for that slot; copy only:
  the text with localized names), and the action button.
- Empty state for a class with no guide macros: "The Forever guides have no macros for this class yet."
  plus the issues link line the Guide tab already uses.

### Put on a key (ready macros)

1. "Put on a key" opens the Keys tab with a banner: "Click a key for <name>. Esc cancels."
2. A key click opens a menu at the key: one row per modifier column, "Shift: empty" or
   "Normal: Arcane Shot (replace)".
3. An empty column takes the macro at once. A filled one asks first: "Replace Arcane Shot with Feign
   Death on 2 (Normal)?" Replace / Cancel. If the macro sets key flags, the popup adds one line:
   "It also turns on Start attack for the whole key."
4. The slot goes in through the normal edit path (`commit()`): it fits 255 or is undone with the usual
   message; Undo takes it back. The key stays selected so the columns are right there.

### Copy text (copy only macros)

A popup with a multi line text box holding the text, selected, and "Press Ctrl+C, then paste it in the
game's macro window (/macro)." The existing popup box is single line (40 letters max), so this is a new
multi line box.

## Calls made after the builder check (builder's calls, marked)

- **Racials and pet abilities.** A ready macro may list racials in `with` (for example Rapid Fire with
  Blood Fury, Berserking, Elune's Light). At placement only the ones the player knows stay
  (`IsSpellKnown` or the spellbook); none known means no `with`. Pet abilities (Claw, Growl) appear only
  in copy only texts. The data test gets a named allow list of racial and pet spell IDs, next to the
  existing `GENERAL` list.
- **Key flags ask even on an empty column.** Start attack, Target enemy and Pet attack change every
  column of the key, so placing a macro that turns one on asks first whenever the key holds another
  slot: "It also turns on Start attack for the whole key (Shift: Heal too)." A key with nothing else
  takes it at once.
- **Two modifier macros stay copy only** (Psychic Scream with Ctrl, Shackle Undead with Alt): the menu
  places one column, and the player can rebuild them with two columns in a minute.
- **Rank pins localize through the client.** Data stores the spell ID of the pinned rank. A ready
  macro takes the rank text from `C_Spell.GetSpellSubtext(id)` (the client's language) into `rankText`;
  no answer means no pin (the highest rank, a working macro). Copy only texts write `{id:rank}`, which
  becomes `Name(Rank text)` the same way, and plain `Name` when the client has no rank text.

## Left to the builder

- The exact layout and sizes of the tab (follow the Guide tab and the restyle tokens).
- How the banner and key menu reuse the preview banner and `MenuUtil`.
- Which research macros are ready versus copy only, case by case, by what the model can build.

## Verification

- Core tests: a ready entry becomes the expected slot (options and flags kept); placeholders resolve to
  the lookup names; an unresolved ID keeps the English name and is reported as missing.
- Data test: every `spellID` and `{id}` in Macros.lua is a trainer spell of that class (or marked
  talent, or on the racial and pet allow list), every entry has `name`, `why` (en and ptBR) and `source`, and exactly one of `slot` or `text`.
- Smoke: the tab opens; "Put on a key" then a key click and a menu row places the slot; the replace
  popup shows for a filled column and for a key flag on a key with other slots; Copy opens the text box.
- Core tests: racials not known are dropped from `with`; `{id:rank}` resolves with and without rank text.
- In game (Tiago): place a ready macro on an empty and on a filled column, check the popup, Undo, Apply;
  copy a copy only macro into the game's macro window and run it.
