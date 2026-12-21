"""The small animals' colours and field marks (painted by birds.py and
small.py)."""

## Squirrels: coat, belly, tail, tail fringe, legs, and markings.
SQUIRRELS = {
    "western_gray_squirrel": {"coat": "8a8c92", "belly": "eeeae2", "tail": "8e9096", "fringe": "e4e2de", "legs": "6a6c72", "bushy": 3.3, "size": 1.0},
    "california_ground_squirrel": {"coat": "8e7458", "belly": "c8b494", "tail": "7e6650", "fringe": "b8a688", "legs": "6a5440", "bushy": 2.1, "size": 0.95, "mottle": "c4ac88", "mantle": "aaa69e"},
    "douglas_squirrel": {"coat": "6e5e48", "belly": "e0a050", "tail": "4e4234", "fringe": "c8b090", "legs": "54473a", "bushy": 2.6, "size": 0.82, "side": "2a2420"},
    "golden_mantled_ground_squirrel": {"coat": "8a7a64", "belly": "d8c8a8", "tail": "7a6a56", "fringe": "b8a890", "legs": "64584a", "bushy": 1.9, "size": 0.8, "head": "c4883e", "stripes": True},
    # The naturalist's line: the picket-pin Belding's (a short tail, a
    # cinnamon back, bolt upright when it's on the alert) and the two
    # chipmunks (stripes across the face). The pika, the marmot and the fence
    # lizard are painted on their own (_pika, _marmot, _lizard).
    "beldings_ground_squirrel": {"coat": "968a76", "belly": "cdbfa6", "tail": "8a5e3e", "fringe": "a87c58", "legs": "6e604e", "bushy": 1.0, "size": 0.84, "head": "9a8e7a", "back": "a8744c", "food": "", "tail_len": 0.45, "stand": 3.0},
    "alpine_chipmunk": {"coat": "a89a80", "belly": "ece6d8", "tail": "a08c70", "fringe": "d8ccb4", "legs": "807260", "bushy": 1.5, "size": 0.62, "head": "b0a088", "stripes": True, "face_stripes": True},
    "lodgepole_chipmunk": {"coat": "9a6a40", "belly": "e8e0d0", "tail": "8a5a38", "fringe": "c8a070", "legs": "6a4a30", "bushy": 1.6, "size": 0.66, "head": "a87448", "stripes": True, "face_stripes": True},
}
## The birds, each at its own size ("size" is the body's half width and half
## height: a junco is a six inch bird, a jay nearly a foot) and with its own
## field marks. "cling" adds a woodpecker's two frames on a trunk, "bob" the
## dipper's knee-bend.
BIRDS = {
    "acorn_woodpecker": {"body": "1e1c22", "head": "1e1c22", "breast": "eeeae0", "wing": "18161c", "tail": "18161c", "beak": "3a3a40",
        "cap": "d02a28", "face": "f2eed8", "throat": "e8d888", "size": [6.4, 4.2], "patch": "f4f2ea", "cling": True},
    "clarks_nutcracker": {"body": "8e9094", "head": "9a9ca0", "breast": "a4a6aa", "wing": "1c1c22", "tail": "2a2a30", "tail_edge": "f0f0ec", "beak": "1a1a1a",
        "face": "e0e0dc", "size": [7.2, 4.6], "patch": "f0f0ec", "long_beak": True},
    # The naturalist's line. A dipper is a plump slate-gray ball with a brown
    # wash on the head, a stub of a tail and long pale legs.
    "american_dipper": {"body": "666a72", "head": "766c64", "breast": "70747c", "wing": "585c64", "tail": "50545c", "beak": "2a2a2a", "size": [5.6, 4.6],
        "tail_len": 0.4, "tail_rise": 3.0, "legs": 3, "leg_color": "b8a898", "bob": True},
    "mountain_bluebird": {"body": "78b4e6", "head": "68ace4", "breast": "acd2ee", "wing": "4a8ed0", "tail": "4a86c8", "beak": "202020", "size": [5.6, 3.8], "vent": "eef2f4"},
    "gray_crowned_rosy_finch": {"body": "6e4c40", "head": "3a2a24", "crown": "a8a8b0", "breast": "7c5448", "wing": "86565e", "tail": "4a3430", "beak": "c8b040", "size": [5.4, 3.8], "patch": "e08aa4", "flank": "c8788c"},
    "white_headed_woodpecker": {"body": "1c1c20", "head": "f2f0ea", "crown": "c82a28", "breast": "1c1c20", "wing": "18181c", "tail": "18181c", "beak": "3a3a40", "size": [6.2, 4.2], "patch": "f4f2ea", "cling": True},
    # The mountain quail: gray head and breast, a chestnut throat edged in
    # white, chestnut flanks barred boldly in white, two long straight plumes.
    "mountain_quail": {"body": "6e6a58", "head": "6a7088", "breast": "6a7088", "throat_patch": "8a4428", "wing": "7a6a4e", "tail": "5a5648", "beak": "2a2a2a", "size": [7.2, 5.6],
        "plume": "1e1e24", "flank": "8a4a2c", "bars": "f0ece0", "tail_len": 0.5, "tail_rise": -2.0, "hood": True},
    # The first four, at the 32px art's size. A Steller's jay is black from
    # its crest to its shoulders and deep blue behind, with fine black bars
    # across the wings and tail and pale blue streaks on the brow.
    "stellers_jay": {"body": "2a5cb0", "head": "1c1e28", "breast": "2e68c0", "wing": "2458b4", "tail": "1e4ea8", "beak": "141418", "size": [7.0, 4.4],
        "crest": True, "hood": True, "mantle": "1c1e28", "wing_bars": "10203e", "brow": "8ac0f4", "tail_len": 1.2, "tail_rise": 0.0},
    # The Oregon junco: a black hood, a brown back, pinkish flanks, a white
    # belly, a pink bill and white outer tail feathers.
    "junco": {"body": "8a6a4c", "head": "26262c", "breast": "eeeae2", "wing": "6a5a4e", "tail": "3a3a40", "tail_edge": "f6f4ee", "beak": "eab8a8", "size": [5.0, 3.6],
        "hood": True, "flank": "c89a80", "tail_len": 0.9, "tail_rise": 2.0},
    # A robin: gray-brown above, a brick-red breast, a blackish head with a
    # broken white eye ring, a yellow bill, white under the tail.
    "robin": {"body": "6a625a", "head": "2a2826", "breast": "c8562a", "wing": "5a524c", "tail": "34302e", "beak": "e8b830", "size": [6.6, 4.6],
        "breast_size": 0.82, "eye_ring": True, "vent": "eee8de", "legs": 3, "tail_rise": 1.0},
    # A California quail (a cock): a black face edged in white, a chestnut
    # cap, a gray-blue breast, a scaled buff belly, and a black topknot that
    # curls forward like a comma.
    "quail": {"body": "7a6850", "head": "6a3c28", "breast": "7c8696", "wing": "7a6248", "tail": "5e6470", "beak": "1c1a1a", "size": [6.6, 5.2],
        "face": "1c1a1a", "face_edge": "f2eee4", "topknot": "1c1a1a", "flank": "d8c48c", "scaled": "5a4630", "streaks": "f0ece0", "tail_len": 0.55, "tail_rise": -2.0, "hood": True},
    # More of the park's birds, each True to its field marks.
    # A western tanager (a male in spring): a flame-red face over a yellow
    # body, a black back, wings and tail, and two pale wing bars.
    "western_tanager": {"body": "f0cc3a", "head": "e2502e", "breast": "f4d64a", "wing": "1e1c22", "tail": "1e1c22", "beak": "c8b070", "size": [5.8, 4.0],
        "mantle": "1e1c22", "wing_bars": "f4e88a", "face_blend": "f0cc3a", "tail_len": 0.9, "tail_rise": 1.5},
    # A red-shafted northern flicker: a brown back barred black, a gray face
    # with a red mustache (the male's), a black crescent bib on a buff breast
    # spotted black, and salmon-red under the wings and tail in flight.
    "northern_flicker": {"body": "9a7a5e", "head": "a8a29a", "breast": "e8d8c2", "wing": "8a6c52", "tail": "2a2420", "beak": "3a3434", "size": [7.0, 4.4],
        "crown": "8a6a4e", "malar": "c83a30", "bib": "1e1a1a", "spots": "2a2420", "back_bars": "2a2420", "underwing": "e8785a", "long_beak": True, "tail_rise": 2.0},
    # A pileated woodpecker, crow-sized: black, with a tall red crest, a white
    # stripe from the bill down the neck, and white under the wings in flight.
    "pileated_woodpecker": {"body": "1a1a20", "head": "1a1a20", "breast": "1e1e24", "wing": "16161c", "tail": "16161c", "beak": "5a5a5e", "size": [8.4, 5.0],
        "crest": True, "crest_color": "d42a26", "neck_stripe": "f2f0ea", "malar": "d42a26", "underwing": "f2f0ea", "long_beak": True, "cling": True, "tail_rise": 2.5},
    # A belted kingfisher: blue-gray and shaggy-crested, a huge dagger of a
    # bill, a white collar, and a blue-gray band across a white breast.
    "belted_kingfisher": {"body": "4e7090", "head": "48688a", "breast": "f2f0ea", "wing": "3e5e80", "tail": "3e5e80", "beak": "1e1e24", "size": [6.6, 4.6],
        "crest": True, "collar": "f2f0ea", "band": "4e7090", "long_beak": True, "big_head": True, "tail_len": 0.7, "tail_rise": 2.0, "legs": 1, "bob": True},
    # A spotted towhee: a black hood and back spotted white, rusty flanks, a
    # white belly, a long black tail with white corners, and a red eye.
    "spotted_towhee": {"body": "1e1c22", "head": "1e1c22", "breast": "f2eee4", "wing": "1e1c22", "tail": "1e1c22", "tail_edge": "f2eee4", "beak": "1e1c22", "size": [6.0, 4.2],
        "hood": True, "flank": "c0662e", "breast_size": 0.5, "wing_spots": "f2eee4", "eye": "c8282a", "tail_len": 1.2, "tail_rise": 2.5},
    # A sooty grouse (a cock): big and dusky gray, mottled brown on the wings,
    # a black tail with a pale gray band at the tip, and a yellow-orange comb
    # over the eye.
    "sooty_grouse": {"body": "5c5e66", "head": "54565e", "breast": "6a6c74", "wing": "6a5a48", "tail": "26262c", "tail_edge": "a8a8ac", "beak": "2a2a2a", "size": [9.0, 6.4],
        "comb": "f0a030", "mottle": "8a7458", "tail_len": 0.6, "tail_rise": 0.0},
}
## Birds you only hear, a single picture each.
HEARD_BIRDS = {
    "canyon_wren": {"body": "8a5a3a", "head": "a0846a", "breast": "f2ece0", "wing": "7a4a30", "tail": "a8602e", "beak": "3a3030", "size": [5.2, 3.6], "long_beak": True, "patch": "f2ece0"},
    "common_raven": {"body": "1c1c24", "head": "1c1c24", "breast": "26262e", "wing": "16161c", "tail": "16161c", "beak": "1a1a20", "size": [8.6, 5.4], "long_beak": True},
    "white_throated_swift": {"body": "2a2a30", "head": "2a2a30", "face": "f0f0ec", "breast": "f0f0ec", "wing": "202026", "tail": "202026", "beak": "1a1a1a", "size": [5.2, 3.0], "frame": 2},
}
