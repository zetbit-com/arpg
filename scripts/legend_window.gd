extends "res://scripts/map_window.gd"
## The book of legends (L): every legendary there is. Found once, its power can be put on what you wear, for shards.
## The book is shared by all characters. "find" = _build() of the map window is replaced.

const Legendaries := preload("res://scripts/legendaries.gd")
static var _page := "me"      # "" = everybody, a class, or "me" = the class of the hero


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_build()


func _build() -> void:
	for old in get_children():
		remove_child(old)
		old.queue_free()
	var shown: String = Save.info()["class"] if _page == "me" else _page
	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(center)
	var panel := _panel(Color(0.09, 0.07, 0.06, 0.98), Color(0.80, 0.46, 0.18), 22)
	center.add_child(panel)
	var list := VBoxContainer.new()
	list.add_theme_constant_override("separation", 10)
	panel.add_child(list)
	list.add_child(_text("Book of Legends      %d of %d found" % [Gear.known.size(), Legendaries.ITEMS.size()], 28, Legendaries.COLOR.lightened(0.3), true))
	list.add_child(_text("Every legendary you pick up is written here, for all your characters. Its power can be put on the item you wear, for %d shards. The stats of the item stay.      You have %d shard%s."
			% [Tuning.legend_cost, Gems.shards, "" if Gems.shards == 1 else "s"], 16, GREY, true))
	var tabs := HBoxContainer.new()
	tabs.alignment = BoxContainer.ALIGNMENT_CENTER
	tabs.add_theme_constant_override("separation", 8)
	list.add_child(tabs)
	for id: String in Tuning.classes.keys() + [""]:
		var tab := _button("Everybody" if id == "" else Tuning.classes[id].name, Color(0.50, 0.26, 0.08) if id == shown else Color(0.17, 0.15, 0.15), 18)
		tab.custom_minimum_size = Vector2(120, 38)
		tab.pressed.connect(func() -> void:
			_page = id
			_build.call_deferred())
		tabs.add_child(tab)
	var scroll := ScrollContainer.new()
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.custom_minimum_size = Vector2(1330, 590)
	list.add_child(scroll)
	var grid := GridContainer.new()
	grid.columns = 3
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 10)
	scroll.add_child(grid)
	for id: String in Legendaries.of_class(shown):
		grid.add_child(_entry(id))
	var button := _button("Close", Color(0.13, 0.25, 0.42), 20)
	button.pressed.connect(func() -> void: close.call())
	button.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	button.custom_minimum_size.x = 200
	list.add_child(button)


func _entry(id: String) -> Control:
	var info: Dictionary = Legendaries.ITEMS[id]
	var found: bool = Gear.known.has(id)
	var card := _panel(Color(0.17, 0.11, 0.07) if found else Color(0.09, 0.09, 0.10), Legendaries.COLOR.darkened(0.35) if found else Color(0.22, 0.22, 0.24), 12)
	card.custom_minimum_size = Vector2(430, 176)
	var list := VBoxContainer.new()
	card.add_child(list)
	list.add_child(_text(info.name, 20, Legendaries.COLOR.lightened(0.2) if found else Color(0.55, 0.55, 0.58)))
	list.add_child(_text(Gear.slot_text(id), 14, GREY))
	list.add_child(_text(info.text, 15, Color(0.95, 0.92, 0.88) if found else Color(0.52, 0.52, 0.55)))
	var space := Control.new()
	space.size_flags_vertical = Control.SIZE_EXPAND_FILL
	list.add_child(space)
	if not found:
		list.add_child(_text("Not found yet", 15, Color(0.45, 0.45, 0.48)))
		return card
	var problem: String = Gear.why_not(id)
	var button := _button("Put it on my %s   (%d shards)" % [Gear.slot_text(id).to_lower(), Tuning.legend_cost] if problem == "" else problem, Color(0.44, 0.22, 0.08), 16)
	button.custom_minimum_size.y = 34
	button.disabled = problem != ""
	button.pressed.connect(func() -> void:
		Gear.put_power(id)
		_build.call_deferred())
	list.add_child(button)
	return card
