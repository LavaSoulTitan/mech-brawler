extends Node2D
## Breakable scenery. One script, several kinds (set `kind` before adding it):
##   crate, barrel, sign       - break in 1 or 2 hits
##   car, vending machine      - take several hits
##   explosive                 - blows up, hurting robots AND your mech nearby
##   wall                      - a cracked wall hiding a secret stash (titanium!)
##   hydrant                   - breaks into a water jet that knocks robots over
##                               and bounces your mech high into the air
## Beyond the city (stages 7-12) there is more to play with:
##   suburbs  fence, bin, mailbox, gnome (lucky!), minivan, bbq (explodes),
##            trampoline (bounce!), sprinkler (water jet), shed (secret stash)
##   country  haybale, woodfence, scarecrow, tractor, trough (water), barn (secret),
##            beehive (breaks into a bee swarm that stings robots)
##   desert   rock (tall, stand on it), cactus (prickles robots that touch it),
##            skull, oildrum (explodes), pot, shrine (secret), geyser (erupts every
##            few seconds: launches mechs, knocks robots down), tumbleweed (rolls up
##            and down the street, bowling robots over)
##   jungle   log, palm (hit it and coconuts fall on robots), mushroom (bounce!),
##            statue, totem (secret)
## Behaviour comes from flags in KINDS: explode, spray, alarm, secret, bounce,
## tough (can't be broken), bees, coconuts, prickly, geyser, roll, lucky.
## Rift War props: iceblock, snowman (lucky), container (secret) in Frostbite Harbour;
## lavavent (a fire geyser, "lava": burns robots), basalt, tiki (lucky), hut (secret) in Ember Isles.
## windvent (an air geyser), tesla (zaps robots near it), cargo, windsock (lucky), lifeboat (secret) in Stormreach.
## seavent (a bubble geyser), anemone (stings robots), coral, clam (lucky), minisub (secret) in the Abyssal Trench.
## riftvent (a rift-light geyser), glowcap (bouncy), crystal, pod (lucky), cocoon (secret) in the Hollow Deep.
## Solid props can be jumped on and stood on (see top_at).
## Like characters: position.x = along the street, position.y = lane.
## Only attacks from the same lane can hit it.

const Cfg = preload("res://scripts/config.gd")
const Debris = preload("res://scripts/debris.gd")

## half_w / half_d = half its width and depth (for bumping into it), height = how tall
## (jump higher than this to pass over it). solid = blocks walking.
## drops: [item kind, chance 0-1, min amount, max amount]
## Parts of a cover picture used for the faces of a box (uv rects, 0-1).
const BOX_ALL := Rect2(0.0, 0.0, 1.0, 1.0)
const BARRIER_END := Rect2(0.0, 0.0, 0.14, 1.0)      # the end of the barrier (its bolted edge)
const BARRIER_TOP := Rect2(0.05, 0.0, 0.9, 0.22)     # its hazard-striped top
const BARRIER_BODY := Rect2(0.15, 0.4, 0.7, 0.3)    # a stretch of its steel face (the top of one running into the screen)
const CONTAINER_TOP := Rect2(0.05, 0.2, 0.62, 0.6)   # a stretch of ribbed wall (no stencil) for its corrugated roof

const KINDS := {
	"crate": {"hp": 2, "half_w": 36.0, "half_d": 14.0, "height": 66.0, "solid": true, "pic": "crate_steel",
		"colors": [Color("a8743a"), Color("7a4f26"), Color("c99a5b")],
		"drops": [["gold", 0.7, 1, 2], ["repair", 0.12, 1, 1], ["energy", 0.12, 1, 1]]},
	"barrel": {"hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 70.0, "solid": true, "pic": "barrel_steel",
		"colors": [Color("3f7a5a"), Color("2c5540"), Color("9aa3ad")],
		"drops": [["gold", 0.6, 1, 2], ["iron", 0.3, 1, 1], ["energy", 0.15, 1, 1]]},
	# ---- industrial props drawn from PixelLab pictures (art/props, tools/pack_props.gd): "pic" is the picture, "sparky" =
	# showers sparks when hit, "shock" = zaps robots close by when it breaks
	"chemdrum": {"hp": 1, "half_w": 24.0, "half_d": 12.0, "height": 70.0, "solid": true, "pic": "barrel_chem",
		"colors": [Color("5a7a2a"), Color("8a5a2a"), Color("5fd04a")],
		"drops": [["iron", 0.9, 1, 2], ["gold", 0.4, 1, 1]]},
	"pallet": {"hp": 3, "half_w": 46.0, "half_d": 16.0, "height": 100.0, "solid": true, "pic": "pallet",
		"colors": [Color("c8a070"), Color("a8804a"), Color("e8b320")],
		"drops": [["gold", 1.0, 3, 5], ["repair", 0.2, 1, 1], ["energy", 0.2, 1, 1]]},
	"tyres": {"hp": 2, "half_w": 26.0, "half_d": 14.0, "height": 80.0, "solid": true, "pic": "tyres",
		"colors": [Color("26262c"), Color("3a3a44"), Color("5a5a66")],
		"drops": [["iron", 0.7, 1, 2], ["gold", 0.4, 1, 2]]},
	"generator": {"hp": 4, "half_w": 88.0, "half_d": 18.0, "height": 90.0, "solid": true, "pic": "generator", "sparky": true,
		"colors": [Color("e8761e"), Color("4a4a54"), Color("ffd23a")],
		"drops": [["energy", 1.0, 1, 1], ["iron", 1.0, 2, 3], ["gold", 0.6, 2, 3]]},
	"transformer": {"hp": 5, "half_w": 44.0, "half_d": 16.0, "height": 140.0, "solid": true, "pic": "transformer", "sparky": true, "shock": true,
		"colors": [Color("a8aeb8"), Color("5a606a"), Color("ffd23a")],
		"drops": [["energy", 1.0, 1, 2], ["gold", 1.0, 3, 4], ["iron", 0.6, 1, 2]]},
	# ---- round 2: city, suburbs, farm and desert props drawn from PixelLab pictures
	"dumpster": {"hp": 3, "half_w": 52.0, "half_d": 16.0, "height": 84.0, "solid": true, "pic": "dumpster",
		"colors": [Color("4a8a4a"), Color("2f5a30"), Color("8a5a2a")],
		"drops": [["gold", 0.9, 2, 3], ["iron", 0.5, 1, 2], ["energy", 0.2, 1, 1]]},
	"dumpster_neon": {"hp": 3, "half_w": 50.0, "half_d": 16.0, "height": 84.0, "solid": true, "pic": "dumpster_neon",
		"colors": [Color("3d6fb5"), Color("ff4fa8"), Color("2a2c36")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.15, 1, 1], ["energy", 0.2, 1, 1]]},
	"phonebooth": {"hp": 2, "half_w": 34.0, "half_d": 12.0, "height": 150.0, "solid": false, "glass": true, "pic": "phonebooth",
		"colors": [Color("5be3ff"), Color("2a2c36"), Color("9fd0ff")],
		"drops": [["gold", 1.0, 3, 5]]},
	"newsbox": {"hp": 1, "half_w": 46.0, "half_d": 10.0, "height": 90.0, "solid": false, "pic": "newsbox",
		"colors": [Color("3d9be0"), Color("f0b020"), Color("e8e8f0")],
		"drops": [["gold", 1.0, 2, 3]]},
	"wheeliebins": {"hp": 2, "half_w": 48.0, "half_d": 14.0, "height": 76.0, "solid": true, "pic": "wheeliebins",
		"colors": [Color("3f7a4a"), Color("3d6fb5"), Color("2c2f36")],
		"drops": [["gold", 0.7, 1, 2], ["iron", 0.4, 1, 1], ["energy", 0.15, 1, 1]]},
	"picnic": {"hp": 4, "half_w": 42.0, "half_d": 18.0, "height": 56.0, "solid": true, "pic": "picnic",
		"colors": [Color("a8743a"), Color("7a4f26"), Color("3d6fb5")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.2, 1, 1]]},
	"churns": {"hp": 2, "half_w": 38.0, "half_d": 12.0, "height": 70.0, "solid": true, "pic": "churns",
		"colors": [Color("e8e8f0"), Color("b8c0c8"), Color("f8f4e8")],
		"drops": [["gold", 0.8, 1, 2], ["iron", 0.3, 1, 1], ["repair", 0.12, 1, 1]]},
	"haywagon": {"hp": 5, "half_w": 78.0, "half_d": 22.0, "height": 76.0, "solid": true, "pic": "haywagon",
		"colors": [Color("e8c860"), Color("c8a040"), Color("8a5a2a")],
		"drops": [["gold", 1.0, 4, 6], ["iron", 0.6, 1, 2], ["energy", 0.3, 1, 1]]},
	"fuelpump": {"hp": 3, "half_w": 30.0, "half_d": 12.0, "height": 130.0, "solid": true, "sparky": true, "pic": "fuelpump",
		"colors": [Color("d6362f"), Color("f2f0e8"), Color("ffd23a")],
		"drops": [["gold", 1.0, 2, 3], ["iron", 0.7, 1, 2], ["energy", 0.3, 1, 1]]},
	"wreck1": {"hp": 6, "half_w": 105.0, "half_d": 26.0, "height": 70.0, "solid": true, "glass": true, "pic": "wreck1",
		"colors": [Color("a8743a"), Color("6a4a2a"), Color("8a8f99")],
		"drops": [["iron", 1.0, 2, 3], ["gold", 1.0, 3, 5], ["titanium", 0.06, 1, 1]]},
	"wreck2": {"hp": 6, "half_w": 112.0, "half_d": 26.0, "height": 70.0, "solid": true, "glass": true, "pic": "wreck2",
		"colors": [Color("3a3a44"), Color("8a4a2a"), Color("6e7682")],
		"drops": [["iron", 1.0, 2, 4], ["gold", 1.0, 3, 5], ["titanium", 0.06, 1, 1]]},
	"wreck3": {"hp": 6, "half_w": 92.0, "half_d": 26.0, "height": 70.0, "solid": true, "glass": true, "pic": "wreck3",
		"colors": [Color("e8761e"), Color("8a3a1a"), Color("b8884a")],
		"drops": [["iron", 1.0, 2, 3], ["gold", 1.0, 3, 5], ["titanium", 0.06, 1, 1]]},
	# ---- round 3: jungle props drawn from PixelLab pictures (urns break like pots, lanterns glow: glow.gd PROP_LIGHT)
	"urn1": {"hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 64.0, "solid": false, "pic": "urn1",
		"colors": [Color("c8704a"), Color("8a2a1a"), Color("2a2018")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.15, 1, 1], ["energy", 0.15, 1, 1]]},
	"urn2": {"hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 64.0, "solid": false, "pic": "urn2",
		"colors": [Color("b8643a"), Color("5a8a3a"), Color("3f6a2a")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.2, 1, 1], ["energy", 0.15, 1, 1]]},
	"urn3": {"hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 64.0, "solid": false, "pic": "urn3",
		"colors": [Color("a8784a"), Color("5a8a3a"), Color("6a5a40")],
		"drops": [["gold", 1.0, 3, 5], ["repair", 0.2, 1, 1], ["energy", 0.2, 1, 1], ["titanium", 0.05, 1, 1]]},
	"lantern1": {"hp": 3, "half_w": 26.0, "half_d": 12.0, "height": 110.0, "solid": true, "pic": "lantern1",
		"colors": [Color("8a9088"), Color("5a6a50"), Color("ffb02a")],
		"drops": [["gold", 1.0, 3, 5], ["energy", 0.3, 1, 1]]},
	"lantern2": {"hp": 3, "half_w": 28.0, "half_d": 12.0, "height": 110.0, "solid": true, "pic": "lantern2",
		"colors": [Color("8a9088"), Color("3f7a3a"), Color("7aff8a")],
		"drops": [["gold", 1.0, 3, 5], ["repair", 0.25, 1, 1]]},
	"lantern3": {"hp": 3, "half_w": 24.0, "half_d": 12.0, "height": 110.0, "solid": true, "pic": "lantern3",
		"colors": [Color("9a8a6a"), Color("5a6a50"), Color("5ab8ff")],
		"drops": [["gold", 1.0, 4, 6], ["energy", 0.3, 1, 1]]},
	# ---- round 4: frost, ember, hollow, skyport and deep-sea props drawn from PixelLab pictures
	"frostfish1": {"hp": 2, "half_w": 32.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "frostfish1",
		"colors": [Color("b8d8f0"), Color("8a5a2a"), Color("e8f4ff")],
		"drops": [["gold", 0.8, 1, 2], ["repair", 0.15, 1, 1], ["energy", 0.12, 1, 1]]},
	"frostfish2": {"hp": 2, "half_w": 32.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "frostfish2",
		"colors": [Color("e8f0f8"), Color("b8d0e8"), Color("9fd0ff")],
		"drops": [["gold", 0.8, 1, 2], ["iron", 0.3, 1, 1], ["repair", 0.15, 1, 1]]},
	"frostfish3": {"hp": 3, "half_w": 40.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "frostfish3",
		"colors": [Color("8ae0ff"), Color("5a3a2a"), Color("e8f8ff")],
		"drops": [["gold", 1.0, 2, 3], ["repair", 0.2, 1, 1]]},
	"icedrum": {"hp": 1, "half_w": 25.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "icedrum",
		"colors": [Color("3a5a8a"), Color("8ac8f0"), Color("e8f8ff")],
		"drops": [["gold", 0.6, 1, 2], ["iron", 0.3, 1, 1], ["energy", 0.15, 1, 1]]},
	"buoy1": {"hp": 2, "half_w": 38.0, "half_d": 10.0, "height": 130.0, "solid": false, "pic": "buoy1",
		"colors": [Color("d6362f"), Color("f2f0e8"), Color("8ac8f0")],
		"drops": [["gold", 1.0, 2, 4], ["energy", 0.3, 1, 1]]},
	"buoy2": {"hp": 2, "half_w": 38.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "buoy2",
		"colors": [Color("f0c020"), Color("8a6a20"), Color("e8f8ff")],
		"drops": [["gold", 0.9, 2, 3], ["iron", 0.3, 1, 1]]},
	"obsidian1": {"hp": 3, "half_w": 39.0, "half_d": 10.0, "height": 130.0, "solid": false, "pic": "obsidian1",
		"colors": [Color("2a2230"), Color("ff7a2a"), Color("5a4a60")],
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.5, 1, 2], ["titanium", 0.06, 1, 1]]},
	"obsidian2": {"hp": 3, "half_w": 39.0, "half_d": 10.0, "height": 130.0, "solid": false, "pic": "obsidian2",
		"colors": [Color("2a2238"), Color("8a3a5a"), Color("ff5a2a")],
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.5, 1, 2], ["titanium", 0.06, 1, 1]]},
	"obsidian3": {"hp": 3, "half_w": 54.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "obsidian3",
		"colors": [Color("3a3640"), Color("ff7a2a"), Color("6a6670")],
		"drops": [["gold", 1.0, 2, 4], ["iron", 0.6, 1, 2]]},
	"brazier1": {"hp": 2, "half_w": 27.0, "half_d": 14.0, "height": 64.0, "solid": true, "pic": "brazier1",
		"colors": [Color("3a3640"), Color("ff8a1a"), Color("6a5a50")],
		"drops": [["gold", 0.9, 2, 3], ["energy", 0.25, 1, 1]]},
	"brazier2": {"hp": 3, "half_w": 21.0, "half_d": 10.0, "height": 110.0, "solid": false, "pic": "brazier2",
		"colors": [Color("5a4a40"), Color("ff5a1a"), Color("ffc040")],
		"drops": [["gold", 1.0, 3, 5], ["energy", 0.3, 1, 1]]},
	"brazier3": {"hp": 2, "half_w": 29.0, "half_d": 14.0, "height": 64.0, "solid": true, "pic": "brazier3",
		"colors": [Color("2c2f36"), Color("ff4a1a"), Color("8a5a3a")],
		"drops": [["gold", 0.9, 2, 3], ["iron", 0.4, 1, 1]]},
	"sporepod1": {"hp": 2, "half_w": 32.0, "half_d": 10.0, "height": 130.0, "solid": false, "pic": "sporepod1",
		"colors": [Color("8a2a8a"), Color("e060e0"), Color("3a1a3a")],
		"drops": [["gold", 0.8, 1, 2], ["energy", 0.5, 1, 1], ["repair", 0.2, 1, 1]]},
	"sporepod2": {"hp": 1, "half_w": 26.0, "half_d": 10.0, "height": 64.0, "solid": false, "pic": "sporepod2",
		"colors": [Color("a040c0"), Color("e8a0ff"), Color("3a2a4a")],
		"drops": [["gold", 0.7, 1, 2], ["energy", 0.4, 1, 1]]},
	"sporepod3": {"hp": 2, "half_w": 20.0, "half_d": 10.0, "height": 130.0, "solid": false, "pic": "sporepod3",
		"colors": [Color("5a3a5a"), Color("a040e0"), Color("e8e8c0")],
		"drops": [["gold", 0.9, 2, 3], ["energy", 0.5, 1, 1], ["repair", 0.2, 1, 1]]},
	"bonepile1": {"hp": 3, "half_w": 50.0, "half_d": 10.0, "height": 70.0, "solid": false, "pic": "bonepile1",
		"colors": [Color("e8dcc0"), Color("b8a888"), Color("a060e0")],
		"drops": [["gold", 1.0, 2, 4], ["titanium", 0.1, 1, 1], ["iron", 0.4, 1, 1]]},
	"bonepile2": {"hp": 2, "half_w": 50.0, "half_d": 10.0, "height": 70.0, "solid": false, "pic": "bonepile2",
		"colors": [Color("f0e8d0"), Color("c8b898"), Color("b070f0")],
		"drops": [["gold", 1.0, 2, 4], ["titanium", 0.1, 1, 1], ["iron", 0.4, 1, 1]]},
	"bonepile3": {"hp": 3, "half_w": 47.0, "half_d": 10.0, "height": 70.0, "solid": false, "pic": "bonepile3",
		"colors": [Color("c8c0b0"), Color("8a8478"), Color("a050c0")],
		"drops": [["gold", 1.0, 3, 5], ["titanium", 0.12, 1, 1], ["iron", 0.4, 1, 1]]},
	"propane1": {"hp": 1, "half_w": 32.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "propane1", "explode": true,
		"colors": [Color("ffcf3a"), Color("2c2f36"), Color("8a929a")],
		"drops": []},
	"propane2": {"hp": 2, "half_w": 63.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "propane2", "sparky": true,
		"colors": [Color("f2f0e8"), Color("ff7a2a"), Color("8a929a")],
		"drops": [["gold", 0.7, 1, 2], ["iron", 0.5, 1, 2], ["energy", 0.3, 1, 1]]},
	"propane3": {"hp": 1, "half_w": 30.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "propane3", "explode": true,
		"colors": [Color("d6362f"), Color("b8884a"), Color("2c2f36")],
		"drops": []},
	"trolley1": {"hp": 3, "half_w": 34.0, "half_d": 14.0, "height": 63.0, "solid": true, "pic": "trolley1",
		"colors": [Color("8a929a"), Color("c8704a"), Color("e04a90")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.15, 1, 1], ["energy", 0.2, 1, 1]]},
	"trolley2": {"hp": 3, "half_w": 41.0, "half_d": 14.0, "height": 63.0, "solid": true, "pic": "trolley2",
		"colors": [Color("8a5a2a"), Color("c89a40"), Color("5a3a20")],
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.4, 1, 1], ["energy", 0.2, 1, 1]]},
	"trolley3": {"hp": 3, "half_w": 45.0, "half_d": 14.0, "height": 63.0, "solid": true, "pic": "trolley3",
		"colors": [Color("e8761e"), Color("a87a4a"), Color("2c2f36")],
		"drops": [["gold", 1.0, 3, 5], ["iron", 0.5, 1, 2], ["energy", 0.2, 1, 1]]},
	"o2rack1": {"hp": 2, "half_w": 25.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "o2rack1", "sparky": true,
		"colors": [Color("3d6fb5"), Color("b8c8d8"), Color("c89a40")],
		"drops": [["repair", 0.7, 1, 1], ["gold", 0.7, 1, 2], ["energy", 0.3, 1, 1]]},
	"o2rack2": {"hp": 2, "half_w": 41.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "o2rack2", "sparky": true,
		"colors": [Color("3f9a3a"), Color("2f5a30"), Color("c89a40")],
		"drops": [["repair", 0.7, 1, 1], ["gold", 0.7, 1, 2], ["energy", 0.3, 1, 1]]},
	"o2rack3": {"hp": 2, "half_w": 29.0, "half_d": 14.0, "height": 70.0, "solid": true, "pic": "o2rack3", "sparky": true,
		"colors": [Color("f0c020"), Color("8a6a20"), Color("5fa08a")],
		"drops": [["repair", 0.8, 1, 1], ["gold", 0.7, 1, 2], ["energy", 0.3, 1, 1]]},
	"pipes1": {"hp": 3, "half_w": 46.0, "half_d": 14.0, "height": 63.0, "solid": true, "pic": "pipes1",
		"colors": [Color("b8643a"), Color("6a3a20"), Color("3f6a4a")],
		"drops": [["iron", 1.0, 2, 3], ["gold", 0.8, 1, 2]]},
	"pipes2": {"hp": 4, "half_w": 51.0, "half_d": 14.0, "height": 63.0, "solid": true, "pic": "pipes2",
		"colors": [Color("3a4a4a"), Color("5a8a5a"), Color("8a9a60")],
		"drops": [["iron", 1.0, 2, 3], ["gold", 0.8, 1, 2]]},
	"pipes3": {"hp": 2, "half_w": 16.0, "half_d": 10.0, "height": 120.0, "solid": false, "pic": "pipes3",
		"colors": [Color("3f7a7a"), Color("8a5a3a"), Color("5fe8c8")],
		"drops": [["iron", 1.0, 1, 2], ["gold", 0.6, 1, 2], ["energy", 0.3, 1, 1]]},
	"sign": {"pic": "sign", "hp": 1, "half_w": 26.0, "half_d": 8.0, "height": 84.0, "solid": false,
		"colors": [Color("e0a63a"), Color("2b2018"), Color("f2f2f2")],
		"drops": [["gold", 0.6, 1, 1]]},
	# the drinks machine: back on 2026-12-18 with a PixelLab picture, at a more realistic size (was 130 tall, 80 wide)
	"vending": {"pic": "vending", "hp": 6, "half_w": 31.0, "half_d": 14.0, "height": 110.0, "solid": true, "glass": true,
		"colors": [Color("c43c4c"), Color("e8e8f0"), Color("5be3ff"), Color("454a54")],
		"drops": [["gold", 1.0, 5, 8], ["repair", 1.0, 1, 1], ["energy", 0.6, 1, 1]]},
	"car": {"pic": "car", "hp": 8, "half_w": 105.0, "half_d": 28.0, "height": 78.0, "solid": true, "alarm": true, "glass": true,
		"colors": [Color("3d6fb5"), Color("2a2c36"), Color("9fd0ff"), Color("c0c4cc")],
		"drops": [["gold", 1.0, 6, 9], ["iron", 1.0, 2, 3], ["titanium", 0.1, 1, 1]]},
	"explosive": {"hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 70.0, "solid": true, "explode": true, "pic": "barrel_explosive",
		"colors": [Color("d6362f"), Color("ffcf3a"), Color("2c2f36")],
		"drops": []},
	"hydrant": {"hp": 2, "half_w": 16.0, "half_d": 10.0, "height": 50.0, "solid": true, "spray": 1150.0,
		"colors": [Color("d6362f"), Color("ffcf3a"), Color("9fd0ff")],
		"drops": [["gold", 0.5, 1, 1]]},
	"wall": {"pic": "wall", "hp": 3, "half_w": 70.0, "half_d": 10.0, "height": 150.0, "solid": true, "secret": true,
		"colors": [Color("8a8f99"), Color("6a6e77"), Color("b0b4bc")],
		"drops": [["gold", 1.0, 10, 10], ["iron", 1.0, 2, 2], ["titanium", 1.0, 1, 1]]},

	# ---- suburbs
	"fence": {"hp": 1, "half_w": 52.0, "half_d": 6.0, "height": 52.0, "solid": false,
		"colors": [Color("f2f0e8"), Color("c8c4b8"), Color("5fae48")],
		"drops": [["gold", 0.5, 1, 1]]},
	"bin": {"pic": "bin", "hp": 2, "half_w": 22.0, "half_d": 14.0, "height": 64.0, "solid": true,
		"colors": [Color("3f7a4a"), Color("2c5534"), Color("c8c4b8"), Color("8a6a4a")],
		"drops": [["gold", 0.6, 1, 2], ["iron", 0.4, 1, 1], ["energy", 0.15, 1, 1]]},
	"mailbox": {"pic": "mailbox", "hp": 1, "half_w": 16.0, "half_d": 8.0, "height": 72.0, "solid": false,
		"colors": [Color("3d6fb5"), Color("f2f0e8"), Color("e04a40")],
		"drops": [["gold", 1.0, 2, 3]]},
	"gnome": {"pic": "gnome", "hp": 1, "half_w": 14.0, "half_d": 8.0, "height": 42.0, "solid": false, "lucky": true,
		"colors": [Color("e04a40"), Color("3d6fb5"), Color("f2f0e8"), Color("ffd0a0")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.2, 1, 1]]},
	"minivan": {"pic": "minivan", "hp": 9, "half_w": 110.0, "half_d": 30.0, "height": 92.0, "solid": true, "alarm": true, "glass": true,
		"colors": [Color("c8c4b8"), Color("2a2c36"), Color("9fd0ff"), Color("8a2a2a")],
		"drops": [["gold", 1.0, 6, 9], ["iron", 1.0, 2, 3], ["titanium", 0.12, 1, 1]]},
	"bbq": {"pic": "bbq", "hp": 1, "half_w": 24.0, "half_d": 12.0, "height": 58.0, "solid": true, "explode": true,
		"colors": [Color("2c2f36"), Color("ff8a1a"), Color("6e7682")],
		"drops": []},
	"trampoline": {"hp": 1, "half_w": 46.0, "half_d": 18.0, "height": 30.0, "solid": true, "tough": true, "bounce": 1500.0,
		"colors": [Color("2a2c36")], "drops": []},
	"sprinkler": {"pic": "sprinkler", "hp": 1, "half_w": 12.0, "half_d": 8.0, "height": 22.0, "solid": false, "spray": 1000.0,
		"colors": [Color("4a8a4a"), Color("9fd0ff")],
		"drops": [["gold", 0.6, 1, 2]]},
	"shed": {"pic": "shed", "hp": 3, "half_w": 70.0, "half_d": 10.0, "height": 140.0, "solid": true, "secret": true,
		"colors": [Color("a87a4a"), Color("7a4f26"), Color("6a4a3a")],
		"drops": [["gold", 1.0, 10, 12], ["iron", 1.0, 2, 3], ["titanium", 1.0, 1, 1]]},

	# ---- country
	"haybale": {"pic": "haybale", "hp": 2, "half_w": 40.0, "half_d": 16.0, "height": 58.0, "solid": true,
		"colors": [Color("e8c860"), Color("c8a040"), Color("fff0a0")],
		"drops": [["gold", 0.6, 1, 2], ["repair", 0.1, 1, 1], ["energy", 0.12, 1, 1]]},
	"woodfence": {"pic": "woodfence", "hp": 1, "half_w": 56.0, "half_d": 6.0, "height": 50.0, "solid": false,
		"colors": [Color("9a6a3a"), Color("6a4a2a")],
		"drops": [["gold", 0.5, 1, 1]]},
	"scarecrow": {"pic": "scarecrow", "hp": 1, "half_w": 24.0, "half_d": 8.0, "height": 110.0, "solid": false,
		"colors": [Color("e8c860"), Color("3d6fb5"), Color("8a5a2a"), Color("c84a3a")],
		"drops": [["gold", 1.0, 2, 3], ["energy", 0.4, 1, 1]]},
	"trough": {"pic": "trough", "hp": 2, "half_w": 50.0, "half_d": 14.0, "height": 40.0, "solid": true, "spray": 1050.0,
		"colors": [Color("8a6a4a"), Color("9fd0ff"), Color("5a4030")],
		"drops": [["gold", 0.6, 1, 2]]},
	"tractor": {"pic": "tractor", "hp": 10, "half_w": 112.0, "half_d": 30.0, "height": 100.0, "solid": true, "alarm": true, "glass": true,
		"colors": [Color("3f9a3a"), Color("ffcf3a"), Color("2a2c36"), Color("9fd0ff")],
		"drops": [["gold", 1.0, 7, 10], ["iron", 1.0, 3, 4], ["titanium", 0.2, 1, 1]]},
	"beehive": {"pic": "beehive", "hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 70.0, "solid": false, "bees": true,
		"colors": [Color("f0c040"), Color("c8902a"), Color("6a4a2a")],
		"drops": [["gold", 1.0, 2, 3], ["repair", 0.3, 1, 1]]},
	"barn": {"pic": "barn", "hp": 3, "half_w": 72.0, "half_d": 10.0, "height": 150.0, "solid": true, "secret": true,
		"colors": [Color("b03a2a"), Color("f2f0e8"), Color("7a2a1a")],
		"drops": [["gold", 1.0, 12, 14], ["iron", 1.0, 2, 3], ["titanium", 1.0, 1, 1]]},

	# ---- desert
	"rock": {"pic": "rock", "hp": 6, "half_w": 58.0, "half_d": 22.0, "height": 104.0, "solid": true,
		"colors": [Color("b8784a"), Color("8a5434"), Color("d89a68")],
		"drops": [["gold", 1.0, 3, 5], ["iron", 1.0, 1, 2], ["titanium", 0.08, 1, 1]]},
	"cactus": {"pic": "cactus", "hp": 2, "half_w": 22.0, "half_d": 10.0, "height": 96.0, "solid": false, "prickly": true,
		"colors": [Color("4a9a4a"), Color("2f6a30"), Color("ffe080")],
		"drops": [["gold", 0.7, 1, 2], ["energy", 0.2, 1, 1]]},
	"skull": {"hp": 1, "half_w": 22.0, "half_d": 8.0, "height": 30.0, "solid": false,
		"colors": [Color("f0e8d0"), Color("c8b898")],
		"drops": [["gold", 1.0, 2, 3], ["titanium", 0.05, 1, 1]]},
	"oildrum": {"pic": "oildrum", "hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 70.0, "solid": true, "explode": true,
		"colors": [Color("8a3a1a"), Color("2c2f36"), Color("ffcf3a")],
		"drops": []},
	"pot": {"hp": 1, "half_w": 18.0, "half_d": 10.0, "height": 46.0, "solid": false,
		"colors": [Color("c8704a"), Color("8a4a2a"), Color("f0d098")],
		"drops": [["gold", 1.0, 2, 4], ["repair", 0.15, 1, 1], ["energy", 0.15, 1, 1]]},
	"geyser": {"pic_dy": 10.0, "pic": "geyser", "hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 16.0, "solid": false, "tough": true, "geyser": 1250.0,
		"colors": [Color("8a6a4a")], "drops": []},
	"tumbleweed": {"hp": 1, "half_w": 24.0, "half_d": 12.0, "height": 44.0, "solid": false, "roll": true,
		"colors": [Color("c8a060"), Color("8a6a3a")],
		"drops": [["gold", 1.0, 2, 3]]},
	"shrine": {"pic": "shrine", "hp": 3, "half_w": 66.0, "half_d": 10.0, "height": 140.0, "solid": true, "secret": true,
		"colors": [Color("d8b080"), Color("a8804a"), Color("f0d8a8")],
		"drops": [["gold", 1.0, 12, 14], ["iron", 1.0, 3, 3], ["titanium", 1.0, 1, 2]]},

	# ---- jungle
	"log": {"pic": "log", "hp": 3, "half_w": 78.0, "half_d": 16.0, "height": 42.0, "solid": true,
		"colors": [Color("7a4f26"), Color("5a3a1a"), Color("c99a5b"), Color("4a8a3a")],
		"drops": [["gold", 1.0, 2, 3], ["iron", 0.3, 1, 1]]},
	"palm": {"pic": "palm", "hp": 4, "half_w": 18.0, "half_d": 10.0, "height": 210.0, "solid": false, "coconuts": true,
		"colors": [Color("8a6a3a"), Color("3f9a3a"), Color("5a3a1a")],
		"drops": [["gold", 1.0, 2, 3], ["repair", 0.3, 1, 1]]},
	"mushroom": {"pic": "mushroom", "hp": 1, "half_w": 42.0, "half_d": 18.0, "height": 52.0, "solid": true, "tough": true, "bounce": 1650.0,
		"colors": [Color("e04a8a")], "drops": []},
	"statue": {"pic": "statue", "hp": 4, "half_w": 30.0, "half_d": 12.0, "height": 120.0, "solid": true,
		"colors": [Color("7a8a6a"), Color("5a6a50"), Color("4a8a3a")],
		"drops": [["gold", 1.0, 4, 6], ["iron", 1.0, 1, 2], ["titanium", 0.15, 1, 1]]},
	"totem": {"pic": "totem", "hp": 3, "half_w": 60.0, "half_d": 10.0, "height": 160.0, "solid": true, "secret": true,
		"colors": [Color("8a9a7a"), Color("5a6a50"), Color("3f8a3a")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 3], ["titanium", 1.0, 2, 2]]},

	# ---- Frostbite Harbour (the Rift War)
	"iceblock": {"pic": "iceblock", "hp": 3, "half_w": 34.0, "half_d": 16.0, "height": 64.0, "solid": true,
		"colors": [Color("bfe8f8"), Color("8ac8e8"), Color("f4fcff")],
		"drops": [["gold", 0.8, 1, 3], ["iron", 0.3, 1, 1], ["energy", 0.15, 1, 1]]},
	"snowman": {"pic": "snowman", "hp": 1, "half_w": 22.0, "half_d": 10.0, "height": 76.0, "solid": false, "lucky": true,
		"colors": [Color("f4f8fc"), Color("e05a30"), Color("2a2e38")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.2, 1, 1]]},
	"container": {"pic": "container", "hp": 3, "half_w": 74.0, "half_d": 10.0, "height": 130.0, "solid": true, "secret": true,
		"colors": [Color("b84a3a"), Color("8a3428"), Color("eef6fc")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 4], ["titanium", 1.0, 2, 2]]},

	# ---- Ember Isles (the Rift War). A lava vent is a geyser of fire: it rumbles, then
	# blasts a jet that launches a mech high (no harm) and sets robots on fire ("lava").
	"lavavent": {"hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 16.0, "solid": false, "tough": true, "geyser": 1250.0,
		"lava": true, "colors": [Color("3a2a2a")], "drops": []},
	"basalt": {"pic": "basalt", "hp": 3, "half_w": 30.0, "half_d": 16.0, "height": 80.0, "solid": true,
		"colors": [Color("4a4044"), Color("2e2628"), Color("ff7a1a")],
		"drops": [["gold", 0.8, 1, 3], ["iron", 0.4, 1, 1], ["titanium", 0.06, 1, 1]]},
	"tiki": {"pic": "tiki", "hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 80.0, "solid": false, "lucky": true,
		"colors": [Color("9a6a3a"), Color("6a4422"), Color("ffd23a")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.2, 1, 1]]},
	"hut": {"pic": "hut", "hp": 3, "half_w": 70.0, "half_d": 10.0, "height": 130.0, "solid": true, "secret": true,
		"colors": [Color("8a6a4a"), Color("5a4028"), Color("d8b060")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 4], ["titanium", 1.0, 2, 2]]},

	# ---- Stormreach Skyport (the Rift War). A wind vent is a geyser of air ("wind");
	# a tesla coil zaps every robot near it, in any lane, every TESLA_TIME seconds.
	"windvent": {"hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 16.0, "solid": false, "tough": true, "geyser": 1400.0,
		"wind": true, "colors": [Color("3a4250")], "drops": []},
	"tesla": {"pic": "tesla", "hp": 1, "half_w": 22.0, "half_d": 12.0, "height": 110.0, "solid": true, "tough": true, "tesla": true,
		"colors": [Color("4a5262"), Color("b87a3a"), Color("8fd8ff")], "drops": []},
	"cargo": {"pic": "cargo", "hp": 3, "half_w": 36.0, "half_d": 16.0, "height": 62.0, "solid": true,
		"colors": [Color("5a6a8a"), Color("3a4660"), Color("f0c040")],
		"drops": [["gold", 0.9, 2, 3], ["iron", 0.5, 1, 2], ["energy", 0.2, 1, 1]]},
	"windsock": {"pic": "windsock", "hp": 1, "half_w": 18.0, "half_d": 8.0, "height": 100.0, "solid": false, "lucky": true,
		"colors": [Color("8a8e98"), Color("ff6a2a"), Color("f4f4f4")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.2, 1, 1]]},
	"lifeboat": {"pic": "lifeboat", "hp": 3, "half_w": 72.0, "half_d": 10.0, "height": 110.0, "solid": true, "secret": true,
		"colors": [Color("e8e0d0"), Color("b84a3a"), Color("5a6270")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 4], ["titanium", 1.0, 2, 2]]},

	# ---- the Abyssal Trench (the Rift War, Act 3). A sea vent is a geyser of hot bubbles
	# ("bubble"); a sea anemone stings robots that touch it ("prickly", like a cactus).
	"seavent": {"pic": "seavent", "hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 16.0, "solid": false, "tough": true, "geyser": 1300.0,
		"bubble": true, "colors": [Color("3a3430")], "drops": []},
	"anemone": {"hp": 2, "half_w": 24.0, "half_d": 10.0, "height": 50.0, "solid": false, "prickly": true,
		"colors": [Color("ff7ad8"), Color("b04a9a"), Color("ffe0f4")],
		"drops": [["gold", 0.7, 1, 2], ["energy", 0.2, 1, 1]]},
	"coral": {"pic": "coral", "hp": 3, "half_w": 34.0, "half_d": 16.0, "height": 66.0, "solid": true,
		"colors": [Color("e0704a"), Color("b0503a"), Color("ffd0a0")],
		"drops": [["gold", 0.9, 1, 3], ["iron", 0.3, 1, 1], ["titanium", 0.06, 1, 1]]},
	"clam": {"pic": "clam", "hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 34.0, "solid": false, "lucky": true,
		"colors": [Color("8a7ab0"), Color("5a4a80"), Color("fff6f0")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.25, 1, 1]]},
	"minisub": {"pic": "minisub", "hp": 3, "half_w": 74.0, "half_d": 10.0, "height": 100.0, "solid": true, "secret": true,
		"colors": [Color("e0b030"), Color("8a6a20"), Color("8fd8ff")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 4], ["titanium", 1.0, 2, 2]]},

	# ---- the Hollow Deep (the Rift War finale). A rift vent is a geyser of rift light
	# ("riftgas"); a glow-cap is a bouncy alien mushroom (like the jungle's).
	"riftvent": {"hp": 1, "half_w": 26.0, "half_d": 12.0, "height": 16.0, "solid": false, "tough": true, "geyser": 1350.0,
		"riftgas": true, "colors": [Color("2a1a34")], "drops": []},
	"glowcap": {"pic": "glowcap", "hp": 1, "half_w": 42.0, "half_d": 18.0, "height": 52.0, "solid": true, "tough": true, "bounce": 1700.0,
		"colors": [Color("7aff9a")], "drops": []},
	"crystal": {"pic": "crystal", "hp": 3, "half_w": 28.0, "half_d": 14.0, "height": 90.0, "solid": true,
		"colors": [Color("b05ae0"), Color("6a2a9a"), Color("f0d0ff")],
		"drops": [["gold", 1.0, 2, 3], ["iron", 0.4, 1, 1], ["titanium", 0.12, 1, 1]]},
	"pod": {"pic": "pod", "hp": 1, "half_w": 20.0, "half_d": 10.0, "height": 50.0, "solid": false, "lucky": true,
		"colors": [Color("4a2a5a"), Color("7aff9a"), Color("f0fff4")],
		"drops": [["gold", 1.0, 4, 6], ["titanium", 0.25, 1, 1]]},
	"cocoon": {"pic": "cocoon", "hp": 3, "half_w": 66.0, "half_d": 10.0, "height": 130.0, "solid": true, "secret": true,
		"colors": [Color("5a3a6a"), Color("3a2246"), Color("c86aff")],
		"drops": [["gold", 1.0, 14, 16], ["iron", 1.0, 3, 4], ["titanium", 1.0, 2, 3]]},

	# ---- PvP arena cover (main.pvp_cover_layout): very tough, nothing inside. "art" = pictures
	# art/pvp_arena/<art>_0..3.png (clean, then more and more wrecked, see _draw_cover).
	# "box": drawn as a 3D box in the arena floor's perspective (_draw_box, user 2026-12-13: "fit with the
	# perspective"), each face a picture or part of one: [art, uv rect]; the roof also says which way it runs.
	# Each comes lying along the street ("x") and running into the screen ("_v", user: vertical variants).
	# TALL COVER (the parent, 2026-12-20, with REAL HEIGHTS: a shot only stops on cover taller than the gun that fired
	# it; "make cover taller logically, so a shipping container can be taller by stacking one on top of another. Simpler
	# barriers like walls, rocks, pillars can just be taller"). Guns are 202 to 252 units up (the Titans 306 to 391), so
	# a tall piece is 266 or more. "tiers": a box stacked that many high (_draw_box; "height" is the whole stack).
	# The pictures ending _tall are made from the old ones by tools/make_tall_cover.py. Some pieces stay LOW on
	# purpose: anything can be fired over them, and a mech that can jump that high can stand on them.
	"pvp_barrier": {"hp": 50, "half_w": 78.0, "half_d": 24.0, "height": 270.0, "tiers": 3, "solid": true, "cover": true, "art": "barrier",
		"box": {"front": ["barrier", BOX_ALL], "side": ["barrier", BARRIER_END], "roof": ["barrier", BARRIER_TOP, "x"]},
		"colors": [Color("6e7480"), Color("4a4e58"), Color("e8b320")],
		"drops": []},
	"pvp_barrier_v": {"hp": 50, "half_w": 40.0, "half_d": 46.0, "height": 270.0, "tiers": 3, "solid": true, "cover": true, "art": "barrier",
		"box": {"front": ["barrier", BARRIER_END], "side": ["barrier", BOX_ALL], "roof": ["barrier", BARRIER_BODY, "y"]},
		"colors": [Color("6e7480"), Color("4a4e58"), Color("e8b320")],
		"drops": []},
	# (a shipping container to scale with the mechs, which have a person inside)
	"pvp_container": {"hp": 80, "half_w": 210.0, "half_d": 30.0, "height": 280.0, "tiers": 2, "solid": true, "cover": true, "art": "container",
		"box": {"front": ["container", BOX_ALL], "side": ["container_end", BOX_ALL], "roof": ["container", CONTAINER_TOP, "x"]},
		"colors": [Color("4e8a86"), Color("2e5450"), Color("e8b320")],
		"drops": []},
	# (one container by itself: LOW, to fire over and to stand on)
	"pvp_container_low": {"hp": 80, "half_w": 210.0, "half_d": 30.0, "height": 140.0, "solid": true, "cover": true, "art": "container",
		"box": {"front": ["container", BOX_ALL], "side": ["container_end", BOX_ALL], "roof": ["container", CONTAINER_TOP, "x"]},
		"colors": [Color("4e8a86"), Color("2e5450"), Color("e8b320")],
		"drops": []},
	"pvp_container_v": {"hp": 80, "half_w": 65.0, "half_d": 105.0, "height": 280.0, "tiers": 2, "solid": true, "cover": true, "art": "container_end",
		"box": {"front": ["container_end", BOX_ALL], "side": ["container", BOX_ALL], "roof": ["container", CONTAINER_TOP, "y"]},
		"colors": [Color("4e8a86"), Color("2e5450"), Color("e8b320")],
		"drops": []},
	"pvp_drums": {"hp": 55, "half_w": 68.0, "half_d": 24.0, "height": 144.0, "solid": true, "cover": true, "art": "drums",
		"colors": [Color("a8304a"), Color("5a1a28"), Color("e8b320")],
		"drops": []},
	"pvp_barrels": {"hp": 55, "half_w": 86.0, "half_d": 24.0, "height": 120.0, "solid": true, "cover": true, "art": "barrels",
		"colors": [Color("c8a030"), Color("6a5a40"), Color("e8b320")],
		"drops": []},
	"pvp_crates": {"hp": 55, "half_w": 58.0, "half_d": 24.0, "height": 266.0, "solid": true, "cover": true, "art": "crates_tall",
		"colors": [Color("a8743a"), Color("5a3a1e"), Color("8a929a")],
		"drops": []},
	# ---- VOLCANIC arena cover (user picks A5, A6; normal damage stages, tools/pack_pvp_arena.gd)
	"pvp_slab": {"hp": 55, "half_w": 56.0, "half_d": 24.0, "height": 272.0, "scale": 2.3, "solid": true, "cover": true, "art": "slab_tall",
		"colors": [Color("2a2630"), Color("14111a"), Color("ff7a1a")],
		"drops": []},
	"pvp_basalt": {"hp": 55, "half_w": 72.0, "half_d": 24.0, "height": 120.0, "solid": true, "cover": true, "art": "basalt",
		"colors": [Color("4a4e5a"), Color("22242c"), Color("ff7a1a")],
		"drops": []},
	# ---- FROST arena cover (user picks C7, C8, 2026-12-19; normal damage stages, no rebar)
	"pvp_fr_pillar": {"hp": 45, "half_w": 38.0, "half_d": 24.0, "height": 310.0, "scale": 2.6, "solid": true, "cover": true, "art": "ice_pillar_tall",
		"colors": [Color("5fd8f0"), Color("1a7a9a"), Color("e8fbff")],
		"drops": []},
	"pvp_fr_rocks": {"hp": 60, "half_w": 100.0, "half_d": 26.0, "height": 130.0, "scale": 2.6, "solid": true, "cover": true, "art": "snow_rocks",
		"colors": [Color("4a4e5a"), Color("e8f0f8"), Color("8a5a3a")],
		"drops": []},
	# ---- CRYSTAL arena cover (user picks B5 to B8): INDESTRUCTIBLE. Shots and blasts stop on it, nothing ever damages it,
	# one picture, no damage stages ("indestructible", Prop.hit).
	"pvp_cr_cluster": {"hp": 999, "half_w": 56.0, "half_d": 24.0, "height": 150.0, "solid": true, "cover": true, "indestructible": true, "art": "crystal_cluster",
		"colors": [Color("b050ff"), Color("501a80"), Color("e0a0ff")], "drops": []},
	"pvp_cr_wall": {"hp": 999, "half_w": 64.0, "half_d": 24.0, "height": 272.0, "solid": true, "cover": true, "indestructible": true, "art": "crystal_wall_tall",
		"colors": [Color("20d8c8"), Color("0a6a66"), Color("a0fff0")], "drops": []},
	"pvp_cr_spire": {"hp": 999, "half_w": 46.0, "half_d": 24.0, "height": 300.0, "scale": 2.0, "solid": true, "cover": true, "indestructible": true, "art": "crystal_spire_tall",
		"colors": [Color("40e8ff"), Color("1a6a8a"), Color("c0ffff")], "drops": []},
	"pvp_cr_small": {"hp": 999, "half_w": 50.0, "half_d": 24.0, "height": 95.0, "solid": true, "cover": true, "indestructible": true, "art": "crystal_small",
		"colors": [Color("40e0d0"), Color("a040c0"), Color("e0ffff")], "drops": []},
}

## What each kind is made of, for its knock and break sounds.
const MATERIAL := {"crate": "wood", "sign": "wood", "barrel": "metal", "car": "metal", "vending": "metal",
	"hydrant": "metal", "explosive": "metal", "wall": "stone",
	"fence": "wood", "bin": "metal", "mailbox": "metal", "gnome": "stone", "minivan": "metal", "bbq": "metal",
	"trampoline": "metal", "sprinkler": "metal", "shed": "wood",
	"haybale": "wood", "woodfence": "wood", "scarecrow": "wood", "trough": "wood", "tractor": "metal",
	"beehive": "wood", "barn": "wood",
	"rock": "stone", "cactus": "wood", "skull": "stone", "oildrum": "metal", "pot": "stone", "geyser": "stone",
	"tumbleweed": "wood", "shrine": "stone",
	"log": "wood", "palm": "wood", "mushroom": "wood", "statue": "stone", "totem": "stone",
	"iceblock": "stone", "snowman": "wood", "container": "metal",
	"lavavent": "stone", "basalt": "stone", "tiki": "wood", "hut": "wood",
	"windvent": "metal", "tesla": "metal", "cargo": "metal", "windsock": "metal", "lifeboat": "wood",
	"seavent": "stone", "anemone": "wood", "coral": "stone", "clam": "stone", "minisub": "metal",
	"riftvent": "stone", "glowcap": "wood", "crystal": "stone", "pod": "wood", "cocoon": "wood",
	"frostfish1": "wood", "frostfish2": "metal", "frostfish3": "stone", "icedrum": "metal", "buoy1": "metal", "buoy2": "metal", "obsidian1": "stone", "obsidian2": "stone", "obsidian3": "stone", "brazier1": "stone", "brazier2": "stone", "brazier3": "stone", "sporepod1": "wood", "sporepod2": "wood", "sporepod3": "wood", "bonepile1": "stone", "bonepile2": "stone", "bonepile3": "stone", "propane1": "metal", "propane2": "metal", "propane3": "metal", "trolley1": "metal", "trolley2": "wood", "trolley3": "metal", "o2rack1": "metal", "o2rack2": "metal", "o2rack3": "metal", "pipes1": "metal", "pipes2": "metal", "pipes3": "metal", 
	"urn1": "stone", "urn2": "stone", "urn3": "stone", "lantern1": "stone", "lantern2": "stone", "lantern3": "stone",
	"dumpster": "metal", "dumpster_neon": "metal", "phonebooth": "metal", "newsbox": "metal", "wheeliebins": "metal", "picnic": "wood",
	"churns": "metal", "haywagon": "wood", "fuelpump": "metal", "wreck1": "metal", "wreck2": "metal", "wreck3": "metal",
	"chemdrum": "metal", "pallet": "wood", "tyres": "metal", "generator": "metal", "transformer": "metal",
	"pvp_barrier": "metal", "pvp_barrier_v": "metal", "pvp_container": "metal", "pvp_container_v": "metal", "pvp_container_low": "metal",
	"pvp_drums": "metal", "pvp_barrels": "metal", "pvp_crates": "wood",
	"pvp_slab": "stone", "pvp_basalt": "stone", "pvp_fr_pillar": "stone", "pvp_fr_rocks": "stone", "pvp_cr_cluster": "stone", "pvp_cr_wall": "stone", "pvp_cr_spire": "stone", "pvp_cr_small": "stone"}

const Shell = preload("res://scripts/shell.gd")
const Bees = preload("res://scripts/bees.gd")

var kind := "crate"
var stats: Dictionary
var hp := 1
var max_hp := 1
var shake := 0.0
var broken := false
var alarm := 0.0           # car alarm time left
var spray := 0.0           # hydrant water jet time left
var spray_tick := 0.0
var water_sound := 0.0     # time until the gushing sound plays again
var squash := 0.0          # trampoline / mushroom springing back after a bounce
var clock := 0.0           # geyser: where it is in its rest / rumble / erupt cycle
var tick := 0.0            # cactus prickles, tumbleweed bumps
var roll_home := 0.0       # tumbleweed: the middle of the stretch it rolls along
var roll_dir := -1.0
var bumped := {}           # tumbleweed: robot id -> time until it can bowl it over again

const SPRAY_TIME := 6.0
const SPRAY_HALF_W := 40.0
const GEYSER_CYCLE := 4.6     # seconds: rest, then RUMBLE (a warning), then ERUPT
const GEYSER_RUMBLE := 2.8
const GEYSER_ERUPT := 3.6
const ROLL_SPEED := 95.0
const ROLL_RANGE := 240.0


func _ready() -> void:
	stats = KINDS[kind]
	max_hp = stats.hp
	hp = max_hp
	add_to_group("props")      # every prop, tough ones too (glow.gd lights the glowing ones)
	if stats.solid:
		add_to_group("solid")
	if not stats.get("tough", false):
		add_to_group("breakable")
	if stats.has("cover"):
		_load_cover()
	roll_home = position.x
	clock = fmod(position.x * 0.0013, 1.0) * GEYSER_CYCLE   # geysers don't all go off together


func _process(delta: float) -> void:
	if shake > 0.0:
		shake = maxf(shake - delta, 0.0)
		queue_redraw()
	if squash > 0.0:
		squash = maxf(squash - delta, 0.0)
		queue_redraw()
	if alarm > 0.0:
		alarm = maxf(alarm - delta, 0.0)
		queue_redraw()
	if spray > 0.0:
		spray = maxf(spray - delta, 0.0)
		water_sound -= delta
		if water_sound <= 0.0 and spray > 1.0:
			water_sound = 2.0
			Audio.play("water")
		_update_spray(delta, stats.get("spray", 1150.0))
		queue_redraw()
	if broken:
		return
	if stats.has("cover"):
		_cover_smoke(delta)
		_cover_see_through(delta)
	if stats.has("geyser"):
		_update_geyser(delta)
	elif stats.has("roll"):
		_update_roll(delta)
	elif stats.has("prickly"):
		_update_prickles(delta)
	elif stats.has("tesla"):
		_update_tesla(delta)


## The broken hydrant's water jet: knocks robots down and launches mechs upward.
func _update_spray(delta: float, launch_speed: float) -> void:
	spray_tick -= delta
	if spray_tick > 0.0:
		return
	spray_tick = 0.15
	for p in get_tree().get_nodes_in_group("players"):
		if absf(p.position.x - position.x) < SPRAY_HALF_W and Cfg.same_lane(p.position.y, position.y) and p.height < 40.0:
			p.launch(launch_speed)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < SPRAY_HALF_W + 10.0 and Cfg.same_lane(e.position.y, position.y) and e.can_be_hit():
			e.take_hit(1, 1.0 if e.position.x >= position.x else -1.0, true)


## A tesla coil: charges up, then every TESLA_TIME seconds zaps every robot within
## TESLA_RANGE (any lane: lightning jumps). Never the mechs.
const TESLA_TIME := 2.6
const TESLA_RANGE := 170.0
var zapped: Array = []      # tesla coil: where its last bolts went (for the picture)
var zap_show := 0.0


func _update_tesla(delta: float) -> void:
	tick -= delta
	zap_show = maxf(zap_show - delta, 0.0)
	queue_redraw()
	if tick > 0.0:
		return
	tick = TESLA_TIME
	zapped.clear()
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(position) < TESLA_RANGE and e.can_be_hit():
			e.take_hit(2, 1.0 if e.position.x >= position.x else -1.0, true)
			zapped.append(e.position - position + Vector2(0.0, -40.0 - e.height))
	if not zapped.is_empty():
		zap_show = 0.25
		Audio.play("zap", 1.1)


## A lava vent's fire jet also sets robots alight (mechs are just thrown up, unhurt).
func _burn_robots() -> void:
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < SPRAY_HALF_W + 10.0 and Cfg.same_lane(e.position.y, position.y) and e.can_be_hit():
			e.burn(3.0)


## A desert geyser: rests, rumbles (steam puffs: a warning), then blasts a jet of
## steam that throws mechs high into the air and knocks robots over.
func _update_geyser(delta: float) -> void:
	var before := clock
	clock = fmod(clock + delta, GEYSER_CYCLE)
	if before < GEYSER_ERUPT and clock >= GEYSER_ERUPT:
		if stats.has("riftgas"):
			Audio.play("plasma", 0.6)
		else:
			Audio.play("inferno" if stats.has("lava") else ("dash" if stats.has("wind") else "water"), 0.7 if not stats.has("bubble") else 0.5)
		var game = get_tree().get_first_node_in_group("game")
		if game != null:
			game.shake(3.0)
	if clock >= GEYSER_ERUPT:
		if stats.has("lava") and spray_tick - delta <= 0.0:
			_burn_robots()
		_update_spray(delta, stats.geyser)
	queue_redraw()


func geyser_erupting() -> bool:
	return stats.has("geyser") and clock >= GEYSER_ERUPT


## A tumbleweed rolls up and down its stretch of street, bowling robots over.
func _update_roll(delta: float) -> void:
	position.x += roll_dir * ROLL_SPEED * delta
	if absf(position.x - roll_home) > ROLL_RANGE:
		roll_dir = -signf(position.x - roll_home)
	for id in bumped.keys():
		bumped[id] -= delta
		if bumped[id] <= 0.0:
			bumped.erase(id)
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < 34.0 and Cfg.same_lane(e.position.y, position.y) \
				and e.can_be_hit() and not bumped.has(e.get_instance_id()) and e.height < 40.0:
			bumped[e.get_instance_id()] = 1.2
			e.take_hit(1, roll_dir, true)
			Audio.play("wood_hit", 1.3)
	queue_redraw()


## A cactus prickles any robot that touches it (never the mechs).
func _update_prickles(delta: float) -> void:
	tick -= delta
	if tick > 0.0:
		return
	tick = 0.5
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < stats.half_w + 22.0 and Cfg.same_lane(e.position.y, position.y) \
				and e.can_be_hit() and e.height < 60.0:
			e.take_shot(1, 1.0 if e.position.x >= position.x else -1.0)


## A mech landed on top of this. Trampolines and mushrooms throw it back up high.
## Returns true if it bounced (then it doesn't get stomped).
func bounce_on(p) -> bool:
	if broken or not stats.has("bounce"):
		return false
	p.launch(stats.bounce)
	squash = 0.25
	Audio.play("jump2", 0.6)
	queue_redraw()
	return true


## Would a mech standing at p, `h` pixels off the ground, bump into this?
func blocks(p: Vector2, h: float) -> bool:
	return h < stats.height and absf(p.x - position.x) < stats.half_w + 26.0 \
		and absf(p.y - position.y) < stats.half_d + 10.0


## How high is the top of this thing, if p is standing over it? -1 if p isn't over it.
## (Mechs can jump up and stand on solid props.)
func top_at(p: Vector2) -> float:
	if broken or not stats.solid:
		return -1.0
	if absf(p.x - position.x) < stats.half_w + 26.0 and absf(p.y - position.y) < stats.half_d + 10.0:
		return stats.height
	return -1.0


## Is this in the same lane, and in front of the attacker's fist?
func in_reach(attacker_pos: Vector2, facing: float, reach: float) -> bool:
	var half_w: float = stats.half_w
	var dx := (position.x - attacker_pos.x) * facing
	var lane_slack := maxf(0.0, stats.half_d - 14.0)
	return absf(position.y - attacker_pos.y) < Cfg.LANE_TOLERANCE + lane_slack \
		and dx > -half_w * 0.5 - 20.0 and dx < half_w + reach - 25.0


func hit(dir: float, damage: int = 1) -> void:
	if broken:
		return
	if stats.get("indestructible", false):   # crystal: stops the hit, takes nothing
		shake = 0.1
		queue_redraw()
		Cfg.sparks(get_parent(), position + Vector2(-dir * stats.half_w, 0.0), stats.height * 0.5, -dir, Color("b0f8ff"), 3)
		Audio.play("stone_hit", 1.6, -8.0)
		return
	hp -= damage
	shake = 0.18
	queue_redraw()
	if stats.has("cover"):
		_cover_hit(dir)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		game.shake(3.0 if hp > 0 else 6.0)
		Cfg.sparks(get_parent(), position + Vector2(-dir * stats.half_w, 0.0), stats.height * 0.5, -dir, Color("fff2a8"), 3)
	if hp > 0:
		Audio.play(MATERIAL[kind] + "_hit")
	if stats.get("sparky", false) and game != null:
		Cfg.sparks(get_parent(), position + Vector2(randf_range(-0.5, 0.5) * stats.half_w, 0.0), stats.height * 0.6, -dir, Color("9fe8ff"), 5)
	if stats.get("alarm", false) and hp > 0:
		if alarm <= 0.0:
			Audio.play("alarm")
		alarm = 4.0   # car alarm! lights flash for a few seconds
	if stats.get("coconuts", false):
		_drop_coconut()
	if hp <= 0:
		_break_apart(dir)


## Shaking a palm tree drops a coconut, aimed at the nearest robot underneath.
func _drop_coconut() -> void:
	var spot := position + Vector2(randf_range(-110.0, 110.0), randf_range(-30.0, 30.0))
	for e in get_tree().get_nodes_in_group("enemies"):
		if absf(e.position.x - position.x) < 200.0 and absf(e.position.y - position.y) < 90.0:
			spot = e.position
			break
	var c = Shell.new()
	c.kind = "coconut"
	c.position = Vector2(spot.x, clampf(spot.y, Cfg.LANE_TOP, Cfg.LANE_BOTTOM))
	c.fall_time = 0.5
	c.drop_from = 200.0
	c.player_damage = 0
	c.enemy_damage = 2
	c.radius = 40.0
	get_parent().add_child.call_deferred(c)


func _break_apart(dir: float) -> void:
	broken = true
	var explodes: bool = stats.get("explode", false)
	if not explodes:   # (the explosion makes the noise)
		Audio.play(MATERIAL[kind] + "_break")
	if stats.get("glass", false):
		Audio.play("glass")
	remove_from_group("solid")
	remove_from_group("breakable")
	var parent := get_parent()
	var half_w: float = stats.half_w
	var height: float = stats.height
	var pieces := 10 + int(half_w / 10.0)
	for i in mini(pieces, Cfg.debris_room(get_tree())):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-half_w, half_w), randf_range(-height, -10.0))
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(dir * randf_range(60.0, 380.0) + randf_range(-120.0, 120.0), randf_range(-620.0, -180.0))
		d.spin = randf_range(-12.0, 12.0)
		d.size = Vector2(randf_range(8.0, 18.0), randf_range(5.0, 10.0))
		d.color = stats.colors.pick_random()
		parent.add_child.call_deferred(d)
	var game = get_tree().get_first_node_in_group("game")
	if game != null:
		if game.has_method("prop_broken"):
			game.prop_broken(self)   # counts towards the stage's challenge
		if stats.get("shock", false):
			_shock_robots()
		if explodes:
			game.explode(position)
		else:
			game.drop_items(position, stats.drops)
		if stats.get("secret", false):
			game.show_message("SECRET STASH!")
		elif stats.get("lucky", false):
			game.show_message("LUCKY GNOME!")
	if stats.get("bees", false):
		var swarm = Bees.new()
		swarm.position = position
		parent.add_child.call_deferred(swarm)
		Audio.play("zap", 1.5)
	if stats.has("spray"):
		spray = SPRAY_TIME   # the stump stays and gushes water for a while
		queue_redraw()
		return
	queue_free()


# ---------------------------------------------------------------- drawing

func _box(rect: Rect2, fill: Color) -> void:
	Cfg.shaded_box(self, rect, fill)


func _draw() -> void:
	var half_w: float = stats.half_w
	draw_colored_polygon(
		Cfg.ellipse_points(Vector2(0.0, 2.0), half_w + 10.0, 10.0 + stats.half_d * 0.3),
		Color(0.0, 0.0, 0.0, 0.3))
	var sx := sin(shake * 90.0) * 3.0 if shake > 0.0 else 0.0
	draw_set_transform(Vector2(sx, 0.0), 0.0, Vector2.ONE)
	if stats.has("pic"):
		if kind == "mushroom" and squash > 0.0:   # squashes under a bounce, like the code drawing did
			var sq := squash / 0.25
			draw_set_transform(Vector2(sx, 0.0), 0.0, Vector2(1.0 + sq * 0.12, 1.0 - sq * 0.18))
		_draw_pic()
		draw_set_transform(Vector2(sx, 0.0), 0.0, Vector2.ONE)
		_draw_pic_fx()
		if hp < max_hp and not broken and not stats.get("secret", false):
			_draw_cracks()
		return
	match kind:
		"crate": _draw_crate()
		"barrel": _draw_barrel(Color("3f7a5a"), false)
		"explosive": _draw_barrel(Color("d6362f"), true)
		"sign": _draw_sign()
		"car": _draw_car()
		"wall": _draw_wall()
		"hydrant": _draw_hydrant()
		"fence": _draw_fence(Color("f2f0e8"), true)
		"woodfence": _draw_fence(Color("9a6a3a"), false)
		"bin": _draw_bin()
		"mailbox": _draw_mailbox()
		"gnome": _draw_gnome()
		"minivan": _draw_minivan()
		"bbq": _draw_bbq()
		"trampoline": _draw_trampoline()
		"sprinkler": _draw_sprinkler()
		"shed", "barn", "shrine", "totem", "container", "hut", "lifeboat", "minisub", "cocoon": _draw_secret()
		"riftvent": _draw_riftvent()
		"glowcap": _draw_glowcap()
		"crystal": _draw_crystal()
		"pod": _draw_pod()
		"seavent": _draw_seavent()
		"anemone": _draw_anemone()
		"coral": _draw_coral()
		"clam": _draw_clam()
		"windvent": _draw_windvent()
		"tesla": _draw_tesla()
		"cargo": _draw_cargo()
		"windsock": _draw_windsock()
		"lavavent": _draw_lavavent()
		"basalt": _draw_basalt()
		"tiki": _draw_tiki()
		"iceblock": _draw_iceblock()
		"snowman": _draw_snowman()
		"haybale": _draw_haybale()
		"scarecrow": _draw_scarecrow()
		"trough": _draw_trough()
		"tractor": _draw_tractor()
		"beehive": _draw_beehive()
		"rock": _draw_rock()
		"cactus": _draw_cactus()
		"skull": _draw_skull()
		"oildrum": _draw_barrel(Color("8a3a1a"), true)
		"pot": _draw_pot()
		"geyser": _draw_geyser()
		"tumbleweed": _draw_tumbleweed()
		"log": _draw_log()
		"palm": _draw_palm()
		"mushroom": _draw_mushroom()
		"statue": _draw_statue()
		"pvp_drums", "pvp_barrels", "pvp_crates", "pvp_slab", "pvp_basalt", "pvp_fr_pillar", "pvp_fr_rocks", "pvp_cr_cluster", "pvp_cr_wall", "pvp_cr_spire", "pvp_cr_small": _draw_cover()
		"pvp_barrier", "pvp_barrier_v", "pvp_container", "pvp_container_v", "pvp_container_low": _draw_box()
	if hp < max_hp and not broken and not stats.get("tough", false) and not stats.has("cover"):
		_draw_cracks()


func _draw_hydrant() -> void:
	if not broken:
		_box(Rect2(-12.0, -40.0, 24.0, 40.0), Color("d6362f"))
		_box(Rect2(-18.0, -30.0, 36.0, 8.0), Color("b02a24"))      # side nozzles
		draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -40.0), 12.0, 10.0, 12), Color("e04a40"))
		_box(Rect2(-4.0, -54.0, 8.0, 6.0), Color("ffcf3a"))
		return
	# broken: a stump and (while it lasts) a big jet of water
	_box(Rect2(-12.0, -14.0, 24.0, 14.0), Color("b02a24"))
	if spray <= 0.0:
		return
	var strength := clampf(spray / 1.0, 0.0, 1.0)     # dies down in the last second
	var top := -260.0 * strength - 20.0
	var t := Time.get_ticks_msec() * 0.001
	draw_rect(Rect2(-14.0, top, 28.0, -14.0 - top), Color(0.55, 0.8, 1.0, 0.55))
	draw_rect(Rect2(-7.0, top, 14.0, -14.0 - top), Color(0.85, 0.95, 1.0, 0.8))
	for i in 10:
		var phase := fmod(t * 1.7 + i * 0.1, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		var p := Vector2(side * (12.0 + phase * 46.0), top + phase * phase * 200.0)
		draw_circle(p, 6.0 - phase * 3.0, Color(0.75, 0.9, 1.0, 0.85 - phase * 0.6))
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 40.0 * strength + 10.0, 9.0, 16), Color(0.5, 0.75, 1.0, 0.35))   # puddle


# ---------------------------------------------------------------- PvP arena cover

## The 4 pictures of a cover block (clean, then 3 stages of damage), loaded in _ready (a
## picture first loaded inside _draw shows as a white box), and the stage it is showing.
var cover_tex: Array = []
var box_tex := {}   # a box's pictures (each its 4 damage stages), by art name
var cover_stage := 0
var smoke_tick := 0.0


func _load_cover() -> void:
	for s in (1 if stats.get("indestructible", false) else 4):
		cover_tex.append(load("res://art/pvp_arena/%s_%d.png" % [stats.art, s]))
	if stats.has("box"):
		for face in stats.box.values():
			if not box_tex.has(face[0]):
				box_tex[face[0]] = []
				for s in 4:
					box_tex[face[0]].append(load("res://art/pvp_arena/%s_%d.png" % [face[0], s]))


## TALL COVER hides a mech that stands behind it (it is taller than they are), so the piece turns see-through
## while a mech is behind its picture: the players can still see where they are, and the cover stops shots just
## the same.
const SEE_THROUGH := 0.45
func _cover_see_through(delta: float) -> void:
	var want := 1.0
	if stats.height > 200.0:
		for m in get_tree().get_nodes_in_group("players"):
			var back: float = position.y - m.position.y     # how far behind the piece the mech stands
			if back > 0.0 and back < stats.height and absf(m.position.x - position.x) < stats.half_w + 40.0 \
					and m.height < stats.height:
				want = SEE_THROUGH
	if modulate.a != want:
		modulate.a = move_toward(modulate.a, want, delta * 4.0)


## Which damage picture: one more stage each time it loses another quarter of its health.
func _cover_stage_now() -> int:
	return clampi(int(4.0 * (1.0 - float(hp) / float(max_hp))), 0, 3)


## A cover block takes a beating: when it gets to the next damage stage, chunks fly off and
## it crunches, so you can tell it is giving way. The last stage smokes (_cover_smoke).
func _cover_hit(dir: float) -> void:
	var s := _cover_stage_now()
	if s <= cover_stage or broken:
		return
	cover_stage = s
	Audio.play("stone_break", 1.2, -4.0)
	var half_w: float = stats.half_w
	for i in mini(6, Cfg.debris_room(get_tree())):
		var d = Debris.new()
		d.position = position + Vector2(randf_range(-half_w, half_w), -stats.height * randf_range(0.6, 1.0))
		d.ground_y = position.y + randf_range(-4.0, 8.0)
		d.velocity = Vector2(dir * randf_range(40.0, 260.0), randf_range(-480.0, -160.0))
		d.spin = randf_range(-12.0, 12.0)
		d.size = Vector2(randf_range(6.0, 12.0), randf_range(4.0, 8.0))
		d.color = stats.colors.pick_random()
		get_parent().add_child.call_deferred(d)


func _cover_smoke(delta: float) -> void:
	if cover_stage < 3:
		return
	smoke_tick -= delta
	if smoke_tick <= 0.0:
		smoke_tick = 0.35
		Cfg.sparks(get_parent(), position + Vector2(randf_range(-stats.half_w, stats.half_w) * 0.6, 0.0), stats.height,
			0.0, Color(0.25, 0.23, 0.24, 0.8), 1)


func _draw_cover() -> void:
	if broken or cover_tex.is_empty():
		return
	var tex: Texture2D = cover_tex[cover_stage]
	var k: float = stats.get("scale", 2.0)
	var sz := tex.get_size() * k
	draw_set_transform(Vector2(-sz.x * 0.5 + (sin(shake * 90.0) * 3.0 if shake > 0.0 else 0.0), -sz.y + 6.0), 0.0, Vector2(k, k))
	draw_texture(tex, Vector2.ZERO)
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _draw_cracks() -> void:
	var half_w: float = stats.half_w
	var height: float = stats.height
	var crack := Color(0.1, 0.05, 0.0, 0.85)
	var damage := 1.0 - float(hp) / float(max_hp)
	draw_polyline(PackedVector2Array([
		Vector2(-half_w * 0.2, -height), Vector2(half_w * 0.05, -height * 0.7),
		Vector2(-half_w * 0.25, -height * 0.45), Vector2(half_w * 0.1, -height * 0.2)]), crack, 3.0)
	if damage > 0.5:
		draw_polyline(PackedVector2Array([
			Vector2(half_w * 0.5, -height * 0.9), Vector2(half_w * 0.3, -height * 0.6),
			Vector2(half_w * 0.6, -height * 0.35)]), crack, 3.0)


func _draw_crate() -> void:
	var w := 36.0
	var h := 66.0
	var wood := Color("b3803f")
	var wood_dark := Color("7a4f26")
	var outline := Color(0.0, 0.0, 0.0, 0.6)
	var face := Rect2(-w, -h, w * 2.0, h)
	draw_rect(face, wood)
	var top := PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w - 8.0, -h - 14.0), Vector2(-w + 8.0, -h - 14.0)])
	draw_colored_polygon(top, wood.lightened(0.2))
	draw_line(Vector2(-w, -h * 0.66), Vector2(w, -h * 0.66), wood_dark, 2.0)
	draw_line(Vector2(-w, -h * 0.33), Vector2(w, -h * 0.33), wood_dark, 2.0)
	draw_line(Vector2(-w + 4.0, -6.0), Vector2(w - 4.0, -h + 6.0), wood_dark, 5.0)
	draw_rect(face, outline, false, 2.0)
	draw_polyline(PackedVector2Array([top[0], top[3], top[2], top[1]]), outline, 2.0)


func _draw_barrel(body: Color, explosive: bool) -> void:
	var w := 22.0
	var h := 70.0
	_box(Rect2(-w, -h, w * 2.0, h), body)
	draw_rect(Rect2(-w + 6.0, -h + 4.0, 8.0, h - 8.0), body.lightened(0.25))   # shine
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -h), w, 7.0, 16), body.lightened(0.15))
	for y in [-h * 0.25, -h * 0.75]:
		draw_rect(Rect2(-w, y - 3.0, w * 2.0, 6.0), Color("2c2f36"))
	if explosive:
		# a yellow warning diamond with a black flame mark
		var c := Vector2(0.0, -h * 0.5)
		var pts := PackedVector2Array([c + Vector2(0, -14), c + Vector2(14, 0), c + Vector2(0, 14), c + Vector2(-14, 0)])
		draw_colored_polygon(pts, Color("ffcf3a"))
		draw_colored_polygon(PackedVector2Array([c + Vector2(0, -8), c + Vector2(5, 5), c + Vector2(-5, 5)]), Color("2c2f36"))
		# blinking light so kids learn it's special
		if int(Time.get_ticks_msec() * 0.003) % 2 == 0:
			draw_circle(Vector2(0.0, -h - 6.0), 4.0, Color("ffef8a"))
		queue_redraw()


func _draw_sign() -> void:
	# a fold-out street sign on a pole
	_box(Rect2(-3.0, -84.0, 6.0, 84.0), Color("2b2018"))
	_box(Rect2(-26.0, -84.0, 52.0, 40.0), Color("e0a63a"))
	draw_colored_polygon(PackedVector2Array([Vector2(-14, -52), Vector2(10, -52), Vector2(10, -58), Vector2(18, -64), Vector2(10, -70), Vector2(10, -76), Vector2(-14, -76)]), Color("2b2018"))
	_box(Rect2(-18.0, -6.0, 36.0, 6.0), Color("454a54"))


func _draw_car() -> void:
	var w := 105.0
	var body := Color("3d6fb5")
	var dark := Color("2a2c36")
	# body, cabin, windows
	_box(Rect2(-w, -56.0, w * 2.0, 38.0), body)
	_box(Rect2(-w * 0.55, -84.0, w * 1.05, 30.0), body.darkened(0.1))
	draw_rect(Rect2(-w * 0.5, -80.0, w * 0.45, 22.0), Color("9fd0ff"))
	draw_rect(Rect2(w * 0.0, -80.0, w * 0.45, 22.0), Color("9fd0ff"))
	draw_rect(Rect2(w - 12.0, -48.0, 12.0, 10.0), Color("ffef8a"))   # headlight
	draw_rect(Rect2(-w, -48.0, 10.0, 10.0), Color("ff4a3a"))         # tail light
	if alarm > 0.0 and int(alarm * 8.0) % 2 == 0:
		# car alarm: lights flash on and off
		draw_circle(Vector2(w - 6.0, -43.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
		draw_circle(Vector2(-w + 5.0, -43.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
	# wheels
	for x in [-w * 0.6, w * 0.6]:
		draw_circle(Vector2(x, -16.0), 18.0, dark)
		draw_circle(Vector2(x, -16.0), 8.0, Color("c0c4cc"))


func _draw_wall() -> void:
	var w := 70.0
	var h := 150.0
	_box(Rect2(-w, -h, w * 2.0, h), Color("8a8f99"))
	# bricks
	var brick := Color(0.0, 0.0, 0.0, 0.25)
	for r in 7:
		var y := -h + 10.0 + r * 20.0
		draw_line(Vector2(-w, y), Vector2(w, y), brick, 2.0)
		var off := 0.0 if r % 2 == 0 else 20.0
		var bx := -w + off
		while bx < w:
			draw_line(Vector2(bx, y), Vector2(bx, y + 20.0), brick, 2.0)
			bx += 40.0
	# a big crack and a sneaky glint of treasure behind it
	draw_polyline(PackedVector2Array([Vector2(-10, -h), Vector2(6, -110), Vector2(-14, -80), Vector2(10, -50), Vector2(-4, 0)]), Color(0.1, 0.1, 0.12), 4.0)
	if int(Time.get_ticks_msec() * 0.002) % 3 == 0:
		draw_circle(Vector2(2.0, -92.0), 3.0, Color("5be3ff"))
	queue_redraw()


# ---------------------------------------------------------------- beyond the city
# Placeholder art like the rest: shaded boxes and simple shapes, so a later art
# pass can swap any of these for sprites without touching the behaviour above.

const INK := Color(0.06, 0.05, 0.1)


## A water jet from a broken sprinkler or trough (same as the hydrant's).
func _draw_jet(base: float, color: Color) -> void:
	if spray <= 0.0:
		return
	var strength := clampf(spray / 1.0, 0.0, 1.0)
	var top := -220.0 * strength - 20.0 + base
	var t := Time.get_ticks_msec() * 0.001
	draw_rect(Rect2(-12.0, top, 24.0, base - top), Color(color.r, color.g, color.b, 0.55))
	draw_rect(Rect2(-6.0, top, 12.0, base - top), Color(0.9, 0.97, 1.0, 0.8))
	for i in 8:
		var phase := fmod(t * 1.7 + i * 0.125, 1.0)
		var side := -1.0 if i % 2 == 0 else 1.0
		draw_circle(Vector2(side * (10.0 + phase * 40.0), top + phase * phase * 180.0), 5.0 - phase * 2.5,
			Color(0.75, 0.9, 1.0, 0.85 - phase * 0.6))
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 36.0 * strength + 10.0, 8.0, 16), Color(0.5, 0.75, 1.0, 0.35))


func _draw_fence(wood: Color, pointy: bool) -> void:
	var w: float = stats.half_w
	_box(Rect2(-w, -36.0, w * 2.0, 6.0), wood.darkened(0.1))
	_box(Rect2(-w, -16.0, w * 2.0, 6.0), wood.darkened(0.1))
	var x := -w
	while x < w - 4.0:
		_box(Rect2(x, -48.0, 12.0, 48.0), wood)
		if pointy:
			draw_colored_polygon(PackedVector2Array([Vector2(x, -48.0), Vector2(x + 6.0, -56.0), Vector2(x + 12.0, -48.0)]), wood)
		x += 18.0


func _draw_bin() -> void:
	_box(Rect2(-20.0, -58.0, 40.0, 58.0), Color("3f7a4a"))
	draw_rect(Rect2(-16.0, -52.0, 4.0, 48.0), Color("5a9a64"))
	_box(Rect2(-23.0, -66.0, 46.0, 10.0), Color("2c5534"))
	draw_circle(Vector2(-14.0, -2.0), 6.0, INK)
	draw_circle(Vector2(14.0, -2.0), 6.0, INK)


func _draw_mailbox() -> void:
	_box(Rect2(-3.0, -46.0, 6.0, 46.0), Color("6a4a3a"))
	_box(Rect2(-16.0, -70.0, 32.0, 26.0), Color("3d6fb5"))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -70.0), 16.0, 8.0, 12), Color("4f80c8"))
	_box(Rect2(14.0, -72.0, 4.0, 16.0), Color("e04a40"))
	_box(Rect2(-10.0, -62.0, 14.0, 4.0), Color("f2f0e8"))


func _draw_gnome() -> void:
	_box(Rect2(-11.0, -22.0, 22.0, 22.0), Color("3d6fb5"))       # coat
	draw_circle(Vector2(0.0, -26.0), 8.0, Color("ffd0a0"))        # face
	draw_colored_polygon(PackedVector2Array([Vector2(-8, -18), Vector2(8, -18), Vector2(0, -6)]), Color("f2f0e8"))   # beard
	draw_colored_polygon(PackedVector2Array([Vector2(-10, -30), Vector2(10, -30), Vector2(2, -46)]), Color("e04a40"))   # hat
	if int(Time.get_ticks_msec() * 0.002) % 4 == 0:
		draw_circle(Vector2(6.0, -40.0), 2.0, Color("fff0a0"))   # a lucky twinkle
	queue_redraw()


func _draw_minivan() -> void:
	var w := 110.0
	var body := Color("c8c4b8")
	_box(Rect2(-w, -70.0, w * 2.0, 52.0), body)
	_box(Rect2(-w + 6.0, -92.0, w * 1.6, 26.0), body.darkened(0.05))
	for i in 3:
		draw_rect(Rect2(-w + 14.0 + i * 58.0, -88.0, 48.0, 20.0), Color("9fd0ff"))
	draw_rect(Rect2(-w, -44.0, w * 2.0, 6.0), Color("8a2a2a"))   # stripe
	draw_rect(Rect2(w - 12.0, -60.0, 12.0, 10.0), Color("ffef8a"))
	draw_rect(Rect2(-w, -60.0, 10.0, 10.0), Color("ff4a3a"))
	if alarm > 0.0 and int(alarm * 8.0) % 2 == 0:
		draw_circle(Vector2(w - 6.0, -55.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
		draw_circle(Vector2(-w + 5.0, -55.0), 16.0, Color(1.0, 0.75, 0.2, 0.6))
	for x in [-w * 0.62, w * 0.62]:
		draw_circle(Vector2(x, -16.0), 18.0, Color("2a2c36"))
		draw_circle(Vector2(x, -16.0), 8.0, Color("c0c4cc"))


func _draw_bbq() -> void:
	for x in [-16.0, 14.0]:
		draw_line(Vector2(x, 0.0), Vector2(x * 0.5, -30.0), INK, 3.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -34.0), 24.0, 14.0, 16), Color("2c2f36"))
	draw_rect(Rect2(-24.0, -48.0, 48.0, 14.0), Color("2c2f36"))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -48.0), 24.0, 6.0, 16), Color("ff8a1a"))   # hot coals
	var t := Time.get_ticks_msec() * 0.004
	for i in 3:
		var y := -54.0 - fmod(t * 10.0 + i * 12.0, 30.0)
		draw_circle(Vector2(-10.0 + i * 10.0 + sin(t + i) * 3.0, y), 3.0, Color(0.8, 0.8, 0.8, 0.4))   # smoke
	if int(Time.get_ticks_msec() * 0.003) % 2 == 0:
		draw_circle(Vector2(18.0, -58.0), 4.0, Color("ffef8a"))   # blinking: it can blow up!
	queue_redraw()


func _draw_trampoline() -> void:
	var s := squash / 0.25
	var dip := 10.0 * s
	for x in [-40.0, -14.0, 14.0, 40.0]:
		draw_line(Vector2(x, 0.0), Vector2(x * 0.95, -24.0), INK, 4.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -26.0), 50.0, 14.0, 20), Color("3d6fb5"))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -26.0 + dip), 42.0, 10.0, 20), Color("1e2238"))
	draw_colored_polygon(Cfg.ellipse_points(Vector2(-10.0, -28.0 + dip), 14.0, 3.0, 10), Color(1, 1, 1, 0.2))


func _draw_sprinkler() -> void:
	if not broken and not stats.has("pic"):
		_box(Rect2(-6.0, -16.0, 12.0, 16.0), Color("4a8a4a"))
		_box(Rect2(-12.0, -22.0, 24.0, 6.0), Color("9aa3ad"))
		return
	_box(Rect2(-6.0, -6.0, 12.0, 6.0), Color("4a8a4a"))
	_draw_jet(-6.0, Color(0.55, 0.8, 1.0))


## The stage's secret stash, dressed for its biome: a garden shed, a barn door,
## a desert shrine or a jungle totem. Break it open for titanium.
func _draw_secret() -> void:
	var w: float = stats.half_w
	var h: float = stats.height
	var c: Array = stats.colors
	match kind:
		"shed":
			_box(Rect2(-w, -h + 30.0, w * 2.0, h - 30.0), c[0])
			draw_colored_polygon(PackedVector2Array([Vector2(-w - 8, -h + 30), Vector2(w + 8, -h + 30), Vector2(0, -h - 6)]), c[2])
			for i in 8:
				draw_line(Vector2(-w + 9.0 + i * 18.0, -h + 32.0), Vector2(-w + 9.0 + i * 18.0, 0.0), c[1], 2.0)
			_box(Rect2(-20.0, -70.0, 40.0, 70.0), c[1])
		"barn":
			_box(Rect2(-w, -h, w * 2.0, h), c[0])
			_box(Rect2(-w + 20.0, -100.0, w * 2.0 - 40.0, 100.0), c[2])
			draw_line(Vector2(-w + 20.0, -100.0), Vector2(w - 20.0, 0.0), c[1], 6.0)
			draw_line(Vector2(w - 20.0, -100.0), Vector2(-w + 20.0, 0.0), c[1], 6.0)
			draw_rect(Rect2(-w + 20.0, -100.0, w * 2.0 - 40.0, 100.0), c[1], false, 5.0)
		"shrine":
			_box(Rect2(-w, -30.0, w * 2.0, 30.0), c[1])
			_box(Rect2(-w + 10.0, -h, w * 2.0 - 20.0, h - 30.0), c[0])
			_box(Rect2(-w - 4.0, -h - 10.0, w * 2.0 + 8.0, 16.0), c[2])
			draw_colored_polygon(PackedVector2Array([Vector2(-22, -30), Vector2(22, -30), Vector2(22, -90), Vector2(0, -108), Vector2(-22, -90)]), Color("3a2a1a"))
		"cocoon":   # a huge alien cocoon stuck to the ground, glowing inside
			var shell := Cfg.ellipse_points(Vector2(0, -h * 0.5), w * 0.8, h * 0.52, 20)
			draw_colored_polygon(shell, c[0])
			var se := shell.duplicate()
			se.append(shell[0])
			draw_polyline(se, INK, 3.0)
			for i in 5:
				draw_line(Vector2(-w * 0.7, -h * 0.2 - i * 18.0), Vector2(w * 0.7, -h * 0.3 - i * 16.0), c[1], 3.0)
			draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -h * 0.5), 14.0, 30.0, 12), Color(c[2], 0.6))
		"minisub":   # a little yellow research submarine resting on the walkway
			var body := Cfg.ellipse_points(Vector2(0, -h * 0.45), w, h * 0.42, 20)
			draw_colored_polygon(body, c[0])
			var be := body.duplicate()
			be.append(body[0])
			draw_polyline(be, INK, 3.0)
			draw_rect(Rect2(-24.0, -h - 4.0, 48.0, 22.0), c[1])
			for i in 3:
				draw_circle(Vector2(-40.0 + i * 40.0, -h * 0.5), 11.0, c[2])
				draw_arc(Vector2(-40.0 + i * 40.0, -h * 0.5), 11.0, 0.0, TAU, 12, INK, 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(w - 6, -h * 0.5), Vector2(w + 16, -h * 0.75), Vector2(w + 16, -h * 0.25)]), c[1])
		"lifeboat":   # a lifeboat hanging on its davits, a hatch in its side
			draw_rect(Rect2(-w + 6.0, -h, 8.0, h), c[2])
			draw_rect(Rect2(w - 14.0, -h, 8.0, h), c[2])
			draw_rect(Rect2(-w + 6.0, -h, w * 2.0 - 12.0, 8.0), c[2])
			var hull := PackedVector2Array([Vector2(-w, -h + 30), Vector2(w, -h + 30), Vector2(w - 24, -24), Vector2(-w + 24, -24)])
			draw_colored_polygon(hull, c[0])
			draw_rect(Rect2(-w + 4.0, -h + 30.0, w * 2.0 - 8.0, 10.0), c[1])
			for i in 4:
				draw_circle(Vector2(-w + 30.0 + i * 30.0, -h + 56.0), 6.0, c[2])
		"hut":   # a fisherman's hut on short stilts with a palm-leaf roof
			_box(Rect2(-w + 6.0, -h + 34.0, w * 2.0 - 12.0, h - 44.0), c[0])
			for i in 9:
				draw_line(Vector2(-w + 14.0 + i * 15.0, -h + 38.0), Vector2(-w + 14.0 + i * 15.0, -14.0), c[1], 2.0)
			draw_colored_polygon(PackedVector2Array([Vector2(-w - 12, -h + 38), Vector2(w + 12, -h + 38), Vector2(0, -h - 10)]), c[2])
			draw_rect(Rect2(-w + 10.0, -10.0, 8.0, 10.0), c[1])
			draw_rect(Rect2(w - 18.0, -10.0, 8.0, 10.0), c[1])
		"container":   # a shipping container with snow on its roof, doors at the front
			_box(Rect2(-w, -h, w * 2.0, h), c[0])
			for i in 10:
				draw_line(Vector2(-w + 8.0 + i * 14.0, -h + 6.0), Vector2(-w + 8.0 + i * 14.0, -6.0), c[1], 3.0)
			draw_rect(Rect2(-w - 2.0, -h - 8.0, w * 2.0 + 4.0, 10.0), c[2])
			draw_rect(Rect2(-6.0, -h + 20.0, 4.0, h - 30.0), c[1].darkened(0.3))
		"totem":
			for i in 3:
				var y := -h + i * 52.0
				_box(Rect2(-w + 10.0, y, w * 2.0 - 20.0, 52.0), c[0].darkened(0.1 * i))
				draw_rect(Rect2(-24.0, y + 14.0, 14.0, 10.0), INK)
				draw_rect(Rect2(10.0, y + 14.0, 14.0, 10.0), INK)
				draw_rect(Rect2(-16.0, y + 34.0, 32.0, 6.0), INK)
			for i in 5:
				draw_line(Vector2(-w + 14.0 + i * 22.0, -h), Vector2(-w + 8.0 + i * 24.0, -h + 70.0 + i * 8.0), c[2], 4.0)   # vines
	# the crack and the glint of treasure (same clue as the city's cracked wall)
	draw_polyline(PackedVector2Array([Vector2(-8, -h * 0.9), Vector2(6, -h * 0.7), Vector2(-12, -h * 0.5), Vector2(8, -h * 0.3), Vector2(-4, 0)]), INK, 4.0)
	if int(Time.get_ticks_msec() * 0.002) % 3 == 0:
		draw_circle(Vector2(2.0, -h * 0.6), 3.0, Color("5be3ff"))
	queue_redraw()


func _draw_haybale() -> void:
	var w := 40.0
	var h := 58.0
	_box(Rect2(-w, -h, w * 2.0, h), Color("e8c860"))
	for i in 6:
		var y := -h + 6.0 + i * 9.0
		draw_line(Vector2(-w + 4.0, y), Vector2(w - 6.0, y + 2.0), Color("c8a040"), 2.0)
	for x in [-w * 0.45, w * 0.35]:
		draw_rect(Rect2(x, -h, 4.0, h), Color("8a5a2a"))   # twine
	draw_colored_polygon(PackedVector2Array([Vector2(-w, -h), Vector2(w, -h), Vector2(w - 8, -h - 10), Vector2(-w + 8, -h - 10)]), Color("fff0a0"))


func _draw_scarecrow() -> void:
	_box(Rect2(-3.0, -100.0, 6.0, 100.0), Color("8a5a2a"))
	_box(Rect2(-30.0, -78.0, 60.0, 6.0), Color("8a5a2a"))
	_box(Rect2(-16.0, -82.0, 32.0, 38.0), Color("3d6fb5"))   # shirt
	draw_rect(Rect2(-6.0, -72.0, 8.0, 8.0), Color("c84a3a"))  # patch
	draw_circle(Vector2(0.0, -92.0), 11.0, Color("e8c860"))   # sack head
	draw_rect(Rect2(-5.0, -95.0, 3.0, 3.0), INK)
	draw_rect(Rect2(3.0, -95.0, 3.0, 3.0), INK)
	draw_colored_polygon(PackedVector2Array([Vector2(-18, -100), Vector2(18, -100), Vector2(8, -112), Vector2(-8, -112)]), Color("6a4a2a"))   # hat
	for x in [-30.0, 30.0]:
		draw_line(Vector2(x, -74.0), Vector2(x + signf(x) * 6.0, -66.0), Color("e8c860"), 3.0)   # straw hands


func _draw_trough() -> void:
	var w := 50.0
	if broken:
		_box(Rect2(-w, -12.0, w * 2.0, 12.0), Color("5a4030"))
		_draw_jet(-12.0, Color(0.55, 0.8, 1.0))
		return
	_box(Rect2(-w, -40.0, w * 2.0, 40.0), Color("8a6a4a"))
	draw_rect(Rect2(-w + 6.0, -36.0, w * 2.0 - 12.0, 8.0), Color("9fd0ff"))
	draw_rect(Rect2(-w + 6.0, -36.0, w, 3.0), Color("cfe8ff"))
	for x in [-w + 18.0, 0.0, w - 18.0]:
		draw_line(Vector2(x, -26.0), Vector2(x, 0.0), Color("5a4030"), 2.0)


func _draw_tractor() -> void:
	var w := 112.0
	var green := Color("3f9a3a")
	_box(Rect2(-w * 0.2, -76.0, w * 1.1, 44.0), green)                 # engine
	_box(Rect2(-w * 0.85, -110.0, w * 0.6, 70.0), green.darkened(0.1))  # cab
	draw_rect(Rect2(-w * 0.8, -104.0, w * 0.5, 30.0), Color("9fd0ff"))
	_box(Rect2(w * 0.5, -96.0, 8.0, 22.0), Color("2a2c36"))             # exhaust
	if alarm > 0.0 and int(alarm * 8.0) % 2 == 0:
		draw_circle(Vector2(-w * 0.55, -116.0), 14.0, Color(1.0, 0.75, 0.2, 0.7))   # roof beacon
	_box(Rect2(-w * 0.62, -120.0, 14.0, 8.0), Color("ffcf3a"))
	draw_circle(Vector2(-w * 0.55, -34.0), 34.0, Color("2a2c36"))   # big back wheel
	draw_circle(Vector2(-w * 0.55, -34.0), 16.0, Color("ffcf3a"))
	draw_circle(Vector2(w * 0.65, -20.0), 20.0, Color("2a2c36"))
	draw_circle(Vector2(w * 0.65, -20.0), 9.0, Color("ffcf3a"))


func _draw_beehive() -> void:
	_box(Rect2(-3.0, -40.0, 6.0, 40.0), Color("6a4a2a"))
	for i in 4:
		var r := 20.0 - absf(i - 1.5) * 4.0
		draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -46.0 - i * 9.0), r, 6.0, 14), Color("f0c040").darkened(0.08 * (i % 2)))
	draw_circle(Vector2(0.0, -52.0), 4.0, INK)
	var t := Time.get_ticks_msec() * 0.003
	for i in 3:
		var p := Vector2(cos(t + i * 2.1) * 26.0, -60.0 + sin(t * 1.3 + i) * 14.0)
		draw_rect(Rect2(p.x - 2.0, p.y - 1.5, 4.0, 3.0), Color("ffd040"))
	queue_redraw()


func _draw_rock() -> void:
	var w := 58.0
	var h := 104.0
	var pts := PackedVector2Array([Vector2(-w, 0), Vector2(-w + 6, -h * 0.6), Vector2(-w * 0.5, -h),
		Vector2(w * 0.4, -h), Vector2(w - 4, -h * 0.55), Vector2(w, 0)])
	draw_colored_polygon(pts, Color("b8784a"))
	draw_colored_polygon(PackedVector2Array([Vector2(w * 0.1, -h), Vector2(w * 0.4, -h), Vector2(w - 4, -h * 0.55), Vector2(w, 0), Vector2(w * 0.3, 0)]), Color("8a5434"))
	for i in 3:
		draw_line(Vector2(-w + 8.0, -h * (0.25 + i * 0.22)), Vector2(w - 8.0, -h * (0.22 + i * 0.22)), Color("8a5434"), 2.0)   # rock layers
	draw_colored_polygon(PackedVector2Array([Vector2(-w * 0.5, -h), Vector2(w * 0.4, -h), Vector2(w * 0.3, -h - 8), Vector2(-w * 0.4, -h - 8)]), Color("d89a68"))
	pts.append(pts[0])
	draw_polyline(pts, INK, 2.0)


func _draw_cactus() -> void:
	var g := Color("4a9a4a")
	_box(Rect2(-10.0, -92.0, 20.0, 92.0), g)
	_box(Rect2(-28.0, -66.0, 10.0, 30.0), g)
	_box(Rect2(-28.0, -40.0, 20.0, 8.0), g)
	_box(Rect2(18.0, -80.0, 10.0, 34.0), g)
	_box(Rect2(8.0, -50.0, 20.0, 8.0), g)
	for i in 8:
		draw_rect(Rect2(-12.0 + (i % 2) * 22.0, -86.0 + i * 10.0, 3.0, 2.0), Color("f0f0d0"))   # prickles
	draw_circle(Vector2(0.0, -94.0), 5.0, Color("ff6a8a"))   # a flower on top


func _draw_skull() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -16.0), 18.0, 14.0, 14), Color("f0e8d0"))
	draw_rect(Rect2(-8.0, -6.0, 16.0, 6.0), Color("f0e8d0"))
	draw_circle(Vector2(-6.0, -18.0), 4.0, INK)
	draw_circle(Vector2(6.0, -18.0), 4.0, INK)
	draw_line(Vector2(-16.0, -24.0), Vector2(-30.0, -34.0), Color("f0e8d0"), 4.0)   # horns
	draw_line(Vector2(16.0, -24.0), Vector2(30.0, -34.0), Color("f0e8d0"), 4.0)


func _draw_pot() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0.0, -20.0), 18.0, 20.0, 16), Color("c8704a"))
	_box(Rect2(-9.0, -46.0, 18.0, 10.0), Color("c8704a"))
	draw_rect(Rect2(-17.0, -24.0, 34.0, 4.0), Color("f0d098"))
	draw_rect(Rect2(-14.0, -16.0, 28.0, 3.0), Color("8a4a2a"))
	draw_rect(Rect2(-10.0, -32.0, 4.0, 10.0), Color(1, 1, 1, 0.25))


func _draw_geyser() -> void:
	if not stats.has("pic"):
		draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 30.0, 10.0, 16), Color("6a4a30"))
		draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 16.0, 5.0, 12), Color("2a1a10"))
	var t := Time.get_ticks_msec() * 0.001
	if clock >= GEYSER_RUMBLE and clock < GEYSER_ERUPT:
		# rumbling: puffs of steam and a shaking rim (get ready!)
		for i in 4:
			var ph := fmod(t * 2.0 + i * 0.25, 1.0)
			draw_circle(Vector2(sin(i * 1.7) * 10.0, -8.0 - ph * 40.0), 6.0 + ph * 6.0, Color(1, 1, 1, 0.6 - ph * 0.5))
		for i in 6:
			draw_circle(Vector2(randf_range(-24.0, 24.0), randf_range(-4.0, 4.0)), 3.0, Color("8a6a4a"))
	elif clock >= GEYSER_ERUPT:
		var left := (GEYSER_CYCLE - clock) / (GEYSER_CYCLE - GEYSER_ERUPT)
		var top := -280.0 * clampf(left * 2.0, 0.3, 1.0)
		draw_rect(Rect2(-16.0, top, 32.0, -top), Color(1.0, 0.95, 0.85, 0.55))
		draw_rect(Rect2(-8.0, top, 16.0, -top), Color(1.0, 1.0, 1.0, 0.85))
		for i in 8:
			var ph := fmod(t * 1.5 + i * 0.125, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			draw_circle(Vector2(side * (12.0 + ph * 40.0), top + ph * 60.0), 12.0 - ph * 6.0, Color(1, 1, 1, 0.7 - ph * 0.5))


func _draw_tumbleweed() -> void:
	var t := Time.get_ticks_msec() * 0.001
	var hop := absf(sin(t * 5.0)) * 10.0
	var c := Vector2(0.0, -24.0 - hop)
	var spin := position.x * 0.04
	draw_circle(c, 22.0, Color(0.78, 0.62, 0.38, 0.5))
	for i in 7:
		var a := spin + i * TAU / 7.0
		draw_line(c + Vector2(cos(a), sin(a)) * 20.0, c - Vector2(cos(a + 1.0), sin(a + 1.0)) * 20.0, Color("8a6a3a"), 2.0)
	draw_arc(c, 21.0, 0.0, TAU, 14, Color("8a6a3a"), 2.0)


func _draw_log() -> void:
	var w := 78.0
	_box(Rect2(-w, -40.0, w * 2.0, 40.0), Color("7a4f26"))
	for i in 3:
		draw_line(Vector2(-w + 10.0, -30.0 + i * 10.0), Vector2(w - 20.0, -32.0 + i * 11.0), Color("5a3a1a"), 2.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(w - 2.0, -20.0), 10.0, 20.0, 14), Color("c99a5b"))
	draw_arc(Vector2(w - 2.0, -20.0), 8.0, 0.0, TAU, 10, Color("8a6a3a"), 2.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2(-w * 0.3, -40.0), 26.0, 6.0, 12), Color("4a8a3a"))   # moss


func _draw_palm() -> void:
	var lean := 18.0
	for i in 10:
		var y := -i * 20.0
		var x := lean * pow(i / 10.0, 2.0)
		_box(Rect2(x - 9.0, y - 20.0, 18.0, 21.0), Color("8a6a3a").darkened(0.06 * (i % 2)))
	var top := Vector2(lean, -205.0)
	for a in [-2.6, -2.0, -1.2, -0.5, 0.1]:
		var tip := top + Vector2(cos(a) * 80.0, sin(a) * 30.0 + 26.0)
		var mid := top + Vector2(cos(a) * 40.0, sin(a) * 30.0 - 6.0)
		draw_colored_polygon(PackedVector2Array([top, mid + Vector2(0, -8), tip, mid + Vector2(0, 8)]), Color("3f9a3a"))
		draw_line(top, tip, Color("2f7a2a"), 2.0)
	for i in hp:
		draw_circle(top + Vector2(-8.0 + i * 6.0, 8.0 + (i % 2) * 4.0), 6.0, Color("5a3a1a"))   # coconuts left


func _draw_mushroom() -> void:
	var s := squash / 0.25
	_box(Rect2(-12.0, -40.0, 24.0, 40.0), Color("f0e8d0"))
	var cap := Vector2(0.0, -44.0 + s * 8.0)
	draw_colored_polygon(Cfg.ellipse_points(cap, 48.0 + s * 6.0, 18.0 - s * 4.0, 20), Color("e04a8a"))
	draw_colored_polygon(Cfg.ellipse_points(cap + Vector2(0.0, 4.0), 44.0, 8.0, 16), Color("a8306a"))
	for p in [Vector2(-24, -6), Vector2(4, -10), Vector2(26, -4), Vector2(-8, 2)]:
		draw_circle(cap + p, 5.0, Color("fff0f8"))


func _draw_statue() -> void:
	_box(Rect2(-30.0, -24.0, 60.0, 24.0), Color("5a6a50"))
	_box(Rect2(-20.0, -100.0, 40.0, 76.0), Color("7a8a6a"))
	_box(Rect2(-24.0, -120.0, 48.0, 24.0), Color("7a8a6a").lightened(0.1))
	draw_rect(Rect2(-14.0, -112.0, 8.0, 6.0), INK)
	draw_rect(Rect2(6.0, -112.0, 8.0, 6.0), INK)
	draw_rect(Rect2(-10.0, -102.0, 20.0, 4.0), INK)
	draw_line(Vector2(-20.0, -90.0), Vector2(-8.0, -40.0), Color("4a8a3a"), 4.0)   # vine


## A block of sea ice: see-through blue, a white frosty top, a crack of light.
func _draw_iceblock() -> void:
	var c: Array = stats.colors
	_box(Rect2(-34.0, -64.0, 68.0, 64.0), c[0])
	draw_rect(Rect2(-34.0, -64.0, 68.0, 10.0), c[2])
	draw_line(Vector2(-20.0, -50.0), Vector2(-6.0, -12.0), Color(1, 1, 1, 0.7), 3.0)
	draw_line(Vector2(8.0, -46.0), Vector2(16.0, -26.0), Color(1, 1, 1, 0.5), 2.0)
	draw_rect(Rect2(-30.0, -8.0, 60.0, 6.0), c[1])


## A snowman with a carrot nose and a hat: lucky to knock over (like a garden gnome).
func _draw_snowman() -> void:
	var c: Array = stats.colors
	draw_circle(Vector2(0.0, -22.0), 22.0, INK)
	draw_circle(Vector2(0.0, -22.0), 20.0, c[0])
	draw_circle(Vector2(0.0, -54.0), 16.0, INK)
	draw_circle(Vector2(0.0, -54.0), 14.0, c[0])
	draw_colored_polygon(PackedVector2Array([Vector2(2, -56), Vector2(18, -53), Vector2(2, -50)]), c[1])   # carrot
	draw_circle(Vector2(-4.0, -59.0), 2.0, c[2])
	draw_circle(Vector2(5.0, -60.0), 2.0, c[2])
	for i in 3:
		draw_circle(Vector2(0.0, -32.0 + i * 9.0), 2.5, c[2])   # buttons
	draw_rect(Rect2(-12.0, -72.0, 24.0, 6.0), c[2])
	draw_rect(Rect2(-8.0, -84.0, 16.0, 13.0), c[2])
	draw_rect(Rect2(-14.0, -46.0, 28.0, 5.0), Color("3a7ab8"))   # scarf
	if int(Time.get_ticks_msec() * 0.002) % 4 == 0:
		draw_circle(Vector2(8.0, -78.0), 2.0, Color("fff0a0"))   # a lucky twinkle
	queue_redraw()


## A lava vent: a crusty black ring with a glowing middle. Rumbles (sparks and smoke:
## a warning), then a jet of fire bursts up (like the desert geyser, but hot).
func _draw_lavavent() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 30.0, 10.0, 16), Color("2a2224"))
	var t := Time.get_ticks_msec() * 0.001
	var glow := 0.6 + 0.4 * sin(t * 3.0)
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 16.0, 5.0, 12), Color(1.0, 0.45 * glow + 0.2, 0.1))
	if clock >= GEYSER_RUMBLE and clock < GEYSER_ERUPT:
		for i in 4:
			var ph := fmod(t * 2.0 + i * 0.25, 1.0)
			draw_circle(Vector2(sin(i * 1.7) * 10.0, -8.0 - ph * 40.0), 6.0 + ph * 6.0, Color(0.25, 0.2, 0.2, 0.6 - ph * 0.5))
		for i in 6:
			draw_circle(Vector2(randf_range(-20.0, 20.0), randf_range(-30.0, -4.0)), 2.5, Color("ffb03a"))
	elif clock >= GEYSER_ERUPT:
		var left := (GEYSER_CYCLE - clock) / (GEYSER_CYCLE - GEYSER_ERUPT)
		var top := -280.0 * clampf(left * 2.0, 0.3, 1.0)
		draw_rect(Rect2(-18.0, top, 36.0, -top), Color(1.0, 0.35, 0.1, 0.6))
		draw_rect(Rect2(-9.0, top, 18.0, -top), Color(1.0, 0.85, 0.3, 0.9))
		for i in 8:
			var ph := fmod(t * 1.5 + i * 0.125, 1.0)
			var side := -1.0 if i % 2 == 0 else 1.0
			draw_circle(Vector2(side * (12.0 + ph * 36.0), top + ph * 60.0), 12.0 - ph * 6.0, Color(1.0, 0.5 + ph * 0.3, 0.1, 0.75 - ph * 0.5))


## A chunky basalt column: dark stone with flat faces and a hot glowing crack.
func _draw_basalt() -> void:
	var c: Array = stats.colors
	_box(Rect2(-30.0, -80.0, 60.0, 80.0), c[0])
	draw_rect(Rect2(10.0, -80.0, 20.0, 80.0), c[1])
	draw_rect(Rect2(-30.0, -80.0, 60.0, 8.0), c[0].lightened(0.2))
	draw_polyline(PackedVector2Array([Vector2(-16, -70), Vector2(-8, -48), Vector2(-14, -30), Vector2(-4, -8)]), c[2], 3.0)


## A carved wooden tiki statue with a big grin: lucky to knock over.
func _draw_tiki() -> void:
	var c: Array = stats.colors
	_box(Rect2(-18.0, -80.0, 36.0, 80.0), c[0])
	draw_rect(Rect2(-22.0, -84.0, 44.0, 10.0), c[1])
	draw_rect(Rect2(-12.0, -66.0, 9.0, 9.0), INK)
	draw_rect(Rect2(3.0, -66.0, 9.0, 9.0), INK)
	draw_rect(Rect2(-12.0, -48.0, 24.0, 10.0), INK)
	for i in 4:
		draw_rect(Rect2(-10.0 + i * 6.0, -48.0, 3.0, 4.0), Color.WHITE)   # teeth
	draw_rect(Rect2(-18.0, -26.0, 36.0, 5.0), c[1])
	if int(Time.get_ticks_msec() * 0.002) % 4 == 0:
		draw_circle(Vector2(10.0, -88.0), 2.0, c[2])   # a lucky twinkle
	queue_redraw()


## A wind vent in the deck: a round grille. Rumbles (a spinning fan, puffs), then a gust
## of air blasts straight up and throws a mech high (and knocks robots down).
func _draw_windvent() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 30.0, 10.0, 16), Color("2a3038"))
	var t := Time.get_ticks_msec() * 0.001
	var spin := t * (20.0 if clock >= GEYSER_RUMBLE else 3.0)
	for i in 4:
		var a := spin + i * PI * 0.5
		draw_line(Vector2.ZERO, Vector2(cos(a) * 22.0, sin(a) * 7.0), Color("8a94a4"), 3.0)
	draw_arc(Vector2.ZERO, 24.0, 0.0, TAU, 16, Color("5a6270"), 2.0)
	if clock >= GEYSER_RUMBLE and clock < GEYSER_ERUPT:
		for i in 3:
			var ph := fmod(t * 2.5 + i * 0.33, 1.0)
			draw_circle(Vector2(sin(i * 2.1) * 10.0, -6.0 - ph * 30.0), 5.0 + ph * 5.0, Color(1, 1, 1, 0.4 - ph * 0.35))
	elif clock >= GEYSER_ERUPT:
		var left := (GEYSER_CYCLE - clock) / (GEYSER_CYCLE - GEYSER_ERUPT)
		var top := -300.0 * clampf(left * 2.0, 0.3, 1.0)
		draw_rect(Rect2(-18.0, top, 36.0, -top), Color(0.85, 0.95, 1.0, 0.25))
		for i in 7:   # streaks of rushing air
			var ph := fmod(t * 3.0 + i * 0.143, 1.0)
			var x := -14.0 + i * 4.7
			draw_line(Vector2(x, -ph * -top), Vector2(x, -ph * -top - 40.0), Color(1, 1, 1, 0.7 - ph * 0.5), 2.0)
	queue_redraw()


## A tesla coil: a metal post with copper coils and a glowing ball that crackles; when it
## fires, bolts jump to the robots it zapped.
func _draw_tesla() -> void:
	var c: Array = stats.colors
	var pic: bool = stats.has("pic")
	if not pic:
		_box(Rect2(-22.0, -20.0, 44.0, 20.0), c[0])
		draw_rect(Rect2(-8.0, -90.0, 16.0, 70.0), c[0].darkened(0.2))
		for i in 5:
			draw_rect(Rect2(-14.0, -84.0 + i * 13.0, 28.0, 6.0), c[1])
	var charge := 1.0 - clampf(tick / TESLA_TIME, 0.0, 1.0)
	var ball := Vector2(0.0, -102.0)
	draw_circle(ball, 18.0 + 6.0 * charge, Color(c[2], 0.2 + 0.3 * charge))
	if pic:
		draw_circle(ball, 12.0, Color(1, 1, 1, charge * 0.5))
	else:
		draw_circle(ball, 12.0, c[2].lerp(Color.WHITE, charge * 0.6))
	for i in 3:   # little crackles, more as it charges
		if randf() < charge:
			var a := randf() * TAU
			draw_line(ball, ball + Vector2(cos(a), sin(a)) * randf_range(16.0, 30.0), Color.WHITE, 2.0)
	if zap_show > 0.0:
		for z in zapped:
			var pts := PackedVector2Array([ball])
			for k in range(1, 6):
				pts.append(ball.lerp(z, k / 6.0) + Vector2(randf_range(-10.0, 10.0), randf_range(-10.0, 10.0)))
			pts.append(z)
			draw_polyline(pts, Color(c[2], 0.5), 7.0)
			draw_polyline(pts, Color.WHITE, 2.5)


## A cargo crate for the airships: steel, with yellow corner bands and a stencil.
func _draw_cargo() -> void:
	var c: Array = stats.colors
	_box(Rect2(-36.0, -62.0, 72.0, 62.0), c[0])
	draw_rect(Rect2(-36.0, -62.0, 10.0, 62.0), c[2])
	draw_rect(Rect2(26.0, -62.0, 10.0, 62.0), c[2])
	draw_rect(Rect2(-18.0, -44.0, 36.0, 22.0), c[1])
	draw_rect(Rect2(-12.0, -38.0, 8.0, 10.0), c[2])
	draw_rect(Rect2(4.0, -38.0, 8.0, 10.0), c[2])


## A windsock on a pole, flapping in the storm: lucky to knock over.
func _draw_windsock() -> void:
	var c: Array = stats.colors
	draw_rect(Rect2(-3.0, -100.0, 6.0, 100.0), c[0])
	var t := Time.get_ticks_msec() * 0.001
	for i in 4:
		var x := 4.0 + i * 14.0
		var y := -96.0 + i * 3.0 + sin(t * 8.0 + i) * (2.0 + i)
		var h := 18.0 - i * 2.5
		draw_rect(Rect2(x, y, 14.0, h), c[1] if i % 2 == 0 else c[2])
	if int(t * 2.0) % 4 == 0:
		draw_circle(Vector2(-6.0, -104.0), 2.0, Color("fff0a0"))   # a lucky twinkle
	queue_redraw()


## A sea vent: a chimney of dark rock. Rumbles (a few bubbles), then a column of hot
## bubbles rushes up and throws a mech high (and knocks robots down).
func _draw_seavent() -> void:
	if not stats.has("pic"):
		draw_colored_polygon(PackedVector2Array([Vector2(-28, 0), Vector2(-14, -20), Vector2(14, -20), Vector2(28, 0)]), Color("3a3430"))
		draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -20), 14.0, 5.0, 12), Color("1a1412"))
	var t := Time.get_ticks_msec() * 0.001
	if clock >= GEYSER_RUMBLE and clock < GEYSER_ERUPT:
		for i in 3:
			var ph := fmod(t * 2.0 + i * 0.33, 1.0)
			draw_arc(Vector2(sin(i * 2.3) * 8.0, -24.0 - ph * 40.0), 4.0 + ph * 3.0, 0.0, TAU, 8, Color(0.8, 0.95, 1.0, 0.8 - ph * 0.6), 2.0)
	elif clock >= GEYSER_ERUPT:
		var left := (GEYSER_CYCLE - clock) / (GEYSER_CYCLE - GEYSER_ERUPT)
		var top := -300.0 * clampf(left * 2.0, 0.3, 1.0)
		draw_rect(Rect2(-18.0, top, 36.0, -top - 20.0), Color(0.7, 0.9, 1.0, 0.2))
		for i in 14:
			var ph := fmod(t * 1.8 + i * 0.071, 1.0)
			var p := Vector2(sin(i * 1.9 + t * 3.0) * 14.0, -20.0 + ph * (top + 20.0))
			draw_arc(p, 3.0 + (i % 3) * 2.0, 0.0, TAU, 8, Color(0.85, 0.97, 1.0, 0.9 - ph * 0.5), 2.0)
	queue_redraw()


## A sea anemone: a squat body with swaying pink tentacles (they sting robots).
func _draw_anemone() -> void:
	var c: Array = stats.colors
	var t := Time.get_ticks_msec() * 0.001
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -12), 22.0, 12.0, 14), c[1])
	for i in 9:
		var x := -20.0 + i * 5.0
		var sway := sin(t * 2.0 + i * 0.7) * 6.0
		var tip := Vector2(x + sway, -46.0 + absf(i - 4.0) * 3.0)
		draw_line(Vector2(x, -18.0), tip, c[0], 4.0)
		draw_circle(tip, 3.0, c[2])
	queue_redraw()


## A chunk of coral reef: knobbly branches, solid enough to stand on.
func _draw_coral() -> void:
	var c: Array = stats.colors
	_box(Rect2(-34.0, -30.0, 68.0, 30.0), c[1])
	for i in 5:
		var x := -26.0 + i * 13.0
		var h := 30.0 + float((i * 7) % 4) * 9.0
		draw_line(Vector2(x, -28.0), Vector2(x + (i % 2) * 6.0 - 3.0, -28.0 - h), c[0], 9.0)
		draw_circle(Vector2(x + (i % 2) * 6.0 - 3.0, -28.0 - h), 6.0, c[2])


## A giant clam, slowly opening and closing, with a pearl inside: lucky to knock over.
func _draw_clam() -> void:
	var c: Array = stats.colors
	var t := Time.get_ticks_msec() * 0.001
	var open := 6.0 + sin(t * 1.5) * 6.0
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -8), 26.0, 10.0, 16), c[1])
	if open > 3.0:
		draw_circle(Vector2(0, -14.0), 5.0, c[2])
		draw_circle(Vector2(-1.5, -15.5), 1.5, Color.WHITE)
	var lid := PackedVector2Array()
	for k in 9:
		var a := PI + k * PI / 8.0
		lid.append(Vector2(cos(a) * 26.0, -12.0 - open + sin(a) * 18.0))
	draw_colored_polygon(lid, c[0])
	for k in 4:
		draw_line(Vector2(0, -12.0 - open), Vector2(-18.0 + k * 12.0, -24.0 - open), c[1], 2.0)
	queue_redraw()


## A rift vent: a crack in the ground leaking purple light. Rumbles (sparks), then a
## pillar of rift light bursts up and throws a mech high (and knocks robots down).
func _draw_riftvent() -> void:
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 30.0, 10.0, 16), Color("2a1a34"))
	var t := Time.get_ticks_msec() * 0.001
	draw_colored_polygon(Cfg.ellipse_points(Vector2.ZERO, 18.0, 4.0, 12), Color(0.78, 0.42, 1.0, 0.6 + 0.3 * sin(t * 4.0)))
	if clock >= GEYSER_RUMBLE and clock < GEYSER_ERUPT:
		for i in 6:
			draw_circle(Vector2(randf_range(-20.0, 20.0), randf_range(-36.0, -4.0)), 2.5, Color("e0a8ff"))
	elif clock >= GEYSER_ERUPT:
		var left := (GEYSER_CYCLE - clock) / (GEYSER_CYCLE - GEYSER_ERUPT)
		var top := -300.0 * clampf(left * 2.0, 0.3, 1.0)
		draw_rect(Rect2(-20.0, top, 40.0, -top), Color(0.78, 0.42, 1.0, 0.35))
		draw_rect(Rect2(-8.0, top, 16.0, -top), Color(1.0, 0.9, 1.0, 0.85))
		for i in 6:
			var ph := fmod(t * 2.0 + i * 0.166, 1.0)
			draw_circle(Vector2(sin(i * 2.0) * 16.0, top * ph), 4.0, Color(0.5, 1.0, 0.6, 0.8 - ph * 0.5))
	queue_redraw()


## A glow-cap: a fat alien mushroom with a glowing green cap: bounce on it!
func _draw_glowcap() -> void:
	var t := Time.get_ticks_msec() * 0.001
	draw_rect(Rect2(-12.0, -30.0, 24.0, 30.0), Color("d8c8e8"))
	var cap := PackedVector2Array()
	for k in 13:
		var a := PI + k * PI / 12.0
		cap.append(Vector2(cos(a) * 42.0, -28.0 + sin(a) * 26.0))
	draw_colored_polygon(cap, Color("2a8a4a"))
	var glow := 0.6 + 0.4 * sin(t * 3.0)
	for k in 5:
		draw_circle(Vector2(-28.0 + k * 14.0, -40.0 - absf(k - 2.0) * -3.0), 5.0, Color(0.48, 1.0, 0.6, glow))
	queue_redraw()


## A rift crystal: a cluster of glowing purple shards, solid enough to stand on.
func _draw_crystal() -> void:
	var c: Array = stats.colors
	for k in 3:
		var x := -16.0 + k * 16.0
		var h := 90.0 - absf(k - 1.0) * 30.0
		draw_colored_polygon(PackedVector2Array([Vector2(x - 12, 0), Vector2(x - 9, -h * 0.75), Vector2(x, -h),
			Vector2(x + 9, -h * 0.75), Vector2(x + 12, 0)]), c[0] if k != 1 else c[1])
		draw_line(Vector2(x - 2, -h * 0.7), Vector2(x, -h), c[2], 2.0)
	draw_rect(Rect2(-28.0, -8.0, 56.0, 8.0), Color("2a1a34"))


## An egg pod pulsing with green light: lucky to knock over.
func _draw_pod() -> void:
	var c: Array = stats.colors
	var t := Time.get_ticks_msec() * 0.001
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -24), 18.0, 26.0, 14), c[0])
	draw_colored_polygon(Cfg.ellipse_points(Vector2(0, -24), 10.0, 16.0, 12), Color(c[1], 0.6 + 0.3 * sin(t * 3.0)))
	draw_circle(Vector2(-4, -32), 3.0, c[2])
	if int(t * 2.0) % 4 == 0:
		draw_circle(Vector2(10.0, -52.0), 2.0, Color("fff0a0"))   # a lucky twinkle
	queue_redraw()


# ---------------------------------------------------------------- PvP cover drawn as a box

## A "box" cover piece drawn in the arena floor's perspective (the same vanishing point as the
## floor panels, pvp_arena_art.gd), so its top and one end recede into the screen. The front
## face is the piece's full size; the back is smaller in step with the floor. The footprint is
## half_w x half_d round its position; the front face stands on the front edge.
const ArenaArt = preload("res://scripts/pvp_arena_art.gd")
const BOX_TOP_LIGHT := Color(1.3, 1.3, 1.25)
const BOX_FRONT_LIGHT := Color(0.86, 0.86, 0.9)
const BOX_SIDE_LIGHT := Color(0.62, 0.62, 0.7)

func _draw_box() -> void:
	if broken or box_tex.is_empty():
		return
	var hw: float = stats.half_w
	var hd: float = stats.half_d
	var tiers: int = stats.get("tiers", 1)     # a stack: the same box that many high, each with its own faces
	var h: float = stats.height / float(tiers)
	var jig := sin(shake * 90.0) * 3.0 if shake > 0.0 else 0.0
	var ref := position.y + hd - ArenaArt.VANISH.y
	var p := func(x: float, y: float, up: float) -> Vector2:
		var r := (position.y + y - ArenaArt.VANISH.y) / ref
		var gx := ArenaArt.VANISH.x + (position.x + x - ArenaArt.VANISH.x) * r
		return Vector2(gx - position.x + jig, y - up * r)
	var b: Dictionary = stats.box
	# the end facing the middle of the arena shows (none when the piece is right in the middle)
	var side_x := 0.0
	if position.x + hw < ArenaArt.VANISH.x:
		side_x = hw
	elif position.x - hw > ArenaArt.VANISH.x:
		side_x = -hw
	if side_x != 0.0:
		var near := side_x > 0.0   # (seen from the right of the piece: the front edge is on the left)
		var r: Rect2 = b.side[1]
		var u_front := r.position.x if near else r.end.x
		var u_back := r.end.x if near else r.position.x
		for i in tiers:
			_face(b.side[0], [p.call(side_x, hd, h * i), p.call(side_x, -hd, h * i), p.call(side_x, -hd, h * (i + 1)), p.call(side_x, hd, h * (i + 1))],
				[Vector2(u_front, r.end.y), Vector2(u_back, r.end.y), Vector2(u_back, r.position.y), Vector2(u_front, r.position.y)],
				BOX_SIDE_LIGHT)
	# the roof: the picture strip runs along the piece's length
	var rr: Rect2 = b.roof[1]
	var top := h * tiers
	var roof_pts := [p.call(-hw, hd, top), p.call(hw, hd, top), p.call(hw, -hd, top), p.call(-hw, -hd, top)]
	var roof_uv: Array
	if b.roof[2] == "x":
		roof_uv = [Vector2(rr.position.x, rr.end.y), Vector2(rr.end.x, rr.end.y), Vector2(rr.end.x, rr.position.y), Vector2(rr.position.x, rr.position.y)]
	else:
		roof_uv = [Vector2(rr.end.x, rr.end.y), Vector2(rr.end.x, rr.position.y), Vector2(rr.position.x, rr.position.y), Vector2(rr.position.x, rr.end.y)]
	_face(b.roof[0], roof_pts, roof_uv, BOX_TOP_LIGHT)
	var fr: Rect2 = b.front[1]
	for i in tiers:
		_face(b.front[0], [p.call(-hw, hd, h * i), p.call(hw, hd, h * i), p.call(hw, hd, h * (i + 1)), p.call(-hw, hd, h * (i + 1))],
			[Vector2(fr.position.x, fr.end.y), Vector2(fr.end.x, fr.end.y), Vector2(fr.end.x, fr.position.y), Vector2(fr.position.x, fr.position.y)],
			BOX_FRONT_LIGHT)


func _face(art: String, pts: Array, uvs: Array, light: Color) -> void:
	var tex: Texture2D = box_tex[art][cover_stage]
	draw_polygon(PackedVector2Array(pts), PackedColorArray([light, light, light, light]), PackedVector2Array(uvs), tex)


# ---- props drawn from a PixelLab picture (art/props/<pic>.png, one art pixel = 2 game units)
static var _pics := {}


func _draw_pic() -> void:
	if broken:
		return
	var name: String = stats.pic
	if not _pics.has(name):
		_pics[name] = load("res://art/props/%s.png" % name)
	var tex: Texture2D = _pics[name]
	if tex == null:
		return
	var s := tex.get_size() * 2.0
	draw_texture_rect(tex, Rect2(Vector2(-s.x * 0.5, -s.y + stats.get("pic_dy", 0.0)), s), false)


## The moving parts that stay drawn in code over a prop's picture: twinkles, smoke, bees, water jets, eruptions, sparks.
## (The props that were drawn in code until 2026-12-18; their old drawing functions skip the body when there is a picture.)
const TWINKLE := {"gnome": Vector2(6, -40), "snowman": Vector2(8, -78), "tiki": Vector2(10, -88), "windsock": Vector2(-6, -104),
	"pod": Vector2(10, -52)}

## Where a vehicle's alarm lights flash on its picture (head light and tail light; the tractor's roof beacon).
const ALARM_LIGHTS := {"car": [Vector2(99, -43), Vector2(-100, -43)], "minivan": [Vector2(104, -55), Vector2(-105, -55)],
	"tractor": [Vector2(-62, -116)]}


func _draw_pic_fx() -> void:
	var ms := Time.get_ticks_msec()
	if broken:
		match kind:
			"sprinkler": _draw_sprinkler()
			"trough": _draw_trough()
		return
	if TWINKLE.has(kind):
		if int(ms * 0.002) % 4 == 0:
			draw_circle(TWINKLE[kind], 2.0, Color("fff0a0"))   # a lucky twinkle
		queue_redraw()
	elif stats.get("secret", false):
		if int(ms * 0.002) % 3 == 0:   # the glint of treasure behind the crack
			draw_circle(Vector2(2.0, -stats.height * 0.6), 3.0, Color("5be3ff"))
		queue_redraw()
	match kind:
		"bbq":
			var t := ms * 0.004
			for i in 3:
				var y := -54.0 - fmod(t * 10.0 + i * 12.0, 30.0)
				draw_circle(Vector2(-10.0 + i * 10.0 + sin(t + i) * 3.0, y), 3.0, Color(0.8, 0.8, 0.8, 0.4))   # smoke
			if int(ms * 0.003) % 2 == 0:
				draw_circle(Vector2(18.0, -58.0), 4.0, Color("ffef8a"))   # blinking: it can blow up!
			queue_redraw()
		"oildrum":
			if int(ms * 0.003) % 2 == 0:
				draw_circle(Vector2(0.0, -76.0), 4.0, Color("ffef8a"))
			queue_redraw()
		"beehive":
			var t := ms * 0.003
			for i in 3:
				var p := Vector2(cos(t + i * 2.1) * 26.0, -60.0 + sin(t * 1.3 + i) * 14.0)
				draw_rect(Rect2(p.x - 2.0, p.y - 1.5, 4.0, 3.0), Color("ffd040"))
			queue_redraw()
		"geyser": _draw_geyser()
		"seavent": _draw_seavent()
		"car", "minivan", "tractor":
			if alarm > 0.0 and int(alarm * 8.0) % 2 == 0:   # the alarm: the lights flash on and off
				for at in ALARM_LIGHTS[kind]:
					draw_circle(at, 16.0, Color(1.0, 0.75, 0.2, 0.6))
		"tesla": _draw_tesla()


## Props with "shock" zap the robots close to them as they burst.
func _shock_robots() -> void:
	var zapped_any := false
	for e in get_tree().get_nodes_in_group("enemies"):
		if e.position.distance_to(position) < 170.0 and e.can_be_hit():
			e.take_hit(2, 1.0 if e.position.x >= position.x else -1.0, true)
			zapped_any = true
	if zapped_any:
		Audio.play("zap", 1.1)
