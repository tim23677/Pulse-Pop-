class_name ShareCard
extends RefCounted
## Draws the picture that goes along with a shared result.

const SIZE := Vector2i(1080, 1080)
const PATH := "user://share_result.png"


## Returns the path of the PNG, or "" where nothing can be rendered (headless).
static func render(host: Node, title: String, score: String, detail: String, code: String) -> String:
	if DisplayServer.get_name() == "headless":
		return ""
	var viewport := SubViewport.new()
	viewport.size = SIZE
	viewport.render_target_update_mode = SubViewport.UPDATE_ONCE
	var back := ColorRect.new()
	back.color = Color("120c2e")
	back.size = Vector2(SIZE)
	viewport.add_child(back)
	var box := VBoxContainer.new()
	box.position = Vector2(60, 90)
	box.size = Vector2(960, 900)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 30)
	for line in [
		["PULSE POP", 110, UIKit.accent()],
		[title, 60, Color.WHITE],
		[score, 220, Color.WHITE],
		[detail, 46, Color(1, 1, 1, 0.75)],
		[code, 40, Color(1, 0.85, 0.3)]
	]:
		if line[0] == "":
			continue
		var label := UIKit.lbl(line[0], line[1], line[2])
		# the card has a fixed size, so the text size setting of this player does not apply
		label.add_theme_font_size_override("font_size", line[1])
		box.add_child(label)
	viewport.add_child(box)
	host.add_child(viewport)
	await RenderingServer.frame_post_draw
	# the player may have left the result screen meanwhile, which frees the viewport with it
	if not is_instance_valid(viewport):
		return ""
	var image := viewport.get_texture().get_image()
	viewport.queue_free()
	if image == null or image.save_png(PATH) != OK:
		return ""
	return PATH
