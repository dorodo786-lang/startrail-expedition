extends RefCounted
## Independent numerical table. Public art covers all six regions including the carrot finale.
const DATA := preload("res://data/campaign-stages.json")
const SPECIES := {"light":"slime","standard":"mushroom","charger":"boar","ranged":"moth","armored":"woodling","boss":"elder_treant"}
const CANYON_SPECIES := {"light":"pebble","standard":"canyon_lizard","charger":"cliff_ram","ranged":"wind_hawk","armored":"rock_tortoise","boss":"boulder_king"}
const CRYSTAL_SPECIES := {"light":"crystal_mite","standard":"cave_frog","charger":"tunnel_mole","ranged":"cave_bat","armored":"crystal_beetle","boss":"prism_crab"}
const HIGHLAND_SPECIES := {"light":"gust_sprout","standard":"meadow_hare","charger":"ridge_wolf","ranged":"sky_ray","armored":"moss_bison","boss":"gale_griffin"}
const VOLCANO_SPECIES := {"light":"ember_blob","standard":"ash_gecko","charger":"basalt_jackal","ranged":"cinder_moth","armored":"obsidian_armadillo","boss":"black_dragon"}
const CARROT_SPECIES := {"light":"carrot_sprout","standard":"leaf_blade","charger":"carrot_charger","ranged":"winged_carrot","armored":"carrot_guard","boss":"king_carrot"}
static func entry(index: int) -> Dictionary:
	return DATA.data[index].duplicate(true)
static func lineup(index: int) -> Array:
	var result: Array = []
	var species := CANYON_SPECIES if int(DATA.data[index].region)==2 else SPECIES
	if int(DATA.data[index].region)==3: species = CRYSTAL_SPECIES
	if int(DATA.data[index].region)==4: species = HIGHLAND_SPECIES
	if int(DATA.data[index].region)==5: species = VOLCANO_SPECIES
	if int(DATA.data[index].region)==6: species = CARROT_SPECIES
	for monster in DATA.data[index].monsters:
		result.append(species.get(monster.archetype, "woodling"))
	while result.size() < 8: result.append("")
	return result
