"""Whose face is whose: the shape of everyone's head for the Blender people.

Colors, hair and clothes come from the looks (tools/npcgen/looks.gd). Here is
only what a look can't say: gender (0 a woman's face to 1 a man's), age (0.19 a
child, 0.5 young, 1 old), weight and muscle (0 to 1, 0.5 between), race (how
much of the face is modelled on European, African and Asian features) and
"shapes", the odd single feature. A real person's come from photographs.

Anyone not listed (the people you pass on the trails) gets a face made up from
their look and their name, the same one every time.
"""
from __future__ import annotations

import zlib

import numpy as np

EURO, AFRO, ASIA = (1, 0, 0), (0, 1, 0), (0, 0, 1)
LATIN = (0.55, 0.1, 0.35)
SOUTH = (0.7, 0.25, 0.05)

THIN = {"cheek/l-cheek-volume-decr": 0.5, "cheek/l-cheek-bones-incr": 0.5}
JOWLS = {"head/head-fat-incr": 0.3, "cheek/l-cheek-volume-incr": 0.4}
HAWK = {"nose/nose-hump-incr": 0.6, "nose/nose-scale-vert-incr": 0.35}
SNUB = {"nose/nose-point-up": 0.5, "nose/nose-scale-vert-decr": 0.3}
STRONG = {"chin/chin-prominent-incr": 0.5, "chin/chin-width-incr": 0.5, "chin/chin-bones-incr": 0.4}
SOFT = {"chin/chin-width-decr": 0.4, "chin/chin-bones-decr": 0.4}
FINE = {"nose/nose-scale-horiz-decr": 0.55, "nose/nose-point-width-decr": 0.4, "nose/nose-scale-vert-decr": 0.25, "nose/nose-point-up": 0.3,
        "cheek/l-cheek-bones-incr": 0.6, "cheek/l-cheek-volume-incr": 0.15, "chin/chin-height-decr": 0.25, "chin/chin-triangle": 0.3}
LIPS = {"mouth/mouth-upperlip-volume-incr": 0.7, "mouth/mouth-lowerlip-volume-incr": 0.6, "mouth/mouth-cupidsbow-incr": 0.6, "mouth/mouth-scale-horiz-incr": 0.2}
WIDE_EYES = {"eyes/l-eye-scale-incr": 1.0, "eyes/l-eye-height2-incr": 0.9, "eyes/l-eye-height1-incr": 0.6, "eyes/l-eye-height3-incr": 0.6,
             "eyes/l-eye-corner2-up": 0.5, "eyebrows/eyebrows-trans-up": 0.4}


def _p(gender, age, race=EURO, weight=0.5, muscle=0.5, **more):
    shapes = {}
    for k in more.pop("like", ()):
        shapes.update(k)
    return dict(gender=gender, age=age, race=race, weight=weight, muscle=muscle, shapes=shapes)


CAST = {
    "player": _p(0.45, 0.42, like=(SOFT,)),
    # the Valley's history, after their photographs
    "galen_clark": _p(1, 0.98, weight=0.35, like=(THIN,)),
    "james_lamon": _p(1, 0.72, muscle=0.6),
    "bridget_degnan": _p(0, 0.68, weight=0.62),
    "dick_leonard": _p(1, 0.5, weight=0.4, like=(THIN,)),
    "jules_eichorn": _p(1, 0.46, weight=0.45),
    "bestor_robinson": _p(1, 0.6, weight=0.6),
    "jennie_curry": _p(0, 0.88, weight=0.66, like=(JOWLS,)),
    "george_anderson": _p(1, 0.6, muscle=0.8, like=(STRONG,)),
    "clare_hodges": _p(0, 0.52, like=(STRONG,)),
    "ansel_adams": _p(1, 0.72, weight=0.55, like=(HAWK,)),
    "james_mccauley": _p(1, 0.66, muscle=0.65),
    "enid_michael": _p(0, 0.66, weight=0.42, like=(HAWK,)),
    "royal_robbins": _p(1, 0.52, weight=0.45, like=(STRONG,)),
    "john_salathe": _p(1, 0.88, muscle=0.65, like=(THIN,)),
    "warren_harding": _p(1, 0.58, weight=0.38, like=(THIN, HAWK)),
    "beverly_johnson": _p(0, 0.46, muscle=0.6),
    "john_muir": _p(1, 0.76, weight=0.35, like=(THIN,)),
    "thomas_hill": _p(1, 0.92, weight=0.5),
    "francois_matthes": _p(1, 0.66, weight=0.42, like=(THIN,)),
    "tie_sing": _p(1, 0.66, ASIA),
    "joseph_grinnell": _p(1, 0.62, weight=0.42, like=(THIN,)),
    "nic_fiore": _p(1, 0.70, weight=0.52, like=(STRONG, HAWK)),
    # people Cory knows
    "michael_kochakji": _p(1, 0.62, (0.85, 0.15, 0), weight=0.55),
    "greg": _p(1, 0.60, weight=0.52, muscle=0.6),
    "hsc_may_lake_manager": _p(1, 0.66, weight=0.55),
    "hsc_may_lake_cook": _p(0, 0.55),
    "ranger_dick_ewart": _p(1, 0.88, weight=0.48),
    # real rangers at work today: a plain face each, not a likeness
    "laura_pilewski": _p(0, 0.6, like=(STRONG,)),
    "rob_pilewski": _p(1, 0.62, weight=0.42),
    # the rest of the cast, invented
    "chongo": _p(1, 0.64, weight=0.4, like=(THIN,)),
    "crow": _p(1, 0.56, LATIN, weight=0.4, like=(THIN,)),
    "wren_alvarez": _p(0, 0.47, LATIN, muscle=0.6),
    "jo_tolliver": _p(0, 0.58, (0.35, 0.65, 0), muscle=0.65),
    "mateo_reyes": _p(1, 0.52, LATIN, muscle=0.6),
    "switchback": _p(0, 0.48, weight=0.36),
    "ahwahnee_chef": _p(1, 0.72, weight=0.72, like=(JOWLS,)),
    "arthur_bellamy": _p(1, 0.76, (0.9, 0.1, 0), weight=0.55),
    "marit_solberg": _p(0, 0.55, like=(STRONG,)),
    "tina": _p(0, 0.42, weight=0.42, like=(SOFT, FINE, LIPS, WIDE_EYES)),
    "cobble": _p(1, 0.64, muscle=0.75, weight=0.58),
    "dara_whitlow": _p(0, 0.5, (0.25, 0.75, 0)),
    "wilderness_ranger": _p(1, 0.54, SOUTH, muscle=0.6),
    "tuolumne_packer_lead": _p(1, 0.76, like=(THIN,), muscle=0.6),
    "tuolumne_packer": _p(0, 0.5, muscle=0.6),
    "hsc_glen_aulin_manager": _p(0, 0.6),
    "hsc_glen_aulin_cook": _p(1, 0.5, (0.3, 0, 0.7), weight=0.6),
    "hsc_glen_aulin_housekeeper": _p(0, 0.44, LATIN),
    "hsc_may_lake_housekeeper": _p(0, 0.44, like=(SNUB,)),
    "hsc_sunrise_manager": _p(0, 0.6, SOUTH),
    "hsc_sunrise_cook": _p(1, 0.78, weight=0.6),
    "hsc_sunrise_housekeeper": _p(1, 0.46, AFRO),
    "hsc_merced_lake_manager": _p(1, 0.6),
    "hsc_merced_lake_cook": _p(0, 0.62, AFRO, weight=0.62),
    "hsc_merced_lake_housekeeper": _p(1, 0.42, like=(SNUB,)),
    "hsc_vogelsang_manager": _p(0, 0.62, weight=0.42),
    "hsc_vogelsang_cook": _p(1, 0.6, LATIN),
    "hsc_vogelsang_housekeeper": _p(0, 0.42, like=(SNUB,)),
    "loop_hiker_fran": _p(0, 0.9, weight=0.45),
    "loop_hiker_walt": _p(1, 0.88, weight=0.6, like=(JOWLS,)),
    "loop_hiker_doris": _p(0, 0.8, AFRO, weight=0.6),
    "loop_hiker_kenji": _p(1, 0.52, ASIA),
    "stargazer_mom": _p(0, 0.56),
    "stargazer_kid": _p(0.6, 0.24),
    "stargazer_amateur": _p(1, 0.78, AFRO, weight=0.58),
    "stargazer_honeymooner": _p(0.2, 0.46, ASIA),
    "stargazer_retiree": _p(0, 0.95),
    "camp4_rack_trader": _p(1, 0.5, weight=0.4),
    "camp4_bigwall_trader": _p(1, 0.6, muscle=0.7),
    "curry_store_clerk": _p(0, 0.46),
    "curry_shop_clerk": _p(1, 0.48, LATIN),
    "village_store_clerk": _p(0, 0.62, SOUTH),
    "visitor_stage_lady": _p(0, 0.56),
    "visitor_stage_gent": _p(1, 0.7, weight=0.62),
    "visitor_motorist": _p(1, 0.55),
    "visitor_ccc_worker": _p(1, 0.42, AFRO, muscle=0.65),
    "visitor_camper": _p(1, 0.5),
    "visitor_angler": _p(1, 0.78, (0.85, 0.15, 0)),
    "visitor_backpacker": _p(0, 0.48, SOUTH),
    "visitor_zach_jones": _p(1, 0.48),
    "visitor_dirtbag": _p(1, 0.48, weight=0.36, like=(THIN,)),
    "visitor_rail_passenger": _p(1, 0.66, weight=0.6),
    "visitor_sar_volunteer": _p(0, 0.48, muscle=0.6),
    "visitor_sar_hauler": _p(1, 0.52, AFRO, muscle=0.75),
    "visitor_pavilion_cook": _p(1, 0.6, weight=0.66),
    "visitor_ranger": _p(1, 0.55, LATIN),
    "visitor_tourist": _p(1, 0.62),
    "visitor_shop_climber": _p(1, 0.44, SOUTH),
    "visitor_store_shopper": _p(0, 0.6),
    "visitor_painter": _p(0, 0.55, like=(HAWK,)),
    "visitor_lifeguard": _p(1, 0.42, (0.4, 0.6, 0), muscle=0.7),
    "visitor_housekeeper": _p(0, 0.6, AFRO),
    "visitor_postmaster": _p(1, 0.76, weight=0.58),
    "visitor_baker": _p(1, 0.66, weight=0.68, like=(JOWLS,)),
    "visitor_photographer": _p(0, 0.52, SOUTH),
    "visitor_sierra_club_host": _p(0, 0.86, LATIN),
    "traveler_climber_lead": _p(0, 0.45, muscle=0.62),
    "traveler_climber_second": _p(1, 0.48, LATIN),
    "traveler_ranger": _p(0, 0.55, SOUTH),
    "traveler_camp_kid": _p(0.7, 0.24),
    "traveler_day_hiker": _p(0, 0.55, AFRO),
    "traveler_hotel_guest": _p(0, 0.6),
    "traveler_thru_hiker": _p(1, 0.46, like=(THIN,)),
    "traveler_wawona_walker": _p(1, 0.72),
    "raft_wade": _p(1, 0.7, (0.8, 0.1, 0.1), weight=0.46, muscle=0.6, like=(THIN,)),
    "raft_opal": _p(0, 0.5, AFRO, muscle=0.65),
    "raft_rory": _p(0.75, 0.42, weight=0.42, like=(SNUB,)),
}

## Small differences everyone gets a few of.
ODDS = ["nose/nose-hump", "nose/nose-scale-vert", "nose/nose-width2", "nose/nose-point-width", "chin/chin-width", "chin/chin-height",
        "chin/chin-prominent", "cheek/l-cheek-bones", "cheek/l-cheek-volume", "mouth/mouth-scale-horiz", "mouth/mouth-upperlip-volume",
        "mouth/mouth-lowerlip-volume", "ears/l-ear-scale", "ears/l-ear-wing", "nose/nose-volume"]


def _light(hex_):
    r, g, b = (int(str(hex_)[i:i + 2], 16) / 255 for i in (0, 2, 4))
    return 0.3 * r + 0.59 * g + 0.11 * b, max(r, g, b) - min(r, g, b)


def face(who, look=None):
    """The face settings of [param who], for head.person."""
    rng = np.random.default_rng(zlib.crc32(who.encode()))
    if who in CAST:
        out = {**CAST[who], "shapes": dict(CAST[who]["shapes"])}
    else:
        look = look or {}
        beard = look.get("beard", "none") not in ("none", "")
        style = look.get("hair_style", "short")
        man = beard or style in ("bald", "balding") or (style in ("short", "wild", "none") and rng.random() < 0.6)
        light, chroma = _light(look.get("hair", "5a3a22"))
        gray = light > 0.4 and chroma < 0.16
        skin = _light(look.get("skin", "e0ac7e"))[0]
        dark = _light(look.get("hair", "5a3a22"))[0] < 0.14
        race = EURO
        if skin < 0.42:
            race = AFRO
        elif skin < 0.55:
            race = SOUTH
        elif dark:
            race = ASIA if rng.random() < 0.6 else LATIN
        elif skin < 0.66:
            race = (0.8, 0.2, 0)
        age = 0.24 if "kid" in who else rng.uniform(0.78, 0.92) if gray else rng.uniform(0.44, 0.64)
        out = _p(1.0 if man else 0.0, age, race, rng.uniform(0.38, 0.64), rng.uniform(0.4, 0.7))
    if who != "player":
        for k in rng.choice(len(ODDS), 6, replace=False):
            by = rng.uniform(-0.45, 0.45)
            out["shapes"].setdefault(ODDS[k] + ("-incr" if by > 0 else "-decr"), abs(by))
    return out
