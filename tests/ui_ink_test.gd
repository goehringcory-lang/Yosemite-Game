extends Node
## The menus' inks (UiInk) read well on every paper the UI art is painted with,
## and the painted art, the paper theme and the constants agree.
## Run: godot --headless --path . res://tests/ui_ink_test.tscn
## Exit code is the number of failed checks.

const LEAST := 4.5

var failures := 0


func check(cond: bool, what: String) -> void:
	print(("PASS  " if cond else "FAIL  ") + what)
	if not cond:
		failures += 1


func _ready() -> void:
	var inks := {"text": UiInk.TEXT, "headings": UiInk.HEADING, "quiet text": UiInk.DIM, "tab names": UiInk.TITLE,
		"done": UiInk.GOOD, "short of": UiInk.SHORT, "side quests": UiInk.GREEN, "favors": UiInk.BLUE}
	var papers := {"a panel": UiInk.PAPER, "a card": UiInk.CARD, "an open tab": UiInk.TAB, "a closed tab": UiInk.TAB_IDLE,
		"the chosen row": UiInk.PAPER.blend(UiInk.ROW)}
	for ink: String in inks:
		for paper: String in papers:
			var got := UiInkScan.contrast(inks[ink], papers[paper])
			check(got >= LEAST, "%s on %s reads well (%.1f to 1)" % [ink, paper, got])
	# the pictures hold the same papers
	for entry: Array in [["panel", 16, UiInk.PAPER], ["plaque", 16, UiInk.PAPER], ["float_card", 10, UiInk.PAPER], ["prompt_pill", 8, UiInk.PAPER],
			["card", 10, UiInk.CARD], ["tag", 6, UiInk.TAB], ["tab_idle", 6, UiInk.TAB_IDLE], ["slot", 10, UiInk.WELL]]:
		var image: Image = load("res://assets/ui/%s.png" % entry[0]).get_image()
		check(image.get_pixel(entry[1], entry[1]).to_html() == Color(entry[2]).to_html(), "%s.png is painted in its paper (run tools/ui/ui_art.tscn)" % entry[0])
	check(UiInk.PAPER_THEME.get_color("font_color", "Label").to_html() == UiInk.TEXT.to_html(), "paper.tres uses the text ink")
	# the scan sees a mistake each way, and nothing when the ink is right
	var card := PanelContainer.new()
	UiInk.on_paper(card)
	var label := Label.new()
	label.text = "Trail Mix"
	card.add_child(label)
	add_child(card)
	check(UiInkScan.scan(card).is_empty(), "plain words on paper pass")
	label.add_theme_color_override("font_color", Color("f5eee0"))
	check(UiInkScan.scan(card).size() == 1, "cream words on paper are caught")
	label.add_theme_color_override("font_color", UiInk.TEXT)
	card.theme = null
	check(UiInkScan.scan(card).size() == 1, "dark words off the paper are caught")
	print("\n%s: %d failure(s)" % ["OK" if failures == 0 else "FAILED", failures])
	get_tree().quit(failures)
