# Bump Legend

A 3D collision-league duel for HTML5, built on the Ragdoll-Rumble tech: Bullet 3D
ragdolls, procedural toon assets and a broadcast camera. Two fighters sprint at
each other down an 11 m lane; the player times one tap, the loser goes limp and
tumbles, the winner takes the clash. Best of three clashes wins the match.

Between matches you are in the **gym**: tap to train strength on a sandbag,
spend coins on training gear and pet eggs, and rebirth for a permanent
multiplier. That is the simulator-style progression loop: train, fight
the next rival, buy, repeat.

The game is designed to play in **portrait on a phone** and in **landscape on a
desktop**: the camera, the GUI canvas and the HUD layout all switch with the
window shape.

## Run

Double-click **`play.cmd`**, or:

```powershell
powershell -File tools\play.ps1
# open http://127.0.0.1:8080/
```

Do not open `bundle/web/.../index.html` from `file://`; the wasm/archive load
needs HTTP.

## Build

```powershell
powershell -File tools\build.ps1            # debug
powershell -File tools\build.ps1 -Variant release
```

Requires Defold 1.14 installed at `C:\Program Files (x86)\Defold` (bob + JDK
are picked up from its `packages` folder).

## Controls

| Action | Desktop | Phone |
|---|---|---|
| Train (gym) | click / Space on the scene | tap the scene |
| Fight the next rival | FIGHT button, Enter, F, R | FIGHT button |
| Shop / pets / quests / rebirth | side buttons; U buys the next gear | side buttons |
| Auto-training on/off (from rival 4) | AUTO button, A | AUTO button |
| Close a window | ✕, click outside, Esc | ✕, tap outside |
| Timing tap | click, Space, Enter | tap |
| Back to the gym | click / Space on the result | tap |
| Pause / resume | Esc, P / any click | auto on tab switch / tap |

## The clash

1. **Ready** — both fighters stand at x = ±5.5 m, 0.75 s card.
2. **Run** — both sprint at 8.6 m/s; they meet in ~0.57 s.
3. **Timing ring** — one tap relative to the contact instant:

   | window | multiplier |
   |---|---|
   | ±0.055 s | **Perfect ×1.30** |
   | ±0.17 s | Good ×1.05 |
   | −0.30…−0.17 s (early) | Late ×0.90 |
   | no tap, or later than +0.17 s | Miss ×0.75 |

4. **Clinch** — at contact the shoulders meet and both fighters stop. If you
   already tapped, the hit lands at once. If not, the clinch waits up to
   0.17 s, so a slightly late tap still counts and lands the hit as you press.
5. **Verdict** (`game/clash.lua`) — `your power × timing / rival power × timing`.
   Equal strength goes to the tap closer to contact ("by a hair"). Only when
   both miss at equal power do both fighters bounce off and the clash is
   replayed.
6. **Impact** — `k` (0…1) measures how one-sided the hit was and drives:
   - launch speed: 7–16 m/s, ×1.15 for a perfect winner;
   - lift: 4.5–7.5 m/s. The chest takes the hit and the legs are swept up,
     so the loser tumbles head over heels;
   - the freeze frame: 0.05–0.16 s;
   - the white flash, the sparks and the shockwave ring of dust;
   - the punch sound, the camera punch-in and the slow motion.

   A close win also shoves the winner back. The hit speed is shown in km/h,
   with "super hit" / "new record" tags, and your best hit is saved.
   Way stronger than the rival (strength margin past ~1.8×): a one-punch
   launch, up to +9 m/s and +2.5 m/s lift, and the camera pulls back.
7. **Ring out** — a loser who clears the end curb (|x| > 6.9 m) is out of the
   ring: bonus coins when it is the rival. A solid sponsor board stops him at the
   far end and an invisible backstop stops him at the near end.

First to 2 clashes wins 2 : 0 or 2 : 1.

## Progression (`game/progress.lua`)

Pure Lua, shared with the pacing simulator. Numbers are shown as 1.2K, 3.4M, 5B.

- **Strength** — every training tap adds `gear × pets × rebirth` strength.
  You start with 10.
- **Combo and crits** — taps less than 0.45 s apart build a combo, up to
  ×2 at 40 taps. Any tap can crit: 8% chance, ×4. The combo counter replaces
  the training hint, and a crit pops a big red number.
- **Auto-training** — unlocks at rival 4: 2 taps/s at the plain gain (no
  combo, no crits), saved as a switch. It is for the idle half of the
  player base; tapping by hand stays ~5× faster.
- **Rivals** — rival n brings `10 × 2.5^(n−1)` strength (10, 25, 63, 156…;
  rival 24 ≈ 14B). Clash power is `(your strength / rival strength)^0.3`
  (clamped 0.3…4), so 2× the rival's strength is +23%. The timing multiplier
  still decides close fights; a big lead wins regardless. The gym's target bar
  shows the gap and turns gold at "ready to fight".
- **Coins** — per clash won `4 × 2^(n−1)`, +50% for a perfect tap, +50% for a
  ring out, and 3× that as the match bonus. A lost match still pays for the
  clashes you took.
- **Gear** — 24 tiers from a rubber band (+1/tap) to a multiverse
  (+9.2B/tap), each about 2.7× the previous one for 4.2× the price.
- **Pets** — five eggs (150 / 25K / 10M / 4B / 4T coins), each hatching one of
  three pets: common 65%, rare 30%, epic 5%. A pet adds to the multiplier
  (+25%…+200000%). The egg window shows three eggs and slides on once you can
  afford the third, so the newest egg is always on the right.
  Your best 3 are equipped automatically and float next to you. The egg roll
  uses the game's seeded RNG.
- **Quests** — three tasks on the board: train N taps, land N crits, win a
  match, N perfect hits, N ring-outs, hatch an egg. The reward is 0.8–1.5× a
  match win at the rival you are on. Claim it and a new task takes its place.
  A "!" badge shows when one is ready.
- **Worlds** — every league recolours the sky and grades the whole scene: a
  `grade` constant from the render script in `lit` / `building` / `sky`.
  League 2 is night, 3 emerald, 4 volcano, 5 cosmic; after that they loop.
- **Rebirth** — needs `5000 × 15^r` strength. It resets strength to 10 and
  raises the strength multiplier from ×(r+1) to ×(r+2). Coins, gear and pets
  stay.

Pacing check: a greedy player who trains, buys and rebirths. It prints when
each rival falls:

```powershell
..\_tools\luajit\luajit-64.exe tools\sim_econ.lua 4 0.07   # taps/s, timing spread
```

With combos, at 4 taps/s and decent timing, it reaches rival 8 at ~7 min, 16
at ~13 min, 24 at ~22 min, 32 at ~50 min and 37 at ~1 h 50 min. Optional third
argument: the last rival to simulate (default 32).

## League

`game/league.lua` (pure Lua) holds the ladder of 8 rivals: Donut, Ginger,
Hopper, The Count, Bolt, Iceberg, Flamingo, Sensei. Later rivals tap closer to
the contact instant; after the 8th the ladder loops as the next league. The KO
banner names both timings, and the result screen shows the strength gap after a
loss.

Progress is saved with `sys.save` (IndexedDB on HTML5): strength, coins,
gear, rebirths, pets, rival and stats. Training taps are saved in batches, at
most every 2 s. Saves from before the strength system start at the strength
of the last rival beaten.

Clash win rate per rival × strength ratio, three player profiles:

```powershell
..\_tools\luajit\luajit-64.exe tools\sim.lua
```

## Layout

- `game/view.lua` — virtual canvas: 720×1280 portrait, 1600×900 landscape, the
  long side grows with the window. The render script uses the same canvas for
  the GUI pass, so the HUD can be laid out in these units on any device.
- `main/camera.script` — landscape: side broadcast view. Portrait: looks down
  the lane from behind the player during the run, then swings to a 3/4 side view
  for the impact (`S.cam.tilt`), so the tall screen is filled by depth and the
  hit is seen from the side.
- `game/clash.lua` — the clash rules (timing tiers, verdict, launch); shared
  with `tools/sim.lua`.
- `main/game.script` — crash director: phases, timing, clinch, scoring,
  ragdoll launch, camera/audio/FX.
- `main/hud.gui_script` — HUD built from code, rebuilt on rotation/resize.
  - gym: stat pills, target bar, chunky toy-style buttons with "!" badges,
    shop / eggs / rebirth windows, egg hatching, floating "+12" numbers;
  - fight: score, timing ring, hit flash, km/h and ring-out stamps, result,
    pause overlay.

  Button rects go to `S.buttons`; game.script hit-tests the taps.
- `main/boot.script` — proxy time step: hit-stop freeze, KO slow motion and
  pause.
- `game/progress.lua`, `game/league.lua`, `game/save.lua` — strength, gear,
  pets, rebirth and coins / rival ladder / saved progress.
- `game/ragdoll.lua` — Ragdoll-Rumble's 8-body Bullet ragdoll, patched with a
  run-speed override and a torso-height clamp so the legs straighten at rest and
  stay readable during the sprint.
- `tools/gen_level.js` — generates `main/main.collection`, the FX and pet
  prototypes and `game/arena.lua`.
- `tools/gen_assets.js` — meshes (including the pet) and the UI atlas,
  including the outlined icons: bolt, coin, dumbbell, egg, pet, quest,
  rebirth, close, fight.

## Test

```powershell
node tools/web_smoke.js "bundle/web/Bump Legend" captures/desk --size=1600x900 --secs=12 `
  --steps="wait:6;shot:gym;key:Enter;wait:1.2;shot:run;key:Space;wait:1.5;shot:ko"

node tools/web_smoke.js "bundle/web/Bump Legend" captures/phone --size=390x844 --secs=12 `
  --steps="wait:6;shot:gym;click:217,763;wait:1.5;shot:run;click:195,422;wait:1.5;shot:ko"
```

Dev hooks (passed as `--cfg=`):

- `bump.debug=1` — close-up camera on player 1 and a state/velocity readout.
- `bump.ready=0.3` / `bump.kohold=1.0` — shorten the ready card / ragdoll hold
  for fast smoke runs.
- `bump.lang=en` — force the language.
- `bump.rival=7`, `bump.coins=500`, `bump.strength=6000`, `bump.gear=5`,
  `bump.rebirths=2`, `bump.pets=fox/dragon/panda` — override saved progress.
  Separate pets with `/`: the smoke tool splits `--cfg` on commas.
- `bump.hatch=0.99` — fix the egg roll (0…1; 0.96+ is epic).
- `bump.rival=17` also shows that league's world (17 = emerald).
- `bump.wins=1` — one clash per match.
- `bump.ai=0.0` — fix the rival's tap offset in seconds: 0 is perfect, 0.25
  is a miss (later than the clinch).

The game publishes `window.__bump` (phase, score, coins, rival, paused, last
outcome, km/h, best, ring-out, both timing tags, your tap offset, strength,
rival strength, gear, rebirths, pets, open window, hatching pet, gain per tap,
combo, auto switch and the quest board as `kind:have/need`)
for the smoke steps: `js:JSON.stringify(window.__bump)`. In headless Edge the
game runs slower than real time, so wait generously before clicking the result
screen.

## Sizes (2026-12-14)

Release web bundle: **4.72 MB** (debug 5.2 MB). 146 objects in the scene,
physics: Bullet 3D, fixed 60 Hz. Portrait 720×1280 / landscape 1600×900
virtual canvas; the same bundle serves both.
