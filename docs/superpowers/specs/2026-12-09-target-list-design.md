# Target key: a list of mobs (short design)

**Why:** when you farm or quest, you often need two or three kinds of mob in the same area. One key should target any of them.

**What the user approved:**
- A "Selected" group at the top of the picker holds the key's names, in the order you clicked them.
- Click a mob to add it. Click a selected mob to take it out.
- The key tries the names in order, and `/targetexact` takes the nearest mob of a name. The game gives addons no distance between units, so the list order is the priority. Polestar works the same way (`Polestar/QoL/Buttons.lua`, `Buttons.TargetMacro`).
- About 5 names fit, because a macro holds at most 255 characters.
- If you are in a fight with a live target, the key does not change it.
- A change made in combat is queued and done when combat ends, as before.

**Approaches:**
1. One macro with ordered `/targetexact [noexists]` lines. This is the approach we picked. It is safe in combat and the same as Polestar.
2. Rewrite the macro on events so that the nearest name comes first. Not possible: there is no distance API, and `EditMacro` is blocked in combat.

**Macro:**
```
/cleartarget [nocombat][dead][noharm]
/targetexact [noexists] A
/cleartarget [dead]
/targetexact [noexists] B
```
The first line clears a corpse or a friendly target. Out of combat it also clears a live target, so a mob you clicked by hand does not block the key. Each name after a corpse line is tried only while nothing is targeted.

**State:** `FoilKeybindsDB.target = { names = {...}, key, old }`. An old `name` field becomes `names = { name }` when it is read.

**Builder calls (mine):**
- If you take out the last name, the key stays, with an empty list. Your next click uses the same key.
- If a name does not fit, the picker says that the list is full and adds nothing.
- `ns.TargetGroups(quest, near, seen, query, picked)`: the picked group comes first, keeps the click order, ignores the search text, and hides its names from the other groups.
