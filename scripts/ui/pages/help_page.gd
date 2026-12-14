class_name HelpPage
extends RefCounted
## How to play.


static func build(main: Control) -> Control:
	var p := Screens.page(main, "How to play")
	p[1].add_child(UIKit.btn("REPLAY TUTORIAL", UIKit.accent(), 110, 42, main.start_tutorial))
	var l := UIKit.lbl(
		Loc.paras(HelpTexts.RULES), 32, Color(1, 1, 1, 0.85), HORIZONTAL_ALIGNMENT_LEFT
	)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	p[1].add_child(l)
	p[1].add_child(UIKit.lbl("Special stones", 40, Color.WHITE))
	for sp in HelpTexts.SPECIALS:
		var c := UIKit.card()
		var v := UIKit.vbox(4)
		v.add_child(UIKit.lbl(sp[0], 34, UIKit.accent(), HORIZONTAL_ALIGNMENT_LEFT))
		var d := UIKit.lbl(sp[1], 28, Color(1, 1, 1, 0.75), HORIZONTAL_ALIGNMENT_LEFT)
		d.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		d.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		v.add_child(d)
		c.add_child(UIKit.pad(v, 14))
		p[1].add_child(c)
	return p[0]
