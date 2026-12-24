#!/usr/bin/env python3
"""Writes data/slackline/scenery.json: what stands behind the slackline in each outdoor area.

Run: python3 tools/slackline/make_scenery.py
Each area names a terrain (how the trees, ground and water look, TERRAINS below) and the
real country you would see from it (AREAS below). Areas not listed go by their height.
"""
import json, os

TERRAINS = {
    # trees: species weights. ground: duff|meadow|granite|gravel|dry. water: none|river|lake
    # open: 0 deep in the trees .. 1 none about. drop: the ground ends at a brink past the far tree
    "camp4":        {"trees": {"ponderosa": 5, "oak": 2, "cedar": 2}, "ground": "duff", "water": "none", "open": 0.0, "camp": True},
    "valley_forest":{"trees": {"ponderosa": 4, "cedar": 3, "oak": 2, "fir": 1}, "ground": "duff", "water": "none", "open": 0.1},
    "valley_meadow":{"trees": {"ponderosa": 3, "oak": 3, "cedar": 1}, "ground": "meadow", "water": "none", "open": 0.8, "life": ["deer"]},
    "riverbank":    {"trees": {"cottonwood": 4, "ponderosa": 3, "cedar": 2, "oak": 1}, "ground": "gravel", "water": "river", "open": 0.4, "life": ["dragonfly"]},
    "foothill":     {"trees": {"oak": 5, "graypine": 3, "ponderosa": 1}, "ground": "dry", "water": "none", "open": 0.7, "life": ["deer"]},
    "montane_fir":  {"trees": {"fir": 5, "jeffrey": 3, "lodgepole": 2}, "ground": "duff", "water": "none", "open": 0.1},
    "sequoia":      {"trees": {"sequoia": 5, "fir": 3, "cedar": 1}, "ground": "fern", "water": "none", "open": 0.0},
    "lodgepole_meadow": {"trees": {"lodgepole": 6, "fir": 1}, "ground": "meadow", "water": "none", "open": 0.9, "life": ["butterfly", "deer"]},
    "subalpine":    {"trees": {"whitebark": 4, "hemlock": 3, "lodgepole": 2}, "ground": "granite", "water": "none", "open": 0.7, "life": ["marmot", "butterfly"]},
    "granite_rim":  {"trees": {"jeffrey": 4, "juniper": 2, "whitebark": 1}, "ground": "granite", "water": "none", "open": 0.95, "drop": True, "life": ["marmot"]},
    "lake":         {"trees": {"lodgepole": 4, "hemlock": 2, "whitebark": 1}, "ground": "gravel", "water": "lake", "open": 0.85, "life": ["dragonfly", "ducks"]},
    "canyon":       {"trees": {"oak": 3, "graypine": 2, "ponderosa": 2, "cedar": 1}, "ground": "gravel", "water": "river", "open": 0.2, "life": ["dragonfly"]},
    "aspen":        {"trees": {"aspen": 5, "lodgepole": 3, "whitebark": 1}, "ground": "meadow", "water": "none", "open": 0.6, "life": ["butterfly"]},
}

# The country behind the line: each area's terrain, then the painted view of the real park
# that stands nearest to it (assets/vistas, tools/vistas/bake.py) and the bearing to look on.
AREAS = {
    "yosemite_village": ("camp4", "topout_swan_slab", 196),
    "ahwahnee_meadow": ("valley_meadow", "story_ahwahnee", 84),
    "ahwahnee_trail": ("valley_forest", "story_ahwahnee", 66),
    "the_ahwahnee": ("valley_forest", "story_ahwahnee", 84),
    "curry_village": ("valley_forest", "topout_firefall_slab", 20),
    "housekeeping_camp": ("riverbank", "story_village", 330),
    "upper_pines": ("valley_forest", "topout_firefall_slab", 36),
    "happy_isles": ("riverbank", "topout_firefall_slab", 36),
    "mirror_lake": ("lake", "story_ahwahnee", 86),
    "el_capitan_meadow": ("valley_meadow", "story_el_cap_meadow", 350),
    "bridalveil_fall": ("valley_forest", "story_el_cap_meadow", 332),
    "tunnel_view": ("valley_forest", "vista_tunnel_view", 76),
    "leidig_meadow": ("valley_meadow", "story_village", 262),
    "lamon_homestead": ("valley_forest", "story_orchard", 226),
    "southside_woods": ("valley_forest", "story_village", 326),
    "merced_river": ("riverbank", "topout_firefall_slab", 4),
    "tenaya_canyon": ("canyon", "vista_snow_creek_rim", 98),
    "tenaya_creek": ("riverbank", "story_ahwahnee", 86),
    "snow_creek": ("canyon", "vista_snow_creek_rim", 176),
    "crows_camp": ("valley_forest", "story_village", 326),
    "four_mile_trailhead": ("valley_forest", "topout_swan_slab", 176),
    "yosemite_falls_trail": ("valley_forest", "columbia_rock", 142),
    "eagle_peak": ("granite_rim", "eagle_peak", 104),
    "north_dome": ("granite_rim", "north_dome", 112),
    "yosemite_point": ("granite_rim", "yosemite_point", 104),
    "half_dome": ("granite_rim", "vista_half_dome", 418),
    "hetch_hetchy": ("canyon", "hetch_hetchy", 420),
    "crane_flat": ("montane_fir", "vista_crane_flat_lookout", 98),
    "tuolumne_grove": ("sequoia", "vista_crane_flat_lookout", 124),
    "merced_grove": ("sequoia", "vista_crane_flat_lookout", 124),
    "big_oak_flat_junction": ("montane_fir", "vista_crane_flat_lookout", 98),
    "el_portal": ("foothill", "story_el_portal", 70),
    "glacier_point": ("granite_rim", "glacier_point", 426),
    "union_point": ("granite_rim", "union_point", 428),
    "taft_point": ("granite_rim", "taft_point", 309),
    "dewey_point": ("granite_rim", "taft_point", 302),
    "illilouette": ("montane_fir", "vista_sentinel_dome", 440),
    "ostrander_lake": ("lake", "game_merced_lake", 200),
    "badger_pass": ("montane_fir", "game_badger", 58),
    "bridalveil_creek": ("montane_fir", "game_badger", 58),
    "wawona": ("foothill", "vista_wawona_point", 350),
    "mariposa_grove": ("sequoia", "vista_wawona_point", 380),
    "tuolumne_meadows": ("lodgepole_meadow", "vista_pothole_dome", 168),
    "upper_long_meadow": ("lodgepole_meadow", "cathedral_pass", 470),
    "cathedral_lakes": ("lake", "cathedral_pass", 404),
    "clouds_rest": ("granite_rim", "vista_clouds_rest", 240),
    "donohue_pass": ("subalpine", "story_lyell", 206),
    "echo_creek": ("subalpine", "topout_cathedral_peak", 150),
    "fletcher_creek": ("subalpine", "topout_cathedral_peak", 140),
    "gaylor_lakes": ("lake", "vista_lembert_dome", 90),
    "glen_aulin": ("canyon", "game_glen_aulin", 325),
    "grand_canyon_tuolumne": ("canyon", "game_glen_aulin", 325),
    "lyell_canyon": ("lodgepole_meadow", "story_lyell", 206),
    "may_lake": ("lake", "olmsted_point", 332),
    "mcgee_lake": ("lake", "game_glen_aulin", 325),
    "merced_lake": ("lake", "game_merced_lake", 200),
    "mono_pass": ("subalpine", "vista_lembert_dome", 90),
    "pate_valley": ("canyon", "hetch_hetchy", 430),
    "sunrise_camp": ("subalpine", "cathedral_pass", 470),
    "sunrise_lakes": ("subalpine", "olmsted_point", 196),
    "ten_lakes": ("lake", "olmsted_point", 332),
    "tenaya_lake": ("lake", "olmsted_point", 422),
    "tioga_pass": ("aspen", "vista_lembert_dome", 86),
    "vogelsang": ("subalpine", "topout_cathedral_peak", 130),
    "white_wolf": ("montane_fir", "vista_crane_flat_lookout", 124),
    "little_yosemite_valley": ("riverbank", "topout_astroman", 98),
    "yosemite_creek": ("riverbank", "olmsted_point", 332),
}
HUBS = {
    "yosemite_valley": "valley_forest", "glacier_point": "montane_fir",
    "tuolumne_meadows": "lodgepole_meadow", "wawona": "foothill", "el_portal": "foothill",
}

out = {"_about": "What stands behind the slackline in each outdoor area (SlacklineScenery). Written by tools/slackline/make_scenery.py.",
       "terrains": TERRAINS, "hubs": HUBS,
       "regions": {rid: {"terrain": t, "vista": v, "bearing": az} for rid, (t, v, az) in AREAS.items()}}
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "..", "..", "data", "slackline", "scenery.json"), "w") as f:
    json.dump(out, f, indent=1)
    f.write("\n")
print(len(AREAS), "areas")
