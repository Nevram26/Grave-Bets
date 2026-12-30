extends Object
## Written by tools/figures/export.py; do not edit.

const COLS := 10
## origin: the ground between the feet, inside a cell. tall: ground to hat. anims: name -> [first frame, milliseconds of each frame]
const ALL := {
	"dealer": {"size": Vector2(104, 68), "origin": Vector2(38, 60), "rows": 6, "tall": 46, "anims": {
		"idle": [0, [100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100, 100]],
		"walk": [12, [75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75, 75]],
		"hurt": [24, [70, 70, 70, 80]],
		"death": [28, [70, 80, 130, 80, 80, 80, 80, 70, 60, 60, 70, 80, 100, 80]],
		"windup": [42, [70, 80, 80, 90, 130]],
		"attack": [47, [40, 50, 55, 60, 70, 80, 80, 80]],
	}},
	"bouncer": {"size": Vector2(150, 100), "origin": Vector2(68, 88), "rows": 6, "tall": 47, "anims": {
		"idle": [0, [125, 125, 125, 125, 125, 125, 125, 125, 125, 125]],
		"walk": [10, [60, 60, 60, 60, 60, 60, 60, 60, 60, 60, 60, 60]],
		"hurt": [22, [80, 80, 80, 90]],
		"death": [26, [80, 80, 90, 80, 80, 80, 130, 130, 80, 70, 60, 60, 70, 70, 90, 80]],
		"windup": [42, [90, 80, 80, 70, 80, 70, 130, 150, 40]],
		"attack": [51, [60, 90, 70, 80, 90, 90, 90, 90]],
	}},
}
