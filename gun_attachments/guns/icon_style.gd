extends RefCounted
## v0.17: makes a rendered shop / bag icon look like the game's own. Shared by Gun Attachments
## (attachment icons) and its guns (gun and ammo icons); called as a static function on this script.
## - Every icon: drawn again at WORK_PX (the game's icons are small, with sharp, chunky pixels), hard
##   edges (no soft alpha), then scaled up by OUT_SCALE with sharp pixels.
## - Guns and attachments: muted (less colour, no bright highlights), no outline, like the game's guns.
## - Ammo: saturated and bright, with a 1 px black outline, like the game's rounds and shells.

const WORK_PX := 48
const OUT_SCALE := 2                    # 96 px icons, 2 px blocks
const GUN_SAT := 0.7                    # x colour
const GUN_FLOOR := 0.10                 # brightness is mapped to FLOOR + v * RANGE (no white highlights)
const GUN_RANGE := 0.62
const AMMO_SAT := 1.6
const AMMO_BRIGHT := 1.25


static func style(img: Image, ammo: bool) -> Image:
	if img == null or img.is_empty():
		return img
	var out := img.duplicate() as Image
	if out.is_compressed():
		return img
	out.convert(Image.FORMAT_RGBA8)
	out.resize(WORK_PX, WORK_PX, Image.INTERPOLATE_BILINEAR)
	for y in WORK_PX:
		for x in WORK_PX:
			var c := out.get_pixel(x, y)
			if c.a < 0.5:
				out.set_pixel(x, y, Color(0.0, 0.0, 0.0, 0.0))
				continue
			c.a = 1.0
			if ammo:
				c = Color.from_hsv(c.h, minf(1.0, c.s * AMMO_SAT), minf(1.0, c.v * AMMO_BRIGHT))
			else:
				c = Color.from_hsv(c.h, c.s * GUN_SAT, GUN_FLOOR + c.v * GUN_RANGE)
			out.set_pixel(x, y, c)
	if ammo:
		var src := out.duplicate() as Image
		for y in WORK_PX:
			for x in WORK_PX:
				if src.get_pixel(x, y).a > 0.5:
					continue
				for d: Vector2i in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
					var q := Vector2i(x, y) + d
					if q.x >= 0 and q.y >= 0 and q.x < WORK_PX and q.y < WORK_PX and src.get_pixelv(q).a > 0.5:
						out.set_pixel(x, y, Color(0.0, 0.0, 0.0, 1.0))
						break
	out.resize(WORK_PX * OUT_SCALE, WORK_PX * OUT_SCALE, Image.INTERPOLATE_NEAREST)
	return out


# The same for a texture: a new ImageTexture, or the one given if it can't be read.
static func styled(tex: Texture2D, ammo: bool) -> Texture2D:
	if tex == null:
		return tex
	var img := tex.get_image()
	if img == null or img.is_empty():
		return tex
	var out := style(img, ammo)
	return ImageTexture.create_from_image(out) if out != null and out != img else tex
