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

Twelve stages of 70 s, then round again (`stages.gd`). Each after the first opens with 6 s of coins; an event starts 20 s in and lasts 11 s (the bonus road 15 s). Police checkpoints and barricade checkpoints fall at night, the VIP convoy by day.

| Stages | Events |
| --- | --- |
| 1–3 | none, festival, police |
| 4–6 | red light, monsoon, barricade checkpoint |
| 7–9 | VIP convoy, road work, portal to a 15 s bonus road |
| 10–12 | coin festival, rail crossing, police |

- A day lasts 210 s (day 80, dusk 30, night 70, dawn 30): lamps, windows and headlights follow it.
- At a rail crossing, gates and a goods train shut two lanes: steer into the open one at the edge. A shut gate ends the run; a shield or nitro knocks it aside.
- At a red light, the green lane pays 10 coins; any other costs 20, from this run only. With no coins to take, the police close in.
- Rain makes every vehicle skid more.
- The portal is a ring in one lane: drive through it for the bonus road, which has coins and no traffic.
- 700 m without a knock earns a shield.
- Indicators blink on a lane change. The horn sounds by itself at a vehicle ahead in your lane, at most every 4 s.
- Coins and pothole rims glow at night.
- One continue per run, for 100 coins. It carries on from where you crashed.
- Three missions: metres, coins and close shaves. Each pays 50 coins, then asks for more. The pause screen shows them.

## Coins and boosters

- Coins in quick succession raise a multiplier, up to x5.
- A close shave pays 2 coins (4 in the auto). Every 500 m pays 20.

| Booster | Lasts | Does |
| --- | --- | --- |
| Magnet | 8 s | pulls nearby coins |
| Shield | 15 s | takes one hit |
| Nitro | 5 s | 35% faster, jumps low obstacles, knocks the rest aside |
| Double | 10 s | double coins |
| Auto hop | 9 s | jumps low obstacles for you |

The e-rickshaw holds them half as long again.

## Screens and saving

Home, vehicle card, leaderboard (top 10, overall and per vehicle), settings (music, sound, language, how to play, terms, version), pause and crash. Five languages: English, Hindi, Marathi, Bengali and Tamil (`i18n.gd`). Progress is saved on the phone only.

## Hits

| You hit | Result |
| --- | --- |
| Cone | slower for a moment |
| Pothole | 25 damage, a splash and slower for a moment; it stays in the road. A shield does not cover it; nitro flies over it |
| Barricade | 40 damage and slower. All but the car can jump it |
| Any vehicle or shut gate | the run ends |

Damage is a bar over the vehicle, full at 100 (`rules.gd`). Ramming a **smaller** vehicle adds 50: bike, then auto and e-rickshaw, then car, then truck. A vehicle your size or bigger ends the run at once. A full bar stops you and you are busted. Damage drains after 6 s without a hit, and each coin repairs 2. From 50 the vehicle smokes. Whenever a knock slows you, the police show behind for a moment without catching you.

Swiping off the road twice within 8 seconds gets you busted (`chase.gd`). A shield or nitro knocks aside whatever it hits. Boosters and road events show a draining bar.

## Vehicles

Each trades something (`vehicles.gd`). Grip below 1 carries the vehicle past its lane before it settles, more in the rain.

| Vehicle | Good at | Gives up | Levels add |
| --- | --- | --- | --- |
| Auto | near misses pay double | nothing stands out | jump, grip, speed |
| E-rickshaw | long boosters, steady | slow | lane change, jump, speed |
| Car | fast, starts shielded | skids, slow to turn, cannot jump barricades | grip, lane change, speed |
| Bike | narrow, quick, jumps high, +1 per coin | skids | jump, grip, speed |

Real speed never passes 28 m/s, and rows are at least 0.9 s apart.

Levels come from total metres driven in that vehicle: 1,500, 5,000 and 12,000.

The auto is free. The others unlock with coins, or by reaching a distance in one run:

| Vehicle | Coins | Or metres |
| --- | --- | --- |
| E-rickshaw | 300 | 800 |
| Car | 1,500 | 2,000 |
| Bike | 3,000 | 3,500 |

## Principles

- Every death is the player's mistake: one lane is always open and warnings come first.
- Upgrades help; they never make a vehicle unbeatable.
- A moving floor or a hit test must behave the same at 20 and 60 frames a second.
