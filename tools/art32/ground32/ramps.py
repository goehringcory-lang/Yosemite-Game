"""Ground ramps for the native 32px painter, dark to light.

They extend the Valley Days palette (tools/art32/palette.py) with the
in-between steps ground needs to read as one calm surface: each ramp keeps a
palette ramp's hue family and shifts cool in the shadows and warm in the light,
as the palette does. A ground pixel is always one of these colors.
"""

RAMPS: dict[str, list[str]] = {
    # Valley meadow turf in June: sedge and grass, warm in the light.
    "grass": ["12342c", "164e40", "296a4c", "3e7e4a", "588e45", "719f4a", "85af56", "96bd62", "accc74", "c3de8b"],
    # High-country turf at 8,000-10,000 feet: short sedge and grass, cooler
    # and greyer than the Valley's June meadow, going gold in the light.
    "alpine": ["1b3023", "164d3a", "2a6441", "3b763e", "52833a", "6c913a", "7e9e41", "909a46", "9ea161", "b0b972"],
    # The odd tuft of turf in a dry lodgepole forest: sedge cured toward khaki.
    "dryturf": ["253021", "313d26", "454f30", "4d582d", "606a33", "77833c", "828b47", "8f8e56", "b8a260", "d0b175"],
    # Wet meadow: bluer, denser sedge.
    "sedge": ["10382f", "165142", "216a4f", "367f4c", "568f48", "6f9f4d", "83ad57", "96bb65"],
    # Ponderosa and incense cedar needle duff.
    "duff": ["251e21", "3b2e2c", "57423a", "755a47", "8c7050", "9c835b", "ab976a", "bba77a"],
    # Lodgepole and whitebark needle litter: thin and grey-brown, lying on
    # the granite sand rather than hiding it.
    "needles": ["292224", "3e322e", "57473c", "725d4b", "847657", "988765", "aa9775", "baa785"],
    # Oak leaf litter in the foothills: tan and russet.
    "litter": ["39251b", "5c3a27", "8c5730", "a6702a", "a67b3b", "b78f54", "d4ac61"],
    # Foothill grass cured to straw by June.
    "straw": ["5f4232", "926242", "a8753c", "aa8247", "bf9b5c", "e1b760", "f1c879", "fbdb9b"],
    # Chaparral soil: decomposed granite stained red-brown.
    "soil": ["3b271d", "553728", "8c563b", "a76d3b", "a57948", "bc965c", "d3b274"],
    # Chaparral on the rims (Clouds Rest, Dewey, Illilouette): granite grit
    # under huckleberry oak and manzanita, brown with dead leaves.
    "grit": ["2f2620", "4a3b2d", "705a42", "8b7352", "9b8560", "ae9a74", "c9b68e"],
    # Red fir duff at 7,000 feet: dark, with cones.
    "firduff": ["1c171a", "2c2120", "412f28", "594131", "73593c", "847146", "9a8357", "ae986c"],
    # Granite, cool grey to warm white.
    "granite": ["2b3440", "444c58", "575c64", "7a7d83", "919397", "aaa59e", "bcb6a9", "d1c7b7", "e3d8c8", "ede6d1"],
    # Metamorphic rock of the Sierra crest (Dana, Gibbs, Gaylor): rust-brown
    # hornfels and slate, darker and warmer than any granite.
    "hornfels": ["262023", "3a2e31", "564040", "76564f", "906957", "a67c5e", "b78e68", "c4a179", "ccb48d", "d7c7a5"],
    # Asphalt: blue-black to sun-faded grey.
    "asphalt": ["1d1e23", "25272c", "2e3035", "373a3f", "42454a", "4e5155", "5c5e61", "6b6c6d"],
    # The Valley's bike paths: thin old asphalt gone pale, a warmer and lighter
    # grey than any road (seasonal_ground.gdshader knows them by it: red two
    # over green and green two over blue in every step, and no other ramp).
    "path": ["3a3836", "4b4947", "5b5957", "696765", "767472", "82807e", "8f8d8b", "9f9d9b"],
    # Concrete walks and plazas, warm with granite aggregate.
    "concrete": ["57544f", "68655e", "7a766e", "8c887e", "9e998d", "b0aa9c", "c1bbac", "d1cbbc"],
    # Decomposed granite trails.
    "trail": ["5b3f2f", "76543c", "8f6c47", "a68656", "bd9d69", "d2b280", "e4c699", "f1d7b1"],
    # River sand and gravel bars.
    "sand": ["826755", "99795b", "b19066", "c1a875", "d1bb86", "e2cca0", "f1debc", "feeed1"],
    # Trampled campground dirt.
    "camp": ["463835", "645046", "7f6855", "957f62", "a79571", "b7a585", "c5b698"],
    # Water, deep pool to sunlit shallows.
    # The Merced runs clear over granite: emerald pools, teal runs.
    "water": ["14394a", "184654", "1d535d", "236166", "2b706f", "377f78", "478e81", "5a9c8a", "70aa93", "88b89d", "a3c8aa"],
    # Lake water: greener and stiller.
    "lake": ["16363e", "1b434a", "215155", "285f5f", "316d68", "3d7b70", "4c8a78", "5e9881", "73a68b"],
    # Footbridge decking: weathered planks.
    "wood": ["2a1b14", "47301f", "5f4129", "785434", "8f6a44", "a68156", "b99868"],
    # Badger Pass's ski runs in summer: dry bunchgrass and mule's ears, olive
    # and gold (dry_slopes.py swaps the grass ramp's steps 2-8 for these).
    "dryslope": ["386b48", "4c7d41", "6a8e3c", "7a8641", "98a341", "aab555", "bfc96c"],
    # Garden soil under the flower beds.
    "bed": ["2e1e16", "3f291e", "5b3a29", "774d2f", "896236", "947942"],
}

# Single colors painted over the ramps.
COLORS: dict[str, str] = {
    "foam": "e5f2e7",
    "foam_hi": "f8fcf9",
    "foam_lo": "bcd9cf",
    "yellow": "d8a63b",
    "yellow_dk": "ad7a22",
    # the bike paths' dashes: the same paint, faded
    "dash": "cda75a",
    "dash_dk": "ab8f5c",
    "white": "e4ddcc",
    "white_dk": "bdb8ae",
    "seed": "ccc064",
    "seed_dk": "a38d4e",
    "lupine": "826bc0",
    "lupine_hi": "a992e6",
    "yarrow": "f8eeda",
    "poppy": "faae51",
    "shooting": "e783a7",
    "buttercup": "f1cf6a",
    "clover": "e8f1d4",
    "cone": "865532",
    "cone_hi": "a8763a",
    "cone_dk": "3f2b21",
    "twig": "5a3928",
    "twig_hi": "956a40",
    "leaf_oak": "c08c21",
    "leaf_oak2": "9b6217",
    "leaf_dk": "614229",
    "lichen": "b8c289",
    "lichen_o": "d9772a",
    "lichen_dk": "7f8a66",
    "peb_a": "cac2b1",
    "peb_b": "a29f9d",
    "peb_c": "7c6e5d",
    "peb_d": "e6dec8",
    "peb_sh": "524741",
    "oil": "181c24",
    "curb_hi": "cfc8b4",
    "curb": "aba697",
    "curb_dk": "6b6761",
    "mud": "3f2e25",
    "manz_leaf": "779645",
    "manz_leaf2": "56773c",
    "bark_chip": "a8683d",
    # wolf lichen (Letharia), the chartreuse tufts on red fir and lodgepole
    "wolf": "b9c545",
    "wolf_dk": "8db145",
    # alpine cushion plants: tight grey-green mats
    "cush": "87a55f",
    "cush_hi": "a3be71",
    "cush_dk": "5e7a4c",
}
