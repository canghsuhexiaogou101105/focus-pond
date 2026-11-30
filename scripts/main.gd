extends Control

const SAVE_PATH := "user://focus_pond_save.json"
const PIXEL_FONT_PATH := "res://assets/fonts/fusion-pixel-12px-proportional-zh_hans.woff2"
const DURATION_OPTIONS := [30, 60]
const TASK_LIMIT := 12
const TREE_MAX_LEVEL := 6

const INK := Color("#21383b")
const INK_SOFT := Color("#496062")
const PAPER := Color("#f3e8ce")
const PAPER_DARK := Color("#e4d4b3")
const PAPER_LIGHT := Color("#fbf4e2")
const CORAL := Color("#d86250")
const CORAL_DARK := Color("#b64d40")
const MINT := Color("#68a88c")
const MINT_DARK := Color("#477b68")
const MINT_LIGHT := Color("#d6e5c8")
const GOLD := Color("#d8aa50")
const APP_BG := Color("#18343a")

const FISH_CATALOG := [
	{
		"name": "小银鱼",
		"rarity": "常见",
		"length": "11 cm",
		"color": "#b9d7d3",
		"note": "在水面的第一束光里醒来。",
	},
	{
		"name": "橙尾鲫",
		"rarity": "常见",
		"length": "16 cm",
		"color": "#e7a451",
		"note": "看起来比你还懂慢慢地生活。",
	},
	{
		"name": "青苔鳟",
		"rarity": "少见",
		"length": "22 cm",
		"color": "#6d9f76",
		"note": "从水草深处带来一小片安静。",
	},
	{
		"name": "晚霞鲤",
		"rarity": "少见",
		"length": "28 cm",
		"color": "#e47762",
		"note": "鳞片像落日留在水上的余温。",
	},
	{
		"name": "月光鳅",
		"rarity": "稀有",
		"length": "19 cm",
		"color": "#a7cbd3",
		"note": "只在足够专注的时候靠近岸边。",
	},
	{
		"name": "金斑鱼",
		"rarity": "稀有",
		"length": "31 cm",
		"color": "#e5c15a",
		"note": "今天的小池塘，把最好的一条留给了你。",
	},
]

var tasks: Array = []
var fish_count := 0
var last_fish_name := "还没有鱼获"
var last_fish_color := Color("#a7cbd3")

var focus_duration_seconds := 60
var focus_active := false
var focus_end_unix := 0
var remaining_seconds := 60.0
var catch_active := false
var catch_elapsed := 0.0
var catch_card_shown := false
var current_fish: Dictionary = {}
var always_on_top := true
var is_web := OS.has_feature("web")

var _pending_catch := false
var _last_timer_second := -1
var _ui_ready := false

var pond_view: PondView
var sidebar: PanelContainer
var wide_layout: HBoxContainer
var narrow_layout: VBoxContainer
var mobile_nav: PanelContainer
var pond_tab: Button
var tasks_tab: Button
var tree_view: TreeView
var fish_icon: FishIcon
var focus_status_label: Label
var focus_timer_label: Label
var duration_buttons: Array[Button] = []
var cast_button: Button
var pond_fish_count_label: Label
var task_list: VBoxContainer
var task_input: LineEdit
var task_progress_label: Label
var tree_caption_label: Label
var task_empty_label: Label
var fish_count_label: Label
var last_fish_label: Label
var catch_card: PanelContainer
var catch_name_label: Label
var catch_meta_label: Label
var catch_note_label: Label
var pin_button: Button
var narrow_mode := false
var mobile_view := "pond"


func _ready() -> void:
	if not is_web:
		get_window().min_size = Vector2i(920, 560)
	get_window().title = "专注鱼塘 · 桌面陪伴"
	_load_state()
	call_deferred("_apply_window_mode")
	_build_ui()
	_ui_ready = true
	_refresh_all()
	_apply_responsive_layout()
	if _pending_catch:
		_pending_catch = false
		call_deferred("_complete_focus", true)


func _process(delta: float) -> void:
	if focus_active:
		var seconds_left := maxf(float(focus_end_unix - int(Time.get_unix_time_from_system())), 0.0)
		remaining_seconds = seconds_left
		if seconds_left <= 0.0:
			_complete_focus()
		else:
			var display_second := ceili(seconds_left)
			if display_second != _last_timer_second:
				_last_timer_second = display_second
				_refresh_focus_ui()

	if catch_active:
		catch_elapsed += delta
		if not catch_card_shown and catch_elapsed >= 0.75:
			_show_catch_card()
		if catch_card_shown and catch_elapsed >= 4.8:
			_finish_catch_flow()


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), APP_BG)
	for y in range(0, int(size.y), 18):
		for x in range((y / 18 as int) % 2 * 18, int(size.x), 36):
			draw_rect(Rect2(x, y, 2, 2), Color(0.53, 0.73, 0.67, 0.08))
	draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Color("#0b2024"), false, 2.0)
	draw_rect(Rect2(4, 4, size.x - 8, size.y - 8), Color(0.47, 0.68, 0.60, 0.24), false, 1.0)


func _build_ui() -> void:
	var ui_theme := Theme.new()
	ui_theme.default_font_size = 12
	var pixel_font := load(PIXEL_FONT_PATH)
	if pixel_font is Font:
		ui_theme.default_font = pixel_font
	theme = ui_theme
	resized.connect(_on_root_resized)
	queue_redraw()

	var outer := MarginContainer.new()
	outer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	outer.add_theme_constant_override("margin_left", 10)
	outer.add_theme_constant_override("margin_top", 10)
	outer.add_theme_constant_override("margin_right", 10)
	outer.add_theme_constant_override("margin_bottom", 10)
	add_child(outer)

	var shell := VBoxContainer.new()
	shell.add_theme_constant_override("separation", 8)
	outer.add_child(shell)
	_build_title_bar(shell)
	_build_mobile_nav(shell)

	wide_layout = HBoxContainer.new()
	wide_layout.add_theme_constant_override("separation", 14)
	wide_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	shell.add_child(wide_layout)

	narrow_layout = VBoxContainer.new()
	narrow_layout.add_theme_constant_override("separation", 8)
	narrow_layout.size_flags_vertical = Control.SIZE_EXPAND_FILL
	narrow_layout.visible = false
	shell.add_child(narrow_layout)

	pond_view = PondView.new()
	pond_view.custom_minimum_size = Vector2(520, 500)
	pond_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pond_view.size_flags_vertical = Control.SIZE_EXPAND_FILL
	wide_layout.add_child(pond_view)

	_build_pond_hud()
	_build_catch_card()

	sidebar = PanelContainer.new()
	sidebar.custom_minimum_size = Vector2(332, 0)
	sidebar.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	sidebar.add_theme_stylebox_override("panel", _panel_style(PAPER, INK, 3, 0))
	wide_layout.add_child(sidebar)
	_build_sidebar()


func _build_mobile_nav(parent: Control) -> void:
	mobile_nav = PanelContainer.new()
	mobile_nav.visible = false
	mobile_nav.add_theme_stylebox_override("panel", _panel_style(Color("#203a3d"), Color("#0b2024"), 2, 0))
	parent.add_child(mobile_nav)

	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 4)
	margin.add_theme_constant_override("margin_top", 4)
	margin.add_theme_constant_override("margin_right", 4)
	margin.add_theme_constant_override("margin_bottom", 4)
	mobile_nav.add_child(margin)

	var tabs := HBoxContainer.new()
	tabs.add_theme_constant_override("separation", 4)
	margin.add_child(tabs)

	var group := ButtonGroup.new()
	pond_tab = Button.new()
	pond_tab.text = "池塘"
	pond_tab.toggle_mode = true
	pond_tab.button_group = group
	pond_tab.button_pressed = true
	pond_tab.custom_minimum_size = Vector2(0, 34)
	pond_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	pond_tab.focus_mode = Control.FOCUS_NONE
	_style_button(pond_tab, MINT, Color("#fff8e8"), MINT_LIGHT, MINT_DARK)
	pond_tab.pressed.connect(_show_mobile_view.bind("pond"))
	tabs.add_child(pond_tab)

	tasks_tab = Button.new()
	tasks_tab.text = "今日任务"
	tasks_tab.toggle_mode = true
	tasks_tab.button_group = group
	tasks_tab.custom_minimum_size = Vector2(0, 34)
	tasks_tab.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	tasks_tab.focus_mode = Control.FOCUS_NONE
	_style_button(tasks_tab, Color("#f3e8ce"), INK, Color("#fffaf0"), CORAL_DARK)
	tasks_tab.pressed.connect(_show_mobile_view.bind("tasks"))
	tabs.add_child(tasks_tab)


func _build_title_bar(parent: Control) -> void:
	var bar := PanelContainer.new()
	bar.custom_minimum_size = Vector2(0, 32)
	bar.add_theme_stylebox_override("panel", _panel_style(Color("#142a2f"), Color("#0b2024"), 2, 0))
	parent.add_child(bar)

	var row_margin := MarginContainer.new()
	row_margin.add_theme_constant_override("margin_left", 8)
	row_margin.add_theme_constant_override("margin_top", 2)
	row_margin.add_theme_constant_override("margin_right", 3)
	row_margin.add_theme_constant_override("margin_bottom", 2)
	bar.add_child(row_margin)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row_margin.add_child(row)

	var title := _make_label("▦ FOCUS POND", 12, Color("#edf1d8"))
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	title.custom_minimum_size.x = 112
	row.add_child(title)

	var divider := ColorRect.new()
	divider.color = Color("#42635e")
	divider.custom_minimum_size = Vector2(2, 16)
	divider.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(divider)

	var drag_area := Control.new()
	drag_area.name = "DragArea"
	drag_area.mouse_filter = Control.MOUSE_FILTER_STOP
	drag_area.mouse_default_cursor_shape = Control.CURSOR_DRAG
	drag_area.tooltip_text = "拖动窗口"
	drag_area.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	drag_area.gui_input.connect(_on_title_drag_input)
	row.add_child(drag_area)

	pin_button = Button.new()
	pin_button.text = "置顶 ON" if always_on_top else "置顶 OFF"
	pin_button.tooltip_text = "切换窗口置顶"
	pin_button.toggle_mode = true
	pin_button.button_pressed = always_on_top
	pin_button.custom_minimum_size = Vector2(72, 24)
	pin_button.focus_mode = Control.FOCUS_NONE
	pin_button.add_theme_font_size_override("font_size", 12)
	_style_button(pin_button, Color("#2b4e4d"), Color("#edf1d8"), Color("#3d6b62"), CORAL_DARK)
	pin_button.pressed.connect(_toggle_always_on_top)
	row.add_child(pin_button)

	var minimize_button := Button.new()
	minimize_button.text = "—"
	minimize_button.tooltip_text = "最小化"
	minimize_button.custom_minimum_size = Vector2(28, 24)
	minimize_button.focus_mode = Control.FOCUS_NONE
	_style_button(minimize_button, Color("#203a3d"), Color("#dce8cf"), Color("#365b58"), MINT_DARK)
	minimize_button.pressed.connect(_minimize_window)
	row.add_child(minimize_button)

	var close_button := Button.new()
	close_button.text = "×"
	close_button.tooltip_text = "关闭"
	close_button.custom_minimum_size = Vector2(28, 24)
	close_button.focus_mode = Control.FOCUS_NONE
	_style_button(close_button, Color("#203a3d"), Color("#f4ded0"), Color("#7a423b"), CORAL_DARK)
	close_button.pressed.connect(_close_window)
	row.add_child(close_button)

	if is_web:
		pin_button.visible = false
		minimize_button.visible = false
		close_button.visible = false
		var web_badge := _make_label("WEB", 12, Color("#a9cbb8"))
		web_badge.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		row.add_child(web_badge)


func _build_pond_hud() -> void:
	var header := VBoxContainer.new()
	header.position = Vector2(24, 20)
	header.add_theme_constant_override("separation", -1)
	pond_view.add_child(header)

	var eyebrow := _make_label("SMALL POND · FOCUS COMPANION", 10, Color("#48615f"))
	eyebrow.add_theme_constant_override("outline_size", 2)
	eyebrow.add_theme_color_override("font_outline_color", Color(0.93, 0.91, 0.78, 0.55))
	header.add_child(eyebrow)

	var title := _make_label("专注鱼塘", 30, INK)
	title.add_theme_constant_override("outline_size", 5)
	title.add_theme_color_override("font_outline_color", Color(0.94, 0.91, 0.77, 0.90))
	header.add_child(title)

	var subtitle := _make_label("今天也留一点时间给自己。", 12, INK_SOFT)
	subtitle.add_theme_constant_override("outline_size", 3)
	subtitle.add_theme_color_override("font_outline_color", Color(0.94, 0.91, 0.77, 0.82))
	header.add_child(subtitle)

	var fish_tag := PanelContainer.new()
	fish_tag.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	fish_tag.offset_left = -115
	fish_tag.offset_top = 21
	fish_tag.offset_right = -22
	fish_tag.offset_bottom = 51
	fish_tag.add_theme_stylebox_override("panel", _panel_style(Color(0.94, 0.91, 0.78, 0.80), INK, 2, 0))
	pond_view.add_child(fish_tag)

	pond_fish_count_label = _make_label("鱼篓 · 0", 12, INK)
	pond_fish_count_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pond_fish_count_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fish_tag.add_child(pond_fish_count_label)

	var focus_dock := PanelContainer.new()
	focus_dock.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	focus_dock.offset_left = 20
	focus_dock.offset_top = -126
	focus_dock.offset_right = -20
	focus_dock.offset_bottom = -18
	focus_dock.add_theme_stylebox_override("panel", _panel_style(Color(0.96, 0.92, 0.82, 0.97), INK, 3, 0))
	pond_view.add_child(focus_dock)

	var dock_margin := MarginContainer.new()
	dock_margin.add_theme_constant_override("margin_left", 13)
	dock_margin.add_theme_constant_override("margin_top", 9)
	dock_margin.add_theme_constant_override("margin_right", 11)
	dock_margin.add_theme_constant_override("margin_bottom", 9)
	focus_dock.add_child(dock_margin)

	var dock_box := VBoxContainer.new()
	dock_box.add_theme_constant_override("separation", 5)
	dock_margin.add_child(dock_box)

	var status_row := HBoxContainer.new()
	status_row.add_theme_constant_override("separation", 10)
	dock_box.add_child(status_row)

	focus_status_label = _make_label("等一条鱼，也等一段安静", 12, CORAL_DARK)
	focus_status_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	focus_status_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	focus_status_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	focus_status_label.clip_text = true
	status_row.add_child(focus_status_label)

	focus_timer_label = _make_label("01:00", 24, INK)
	focus_timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	focus_timer_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	status_row.add_child(focus_timer_label)

	var controls := HBoxContainer.new()
	controls.add_theme_constant_override("separation", 6)
	dock_box.add_child(controls)

	var duration_caption := _make_label("专注", 12, INK_SOFT)
	duration_caption.custom_minimum_size.x = 34
	controls.add_child(duration_caption)

	var duration_group := ButtonGroup.new()
	for duration_seconds in DURATION_OPTIONS:
		var duration_button := Button.new()
		duration_button.text = _duration_label(duration_seconds)
		duration_button.toggle_mode = true
		duration_button.button_group = duration_group
		duration_button.custom_minimum_size = Vector2(54, 34)
		duration_button.focus_mode = Control.FOCUS_NONE
		_style_button(duration_button, PAPER_LIGHT, INK, MINT_LIGHT, MINT_DARK)
		duration_button.pressed.connect(_select_duration.bind(duration_seconds))
		controls.add_child(duration_button)
		duration_buttons.append(duration_button)

	cast_button = Button.new()
	cast_button.text = "甩杆 · 开始专注"
	cast_button.custom_minimum_size = Vector2(150, 36)
	cast_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cast_button.focus_mode = Control.FOCUS_NONE
	_style_button(cast_button, CORAL, Color("#fff8e8"), CORAL_DARK, GOLD)
	cast_button.pressed.connect(_on_cast_pressed)
	controls.add_child(cast_button)


func _build_catch_card() -> void:
	catch_card = PanelContainer.new()
	catch_card.set_anchors_preset(Control.PRESET_CENTER)
	catch_card.offset_left = -150
	catch_card.offset_top = -115
	catch_card.offset_right = 150
	catch_card.offset_bottom = 115
	catch_card.z_index = 20
	catch_card.visible = false
	catch_card.mouse_filter = Control.MOUSE_FILTER_STOP
	catch_card.add_theme_stylebox_override("panel", _panel_style(PAPER_LIGHT, INK, 4, 0))
	pond_view.add_child(catch_card)

	var card_margin := MarginContainer.new()
	card_margin.add_theme_constant_override("margin_left", 18)
	card_margin.add_theme_constant_override("margin_top", 14)
	card_margin.add_theme_constant_override("margin_right", 18)
	card_margin.add_theme_constant_override("margin_bottom", 14)
	catch_card.add_child(card_margin)

	var card_box := VBoxContainer.new()
	card_box.add_theme_constant_override("separation", 6)
	card_margin.add_child(card_box)

	var catch_eyebrow := _make_label("A LITTLE CATCH", 12, CORAL_DARK)
	catch_eyebrow.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(catch_eyebrow)

	fish_icon = FishIcon.new()
	fish_icon.custom_minimum_size = Vector2(120, 56)
	fish_icon.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card_box.add_child(fish_icon)

	catch_name_label = _make_label("今日鱼获", 24, INK)
	catch_name_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(catch_name_label)

	catch_meta_label = _make_label("", 12, MINT_DARK)
	catch_meta_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	card_box.add_child(catch_meta_label)

	catch_note_label = _make_label("", 12, INK_SOFT)
	catch_note_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	catch_note_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	card_box.add_child(catch_note_label)

	var collect_button := Button.new()
	collect_button.text = "收进鱼篓"
	collect_button.custom_minimum_size = Vector2(0, 34)
	collect_button.focus_mode = Control.FOCUS_NONE
	_style_button(collect_button, MINT, Color("#fff8e8"), MINT_DARK, GOLD)
	collect_button.pressed.connect(_finish_catch_flow)
	card_box.add_child(collect_button)


func _build_sidebar() -> void:
	var margin := MarginContainer.new()
	margin.add_theme_constant_override("margin_left", 17)
	margin.add_theme_constant_override("margin_top", 16)
	margin.add_theme_constant_override("margin_right", 17)
	margin.add_theme_constant_override("margin_bottom", 14)
	sidebar.add_child(margin)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	margin.add_child(box)

	var heading_row := HBoxContainer.new()
	box.add_child(heading_row)

	var heading := _make_label("今日任务", 24, INK)
	heading.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(heading)

	var date_label := _make_label(_display_date(), 12, INK_SOFT)
	date_label.vertical_alignment = VERTICAL_ALIGNMENT_BOTTOM
	date_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	date_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	heading_row.add_child(date_label)

	box.add_child(_rule(PAPER_DARK))

	var progress_row := HBoxContainer.new()
	box.add_child(progress_row)

	task_progress_label = _make_label("完成了 0 / 0 件小事", 12, INK_SOFT)
	task_progress_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	progress_row.add_child(task_progress_label)

	tree_caption_label = _make_label("小树 · 幼芽", 12, MINT_DARK)
	tree_caption_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	progress_row.add_child(tree_caption_label)

	tree_view = TreeView.new()
	tree_view.custom_minimum_size = Vector2(0, 150)
	tree_view.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_child(tree_view)

	box.add_child(_rule(Color(0.70, 0.61, 0.44, 0.30)))

	var input_row := HBoxContainer.new()
	input_row.add_theme_constant_override("separation", 7)
	box.add_child(input_row)

	task_input = LineEdit.new()
	task_input.placeholder_text = "写下一件今天想完成的小事…"
	task_input.max_length = 52
	task_input.custom_minimum_size = Vector2(0, 38)
	task_input.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_input.clear_button_enabled = true
	task_input.add_theme_font_size_override("font_size", 12)
	task_input.add_theme_color_override("font_color", INK)
	task_input.add_theme_color_override("font_placeholder_color", Color(0.36, 0.43, 0.42, 0.58))
	task_input.add_theme_stylebox_override("normal", _input_style(PAPER_LIGHT, Color(0.47, 0.53, 0.44, 0.45)))
	task_input.add_theme_stylebox_override("focus", _input_style(Color("#fffaf0"), MINT_DARK, 2))
	task_input.text_submitted.connect(_on_task_submitted)
	input_row.add_child(task_input)

	var add_button := Button.new()
	add_button.text = "添加"
	add_button.custom_minimum_size = Vector2(53, 38)
	add_button.focus_mode = Control.FOCUS_NONE
	_style_button(add_button, MINT, Color("#fff8e8"), MINT_DARK, GOLD)
	add_button.pressed.connect(_add_task_from_input)
	input_row.add_child(add_button)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(0, 116)
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_AUTO
	box.add_child(scroll)

	task_list = VBoxContainer.new()
	task_list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	task_list.add_theme_constant_override("separation", 6)
	scroll.add_child(task_list)

	box.add_child(_rule(PAPER_DARK))

	var footer := HBoxContainer.new()
	box.add_child(footer)

	fish_count_label = _make_label("鱼篓 0 条", 12, INK)
	fish_count_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(fish_count_label)

	last_fish_label = _make_label("最近：还没有鱼获", 11, INK_SOFT)
	last_fish_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	last_fish_label.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	last_fish_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	footer.add_child(last_fish_label)


func _refresh_all() -> void:
	if not _ui_ready:
		return
	_refresh_focus_ui()
	_refresh_task_ui()
	_refresh_fish_ui()


func _on_root_resized() -> void:
	queue_redraw()
	if _ui_ready:
		_apply_responsive_layout()


func _apply_responsive_layout() -> void:
	if not is_instance_valid(wide_layout) or not is_instance_valid(narrow_layout):
		return

	var should_use_narrow := size.x < 760.0
	if should_use_narrow and pond_view.get_parent() != narrow_layout:
		wide_layout.remove_child(pond_view)
		wide_layout.remove_child(sidebar)
		narrow_layout.add_child(pond_view)
		narrow_layout.add_child(sidebar)
	elif not should_use_narrow and pond_view.get_parent() != wide_layout:
		narrow_layout.remove_child(pond_view)
		narrow_layout.remove_child(sidebar)
		wide_layout.add_child(pond_view)
		wide_layout.add_child(sidebar)

	narrow_mode = should_use_narrow
	mobile_nav.visible = narrow_mode
	wide_layout.visible = not narrow_mode
	narrow_layout.visible = narrow_mode

	pond_view.custom_minimum_size = Vector2(0, 0) if narrow_mode else Vector2(520, 500)
	sidebar.custom_minimum_size = Vector2(0, 0) if narrow_mode else Vector2(332, 0)
	pond_view.visible = not narrow_mode or mobile_view == "pond"
	sidebar.visible = not narrow_mode or mobile_view == "tasks"

	if cast_button:
		cast_button.custom_minimum_size.x = 112 if narrow_mode else 150
	for button in duration_buttons:
		button.custom_minimum_size.x = 48 if narrow_mode else 54


func _show_mobile_view(view_name: String) -> void:
	mobile_view = view_name
	pond_tab.button_pressed = view_name == "pond"
	tasks_tab.button_pressed = view_name == "tasks"
	_apply_responsive_layout()


func _refresh_focus_ui() -> void:
	if not is_instance_valid(pond_view):
		return
	if catch_active:
		focus_status_label.text = "水面有动静，等它咬稳…"
		focus_timer_label.text = "上鱼中"
		cast_button.text = "正在上鱼"
		cast_button.disabled = true
	elif focus_active:
		var seconds := maxi(int(ceil(remaining_seconds)), 0)
		focus_status_label.text = "正在专注 · 把这一小段时间留给当下"
		focus_timer_label.text = _format_seconds(seconds)
		cast_button.text = "专注中 · %s" % _duration_label(focus_duration_seconds)
		cast_button.disabled = true
	else:
		focus_status_label.text = "等一条鱼，也等一段安静"
		focus_timer_label.text = _duration_clock(focus_duration_seconds)
		cast_button.text = "甩杆 · 开始专注"
		cast_button.disabled = false

	for index in range(duration_buttons.size()):
		duration_buttons[index].disabled = focus_active or catch_active
		duration_buttons[index].button_pressed = DURATION_OPTIONS[index] == focus_duration_seconds

	pond_view.set_focus_state(focus_active, remaining_seconds, focus_duration_seconds)
	pond_view.set_fish_count(fish_count)


func _refresh_task_ui() -> void:
	if not is_instance_valid(task_list):
		return
	for child in task_list.get_children():
		task_list.remove_child(child)
		child.queue_free()

	var completed := _completed_task_count()
	task_progress_label.text = "完成了 %d / %d 件小事" % [completed, tasks.size()]
	tree_caption_label.text = "小树 · %s" % _tree_stage_name(completed)
	tree_view.set_level(mini(completed, TREE_MAX_LEVEL))

	if tasks.is_empty():
		task_empty_label = _make_label("今天还没有任务。\n先写下一件很小、很容易开始的事。", 12, Color(0.31, 0.39, 0.38, 0.60))
		task_empty_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		task_empty_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		task_empty_label.custom_minimum_size = Vector2(0, 76)
		task_list.add_child(task_empty_label)
	else:
		for task in tasks:
			task_list.add_child(_build_task_row(task))


func _build_task_row(task: Dictionary) -> Control:
	var row := PanelContainer.new()
	row.add_theme_stylebox_override("panel", _panel_style(Color(0.98, 0.94, 0.84, 0.88), Color(0.54, 0.51, 0.40, 0.20), 1, 0))

	var row_margin := MarginContainer.new()
	row_margin.add_theme_constant_override("margin_left", 7)
	row_margin.add_theme_constant_override("margin_top", 5)
	row_margin.add_theme_constant_override("margin_right", 5)
	row_margin.add_theme_constant_override("margin_bottom", 5)
	row.add_child(row_margin)

	var content := HBoxContainer.new()
	content.add_theme_constant_override("separation", 7)
	row_margin.add_child(content)

	var done := bool(task.get("done", false))
	var check_button := Button.new()
	check_button.text = "✓" if done else ""
	check_button.toggle_mode = true
	check_button.button_pressed = done
	check_button.custom_minimum_size = Vector2(25, 25)
	check_button.focus_mode = Control.FOCUS_NONE
	_style_button(check_button, PAPER_LIGHT if not done else MINT, INK, MINT_LIGHT, MINT_DARK)
	check_button.pressed.connect(_toggle_task.bind(str(task.get("id", ""))))
	content.add_child(check_button)

	var label := _make_label(str(task.get("text", "")), 12, INK if not done else Color(0.39, 0.46, 0.42, 0.62))
	label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	content.add_child(label)

	var delete_button := Button.new()
	delete_button.text = "×"
	delete_button.tooltip_text = "删除任务"
	delete_button.custom_minimum_size = Vector2(25, 25)
	delete_button.focus_mode = Control.FOCUS_NONE
	delete_button.add_theme_font_size_override("font_size", 18)
	delete_button.add_theme_color_override("font_color", Color(0.35, 0.42, 0.40, 0.54))
	delete_button.add_theme_color_override("font_hover_color", CORAL_DARK)
	delete_button.add_theme_stylebox_override("normal", StyleBoxEmpty.new())
	delete_button.add_theme_stylebox_override("hover", _panel_style(Color(0.91, 0.74, 0.64, 0.25), Color.TRANSPARENT, 0, 0))
	delete_button.add_theme_stylebox_override("pressed", _panel_style(Color(0.91, 0.74, 0.64, 0.38), Color.TRANSPARENT, 0, 0))
	delete_button.pressed.connect(_delete_task.bind(str(task.get("id", ""))))
	content.add_child(delete_button)

	return row


func _refresh_fish_ui() -> void:
	if not is_instance_valid(fish_count_label):
		return
	fish_count_label.text = "鱼篓 %d 条" % fish_count
	last_fish_label.text = "最近：%s" % last_fish_name
	pond_fish_count_label.text = "鱼篓 · %d" % fish_count
	pond_view.set_fish_count(fish_count)


func _select_duration(duration_seconds: int) -> void:
	if focus_active or catch_active:
		return
	focus_duration_seconds = duration_seconds
	remaining_seconds = float(duration_seconds)
	for index in range(duration_buttons.size()):
		duration_buttons[index].button_pressed = DURATION_OPTIONS[index] == duration_seconds
	_refresh_focus_ui()
	_save_state()


func _on_cast_pressed() -> void:
	if focus_active or catch_active:
		return
	focus_active = true
	focus_end_unix = int(Time.get_unix_time_from_system()) + focus_duration_seconds
	remaining_seconds = float(focus_duration_seconds)
	_last_timer_second = -1
	_save_state()
	_refresh_focus_ui()


func _complete_focus(force: bool = false) -> void:
	if not focus_active and not force:
		return
	focus_active = false
	focus_end_unix = 0
	remaining_seconds = 0.0
	catch_active = true
	catch_elapsed = 0.0
	catch_card_shown = false
	current_fish = _pick_fish()
	fish_count += 1
	last_fish_name = str(current_fish.get("name", "神秘小鱼"))
	last_fish_color = Color(str(current_fish.get("color", "#a7cbd3")))

	pond_view.play_catch(last_fish_color)
	fish_icon.set_fish_color(last_fish_color)
	catch_name_label.text = last_fish_name
	catch_meta_label.text = "%s · %s" % [current_fish.get("rarity", "未知"), current_fish.get("length", "??")]
	catch_note_label.text = str(current_fish.get("note", "今天的专注，换来了一条小鱼。"))
	_save_state()
	_refresh_focus_ui()
	_refresh_fish_ui()


func _show_catch_card() -> void:
	catch_card_shown = true
	catch_card.visible = true
	catch_card.modulate = Color.WHITE
	catch_card.scale = Vector2.ONE


func _finish_catch_flow() -> void:
	if not catch_active:
		return
	catch_active = false
	catch_card_shown = false
	catch_card.visible = false
	catch_elapsed = 0.0
	pond_view.finish_catch()
	_refresh_focus_ui()


func _on_task_submitted(_text: String) -> void:
	_add_task_from_input()


func _add_task_from_input() -> void:
	var text := task_input.text.strip_edges()
	if text.is_empty() or tasks.size() >= TASK_LIMIT:
		return
	tasks.append({
		"id": _new_task_id(),
		"text": text,
		"done": false,
	})
	task_input.clear()
	_save_state()
	_refresh_task_ui()
	task_input.grab_focus()


func _toggle_task(task_id: String) -> void:
	for index in range(tasks.size()):
		if str(tasks[index].get("id", "")) != task_id:
			continue
		var was_done := bool(tasks[index].get("done", false))
		tasks[index]["done"] = not was_done
		if not was_done and _completed_task_count() <= TREE_MAX_LEVEL:
			tree_view.play_growth()
		_save_state()
		_refresh_task_ui()
		return


func _delete_task(task_id: String) -> void:
	for index in range(tasks.size()):
		if str(tasks[index].get("id", "")) == task_id:
			tasks.remove_at(index)
			_save_state()
			_refresh_task_ui()
			return


func _completed_task_count() -> int:
	var count := 0
	for task in tasks:
		if bool(task.get("done", false)):
			count += 1
	return count


func _tree_stage_name(completed: int) -> String:
	var stage := mini(completed, TREE_MAX_LEVEL)
	var names := ["幼芽", "新叶", "小树", "舒展", "开花", "结果", "满枝"]
	return names[stage]


func _pick_fish() -> Dictionary:
	var roll := randf()
	var index := 0
	if roll < 0.38:
		index = 0
	elif roll < 0.63:
		index = 1
	elif roll < 0.79:
		index = 2
	elif roll < 0.90:
		index = 3
	elif roll < 0.97:
		index = 4
	else:
		index = 5
	return FISH_CATALOG[index].duplicate(true)


func _new_task_id() -> String:
	return "%d-%d" % [Time.get_ticks_usec(), randi_range(100, 999)]


func _duration_label(duration_seconds: int) -> String:
	return "30秒" if duration_seconds < 60 else "1分钟"


func _duration_clock(duration_seconds: int) -> String:
	return _format_seconds(maxi(duration_seconds, 0))


func _format_seconds(total_seconds: int) -> String:
	var seconds := maxi(total_seconds, 0)
	return "%02d:%02d" % [seconds / 60, seconds % 60]


func _display_date() -> String:
	var values := Time.get_datetime_dict_from_system()
	var weekdays := ["周日", "周一", "周二", "周三", "周四", "周五", "周六"]
	return "%d月%d日 · %s" % [int(values.get("month", 1)), int(values.get("day", 1)), weekdays[int(values.get("weekday", 0))]]


func _today_key() -> String:
	return Time.get_date_string_from_system()


func _load_state() -> void:
	var loaded := false
	var save_path := _save_file_path()
	if FileAccess.file_exists(save_path):
		var file := FileAccess.open(save_path, FileAccess.READ)
		if file:
			var parsed = JSON.parse_string(file.get_as_text())
			if typeof(parsed) == TYPE_DICTIONARY:
				var data: Dictionary = parsed
				fish_count = maxi(int(data.get("fish_count", 0)), 0)
				last_fish_name = str(data.get("last_fish_name", "还没有鱼获"))
				last_fish_color = Color(str(data.get("last_fish_color", "#a7cbd3")))
				var has_short_focus_save := data.has("focus_duration_seconds")
				focus_duration_seconds = int(data.get("focus_duration_seconds", 60))
				if focus_duration_seconds not in DURATION_OPTIONS:
					focus_duration_seconds = 60
				always_on_top = bool(data.get("always_on_top", true))
				if str(data.get("date", "")) == _today_key():
					var saved_tasks = data.get("tasks", [])
					if typeof(saved_tasks) == TYPE_ARRAY:
						tasks = saved_tasks.duplicate(true)
				var saved_end := int(data.get("focus_end_unix", 0)) if has_short_focus_save else 0
				if saved_end > int(Time.get_unix_time_from_system()):
					focus_active = true
					focus_end_unix = saved_end
					remaining_seconds = float(saved_end - int(Time.get_unix_time_from_system()))
				elif saved_end > 0:
					_pending_catch = true
				loaded = true
	if not loaded:
		tasks = [
			{
				"id": _new_task_id(),
				"text": "写下今天最重要的一件事",
				"done": false,
			},
		]
		remaining_seconds = float(focus_duration_seconds)


func _save_state() -> void:
	var save_path := _save_file_path()
	var file := FileAccess.open(save_path, FileAccess.WRITE)
	if not file:
		push_warning("无法写入专注鱼塘存档：%s" % save_path)
		return
	var data := {
		"version": 2,
		"date": _today_key(),
		"tasks": tasks,
		"fish_count": fish_count,
		"last_fish_name": last_fish_name,
		"last_fish_color": last_fish_color.to_html(false),
		"focus_duration_seconds": focus_duration_seconds,
		"focus_end_unix": focus_end_unix if focus_active else 0,
		"always_on_top": always_on_top,
	}
	file.store_string(JSON.stringify(data, "\t"))


func _save_file_path() -> String:
	var override_path := OS.get_environment("FOCUS_POND_SAVE_PATH")
	return override_path if not override_path.is_empty() else SAVE_PATH


func _apply_window_mode() -> void:
	if is_web:
		return
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_BORDERLESS, true)
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, always_on_top)


func _toggle_always_on_top() -> void:
	if is_web:
		return
	always_on_top = pin_button.button_pressed
	DisplayServer.window_set_flag(DisplayServer.WINDOW_FLAG_ALWAYS_ON_TOP, always_on_top)
	pin_button.text = "置顶 ON" if always_on_top else "置顶 OFF"
	_save_state()


func _on_title_drag_input(event: InputEvent) -> void:
	if is_web:
		return
	if event is InputEventMouseButton:
		var mouse_event := event as InputEventMouseButton
		if mouse_event.button_index == MOUSE_BUTTON_LEFT and mouse_event.pressed:
			DisplayServer.window_start_drag()


func _minimize_window() -> void:
	if is_web:
		return
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_MINIMIZED)


func _close_window() -> void:
	_save_state()
	if is_web:
		return
	get_tree().quit()


func _make_label(text_value: String, font_size: int, color: Color) -> Label:
	var label := Label.new()
	label.text = text_value
	label.add_theme_font_size_override("font_size", font_size)
	label.add_theme_color_override("font_color", color)
	return label


func _rule(color: Color) -> ColorRect:
	var line := ColorRect.new()
	line.color = color
	line.custom_minimum_size = Vector2(0, 1)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return line


func _panel_style(bg: Color, border: Color, border_width: int = 0, radius: int = 0) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = bg
	style.border_color = border
	style.border_width_left = border_width
	style.border_width_top = border_width
	style.border_width_right = border_width
	style.border_width_bottom = border_width
	style.corner_radius_top_left = radius
	style.corner_radius_top_right = radius
	style.corner_radius_bottom_left = radius
	style.corner_radius_bottom_right = radius
	style.anti_aliasing = false
	return style


func _input_style(bg: Color, border: Color, border_width: int = 1) -> StyleBoxFlat:
	var style := _panel_style(bg, border, border_width, 0)
	style.content_margin_left = 10.0
	style.content_margin_right = 10.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	return style


func _button_box(bg: Color, border: Color, border_width: int = 2) -> StyleBoxFlat:
	var style := _panel_style(bg, border, border_width, 0)
	style.content_margin_left = 8.0
	style.content_margin_right = 8.0
	style.content_margin_top = 5.0
	style.content_margin_bottom = 5.0
	style.shadow_color = Color(0.04, 0.09, 0.10, 0.58)
	style.shadow_size = 2
	style.shadow_offset = Vector2(2, 2)
	return style


func _style_button(button: Button, bg: Color, fg: Color, hover: Color, pressed: Color) -> void:
	button.add_theme_color_override("font_color", fg)
	button.add_theme_color_override("font_hover_color", fg)
	button.add_theme_color_override("font_pressed_color", fg)
	button.add_theme_color_override("font_disabled_color", Color(fg, 0.58))
	button.add_theme_font_size_override("font_size", 12)
	button.add_theme_stylebox_override("normal", _button_box(bg, INK, 2))
	button.add_theme_stylebox_override("hover", _button_box(hover, INK, 2))
	button.add_theme_stylebox_override("pressed", _button_box(pressed, INK, 2))
	button.add_theme_stylebox_override("disabled", _button_box(Color(0.76, 0.72, 0.62, 0.74), Color(0.35, 0.41, 0.39, 0.44), 1))
	button.add_theme_stylebox_override("focus", StyleBoxEmpty.new())
