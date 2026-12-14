extends SceneTree
## Packs the PixelLab pictures of the Riftborn creatures (tendrilpod, broodegg, rift, skitterwing, spitbloat, shellback, riftbrute) into sprite sheets
## art/<kind>.png (layout in scripts/sprite_defs.gd).
## Raw frames: tools/pixellab/riftborn_<kind>/<anim>/frame_NNN.png (frame 0 of a take is the concept picture itself).
## All frames of a sheet are cropped to one common box around the creature; ox = the middle of the base.
##
## Run: godot --headless --path . --quit-after 600 -s tools/pack_riftborn_creatures.gd
## then: godot --headless --path . --import
## It prints the w / h / ox for sprite_defs.gd.

const SRC := "res://tools/pixellab/"
const OUT := "res://art/"

## sheet -> [raw folder, anims: [name, take folder, first frame, last frame]] in the order sprite_defs.gd lists them.
const PACKS := {
	"tendrilpod": {"dir": "riftborn_tendrilpod", "anims": [
		["idle", "idle", 1, 8], ["lash", "lash", 0, 8], ["spit", "spit", 0, 8], ["hurt", "hurt", 0, 4]]},
	"broodegg": {"dir": "riftborn_broodegg", "anims": [
		["idle", "idle", 1, 8], ["hurt", "hurt", 0, 4]]},
	"rift": {"dir": "riftborn_rift", "anims": [
		["idle", "idle", 1, 8]]},
	# the flyers and the shellback (second batch)
	"skitterwing": {"dir": "riftborn_skitterwing", "anims": [
		["idle", "idle", 1, 8], ["screech", "screech", 0, 6], ["swoop", "swoop", 0, 8], ["hurt", "hurt", 0, 4]]},
	"spitbloat": {"dir": "riftborn_spitbloat", "anims": [
		["idle", "idle", 1, 8], ["windup", "windup", 0, 8], ["spit", "spit", 0, 8], ["hurt", "hurt", 0, 4]]},
	"shellback": {"dir": "riftborn_shellback", "anims": [
		["idle", "walk", 0, 0], ["walk", "walk", 1, 8], ["windup", "windup", 0, 8], ["charge", "charge", 1, 8], ["hurt", "hurt", 0, 4]]},
	"riftbrute": {"dir": "riftborn_riftbrute", "anims": [
		["idle", "walk", 0, 0], ["walk", "walk", 1, 8], ["windup", "windup", 0, 8], ["slam", "slam", 0, 5],
		["throw", "throw", 0, 8], ["hurt", "hurt", 0, 4]]},
}
const PAD := 1


func _init() -> void:
	for sheet in PACKS:
		_pack(sheet)
	quit()


func _load(dir: String, anim: String, n: int) -> Image:
	var img := Image.load_from_file(ProjectSettings.globalize_path("%s%s/%s/frame_%03d.png" % [SRC, dir, anim, n]))
	img.convert(Image.FORMAT_RGBA8)
	return img


func _pack(sheet: String) -> void:
	var p: Dictionary = PACKS[sheet]
	var frames := []
	for a in p.anims:
		for n in range(a[2], a[3] + 1):
			frames.append(_load(p.dir, a[1], n))
	var box: Rect2i = frames[0].get_used_rect()
	for f in frames:
		box = box.merge(f.get_used_rect())
	box = box.grow(PAD)
	var ref_rect: Rect2i = frames[0].get_used_rect()
	var anchor_x := ref_rect.position.x + ref_rect.size.x / 2
	var w := box.size.x
	var h := box.size.y
	var out := Image.create(w * frames.size(), h, false, Image.FORMAT_RGBA8)
	for i in frames.size():
		out.blit_rect(frames[i], box, Vector2i(i * w, 0))
	out.save_png(ProjectSettings.globalize_path(OUT + sheet + ".png"))
	print("%s: w %d, h %d, ox %d, %d frames" % [sheet, w, h, anchor_x - box.position.x, frames.size()])
