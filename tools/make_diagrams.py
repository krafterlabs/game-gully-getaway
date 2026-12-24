"""Writes the architecture diagrams as draw.io files. Run it, then export each to SVG (see the architecture-docs skill)."""
from pathlib import Path
from xml.sax.saxutils import quoteattr

OUT = Path(__file__).resolve().parent.parent / "docs" / "diagrams"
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
    "run": ("Run<br>distance, coins, revive", 300, 70), "row": ("Row<br>1 lane always open", 40, 200),
    "boost": ("Booster<br>time left", 300, 200), "board": ("Scoreboard<br>top 10 runs", 560, 200),
    "obst": ("Obstacle<br>half length, hop height", 40, 330), "event": ("Road event<br>changes rows and weather", 300, 330)},
    [("run", "row", "meets"), ("run", "boost", "holds"), ("run", "board", "ranked on"), ("row", "obst", "contains"), ("event", "row", "shapes")])
write("architecture-high-level-design", "High-level design", {
    "player": ("Player", 40, 70), "game": ("Game on the phone", 320, 70), "save": ("Save file<br>user://save.cfg", 600, 70),
    "admob": ("Google AdMob<br>and consent (UMP)", 320, 210), "billing": ("Google Play Billing", 600, 210), "ci": ("GitHub Actions<br>test and build APK", 40, 330),
    "play": ("Google Play<br>(manual upload)", 320, 330)},
    [("player", "game", "swipes, taps"), ("game", "save", "scores, settings"), ("game", "admob", "HTTPS"), ("game", "billing", "purchases"), ("ci", "play", "owner uploads a signed build")])
write("architecture-low-level-design", "Low-level design (game/scripts)", {
    "main": ("main<br>states, input, scoring", 320, 60), "hud": ("hud + i18n<br>screens", 40, 180), "audio": ("audio", 240, 180),
    "ads": ("ads<br>AdMob only here", 440, 180), "track": ("track<br>obstacles, traffic, coins", 640, 180),
    "world": ("world<br>city, sky, weather", 840, 180), "rules": ("rules, boosts, scores<br>pure, tested", 440, 320),
    "look": ("look + bend shader<br>PBR and road curve", 840, 320),
    "shop": ("shop<br>Play Billing only here", 40, 320)},
    [("main", "hud", ""), ("main", "shop", ""), ("main", "audio", ""), ("main", "ads", ""), ("main", "track", ""), ("main", "world", ""),
     ("track", "rules", ""), ("world", "look", ""), ("track", "look", "")])
write("architecture-sequences", "Revive with a rewarded ad", {
    "p": ("Player", 40, 60), "m": ("main", 300, 60), "a": ("ads", 560, 60), "g": ("AdMob", 820, 60),
    "p2": ("Taps: watch ad", 40, 180), "m2": ("State: AD, mute", 300, 180), "a2": ("show rewarded ad", 560, 180), "g2": ("ad plays", 820, 180),
    "g3": ("closed, reward or not", 820, 300), "a3": ("on_done(earned)", 560, 300),
    "m3": ("earned: clear road, resume<br>else: crash screen", 300, 300)},
    [("p2", "m2", ""), ("m2", "a2", ""), ("a2", "g2", ""), ("g2", "g3", ""), ("g3", "a3", ""), ("a3", "m3", "")])
