#!/usr/bin/env python3
"""Writes data/slackline/scenery.json: what stands behind the slackline in each outdoor area.

Run: python3 tools/slackline/make_scenery.py
Each area names a terrain (how the trees, ground and water look, TERRAINS below) and the
true skyline you would see there, left to right: [landmark, scale, depth layer 0 far - 2 near].
Landmark names are ClimbLandscape.LANDMARKS keys. Areas not listed fall back to their hub.
"""
import json, os

TERRAINS = {
    # trees: species weights. ground: duff|meadow|granite|gravel|dry. water: none|river|lake
    "camp4":        {"trees": {"ponderosa": 5, "oak": 2, "cedar": 2}, "ground": "duff", "water": "none", "open": 0.0, "camp": True},
    "valley_forest":{"trees": {"ponderosa": 4, "cedar": 3, "oak": 2, "fir": 1}, "ground": "duff", "water": "none", "open": 0.1},
    "valley_meadow":{"trees": {"ponderosa": 3, "oak": 3, "cedar": 1}, "ground": "meadow", "water": "none", "open": 0.8, "life": ["deer"]},
    "riverbank":    {"trees": {"cottonwood": 4, "ponderosa": 3, "cedar": 2, "oak": 1}, "ground": "gravel", "water": "river", "open": 0.4, "life": ["dragonfly"]},
    "foothill":     {"trees": {"oak": 5, "graypine": 3, "ponderosa": 1}, "ground": "dry", "water": "none", "open": 0.7, "life": ["deer"]},
    "montane_fir":  {"trees": {"fir": 5, "jeffrey": 3, "lodgepole": 2}, "ground": "duff", "water": "none", "open": 0.1},
    "sequoia":      {"trees": {"sequoia": 5, "fir": 3, "cedar": 1}, "ground": "fern", "water": "none", "open": 0.0},
    "lodgepole_meadow": {"trees": {"lodgepole": 6, "fir": 1}, "ground": "meadow", "water": "none", "open": 0.9, "life": ["butterfly", "deer"]},
    "subalpine":    {"trees": {"whitebark": 4, "hemlock": 3, "lodgepole": 2}, "ground": "granite", "water": "none", "open": 0.7, "life": ["marmot", "butterfly"]},
    "granite_rim":  {"trees": {"jeffrey": 4, "juniper": 2, "whitebark": 1}, "ground": "granite", "water": "none", "open": 0.95, "life": ["marmot"]},
    "lake":         {"trees": {"lodgepole": 4, "hemlock": 2, "whitebark": 1}, "ground": "gravel", "water": "lake", "open": 0.85, "life": ["dragonfly", "ducks"]},
    "canyon":       {"trees": {"oak": 3, "graypine": 2, "ponderosa": 2, "cedar": 1}, "ground": "gravel", "water": "river", "open": 0.2, "life": ["dragonfly"]},
    "aspen":        {"trees": {"aspen": 5, "lodgepole": 3, "whitebark": 1}, "ground": "meadow", "water": "none", "open": 0.6, "life": ["butterfly"]},
}

# the skylines. Entries are [kind, scale, layer]. Left to right is the order given.
R = lambda *a: [list(x) for x in a]
VAL_N = R(("yosemite_falls", 1.0, 1), ("north_rim", 1.0, 2), ("royal_arches", 0.9, 1))
SKY = {
    "yosemite_village": ("camp4", R(("sierra_crest", 1.0, 2), ("cathedral_rocks", 1.0, 1), ("sentinel_rock", 1.05, 1), ("glacier_point", 1.3, 0))),
    "ahwahnee_meadow": ("valley_meadow", R(("half_dome", 0.85, 0), ("washington_column", 0.9, 1), ("royal_arches", 1.0, 1))),
    "ahwahnee_trail": ("valley_forest", R(("half_dome", 0.8, 0), ("washington_column", 0.9, 1), ("royal_arches", 1.0, 1))),
    "the_ahwahnee": ("valley_forest", R(("half_dome", 0.85, 0), ("washington_column", 0.9, 1), ("royal_arches", 1.0, 1))),
    "curry_village": ("valley_forest", R(("north_dome", 0.9, 0), ("royal_arches", 1.0, 1), ("washington_column", 0.9, 1), ("half_dome", 0.8, 0))),
    "housekeeping_camp": ("riverbank", R(("north_rim", 1.0, 2), ("yosemite_falls", 1.0, 1), ("royal_arches", 0.9, 1))),
    "upper_pines": ("valley_forest", R(("half_dome", 0.9, 0), ("mt_broderick", 0.9, 1), ("washington_column", 0.9, 1))),
    "happy_isles": ("riverbank", R(("liberty_cap", 0.9, 1), ("mt_broderick", 1.0, 1), ("half_dome", 0.8, 0), ("nevada_fall", 0.8, 1))),
    "mirror_lake": ("lake", R(("mt_watkins", 1.0, 1), ("half_dome", 1.1, 0), ("basket_dome", 1.0, 1))),
    "el_capitan_meadow": ("valley_meadow", R(("cathedral_rocks", 0.9, 1), ("el_capitan", 1.0, 0), ("three_brothers", 0.9, 1))),
    "bridalveil_fall": ("valley_forest", R(("el_capitan", 0.9, 0), ("bridalveil", 1.1, 1), ("cathedral_rocks", 1.0, 1))),
    "tunnel_view": ("valley_forest", R(("el_capitan", 1.0, 0), ("half_dome", 0.8, 0), ("bridalveil", 1.0, 1))),
    "leidig_meadow": ("valley_meadow", R(("three_brothers", 1.0, 1), ("el_capitan", 0.9, 0), ("cathedral_rocks", 1.0, 1))),
    "lamon_homestead": ("valley_forest", R(("half_dome", 0.8, 0), ("mt_broderick", 0.9, 1))),
    "southside_woods": ("valley_forest", R(("three_brothers", 0.9, 0), ("yosemite_falls", 1.0, 1), ("north_rim", 1.0, 2))),
    "merced_river": ("riverbank", R(("half_dome", 0.8, 0), ("washington_column", 0.9, 1), ("royal_arches", 1.0, 1))),
    "tenaya_canyon": ("canyon", R(("clouds_rest", 0.9, 0), ("half_dome", 0.9, 0), ("mt_watkins", 1.0, 1))),
    "tenaya_creek": ("riverbank", R(("half_dome", 0.9, 0), ("mt_watkins", 1.0, 1))),
    "snow_creek": ("canyon", R(("clouds_rest", 0.9, 0), ("mt_watkins", 1.0, 1))),
    "crows_camp": ("valley_forest", R(("north_rim", 1.0, 2), ("yosemite_falls", 1.0, 1))),
    "four_mile_trailhead": ("valley_forest", R(("sentinel_rock", 1.0, 1), ("glacier_point", 1.2, 0), ("cathedral_rocks", 1.0, 1))),
    "yosemite_falls_trail": ("valley_forest", R(("sentinel_rock", 1.0, 1), ("glacier_point", 1.2, 0), ("cathedral_rocks", 1.0, 1))),
    "eagle_peak": ("granite_rim", R(("el_capitan", 1.0, 1), ("three_brothers", 0.9, 1), ("half_dome", 0.6, 0))),
    "north_dome": ("granite_rim", R(("half_dome", 1.0, 0), ("clouds_rest", 0.8, 0), ("basket_dome", 0.8, 1))),
    "yosemite_point": ("granite_rim", R(("half_dome", 0.9, 0), ("north_dome", 0.8, 1), ("clouds_rest", 0.7, 0))),
    "half_dome": ("granite_rim", R(("clouds_rest", 1.0, 0), ("sierra_crest", 1.0, 2), ("mt_broderick", 0.7, 1))),
    "hetch_hetchy": ("canyon", R(("kolana_rock", 1.0, 1), ("wapama_falls", 1.0, 1), ("hetch_hetchy_dome", 1.0, 1))),
    "crane_flat": ("montane_fir", R(("high_sierra", 1.0, 2))),
    "tuolumne_grove": ("sequoia", []),
    "merced_grove": ("sequoia", []),
    "big_oak_flat_junction": ("montane_fir", []),
    "el_portal": ("foothill", []),
    "glacier_point": ("granite_rim", R(("half_dome", 1.2, 0), ("yosemite_falls", 0.9, 1), ("clouds_rest", 0.8, 0), ("nevada_fall", 0.7, 1))),
    "union_point": ("granite_rim", R(("half_dome", 0.9, 0), ("yosemite_falls", 0.8, 1), ("north_rim", 1.0, 2))),
    "taft_point": ("granite_rim", R(("cathedral_rocks", 1.0, 1), ("el_capitan", 1.1, 0), ("north_rim", 1.0, 2))),
    "dewey_point": ("granite_rim", R(("el_capitan", 0.9, 1), ("half_dome", 0.7, 0), ("clouds_rest", 0.7, 0))),
    "illilouette": ("montane_fir", R(("illilouette_fall", 1.0, 1), ("half_dome", 0.8, 0), ("mt_starr_king", 1.0, 1))),
    "ostrander_lake": ("lake", R(("mt_starr_king", 1.0, 1), ("high_sierra", 1.0, 2))),
    "badger_pass": ("montane_fir", R(("high_sierra", 1.0, 2))),
    "bridalveil_creek": ("montane_fir", R(("high_sierra", 1.0, 2))),
    "wawona": ("foothill", R(("wawona_dome", 1.0, 1))),
    "mariposa_grove": ("sequoia", []),
    "tuolumne_meadows": ("lodgepole_meadow", R(("lembert_dome", 1.0, 1), ("unicorn_peak", 0.9, 1), ("cathedral_peak", 0.9, 1), ("mt_dana", 1.0, 0))),
    "upper_long_meadow": ("lodgepole_meadow", R(("high_sierra", 1.0, 2), ("pothole_dome", 1.0, 1))),
    "cathedral_lakes": ("lake", R(("echo_peaks", 1.0, 1), ("cathedral_peak", 1.2, 0), ("matthes_crest", 1.0, 1), ("unicorn_peak", 0.9, 1))),
    "clouds_rest": ("granite_rim", R(("half_dome", 1.1, 0), ("high_sierra", 1.0, 2))),
    "donohue_pass": ("subalpine", R(("mt_lyell", 1.0, 1), ("donohue_pass", 1.0, 2), ("mt_maclure", 1.0, 1))),
    "echo_creek": ("subalpine", R(("echo_peaks", 1.0, 1), ("matthes_crest", 1.0, 1), ("cockscomb", 1.0, 1))),
    "fletcher_creek": ("subalpine", R(("mt_florence", 1.0, 1), ("high_sierra", 1.0, 2))),
    "gaylor_lakes": ("lake", R(("mt_dana", 1.1, 0), ("mt_gibbs", 1.0, 1), ("mammoth_peak", 0.9, 2))),
    "glen_aulin": ("canyon", R(("mt_conness", 1.0, 1), ("high_sierra", 1.0, 2))),
    "grand_canyon_tuolumne": ("canyon", R(("mt_hoffmann", 1.0, 1), ("high_sierra", 1.0, 2))),
    "lyell_canyon": ("lodgepole_meadow", R(("mt_lyell", 1.0, 1), ("mt_maclure", 1.0, 1), ("donohue_pass", 1.0, 2))),
    "may_lake": ("lake", R(("mt_hoffmann", 1.1, 1), ("tenaya_peak", 1.0, 1))),
    "mcgee_lake": ("lake", R(("mt_florence", 1.0, 1), ("high_sierra", 1.0, 2))),
    "merced_lake": ("lake", R(("mt_clark", 1.1, 1), ("mt_florence", 1.0, 1), ("high_sierra", 1.0, 2))),
    "mono_pass": ("subalpine", R(("mt_dana", 1.0, 1), ("mt_gibbs", 1.0, 1), ("mammoth_peak", 0.9, 2))),
    "pate_valley": ("canyon", R(("kolana_rock", 1.0, 1), ("high_sierra", 1.0, 2))),
    "sunrise_camp": ("subalpine", R(("echo_peaks", 1.0, 1), ("cathedral_peak", 1.0, 1), ("mt_florence", 1.0, 2))),
    "sunrise_lakes": ("subalpine", R(("clouds_rest", 0.8, 0), ("echo_peaks", 1.0, 1), ("high_sierra", 1.0, 2))),
    "ten_lakes": ("lake", R(("mt_hoffmann", 1.0, 1), ("high_sierra", 1.0, 2))),
    "tenaya_lake": ("lake", R(("tenaya_peak", 1.1, 1), ("mt_clark", 0.9, 2), ("cathedral_peak", 0.8, 1))),
    "tioga_pass": ("aspen", R(("mt_dana", 1.2, 0), ("mt_gibbs", 1.0, 1))),
    "vogelsang": ("subalpine", R(("mt_florence", 1.0, 1), ("mt_maclure", 1.0, 1), ("mt_lyell", 1.0, 2))),
    "white_wolf": ("montane_fir", R(("mt_hoffmann", 1.0, 1))),
    "little_yosemite_valley": ("riverbank", R(("half_dome", 0.85, 0), ("mt_broderick", 0.9, 1))),
    "yosemite_creek": ("riverbank", R(("mt_hoffmann", 1.0, 2))),
}
HUBS = {
    "yosemite_valley": "valley_forest", "glacier_point": "montane_fir",
    "tuolumne_meadows": "lodgepole_meadow", "wawona": "foothill", "el_portal": "foothill",
}

def layout(items):
    n = len(items)
    xs = {0: [], 1: [240], 2: [150, 350], 3: [90, 240, 390], 4: [70, 180, 300, 410]}[min(n, 4)]
    return [{"k": k, "s": s, "l": l, "x": xs[i]} for i, (k, s, l) in enumerate(items[:4])]

out = {"_about": "What stands behind the slackline in each outdoor area (SlacklineScenery). Written by tools/slackline/make_scenery.py.",
       "terrains": TERRAINS, "hubs": HUBS,
       "regions": {rid: {"terrain": t, "view": layout(v)} for rid, (t, v) in SKY.items()}}
here = os.path.dirname(os.path.abspath(__file__))
with open(os.path.join(here, "..", "..", "data", "slackline", "scenery.json"), "w") as f:
    json.dump(out, f, indent=1)
    f.write("\n")
print(len(SKY), "areas")
