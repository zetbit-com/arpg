extends RefCounted
## Everything about the skills except their numbers (those are in game.cfg, `skills` and `basics`).
## role: single, area, buff or move. Every class has at least one of each.
## form: how it works, see _make in hero.gd. element "" is physical damage.

const MOVE := ["blast", "ready", "focus", "momentum", "close"]
const BUFF := ["lasting", "ready", "premeditation", "vitality"]
const MINION := ["haste", "horde", "lasting"]
const AREA := ["blast", "focus", "haste", "armament", "infuse_cold"]
const HIT := ["haste", "close", "heavy"]
const SHOT := ["multi", "haste", "pierce", "armament"]

## What is heard when a skill starts. Skills that are not here have the sound of what they make (see _throw in hero.gd and area_hit.gd).
const SOUNDS := {"perforate": "stab", "haemorrhage": "swing", "charged": "heavy", "cyclone": "swing", "bloodied": "pact", "viper": "stab", "stab": "stab", "rod": "arrow", "gas": "arrow", "grenade": "throw", "flask": "throw",
	"snipe": "snipe", "velocity": "siege", "glacial": "crossbow", "canister": "throw", "surge": "buff", "cry": "roar", "wind": "wind", "rounds": "buff", "shade": "shade", "pact": "pact",
	"blink": "blink", "grave": "spirit", "leap": "leap", "vault": "leap", "rocket": "rocket", "step": "dash", "arsonist": "bones", "bonecage": "bones", "contagion": "poison", "drain": "wisp", "bonestorm": "bone", "spark": "lightning"}

## The free attack of each weapon.
const BASICS := {"staff": "bolt", "sword": "sword", "bow": "arrow", "crossbow": "quarrel", "dagger": "stab", "sceptre": "wisp"}
const BASIC_INFO := {
	"bolt": ["Magic Bolt", "Attack, Projectile, Magic", "A small magic bolt that hits one monster. Free to use.", Color(0.75, 0.5, 1.0)],
	"sword": ["Sword Swing", "Attack, Melee, Area", "A wide swing that hits everything in front of you. Free to use.", Color(0.8, 0.85, 0.95)],
	"arrow": ["Quick Shot", "Attack, Projectile", "One arrow for one monster. Free to use.", Color(0.80, 0.9, 0.55)],
	"quarrel": ["Crossbow Shot", "Attack, Projectile", "A heavy bolt that pushes a monster back. Free to use.", Color(0.95, 0.75, 0.45)],
	"stab": ["Quick Stab", "Attack, Melee", "Very fast stabs at what is right in front of you. Free to use.", Color(0.65, 0.95, 0.65)],
	"wisp": ["Soul Wisp", "Attack, Projectile, Magic", "A little ghost that finds its way to a monster. Free to use.", Color(0.75, 0.55, 1.0)],
}

## Skills that are gone, and what takes their place in old saves.
const OLD_SKILLS := {"rain": "gas", "siege": "velocity", "scatter": "permafrost", "ballista": "canister", "breaker": "perforate", "quake": "cyclone", "fissure": "haemorrhage",
		"lightning": "spark", "frost": "nova", "lance": "flamewall", "spear": "bonestorm", "spirit": "bonecage", "raise": "arsonist"}

## best: so many of the first supports are the most popular ones in Path of Exile 2 (they get a star).
const SKILLS := {
	# --- Sorceress ---
	"fireball": {"name": "Fireball", "color": Color(1.0, 0.5, 0.12), "weapon": "staff", "element": "fire", "role": "area", "form": "shot", "best": 5,
			"tags": "Spell, Projectile, Area, Fire", "about": "A heavy ball of fire. It explodes when it hits, and small firebolts fly out of it.",
			"supports": ["multi", "unleash", "infuse_fire", "arcane", "blast", "considered", "controlled", "focus", "pierce"]},
	"spark": {"name": "Spark", "color": Color(0.66, 0.68, 1.0), "weapon": "staff", "element": "shock", "role": "area", "form": "shot", "best": 5,
			"tags": "Spell, Projectile, Lightning", "about": "Six sparks run wildly over the ground and bounce off walls until they hit something.",
			"supports": ["accelerate", "arcane", "pierce", "lasting", "mastery", "multi", "unleash", "infuse_shock", "expose_shock", "controlled"]},
	"flamewall": {"name": "Flame Wall", "color": Color(1.0, 0.42, 0.12), "weapon": "staff", "element": "fire", "role": "area", "form": "wall", "best": 5,
			"tags": "Spell, Area, Fire, Stays", "about": "A wall of fire across your way. It burns everything inside, and all your projectiles that fly through it deal added fire damage.",
			"supports": ["fortress", "cascade", "lasting", "arcane", "blast", "infuse_fire", "focus"]},
	"comet": {"name": "Comet", "color": Color(0.6, 0.88, 1.0), "weapon": "staff", "element": "cold", "role": "single", "form": "comet", "best": 5,
			"tags": "Spell, Area, Cold", "about": "A huge ball of ice falls where you point. It takes a moment to land and hits very hard.",
			"supports": ["echo", "focus", "penetrate", "considered", "glaciation", "blast", "infuse_cold", "controlled", "cascade", "arcane"]},
	"nova": {"name": "Ice Nova", "color": Color(0.4, 0.8, 1.0), "weapon": "staff", "element": "cold", "role": "area", "form": "ring", "best": 5,
			"tags": "Spell, Area, Cold, Freeze", "about": "A ring of ice around you. It throws monsters back, slows them and freezes them quickly.",
			"supports": ["projection", "unleash", "blast", "glaciation", "arcane", "echo", "infuse_cold", "focus", "bitefrost"]},
	"surge": {"name": "Arcane Surge", "color": Color(0.80, 0.50, 1.0), "weapon": "staff", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff", "about": "Magic overflows: you cast much faster, and every 3rd spell also throws three magic bolts that find their target.", "supports": BUFF},
	"blink": {"name": "Blink", "color": Color(0.65, 0.62, 1.0), "weapon": "staff", "element": "shock", "role": "move", "form": "move",
			"tags": "Spell, Movement, Area, Lightning", "about": "Jump through the air to where you point. Lightning strikes where you were and where you land.", "supports": MOVE},
	# --- Duelist ---
	"cyclone": {"name": "Cyclone", "color": Color(0.85, 0.90, 1.0), "weapon": "sword", "element": "", "role": "area", "form": "area", "best": 5,
			"tags": "Attack, Melee, Area, Hold", "about": "Hold the button: you spin with your sword and cut everything around you, while you walk freely.",
			"supports": ["haste", "blast", "brutality", "close", "pulverize", "bleed", "lifeleech"]},
	"perforate": {"name": "Perforate", "color": Color(0.95, 0.80, 0.65), "weapon": "sword", "element": "", "role": "single", "form": "strike", "best": 5,
			"tags": "Attack, Melee, Area", "about": "Quick thrusts that break spikes out of the ground. Every third one reaches much farther, hits harder and makes monsters bleed.",
			"supports": ["impale", "brutality", "haste", "focus", "close", "bleed", "heft"]},
	"haemorrhage": {"name": "Haemorrhage", "color": Color(0.90, 0.20, 0.25), "weapon": "sword", "element": "", "role": "area", "form": "strike", "best": 5,
			"tags": "Attack, Melee, Area, Bleeding", "about": "Wide cuts that make monsters bleed, twice as much while they move. Every third cut tears the wounds open: all the bleeding at once, and it hurts others too.",
			"supports": ["bleed", "deepcuts", "knockback", "brutality", "swift", "haste", "blast", "lifeleech"]},
	"charged": {"name": "Charged Slash", "color": Color(0.68, 0.72, 1.0), "weapon": "sword", "element": "shock", "role": "area", "form": "strike", "best": 5,
			"tags": "Attack, Melee, Projectile, Lightning, Hold", "about": "Hold to charge the blade. Fully charged it sends out a wide crescent wave that cuts through everything. Let go when the ring flashes gold for 50% more damage.",
			"supports": ["window", "haste", "heavy", "blast", "momentum", "armament", "infuse_shock"]},
	"bloodied": {"name": "Bloodied Blade", "color": Color(0.95, 0.15, 0.20), "weapon": "sword", "element": "", "role": "buff", "form": "buff", "best": 5,
			"tags": "Buff", "about": "Pay 10% of your health: your sword is covered in blood, you hit much harder, and every hit heals you.",
			"supports": ["lifeleech", "lasting", "vitality", "ready", "premeditation"]},
	"cry": {"name": "War Cry", "color": Color(1.0, 0.35, 0.25), "weapon": "sword", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff", "about": "A roar that pushes monsters back. You hit harder, take less damage, and every 3rd melee hit sends out a shockwave.", "supports": BUFF},
	"leap": {"name": "Leap Slam", "color": Color(0.95, 0.70, 0.40), "weapon": "sword", "element": "", "role": "move", "form": "move",
			"tags": "Attack, Movement, Area", "about": "Jump high through the air and crash down where you point.", "supports": MOVE},
	# --- Ranger ---
	"static": {"name": "Lightning Arrow", "color": Color(0.70, 0.66, 1.0), "weapon": "bow", "element": "shock", "role": "area", "form": "shot", "best": 5,
			"tags": "Attack, Projectile, Lightning, Chaining", "about": "A fast arrow of lightning. When it hits, beams jump from there to three more monsters close by. Beams that find no other strike the same one.",
			"supports": ["multi", "armament", "haste", "chain", "infuse_shock", "pierce", "close", "ambush", "supercrit", "heavy", "expose_shock"]},
	"rod": {"name": "Lightning Rod", "color": Color(0.62, 0.72, 1.0), "weapon": "bow", "element": "shock", "role": "area", "form": "rod", "best": 5,
			"tags": "Attack, Area, Lightning, Stays", "about": "An arrow falls from the sky and stays in the ground as a rod. Each time other lightning hits a monster close to it, the rod bursts too.",
			"supports": ["multi", "focus", "blast", "expose_shock", "armament", "infuse_shock", "lasting", "haste", "supercrit"]},
	"gas": {"name": "Gas Arrow", "color": Color(0.62, 0.90, 0.30), "weapon": "bow", "element": "", "role": "area", "form": "area", "best": 5,
			"tags": "Attack, Area, Poison, Stays, Fire", "about": "Leaves a cloud of poison gas that grows. Fire damage, or a burning monster inside, makes the whole cloud explode.",
			"supports": ["multi", "comorbid", "plague", "blast", "corrosion", "lasting", "haste"]},
	"ice": {"name": "Ice Shot", "color": Color(0.58, 0.90, 1.0), "weapon": "bow", "element": "cold", "role": "area", "form": "shot", "best": 5,
			"tags": "Attack, Projectile, Area, Cold, Freeze", "about": "An arrow of ice. Behind the monster it hits, a cone of ice shards breaks out and freezes the others.",
			"supports": ["infuse_cold", "pierce", "glaciation", "haste", "bitefrost", "multi", "armament", "chain", "supercrit", "ambush", "close"]},
	"snipe": {"name": "Snipe", "color": Color(0.95, 1.0, 0.65), "weapon": "bow", "element": "", "role": "single", "form": "shot", "best": 5,
			"tags": "Attack, Projectile, Single target, Hold", "about": "Hold the button to draw the bow, and let go when the ring flashes gold: a certain critical hit, and the arrow explodes. It breaks the ice of a frozen monster in an even bigger explosion.",
			"supports": ["window", "supercrit", "heavy", "close", "ambush", "haste"]},
	"wind": {"name": "Wind Dance", "color": Color(0.55, 0.95, 0.75), "weapon": "bow", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff", "about": "The wind carries you: you run and shoot faster, and every shot has one more arrow.", "supports": ["lasting", "ready"]},
	"vault": {"name": "Frost Vault", "color": Color(0.55, 0.88, 1.0), "weapon": "bow", "element": "cold", "role": "move", "form": "move",
			"tags": "Attack, Movement, Projectile, Cold", "about": "Jump away from where you point, and shoot a fan of ice arrows while you fly.",
			"supports": ["multi", "armament", "infuse_cold", "pierce", "glaciation", "ready"]},
	# --- Mercenary ---
	"grenade": {"name": "Explosive Grenade", "color": Color(1.0, 0.45, 0.15), "weapon": "crossbow", "element": "fire", "role": "area", "form": "area", "best": 5,
			"tags": "Attack, Area, Fire, Grenade", "about": "A grenade that flies to where you point, lies there for a moment and explodes. Other fire sets it off at once.",
			"supports": ["multi", "blast", "infuse_fire", "payload", "fuse", "haste", "armament", "focus"]},
	"canister": {"name": "Gas Grenade", "color": Color(0.60, 0.88, 0.28), "weapon": "crossbow", "element": "", "role": "area", "form": "area", "best": 5,
			"tags": "Attack, Area, Poison, Grenade, Stays, Fire", "about": "Breaks open into a growing cloud of poison gas that slows. Fire damage, or a burning monster inside, makes the whole cloud explode.",
			"supports": ["multi", "blast", "potent", "comorbid", "lasting", "plague", "corrosion", "swift"]},
	"permafrost": {"name": "Permafrost Bolts", "color": Color(0.62, 0.90, 1.0), "weapon": "crossbow", "element": "cold", "role": "area", "form": "shot", "best": 5,
			"tags": "Attack, Projectile, Cold, Freeze", "about": "Eight shards of ice at once, like a shotgun. They freeze whole groups, and the closer you are the more of them hit.",
			"supports": ["glaciation", "infuse_cold", "barrel", "pierce", "haste", "close", "armament", "bitefrost"]},
	"glacial": {"name": "Glacial Bolt", "color": Color(0.50, 0.82, 1.0), "weapon": "crossbow", "element": "cold", "role": "area", "form": "crystals", "best": 5,
			"tags": "Attack, Area, Cold, Stays", "about": "A curved wall of ice crystals grows where you point and holds monsters back. Your own hits break the crystals, and each one bursts.",
			"supports": ["blast", "icicle", "barrel", "penetrate", "focus", "armament", "infuse_cold", "lasting"]},
	"velocity": {"name": "High Velocity Rounds", "color": Color(1.0, 0.85, 0.50), "weapon": "crossbow", "element": "", "role": "single", "form": "shot", "best": 5,
			"tags": "Attack, Projectile, Single target", "about": "One very fast bolt that flies through a whole group. Against fully broken armour it deals more than twice the damage. Crossbow Shot breaks armour.",
			"supports": ["brutality", "heft", "barrel", "impale", "close", "haste", "heavy"]},
	"rounds": {"name": "Explosive Rounds", "color": Color(1.0, 0.60, 0.20), "weapon": "crossbow", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff, Fire", "about": "For a while your bolts explode when they hit.", "supports": BUFF},
	"rocket": {"name": "Rocket Jump", "color": Color(1.0, 0.55, 0.25), "weapon": "crossbow", "element": "fire", "role": "move", "form": "move",
			"tags": "Attack, Movement, Area, Fire", "about": "An explosion at your feet throws you to where you point, and there is another one where you land.", "supports": MOVE},
	# --- Shadow ---
	"viper": {"name": "Viper Strike", "color": Color(0.55, 0.95, 0.35), "weapon": "dagger", "element": "", "role": "single", "form": "strike",
			"tags": "Attack, Melee, Poison, Single target", "about": "A quick stab with a poisoned blade. Many stabs, many poisons.", "supports": ["comorbid", "haste", "plague", "swift", "close", "corrosion", "heavy"]},
	"knives": {"name": "Fan of Knives", "color": Color(0.85, 0.9, 0.95), "weapon": "dagger", "element": "", "role": "area", "form": "shot",
			"tags": "Attack, Projectile", "about": "Throws ten knives in all directions.", "supports": ["multi", "pierce", "haste", "close", "impale", "brutality", "chain"]},
	"flask": {"name": "Poison Flask", "color": Color(0.50, 0.85, 0.25), "weapon": "dagger", "element": "", "role": "area", "form": "area",
			"tags": "Area, Poison", "about": "Throws a flask to where you point. A cloud of poison stays there for a few seconds.", "supports": ["blast", "lasting", "comorbid", "corrosion", "plague", "swift", "multi"]},
	"shade": {"name": "Shadow Form", "color": Color(0.55, 0.45, 0.80), "weapon": "dagger", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff", "about": "You become half a shadow: many hits go right through you, and your own hits are critical more often.", "supports": BUFF},
	"step": {"name": "Shadow Step", "color": Color(0.65, 0.50, 0.95), "weapon": "dagger", "element": "", "role": "move", "form": "move",
			"tags": "Attack, Movement", "about": "Dash through monsters to where you point, and cut everything on the way.",
			"supports": ["ready", "close", "brutality", "momentum", "bleed"]},
	# --- Witch ---
	"drain": {"name": "Essence Drain", "color": Color(0.72, 0.42, 0.95), "weapon": "sceptre", "element": "", "role": "single", "form": "shot", "best": 5,
			"tags": "Spell, Projectile, Chaos, Damage over time", "about": "A slow ball of chaos that eats one monster for four seconds and heals you with it.",
			"supports": ["chain", "swift", "arcane", "controlled", "lasting", "unleash", "chaosfreeze", "multi"]},
	"contagion": {"name": "Contagion", "color": Color(0.50, 0.85, 0.50), "weapon": "sceptre", "element": "", "role": "area", "form": "area", "best": 5,
			"tags": "Spell, Area, Chaos, Damage over time", "about": "Makes monsters sick. When one of them dies, the plague jumps to all others close by, and takes Essence Drain with it.",
			"supports": ["blast", "unleash", "hinder", "chaosfreeze", "arcane", "swift", "lasting"]},
	"bonestorm": {"name": "Bonestorm", "color": Color(0.95, 0.92, 0.80), "weapon": "sceptre", "element": "", "role": "single", "form": "shot", "best": 5,
			"tags": "Spell, Projectile, Hold", "about": "Hold the button: sharp bones gather around you. Let go, and all of them fly. They stay stuck in monsters and hurt again with your next hit.",
			"supports": ["multi", "arcane", "brutality", "impale", "pin", "heft", "pierce", "considered"]},
	"bonecage": {"name": "Bone Cage", "color": Color(0.88, 0.84, 0.72), "weapon": "sceptre", "element": "", "role": "area", "form": "area", "best": 5,
			"tags": "Spell, Area, Pin", "about": "A ring of bone spikes breaks out of the ground where you point, and pins down everything inside.",
			"supports": ["blast", "cascade", "pin", "brutality", "arcane", "heft", "echo", "focus"]},
	"arsonist": {"name": "Skeletal Arsonist", "color": Color(1.0, 0.62, 0.30), "weapon": "sceptre", "element": "fire", "role": "area", "form": "minion", "best": 5,
			"tags": "Spell, Minion, Fire", "about": "Skeletons that throw fire bombs. They stay with you until they fall. When you have the most of them, a new one makes the oldest explode.",
			"supports": ["multi", "haste", "infuse_fire", "feeding", "minionmastery", "meatshield", "instability", "lastgasp", "horde", "elemarmy"]},
	"pact": {"name": "Dark Pact", "color": Color(0.85, 0.30, 0.55), "weapon": "sceptre", "element": "", "role": "buff", "form": "buff",
			"tags": "Buff, Minion", "about": "Your minions become wild: faster, and they hit much harder. You get stronger too.", "supports": BUFF},
	"grave": {"name": "Grave Walk", "color": Color(0.55, 0.75, 0.95), "weapon": "sceptre", "element": "cold", "role": "move", "form": "move",
			"tags": "Spell, Movement, Area, Cold", "about": "Sink into the ground and rise where you point. Your minions come with you, and cold souls burst out.", "supports": MOVE},
}
