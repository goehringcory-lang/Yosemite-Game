# Developer docs

Short guides to how Valley Days works, one per system. Each one says what the system does, the key files and APIs, how to extend it safely, known gotchas and which tests guard it. They were checked against the code at the time of writing; if a page and the code disagree, trust the code and fix the page.

Start with the root [README.md](../README.md) (the living feature spec) and [STORY.md](../STORY.md) (the narrative), then pick the system you are touching.

## Systems

| Guide | Read it when you are working on |
|-------|--------------------------------|
| [QUESTS.md](QUESTS.md) | Quests, story lines and branches, conversations, rewards, the Guardian main line |
| [HOMESTEAD.md](HOMESTEAD.md) | The cabin, yard and gear tent that grow with quest gifts, residency, sleeping at home |
| [CLIMBING.md](CLIMBING.md) | The climbing screen players get today: rules, routes, gear, checks |
| [CLIMBING_V2.md](CLIMBING_V2.md) | The switched-off climbing rebuild: contracts, systems, how to turn it on |
| [OPEN_WORLD.md](OPEN_WORLD.md) | Seamless walking, the Valley atlas, corridors, the open-world flag |
| [REGIONS.md](REGIONS.md) | Region scenes, exits, doors, builders and rebuild scripts, data files |
| [NPC_SCHEDULES.md](NPC_SCHEDULES.md) | Timetables, travellers, everyday talk, hearts and gifts, new-person art |
| [SAVES_AND_SETTINGS.md](SAVES_AND_SETTINGS.md) | Save slots, what gets persisted, settings, key rebinding |
| [RAFTING.md](RAFTING.md) | The raft trips down the Merced: the river, the raft, swimming, the River Card, anything the player rides |
| [ECONOMY.md](ECONOMY.md) | Trade values, shops, barter, gluts, selling gear |
| [WAYFINDING.md](WAYFINDING.md) | The park map and fog, tracker pin, edge signs, vistas, fast travel |
| [LESSONS.md](LESSONS.md) | The guided first day and first-try lessons |
| [JOURNAL.md](JOURNAL.md) | The six-tab journal, chapters, the Overview |
| [BIKES.md](BIKES.md) | Bikes on the Valley floor: the free Bike Share, riding, racks, the paved paths, your own bike |
| [RESTORATION.md](RESTORATION.md) | Restoration sites that recover over the seasons after the work (the meadow below Cathedral Lakes), the `restored` quest step |
| [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md) | Running tests and tools, CI jobs, what each test guards, merging many PRs |

## Existing docs

| Doc | What it is |
|-----|------------|
| [STREAMING.md](STREAMING.md) | The rules of seams, corridors and `WorldStream` (read with OPEN_WORLD.md) |
| [TRAIL_NETWORK.md](TRAIL_NETWORK.md) | Backcountry links checked against real NPS trails (guarded by `trail_network_test`) |
| [CLIMBING_MINIGAME.md](CLIMBING_MINIGAME.md) | The climbing screen's play loop as a player sees it |
| [../scripts/climb/v2/CONTRACTS.md](../scripts/climb/v2/CONTRACTS.md) | The v2 climbing contracts (plus the per-system pages beside each folder) |
| [CAST.md](CAST.md) | Every person, where they live, their quest chains |
| [DESIGN.md](DESIGN.md) | The original design doc |
| [POLISH.md](POLISH.md) | The polish checklist: what makes the game feel finished and where it lives |
| [ART32.md](ART32.md) | The 32 px art pipeline and palette |
| [GRAND_CANYON_TUOLUMNE.md](GRAND_CANYON_TUOLUMNE.md), [MERCED_LAKE.md](MERCED_LAKE.md) | Notes for two built areas |

`docs/` is ignored by Godot (`docs/.gdignore`), so screenshots here get no `.import` files.

## Rules that apply everywhere

- **Never hand-edit generated content** (`scenes/regions/generated/`, `assets/audio/`, painted grounds): change the generator and rerun it.
- **Never rename a saved id** (quest ids, finds, vistas, rock notes, booty, persist node names): saves refer to them.
- **Native characters can have new dialogue** (Cory, 2026-12-16). Write it with care: see [QUESTS.md](QUESTS.md).
- **Commit Godot's `.uid` and `.import` files** with the files that add them.
- **Merge PRs once all CI passes**, including the renderer compare, whose failures are real. See [TOOLS_AND_TESTS.md](TOOLS_AND_TESTS.md).
