"""Every building buildings32 paints, as data.

Keys (cells are art pixels; `unit` lets windows, door and chimney keep the
places the hub art scripts gave them, in those scripts' own width):

  unit       the width windows/door_x/chimney/gable/sign_x are measured in
  eave       the roof's last row
  siding     boards, logs, stone, clapboard or plaster; wall = its ramp
  stone_to   height of a stone skirt under the siding
  roof       a ramp, or "tin" for standing-seam metal; moss = tufts on it
  gable, dormers, chimney, pipe     where they stand
  windows    their middles; curtain, shutter, boxes dress them
  door       its colour (None for no door); double, door_glass
  porch, awning, goods, sign        what stands in front
"""
from __future__ import annotations

import landmarks
import special as S
import tents
import yard

V = "buildings/"
HOUSES: dict[str, dict] = {
    # ---------------------------------------------------------- Yosemite Village
    V + "village_store": dict(unit=110, eave=46, siding="logs", wall="wood", trim="honey", roof="cedar", windows=[12, 30, 80, 98],
                              dormers=[22, 88], chimney=66, double=True, door="green", porch=True, goods=True,
                              sign="VILLAGE STORE", curtain="crimson"),
    V + "welcome_center": dict(unit=66, eave=35, wall="honey", trim="cream", roof="slate", windows=[10, 20, 46, 56], gable=33,
                               gable_h=22, chimney=55, door="green", double=True, sign="WELCOME CENTER", boxes=True, stone_to=7),
    V + "museum": dict(unit=58, eave=39, wall="wood", trim="honey", roof="shake", moss=4, windows=[9, 19, 39, 49], stone_to=10,
                       chimney=8, door="crimson", double=True, sign="YOSEMITE MUSEUM"),
    V + "bests_studio": dict(unit=46, eave=31, wall="honey", trim="cream", roof="cedar", windows=[8, 38], gable=23, gable_h=22,
                             door="navy", porch=True, sign="BEST'S STUDIO", curtain="crimson"),
    V + "degnans": dict(unit=52, eave=35, siding="plaster", wall="stucco", trim="wood", roof="red", windows=[8, 44], gable=26,
                        gable_h=24, gable_wall="honey", chimney=45, door="green", awning="crimson", awning_w=45,
                        sign="DEGNAN'S", boxes=True, win_drop=7, lantern=False),
    V + "wilderness_center": dict(unit=42, eave=27, wall="wood", trim="honey", roof="green", windows=[8, 34], door="honey",
                                  porch=True, sign="WILDERNESS"),
    V + "post_office": dict(unit=56, eave=31, siding="stone", wall="stone", trim="cream", roof="green", windows=[10, 46], gable=28,
                            gable_h=22, gable_wall="honey", door="navy", sign="POST OFFICE", boxes=True),
    V + "valley_lodge": dict(unit=80, eave=34, siding="logs", wall="wood", trim="honey", roof="cedar", windows=[10, 22, 58, 70],
                             gable=40, gable_h=22, chimney=71, double=True, door="green", porch=True, sign="YOSEMITE LODGE"),
    V + "medical_clinic": dict(unit=60, eave=32, siding="stone", wall="stone", trim="cream", roof="green", windows=[10, 20, 40, 50],
                               gable=30, gable_h=22, gable_wall="cream", chimney=52, door="crimson", sign="MEDICAL CLINIC"),
    V + "valley_school": dict(unit=56, eave=31, wall="wood", trim="cream", roof="cedar", windows=[9, 19, 37, 47], gable=28,
                              gable_h=22, door="navy", porch=True, sign="VALLEY SCHOOL"),
    # ---------------------------------------------------------- Crane Flat
    "crane_flat/store": dict(unit=76, eave=31, wall="wood", trim="honey", roof="slate", windows=[10, 22, 54, 66], gable=38,
                             gable_h=22, porch=True, goods=True, door="crimson", sign="CRANE FLAT", curtain="cream"),
    "crane_flat/campus_cabin": dict(unit=44, eave=22, wall="wood", trim="honey", roof="green", windows=[9, 35], gable=22,
                                    chimney=36, porch=True, door="honey", stack_h=7),
    "crane_flat/campus_hall": dict(unit=64, eave=25, wall="wood", trim="honey", roof="green", windows=[10, 22, 42, 54], gable=32,
                                   gable_h=22, porch=True, door="honey", sign="NATUREBRIDGE"),
    "crane_flat/ranger_cabin": dict(unit=46, eave=24, siding="logs", wall="wood", trim="honey", roof="cedar", windows=[9, 37],
                                    gable=23, chimney=10, porch=True, door="green"),
    "crane_flat/vault_toilet": dict(eave=12, wall="wood", trim="honey", roof="cedar", door="bark", door_glass=False, lit=0,
                                    lantern=False, rafters=False, door_h=10),
    # ---------------------------------------------------------- El Portal
    "el_portal/market": dict(unit=84, eave=38, wall="honey", trim="wood", roof="slate", windows=[12, 24, 60, 72], gable=42,
                             gable_h=22, porch=True, goods=True, double=True, door="crimson", sign="EL PORTAL MARKET"),
    "el_portal/post_office": dict(unit=48, eave=30, wall="wood", trim="cream", roof="green", windows=[9, 39], gable=24, gable_h=20,
                                  door="navy", sign="U.S. POST\nOFFICE", boxes=True, win_drop=7),
    "el_portal/house_a": dict(unit=46, eave=26, wall="honey", trim="cream", roof="green", windows=[9, 37], gable=23, porch=True,
                              door="crimson", curtain="crimson"),
    "el_portal/house_b": dict(unit=50, eave=26, siding="clapboard", wall="cream", trim="wood", roof="red", windows=[8, 42],
                              chimney=40, door="green", boxes=True, shutter="green"),
    "el_portal/house_c": dict(unit=44, eave=24, wall="navy", trim="cream", roof="cedar", windows=[9, 35], gable=22, chimney=8,
                              door="gold", boxes=True),
    "el_portal/entrance_station": dict(unit=40, eave=24, siding="stone", wall="stone", trim="wood", roof="shake", moss=2,
                                       windows=[8, 32], door="wood", sign="ARCH ROCK"),
    "valley/hetch_hetchy_entrance": dict(unit=40, eave=24, siding="logs", wall="wood", trim="honey", roof="shake", moss=2,
                                         windows=[8, 32], door="green", sign="HETCH\nHETCHY", stone_to=5),
    # ---------------------------------------------------------- Glacier Point
    "glacier/snack_stand": dict(unit=88, eave=38, wall="wood", trim="honey", roof="green", moss=3, windows=[12, 24, 64, 76],
                                gable=44, gable_h=22, chimney=74, stone_to=8, double=True, door="crimson", sign="GIFTS - SNACKS"),
    # the same building in winter (WinterRim)
    "glacier/ski_hut": dict(unit=88, eave=38, siding="logs", wall="wood", trim="honey", roof="shake", windows=[12, 24, 64, 76],
                            gable=44, gable_h=22, chimney=74, stone_to=8, porch=True, door="green", sign="SKI HUT"),
    "glacier/restrooms": dict(unit=40, eave=24, siding="stone", wall="stone", trim="wood", roof="green", windows=[8, 32],
                              door="wood", door_glass=False, sign="RESTROOMS"),
    # ---------------------------------------------------------- Wawona and the Grove
    "wawona/store": dict(unit=76, eave=35, wall="honey", trim="cream", roof="green", windows=[12, 24, 52, 64], gable=38, gable_h=22,
                         porch=True, goods=True, double=True, door="crimson", sign="WAWONA STORE"),
    "wawona/homestead_cabin": dict(unit=48, eave=26, siding="logs", wall="wood", trim="honey", roof="shake", moss=3, windows=[11],
                                   chimney=39, door="wood", door_glass=False, boxes=True),
    "wawona/wells_fargo": dict(unit=44, eave=28, wall="wood", trim="honey", roof="cedar", windows=[9, 35], gable=22, gable_h=22,
                               porch=True, door="crimson", sign="WELLS FARGO"),
    "wawona/jail": dict(unit=34, eave=23, siding="logs", wall="bark", trim="wood", roof="shake", moss=2, windows=[], door="bark",
                        door_glass=False, sign="JAIL", lit=0),
    "wawona/blacksmith": dict(unit=50, eave=26, wall="bark", trim="wood", roof="shake", moss=2, windows=[9], chimney=41,
                              door="bark", door_glass=False, double=True, sign="BLACKSMITH"),
    "wawona/artist_studio": dict(unit=46, eave=27, wall="honey", trim="cream", roof="cedar", windows=[9, 37], gable=23, gable_h=22,
                                 porch=True, door="navy", sign="STUDIO"),
    "wawona/grove_museum": dict(unit=46, eave=27, siding="logs", wall="wood", trim="honey", roof="shake", moss=4, windows=[9, 37],
                                porch=True, door="green", sign="GROVE MUSEUM"),
    "wawona/welcome_plaza": dict(unit=72, eave=33, wall="wood", trim="honey", roof="green", windows=[10, 22, 50, 62], gable=36,
                                 gable_h=22, stone_to=8, double=True, door="honey", sign="MARIPOSA GROVE"),
    "mariposa_grove/arrival_restrooms": dict(unit=52, eave=24, wall="wood", trim="honey", roof="green", windows=[10, 42],
                                             stone_to=6, door="wood", door_glass=False, sign="RESTROOMS"),
    "mariposa_grove/entrance_station": dict(unit=40, eave=25, wall="wood", trim="honey", roof="shake", moss=2, windows=[8, 32],
                                            stone_to=4, door="green", sign="SOUTH\nENTRANCE"),
    "mariposa_grove/grove_cabin": dict(unit=48, eave=27, siding="logs", wall="wood", trim="honey", roof="shake", moss=3,
                                       windows=[9, 39], chimney=41, porch=True, door="crimson", sign="GROVE CABIN", stack_h=8),
    # ---------------------------------------------------------- High country
    "tuolumne/parsons_lodge": dict(unit=60, eave=32, siding="stone", wall="stone", trim="wood", roof="shake", moss=3,
                                   windows=[12, 48], gable=30, gable_h=22, gable_wall="wood", chimney=51, double=True, door="green"),
    "tuolumne/mccauley_cabin": dict(unit=44, eave=24, siding="logs", wall="wood", trim="honey", roof="shake", moss=3,
                                    windows=[9], chimney=35, door="wood", door_glass=False),
    # the Tuolumne winter rangers' cabin by the campground, and the 1929 ski
    # hut above Snow Creek, built like a Swiss chalet
    "tuolumne/ranger_cabin": dict(unit=52, eave=26, siding="logs", wall="wood", trim="honey", roof="shake", moss=2,
                                  windows=[11, 41], chimney=10, door="green", door_glass=False, lantern=True),
    "snow_creek/snow_creek_cabin": dict(unit=58, eave=38, siding="logs", wall="wood", trim="honey", roof="shake", stone_to=6,
                                           windows=[11, 47], gable=29, gable_h=28, gable_run=1, gable_wall="honey",
                                           gable_window=True, chimney=48, door="crimson", door_glass=False),
    "tuolumne/visitor_center": dict(unit=64, eave=32, wall="wood", trim="honey", roof="green", windows=[10, 22, 42, 54], gable=32,
                                    gable_h=22, chimney=57, stone_to=8, double=True, door="honey", sign="VISITOR CENTER"),
    "white_wolf/lodge": dict(unit=104, eave=33, siding="clapboard", wall="cream", trim="cream", roof="green",
                             windows=[12, 24, 36, 68, 80, 92], chimney=90, porch=True, double=True, door="green",
                             sign="WHITE WOLF LODGE"),
    "white_wolf/cabin": dict(unit=56, eave=24, siding="clapboard", wall="cream", trim="cream", roof="green", windows=[10, 46],
                             chimney=12, porch=True, door="green", stack_h=7),
    "merced_lake/cookhouse": dict(eave=19, wall="wood", trim="honey", roof="shake", moss=2, windows=[12, 45], chimney=49,
                                  door="green", stack_h=6),
    "merced_lake/ranger_station": dict(eave=21, siding="logs", wall="wood", trim="honey", roof="shake", moss=3, windows=[12, 45],
                                       chimney=49, door="green", stack_h=6),
    "merced_lake/barn": dict(eave=20, wall="bark", trim="wood", roof="tin", windows=[12, 51], double=True, door="bark",
                             door_glass=False, door_w=15),
    "merced_lake/icehouse": dict(eave=15, siding="logs", wall="wood", trim="honey", roof="tin", windows=[], door="bark",
                                 door_glass=False, lit=0, lantern=False),
    "merced_lake/restroom": dict(eave=13, wall="wood", trim="honey", roof="shake", windows=[], door="bark", door_glass=False,
                                 lit=0, lantern=False, rafters=False),
    # ---------------------------------------------------------- one of a kind
    V + "chapel": dict(paint=S.chapel),
    V + "stables_barn": dict(paint=S.barn),
    V + "camp4_sar_cache": dict(eave=13, drop=3, wall="wood", trim="honey", roof="cedar", door=None, sign="SAR CACHE", sign_drop=5,
                                rafters=False, extra=S.gear_bay),
    V + "wahhoga_wilson_cabin": dict(eave=17, wall="wood", trim="honey", roof="shake", moss=2, windows=[13, 42], door_x=28, pipe=42,
                                     door="wood", door_glass=False, lit=0, lantern=False, drop=1),
    "crane_flat/lookout": dict(paint=S.lookout),
    "el_portal/lodge": dict(paint=S.motor_lodge, eave=28, sign="YOSEMITE VIEW LODGE"),
    "wawona/hotel": dict(paint=S.veranda_house, eave=32, floors=2, bays=5, roof="slate", gable_h=26, sign="WAWONA HOTEL"),
    "wawona/cottage_one": dict(paint=S.veranda_house, eave=23, floors=1, bays=3, roof="slate"),
    "wawona/cottage_two": dict(paint=S.veranda_house, eave=29, floors=2, bays=3, roof="slate"),
    "wawona/hill_studio": dict(paint=S.veranda_house, eave=22, floors=1, bays=1, roof="green", sign="HILL'S STUDIO"),
    "badger_pass/badger_lodge": dict(unit=112, eave=39, wall="wood", trim="honey", roof="green", windows=[12, 24, 36, 76, 88, 100],
                                     gable=56, gable_h=28, gable_run=2, gable_wall="honey", gable_window=True, chimney=13,
                                     porch=True, double=True, door="crimson", sign="BADGER PASS", win_drop=5, stack_h=14),
    "badger_pass/ostrander_hut": dict(unit=56, eave=35, siding="stone", wall="stone", trim="wood", roof="slate", windows=[11, 45],
                                      gable=28, gable_h=26, gable_wall="honey", chimney=49, door="green", boxes=True, stack_h=16),
    "tioga/entrance_station": dict(eave=33, drop=1, siding="logs", wall="wood", trim="honey", roof="shake", moss=4, windows=[24, 68],
                                   win_w=13, win_h=9, door_x=47, chimney=76, stone_to=10, door="green"),
    "tioga/kiosk": dict(eave=15, drop=2, siding="logs", wall="wood", trim="honey", roof="shake", moss=1, windows=[17], win_w=19,
                        win_h=8, door=None, stone_to=8, lit=1),
    # ---------------------------------------------------------- Curry Village
    "curry/registration": dict(lit=1, eave=26, wall="honey", trim="green", roof="green", windows=[13, 28, 60, 75], door_x=44, gable=44,
                               gable_h=21, gable_wall="honey", chimney=20, double=True, door="green", sign="REGISTRATION",
                               boxes=True, found=8),
    "curry/store": dict(lit=1, eave=21, wall="honey", trim="green", roof="green", windows=[13, 55], chimney=55, door="green",
                        awning="leaf", awning_w=37, sign="CURRY STORE", win_drop=8, boxes=True, lantern=False, stack_h=8),
    "curry/mountain_shop": dict(lit=1, eave=24, wall="wood", trim="honey", roof="slate", windows=[69], win_h=11, win_w=13, door_x=42,
                                chimney=63, door="crimson", sign="MOUNTAIN SHOP", found=8, extra=S.shop_window),
    "curry/cabin_a": dict(lit=1, eave=16, wall="honey", trim="cream", roof="green", windows=[29], door_x=12, pipe=34, door="green",
                          extra=S.number("91"), boxes=True, door_h=14, rafters=False),
    "curry/cabin_b": dict(lit=1, eave=16, wall="wood", trim="cream", roof="cedar", windows=[29], door_x=12, pipe=34, door="navy",
                          extra=S.number("95"), boxes=True, door_h=14, rafters=False),
    "curry/pavilion": dict(paint=S.pavilion),
    "curry/pizza_deck": dict(paint=S.pizza),
}

HOUSES.update(tents.TENTS)
HOUSES.update(yard.YARD)
HOUSES.update(landmarks.LANDMARKS)
