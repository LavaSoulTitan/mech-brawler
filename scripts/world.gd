extends RefCounted
## THE RIFT WAR: the world map (the PLAY screen) and the story scenes.
##
## The story: invaders from another dimension, the Hollow Deep, open rifts into our
## world. First their rift energy took over our robots (that is why the robots' eyes
## glow red); after the Lost Temple the rifts open for real and the Riftborn come
## through themselves. The player is a rookie pilot of the Titan Guard.
##   Act 1 Home Front: the 12 stages that exist now (city to jungle temple).
##   Act 2 The Rift Opens: Frostbite Harbour, Ember Isles, Stormreach Skyport.
##   Act 3 Into the Hollow Deep: Abyssal Trench, The Hollow Deep (the Rift Mother).
## Regions with no stages yet are drawn dark on the map with "?" pins (COMING SOON).
##
## The map is MAP_SIZE units (scaled to fit the screen height and panned sideways).
## Each region has: its stages (indices into Stages.STAGES, in map order) and one pin
## position per stage, the colour of its land, where its name goes, and one line of
## story shown when a pin is picked. "soon": how many pins a region not built yet shows.

const MAP_SIZE := Vector2(2320.0, 440.0)

const REGIONS := [
	{"name": "METRO CITY", "act": 1, "stages": [0, 1, 2, 3, 4, 5], "land": "8a8098", "look": "city",
		"pins": [Vector2(110, 330), Vector2(205, 262), Vector2(130, 176), Vector2(250, 112), Vector2(365, 160), Vector2(330, 280)],
		"label": Vector2(60, 400),
		"story": "The robots have gone rogue and their eyes glow red. Take back the city!"},
	{"name": "SUBURBS AND FARMS", "act": 1, "stages": [6, 7], "land": "6fb04f", "look": "farm",
		"pins": [Vector2(455, 345), Vector2(560, 282)], "label": Vector2(420, 420),
		"story": "The robots fall back to the quiet streets and the farms outside the city."},
	{"name": "RUSTY BADLANDS", "act": 1, "stages": [8, 9], "land": "d89050", "look": "desert",
		"pins": [Vector2(640, 190), Vector2(760, 132)], "label": Vector2(600, 64),
		"story": "A strange signal is beaming out from somewhere past the desert."},
	{"name": "JUNGLE RIVER", "act": 1, "stages": [10, 11], "land": "2f8a45", "look": "jungle",
		"pins": [Vector2(870, 220), Vector2(960, 318)], "label": Vector2(830, 410),
		"story": "The signal leads to an old temple, deep in the jungle..."},
	{"name": "FROSTBITE HARBOUR", "act": 2, "stages": [13, 14, 15], "land": "d8eef8", "look": "ice",
		"pins": [Vector2(1150, 120), Vector2(1240, 70), Vector2(1330, 132)], "label": Vector2(1110, 200),
		"story": "A rift has opened under the sea ice. Something HUGE is waking up..."},
	{"name": "EMBER ISLES", "act": 2, "stages": [16, 17, 18], "land": "6a3a30", "look": "volcano",
		"pins": [Vector2(1300, 320), Vector2(1400, 375), Vector2(1490, 300)], "label": Vector2(1290, 252),
		"story": "The rifts have woken the volcanoes. Something with a back full of fire is coming..."},
	{"name": "STORMREACH SKYPORT", "act": 2, "stages": [19, 20, 21], "land": "b8c4dc", "look": "sky",
		"pins": [Vector2(1590, 170), Vector2(1680, 110), Vector2(1770, 180)], "label": Vector2(1560, 56),
		"story": "Flying Riftborn swarm the airship fleet in a giant storm. Something with wings is up there..."},
	{"name": "ABYSSAL TRENCH", "act": 3, "stages": [22, 23, 24], "land": "143a5a", "look": "trench",
		"pins": [Vector2(1860, 330), Vector2(1950, 380), Vector2(2030, 300)], "label": Vector2(1830, 262),
		"story": "The great rift is at the bottom of the ocean. Dive down and find what guards it..."},
	{"name": "THE HOLLOW DEEP", "act": 3, "stages": [25, 26, 27], "land": "4a2a6a", "look": "hollow",
		"pins": [Vector2(2110, 200), Vector2(2190, 118), Vector2(2240, 250)], "label": Vector2(2080, 360),
		"story": "Through the great rift into the invaders' own world. The Rift Mother waits at its heart."},
]

## The secret stage (Stages.SECRET) is off the route, on a hill north of the city.
const SECRET_PIN := Vector2(470, 78)
## The first rift, under the Lost Temple (shows once stage 12 is cleared).
const TEMPLE_RIFT := Vector2(1035, 270)
const TEMPLE_STAGE := 11

## The Riftborn Evolution Chamber (the Evolution Quest, menu.show_evolution), off the route
## beside the first rift that Dreadferno came through. Only for a player who has Dreadferno.
const EVO_PIN := Vector2(1130, 362)


## "locked" (no Dreadferno yet), "open" (the quest can be played) or "evolved" (done).
static func evo_state(data: Dictionary) -> String:
	var owned: Array = data.get("owned", [])
	if "dreadblaze" in owned:
		return "evolved"
	return "open" if "dreadferno" in owned else "locked"

const ACT_NAMES := {1: "ACT 1: HOME FRONT", 2: "ACT 2: THE RIFT OPENS", 3: "ACT 3: INTO THE HOLLOW DEEP"}


## The region a stage is in (-1 if none, like the secret stage).
static func region_of(stage: int) -> int:
	for r in REGIONS.size():
		if stage in REGIONS[r].stages:
			return r
	return -1


## Every stage on the route, in the order the map joins them.
static func route() -> Array:
	var out: Array = []
	for reg in REGIONS:
		out.append_array(reg.stages)
	return out


# ---------------------------------------------------------------- story scenes
## Each scene is a list of pages: the picture (story.gd draws it), who speaks
## ("" = the narrator) and what they say. Shown once per save (Profile.data.story_seen),
## and again from the STORY button on the map. Kept short: the player is a young child.

const SPEAKERS := {
	"vega": ["COMMANDER VEGA", "ffd34a"],
	"bolt": ["BOLT", "5be3ff"],
	"": ["", "ffffff"],
}

const STORY := {
	"intro": [
		{"art": "city_red", "who": "", "text": "Metro City. The robots have gone rogue. Their eyes glow red, and nobody knows why."},
		{"art": "vega", "who": "vega", "text": "Pilot! Welcome to the Titan Guard. Your mech is fuelled up and ready to go."},
		{"art": "bolt", "who": "bolt", "text": "Beep boop! I'm Bolt, your helper drone. I'll keep watch on the radar!"},
		{"art": "mech", "who": "vega", "text": "Clear the robots out of the city. Then follow their trail, and find out who is controlling them."},
	],
	"rift_opens": [
		{"art": "temple_rift", "who": "", "text": "The Stone Idol crumbles... and deep under the temple, something starts to glow."},
		{"art": "rift", "who": "bolt", "text": "Whoa! That's no robot signal. It's a RIFT: a doorway to another world!"},
		{"art": "kaiju", "who": "vega", "text": "Invaders from the Hollow Deep. They were controlling the robots all along, and now they are coming through themselves."},
		{"art": "world", "who": "vega", "text": "Rifts are opening all over the world. Titan Guard, get ready: the Rift War has begun! (New regions are on their way.)"},
		{"art": "kaiju", "who": "bolt", "text": "Wait! Not every Riftborn is bad. A fiery kaiju called DREADFERNO came through the rift to fight on OUR side. Find it in the HANGAR!"},
	],
	"ember": [
		{"art": "kaiju", "who": "vega", "text": "Glacimaw is beaten, and Frostbite Harbour is safe! Great work, pilot."},
		{"art": "rift", "who": "bolt", "text": "Uh oh. My radar says a new rift just opened... inside a VOLCANO! It is getting toasty in here!"},
		{"art": "world", "who": "vega", "text": "The Ember Isles. Watch out for lava, and for the beast the scientists call SCORCHBACK. Titan Guard, move out!"},
	],
	"storm": [
		{"art": "kaiju", "who": "vega", "text": "Scorchback is down and the volcanoes are calming. You are getting good at this, pilot!"},
		{"art": "bolt", "who": "bolt", "text": "Bad news: a huge storm is heading for the Stormreach Skyport. And something in it has WINGS!"},
		{"art": "world", "who": "vega", "text": "Protect the airship fleet. Then find the rift in the eye of the storm, and shut it down!"},
	],
	"trench": [
		{"art": "kaiju", "who": "vega", "text": "Stormwing is beaten! The skies are clear, and every rift on the surface is closing."},
		{"art": "rift", "who": "bolt", "text": "All the rift signals point one way: DOWN. The great rift is at the bottom of the ocean!"},
		{"art": "world", "who": "vega", "text": "Act 3 begins, pilot. Dive into the Abyssal Trench. The way into the Hollow Deep is down there."},
	],
	"hollow": [
		{"art": "rift", "who": "bolt", "text": "Tidefang is beaten, and the great rift is wide open. I can see... another WORLD in there!"},
		{"art": "hollow", "who": "vega", "text": "The Hollow Deep: the invaders' home. Every rift, every Riftborn, comes from the RIFT MOTHER at its heart."},
		{"art": "vega", "who": "vega", "text": "Beat her, and every rift closes for good. This is it, pilot. The whole Titan Guard is behind you!"},
	],
	"ending": [
		{"art": "hollow", "who": "vega", "text": "The Rift Mother is beaten! The Hollow Deep is going quiet..."},
		{"art": "victory", "who": "bolt", "text": "The rifts are closing, all of them! And the robots' eyes are not red any more. They are FRIENDLY again!"},
		{"art": "vega", "who": "vega", "text": "You did it, pilot. You saved the world. From today you are not a rookie: you are a TITAN GUARD HERO."},
		{"art": "mech", "who": "bolt", "text": "THE END... for now! Keep collecting stars, try HARD MODE, and see how far you get in the SURVIVAL ARENA!"},
	],
}
const STORY_ORDER := ["intro", "rift_opens", "ember", "storm", "trench", "hollow", "ending"]
const ABYSS_STAGE := 24   # beating Tidefang (The Abyss) opens the "hollow" scene
const HEART_STAGE := 27   # beating the Rift Mother (Heart of the Hollow) opens the "ending"
const EYE_STAGE := 21   # beating Stormwing (Eye of the Storm) opens the "trench" scene (Act 3)
const CALDERA_STAGE := 18   # beating Scorchback (The Caldera) opens the "storm" scene
const GLACIER_STAGE := 15   # beating Glacimaw (Glacier Rift) opens the "ember" scene


## Is a story scene unlocked for this save? (intro always; the rift after stage 12.)
static func story_open(id: String, data: Dictionary) -> bool:
	match id:
		"rift_opens":
			return TEMPLE_STAGE in data.stages_cleared
		"ember":
			return GLACIER_STAGE in data.stages_cleared
		"storm":
			return CALDERA_STAGE in data.stages_cleared
		"trench":
			return EYE_STAGE in data.stages_cleared
		"hollow":
			return ABYSS_STAGE in data.stages_cleared
		"ending":
			return HEART_STAGE in data.stages_cleared
	return true
