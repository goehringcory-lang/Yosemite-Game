"""Colour ramps for the cliff paintings, dark (deep shade) to light (full sun),
cool in the shadows and warm in the light like the rest of the 32px art.

Yosemite's walls are pale granite and granodiorite, grey-white in sun and
blue-grey in shade, streaked black where water runs off the rim (lichen and
cyanobacteria), stained tan and gold where iron weathers out, and bright
cream where a slab has fallen recently. Forest stands on every bench, ledge
and talus slope that will hold it.
"""

RAMPS: dict[str, list[str]] = {
    # The granite: blue-grey shade to warm white in the sun.
    "granite": ["2a2e39", "383c48", "494d59", "696c78", "81838a", "98989a", "ada9a5", "c0b9ae", "d2cab9",
                "e3dbc7", "f1ebd6"],
    # Golden-tan granite: El Capitan's warm faces, iron-stained rock.
    "warm": ["353033", "4d4544", "6a605a", "877b6f", "9e9083", "b2a393", "c3b29e", "d2c3a8", "e1d4b6"],
    # The black streaks down the faces, where water runs off the rim.
    "streak": ["12131c", "1b1c25", "26252e", "323037", "413d42", "514d4f", "645e5d", "78726e"],
    # Diorite: the dark rock of El Capitan's North America Wall.
    "diorite": ["161b21", "20252c", "2b3136", "383e41", "464d4e", "575e5c", "696f6b"],
    # A fresh rockfall scar: cream granite not yet weathered.
    "fresh": ["9e9381", "b3a790", "c6b99e", "d6caad", "e6dcbd", "f4eace"],
    # Wet rock beside a fall, and the moss that grows in its spray.
    "wet": ["11151c", "171d26", "202833", "2a353f", "37434c", "45525a"],
    "moss": ["10231d", "183023", "244a36", "356242", "417248", "4f804a"],
    # Conifer forest on the benches and talus, and beyond the rim (bluer, in the haze).
    "forest": ["081715", "0d1f19", "15291c", "193b2b", "284f38", "366242", "427047", "4e7d49"],
    "far": ["1a292b", "213437", "2c4041", "384e4b", "455b57", "485a52", "5c6f65"],
    # Forested ridges far back above the rim, pale in the afternoon haze.
    "haze": ["3a4c4d", "435556", "4d5f5e", "586966", "63736f", "6f7e78", "7b8981"],
    # The sky over the rim: deep blue overhead to a pale haze at the horizon.
    "sky": ["3a6f96", "4a80a5", "5c91b3", "70a1bf", "86b1ca", "9dc0d3", "b3cddb", "c7d9e2", "d8e4e8"],
    # Foothill grass cured gold in summer.
    "straw": ["4d4329", "675a34", "83713d", "988345", "a7914f", "b69e5d", "c6af6c"],
    # Black oak and brush on the talus and ledges: olive.
    "oak": ["0f2619", "1a3823", "2c5030", "3d643b", "4a733e", "59813f", "6a8e42"],
    "brush": ["1b2717", "28321b", "343f21", "414c28", "4f5a30", "5e6838", "707c44"],
}
