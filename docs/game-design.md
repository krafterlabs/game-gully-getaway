---
title: Game design
description: The chase, the controls and how vehicles differ and improve.
updatedAt: 2026-12-25
---

# Game design

You are running from a police car through Neel Bay, Qila Bazaar and a basti. All places and number plates are made up. Keep the rules few and readable.

## Controls

| Input | Does |
| --- | --- |
| Swipe left or right | one lane over |
| Swipe off the road | stumble: speed drops and the police close in |
| Swipe up or tap | jump; asked just before landing, it happens on landing |
| Swipe down | slam down from the air; the game alone sets the speed |

## Traffic

Only vehicles move. The basti has more potholes and less traffic. The left and middle lanes drive your way; the right lane comes at you. A row blocks one lane, sometimes two, and arrives together whatever each lane's pace, so a lane is always open (`rules.gd`).

## A run

Twelve stages of 70 s, then round again (`stages.gd`). Each opens with 6 s of coins; its event starts 20 s in. Night stages bring the police.

| Stages | Events |
| --- | --- |
| 1–3 | none, festival, police |
| 4–6 | red light, monsoon, barricade checkpoint |
| 7–9 | VIP convoy, road work, portal to a 15 s bonus road |
| 10–12 | coin festival, rail crossing, police |

- A day lasts 210 s: lamps, windows and headlights follow it.
- At a rail crossing, gates and a goods train shut two lanes: steer into the open one at the edge. A shut gate ends the run; a shield or nitro knocks it aside.
- At a red light, the green lane pays 10 coins; any other costs 20, from this run only.
- 700 m without a knock earns a shield.
- Indicators blink on a lane change. The horn sounds by itself at a vehicle ahead, at most every 4 s.
- Coins and pothole rims glow at night.
- One continue per run, for 100 coins.
- Three missions: metres, coins and close shaves.

## Hits

| You hit | Result |
| --- | --- |
| Cone | slower for a moment |
| Pothole | a splash and slower for a moment; it stays in the road and uses up no shield |
| Barricade | damaged and slower; a second one ends the run. 12 s of driving repairs it. All but the car can jump it |
| Any vehicle or shut gate | the run ends |

Swiping off the road twice within 8 seconds gets you busted (`chase.gd`). Power-ups and road events show a draining bar.

## Vehicles

Each trades something (`vehicles.gd`). Grip below 1 carries the vehicle past its lane before it settles, more in the rain.

| Vehicle | Good at | Gives up | Levels add |
| --- | --- | --- | --- |
| Auto | near misses pay double | nothing stands out | jump, grip, speed |
| E-rickshaw | long boosters, steady | slow | lane change, jump, speed |
| Car | fast, starts shielded | skids, slow to turn, cannot jump barricades | grip, lane change, speed |
| Bike | narrow, quick, jumps high | skids | jump, grip, speed |

Real speed never passes 28 m/s, and rows are at least 0.9 s apart.

Levels come from total metres driven in that vehicle: 1,500, 5,000 and 12,000.

## Principles

- Every death is the player's mistake: one lane is always open and warnings come first.
- Upgrades help; they never make a vehicle unbeatable.
- A moving floor or a hit test must behave the same at 20 and 60 frames a second.
