---
title: Roadmap and to-dos
description: What gets built next, in what order, and how each item is judged done.
updatedAt: 2026-12-25
---

# Roadmap and to-dos

Goal: a run worth 10 to 15 minutes on a low-end Android phone, in the smallest APK.

Most of it arrived in 0.3.0 ([#8](https://github.com/krafterlabs/game-gully-getaway/pull/8)); 0.4.0 added the rail crossing, motion, speed work and one APK. A tick means built and covered by a test or screenshot, not tried on a phone. Checked against the code on 2026-12-25.

## Owner decisions

- [x] **D1. Public or private.** Public, so anyone can download a release. Anyone can also copy the source.
- [ ] **D2. Signing key.** Create a release key and keep it out of git. Without it, no update installs over the last one and scores are lost.
- [x] **D3. Protect master.** The `protect-master` ruleset is active. The admin bypass still lets the owner, or a session using the owner's account, merge.
- [ ] **D4. Delete release `v0.2.0`** and its tag. The release is gone; the tag remains.
- [ ] **D5. Test phone.** Name the low-end phone that frame rate is judged on.
- [ ] **D6. Survival.** Agree to one continue per run (paid in coins) and stage checkpoints. See step 3. The continue is built; checkpoints are not.

## Left open

- Smooth drawing between ticks and the warm-up at load are built; both still need a check on a phone.
- Trimmed engine in CI, and with it encryption; encryption also needs a key kept as a CI secret, which `.claude/rules/security.md` rules out today.
- 60 fps is the target and has not been measured on a phone.
- Touch gestures and notification pause on a real phone.

## Step 1. Fix what is broken in 0.3.0

Found by a second agent's review of the code. Each needs a test that fails first.

- [x] Auto hop jumps too late and hits barricades and cones (`track.gd` `hop_due`)
- [x] Jump height changes with frame rate; the car can clear a cone at 60 fps, not at 20
- [x] After rain or a restart the sun returns to the old brightness (`world.gd` `set_rain`)
- [x] A second finger cannot swipe while the first rests on the screen
- [x] A cancelled touch can jump; a 30 to 36 px swipe does nothing
- [x] The car's starting shield turns into a 15 s shield, with an empty bar
- [x] Fines and penalties take coins from the bank, not only from this run
- [x] Red light gives no credit for a brake already started, or in the air
- [x] "Play again" can be tapped while still invisible
- [ ] Pulling down notifications may not pause (test on the phone)
- [ ] Android's edge-back gesture may eat side swipes (test on the phone)

## Step 2. UI, then feel

### Screens (first priority)

- [x] Home: vehicle, Play, leaderboard, settings; nothing else
- [x] Vehicle card: bars for speed, turning, jump and grip, one plus and one minus
- [x] How to play: lane, jump and hit rules from settings; lane and jump swipes shown on the first run
- [ ] How to play also covers swipe down and the rail crossing
- [x] Settings in two groups: sound (music, effects) and game (language, how to play, terms, version)
- [x] Android back works on every screen
- [x] Done when: a new player is driving in 2 taps; screenshots at 4 screen sizes show no clipped text

### Speed and fairness

- [x] Cap the real speed, vehicle and nitro included, at 28 m/s
- [x] At least 0.9 s to react to anything, on every vehicle
- [x] A test that every row can be reached from the one before, per vehicle, in rain too
- [x] Game logic at a fixed 60 Hz, with interpolation so it stays smooth
- [x] Draw every material once at load, so nothing stutters on first sight
- [x] Hit boxes fitted to each model
- [ ] Done when: tests give the same result at 20 and 60 fps; 95% of frames under 18 ms on the test phone

## Step 3. A 15-minute run

- [x] Stage table: 12 stages of 70 s and their events
- [ ] Each stage also names its district, traffic mix and new element (districts change by distance)
- [x] A calm stretch with coins after each stage
- [x] One continue per run (D6)
- [ ] Checkpoint at each stage
- [x] Shields earned by clean driving
- [x] Crossings: zebra and rail gate, warned early, passed by steering
- [x] Fine for jumping a red light, from run coins only; with no coins, the police come closer. A shut crossing gate ends the run instead
- [x] Three missions at a time that every vehicle can finish
- [x] Tunnels between districts
- [x] Portals to a 15 s bonus road
- [x] Events: rain, convoy, checkpoint, road work, festival; never two at once
- [ ] Done when: the stage table shows something new at least every 90 s, and a tester reaches 10 minutes within five tries

### Day and night

- [x] One full cycle every 3.5 minutes: day 80 s, dusk 30 s, night 70 s, dawn 30 s
- [x] Sky, sun, fog and shade blend continuously; no jumps
- [x] Headlights, tail lights, street lamps, windows and signs switch on at dusk, off at dawn
- [x] Fake light beams and glowing surfaces, not real lights, to hold frame rate
- [x] Events follow the clock: VIP convoy by day, festival at dusk, police and barricade checkpoints at night
- [ ] School traffic by day and more trucks at night
- [x] Night stays readable: obstacles keep a lit edge
- [x] Pause and continue keep the time of day
- [ ] Done when: screenshots at four times of day; frame rate holds on the test phone

## Step 4. Leaderboard

- [x] Local top 10, overall and per vehicle, with distance, coins, stage and date
- [x] One interface for storing scores, so a server can replace it
- [ ] Survives an update (needs D2)
- [ ] Later, not now: server board with the internet permission, a privacy notice and score checks on the server

## Step 5. Look, motion and sound

- [x] Vehicle models: rounder shapes, better paint, moving drivers
- [x] One look per district
- [x] Crash: debris, smoke, camera hit, vehicle settles on its side
- [x] Jump, landing, lane lean and barricade break animations
- [x] Longer view ahead without pop-in
- [x] Engine sound per vehicle, layered city and night sound, better coin and crash sounds
- [ ] Done when: before and after screenshots; frame rate holds

## Step 6. Size and hardening

- [x] A tracked `release/` folder: export settings, engine build options, asset compression
- [x] Export only what the game loads
- [ ] Trimmed engine built in CI and cached; without Vulkan it needs a small source patch
- [x] Record the APK size for each release and fail CI if it grows unnoticed
- [ ] Encrypt scripts and assets (needs the trimmed engine, a key kept as a CI secret, and APK expansion on Android; check by unzipping the APK). This only slows a copier: the key is inside the app
- [x] Strip symbols; keep no secrets in the game
- [x] Refresh README screenshots

## Vehicles

| Vehicle | Plus | Minus |
| --- | --- | --- |
| Auto | near misses pay double | slowest to reach top speed |
| E-rickshaw | power-ups last longer | slow |
| Car | starts shielded, smashes one barricade | cannot jump barricades |
| Bike | narrow, +1 per coin | skids |

## Not doing

Animals, ads, purchases, online play.

## Sources

- [Godot: compiling with a PCK encryption key](https://docs.godotengine.org/en/4.7/engine_details/development/compiling/compiling_with_script_encryption_key.html)
- [Godot: renderers and light limits](https://docs.godotengine.org/en/stable/tutorials/rendering/renderers.html)
- [Studying gameplay progression on runners](https://gamedeveloper.com/design/studying-gameplay-progression-on-runners): rest stretches between hard ones
- [Subway Surfers gameplay analysis](https://gameworldobserver.com/2016/06/24/subway-surfers-gameplay-analysis): missions bring players back
