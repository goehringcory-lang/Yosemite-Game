# Climbing v2: falls and the partner (thread 7)

`falls.gd` (`ClimbFalls`, a `FallSystem`), `falls_tuning.gd` (every number),
`partner_lines.gd` (what any partner says), `partner_voices.gd` (each one's own
words, by id), `falls_overlay.gd` (the partner's face and
speech pill, the fall card, the belay card, the high point mark),
`fall_reasons.gd` (why you fell and what to try), `fall_clock.gd` (when things
happen in a fall on screen), `fall_edge.gd` (the dark, beating edges and the
air rushing past). Tests: `tests/climb_v2_falls_test` (rules) and
`tests/climb_v2_fall_show_test` (what the screen plays). Shot:
`tools/shots/climb_v2_falls_shot.tscn` (`SHOT_MODE=fall|belay`); a fall frame
by frame: `tools/shots/climb_v2_fall_film.tscn`.

- **Risk** (`risk`, pure): named causes (feet, strain, hold, pump, wet,
  sequence, dyno, and the rock's own: friction, loose, bridge). Pump multiplies the base. Under 0.08 a move is solid and
  never fails; pumped out always fails. `top_cause()` names the biggest.
- **The meter** (`falls_now`): risky moves fill a hidden meter; you come off
  when it passes a threshold drawn after each fall (no streaks of bad luck).
  Solid moves and shaking out calm it.
- **Fair warning** (`EDGE_FROM`, `SURE_RISK`): you never fall out of nowhere.
  The first time the meter gets close, a foot or hand slips and you catch it
  (`near_slip` on the bus, the partner says so, the view's edges go dark).
  Until you calm down, any risky move can take you off. Only a move already
  shown at 0.6 or worse skips the slip. The aim ring counts risk too: amber
  from 0.12, orange from 0.35 or while on edge, with a word for what may go
  (`warning_word`).
- **Why you fell** (`FallReasons`): the card stays up while you hang and says
  the cause, what to try, how far, and what each piece did and why.
- **One clock** (`FallClock`): the rules settle a fall at once; the drawn
  climber, camera, sounds, rumble, card and partner all play it back on the
  same times (peel, air, a check at each piece that rips, the catch). Change
  a time there, never in one view. Space can't cut a fall short.
- **Pieces** (`resolve`): severity from fall factor, drop, catch (belay device
  = soft) and sideways pull; a piece holds if its quality clears severity by
  0.1, pops if it misses by 0.1, and in between it's a weighted coin. Bolts and
  0.8+ pieces always hold. Each pop damps the next piece. Two pops max on story
  routes (three otherwise). Back-clipped draws can let the rope out (more often
  when the fall pulls across the gate); those ids are in `fall.popped` so the
  director unclips them, but the piece isn't marked popped (it's still in the
  rock) and `note.unclipped` lists them.
- **Ripped gear comes back**: a cam or nut that pops slides down the rope
  and is on the harness again at once (`_slides_down`).
- **Wet rock** (`WET`, `WET_FEET`, `WET_KIND`): by how much the hold's kind
  leans on friction and how small it is, plus the feet as they get less
  secure. A jug barely changes; a sloper or a smear does. Never on snow or
  ice (holds tagged `axe`): the glacier isn't "wet rock".
- **Words**: `piece_name` gives a piece as a sentence wants it ("Cam #1",
  "old pin", "bolt", "slung horn"); the fall tag capitalises each part, says
  "Came off" for a slip onto a tight top-rope, and goes away when the belay
  or the result comes up. `geo_danger` is silent where the plan is
  `unprotected` (the Lyell Glacier): the partner doesn't ask for gear that
  can't exist.
- **Wear**: a cam that held walks (-0.12 as the partner sees it); a nut that
  held welds in (stuck at the belay). Kept in `note.wear`/`note.welded`, since
  placement quality is gear's field.
- **Landing**: you swing under the catching piece, a ledge in the fall line
  stops you on it, and on a story route a would-be ground fall becomes a hard
  catch just off the ground (the partner takes in). Other routes can deck;
  the climb still goes on.
- **Fall phase**: Space back on, V hang and shake out (repeatable, costs
  minutes), E eat, R pull up the rope to the piece that held (from 1.2 m
  below it; a little pump, gas and time, `PULL_*`), Esc twice lower off.
- **High point**: the best spot you've fallen from on this pitch is marked on
  the rock (`note.high`) until you climb past it.
- **Fear** (effort's runout fear): a "fear" cause, 0.22·fear² (less with
  good feet) plus 0.06 a metre past full fear. Coming off boxed while scared,
  the partner names fear as the cause.
- **Partner**: during the lead, safety calls once per top piece (back-clip,
  ledge, deck, "scared" when runout fear reaches 0.3, runout over 8 m), one ambiguous "you sure?" for junk gear,
  crux encouragement, rare flavour; at most one line per 7 moves except
  safety. After a fall: what happened plus why you came off. At the belay:
  cleans bottom up, grades each piece (bomber, good, walked, tipped,
  marginal, a prayer, stuck, popped, held a fall), full lines for the worst,
  best and any that took a fall; minutes to clean (stuck ones take longer).
- Scratch state is plain data in `session.note(&"falls")`.
- Contract additions: `V2Fall.cause`, `hand`, `hold_id`, `pop_shares`, and the
  events `near_slip(cause, hand)` and `pulled_up(piece_id)`. Still wished for:
  `V2Fall.unclipped`.
