extends TestCase
## Roadmap 66: the interface pass. The interface is laid out for 1600 × 900
## and scaled to the window, with a size option; it wears one look; the
## build menu shows portraits; the miracle bar's badges are alive; the
## menus, the HUD and the chronicle carry their small painted marks.


func test_the_interface_scales_to_the_window_with_a_size_option() -> void:
	check(str(ProjectSettings.get_setting("display/window/stretch/mode")) == "canvas_items", "the interface stretches with the window")
	check(str(ProjectSettings.get_setting("display/window/stretch/aspect")) == "expand", "and a wider window shows more, not black bars")
	check(int(ProjectSettings.get_setting("display/window/size/viewport_width")) == 1600, "laid out for 1600 wide")
	var before: Variant = Settings.values.get("ui_scale")
	check_near(float(before), 1.0, 0.001, "drawn at its own size by default")
	Settings.values.ui_scale = 1.25
	Settings.apply()
	check_near(tree.root.content_scale_factor, 1.25, 0.001, "the size option scales the whole interface")
	Settings.values.ui_scale = 3.0
	Settings.apply()
	check_near(tree.root.content_scale_factor, Settings.UI_SCALE_MAX, 0.001, "no larger than 150%")
	Settings.values.ui_scale = 0.2
	Settings.apply()
	check_near(tree.root.content_scale_factor, Settings.UI_SCALE_MIN, 0.001, "no smaller than 75%")
	Settings.values.ui_scale = before
	Settings.apply()


func test_one_look_for_every_panel_and_button() -> void:
	var theme := UiTheme.theme()
	check(theme == UiTheme.theme(), "the theme is built once")
	for type: String in ["PanelContainer", "HudPanel", "TooltipPanel"]:
		check(theme.has_stylebox("panel", type), "%s has a frame" % type)
	for state: String in ["normal", "hover", "pressed", "disabled"]:
		check(theme.has_stylebox(state, "Button"), "buttons are drawn %s" % state)
		check(theme.has_stylebox(state, "BadgeButton"), "the round buttons are drawn %s" % state)
	check(theme.has_stylebox("normal", "FeedLabel"), "the feed's lines sit on strips")
	check(theme.get_type_variation_base("HeadingLabel") == &"Label", "headings are labels")
	# Without the artist's frame, the placeholders are drawn in code.
	if UiTheme.art("panel.png") == null:
		check(UiTheme.panel_box() is UiTheme.FrameBox, "a drawn frame stands in for the panel")
	if UiTheme.art("button.png") == null:
		check(UiTheme.button_box("hover") is UiTheme.FrameBox, "and for the buttons")
	UiTheme.install()
	UiTheme.install()
	check(ThemeDB.get_default_theme().has_stylebox("normal", "FeedLabel"), "installed on every control in the game")


func test_every_building_has_a_portrait_and_a_line() -> void:
	var names := ["house", "field", "temple", "altar", "barracks", "nursery", "pest_house", "well", "idol",
		"woodcutters_camp", "quarry", "goat_pen", "archery_range", "brazier", "granary", "morgue", "watchtower",
		"gibbet", "fishing_hut", "shipyard", "torture_pit", "arena", "prison", "monument", "tenement", "graveyard", "hunting_lodge"]
	var portraits := BuildPortraits.new()
	add(portraits)
	for k: int in BuildingDefs.MENU.size():
		var kind: int = BuildingDefs.MENU[k]
		check(BuildPortraits.file_name(kind) == names[k] + ".png", "%s's portrait is %s.png (WI-70)" % [BuildingDefs.display_name(kind), names[k]])
		check(portraits.portrait(kind) != null, "%s has a portrait" % BuildingDefs.display_name(kind))
		check(Quips.building_summary(kind) != "", "%s says what it does" % BuildingDefs.display_name(kind))
	check(portraits.portrait(BuildingDefs.Kind.HOUSE) == portraits.portrait(BuildingDefs.Kind.HOUSE), "each is made once")
	if BuildPortraits.painted(BuildingDefs.Kind.HOUSE) == null:
		check(portraits.get_child_count() == BuildingDefs.MENU.size(), "rendered from the models where nothing is painted")


func test_the_build_menu_shows_a_portrait_with_its_cost_and_purpose() -> void:
	var player := Settlement.new()
	player.set_physics_process(false)
	add(player)
	var placer := BuildPlacer.new()
	placer.settlement = player
	add(placer)
	placer.open_menu()
	check(placer.menu_open, "B opens it")
	var buttons := placer.find_children("Build_*", "Button", true, false)
	check(buttons.size() == BuildingDefs.MENU.size(), "a button for every building (%d)" % buttons.size())
	check(buttons.all(func(b: Button) -> bool: return b.icon != null), "each with its thumbnail")
	placer.show_detail(BuildingDefs.Kind.GRANARY)
	check(placer.detail_kind == BuildingDefs.Kind.GRANARY, "hovering one shows it")
	var shown := placer.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)
	check(BuildingDefs.display_name(BuildingDefs.Kind.GRANARY) in shown, "by name")
	check(shown.any(func(t: String) -> bool: return t.begins_with(BuildingDefs.cost_text(BuildingDefs.Kind.GRANARY))), "with its cost")
	check(Quips.building_summary(BuildingDefs.Kind.GRANARY) in shown, "and what it does")
	placer.close_menu()


func test_the_miracle_badges_are_alive() -> void:
	var bar := MiracleBar.new()
	add(bar)
	var slot: MiracleBar.Slot = bar.slots[0]
	bar.show_slot(0, "1", "25", true, false)
	var start := slot.clock
	slot._process(0.5)
	check_near(slot.clock - start, 0.5, 0.001, "an affordable miracle's badge moves")
	bar.show_slot(0, "1", "25", false, false)
	start = slot.clock
	slot._process(0.5)
	check_near(slot.clock - start, 0.0, 0.001, "one that can't be paid for holds still")
	bar.show_slot(0, "1", "25", true, true)
	start = slot.clock
	slot._process(0.5)
	check_near(slot.clock - start, 0.5 * MiracleBar.IN_HAND_SPEED, 0.001, "and the one in hand runs faster")
	slot.clock = 1.0
	check(slot.frame() == 8, "the flipbook runs at 8 frames a second (%d)" % slot.frame())
	slot.clock = 2.0
	check(slot.frame() == 0, "and loops every two seconds")
	bar.flourish(MiracleDefs.BAR[3])
	check(bar.slots[3].flourish > 0.0, "a cast throws out a flourish from its badge")
	bar.slots[3]._process(MiracleBar.FLOURISH_TIME + 0.1)
	check(bar.slots[3].flourish == 0.0, "which is soon over")
	bar.flourish(MiracleDefs.Kind.CURSE_MADNESS)  # Not on the bar: nothing to do.
	var path := MiracleIcons.DIR + MiracleIcons.file_name(MiracleDefs.Kind.FIREBALL).get_basename() + "_anim.png"
	check(path.ends_with("fireball_anim.png"), "the sheets sit beside the icons (%s)" % path)
	check(slot._rim == UiTheme.art("badge.png"), "the badge sits in the painted rim when there is one")


func test_the_small_marks_have_placeholders() -> void:
	for kind: int in [Curse.Kind.BARREN, Curse.Kind.ILL_LUCK, Curse.Kind.MADNESS]:
		check(UiIcons.curse(kind) != null, "curse %d has an icon" % kind)
	for kind: int in Ceremony.MENU:
		check(UiIcons.ceremony(kind) != null, "%s has an icon" % Ceremony.display_name(kind))
	for s: int in 4:
		check(UiIcons.season(s) != null, "%s has a mark" % Seasons.NAMES[s])
	for key: String in Chronicle.TITLES:
		check(UiIcons.title(key) != null, "the title %s has a badge" % key)
	check(UiIcons.title("") == null, "no title, no badge")
	if not UiIcons.is_painted("season/0"):
		check(UiIcons.tint("season/0", UiIcons.SEASON_COLORS[0]) == UiIcons.SEASON_COLORS[0], "an inked mark is drawn in its colour")


func test_the_chronicle_shows_title_badges() -> void:
	var chronicle := Chronicle.new()
	chronicle.set_physics_process(false)
	add(chronicle)
	chronicle.add("Kwame, thrown three times and still walking: the Thrice-Thrown.", 2.0, "title_thrown", ["Kwame"], "")
	chronicle.add("The plague has taken 5.", 1.0, "tally_plague")
	var scroll := RichTextLabel.new()
	scroll.bbcode_enabled = true
	add(scroll)
	GameMenu.fill_chronicle(scroll, chronicle)
	var text := scroll.get_parsed_text()
	check(text.contains("Thrice-Thrown") and text.contains("plague"), "everything is written on the scroll")
	check(text.contains("The worst of it"), "the worst first")


func test_the_help_starts_folded_behind_a_note() -> void:
	var hud = load("res://scripts/ui/hud.gd").new()
	add(hud)
	hud.set_process(false)
	var panel: Control = hud.get_node("HelpPanel")
	var hint: Control = hud.get_node("HelpHint")
	check(not panel.visible and hint.visible, "the island shows at the start, with a note saying how to see the controls")
	hud.show_help(true)
	check(panel.visible and not hint.visible, "H opens the help")
	check(panel.get_index() > hud._feed.get_index(), "and it sits over the feed")
	hud.show_help(false)
	check(not panel.visible and hint.visible, "and folds it away again")
