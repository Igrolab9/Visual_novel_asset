# Visual Novel Kit — Full Guide

User guide: graph editor, texts, player, variables, saves, export, troubleshooting.
Quick start: `README.md`; cheat-sheet: `docs/quickstart_en.md`.
Русская версия: `docs/guide_ru.md`.

---

## 1. Install & enable

1. Copy the `visual_novel` folder into your project’s `res://addons/`
   (result: `res://addons/visual_novel/plugin.cfg`).
2. **Project → Project Settings → Plugins** → find **Visual Novel Kit** → enable.
3. A **Novel Graph** tab appears at the bottom; Project Settings gains a
   `visual_novel/*` section (enable “Advanced Settings” to see it).

No tab? Check the path is exactly `res://addons/visual_novel/` (not deeper) and restart Godot.

---

## 2. Editor interface

**Novel Graph** panel = toolbar + canvas (GraphEdit).

| Item | Purpose |
|---|---|
| **New** | Create an empty graph (unsaved changes are lost!) |
| **Open…** | Load a story `.tres` |
| **Save** | Save the graph to `.tres` |
| **+ Scene** | Add a scene node |
| **Delete** | Delete selected nodes (same as Del) |
| **Check** | Open the validator report |
| **en ▾** | Locale: switches dialogue preview **and plugin UI language** |
| **⟳ Texts** | Re-read `text_*.txt` without restarting Godot |

- The tab title shows the open file and `*` when there are unsaved edits.
- **Node = one scene.** Left port = input; right ports = outputs
  (one per choice, or a single “Next →”).
- Click a node → its fields (`VNSceneData`) appear in the **Inspector**.
- **Title color:** green = start, blue = linear, orange = has choices, red = ending.
  `⚠N` + red border = problems found (see “Check”).

---

## 3. Scene: fields and what “empty” means

| Field | Meaning | If empty |
|---|---|---|
| `Scene Name` | Name in the node title | “Scene” |
| `Background` | Background image | empty screen |
| `Music` | Scene music | **silence** (track stops) |
| `Hero Sprite` | Main hero sprite | not shown |
| `Partner Sprite` | Interlocutor sprite | not shown |
| `Speaker Key` | Key of the speaker’s name | name plate hidden |
| `Text Key` | Key of the line / narration | text box hidden |
| `Choice Keys` | Keys of the choices | single “Next →” output |
| `Choice Conditions` | Condition per choice | choice always available |
| `Set Variables` | Variable-change lines | nothing changes |
| `Is Ending` | Ending scene | no normal outputs |

**Ports:** as many items in `Choice Keys` as right ports and arrows to draw.
With `Is Ending = On` there are no ports.

**Assign media** two ways: drag a file from FileSystem onto the hint row at the node
bottom (**BG / Mus / Hero / Peer**), or into the matching Inspector field.
Green hint row = assigned, grey = empty.

---

## 4. Texts & localization

Texts live **outside the graph**, in `dialogue/text_<locale>.txt` (UTF-8!).
Nodes store only **keys**.

```
# Lines with # are comments.
[char_anna]
Anna

[dialog_1_1]
Hello, how are you?
Can span several lines.

[choice_1_1]
Let's go together
```

- `[key]` starts a block; everything until the next `[key]` is its text.
- Keys go into: `Speaker Key`, `Text Key`, `Choice Keys` items.
- Prefixes `char_/dialog_/choice_` are a human convention; the engine only needs the key to match.
- **⟳ Texts** re-reads files after external edits.
- The **en ▾** dropdown switches the translation preview in nodes **and the plugin UI language**.
- A key missing from all files shows in the node as `⚠ key`.
- A key missing in one locale is a validator warning; in game the fallback applies
  (`visual_novel/fallback_locale`).

---

## 5. Connections, branching, endings

- Drag **from a right port** of one node **to a left port** of another.
- Port `i` = choice `i`: the arrow leads where the story goes after that choice.
- One arrow per port: a new drag replaces the old one.
- Remove an arrow: right-drag from the input port, or delete/move nodes
  (dangling arrows are caught by the validator).

### Example tree (per the layout mockup)

| Scene | Text Key | Choice Keys | Arrows |
|---|---|---|---|
| 1-1 | dialog_1_1 | choice_1_1..3 | 1→2-1, 2→3-1, 3→3-2 |
| 2-1 | dialog_2_1 | — | Next → 4-1 |
| 3-1 | dialog_3_1 | — | Next → 4-2 |
| 3-2 | dialog_3_2 | — | Next → 4-3 |
| 4-1..4-3 | dialog_4_* | — / choices | → 5-1 / 5-2 |
| 5-1, 5-2 | dialog_5_* | — | `Is Ending = On` |

**Start scene** = the first created. To change: double-click `story.tres` in FileSystem →
the resource’s **Start Id** field in the Inspector.

---

## 6. Check (validator)

The **Check** button opens the report window (it never pops up by itself). Double-click a
report line to select the problem node. It checks:

- ⛔ empty graph / start scene not set;
- ⛔ arrows to/from removed scenes, dangling ports;
- ⛔ keys absent from every txt;
- ⚠ scenes unreachable from start;
- ⚠ outputs that lead nowhere;
- ⚠ keys missing a translation in a locale;
- ⚠ no endings; `Choice Keys` / `Choice Conditions` length mismatch.

Problem nodes are marked `⚠N` with a red border on the canvas.

---

## 7. Editing & safety

| Action | How |
|---|---|
| Select node | click its title |
| Multi-select | Ctrl+click or rubber-band on empty space |
| Delete | Del / Backspace / “Delete” button |
| Duplicate | Ctrl+D |
| Undo / redo | Ctrl+Z / Ctrl+Shift+Z / Ctrl+Y |
| Save graph | “Save” button |

**Autosave:** 2 s after edits the graph is written to a service file in `user://`.
If you close Godot without saving, next open offers to **restore**.
“Save” clears the autosave and removes the `*` from the tab.

---

## 8. Player (running the game)

1. In your scene create a **VNPlayer** node (Control type).
2. In the Inspector set **Story** = your `story.tres`.
3. If the scene root is a Control, select it and set **Layout → Full Rect**,
   otherwise the player collapses into a corner.
4. F5.

### VNPlayer exports

| Field | Purpose |
|---|---|
| `Story` | story graph (.tres) |
| `Settings` | config; empty = take from Project Settings |
| `Autostart` | start immediately without the start menu |
| `Show Start Menu` | “Continue / New game” menu at start |
| `Autosave` | autosave (slot 0) on entering each scene |
| `Game Title` | start-menu title |
| `Chars Per Second` | typewriter speed |
| `Auto Mode / Auto Delay` | auto-advance linear scenes |
| `Panel Left/Right`, `Portrait Height/Width` | window & portrait layout |

### In-game controls

| Key / action | Effect |
|---|---|
| LMB on window / Space / Enter | next (or finish reading the text) |
| 1–9 | pick a choice |
| R | restart |
| M | mute / unmute |
| A | auto mode |
| S / L | save / load |
| Esc | start menu |

### Saves

Slot 0 autosave, slot 1 quick (S), 2–3 spare. Files in `user://vn_save_*.json`.
“Continue” in the start menu picks the freshest slot. API for custom buttons:
`player.save_game(slot)`, `player.load_game(slot)`.

### Custom UI instead of the built-in one

The player emits `scene_entered`, `line_shown`, `choices_shown`, `novel_finished`.
You can skip VNPlayer entirely: create `VNNovelRunner.new(graph, bank)` and drive it via
signals/methods `start/advance/choose/restart/set_locale`.

---

## 9. Variables & conditions

**`Set Variables`** (applied on entering a scene), one operation per line:

```
friendship+=1
has_key=true
score=5
name="Anna"
```

**`Choice Conditions[i]`** — availability condition for choice `i`:

```
friendship>=2
has_key
!has_key
score==3
```

Supported: `>= <= == != > <`, `and`, `or`, `!flag`, numbers/strings/booleans.
Unmet condition → greyed, unclickable button. If **all** choices are unavailable the scene
behaves as linear (output 0). An unknown variable in a condition counts as “no” and never crashes.

---

## 10. Project settings

Project Settings → `visual_novel/*`:

| Setting | Default | Meaning |
|---|---|---|
| `text_dir` | `res://dialogue` | folder with `text_*.txt` |
| `default_locale` | `ru` | starting locale (also UI language) |
| `fallback_locale` | `en` | fallback when a key is missing in the current locale |

---

## 11. Exporting the game

The plugin auto-adds `dialogue/text_*.txt` to the build (EditorExportPlugin) — no manual
filters. Build a preset as usual and run the binary: texts, saves (`user://`) and the graph
work outside the editor.

---

## 12. Troubleshooting

| Symptom | Cause / fix |
|---|---|
| “Set story (.tres)” at game start | `Story` not assigned on VNPlayer |
| Grey background, no sprites | Loaded `.tres` has empty media: fill and **Save** the graph; check the `Story` path |
| No music | Scene `Music` empty (that’s silence) or M pressed |
| `⚠ key` in a node | Key absent from txt or files not re-read (⟳ Texts) |
| Cyrillic garbled | Save txt as **UTF-8** |
| Plugin not in the list | Path isn’t `res://addons/visual_novel/`; restart Godot |
| Player squeezed into a corner | Parent Control has zero size → Layout → Full Rect |
| “placeholder instance” errors opening .tres | Ensure `core/**` scripts start with `@tool` (1.0 does) |
| Empty window at editor start | Old plugin.gd; update to 1.0 (report window hidden) |
| Texts missing in the build | Old version without the export plugin; update plugin.gd to 1.0 |

---

## 13. Recipe: “a novel in 15 minutes”

1. Enable the plugin, open **Novel Graph**.
2. “+ Scene” → fill `Scene Name`, drag background/music/sprites onto the node rows.
3. Enter `Speaker Key` and `Text Key` (keys from `dialogue/text_en.txt`).
4. Add choices: `Choice Keys` → ports appear.
5. Create the next scenes and connect arrows; set `Is Ending` on finals.
6. Press **Check**, fix ⛔/.
7. **Save** to `story.tres`.
8. Add **VNPlayer** to your scene, set `Story`, root → Full Rect.
9. F5 → play: Space next, 1–9 choose, S/L save/load, Esc menu.