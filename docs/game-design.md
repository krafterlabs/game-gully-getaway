---
title: Game design
description: The chase, the controls and how vehicles differ and improve.
updatedAt: 2026-12-24
---

# Game design

You are running from a police car through Mumbai, Delhi and a basti. Keep the rules few and readable.

## Controls

| Input | Does |
| --- | --- |
| Swipe left or right | one lane over |
| Swipe off the road, or clip a cone or pothole | stumble: speed drops and the police close in |
| Swipe up or tap | jump; asked just before landing, it happens on landing |
| Swipe down | brake on the road, slam down in the air |

A second stumble within 8 seconds and you are busted (`chase.gd`). Hitting anything bigger ends the run at once. Run clean and they drop out of sight.

## Vehicles

Each trades something (`vehicles.gd`). Grip below 1 carries the vehicle past its lane before it settles, more in the rain.

| Vehicle | Good at | Gives up | Levels add |
| --- | --- | --- | --- |
| Auto | near misses pay double | nothing stands out | jump, grip, speed |
| E-rickshaw | long boosters, steady | slow | lane change, jump, speed |
| Car | fast, starts shielded | skids, slow to turn | grip, lane change, speed |
| Bike | narrow, quick, jumps high | skids | jump, grip, speed |

Levels come from total metres driven in that vehicle: 1,500, 5,000 and 12,000.

## Principles

- Every death is the player's mistake: one lane is always open and warnings come first.
- Upgrades help; they never make a vehicle unbeatable.
- A moving floor or a hit test must behave the same at 20 and 60 frames a second.
