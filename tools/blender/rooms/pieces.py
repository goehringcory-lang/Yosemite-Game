"""Every piece of furniture there is a model for, by its sprite's name. The
Museum's baskets have none on purpose: their designs went through tribal review
and stay as they are."""
from casework import CASEWORK, STRIPS
from museum_displays import THINGS as DISPLAYS
from seats import SEATS
from things import LIT, THINGS

PIECES = {**SEATS, **CASEWORK, **STRIPS, **THINGS, **DISPLAYS, **LIT}
PIECES["curry/stool"] = PIECES["stool"]
# pieces whose sprite is a strip of frames: (w, h, frame) models
FRAMES = {name: 2 for name in (*STRIPS, *LIT)}
