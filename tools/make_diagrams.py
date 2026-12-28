"""Writes the architecture diagrams as draw.io files. Run it, then export each to SVG (see the architecture-docs skill)."""
import sys
from pathlib import Path
from xml.sax.saxutils import quoteattr

OUT = Path(sys.argv[1]) if len(sys.argv) > 1 else Path(__file__).resolve().parent.parent / "docs" / "diagrams"
BOX = "rounded=1;whiteSpace=wrap;html=1;fillColor=#ffffff;strokeColor=#0b6e4f;fontColor=#23242a;"
ARROW = "endArrow=block;html=1;rounded=0;strokeColor=#555555;fontSize=10;fontColor=#23242a;labelBackgroundColor=#ffffff;"


def write(name, title, boxes, arrows):
    cells = [f'<mxCell id="t" value={quoteattr(title)} style="text;html=1;fontSize=18;fontStyle=1;fontColor=#23242a;" vertex="1" parent="1"><mxGeometry x="20" y="10" width="500" height="30" as="geometry"/></mxCell>']
    for key, (label, x, y) in boxes.items():
        cells.append(f'<mxCell id="{key}" value={quoteattr(label)} style="{BOX}" vertex="1" parent="1"><mxGeometry x="{x}" y="{y}" width="180" height="56" as="geometry"/></mxCell>')
    for i, (a, b, label) in enumerate(arrows):
        cells.append(f'<mxCell id="e{i}" value={quoteattr(label)} style="{ARROW}" edge="1" parent="1" source="{a}" target="{b}"><mxGeometry relative="1" as="geometry"/></mxCell>')
    (OUT / f"{name}.drawio").write_text('<mxfile><diagram name="Page-1"><mxGraphModel background="#ffffff"><root><mxCell id="0"/><mxCell id="1" parent="0"/>'
                                        + "".join(cells) + "</root></mxGraphModel></diagram></mxfile>\n")


write("architecture-domain-model", "Domain model", {
    "vehicle": ("Vehicle<br>stats, mileage level", 40, 70), "run": ("Run<br>distance, coins, one continue", 320, 70),
    "mission": ("Mission<br>target, tier", 600, 70), "row": ("Row<br>1 lane always open", 40, 200),
    "boost": ("Booster<br>time left", 320, 200), "board": ("Scoreboard<br>top 10, overall and per vehicle", 600, 200),
    "obst": ("Obstacle<br>half length, hop height", 40, 330), "event": ("Road event<br>changes rows and weather", 320, 330),
    "stage": ("Stage<br>70 s, 12 then repeat", 600, 330)},
    [("run", "vehicle", "driven in"), ("run", "mission", "advances"), ("run", "row", "meets"), ("run", "boost", "holds"),
     ("run", "board", "ranked on"), ("row", "obst", "contains"), ("event", "row", "shapes"), ("stage", "event", "brings")])
write("architecture-high-level-design", "High-level design", {
    "player": ("Player", 40, 70), "game": ("Game on the phone<br>checks for updates", 320, 70), "save": ("Save file<br>user://save.cfg", 600, 70),
    "releases": ("GitHub Releases<br>APK and SHA-256", 40, 250), "ci": ("GitHub Actions<br>test and build APK", 320, 250),
    "play": ("Google Play<br>(not set up)", 600, 250)},
    [("player", "game", "swipes, taps"), ("game", "save", "scores, settings"), ("ci", "releases", "publishes"), ("releases", "player", "player installs")])
write("architecture-low-level-design", "Low-level design (game/scripts)", {
    "main": ("main<br>states, input, camera, scoring", 440, 60), "hud": ("hud + i18n<br>screens, timers", 40, 200),
    "audio": ("audio<br>music and effect buses", 240, 200), "track": ("track<br>obstacles, traffic, coins", 440, 200),
    "vehicles": ("vehicles<br>stats and animation", 640, 200), "world": ("world<br>street, towers, sky", 840, 200),
    "effects": ("effects<br>dust, wreckage, planks", 1040, 200), "quality": ("quality<br>steps down when slow", 1040, 60),
    "pure": ("chase, boosts, stages,<br>missions, scores<br>pure", 40, 60), "rules": ("rules<br>pure, tested", 540, 360),
    "look": ("look + bend shader<br>PBR and road curve", 840, 360)},
    [("main", "hud", ""), ("main", "audio", ""), ("main", "track", ""), ("main", "vehicles", ""), ("main", "world", ""), ("main", "effects", ""),
     ("main", "quality", ""), ("main", "pure", ""), ("track", "rules", ""), ("track", "look", ""), ("world", "look", "")])
write("architecture-sequences", "Riding up a car carrier", {
    "m": ("main", 40, 60), "t": ("track", 300, 60), "r": ("rules", 560, 60),
    "m1": ("each tick: floor_at(x, height)", 40, 180), "t1": ("finds the carrier in this lane", 300, 180), "r1": ("deck_height(along)", 560, 180),
    "m2": ("stands on that floor", 40, 300), "t2": ("advance: on top, so no hit<br>from the side: hit", 300, 300)},
    [("m1", "t1", ""), ("t1", "r1", ""), ("r1", "m2", "height"), ("m2", "t2", "")])
