extends Object
## Written by tools/figures/export.py; do not edit.

const COLS := 10
const ROWS := 5
const ORIGIN := Vector2(38, 56)  # the ground between his feet, inside a cell
const AIMS := 37  # arm pictures, from straight up to straight down
const ANIMS := {  # name -> [first frame, frames, seconds, loops]
	"idle": [0, 10, 1.1, true],
	"walk": [10, 10, 0.75, true],
	"attack": [20, 6, 0.22, false],
	"hurt": [26, 4, 0.29, false],
	"death": [30, 13, 1.64, false],
	"dash": [43, 3, 0.15, false],
	"dodge": [46, 3, 0.15, false],
}
const SHOULDER: Array[Vector2] = [Vector2(5, -19), Vector2(6, -19), Vector2(6, -20), Vector2(6, -20), Vector2(6, -20), Vector2(5, -20), Vector2(5, -20), Vector2(5, -20), Vector2(5, -20), Vector2(5, -19), Vector2(7, -19), Vector2(7, -20), Vector2(7, -21), Vector2(7, -20), Vector2(7, -19), Vector2(7, -19), Vector2(7, -20), Vector2(7, -21), Vector2(7, -20), Vector2(7, -19), Vector2(5, -20), Vector2(2, -20), Vector2(3, -20), Vector2(4, -20), Vector2(5, -20), Vector2(5, -20), Vector2(0, -20), Vector2(0, -20), Vector2(3, -20), Vector2(5, -20), Vector2(1, -21), Vector2(3, -20), Vector2(6, -18), Vector2(6, -16), Vector2(6, -14), Vector2(7, -13), Vector2(7, -12), Vector2(8, -9), Vector2(8, -5), Vector2(6, -2), Vector2(6, -3), Vector2(6, -2), Vector2(6, -2), Vector2(9, -17), Vector2(11, -14), Vector2(8, -17), Vector2(4, -20), Vector2(1, -21), Vector2(4, -20)]  # from ORIGIN, facing right
