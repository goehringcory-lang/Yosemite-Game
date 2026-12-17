# Climbing v2: pump, gas and food (thread 4)

`effort.gd` (`EffortV2`) is the real `EffortSystem`. Numbers live in
`effort_tuning.gd`; body signs in `effort_signs.gd`; the stand-in drawing of
them in `effort_overlay.gd`. Test: `tests/climb_v2_effort_test.tscn`. Pictures:
`xvfb-run -a godot --path . res://tools/shots/climb_v2_effort_shot.tscn`.

## The rules in one screen

- **Nothing drains in real time.** Moves and actions have prices; the ghost
  of a move can show what it will leave you with before you commit.
- **Runout fear** (`fear.gd`, `ClimbFear`) is the one exception to "pump
  never makes moves cost more": fear is priced from the rope's geometry, not
  from pump. It counts the metres you've climbed past a chance to protect
  (a bolt, pin, slingable horn, or crack your rack fits:
  `WallCheck.protection_chances`) above the highest clipped piece you trust.
  "Your rack fits" is literal: a crack counts only where a cam or nut still
  on the harness sits well (`TradGear.rack_fits`), and a bolt, pin or horn
  only while a draw or sling is left. A leader out of gear climbs on calm.
  Blank rock the route gives you (Snake Dike between bolts) never counts;
  skipping gear does. Calm for 2 m past the chance (+0.5 m a grade under 3),
  then full fear over 2.5 m + a quarter of the pitch's `runout`. A piece the
  partner doubted ("you sure?") or a cam that walked holding a fall is
  trusted half; a back-clipped draw not at all. No fear on top-rope, the
  boulder, the glacier, a fixed-rope span, hanging on the rope, at the belay.
  A move priced at a scared end pose overgrips (×1 + 1.5·fear) and pays a
  fear tax (0.04·fear², less with the weight on your feet), capped at 0.25;
  easy ground gives nothing back over 0.25 fear; shake-outs off a hold win
  back ×(1 − 0.5·fear) (no-hands stances untouched). Placing and clipping
  never cost more: the cure stays affordable, and a clip or placement lets
  out a breath (half the fear pump since the last piece back, at most 0.08).
  Fear's pump never sticks as deep pump (`V2Cost.fear` carries the share).
  Falls adds a "fear" cause (sewing-machine leg) that grows past full fear,
  so jug ground can't be run out for ever. The Runout fear setting (Full,
  Light = half, Off) is `V2Modifiers.fear`. Shaped with Fable's advice.
- **Pump prices how you hang on, not how many moves you make:** hold kind
  (jug 0.5 … crimp/sloper 1.4) × size × the share of weight on the hands
  (feet on is cheap, feet cut is dear) × stretch × pulling the hold the wrong
  way (up to ×1.5) × body positions (flag, drop-knee, stem, heel hook,
  kneebar take weight onto the feet) × move tags (dyno ×1.5…) × the crux's
  `crux_cost` when off beta (contract v2). Capped at
  0.15 a move. Easy ground with the weight on your feet gives a little back.
- **The hang tax:** clipping, pulling rope, offering and placing gear cost
  0.4× what the hold you hang on costs (`{"hand_hold": id}` if the caller
  knows which; else both hands' holds). Clip off the jug, not the crimp.
  Overhead pulls (3+ arm-lengths) cost ×1.4.
- **Bands, no hidden dice:** fresh < 0.5 ≤ working < 0.75 ≤ pumped (small holds
  unreliable: `hold_factor()`) < 0.9 ≤ boxed (a straining move or any move off
  a jug fails: `will_fail(move)`, which the ghost shows). Pump never makes
  moves cost more; it changes what happens.
- **Deep pump:** 30% of pump gained while over 0.6 sticks as a floor that
  shake-outs can't clear. Only a no-hands stance (−0.05 a press), the rope or
  the belay works it off.
- **Rests:** each press shakes one arm for a minute and wins back a share of
  the gap to the floor (jug 25%, horn/jam 30%, stem 45%, kneebar 50%, stance
  and the rope 60%), so returns fall off by themselves. The arm still on a
  jug pays, so jugs stall around 0.25. The belay clears everything but half
  the deep pump and tops up water.
- **Gas** (1.0 = 100 food energy) pays for moves (0.003 + 0.006 × strain),
  minutes (0.001 each, so long rests cost daylight and food) and falls. Low
  gas (under 40%) makes rests win back 60% as much and raises the floor 0.1;
  out of gas the arms can't come back below half. It never makes moves dearer.
- **Food by its energy:** nibbles (≤12: berries) are instant, one-handed off
  a hold at least jug-sized, and steady the arms (−0.05 pump). Trail food
  (13–34) needs a real rest (not a plain jug): half now, half over ten
  minutes. Meals (35+) need both hands free (stance, the rope, the belay),
  arrive over twenty minutes and make every shake-out 20% better for the
  pitch. Gas over the cap is wasted. `best_food()` picks the biggest food
  that fits the gap and can be eaten where you are.
- **The day:** the gas cap drops 0.01 each pitch and 0.02 an hour after eight
  hours on the wall (camp and sleep put it back, outside the climb).
- **Water** drains in the sun (0.004 a minute in full sun); dry arms pump up
  to ×1.25. Refilled at belays.
- **Weather and kit:** wet rock makes small holds up to ×1.4, no chalk makes
  crimps/slopers/pinches ×1.15, cold makes crimps and jams up to ×1.2. The
  "relaxed" assist makes pump ×0.75.

## For other threads

- **Signs** for art, look and sound (thread 9, 10): `session.notes.effort.signs`
  (band, tremble, chicken_wing, stiff, shake_want, rest_left, breath, hip_sag,
  sweat, chalk_want, hunger, thirst, bonked, steadied, fear, leg_shake),
  refreshed on every
  `effort_changed`. `sys.effort.ghost_signs(move)` gives the same for a
  previewed move plus `fail` and `unreliable`. The shaking arm is
  `session.notes.effort.arm`. If the climber view has `draws_effort_signs()`
  returning true, the stand-in overlay stands down.
- **Falls** (thread 7): `will_fail(move)`, `hold_factor()`, `band()`,
  `pumped_out()` (pump at 1), `fear()`, `fear_at(pose)`.
- **Bots / solver** (thread 10): `rest_gain(kind)`, `rest_left()`,
  `pump_after(move)`, `can_eat_here(food)`, `food_class(food)`.
