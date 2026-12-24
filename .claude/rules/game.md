# Game

- Godot 4.8, GDScript. Everything runs headless; nobody opens the editor.
- Game rules live in `game/scripts/rules.gd` with no scene code, so tests can call them.
- A row of obstacles must always leave one lane open, lane changes included.
- New world materials go through `look.gd`, or they will not follow the road curve.
- Models, sounds and textures are generated: change `tools/*.py` and re-run; never hand-edit the output.
- New UI text goes in `i18n.gd` for every language.
- No ads, purchases or permissions unless the owner asks for them back.
- A moving floor (ramp, deck) must work at 20 frames a second; test it at that rate.
- Before saying it works: `godot --headless --path game -s tests/test.gd`, then look at `tests/shot.gd` screenshots.
