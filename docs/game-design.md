---
title: Game design
description: The chase, the controls and how vehicles differ and improve.
updatedAt: 2026-12-24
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

Only vehicles move. The left and middle lanes drive your way; the right lane comes at you. A row blocks one lane, sometimes two, and arrives together whatever each lane's pace, so a lane is always open (`rules.gd`).

## Hits

| You hit | Result |
| --- | --- |
| Pothole or cone | slower for a moment |
| Barricade | damaged and slower; a second one ends the run. All but the car can jump it |
| Any vehicle | the run ends |

Swiping off the road twice within 8 seconds gets you busted (`chase.gd`). Power-ups and road events show a draining bar.

## Vehicles

Each trades something (`vehicles.gd`). Grip below 1 carries the vehicle past its lane before it settles, more in the rain.

| Vehicle | Good at | Gives up | Levels add |
| --- | --- | --- | --- |
| Auto | near misses pay double | nothing stands out | jump, grip, speed |
| E-rickshaw | long boosters, steady | slow | lane change, jump, speed |
| Car | fast, starts shielded | skids, slow to turn, cannot jump barricades | grip, lane change, speed |
| Bike | narrow, quick, jumps high | skids | jump, grip, speed |

Levels come from total metres driven in that vehicle: 1,500, 5,000 and 12,000.

## Principles

- Every death is the player's mistake: one lane is always open and warnings come first.
- Upgrades help; they never make a vehicle unbeatable.
- A moving floor or a hit test must behave the same at 20 and 60 frames a second.
