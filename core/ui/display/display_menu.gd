extends Control
class_name DisplayMenu

signal level_selected(level: LevelData)
signal next_level_requested
signal restart_requested
signal main_menu_requested

const TITLE_TEXT := "Special Agrarian Operation"
const SUBTITLE_TEXT := "VR FIELD DEFENSE"
const LEVELS: Array[LevelData] = [
	preload("res://core/levels/level_1.tres"),
	preload("res://core/levels/level_2.tres"),
	preload("res://core/levels/level_3.tres"),
]

var _play_page: Control
var _level_page: Control
var _status_page: Control
var _status_name: Label
var _status_subtitle: Label
var _status_wave: Label
var _status_enemy_count: Label
var _victory_page: Control
var _victory_name: Label
var _victory_subtitle: Label
var _victory_reason: Label
var _next_level_button: Button
var _defeat_page: Control
var _defeat_name: Label
var _defeat_subtitle: Label

## Будує меню дисплея: заголовок, стартову сторінку та вибір рівня.
func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_build_overlay()
	_build_title()
	_build_play_page()
	_build_level_page()
	_build_status_page()
	_build_victory_page()
	_build_defeat_page()

	_level_page.hide()
	_status_page.hide()
	_victory_page.hide()
	_defeat_page.hide()

## Показує сторінку вибору трьох рівнів.
func show_levels() -> void:
	_play_page.hide()
	_status_page.hide()
	_victory_page.hide()
	_defeat_page.hide()
	_level_page.show()
	_level_page.modulate.a = 0.0
	create_tween().tween_property(_level_page, "modulate:a", 1.0, 0.22)

## Повертає до початкової сторінки з кнопкою Play.
func show_play() -> void:
	_level_page.hide()
	_status_page.hide()
	_victory_page.hide()
	_defeat_page.hide()
	_play_page.show()
	_play_page.modulate.a = 0.0
	create_tween().tween_property(_play_page, "modulate:a", 1.0, 0.22)

## Показує короткий статус після вибору рівня.
func show_started(level: LevelData) -> void:
	_play_page.hide()
	_level_page.hide()
	_victory_page.hide()
	_defeat_page.hide()
	_status_name.text = level.display_name
	_status_subtitle.text = level.subtitle
	update_level_progress(0, level.total_waves, 0)
	_status_page.show()
	_status_page.modulate.a = 0.0
	create_tween().tween_property(_status_page, "modulate:a", 1.0, 0.3)

## Оновлює номер хвилі та кількість заспавнених ворогів під час рівня.
func update_level_progress(wave_number: int, total_waves: int, spawned_enemies: int) -> void:
	_status_wave.text = "ХВИЛЯ %d / %d" % [mini(wave_number, total_waves), total_waves]
	_status_enemy_count.text = "ВОРОГІВ ЗАСПАВНЕНО: %d" % spawned_enemies

## Показує екран перемоги з переходом далі, рестартом і виходом у меню.
func show_victory(level: LevelData, next_level: LevelData) -> void:
	_play_page.hide()
	_level_page.hide()
	_status_page.hide()
	_defeat_page.hide()
	_victory_name.text = level.display_name if level else "РІВЕНЬ ПРОЙДЕНО"
	_victory_subtitle.text = level.subtitle if level else ""
	_victory_reason.text = (
		"УСІ РІВНІ ПРОЙДЕНО"
		if next_level == null
		else "НАСТУПНИЙ РІВЕНЬ: %s" % next_level.display_name
	)
	_next_level_button.disabled = next_level == null
	_victory_page.show()
	_victory_page.modulate.a = 0.0
	create_tween().tween_property(_victory_page, "modulate:a", 1.0, 0.3)

## Показує екран програшу з червоним світінням і вибором подальшої дії.
func show_defeat(level: LevelData) -> void:
	_play_page.hide()
	_level_page.hide()
	_status_page.hide()
	_victory_page.hide()
	_defeat_name.text = level.display_name if level else "НЕВІДОМИЙ РІВЕНЬ"
	_defeat_subtitle.text = level.subtitle if level else ""
	_defeat_page.show()
	_defeat_page.modulate.a = 0.0
	create_tween().tween_property(_defeat_page, "modulate:a", 1.0, 0.3)

## Створює градієнтні затемнення для читабельності тексту.
func _build_overlay() -> void:
	var gradient := Gradient.new()
	gradient.offsets = PackedFloat32Array([0.0, 0.28, 0.62, 1.0])
	gradient.colors = PackedColorArray([
		Color(0.008, 0.025, 0.018, 0.82),
		Color(0.008, 0.025, 0.018, 0.0),
		Color(0.008, 0.025, 0.018, 0.04),
		Color(0.008, 0.02, 0.014, 0.88),
	])

	var texture := GradientTexture2D.new()
	texture.gradient = gradient
	texture.width = 8
	texture.height = 256
	texture.fill_from = Vector2(0.0, 0.0)
	texture.fill_to = Vector2(0.0, 1.0)

	var rect := TextureRect.new()
	rect.texture = texture
	rect.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	rect.stretch_mode = TextureRect.STRETCH_SCALE
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(rect)

## Створює логотип і підзаголовок гри у верхній частині екрана.
func _build_title() -> void:
	var box := VBoxContainer.new()
	box.name = "TitleBlock"
	box.set_anchors_and_offsets_preset(Control.PRESET_TOP_WIDE)
	box.offset_left = 80.0
	box.offset_right = -80.0
	box.offset_top = 30.0
	box.offset_bottom = 190.0
	box.add_theme_constant_override("separation", 2)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(box)

	var title := Label.new()
	title.text = TITLE_TEXT
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size", 50)
	title.add_theme_color_override("font_color", Color(0.95, 0.98, 0.9))
	title.add_theme_color_override("font_outline_color", Color(0.015, 0.055, 0.028))
	title.add_theme_constant_override("outline_size", 10)
	title.add_theme_color_override("font_shadow_color", Color(0.0, 0.0, 0.0, 0.55))
	title.add_theme_constant_override("shadow_offset_x", 0)
	title.add_theme_constant_override("shadow_offset_y", 4)
	title.add_theme_constant_override("shadow_outline_size", 4)
	box.add_child(title)

	var subtitle := Label.new()
	subtitle.text = SUBTITLE_TEXT
	subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	subtitle.add_theme_font_size_override("font_size", 17)
	subtitle.add_theme_color_override("font_color", Color(0.66, 0.86, 0.33))
	subtitle.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.02))
	subtitle.add_theme_constant_override("outline_size", 5)
	box.add_child(subtitle)

	var line_center := CenterContainer.new()
	line_center.custom_minimum_size = Vector2(0.0, 12.0)
	line_center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_child(line_center)

	var line := ColorRect.new()
	line.color = Color(0.57, 0.82, 0.2, 0.9)
	line.custom_minimum_size = Vector2(520.0, 3.0)
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line_center.add_child(line)

## Створює початкову сторінку з кнопкою Play.
func _build_play_page() -> void:
	_play_page = CenterContainer.new()
	_play_page.name = "PlayPage"
	_play_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_play_page.offset_top = 70.0
	_play_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_play_page)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 18)
	_play_page.add_child(box)

	var play_button := _make_button("PLAY", Vector2(360.0, 80.0), 34)
	play_button.name = "PlayButton"
	play_button.pressed.connect(show_levels)
	box.add_child(play_button)

	var hint := Label.new()
	hint.text = "ЗАХИСТИ СВОЮ ЗЕМЛЮ ВІД НЕПРОХАНИХ ГОСТЕЙ"
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 16)
	hint.add_theme_color_override("font_color", Color(0.78, 0.9, 0.65, 0.9))
	hint.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.02))
	hint.add_theme_constant_override("outline_size", 5)
	box.add_child(hint)

## Створює сторінку з трьома кнопками рівнів і кнопкою повернення.
func _build_level_page() -> void:
	_level_page = CenterContainer.new()
	_level_page.name = "LevelPage"
	_level_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_level_page.offset_top = 70.0
	_level_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_level_page)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_panel_style())
	_level_page.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 20)
	panel.add_child(box)

	var heading := Label.new()
	heading.text = "ОБЕРИ РІВЕНЬ"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 24)
	heading.add_theme_color_override("font_color", Color(0.87, 0.95, 0.72))
	box.add_child(heading)

	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 18)
	box.add_child(row)

	for index in LEVELS.size():
		var level := LEVELS[index]
		var button := _make_button(
			"%s\n%s" % [level.display_name, level.subtitle],
			Vector2(326.0, 112.0),
			22
		)
		button.name = "Level%dButton" % (index + 1)
		button.pressed.connect(_on_level_pressed.bind(index))
		row.add_child(button)

	var back_center := CenterContainer.new()
	box.add_child(back_center)

	var back_button := _make_button("НАЗАД", Vector2(220.0, 48.0), 18)
	back_button.pressed.connect(show_play)
	back_center.add_child(back_button)

## Створює екран статусу після старту вибраного рівня.
func _build_status_page() -> void:
	_status_page = CenterContainer.new()
	_status_page.name = "StatusPage"
	_status_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_status_page.offset_top = 70.0
	_status_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_status_page)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	_status_page.add_child(box)

	var started := Label.new()
	started.text = "ОПЕРАЦІЮ РОЗПОЧАТО"
	started.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	started.add_theme_font_size_override("font_size", 24)
	started.add_theme_color_override("font_color", Color(0.65, 0.86, 0.33))
	started.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.02))
	started.add_theme_constant_override("outline_size", 6)
	box.add_child(started)

	_status_name = Label.new()
	_status_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_name.add_theme_font_size_override("font_size", 46)
	_status_name.add_theme_color_override("font_color", Color(0.96, 0.99, 0.91))
	_status_name.add_theme_color_override("font_outline_color", Color(0.015, 0.05, 0.025))
	_status_name.add_theme_constant_override("outline_size", 9)
	box.add_child(_status_name)

	_status_subtitle = Label.new()
	_status_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_subtitle.add_theme_font_size_override("font_size", 20)
	_status_subtitle.add_theme_color_override("font_color", Color(0.82, 0.91, 0.67))
	_status_subtitle.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.02))
	_status_subtitle.add_theme_constant_override("outline_size", 6)
	box.add_child(_status_subtitle)

	var stats_spacer := Control.new()
	stats_spacer.custom_minimum_size = Vector2(0.0, 10.0)
	box.add_child(stats_spacer)

	_status_wave = Label.new()
	_status_wave.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_wave.add_theme_font_size_override("font_size", 21)
	_status_wave.add_theme_color_override("font_color", Color(0.88, 0.96, 0.72))
	_status_wave.add_theme_color_override("font_outline_color", Color(0.01, 0.04, 0.02))
	_status_wave.add_theme_constant_override("outline_size", 5)
	box.add_child(_status_wave)

	_status_enemy_count = Label.new()
	_status_enemy_count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status_enemy_count.add_theme_font_size_override("font_size", 19)
	_status_enemy_count.add_theme_color_override("font_color", Color(0.99, 0.83, 0.42))
	_status_enemy_count.add_theme_color_override("font_outline_color", Color(0.04, 0.02, 0.01))
	_status_enemy_count.add_theme_constant_override("outline_size", 5)
	box.add_child(_status_enemy_count)

## Створює зелену сторінку перемоги з кнопками наступного рівня, рестарту й меню.
func _build_victory_page() -> void:
	_victory_page = Control.new()
	_victory_page.name = "VictoryPage"
	_victory_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_victory_page)

	var tint := ColorRect.new()
	tint.color = Color(0.18, 0.42, 0.05, 0.24)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_victory_page.add_child(tint)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 70.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_victory_page.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_victory_panel_style())
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var heading := Label.new()
	heading.text = "РІВЕНЬ ПРОЙДЕНО"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 27)
	heading.add_theme_color_override("font_color", Color(0.74, 1.0, 0.36))
	heading.add_theme_color_override("font_outline_color", Color(0.025, 0.09, 0.01))
	heading.add_theme_constant_override("outline_size", 7)
	box.add_child(heading)

	_victory_name = Label.new()
	_victory_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_name.add_theme_font_size_override("font_size", 44)
	_victory_name.add_theme_color_override("font_color", Color(0.97, 1.0, 0.9))
	_victory_name.add_theme_color_override("font_outline_color", Color(0.03, 0.08, 0.01))
	_victory_name.add_theme_constant_override("outline_size", 9)
	box.add_child(_victory_name)

	_victory_subtitle = Label.new()
	_victory_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_subtitle.add_theme_font_size_override("font_size", 19)
	_victory_subtitle.add_theme_color_override("font_color", Color(0.8, 0.96, 0.55))
	_victory_subtitle.add_theme_color_override("font_outline_color", Color(0.02, 0.06, 0.01))
	_victory_subtitle.add_theme_constant_override("outline_size", 5)
	box.add_child(_victory_subtitle)

	_victory_reason = Label.new()
	_victory_reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_victory_reason.add_theme_font_size_override("font_size", 18)
	_victory_reason.add_theme_color_override("font_color", Color(0.98, 0.91, 0.58, 0.95))
	box.add_child(_victory_reason)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 4.0)
	box.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 14)
	box.add_child(buttons)

	_next_level_button = _make_button("НАСТУПНИЙ РІВЕНЬ", Vector2(310.0, 64.0), 21)
	_next_level_button.name = "NextLevelButton"
	_apply_next_level_button_style(_next_level_button)
	_next_level_button.pressed.connect(func() -> void: next_level_requested.emit())
	buttons.add_child(_next_level_button)

	var restart_button := _make_button("ПЕРЕЗАПУСК", Vector2(220.0, 64.0), 21)
	restart_button.name = "VictoryRestartButton"
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	buttons.add_child(restart_button)

	var menu_button := _make_button("МЕНЮ", Vector2(180.0, 64.0), 21)
	menu_button.name = "VictoryMainMenuButton"
	menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	buttons.add_child(menu_button)

## Підсвічує кнопку переходу на наступний рівень золотистими тонами.
func _apply_next_level_button_style(button: Button) -> void:
	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(Color(0.22, 0.18, 0.035, 0.97), Color(0.78, 0.63, 0.16), 2)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(Color(0.34, 0.28, 0.055, 0.98), Color(1.0, 0.84, 0.28), 3)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(Color(0.14, 0.11, 0.02, 1.0), Color(0.9, 0.72, 0.2), 2)
	)
	button.add_theme_stylebox_override(
		"focus",
		_make_button_style(Color(0.29, 0.24, 0.045, 0.98), Color(1.0, 0.9, 0.36), 3)
	)
	button.add_theme_stylebox_override(
		"disabled",
		_make_button_style(Color(0.05, 0.055, 0.045, 0.72), Color(0.22, 0.24, 0.16), 1)
	)

## Повертає напівпрозорий зелений стиль панелі перемоги.
func _make_victory_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.035, 0.105, 0.025, 0.95)
	style.border_color = Color(0.47, 0.72, 0.18, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 34.0
	style.content_margin_right = 34.0
	style.content_margin_top = 28.0
	style.content_margin_bottom = 28.0
	style.shadow_color = Color(0.05, 0.24, 0.02, 0.35)
	style.shadow_size = 22
	style.shadow_offset = Vector2(0.0, 8.0)
	return style

## Створює червону сторінку програшу з кнопками рестарту та виходу в меню.
func _build_defeat_page() -> void:
	_defeat_page = Control.new()
	_defeat_page.name = "DefeatPage"
	_defeat_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defeat_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_defeat_page)

	var tint := ColorRect.new()
	tint.color = Color(0.38, 0.025, 0.02, 0.3)
	tint.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tint.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_defeat_page.add_child(tint)

	var center := CenterContainer.new()
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	center.offset_top = 70.0
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_defeat_page.add_child(center)

	var panel := PanelContainer.new()
	panel.add_theme_stylebox_override("panel", _make_defeat_panel_style())
	center.add_child(panel)

	var box := VBoxContainer.new()
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_theme_constant_override("separation", 14)
	panel.add_child(box)

	var heading := Label.new()
	heading.text = "ОПЕРАЦІЮ ПРОВАЛЕНО"
	heading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	heading.add_theme_font_size_override("font_size", 26)
	heading.add_theme_color_override("font_color", Color(1.0, 0.42, 0.34))
	heading.add_theme_color_override("font_outline_color", Color(0.16, 0.01, 0.01))
	heading.add_theme_constant_override("outline_size", 7)
	box.add_child(heading)

	_defeat_name = Label.new()
	_defeat_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_name.add_theme_font_size_override("font_size", 44)
	_defeat_name.add_theme_color_override("font_color", Color(1.0, 0.94, 0.88))
	_defeat_name.add_theme_color_override("font_outline_color", Color(0.15, 0.01, 0.01))
	_defeat_name.add_theme_constant_override("outline_size", 9)
	box.add_child(_defeat_name)

	_defeat_subtitle = Label.new()
	_defeat_subtitle.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_defeat_subtitle.add_theme_font_size_override("font_size", 19)
	_defeat_subtitle.add_theme_color_override("font_color", Color(1.0, 0.72, 0.64))
	_defeat_subtitle.add_theme_color_override("font_outline_color", Color(0.12, 0.01, 0.01))
	_defeat_subtitle.add_theme_constant_override("outline_size", 5)
	box.add_child(_defeat_subtitle)

	var reason := Label.new()
	reason.text = "Ворог прорвався до кінця поля"
	reason.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	reason.add_theme_font_size_override("font_size", 18)
	reason.add_theme_color_override("font_color", Color(0.96, 0.82, 0.74, 0.95))
	box.add_child(reason)

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0.0, 4.0)
	box.add_child(spacer)

	var buttons := HBoxContainer.new()
	buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	buttons.add_theme_constant_override("separation", 18)
	box.add_child(buttons)

	var restart_button := _make_button("РЕСТАРТ", Vector2(250.0, 64.0), 24)
	restart_button.name = "RestartButton"
	_apply_defeat_button_style(restart_button)
	restart_button.pressed.connect(func() -> void: restart_requested.emit())
	buttons.add_child(restart_button)

	var menu_button := _make_button("ГОЛОВНЕ МЕНЮ", Vector2(250.0, 64.0), 24)
	menu_button.name = "MainMenuButton"
	_apply_defeat_button_style(menu_button)
	menu_button.pressed.connect(func() -> void: main_menu_requested.emit())
	buttons.add_child(menu_button)

## Перефарбовує кнопку у червоні тони екрана програшу.
func _apply_defeat_button_style(button: Button) -> void:
	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(Color(0.15, 0.035, 0.03, 0.97), Color(0.58, 0.16, 0.11), 2)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(Color(0.28, 0.06, 0.045, 0.98), Color(0.95, 0.38, 0.27), 3)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(Color(0.09, 0.02, 0.02, 1.0), Color(0.72, 0.24, 0.16), 2)
	)
	button.add_theme_stylebox_override(
		"focus",
		_make_button_style(Color(0.22, 0.05, 0.04, 0.98), Color(1.0, 0.45, 0.32), 3)
	)

## Повертає темно-червоний стиль панелі екрана програшу.
func _make_defeat_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.095, 0.018, 0.015, 0.94)
	style.border_color = Color(0.72, 0.19, 0.12, 0.9)
	style.set_border_width_all(2)
	style.set_corner_radius_all(18)
	style.content_margin_left = 38.0
	style.content_margin_right = 38.0
	style.content_margin_top = 28.0
	style.content_margin_bottom = 28.0
	style.shadow_color = Color(0.55, 0.04, 0.02, 0.32)
	style.shadow_size = 22
	style.shadow_offset = Vector2(0.0, 8.0)
	return style

## Створює стилізовану кнопку зі станами hover, pressed і focus.
func _make_button(text: String, min_size: Vector2, font_size: int) -> Button:
	var button := Button.new()
	button.text = text
	button.custom_minimum_size = min_size
	button.add_theme_font_size_override("font_size", font_size)
	button.add_theme_color_override("font_color", Color(0.91, 0.97, 0.84))
	button.add_theme_color_override("font_hover_color", Color(1.0, 1.0, 1.0))
	button.add_theme_color_override("font_pressed_color", Color(0.86, 0.96, 0.72))
	button.add_theme_color_override("font_outline_color", Color(0.01, 0.035, 0.018))
	button.add_theme_constant_override("outline_size", 5)
	button.add_theme_stylebox_override(
		"normal",
		_make_button_style(
			Color(0.045, 0.13, 0.06, 0.96),
			Color(0.38, 0.61, 0.16),
			2
		)
	)
	button.add_theme_stylebox_override(
		"hover",
		_make_button_style(
			Color(0.11, 0.27, 0.1, 0.98),
			Color(0.7, 0.9, 0.28),
			3
		)
	)
	button.add_theme_stylebox_override(
		"pressed",
		_make_button_style(
			Color(0.025, 0.075, 0.035, 1.0),
			Color(0.5, 0.75, 0.2),
			2
		)
	)
	button.add_theme_stylebox_override(
		"focus",
		_make_button_style(
			Color(0.08, 0.2, 0.08, 0.98),
			Color(0.78, 0.95, 0.34),
			3
		)
	)
	return button

## Повертає стиль кнопки із заданими кольорами та товщиною рамки.
func _make_button_style(background: Color, border: Color, border_width: int) -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = background
	style.border_color = border
	style.set_border_width_all(border_width)
	style.set_corner_radius_all(12)
	style.content_margin_left = 22.0
	style.content_margin_right = 22.0
	style.content_margin_top = 12.0
	style.content_margin_bottom = 12.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.42)
	style.shadow_size = 8
	style.shadow_offset = Vector2(0.0, 4.0)
	return style

## Повертає напівпрозорий стиль панелі вибору рівня.
func _make_panel_style() -> StyleBoxFlat:
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.012, 0.038, 0.022, 0.9)
	style.border_color = Color(0.24, 0.42, 0.13, 0.7)
	style.set_border_width_all(1)
	style.set_corner_radius_all(18)
	style.content_margin_left = 30.0
	style.content_margin_right = 30.0
	style.content_margin_top = 24.0
	style.content_margin_bottom = 24.0
	style.shadow_color = Color(0.0, 0.0, 0.0, 0.45)
	style.shadow_size = 18
	style.shadow_offset = Vector2(0.0, 8.0)
	return style

## Передає вибраний рівень назовні та ховає кнопки вибору.
func _on_level_pressed(index: int) -> void:
	if index < 0 or index >= LEVELS.size():
		return
	level_selected.emit(LEVELS[index])
