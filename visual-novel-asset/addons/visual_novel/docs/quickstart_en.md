# A novel in 10 minutes (student cheat-sheet)
1. Novel Graph → “+ Scene”. Click a node → Inspector.
2. Background/Music/Hero/Partner: drag files onto the node rows (or into the Inspector).
3. Texts: `dialogue/text_en.txt`, `[key]` blocks. In the node enter the KEY, not the text.
   speaker_key = name, text_key = line.
4. Choices: choice_keys = button keys. As many keys as arrows.
5. Connect: choice port → next scene. Ending: is_ending = On.
6. “Check” — fix ⛔/⚠. “Save”.
7. Add VNPlayer to your scene, story = your .tres. F5.
8. Variables: set_variables `friendship+=1`; choice condition `friendship>=1`.
9. In game: S save, L load, Esc menu.
Didn’t save? Close Godot — on reopen it offers to restore.