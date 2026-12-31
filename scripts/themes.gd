extends RefCounted
## How each kind of map looks: colors of the ground, the walls, the light, and what grows there.
## The map seed picks one, so all players of a game see the same.

static var forced := ""   # only for testing

const ALL := {
	"meadow": {"name": "Meadow",
			"ground": [Color(0.40, 0.62, 0.27), Color(0.46, 0.69, 0.30)], "lines": 0.0,
			"wall_top": [Color(0.27, 0.47, 0.22), Color(0.31, 0.53, 0.25)], "wall_side": Color(0.45, 0.32, 0.20),
			"trail": Color(0.56, 0.42, 0.26), "clouds": 0.22,
			"stone": Color(0.58, 0.58, 0.60), "sky": Color(0.22, 0.40, 0.20),
			"sun": Color(1.0, 0.95, 0.82), "sun_power": 0.75, "shade": Color(0.70, 0.80, 0.95), "shade_power": 0.36},
	"beach": {"name": "Beach",
			"ground": [Color(0.80, 0.68, 0.45), Color(0.86, 0.75, 0.52)], "lines": 0.0,
			"wall_top": [Color(0.12, 0.52, 0.68), Color(0.16, 0.60, 0.74)], "wall_side": Color(0.12, 0.5, 0.65),
			"trail": Color(0.74, 0.60, 0.38), "clouds": 0.15,
			"stone": Color(0.62, 0.52, 0.42), "sky": Color(0.12, 0.52, 0.68),
			"sun": Color(1.0, 0.94, 0.80), "sun_power": 0.66, "shade": Color(0.75, 0.85, 1.0), "shade_power": 0.34},
	"snow": {"name": "Frozen Woods",
			"ground": [Color(0.70, 0.78, 0.87), Color(0.79, 0.85, 0.92)], "lines": 0.0,
			"wall_top": [Color(0.70, 0.79, 0.89), Color(0.76, 0.84, 0.93)], "wall_side": Color(0.36, 0.43, 0.55),
			"trail": Color(0.58, 0.66, 0.76), "clouds": 0.12,
			"stone": Color(0.50, 0.60, 0.72), "sky": Color(0.62, 0.72, 0.83),
			"sun": Color(1.0, 0.95, 0.90), "sun_power": 0.56, "shade": Color(0.65, 0.78, 1.0), "shade_power": 0.36},
	"cave": {"name": "Old Halls",
			"ground": [Color(0.17, 0.165, 0.19), Color(0.235, 0.225, 0.235)], "lines": 1.0,
			"wall_top": [Color(0.22, 0.20, 0.25), Color(0.25, 0.23, 0.28)], "wall_side": Color(0.19, 0.17, 0.22),
			"trail": Color(0.30, 0.28, 0.29), "clouds": 0.0,
			"stone": Color(0.40, 0.37, 0.42), "sky": Color(0.04, 0.04, 0.06),
			"sun": Color(1.0, 0.93, 0.82), "sun_power": 1.3, "shade": Color(0.55, 0.62, 0.8), "shade_power": 0.6},
}


static func current() -> String:
	if forced != "":
		return forced
	return ALL.keys()[absi(hash(Net.map_seed)) % ALL.size()]
