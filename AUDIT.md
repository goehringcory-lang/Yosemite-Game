# Bug audit, December 2026

What a seven-part, read-only audit of the game found, ranked, and what was
done about each. The parts were climbing, plants, slackline, open world, saves,
performance, and visuals. Every critical and high finding was reproduced again
before it was fixed. "Unconfirmed" means it was only read in the code.

No crash, and nothing that blocks the story, was found.

## High

| # | Finding | State |
|---|---|---|
| 1 | One value of the wrong type in a save loaded as a new game, and the next save then overwrote both the save and its backup (`save_manager.gd`) | Fixed, tested. A damaged file is now set aside as `.corrupt` and the backup is used. If there's no good backup, what can be read is kept |
| 2 | A slackline bounce could hop for ever, and you can't walk while it does | Fixed in PR #574, tested |
| 3 | Slackline air tricks paid without end, so scores and gold were free | Fixed in PR #574, tested |

## Medium

| # | Finding | State |
|---|---|---|
| 4 | The boulders, snags, fallen giants and springs of 42 areas never appeared in the played game (`world.gd`, `SET_UP_PIECES`) | Fixed, tested |
| 5 | Throwing with "Hold to tap" on: a script error every frame, and the throw wasn't drawn | Fixed, tested |
| 6 | A crumbling hold still threw you off after you'd already left it | Fixed, tested |
| 7 | A dyno, reach or throw went off by itself after the Paused card | Fixed, tested |
| 8 | Closing the game during a heart scene lost its gift for good | Fixed, tested |
| 9 | Quitting during the opening saved a half-started game, and the opening never came back | Fixed, tested |
| 10 | Loading a game saved after 2 AM froze the clock, with no trip to bed | Fixed, tested |
| 11 | Forage grew on top of press book plants | Fixed, tested |
| 12 | Night window and lamp glows were drawn over you, people and trees | Fixed, tested |
| 13 | Flags jittered and lost half their pole | Fixed (picture redrawn) |
| 14 | The woods past the map edges were finished in one long frame when they ran late | Fixed. At 30 frames a second the worst slice was 76 ms and is now 11 ms. At 60 it never ran late, so nothing changes there |
| 15 | Those woods are laid out again each time a neighbouring area comes or goes, as you pace about the Village | Fixed, tested. The last eight sets are kept and brought back (a walk round the Village makes seven). With the other hitches found there spread out too, the worst frame pacing the Village went from about 100 to about 20 ms. Keeping areas longer was tried first. It doubled the hitch on the Four Mile Trailhead seam, so it was taken out |
| 16 | Foothill foods (blackberry, cattail, toyon, blue dicks) can grow at 9,000 to 11,000 ft | **Open, for Cory.** See the facts below |

## Low

| # | Finding | State |
|---|---|---|
| 17 | Esc did nothing during a crux | Fixed |
| 18 | After a failed try at booty gear, the same row on a later pitch skipped its turn | Fixed |
| 19 | Sticking a crux with no stamina left dropped you with no reason given | The message says why now. Keeping you on made hard routes too easy (`climb_test`), so you still come off |
| 20 | Quitting could skip the save, or fail without a word | Fixed, tested |
| 21 | Warmth, and the lobby door you came in by, were forgotten on load | Fixed |
| 22 | The Ostrander Lake trail arrived in the Survey's fire ring | Fixed (marker moved) |
| 23 | A hard line at the edge of the unexplored park map | Fixed |
| 24 | The moonwort's empty page didn't say its meadow must be restored | Fixed, tested |
| 25 | Plants popped into view over a seam | Eased in now |
| 26 | On top rope, missing a crux leaves you past it | Open: may be intended |
| 27 | A few plants have one patch fewer than planned | Left alone: all can still be found |
| 28 | 40-60 ms frames when the clock jumps by whole hours | Open, unconfirmed |
| 29 | Four paid tricks in one spot can still beat the gold score on the slackline | Open: a difficulty choice. Seen before PR #574 merged, not tried again since |
| 30 | A wrong type inside one of the smaller parts of a save (not quests, friends, press book or pack) still loses that part | Open: needs a file edited by hand |
| 31 | People in an area you first saw from beside it planned their walks straight through its walls and river (2,848 spots in the Village), for the rest of the game (found later, fixing 15) | Fixed, tested |
| 32 | Coming out of a building at night, the lit windows threw no light on the ground for the first second and a half (found later, fixing 15) | Fixed, tested |
| 33 | When the clock jumped (a night's sleep, a trip), somebody who had been walking past you pushed you up to 8 px as they went (found later, fixing 15) | Fixed, tested |

## Facts for Cory to check

Nothing here was changed.

- **Forage up high:** California blackberry, cattail and toyon at 9,000 ft and
  above look wrong. Blue dicks, blue elderberry and chokecherry are doubtful.
- **Whitebark pine:** the press book says to leave it be because it's
  threatened, but its nuts can be gathered as food.
- **Sky pilot:** its page says "only above 11,500 feet", but it grows at Tioga
  Pass, about 9,900 ft.
- **Yosemite onion:** "Mariposa and Tuolumne counties only".
- **Poison oak** on the Valley floor (Ahwahnee Meadow).
- **Lyell Glacier route:** open crevasses, a bergschrund and blue ice, on a
  glacier reported as much shrunken and no longer moving.

## Measured before and after

Old is main before this work (691f84e0). New is this branch, which also has the
climbing art and slackline rework that merged meanwhile. Both ran on a
4-core cloud machine with no graphics card, so the drawing times say nothing
about a real one.

| | Old | New |
|---|---|---|
| Yosemite Village walk, game code only: average frame | 4.76 ms | 4.81 ms |
| the same, worst frame | 28.7 ms | 30.4 ms |
| the same, frames over 16.7 ms (of 7,203) | 63 | 64 |
| Village at 1920x1080 High, drawn in software: average / worst | 282 / 388 ms | 281 / 388 ms |
| Woods past the map edges at 30 fps: worst slice | 76 ms | 11 ms |
| Start of the engine to the first scene (3 runs, middle one) | 8.9 s | 7.9 s |
| Memory after 10 game minutes in the Village (no graphics) | 1,684 MB | 1,655 MB |
| Linux release build | 377.0 MB | 377.0 MB |

Start-up ran from 7.0 to 11.0 s in both, so that difference is noise.
