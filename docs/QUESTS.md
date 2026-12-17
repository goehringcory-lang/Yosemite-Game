# Quests and story flow

How a quest is defined, offered, advanced and rewarded, and how the quests add up to the story. The story itself (premise, tone, who says what) is in [STORY.md](../STORY.md); this page is about the machinery.

## What it does

A person asks for help, you do the steps, and they reward you (gear, items, recipes, abilities, homestead pieces). Quests belong to one of these lines (flags on `QuestData`):

| Line | Flag | What it is |
|------|------|------------|
| Main line | `main_line` | The guidebook's tick list. Ends on a `climbed` step, so it finishes only after the route is ticked. |
| Press line | `press_line` | The naturalist branch: press book plants and the field log. |
| Guardian's Year | `guardian_line` | Stewardship after the finale, one arc a season. |
| Side stories | (none) | Everything else: festivals, trades, backcountry, HSC stories, Tie Sing's kitchen. |

`StoryTree` (`scripts/story/story_tree.gd`) describes the shape: the **trunk** is the search for the lost Guardian (`lost_guardian`), fed by four **branches** (climbing, naturalist, camera, backcountry). A quest's branch is worked out from its flags and ids (`StoryTree.branch_of`), so a new quest joins its branch without being listed.

## Key files

- `scripts/story/quest_data.gd` (`QuestData`): the resource. Its header comment is the reference for every step type (`have`, `have_food`, `pay`, `talk`, `chuckah`, `stored`, `made`, `climbed`, `return`, `time`, `pressed`, `unlocked`, `work`, `photographed`, `logged`) and the per-step extras (`unlock`, `gear`, `items`, `recipes`, `take`).
- `data/quests/<id>.tres`: one file per quest (about 140).
- `scripts/story/quest_log.gd` (autoload `QuestLog`): the `QUESTS`, `CHARACTERS`, `STAFF` and `ONE_OFF` lists, progress (`active`, `completed`, `climbed`, `unlocks`), and `talk_to()`, which runs every conversation with a quest giver and returns lines `{speaker, text}` for the `DialogueBox`.
- `data/characters/<id>.tres` (`CharacterData`): bio, idle lines, `story_beats` (what they say as the main line moves on, each heard once), `home`, `needs_tribal_review`, `sources`.
- `scenes/story/content/<region_id>.tscn`: story overlays. Their children (NPCs, stations, climb starts) are moved into the region's `Entities` node on first visit by `StoryContent.attach()`. Doors live in `scenes/story/doors/`, scenery in `scenes/story/dressing/`.
- `scripts/story/quest_target.gd` (`QuestTarget`): finds where the next step is, for the map's gold/green flags, by reading the overlays.
- `scripts/story/quest_sights.gd` (`QuestSights`): places a quest sends you to stand and look, alone or as a round of several.
- `scripts/story/guardian_search.gd`, `story_moments.gd`, `guardian_rounds.gd`, `guardian_feast.gd`, `guardian_mirror.gd`: the main mystery: sightings, the shown story moments, Clark's rounds, the supper and the cave.
- `scripts/story/chapters.gd` (`Chapters`): the eight chapters the player sees, each opened by a quest being taken on, with a title card (a `StoryVista`) and a heading in the Journal. A new quest that opens a new act goes in `Chapters.CHAPTERS`.
- `scripts/story/new_game.gd` (`NewGame.reset`): resets every autoload for a new game.
- `STORY.md`: the narrative bible. `docs/CAST.md`: who each person is and their sources.

## Flow of a conversation

1. The player talks to an `NPC` (`scripts/story/npc.gd`), which calls `QuestLog.talk_to(character_id, ...)`.
2. `talk_to` works through, in order: a `talk` step that sent you to this person; this person's own active quests (turn in a finished step, or say the `reminder`); a new quest to offer (`available_from`: giver, `requires` all completed, `offered_in` season; a side story in progress never holds up the main line); a waiting heart scene; a "come back in winter" line (`out_of_season`) or what to do meanwhile; a main-line story beat (once); the `waiting_on` hint. If it returns no lines the NPC falls back to `SmallTalk` (see [NPC_SCHEDULES.md](NPC_SCHEDULES.md)).
3. `_advance` moves to the next step, running step rewards (`_give_step_rewards`); the last step runs `_give_rewards` (gear, items, recipes, `reward_unlocks`, homestead news, see [HOMESTEAD.md](HOMESTEAD.md)).
4. `QuestLog` emits `changed`, `quest_started`, `quest_completed`. Other systems listen: the camp, the map flags, sightings, achievements, perks, friendship.

`QuestLog.main_objective()` / `press_objective()` / `guardian_objective()` give the "next step" lines the HUD and first day use; `things_to_do_now()` and `snowed_in()` handle seasonal stalls (the Tioga Road closes on day 23 of fall, so quests that need the high country wait).

## How to extend it safely

**Add a quest**
1. Create `data/quests/<id>.tres` (copy a nearby one). Give it `giver`, `requires`, steps, `outro` and rewards.
2. Add a `preload` line to `QuestLog.QUESTS` (story order matters for beats).
3. If the giver is new: a `CharacterData` in `data/characters/`, a line in `QuestLog.CHARACTERS` (or `STAFF`/`ONE_OFF`), an NPC placed in a story overlay, and art through `tools/npcgen` (see [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md)).
4. Run the story tests (below). `cast_test` checks that every quest points at people, items, gear and routes that exist and that the gear curve lets every climb happen in order.

**Rewards:** prefer homestead things (cabin, yard, gear tent) over food. `tests/homestead_test` caps food-only rewards, so adding another food-only quest may need a deliberate allow-list change.

**Teaching a recipe mid-quest:** give the step a `"recipes"` list; the recipes are learned when the step is turned in (Tie Sing teaches the plum pudding before you make one on his stove, `tie_sing_bread`).

**World-granted abilities:** if a step is `unlocked` by something the world gives (the cave mirror, a rescue, a slackline medal), add the ability to `WORLD_ABILITIES` in `tests/playthrough_test.gd`, or the whole-game playthrough cannot finish.

**Places to go and look:** a step that is "stand here and see it" is a sight in `QuestSights.SIGHTS` (`scripts/story/quest_sights.gd`): the ability it marks, its quest, the region, the node to stand by and the HUD line, plus optional `needs` (gear that must be in the bag) and `round` (several sights in any order, counted in the quest list, with the map's flag moving to the next). A sight can be a night out instead of a place (`"night": true`, `regions`), marked from `World.sleep` when you sleep at a backcountry camp or make a clean camp there. The quest's `unlocked` step names the ability (or the round) and carries `place` and `spot`. `StoryContent.attach` adds the watcher to any region with a sight in it, so nothing else needs wiring. Add the ability to `WORLD_ABILITIES` as above.

**Native characters (Tenaya, Maggie Howard, Lucy Telles, Maria Lebrado, Carrie Bethel):** agents may write new dialogue, small talk, heart scenes, story-moment lines and habits for them (Cory, 2026-12-16). Write them like anyone else in the Register: from documented history, in their own era, as living people going about their work, never as spirits or a vanished people. No ceremonies, sacred stories, regalia or sacred objects, and use each nation's preferred spelling. `SmallTalk.AWAITING_REVIEW` still holds all five and keeps their small talk, heart scenes, echoes and cave rumors empty: when you write those lines for someone, take them off that list and update the tests that check it (`data_refs_test`, `friends_test`, `story_tree_test`). Existing lines may be updated where they need it, with the same care.

## Known gotchas

- Duplicate keys in a big `const` dictionary break every test with a parse error. When merging two PRs that both edit `QuestLog`, `perks.gd`, or `project.godot` autoloads, keep both sets and check for duplicates.
- A new autoload with `start_new_game()` must be added to `NewGame.reset` and to `project.godot`'s `[autoload]` block. It also needs persistence (see [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md)).
- Story overlay nodes are moved at first visit: put markers before NPCs that look them up in `_ready`.
- Loves in gift tastes must be giftable food, not story items.
- Board notes may ask for fish, so `cooking_test` checks fish seasons.
- A quest that waits on something found out in the world can use an `unlocked` step and let the system set the unlock (Hodges's blaze line: `Blazes` sets `blazes_army_map`, `blazes_herder`, `blazes_gap` and `blazes_patrol_night`); add the system's progress to `QuestLog.objective_text` and its next area to `QuestTarget.ability_region`, and list the unlocks in `WORLD_ABILITIES` in `tests/playthrough_test.gd`.
- Quests that need a trail check that the trail is open that season (`backpacking_test`, PR "keep backpacking quests from asking for a closed trail").

## Tests that guard it

`story_test` (quests, gear, food, chuckah), `story_tree_test` (trunk and branches, the cave read-back), `cast_test` (data sanity), `world_story_test` (wired into the real World), `side_quests_test` (calendar and clock quests), `blazes_test` (Hodges's blaze line, start to finish), `playthrough_test` (plays every quest from a new game), `reward_function_test`, `homestead_test`, `guardian_camp_test`, `guardian_rounds_test`, `guardian_year_test`, plus one test per story arc (`puffy_test`, `postman_test`, `wren_story_test`, `high_sierra_story_test`, `trail_tales_test`, `gear_ladder_chains_test`, `summer_high_sierra_test`, and so on). See the list in [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).

## Related

[HOMESTEAD.md](HOMESTEAD.md), [JOURNAL.md](JOURNAL.md) (where the story is read back), [WAYFINDING.md](WAYFINDING.md) (following a quest on the map), [LESSONS.md](LESSONS.md) (the guided first day).
