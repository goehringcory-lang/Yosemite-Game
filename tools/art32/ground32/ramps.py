"""Ground ramps for the native 32px painter, dark to light.

They extend the Valley Days palette (tools/art32/palette.py) with the
in-between steps ground needs to read as one calm surface: each ramp keeps a
palette ramp's hue family and shifts cool in the shadows and warm in the light,
as the palette does. A ground pixel is always one of these colors.
"""

RAMPS: dict[str, list[str]] = {
    # Valley meadow turf in June: sedge and grass, warm in the light.
    "grass": ["093626", "08472f", "155b32", "286e2f", "408028", "5d921f", "7ea31a", "9fb229", "bac752", "d0de78"],
    # High-country turf at 8,000-10,000 feet: short sedge and grass, cooler
    # and greyer than the Valley's June meadow, going gold in the light.
    "alpine": ["1b3023", "1b3f2b", "274c2d", "355b2e", "47682e", "5d762f", "748334", "8e8f42", "9ea161", "b1b374"],
    # The odd tuft of turf in a dry lodgepole forest: sedge cured toward khaki.
    "dryturf": ["253021", "313d26", "42492c", "4d582d", "5e6430", "707138", "7e8045", "8f8e56", "b09864", "c4a87c"],
    # Wet meadow: bluer, denser sedge.
    "sedge": ["113325", "114431", "175638", "296838", "417936", "5c8a37", "79993f", "98a84f"],
    # Ponderosa and incense cedar needle duff.
    "duff": ["291c19", "3c2a21", "523929", "684a30", "7c5c38", "8e6e44", "a18353", "b59768"],
    # Lodgepole and whitebark needle litter: thin and grey-brown, lying on
    # the granite sand rather than hiding it.
    "needles": ["29211e", "3a2f28", "4c3f33", "5f4f3f", "70624c", "83745c", "97866e", "ab9a81"],
    # Oak leaf litter in the foothills: tan and russet.
    "litter": ["39251b", "553723", "704a28", "8a6030", "a1783c", "b78f54", "caa56c"],
    # Foothill grass cured to straw by June.
    "straw": ["5b4030", "765339", "92693e", "aa8247", "bf9b5c", "d9af6c", "ebc488", "f9d9a7"],
    # Chaparral soil: decomposed granite stained red-brown.
    "soil": ["3b271d", "553728", "714930", "8a5e3a", "a07649", "b4915f", "c7a97c"],
    # Red fir duff at 7,000 feet: dark, with cones.
    "firduff": ["1d1714", "2b201a", "3b2c22", "4b3a29", "5c4a32", "6f5c3e", "847051", "9b8768"],
    # Granite, cool grey to warm white.
    "granite": ["2a323c", "3e454e", "555a61", "6b6e73", "818386", "9c9892", "b3aea4", "cbc3b7", "e2d8c9", "eae5d7"],
    # Metamorphic rock of the Sierra crest (Dana, Gibbs, Gaylor): rust-brown
    # hornfels and slate, darker and warmer than any granite.
    "hornfels": ["271f1f", "382c2a", "4c3936", "624941", "76594a", "8c6c56", "9f8064", "b19578", "c1ac8f", "d2c2a8"],
    # Asphalt: blue-black to sun-faded grey.
    "asphalt": ["1d1e23", "25272c", "2e3035", "373a3f", "42454a", "4e5155", "5c5e61", "6b6c6d"],
    # Concrete walks and plazas, warm with granite aggregate.
    "concrete": ["57544f", "68655e", "7a766e", "8c887e", "9e998d", "b0aa9c", "c1bbac", "d1cbbc"],
    # Decomposed granite trails.
    "trail": ["5b3f2f", "76543c", "8f6c47", "a68656", "bd9d69", "d2b280", "e4c699", "f1d7b1"],
    # River sand and gravel bars.
    "sand": ["6c5748", "806852", "9a8062", "b29b77", "c9b38c", "dec8a6", "efdcc1", "fcedd7"],
    # Trampled campground dirt.
    "camp": ["493226", "60422f", "765437", "8b6b42", "9f8153", "b49669", "c5ab82"],
    # Water, deep pool to sunlit shallows.
    # The Merced runs clear over granite: emerald pools, teal runs.
    "water": ["14394a", "184654", "1d535d", "236166", "2b706f", "377f78", "478e81", "5a9c8a", "70aa93", "88b89d", "a3c8aa"],
    # Lake water: greener and stiller.
    "lake": ["16363e", "1b434a", "215155", "285f5f", "316d68", "3d7b70", "4c8a78", "5e9881", "73a68b"],
    # Footbridge decking: weathered planks.
    "wood": ["2a1b14", "47301f", "5f4129", "785434", "8f6a44", "a68156", "b99868"],
    # Badger Pass's ski runs in summer: dry bunchgrass and mule's ears, olive
    # and gold (dry_slopes.py swaps the grass ramp's steps 2-8 for these).
    "dryslope": ["305234", "426234", "5b7333", "7a8641", "98993b", "acae52", "c2c46b"],
    # Garden soil under the flower beds.
    "bed": ["2e1e16", "3c281b", "4e3522", "5f4226", "6e5230", "7d653f"],
}

# Single colors painted over the ramps.
COLORS: dict[str, str] = {
    "foam": "e3f1ec",
    "foam_hi": "f7fcfa",
    "foam_lo": "b9d6d0",
    "yellow": "d8a63b",
    "yellow_dk": "ad7a22",
    "white": "e4ddcc",
    "white_dk": "bdb8ae",
    "seed": "cbb46f",
    "seed_dk": "9c8550",
    "lupine": "6f5aa6",
    "lupine_hi": "9a86cf",
    "yarrow": "f5eee0",
    "poppy": "f7a64a",
    "shooting": "d47a9b",
    "buttercup": "f1cf6a",
    "clover": "e8f0d6",
    "cone": "6b4829",
    "cone_hi": "92693d",
    "cone_dk": "3b2a1d",
    "twig": "4a3420",
    "twig_hi": "7a5a3a",
    "leaf_oak": "ad7a22",
    "leaf_oak2": "7e531c",
    "leaf_dk": "4f3a22",
    "lichen": "b8c08a",
    "lichen_o": "d9772a",
    "lichen_dk": "7f8a66",
    "peb_a": "c3bdb0",
    "peb_b": "93918f",
    "peb_c": "6a5e50",
    "peb_d": "e4ddcc",
    "peb_sh": "4a4038",
    "oil": "1a1b1f",
    "curb_hi": "c9c3b4",
    "curb": "9d988c",
    "curb_dk": "5f5b55",
    "mud": "3a2c20",
    "manz_leaf": "6b7a3e",
    "manz_leaf2": "4c5a2c",
    "bark_chip": "8a5a3a",
    # wolf lichen (Letharia), the chartreuse tufts on red fir and lodgepole
    "wolf": "b9c545",
    "wolf_dk": "8a9a2f",
    # alpine cushion plants: tight grey-green mats
    "cush": "7c8c5a",
    "cush_hi": "a0ad74",
    "cush_dk": "4f5f3c",
}
