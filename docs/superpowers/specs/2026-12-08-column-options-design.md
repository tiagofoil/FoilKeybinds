# Column options: no clip, keep on, stop casting, start attack, trinkets

Date: 2026-12-08. Size: small change. Source: macros in the WoW Forever class guides on Mobalytics
(about 90 macros, 34 guides). The four most common patterns the addon could not build are below.

## Why

Players copy macros from class guides. The addon should build the common ones with clicks, the same way
it builds mouseover and rank macros, so nobody types macro text.

## What gets built

Per column (one modifier of a key), in an **Options** button next to Mouseover. The button shows how many
are on ("Options (1)") and opens a small menu with three checkboxes:

| Option | Slot field | Macro text | Allowed on |
|---|---|---|---|
| Don't clip the channel | `noclip = true` | `[nochanneling:<name>]` added to the clause(s) of that slot | plain spell |
| Don't toggle off | `keepOn = true` | `!` before the spell name: `!Shoot` | plain spell |
| Stop casting first | `stopCast = true` | a `/stopcasting [<cond>]` line before the casts | plain spell or sequence |

Disabled (greyed) on items and pet slots, like Mouseover. A sequence shows only "Stop casting first".

Per key, next to "Target enemy" and "Pet attacks": **Start attack** (`startAttack = true`), emits
`/startattack [harm,nodead]` next to the `/petattack` line.

In the "Cast with" picker, two rows on top: **Trinket 1** and **Trinket 2**. They emit `/use [<cond>] 13`
and `/use [<cond>] 14` on the cast with lines, before the main cast. Entry shape `{ slot = 13 }`, no spellID;
Repair and the spell lookup skip it. Icon: the equipped trinket's texture, else a generic trinket icon.
MAXWITH goes from 2 to 3 so a racial plus both trinkets fit (builder: keep 2 if 3 icons do not fit the column).

## Rules the builder must keep

- **No clip needs exclusive conditions.** When any slot has `noclip`, the macro uses the exclusive
  conditions (`EXCL`, normal = `[nomod]`), the same path items already use. Otherwise Shift pressed while
  channeling falls through to the bare normal clause and clips the channel.
- The `nochanneling` condition takes the plain spell name (no rank text). The cast keeps `CastName` (rank pin).
- Mouseover and no clip together: both clauses get the condition:
  `[mod:shift,@mouseover,harm,nodead,nochanneling:X][mod:shift,nochanneling:X] X`.
- `/stopcasting` uses the slot's exclusive condition, so it never fires on another modifier.
- Every new field survives the slot edits that rebuild a slot (`NewSlot` when a spell is replaced keeps the
  options like it keeps mouseover; `Unseq`, `AddStep`, `RemoveStep`, `KnownSteps`, `Repair`, column drag swap).
- FitMacro: the new text counts toward 255; trimming order stays (compact form, then mouseover).
- English and pt-BR strings for every label and tooltip.

## Approaches considered

1. **Flags on the slot, read by MacroText** (picked): same as mouseover, visual, works in any client language.
2. Free text line per slot: flexible, but the player types macro code again, which is what the addon removes.
3. Automatic (always `!` on Shoot, always no clip on channels): needs spell name lists that break on
   non-English clients and hides what the macro does.

## Not in this change

Other targets (`@player`, `@focus`, `@targettarget`, `@cursor`), `/tar <name>`, `/cancelaura`, `/equipslot`,
stance and equipped conditions. Few guides use them.

## Builder's calls

Menu widget style, icon for the Options button, exact label wording, test layout.

## Checks

Unit tests in `tests/run.lua` for each option alone, no clip with mouseover, no clip forcing exclusive
conditions, stop casting on a sequence, trinkets in cast with, field survival through AddStep/RemoveStep/Repair.
`luajit tests/run.lua` and `luajit tests/smoke.lua` pass. Then Tiago checks in game: Drain Life not clipped,
`!Shoot` keeps the wand on, Shift+key while channeling does not cast the normal spell.
