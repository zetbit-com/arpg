# Infinite Path of the Diabolic Exile (Godot 4.8, GDScript)

Small 3D action RPG inspired by Path of Exile 2, Diablo and Torchlight Infinite.
Names, art and story must be original.

## Working rules (from the owner)
- The owner does not write code. They play and say what feels wrong. Use simple words.
- Speed matters most: one small change at a time (minutes), then let them try it.
- The game stays running on their PC. Say when a restart is needed.
- Before saying "done": start the game briefly and check there are no errors. No long tests, packing or installers unless asked.
- If something takes more than about 10 minutes, say so first and suggest a smaller version.
- New requests that arrive during work are included in it.
- Commit after each change that works. NEVER push without the owner saying so. The repo is https://github.com/zetbit-com/arpg (public).

## Plan
First playable version only:
- [x] Arena, fixed camera, WASD, mouse aim, left click attack, practice targets (now replaced by monsters)
- [x] Damage numbers, camera shake
- [x] Monster that chases, attacks, has health and dies
- [x] Health on screen, death; R brings you back in the same map, a bit back from where you died, safe for a moment (owner asked for this)
- [x] Space dodge roll, like Path of Exile 2: rolls where you walk, no cooldown, cancels a swing, cannot be hurt
- [x] Right click fireball, with mana on screen (fireball was Claude's pick; owner may swap it)
- [x] Potions: 1 health, 2 mana. They refill from kills and over time. Shown as a fill level, no number (owner found it distracting)
- [x] Ability bar like Path of Exile 2: slots Left, Middle, Right, Q, E; click a slot to choose its skill
- [x] Gems: raw gems drop, F picks up, G gem menu, C equipment and bag. Fireball with 3 support sockets and 6 supports
- [x] Frost Ring (freeze, slow) and Chain Lightning; Echo and More Leaps supports; sounds
- [x] Random linear map with monster packs that wake when the hero is near, and a portal to a new map
- [x] Basic gear: 8 slots, normal/magic/rare, prefixes and suffixes, worn from the C menu. Next in that system: crafting with a currency
- [x] Crafting with shards (from bosses, chests, monsters, or by breaking rare gear): choose a prefix or suffix place, the stat AND its tier are random; keep old or new when replacing (owner: must work like Torchlight Infinite, no picking the exact stat)
- [x] Game menu (start and Esc) with options and exit
- [x] Events: the Rift, the Blood Circle, the Spectral Cat
- [x] Ten classes with about 60 skills, minions, buffs, movement skills; skill tree zones for all of them
- [x] A red portal to harder maps, +1 to +5
- [x] Skill tree with the Sorceress zone and the shared middle
- [x] Levels 1-60, one skill point each, monsters always at the level of the hero
- [x] Item tiers T7 to T1 and Torchlight-style crafting
- [x] Boss at the end of each map (`scripts/boss.gd`, extends `monster.gd`); the portal opens when it dies; more loot, a gem for certain if none dropped in the map
- [x] Fewer monsters at low levels, more later (`pack_*` tables in `game.cfg`)
- [x] Map shapes (winding, s_curve, zigzag, circle, spiral, horseshoe, rings), turned at random, never a dead end; 2-3 chests; five kinds of monsters (`monster_kinds` in `game.cfg`)
- [x] Magic groups and rare elites with random abilities, like Torchlight Infinite (`monster_ranks`)
- [x] Minimap in the top right (`scripts/minimap.gd`), uncovers where the hero has been
- [x] Comet; supports in tiers T7 to T1, 15 of them, most based on the popular ones of Path of Exile 2 (`supports` in `game.cfg`)
- [x] Graphics, first step: map themes, monster and hero models, spell effects
- [x] Ailments (ignite, chill/freeze, shock), painted skill icons, grass that burns and freezes, weather, torches, better effects
- First version is complete: tune until fighting is fun, then basic items

Later, in this order, ONLY when the owner says so: random-stat loot; inventory and equipment;
more skills and modifiers; levels and small passive tree; more monsters and a boss; random maps;
better graphics and sound.

## What the owner wants in the later steps (do not build before they say so)
- Skills: gem system like Path of Exile 2.
  - Monsters drop raw skill gems. The player turns one into an actual spell and sockets it in a menu opened with G.
  - Monsters also drop raw support gems, used to craft supports. Each spell has some generic supports to choose from.
  - Socketed spells are then put on the ability bar.
- Crafting: simple, like Torchlight Infinite. Spend a currency and roll the stat you want.
  Show every prefix and suffix, the range it can roll, and its chance.
- Items: borrow Torchlight Infinite's system, basic stats only at first, no advanced stats.
- Loot: pick up items from a distance with F.
- Levelling: no campaign. Level up in an endless-monsters mode like Diablo 4's Helltide.
  Levels 1-60 are the main progression (owner lowered it from 100); the endgame starts after 60.
- Multiplayer: "Host" in the menu gives a unique code, "Join" asks for that code. The host is the server. Every player sees only his own loot.
  Characters are saved on each player's own PC, like Valheim (the owner knows this can be cheated and accepts it).
  Step 1 (done): works on one PC and in the home network. All of it is in `scripts/net.gd`: the host runs monsters, every player runs his own hero, spells and loot.
  Step 2: play it, then polish (dying, rewards, difficulty for more players). Step 3: Epic Online Services for the code and the connection
  (free; plugin EOSG has a MultiplayerPeer, so only the part "Connecting" in `net.gd` changes; needs the owner's own Epic developer account and product).
  No friendly fire, ever: spells only look for the group `enemies`, and heroes are never in it.
  Rules for new code: `Net.local_hero` is the own hero, `Net.heroes()` all of them; only the host changes monsters; use `Net.next_map()`, never reload the scene.
  To test on one PC: `play.bat` and `play_second_player.bat` (the second one has its own saves).
- Planned classes by weapon (owner): sword, staff, bow, crossbow, dagger, sceptre.
- Classes : Sorceress (staff), Duelist (sword), Ranger (bow), Mercenary (crossbow), Shadow (dagger), Witch (sceptre). `classes` in `game.cfg`: first weapon, color, small bonus.
  Owner's pattern: every class has at least one skill for a single target, one area, one buff and one movement skill (`role` in `skill_list.gd`). Inspiration is Path of Exile 2, with our own names.
- Events: the first two are inspired by Path of Exile 2's Abyss and Ritual, with our own names and look.
  They drop normal items at first, nothing special.
- Inventory: every item takes exactly one slot.

## Skills and classes like Path of Exile 2 (owner asked for this on 2027-01-01)
- `docs/skills_of_poe2.md` is the owner's list: 45 skills and 90 supports that replace the old ones. One weapon at a time, he tries each one before the next. Names exactly as in the list (this is his exception to "original names"); art and story stay our own.
- The movement skills and buffs we have stay next to the new ones.
- Classes match Path of Exile 2 one to one (10 of them): Sorceress (staff), Witch (sceptre), Shadow (dagger), Duelist (sword), Mercenary (crossbow), Ranger (bow) Warrior (mace), Huntress (spear), Monk (quarterstaff), Druid (talisman).
- All ten are done (2027-01-01). The dagger keeps its own skills, with new supports. Old supports that are gone are in `OLD_SUPPORTS`.
- New keys in the numbers of a skill: `wakes` (shock/slam/strike: rods, pillars and bells in `lightning_rod.gd`), `combo_need`, `payoff`, `marks`, `sky`, `step_in`, `uses_charges`, `pool` (what a skill leaves behind, `hero.make_pool`), `along`, `rehit`, `shape` (bear, wyvern, wolf: `HeroLooks.beast`), forms "flicker" and "tame". The tamed beast is saved in `Skills.beast`.
- How: a skill is an entry in `SKILLS` (`best`: the first so many supports are the five of the list and get a star; after them others that make sense), numbers in `game.cfg`. Old ids go into `OLD_SKILLS`, `Gems._replace_old` also changes supports that no longer fit. Supports: name and color in `SUPPORTS`, numbers in `supports`, effect in `spell_stats`, text in `support_text`, picture in `_draw_support`. Effects on a hit are in `Triggers.strike`.
- Shared systems: stun = the yellow bar (`ailments` "stun", `monster.stun`; physical hits with `stun`, also Pin), `Triggers.add_dot` (fire, poison, bleed, drain, contagion; `burning.gd`), impale, armour break, `Skills.add_rage`, `Skills.charges`, `third` (every third hit in a row), `charge` with `full`/`golden` (hold and let go), `stack` (Bonestorm), `crystal.gd`, `zone.gd` (walls of fire, vines, oil, storm: anything that stays). Other effects on a monster go through `Net.effect`.
- Pictures of new skills and supports are text: `PICTURES` in `icons.gd`, `SUPPORT_PICTURES` in `windows.gd`.
- Start screen like Path of Exile 2 (owner sent a picture): `start_scene.gd` is the character at the camp fire with the city behind, in its own small 3D world. `menu.gd` puts the list of characters and all other pages in the frame on the right. The game menu (Esc) has: Continue, Play together, Options, Check for updates, Exit to character selection, Exit game. No Hideout, Difficulty or New map in it (owner asked); difficulty is at the map device.
- `boss_states.gd`: the same for the boss: what helps him above his bar, what hurts him below it, with tooltips (owner asked for this). Only things that are really true. New debuffs on monsters go in there too.
- `buff_bar.gd`: buffs above the health bar, debuffs (curses of the map) below it, all with tooltips (owner asked for this).
- Bow: `lightning_rod.gd` (group "rods", answers other lightning), gas = `area_hit.gd` with look "gas" (group "gas", `light_up` when fire or a burning monster touches it), Ice Shot `_ice_cone` in `fireball.gd`, Snipe is held and let go (`charge`, `_start_draw` in `hero.gd`).
- Numbers of the real game: the owner has the whole data in `C:\Users\te0m8a8\Data\Personal\poe2\data` (from https://repoe-fork.github.io/poe2/). `tools/poe_facts.py <that folder>` prints texts and numbers for everything on the list. Read a weapon there before building it. Use it as a guide for how things work and for proportions, our damage numbers are our own. Keep the data itself out of git. The owner wants the names of today: Path of Exile 2 has renamed some supports of the list (Scattershot = Multishot, Martial Tempo = Rapid Attacks, Magnified Effect = Magnified Area ...), the script finds them by their id.

- The rest of the skills of the real game (owner asked for this on 2027-01-01): one class after the other, skills that play differently, supports that do something new; spirit skills later as their own step, skills of ascendancies and items not now. Done: Witch (25), Mercenary (26; Charge Regulation comes with the Monk), Ranger (27, Rhoa Mount left out), Huntress (19), Sorceress (26), Warrior (23; Ancestral Warrior Totem comes with the meta skills), Duelist (18), Shadow (27; Scrap Collector left out, Weaver's Trap comes with the meta skills). Monk (16, and Ghost Dance), Druid (18). All classes are done. Next: the spirit and meta skills (Cast on ..., Invocations, Hand of Chayula, Feral Invocation, Ferocious Roar, Pounce, Spell Totem, Blasphemy, Ancestral Warrior Totem, Weaver's Trap).
- Witch: `occult.gd` sits on the own hero: corpses (only she sees them, 20 seconds), curses and withering (metas on the monster), minions that stand up again, buffs that do something every second. `minion.gd` has every kind of minion (`kind` = `look` of the stats). Skills that need a corpse in the real game always do something without one too (no restrictions), and real "persistent" skills are buffs of 30 seconds until there is Spirit.
- Duelist and Shadow: `duel.gd` sits on the own hero: buried blades (rods with look "blade", lightning wakes them), afterimages, floating swords, darkness on monsters (meta "engulfed", bursts when they die, are stunned or frozen), and blocks. Traps are mines (`mine.gd`) with trigger "trap"; Detonate calls `go_off` on them.
- Monk and Druid: `monk.gd` and `druid.gd` sit on the own hero. `monk.gd` also holds the supports that came with them (Crater, Holy Descent, Crescendo, Retaliate ...). A new volcano, tornado or vine field replaces the old one (`_keep` in `druid.gd`). Slams make volcanoes erupt.
- Ids of classes are their names in small letters (sorceress, witch, shadow, duelist, mercenary, ranger, warrior, huntress, monk, druid). Nodes of a class zone in the skill tree are `<class>_<place>`. Keep ids the same as names: when something gets a new name, rename the id too and add the old one to `OLD_SKILLS`, `OLD_SUPPORTS` (`skill_list.gd`) or `OLD_CLASSES` (`save.gd`), so old characters keep working.
- Warrior: `warrior.gd` sits on the own hero. Every skill with `slam` in game.cfg (and every cry, tag "Cry") calls `slammed`: cracks of Earthquake open, lava of Volcanic Fissure bursts (zones with `bang`, group "cracks"), walls of Shield Wall break.
- Sorceress: `sorcery.gd` sits on the own hero. Infusions (buffs `inf_fire`, `inf_cold`, `inf_shock`): some spells leave a remnant (`remnant.gd`) that flies to the hero, others use it up with `take`. The simple case is `infused` in game.cfg. No infusion is ever needed, it only makes a spell stronger.
- Gems that are found go between the gear first (slots below GEAR_SLOTS). "Move to the Gems tab" and "Move all gems" put them in their own tab, and they make room by themselves when gear needs the place. Uncut gems are called "Skill Gem" and "Support Gem", never "Raw" (owner asked for both).
- Ranger and Huntress: `wild.gd` sits on the own hero (marks as meta "mark" on the monster, Barrage, Wind Dancer, Trinity, Plague Bearer, what an arrow leaves behind: `leaves`, ice fragments and caltrops with `scatter`). Never give a new skill the id of an old one in `OLD_SKILLS`, it would be changed back with every start (that happened to Siege Ballista).
- Mercenary: `gunner.gd` sits on the own hero (bolts from the sky, heat, Attrition, Shard Scavenger), `mine.gd` are things that lie and wait (`trigger` "step" or "spark"), `banner.gd` gives buffs to every hero close to it. No bolts to reload (no restrictions): the rapid ones cost little mana. Form "corpse" = the skill is made in `occult.gd` or `gunner.gd`. Ballistas are kinds of `minion.gd` (`TOTEMS`), they count as attacks, not as minions.

## Stats like Path of Exile 2 (owner asked for this on 2027-01-01)
- Strength (2 life), Dexterity (accuracy), Intelligence (2 mana). NEVER any stat or level requirements on gear or skills (owner said it again).
- `stat_texts.gd` has the words of every stat (gear, tree, jewels, buffs). Names are life, not health, in everything the player reads; ids in code stay `health`.
- `gear_stats` in `game.cfg`: prefixes and suffixes with the real names, where they can be (`slots`) and how often (weights from https://poe2db.tw/us/Bows#ModifiersCalc and the pages of the other items; the tables only show in a real browser). Percent numbers, attributes, resistances and skill levels are close to the real ones. Flat numbers (life, mana, added damage, armour, evasion, energy shield), physical damage of weapons and extra damage are smaller, because our heroes and monsters are. `"old": true` = only on items from before.
- New skills need stats that make them stronger, for gear AND tree (owner asked for this). `Gems.increases(tags, element)` adds up all "increased" damage by the tags of the skill: Attack, Spell, Minion, "Damage over time", and its element (fire, cold, shock, chaos, "" = physical).
- Armour pieces have armour, evasion, energy shield or two of them (`defence_...`), mostly of the kind of the class. Armour stops physical hits, resistances the others (75% most), evasion makes all hits miss, energy shield is hit first and comes back after 4 seconds; chaos eats it twice as fast.
- Our own rules: hits of the hero never miss, accuracy gives critical chance instead. Added damage counts for spells too. Left out: spirit, charms, light radius, deflection, stun threshold, shorter ailments on you, stats with two effects.
- Monsters: spitters chaos, bombers fire, casters fire, cold or lightning, bosses their own kind (`BOSSES`). Danger circles have the color of their damage.

## Decisions
- Godot is `C:\bin\godot\Godot_v4.8-stable_win64.exe`. Use only 4.8 syntax. The owner starts the game with `play.bat`.
- All tunable numbers and what they mean are in `config/game.cfg`. Code reads them as `Tuning.name`; `scripts/tuning.gd` only has the variable with its type. A new number needs both, with a `;` comment above it in game.cfg (the tool shows it).
- `config/changes.cfg` has only what the owner changed with the settings tool, and it WINS over game.cfg. Before changing a number, look there: if he changed it, ask or tell him. Commit his file too.
- Settings tool: `scripts/settings_tool.gd`, F2 in the game or `settings.bat` as its own window (the running game takes changes within a second). Only from source, like F1.
- Gem rules, bag, saving and support effects are in `scripts/gems.gd`; the menus are in `scripts/windows.gd`. The game pauses while they are open.
- As in Path of Exile 2: raw skill gems drop with a level and a higher one raises a socketed spell; the same support can be in several spells but not twice in one; supports cost extra mana. Differences the owner asked for: 2 support sockets at the start, up to 5 with orbs. Raw support gems drop with a tier; cutting a better tier of a support a spell already has upgrades it. Not built: attribute requirements.
- Each spell lists the supports it accepts in `SKILLS` in `gems.gd`.
- Damage: the weapon has base damage, every skill deals a percentage of it (`Gear.weapon_damage`). Each skill needs a weapon type (`WEAPONS` in `skills.gd`): spells and Magic Bolt need a staff, the sword swing a sword. The hero starts with a staff.
- Every level gives +8 health and +3% damage (owner asked that levels raise both), besides the skill point.
- Difficulty: easier side while levelling, like Torchlight Infinite, but still a bit of a challenge (`easy_health`, `easy_damage`).
- Map length: aim for about 2-3 minutes while levelling, faster when strong (Torchlight Infinite endgame maps take under a minute for strong heroes).
- Pace: about one level per map (`kills_for_level`). If the number of monsters changes, change it too.
- Balance: `tools/balance.gd` simulates heroes with average drops and prints the monster tables in `game.cfg`. Run it again after changing drops, gear stats, tiers or level growth.
- Tiers by item level (= monster level): T7 from 1, T6 from 10, T5 from 20, T4 from 30, T3 from 40, T2 from 50, T1 only at 60. Never guaranteed.
- One shard is one crafting roll, always. Shards are rare on purpose (about 4 in a map): with more, the owner got too strong.
- Everywhere (bag, equipment, G menu): left click selects, right click uses, wears or takes out. Spell tooltips come from `Skills.describe`.
- The window for making a support has one row for each tier with round icons (`_draw_support`); each support stands in the row of its first tier (`from`), and rows too good for the gem are hidden.
- Look: flat and cartoon-like, simple shapes with a dark outline, no downloaded models (owner likes a simple, 2D-like look).
  `themes.gd` has the colors of each map theme (meadow, beach, snow, cave, autumn, desert, swamp, lava, each with a name shown by `map_title.gd`; the map seed picks one; `sea` = water or lava instead of walls), `scenery.gd` trees and flowers,
  `monster_looks.gd` a model for each kind and the boss, `hero_looks.gd` the ten classes and their weapons, `walk.gd` moves legs, `effects.gd` sparks, trails and marks, `shapes.gd` the shared shapes.
  Tall scenery never stands just south of the path, because the camera looks from there.
- A raw support first shows the G window to pick the spell. If its 3 sockets are full, the new support always goes to the bag and the player decides (owner asked for this).
- Skill gems in the bag can be recycled into a raw support gem (`recycle_tier`), but never the only skill gem, because a hero without one gets the next for certain.
- Ailments (`ailments.gd`, numbers in `game.cfg`): every hit fills a bar compared to the health of the monster, like Path of Exile 2. Fire ignites, cold always slows and freezes when full, lightning shocks (30% more damage taken, owner's number). `take_hit(damage, push, from_other, element, power)`. The host counts, others get flags through `net_numbers`.
- `icons.gd` paints the skill icons (gems, G window, ability bar); a new skill needs a picture there.
- `grass.gd`: tufts with one time stamp each for burning or frost. `Effects.scorch` and `Effects.frost` are what fire and cold do to the ground on each map. Only looks, no damage. Grass lies flat in danger circles so they stay visible.
- `map.gd` draws a small guide picture (trail, walls, land) that the ground and water shaders use. `ambience.gd`: petals, snow, dust and dark screen corners. Glow only on colors brighter than 1.
- Forward+ can be tested in the cloud session with the lavapipe driver (mesa-vulkan-drivers, unpacked without root, `VK_ICD_FILENAMES`); it looks darker than opengl3.
- With a staff: it stands upright in the right hand, and spells start from the stretched left hand (`_raise_hand`, `_hand_spot` in `hero.gd`; owner asked for this).
- Releases: `.github/workflows/release.yml` runs on every push to `main` (owner wants this) or by hand on GitHub, builds Windows with `export_presets.cfg` and makes release `v0.1.<run number>`. Version in the menu: `config/version`, "dev" when started from source.
- Friends clone or download the repo once and start `Start Game.bat`. `launcher.ps1` gets the newest release into `game/` (not in git), checks its SHA-256, and keeps the old version if anything fails. `play.bat` is only for the owner (needs Godot).
- Shaders: random numbers only from the whole-number `dice()`. The usual `fract(sin(...))` broke the ground pattern into squares on the graphics card of the owner, and the test driver did not show it.
- Portal: nobody leaves by accident. F close to it (after loot and chests) means ready; everybody has to press F and stay close (`wants_to_leave`, sent with `net_state`). Walking away cancels.
- Two portals after the boss (owner asked for this): the normal one, and a red one with the numbers 1 to 5 (`challenge_*` in `game.cfg`). The number is `Net.challenge` in the next map: monsters are that many levels above the hero, loot and chests too (so better tiers earlier; above level 60 a higher chance of tier 1), +15% experience for each step. It counts for one map and does not add up. `wants_to_leave` is 1 at the normal and 2 at the red portal.
- Bag: slots 0-39 are for gear, 40-59 for gems (own blue rows). "Recycle ..." marks gear by quality or one by one, a second button confirms; gems and worn items are never part of it (owner asked for this).
- Crafting has "Craft again" (owner asked for this): next to keep old or new it drops the new roll and rolls the same place once more; a crafted stat stays selected, and "Craft the next empty prefix" goes on. Craft buttons are always about the selected place (owner reported this as a bug).
- Item details float next to the bag (`_show_hover`, `_show_pin` in `windows.gd`), they are not part of the bag window: hover shows them, left click keeps them open with buttons, Craft shows the crafting menu inside (owner asked for this).
- "Check for updates" in the menu asks GitHub at any time and offers "Update and restart" (owner asked for this).
- The built game also updates itself (`updater.gd`, started by the menu): asks GitHub at the start, downloads, checks the SHA-256, and a PowerShell script swaps the files after the game has closed. "dev" never updates. An update that failed once is not tried again by itself.
- Added fire, cold and lightning damage (weapon, gloves, ring): one stat for all skills and attacks, never separate ones for spells and attacks (owner decided this). It counts like weapon damage of that element (`_added` in `gems.gd`) and grows with the bonus of its element, of skills or of free attacks. All of one hit is one damage number.
- Items and gems can be dropped (button, or Shift + left click in the bag). Everybody in the group can take them; the host decides who was first (`drop_item`, `take_shared` in `net.gd`). What you dropped yourself is only taken back from very close. Monster and chest loot stays private.
- Legendary items (orange, `Gems.LEGENDARY`): so far the Jeweler's Orbs (`orbs` in `game.cfg`). Skill gems start with 2 sockets; Minor sets 3 (monster level 1-19), Major 4 (20-49), Perfect 5 (from 50). About one in 5 maps (`orb_per_map`, `map_worth` is measured: run a count again when the number of monsters changes).
  An orb is never used up when it would change nothing (owner asked for this). The number of sockets is the size of `supports`; an unsocketed gem has `sockets`. Gems from before keep 3. More legendary items will follow.
- Bosses (`BOSSES` in `boss.gd`): six names, each with a color and an attack of his own (spiral, trail, cage, charge, meteors, thorns), besides strike, circles and orbs. Health is set so that a fight takes about 10-20 seconds.
- `tools/bot.gd` plays whole maps with all classes and prints how long it takes, how long the boss lives and how much damage the hero takes. Use it after balance changes (see its first lines). Normal monsters stay easy, the owner is fine with that.
- Bars and flasks are painted by `hud_bar.gd`. Below `danger_health` the edges of the screen turn red.
- Endgame, the Infinite Path (owner asked for hideout, map device and T): from level 60 the game starts in the hideout (`hideout.gd`, `map_device.gd`, `training_dummy.gd`), below 60 in levelling maps as before.
  `Net.trip` says where the group is (place, depth, curses). The map device (`map_window.gd`) offers 3 maps for each depth (`Net.offer`); depth N = monster level 60+N; each has curses with something bad and something good (`map_curses`, `curses_from` in `game.cfg`, read with `Net.mod` and `Net.more`).
  The boss of the deepest map opens the next depth (`Progress.depth`, saved per character). Only the host opens maps. T opens a portal home anywhere; until another map is opened or the game is closed, the group can always go back into the map, also when the boss is dead (`Net.left_map` remembers what is dead, done and opened, `left_ground` the loot), to the place where it left.
  In test scripts at level 60 `Net.next_map()` goes to the hideout; use `Net._travel` for a map (see `tools/bot.gd`, `DEPTH`).
  Ideas for later: legendary gear, special rewards for each event, points after level 60, choosing how the hideout looks.
- Philosophy of the game, in the owner's words: be easy; no stupid restrictions like stat or level requirements; make the player feel powerful, but give him the option to have a challenge; take things from all games that everyone likes.
- Legendary items (rarity 3) are in `legendaries.gd`: random stats like a rare item plus one power (`gives`, `skills`, `does`, `key`). 14 for everybody, 5 for each class. New ones only need an entry there. Drop chances: `legendary_...` in `game.cfg`.
- Book of Legends (L, `legend_window.gd`): each legendary picked up once is known for all characters (`Gear.known`, legends.cfg); its power can be put on worn gear for `legend_cost` shards. Test characters have a book of their own.
- Star levels (K, `star_window.gd`, `Tuning.stars`): endless levels after 60, one point each (`Progress.stars`).
- Shrines (`shrine.gd`) and some legendaries give GIFTS (end of `legendaries.gd`) through `Triggers.give_gift`. Kill streaks: `streak_...` in `game.cfg`, `hero._count_streak`.
- Shards and orbs fly to the hero by themselves. The Gauntlet (map device) is a map with all six bosses: curse "gauntlet".
- Difficulty (menu, or map device): `Tuning.tiers`, chosen per character (`Progress.tier`), counts from the next map (`Net.trip.tier`, read by `Net.mod`).
- Stash (`stash.gd`): 120 places shared by all characters, opened from the bag anywhere or at the chest in the hideout.
- Big numbers are shown with `Tuning.short` (5k, 1.22M, 3B). Items are dragged with `_can_drag` in `windows.gd`; dropped outside the windows they fall on the ground.
- Saves: always use `Save.store` and `Save.fetch`, never `ConfigFile.save/load` (they keep the version before as .bak, so a crash cannot wipe a character). Check `Gems.has_room` before anything that puts an item into the bag.
- The hideout is open at every level (owner: no reason to lock it). Below 60 the game still starts in a levelling map, T goes home, and the map device offers maps of your level (`_levelling()` in `map_window.gd`, depth 0, +0..+5 levels, first one without a curse). Depths begin at 60.
- Each event has loot that nothing else drops (owner's wish), see `relics.gd`, `relic_*` in `game.cfg`: the Rift gives Void Chisels (one socket for an item, never more than one) and Void Jewels (2 stats, in the socket, can be taken out), the Blood Circle gives Blood Drops (worst stat one tier better, up to T1), the Spectral Cat gives Cat's Eyes (a skill gem one level more, up to 30). `Gear.power_total` counts legendary powers and jewels.
- The bag has tabs (owner's wish): Gear (40 fixed places), Gems (groups by level or tier with filters, like in Path of Exile 2) and Special (tools, orbs, jewels). `Gems.bag` is one array: places 0-39 gear, all others the rest; the last two tabs are only sorted views of it (`_fill_gem_tab`, `_fill_special_tab` in `windows.gd`) and practically never full.
- New things in the bag (`item.new`, only when picked up in the world) have a soft golden glow until the player leaves that tab; other tabs with new things have a dot.
- F1 opens the test page (`debug_window.gd`): test characters, levels, loot, jumping to bosses and events. It only works when started with play.bat, not in a release (`allowed()`). When something new can drop or appear, add a button for it there.
- Dying has no penalty (owner decided this).
- Skill tree (P): `passives.gd` has all nodes and rules, `tree_view.gd` the screen, numbers of special rules are `tree_*` in `game.cfg`. One point per level, 60 at most. Left click takes a node and the way to it, right click gives it back; respec is always free (owner decided).
  Round tree: a middle for everybody and six class zones with the same shape, all in `tree_zones.gd`.
  Search box: a pink circle around every node whose name, numbers or rule has all the words (owner asked for this).
  The owner finds plain damage nodes boring: big nodes should do something (skills that trigger other skills, chain, split, spread, explode).
  Stats of nodes are added in `Gear.total`; rules are asked for with `Passives.has(id)`. Small tree with strong nodes, not huge like Path of Exile 2 (owner wants fun, interesting nodes).
- Events in the maps (`map_event.gd` and `event_rift.gd`, `event_circle.gd`, `event_cat.gd`; numbers `event_*`, `rift_*`, `circle_*`, `cat_*` in `game.cfg`), a random number (1 to 4) in each map, planned in `map.gd`; the path gets longer when they need the room, with about the same number of normal groups (owner asked for this):
  The Rift (owner: like Abyss): a crack opens when a hero comes close, monsters climb out; it can be walked over.
  Blood Circle (like Ritual): F at the altar, a ring closes, three waves; nobody inside can leave.
  Spectral Cat (the owner wanted it instead of the Last Journey, which is gone): F at a big ghost cat, she walks towards the boss for 30 seconds, only while a hero is in her wide light. Every monster that the light touches gets `cat_levels` (1) more levels until it dies (`monster.lift`).
  Each ends with a chest (golden, one more shard). Besides normal items each has its own special loot, see below.
  Their monsters have `event` = number of the event, give less experience and loot. The host runs events, the others follow `news()`.
- Items show an item tier (the best tier they can roll), never an item level. A smaller tier number is better.
- Item comparison: fixed layout, 3 prefix and 3 suffix lines, the same stat on the same line; the second item is the worn one with "(equipped)" after its name.
- Bag: left click selects (then buttons for wear, craft, break), right click uses or wears. Chests open with F and then disappear.
- The camera looks ahead: towards attacking monsters, otherwise towards where the hero walks, so the hero stands on the opposite side of the screen (owner asked for this).
- Drops must stay rare (owner asked to cut them a lot). In January 2027 cut again: about 8 pieces of gear in a map instead of 18, but better ones: no white items from level 10, no stats more than 2 tiers under the best (`worst_tier_below`). `..._per_map` numbers are for all normal monsters together, so more monsters do not mean more loot. Options > "Gear on the ground" hides white or blue gear (`Settings.loot_shown`). All chances are in `game.cfg`.
- Green arrow (bag, and above loot) and "If you wear it: Damage, Toughness" in the item details: `Gear.gain` puts the item on for a moment and compares damage per second of the skills on the bar and how much damage the hero can take. A new stat or support that changes damage should be counted in `Gear._strength`. Numbers: `gain_...` in `game.cfg`.
- After the boss `map_title.gd` shows "Map Complete" with time, monsters and the best streak.
- Options are in `scripts/settings.gd`, the menu in `scripts/menu.gd`.
- Gear rules are in `scripts/gear.gd`, its numbers in `game.cfg`. Cutting a support: first pick the spell, then only fitting supports are shown (owner asked for this).
- The game starts in full screen; F11 switches.
- What a skill sounds like is in `SOUNDS` in `skill_list.gd`.
- Sounds: `Sound.play("name")`, files in `sounds/` (loaded without editor import; the small `.import` files with `importer="keep"` put them into the built game), made by `tools/make_sounds.py`.
- Music (owner asked for chill music): `music.gd` (autoload `Music`) picks and fades the piece: home (menu, hideout), meadow, frost, embers (by map theme, `OF_THEME`), boss. Files in `music/`, written as chords and notes in `tools/make_music.py` (`python3 tools/make_music.py boss` makes one). Volume: options, and `music_volume` in `game.cfg`.
- A new skill: texts in `skill_list.gd`, numbers in `skills` in `game.cfg` (all possible numbers: `EMPTY` in `gems.gd`), a picture in `_picture` in `icons.gd`. Usually no other code: `form` says how it works
  (shot = `fireball.gd`, area/line = `area_hit.gd`, strike, chain, ring, comet, minion = `minion.gd`, move, buff), `_make` in `hero.gd` builds it, also for the copies of other players.
- Every hit of the own hero goes through `Triggers.strike` (`triggers.gd`): critical hits, poison, and rules (`does`) of the skill tree and of buffs that make one skill call another. What a rule makes starts no other rules, except by killing.
  With `skill` in the rule it uses the level and all supports of that gem when it is in a slot, for any weapon (owner asked for this); its own numbers stay smaller than a normal cast.
- `Gear.total(stat)` = gear + skill tree + class bonus + active buffs. "spell" and "cast_speed" count for all skills of all classes; "phys" is damage without an element.
- Buffs and waiting times are in `skills.gd`. Minions belong to a hero, live only on his PC with damage, the others see a copy; monsters attack minions that are clearly closer (`Net.nearest_target`), bosses never.
- A boss always drops a raw skill gem until the hero has 4 skills.
- `scripts/map.gd` makes a new random map every time the scene loads (start, portal, New map in the menu). Monsters are all placed at the start and do not respawn.
- Characters: `scripts/save.gd` keeps the list; every character has a folder with his files. `Save.choose(id)` loads one.
- The save folder is still named ARPG (`custom_user_dir_name` in project.godot), so renaming the game keeps the saved gems.
- Scenes are built in code; `scenes/main.tscn` only holds `scripts/main.gd`.
- Use `preload`, not `class_name`: the game must run without opening the editor first.
- Physics layers: 1 walls, 2 hero, 3 monsters (bit value 4). Things that can be hit are in group `enemies` and have `take_hit(damage, push)`.
- Physics interpolation is on; the camera does its own smoothing.
- A cloud session cannot run the Windows exe. Test a copy outside this folder with the Linux 4.8 build, under xvfb with `--rendering-driver opengl3`.
