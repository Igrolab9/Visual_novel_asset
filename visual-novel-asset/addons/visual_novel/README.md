# Visual Novel Kit
A graph-based visual novel editor for Godot 4.x + a ready drop-in player.
One node = one scene: background, music, sprites, text, choices. Dialogue lives in
per-language `.txt` files; nodes store only keys. Variables, conditions, saves,
localization (UI + dialogue).

**Docs:** [Full guide (EN)](docs/guide_en.md) · [Quickstart (EN)](docs/quickstart_en.md)
· [Руководство (RU)](docs/guide_ru.md) · [Памятка (RU)](docs/quickstart_ru.md)

## Install
Copy `addons/visual_novel` into your project → Project Settings → Plugins → enable.

## Quick start
1. **Novel Graph** tab → “+ Scene”, connect arrows (a choice port = an arrow).
2. Write dialogue in `dialogue/text_en.txt` as `[key]` blocks; put keys in the node.
3. Add a **VNPlayer** node to your scene, set `story` (.tres). F5 — play.

## Text format
```
# comment
[char_anna]
Anna
[dialog_1_1]
Hello, how are you?
```
Files `text_<locale>.txt` (UTF-8). Path & locales: Project Settings → `visual_novel/*`.
The locale dropdown switches both the dialogue preview **and the plugin UI language**.

## Scene fields
`scene_name, background, music, hero_sprite, partner_sprite, speaker_key,
text_key, choice_keys, choice_conditions, set_variables, is_ending`.
Empty = hidden / silent. `choice_keys[i]` = button i = output port i.

## Variables & conditions
`set_variables`: `friendship+=1`, `has_key=true`, `score=5`.
`choice_conditions[i]`: `friendship>=2`, `has_key`, `!has_key`, `score==3`.
Unmet condition → greyed-out choice.

## Saves
`VNSaveManager`: slot 0 autosave, 1 quick, 2–3 manual (user://).
In game: S save, L load, Esc menu (“Continue”).
API: `player.save_game(slot)`, `player.load_game(slot)`.

## Controls
LMB/Space next · 1–9 choose · R restart · M mute · A auto · S/L save/load · Esc menu.

## Editor
Del/Backspace delete · Ctrl+D duplicate · Ctrl+Z / Ctrl+Shift+Z undo/redo ·
“Check” validator (dangling arrows, unreachable scenes, missing keys) ·
drag&drop files onto node rows · graph autosave.

## Export
The plugin auto-adds `dialogue/*.txt` to the build (EditorExportPlugin). No manual filters.

## Architecture (SOLID)
`core/data` Resource data (@tool) · `core/text` text providers · `core/runtime`
runner/variables/saves (RefCounted) · `core/vn_locale` UI i18n · `editor` graph editor ·
`runtime` player. New node type: Resource + a line in `VNNodeRegistry`.
New text format: subclass `VNTextProvider`.

## License: MIT

---

# Visual Novel Kit (Русский)
Графовый редактор визуальных новелл для Godot 4.x + готовый drop-in плеер.
Одна нода = одна сцена: фон, музыка, спрайты, текст, выборы. Тексты — в `.txt`
по языкам, в нодах только ключи. Переменные, условия, сохранения, локализация
(интерфейс + диалоги).

**Доки:** [Руководство (RU)](docs/guide_ru.md) · [Памятка (RU)](docs/quickstart_ru.md)
· [Guide (EN)](docs/guide_en.md) · [Quickstart (EN)](docs/quickstart_en.md)

## Установка
Скопируй `addons/visual_novel` в проект → Project Settings → Plugins → включи.

## Быстрый старт
1. Вкладка **Novel Graph** → «+ Сцена», соедини стрелками (порт выбора = стрелка).
2. Пиши тексты в `dialogue/text_ru.txt` блоками `[ключ]`; в ноде — ключи.
3. Добавь ноду **VNPlayer** в сцену, укажи `story` (.tres). F5 — играй.

## Формат текстов
```
# комментарий
[char_anna]
Анна
[dialog_1_1]
Привет, как дела?
```
Файлы `text_<locale>.txt` (UTF-8). Путь и локали: Project Settings → `visual_novel/*`.
Выпадашка локали переключает и превью диалогов, **и язык интерфейса плагина**.

## Поля сцены
`scene_name, background, music, hero_sprite, partner_sprite, speaker_key,
text_key, choice_keys, choice_conditions, set_variables, is_ending`.
Пусто = скрыто/тишина. `choice_keys[i]` = кнопка i = выходной порт i.

## Переменные и условия
`set_variables`: `friendship+=1`, `has_key=true`, `score=5`.
`choice_conditions[i]`: `friendship>=2`, `has_key`, `!has_key`, `score==3`.
Невыполненное условие → серый выбор.

## Сохранения
Слот 0 автосейв, 1 быстрый, 2–3 ручные (user://). В игре: S/L/Esc.
API: `player.save_game(slot)`, `player.load_game(slot)`.

## Управление
ЛКМ/Space далее · 1–9 выбор · R заново · M звук · A авто · S/L сейв/лоад · Esc меню.

## Редактор
Del/Backspace удалить · Ctrl+D дублировать · Ctrl+Z / Ctrl+Shift+Z undo/redo ·
«Проверка» валидатор · drag&drop файлов в строки ноды · автосейв графа.

## Экспорт
Плагин сам добавляет `dialogue/*.txt` в сборку. Ручные фильтры не нужны.

## Лицензия: MIT
