extends SceneTree
## Checks the redrawn mechs' special abilities (special_art.gd, shield_art.gd) on a throwaway profile (never the
## real saves): each of the 12 mechs in turn uses its special on a row of robots, and the hits, reaches and extras
## are checked (Ground Ripper's 500 reach, Storm Call's 5 robots, Twin Fang's venom, Bulwark / Aegis bursts and
## their body-fitting shells, Phoenix Rising's burn, Ghost Protocol's decoy and blade flash, Eruption's burning road).
##   godot --headless --path . --fixed-fps 60 --quit-after 1700 -s tools/test_specials.gd
## With a display and a folder it also saves two pictures of every special:
##   godot --path . --rendering-driver opengl3 --fixed-fps 60 --quit-after 1700 -s tools/test_specials.gd -- C:/temp/specials

const MECHS := ["rustback", "sparrow", "grunt", "stormcaller", "viper", "ironclad", "medic", "phoenix", "specter",
	"leviathan", "rifttitan", "inferno", "colossus", "glacior", "dreadblaze", "shivertail", "voltwing"]
const SPOTS := [Vector2(120.0, 0.0), Vector2(220.0, 0.0), Vector2(350.0, 0.0), Vector2(450.0, 0.0), Vector2(-130.0, 0.0), Vector2(-250.0, 30.0)]
const HP := 60
const PER := 110       # frames per mech

var frames := 0
var idx := -1
var start := 0
var game
var p
var foes: Array = []
var problems: Array = []
var out := ""
var Mechs
var list: Array = MECHS      # "only=<mech>" after the folder tests (and pictures) just that one


func _process(_delta: float) -> bool:
	frames += 1
	if frames < 2:
		return false
	var profile = root.get_node("Profile")
	if idx < 0 or frames - start >= PER:
		if game != null:
			game.queue_free()
			game = null
		idx += 1
		for a in OS.get_cmdline_user_args():
			if a.begins_with("only="):
				list = [a.trim_prefix("only=")]
		if idx >= list.size():
			print("PROBLEMS: ", problems if not problems.is_empty() else "none")
			quit(1 if not problems.is_empty() else 0)
			return true
		start = frames
		Mechs = load("res://scripts/mechs.gd")
		var args := OS.get_cmdline_user_args()
		out = args[0] if args.size() > 0 else ""
		profile.testing = true
		profile.data = profile.defaults()
		profile.data.owned.append(list[idx])
		profile.data.selected = list[idx]
		profile.current_stage = 0
		foes.clear()
		return false
	var f := frames - start
	var id: String = list[idx]
	if f == 2:
		game = load("res://main.tscn").instantiate()
		root.add_child(game)
	if game == null or f < 30:
		return false
	if f == 30:
		p = game.players[0]
		game._lock_arena(0.0)
		p.invuln_timer = 99.0 if id != "ironclad" else 0.0
		p.position.x += 300.0
		p.facing = 1.0
		p.energy = 100
		p.special_cooldown = 0.0
		for s in SPOTS:
			var e = load("res://scripts/enemy.gd").new()
			e.kind = "grunt"
			game.world.add_child(e)
			e.position = p.position + s
			e.set_physics_process(false)
			e.hp = HP
			foes.append(e)
		if id == "sparrow":
			p.position.x -= 100.0
		p.try_special()
		_expect(p.special_cooldown > 0.0, "the special did not start")
	if f == 33 and id == "leviathan":
		_expect(not p.take_hit(10, 1.0) and p.shield_flash > 0.0, "the Aegis shell did not stop a hit and flare")
	if f == 40 or f == 50 or f == 62:
		_shot("%02d_%s_%s" % [idx + 1, id, "a" if f == 40 else ("b" if f == 50 else "c")])
	if f == 40 and id == "specter":
		_expect(get_node_count_in_group("decoys") == 1, "no hologram decoy")
		_expect(foes[0]._nearest_player() != null and foes[0]._nearest_player().is_in_group("decoys"), "robots do not go for the decoy")
		p.cloak_timer = 0.05       # skip to the end of the cloak: the blade flash
	if f == 44 and id == "specter":
		_shot("%02d_%s_flash" % [idx + 1, id])
	if id == "dreadblaze":
		# the beam roars for longer than this test waits: picture it, then skip to its end (the Supernova)
		if f == 70:
			_shot("%02d_%s_beam" % [idx + 1, id])
			_expect(p.beam_timer > 0.0, "the Blaze Lance is not roaring")
			p.beam_timer = 0.02
		if f == 76:
			_shot("%02d_%s_nova" % [idx + 1, id])
	if id == "voltwing":
		# the dive is in the air for longer than this test waits: bring it down, then picture the strike
		if f == 64:
			_expect(p.diving, "Voltwing is not diving")
			p.height = 10.0
			p.vert_speed = -900.0
		if f == 70:
			_shot("%02d_%s_strike" % [idx + 1, id])
	if f == 80:
		_check(id)
	return false


func _hurt(i: int) -> int:
	return HP - foes[i].hp if is_instance_valid(foes[i]) else HP


func _check(id: String) -> void:
	var hurt: Array = []
	for i in foes.size():
		hurt.append(_hurt(i))
	print("%s (%s): robots lost %s" % [id, p.special, hurt])
	var ShieldArt = load("res://scripts/shield_art.gd")
	match id:
		"rustback":
			_expect(hurt[0] >= 4 and hurt[3] >= 4, "Ground Ripper should reach the robot 450 away")
			_expect(hurt[4] == 0, "Ground Ripper hit a robot behind")
		"sparrow":
			_expect(hurt[0] >= 3, "the dash did not hit the first robot")
			_expect(Mechs.DASH_POP_DAMAGE in hurt, "no sonic boom at the end of the dash: %s" % [hurt])
		"grunt":
			_expect(hurt[0] >= 3 and hurt[1] >= 3 and hurt[4] >= 3 and hurt[3] == 0, "Crater Slam area wrong")
		"stormcaller":
			var n := 0
			for h in hurt:
				n += 1 if h >= 4 else 0
			_expect(n == Mechs.STORM_TARGETS, "Storm Call struck %d robots, not %d" % [n, Mechs.STORM_TARGETS])
		"viper":
			_expect(hurt[0] >= 7 and hurt[2] == 0, "Twin Fang reach wrong")
			_expect(foes[0].burn_venom and foes[0].burn_timer > 0.0, "no venom after Twin Fang")
		"ironclad":
			_expect(p.shield_timer > 0.0 and not p.take_hit(10, 1.0), "Bulwark did not block")
			_expect(hurt[0] == Mechs.BULWARK_DAMAGE and hurt[4] == Mechs.BULWARK_DAMAGE and hurt[2] == 0, "Bulwark burst wrong")
			_expect(not ShieldArt.shell(p.sheet, p._shield_color()).is_empty(), "no Bulwark shell picture")
		"medic":
			_expect(hurt[0] > 0, "Life Drain took nothing")
		"phoenix":
			_expect(hurt[2] >= Mechs.PHOENIX_DAMAGE and hurt[4] >= Mechs.PHOENIX_DAMAGE and hurt[3] == 0, "Phoenix Rising ring wrong")
			_expect(foes[0].burn_timer > 0.0, "Phoenix Rising did not set robots alight")
		"specter":
			_expect(hurt[0] == Mechs.GHOST_FLASH_DAMAGE and hurt[4] == Mechs.GHOST_FLASH_DAMAGE and hurt[2] == 0, "blade flash wrong")
			_expect(get_node_count_in_group("decoys") == 0, "the decoy outlived the cloak")
		"leviathan":
			_expect(hurt[2] == Mechs.AEGIS_DAMAGE and hurt[4] == Mechs.AEGIS_DAMAGE and hurt[3] == 0, "Aegis burst wrong")
			var made: Array = ShieldArt.shell(p.sheet, p._shield_color())
			_expect(not made.is_empty(), "no Aegis shell picture")
			if not made.is_empty():
				# the shell must hug the body: see-through in the frame's corner, solid at the rim, lit over the hull
				var img: Image = made[0].get_image()
				var d: Dictionary = load("res://scripts/sprite_defs.gd").SHEETS[p.sheet]
				_expect(img.get_pixel(2, 2).a == 0.0, "the shell fills the corner: it is not body shaped")
				_expect(img.get_pixel(int(made[1]) + int(d.ox), int(made[1]) + int(d.h) / 2).a > 0.0, "the shell is empty over the hull")
		"rifttitan":
			_expect(hurt.max() >= Mechs.RIFT_DAMAGE or get_node_count_in_group("enemies") > 0, "Rift Storm did nothing")
		"colossus":
			_expect(hurt[2] == Mechs.TITANFALL_DAMAGE and hurt[4] == Mechs.TITANFALL_DAMAGE and hurt[3] == 0, "Titanfall area or damage wrong")
			_expect(foes[0].vert_speed == Mechs.TITANFALL_TOSS, "Titanfall did not throw the robot into the air")
			var slabs: Array = load("res://scripts/rock_art.gd").slabs()
			_expect(slabs.size() == 6 and slabs[0].get_height() > 40, "no slab pictures")
		"glacior":
			_expect(hurt.min() == Mechs.BLIZZARD_DAMAGE, "Absolute Zero missed a robot")
			_expect(foes[0].frozen > 0.0 and foes[0].ice_crystal, "a robot is not locked in a crystal")
			var crystals := 0
			for n in game.world.get_children():
				if n.get("kind") == "icecrystal":
					crystals += 1
			_expect(crystals == foes.size() * 2, "wrong number of crystal pictures: %d" % crystals)
			_expect(load("res://scripts/ice_art.gd").shards().size() == 6, "no crystal pictures")
		"dreadblaze":
			_expect(hurt[3] > Mechs.INFERNO_BURST_DAMAGE, "the Blaze Lance did not burn the robot ahead")
			_expect(hurt[4] >= Mechs.INFERNO_BURST_DAMAGE, "the Supernova did not hit the robot behind")
			_expect(p.scorch_timer > 0.0, "the road is not burning after the Supernova")
			var nova := 0
			for n in game.world.get_children():
				if str(n.get("kind")).begins_with("supernova"):
					nova += 1
			_expect(nova == 2, "wrong number of Supernova layers: %d" % nova)
			_expect(load("res://scripts/player_shot.gd").lance_reach(game) >= game.arena_right - game.arena_left, "the Blaze Lance does not reach across the playing area")
			var FlameArt = load("res://scripts/flame_art.gd")
			_expect(FlameArt.tongues().size() == 6 and FlameArt.beam().get_width() == 128, "no flame pictures")
		"shivertail":
			_expect(hurt[0] == Mechs.ICE_DASH_DAMAGE and hurt[2] == Mechs.ICE_DASH_DAMAGE, "Glacier Rush did not hit the robots it passed: %s" % [hurt])
			_expect(hurt[4] == 0, "Glacier Rush hit a robot behind")
			_expect(foes[0].frozen > 0.0 and foes[0].ice_crystal, "a robot it passed is not locked in a crystal")
			var ridge := 0
			for n in game.world.get_children():
				if n.get("kind") == "glacier_ridge":
					ridge += 1
			_expect(ridge == 2, "wrong number of ridge layers: %d" % ridge)
		"voltwing":
			_expect(hurt[0] >= Mechs.DIVE_DAMAGE and hurt[4] >= Mechs.DIVE_DAMAGE, "Thunder Dive did not strike the robots round it: %s" % [hurt])
			var layers := 0
			for n in game.world.get_children():
				if str(n.get("kind")).begins_with("thunder"):
					layers += 1
			_expect(layers >= 1, "no Thunder Dive picture")
		"inferno":
			_expect(hurt[3] >= Mechs.INFERNO_BURST_DAMAGE, "Eruption did not reach")
			_expect(p.scorch_timer > 0.0, "the road is not burning after Eruption")


func _expect(ok: bool, problem: String) -> void:
	if not ok:
		problems.append("%s: %s" % [list[idx], problem])


func _shot(name: String) -> void:
	if out == "":
		return
	await process_frame
	root.get_texture().get_image().save_png(out + "/" + name + ".png")
