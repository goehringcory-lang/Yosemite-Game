class_name CharacterSheet
extends RefCounted
## How to read a person's sprite sheet (tools/npcgen): 32x48 frames, a row
## per facing (down, up, left, right) and a column per pose (Col). The first
## three columns are standing and the two walking steps; sheets drawn before
## the other poses (or drawn by hand) have only those, so every pose falls
## back to one of them (see [method column]).

const FRAME := Vector2i(32, 48)
const ROWS := {Vector2i.DOWN: 0, Vector2i.UP: 1, Vector2i.LEFT: 2, Vector2i.RIGHT: 3}
## The facing of each row, top to bottom.
const FACINGS: Array[Vector2i] = [Vector2i.DOWN, Vector2i.UP, Vector2i.LEFT, Vector2i.RIGHT]

## The columns, in tools/npcgen/npcgen.gd's COLUMNS order. BREATHE (standing
## with the head and shoulders a pixel lower, the feet where they were) is
## added after them (with_breath), and the acted poses (FigurePainter.ACTED)
## after that: sitting on the ground (and blinking there), a wave, an axe
## raised and struck, stirring a pot, coiling a rope, and a box hugged to the
## chest standing and on two steps.
enum Col { STAND, STEP_A, STEP_B, BLINK, RUN_A, RUN_B, CROUCH, ARMS_UP, REACH, CARRY, CARRY_A, CARRY_B, TALK, BREATHE,
	SIT, SIT_BLINK, WAVE_A, WAVE_B, CHOP_UP, CHOP_DOWN, STIR_A, STIR_B, COIL_A, COIL_B, HAUL, HAUL_A, HAUL_B,
	PASS_A, PASS_B }
## Every column a full sheet has.
const COLUMNS := Col.PASS_B + 1
## What to show instead on a sheet with only the first three columns.
const FALLBACK := {
	Col.BLINK: Col.STAND, Col.RUN_A: Col.STEP_A, Col.RUN_B: Col.STEP_B,
	Col.CROUCH: Col.STAND, Col.ARMS_UP: Col.STAND, Col.REACH: Col.STAND,
	Col.CARRY: Col.STAND, Col.CARRY_A: Col.STEP_A, Col.CARRY_B: Col.STEP_B,
	Col.TALK: Col.STAND, Col.BREATHE: Col.STAND,
	Col.SIT: Col.CROUCH, Col.SIT_BLINK: Col.SIT, Col.WAVE_A: Col.ARMS_UP, Col.WAVE_B: Col.WAVE_A,
	Col.CHOP_UP: Col.ARMS_UP, Col.CHOP_DOWN: Col.REACH, Col.STIR_A: Col.REACH, Col.STIR_B: Col.STIR_A,
	Col.COIL_A: Col.REACH, Col.COIL_B: Col.COIL_A, Col.HAUL: Col.CARRY, Col.HAUL_A: Col.CARRY_A,
	Col.HAUL_B: Col.CARRY_B, Col.PASS_A: Col.STAND, Col.PASS_B: Col.STAND,
}

## Transfer weight over the planted foot without moving the feet.
## Four painted rows take their lean from the full movement vector,
## including diagonals. A load damps the shoulders' side-to-side swing.
static func stride_lean(direction: Vector2, phase: float, running: bool, loaded: bool) -> float:
	if direction.is_zero_approx() or phase < 0.0:
		return 0.0
	var gait := sin((phase + 0.5) * PI * 0.5)
	var swing := gait * absf(direction.y) * (0.012 if loaded else 0.025)
	var lean := direction.x * (0.064 if running else 0.024)
	return lean + swing


## The walk: a step, standing tall between, the other step, standing again.
const WALK := [Col.STEP_A, Col.STAND, Col.STEP_B, Col.STAND]
## The same walk drawn in six: a step, two passing frames (half way out of it
## and half way into the next), the other step, and two back again. A sheet
## without passing frames walks in the four of WALK (walk_col).
const SMOOTH_WALK := [Col.STEP_A, Col.PASS_A, Col.PASS_B, Col.STEP_B, Col.PASS_B, Col.PASS_A]
const RUN := [Col.RUN_A, Col.STEP_A, Col.RUN_B, Col.STEP_B]
const CARRY_WALK := [Col.CARRY_A, Col.CARRY, Col.CARRY_B, Col.CARRY]
const HAUL_WALK := [Col.HAUL_A, Col.HAUL, Col.HAUL_B, Col.HAUL]


## Rows from here down (the legs and feet) stay put in the breathing column
## (tools/art32/breathe_column.py's KNEES).
const BREATH_KNEES := 37


## [param sheet] (an image of the first Col.TALK + 1 columns) with the
## breathing column added after them, the same way
## tools/art32/breathe_column.py adds it to the shipped sheets: the standing
## frame with everything above the knees one pixel lower. A sheet that
## already has it, or isn't a full sheet, comes back as it is.
## Painted acted poses (FigurePainter.ACTED) move one column on, after it.
static func with_breath(sheet: Image) -> Image:
	var cols := sheet.get_width() / FRAME.x
	if (cols != Col.BREATHE and cols != COLUMNS - 1) or sheet.get_width() % FRAME.x != 0 \
			or sheet.get_height() != FRAME.y * 4:
		return sheet
	var out := Image.create_empty(sheet.get_width() + FRAME.x, sheet.get_height(), false, sheet.get_format())
	var x := FRAME.x * Col.BREATHE
	out.blit_rect(sheet, Rect2i(0, 0, x, sheet.get_height()), Vector2i.ZERO)
	if cols > Col.BREATHE:
		out.blit_rect(sheet, Rect2i(x, 0, sheet.get_width() - x, sheet.get_height()), Vector2i(x + FRAME.x, 0))
	for row in 4:
		var y := row * FRAME.y
		out.blit_rect(sheet, Rect2i(0, y, FRAME.x, BREATH_KNEES - 1), Vector2i(x, y + 1))
		out.blit_rect(sheet, Rect2i(0, y + BREATH_KNEES, FRAME.x, FRAME.y - BREATH_KNEES), Vector2i(x, y + BREATH_KNEES))
	return out


## Columns on [param sheet].
static func columns(sheet: Texture2D) -> int:
	return maxi(1, sheet.get_width() / FRAME.x) if sheet else 1


## True if [param sheet] has every pose.
static func has_poses(sheet: Texture2D) -> bool:
	return columns(sheet) > Col.TALK


## The column to show for [param col] on [param sheet].
static func column(sheet: Texture2D, col: int) -> int:
	return column_of(columns(sheet), col)


## The column to show for [param col] on a sheet of [param count] columns:
## [param col], or what stands in for it (FALLBACK, as many steps as it takes).
static func column_of(count: int, col: int) -> int:
	while col >= count and col != Col.STAND:
		col = FALLBACK.get(col, Col.STAND)
	return col


## True if [param sheet] has the acted poses (sitting, waving, chopping...).
static func has_acted(sheet: Texture2D) -> bool:
	return columns(sheet) > Col.HAUL_B


## The frame index (for a Sprite2D set up by [method setup]) of [param col]
## facing [param facing].
static func frame(sheet: Texture2D, facing: Vector2i, col: int) -> int:
	return ROWS.get(facing, 0) * columns(sheet) + column(sheet, col)


## Points [param sprite] at [param sheet], cut into its frames.
static func setup(sprite: Sprite2D, sheet: Texture2D) -> void:
	sprite.texture = sheet
	sprite.hframes = columns(sheet)
	sprite.vframes = 4


## The rect of [param col] facing [param facing] on [param sheet].
static func region(sheet: Texture2D, facing: Vector2i, col: int) -> Rect2:
	return Rect2(Vector2(column(sheet, col) * FRAME.x, ROWS.get(facing, 0) * FRAME.y), Vector2(FRAME))


## The walking column at [param phase], counted as WALK counts it (four to the
## cycle, so a foot comes down every two), for [param sheet]: from SMOOTH_WALK,
## or WALK itself on a sheet without passing frames.
static func walk_col(sheet: Texture2D, phase: float) -> int:
	if columns(sheet) <= Col.PASS_B:
		return WALK[posmod(floori(phase), WALK.size())]
	return SMOOTH_WALK[posmod(floori(phase * 1.5 + 0.001), SMOOTH_WALK.size())]


## True while someone is blinking at [param time] (seconds): every three to
## five seconds for a moment, now and then twice, each person ([param seed])
## on their own beat.
static func blinking(time: float, seed: int) -> bool:
	var period := 3.2 + float(posmod(seed, 7)) * 0.3
	var t := fposmod(time + float(posmod(seed, 101)) * 0.37, period)
	return t < 0.13 or (posmod(seed, 3) == 0 and t > 0.3 and t < 0.43)


## True while someone standing about has breathed out (show Col.BREATHE) at
## [param time] (seconds): a slow rise and fall every three seconds or so,
## each person ([param seed]) on their own beat.
static func breathing(time: float, seed: int) -> bool:
	var period := 2.8 + float(posmod(seed, 5)) * 0.25
	var t := fposmod(time + float(posmod(seed, 97)) * 0.41, period)
	return t > period * 0.55
