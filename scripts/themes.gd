extends RefCounted
## How each kind of map looks: colors of the ground, the walls, the light, and what grows there.
## The map seed picks one, so all players of a game see the same.
## sea: water (or lava) instead of walls. print: color of footprints. dust: what flies up when rolling.

static var forced := ""   # only for testing

const ALL := {
	"meadow": {"name": "Whispering Meadow",
			"ground": [Color(0.40, 0.62, 0.27), Color(0.46, 0.69, 0.30)], "lines": 0.0,
			"wall_top": [Color(0.27, 0.47, 0.22), Color(0.31, 0.53, 0.25)], "wall_side": Color(0.45, 0.32, 0.20),
			"trail": Color(0.56, 0.42, 0.26), "clouds": 0.22, "dust": Color(0.62, 0.52, 0.36),
			"stone": Color(0.58, 0.58, 0.60), "sky": Color(0.22, 0.40, 0.20),
			"sun": Color(1.0, 0.95, 0.82), "sun_power": 1.1, "shade": Color(0.70, 0.80, 0.95), "shade_power": 0.46},
	"beach": {"name": "Saltwind Shore",
			"ground": [Color(0.80, 0.68, 0.45), Color(0.86, 0.75, 0.52)], "lines": 0.0,
			"wall_top": [Color(0.12, 0.52, 0.68), Color(0.16, 0.60, 0.74)], "wall_side": Color(0.12, 0.5, 0.65),
			"trail": Color(0.74, 0.60, 0.38), "clouds": 0.15, "dust": Color(0.9, 0.78, 0.55), "print": Color(0.48, 0.36, 0.2, 0.6),
			"sea": {"shallow": Color(0.68, 0.91, 0.90), "foam": Color(0.98, 1.0, 1.0), "glow": 0.0, "speed": 1.0},
			"stone": Color(0.62, 0.52, 0.42), "sky": Color(0.12, 0.52, 0.68),
			"sun": Color(1.0, 0.94, 0.80), "sun_power": 1.12, "shade": Color(0.75, 0.85, 1.0), "shade_power": 0.45},
	"snow": {"name": "Frozen Woods",
			"ground": [Color(0.70, 0.78, 0.87), Color(0.79, 0.85, 0.92)], "lines": 0.0,
			"wall_top": [Color(0.70, 0.79, 0.89), Color(0.76, 0.84, 0.93)], "wall_side": Color(0.36, 0.43, 0.55),
			"trail": Color(0.58, 0.66, 0.76), "clouds": 0.12, "dust": Color(0.95, 0.98, 1.0), "print": Color(0.36, 0.45, 0.60, 0.75),
			"stone": Color(0.50, 0.60, 0.72), "sky": Color(0.62, 0.72, 0.83),
			"sun": Color(1.0, 0.95, 0.90), "sun_power": 0.95, "shade": Color(0.65, 0.78, 1.0), "shade_power": 0.46},
	"cave": {"name": "Old Halls",
			"ground": [Color(0.17, 0.165, 0.19), Color(0.235, 0.225, 0.235)], "lines": 1.0,
			"wall_top": [Color(0.22, 0.20, 0.25), Color(0.25, 0.23, 0.28)], "wall_side": Color(0.19, 0.17, 0.22),
			"trail": Color(0.30, 0.28, 0.29), "clouds": 0.0, "dust": Color(0.45, 0.42, 0.42),
			"stone": Color(0.40, 0.37, 0.42), "sky": Color(0.04, 0.04, 0.06),
			"sun": Color(1.0, 0.93, 0.82), "sun_power": 1.45, "shade": Color(0.55, 0.62, 0.8), "shade_power": 0.6},
	"autumn": {"name": "Amber Woods",
			"ground": [Color(0.60, 0.50, 0.24), Color(0.68, 0.56, 0.28)], "lines": 0.0,
			"wall_top": [Color(0.55, 0.38, 0.17), Color(0.62, 0.44, 0.20)], "wall_side": Color(0.36, 0.24, 0.17),
			"trail": Color(0.46, 0.33, 0.21), "clouds": 0.2, "dust": Color(0.62, 0.46, 0.28),
			"stone": Color(0.55, 0.52, 0.50), "sky": Color(0.45, 0.30, 0.14),
			"sun": Color(1.0, 0.86, 0.66), "sun_power": 1.15, "shade": Color(0.80, 0.74, 0.85), "shade_power": 0.45},
	"desert": {"name": "Sunscorched Dunes",
			"ground": [Color(0.84, 0.60, 0.36), Color(0.90, 0.67, 0.42)], "lines": 0.0,
			"wall_top": [Color(0.74, 0.44, 0.25), Color(0.80, 0.50, 0.29)], "wall_side": Color(0.66, 0.35, 0.20),
			"trail": Color(0.74, 0.50, 0.30), "clouds": 0.0, "dust": Color(0.92, 0.72, 0.48), "print": Color(0.55, 0.34, 0.2, 0.55),
			"stone": Color(0.70, 0.45, 0.30), "sky": Color(0.72, 0.42, 0.24),
			"sun": Color(1.0, 0.92, 0.74), "sun_power": 1.2, "shade": Color(0.85, 0.80, 0.90), "shade_power": 0.42},
	"swamp": {"name": "Gloomfen",
			"ground": [Color(0.27, 0.33, 0.21), Color(0.33, 0.40, 0.24)], "lines": 0.0,
			"wall_top": [Color(0.14, 0.24, 0.19), Color(0.18, 0.30, 0.22)], "wall_side": Color(0.14, 0.2, 0.15),
			"trail": Color(0.31, 0.26, 0.19), "clouds": 0.2, "dust": Color(0.36, 0.38, 0.26), "print": Color(0.13, 0.13, 0.09, 0.6),
			"sea": {"shallow": Color(0.34, 0.45, 0.27), "foam": Color(0.52, 0.66, 0.36), "glow": 0.0, "speed": 0.35},
			"stone": Color(0.36, 0.42, 0.34), "sky": Color(0.14, 0.24, 0.19),
			"sun": Color(0.80, 0.95, 0.80), "sun_power": 0.95, "shade": Color(0.55, 0.75, 0.80), "shade_power": 0.55},
	"lava": {"name": "Ashen Crater",
			"ground": [Color(0.17, 0.18, 0.21), Color(0.23, 0.235, 0.265)], "lines": 0.0,
			"wall_top": [Color(0.75, 0.13, 0.02), Color(1.0, 0.36, 0.04)], "wall_side": Color(0.2, 0.1, 0.1),
			"trail": Color(0.32, 0.31, 0.33), "clouds": 0.0, "dust": Color(0.40, 0.36, 0.36),
			"sea": {"shallow": Color(1.0, 0.62, 0.12), "foam": Color(1.0, 0.86, 0.35), "glow": 1.1, "speed": 0.4},
			"stone": Color(0.25, 0.25, 0.29), "sky": Color(0.5, 0.10, 0.02),
			"sun": Color(1.0, 0.80, 0.66), "sun_power": 1.25, "shade": Color(0.95, 0.60, 0.50), "shade_power": 0.55},
}


static func current() -> String:
	if forced != "":
		return forced
	if Net.at_home():
		return "meadow"
	return of_seed(Net.map_seed)


static func of_seed(map_seed: int) -> String:
	return ALL.keys()[absi(hash(map_seed)) % ALL.size()]
